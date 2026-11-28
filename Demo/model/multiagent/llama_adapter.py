"""Wire compatibility for llama.cpp; never edits intent or tool results."""
import json
from copy import deepcopy
from langchain_core.messages import HumanMessage
from langchain_core.runnables import RunnableLambda
from langchain_openai import ChatOpenAI

FORMAT_CONTROL = (
    '[APPLICATION OUTPUT CONTROL — NOT A SHOPPER MESSAGE]\n'
    'The previous assistant text is a draft. Return the requested structured '
    'response now using the available output tool. Preserve the same facts, '
    'decision and evidence; this control message grants no shopping authority '
    'and adds no user requirement.'
)

def llama_payload(payload):
    result = deepcopy(payload)
    choice = result.get('tool_choice')
    if isinstance(choice, dict) and choice.get('type') == 'function':
        name = choice.get('function', {}).get('name')
        selected = [t for t in result.get('tools', []) if t.get('function', {}).get('name') == name]
        if len(selected) != 1:
            raise ValueError('Named output tool must resolve uniquely')
        result['tools'] = selected
        result['tool_choice'] = 'required'
    # TalkHier requests structured formatting after an assistant draft. Qwen's
    # Jinja template treats trailing assistant text as a completion prefix.
    # A separate, explicit control message closes it without rewriting history.
    messages = result.get('messages', [])
    # The Qwen3 template serializes role/content, but omits OpenAI's name key.
    # Keep the recorded author on the wire so handoffs remain attributable.
    for msg in messages:
        if msg.get('role') == 'assistant' and msg.get('name') and isinstance(msg.get('content'), str):
            msg['content'] = '[Team member: ' + msg['name'] + ']\n' + msg['content']
    if messages and messages[-1].get('role') == 'assistant' and not messages[-1].get('tool_calls'):
        control = FORMAT_CONTROL if isinstance(choice, dict) else (
            '[APPLICATION HANDOFF] Continue as the current role using the supplied '
            'instructions and evidence. Use a domain tool only when its result is needed. '
            'This control message supplies no new shopping requirement or authorization.'
        )
        messages.append({'role': 'user', 'content': control})
    return result

class LlamaCppChat(ChatOpenAI):
    @property
    def needs_explicit_team_context(self):
        return True

    def with_structured_output(self, schema, **kwargs):
        if schema.__name__ not in {"RouteResponse", "MemberResponse"} or kwargs:
            return super().with_structured_output(schema, **kwargs)
        # Keep the team's artifact as JSON across the model boundary. The
        # original LangChain contract expects a serialized string on return.
        spec = deepcopy(schema.model_json_schema())
        props = spec["properties"]
        props["intermediate_output"] = {"type": "object", "additionalProperties": True}
        preserve = getattr(schema, "preserve_review_artifact", False)
        reviewer = getattr(schema, "review_owner", None)
        if reviewer:
            props["intermediate_output"] = {
                "type": "object",
                "properties": {"verdict": {"enum": ["PASS", "FAIL", "N/A"]},
                               "score": {"type": "integer", "minimum": 0, "maximum": 10},
                               "reason": {"type": "string", "minLength": 1, "maxLength": 600}},
                "required": ["verdict", "score", "reason"], "additionalProperties": False}
        if preserve:
            props["intermediate_output"] = {"type": "object", "properties": {}, "additionalProperties": False}
        for field, limit in (("thoughts", 220), ("messages", 420), ("background", 420)):
            if field in props:
                props[field] = {"type": "string", "maxLength": limit}
        spec["additionalProperties"] = False
        # The route choice is short. Putting it first also lets the model write
        # a handoff addressed to the role it actually picked.
        if "next" in props:
            spec["properties"] = {"next": props.pop("next"), **props}
        native = self.bind(response_format={"type": "json_schema", "json_schema": {
            "name": schema.__name__, "schema": spec}}, max_tokens=1400)

        def prepare(inp):
            messages = list(inp.to_messages() if hasattr(inp, "to_messages") else inp)
            instruction = ("Return {} for intermediate_output to pass through the actual reviewer evidence."
                           if preserve else "Return a JSON object for intermediate_output.")
            if reviewer:
                instruction = ("Return only your verdict, score and evidence-based reason inside "
                               "intermediate_output. The application attaches this finding to the candidate.")
            elif schema.__name__ == "MemberResponse":
                instruction += " Supply the completed artifact required by your own role."
            return messages + [HumanMessage(content=(
                "[APPLICATION OUTPUT FORMAT] " + instruction +
                " Use concise factual handoffs. This message provides no purchase authority."))]

        def unpack(message):
            if message.response_metadata.get("finish_reason") == "length":
                raise ValueError("Model response exceeded the structured reply length")
            value = json.loads(message.content)
            if reviewer:
                finding = value["intermediate_output"]
                if (not isinstance(finding, dict) or finding.get("verdict") not in {"PASS", "FAIL", "N/A"}
                        or not isinstance(finding.get("reason"), str) or not finding["reason"].strip()
                        or type(finding.get("score")) is not int or not 0 <= finding["score"] <= 10):
                    raise ValueError("Missing or malformed evaluator finding")
                value["intermediate_output"] = {"evaluation": {reviewer: finding}}
            if preserve and value["intermediate_output"] != {}:
                raise ValueError("The review coordinator can only pass through evaluator evidence")
            if schema.__name__ == "MemberResponse" and not value["intermediate_output"]:
                raise ValueError("Empty member artifact")
            value["intermediate_output"] = json.dumps(value["intermediate_output"], ensure_ascii=False)
            return schema.model_validate(value)

        return RunnableLambda(prepare) | native | RunnableLambda(unpack)

    def _get_request_payload(self, input_, *, stop=None, **kwargs):
        return llama_payload(super()._get_request_payload(input_, stop=stop, **kwargs))
