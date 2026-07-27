extends GutTest

const OllamaClientScript = preload("res://autoload/ollama_client.gd")

func test_build_payload_includes_system_prompt_first():
	var payload = OllamaClientScript.build_payload("llama3.1:8b-instruct", "You are Nils.", [])
	assert_eq(payload["model"], "llama3.1:8b-instruct", "model name passed through")
	assert_eq(payload["messages"][0], {"role": "system", "content": "You are Nils."}, "system prompt is first message")
	assert_false(payload["stream"], "stream must be false for a single response")

func test_build_payload_appends_history_after_system():
	var history = [{"role": "user", "content": "Hello"}, {"role": "assistant", "content": "Hi there."}]
	var payload = OllamaClientScript.build_payload("llama3.1:8b-instruct", "sys", history)
	assert_eq(payload["messages"].size(), 3, "system + 2 history entries")
	assert_eq(payload["messages"][1], history[0], "history preserved in order")

func test_parse_response_extracts_message_content():
	var body = JSON.stringify({"message": {"role": "assistant", "content": "Hello there."}, "done": true})
	assert_eq(OllamaClientScript.parse_response(body), "Hello there.", "extracts content field")

func test_parse_response_returns_empty_on_malformed_json():
	assert_eq(OllamaClientScript.parse_response("not json"), "", "malformed JSON yields empty string")

func test_parse_response_returns_empty_when_message_missing():
	var body = JSON.stringify({"done": true})
	assert_eq(OllamaClientScript.parse_response(body), "", "missing message field yields empty string")
