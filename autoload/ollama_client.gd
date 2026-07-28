extends Node

const OLLAMA_URL := "http://127.0.0.1:11434/api/chat"
const MODEL_NAME := "llama3.1:8b"

var http_request: HTTPRequest

func _ready() -> void:
	http_request = HTTPRequest.new()
	http_request.timeout = 30.0
	add_child(http_request)

static func build_payload(model: String, system_prompt: String, history: Array) -> Dictionary:
	var messages: Array = [{"role": "system", "content": system_prompt}]
	for entry in history:
		messages.append(entry)
	return {
		"model": model,
		"messages": messages,
		"stream": false,
	}

static func parse_response(body_text: String) -> String:
	var json := JSON.new()
	var err := json.parse(body_text)
	if err != OK:
		return ""
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	var message = data.get("message", {})
	if typeof(message) != TYPE_DICTIONARY:
		return ""
	return message.get("content", "")

func send_message(system_prompt: String, history: Array) -> Dictionary:
	var payload := build_payload(MODEL_NAME, system_prompt, history)
	var body := JSON.stringify(payload)
	var headers := ["Content-Type: application/json"]
	var err := http_request.request(OLLAMA_URL, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		return {"ok": false, "reason": "could_not_start_request"}
	var completion: Array = await http_request.request_completed
	var result: int = completion[0]
	var response_code: int = completion[1]
	var body_bytes: PackedByteArray = completion[3]
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return {"ok": false, "reason": "http_error_%d" % response_code}
	var text := parse_response(body_bytes.get_string_from_utf8())
	if text.is_empty():
		return {"ok": false, "reason": "empty_or_unparsable_response"}
	return {"ok": true, "text": text}
