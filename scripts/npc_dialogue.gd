extends Node

signal npc_replied(text: String)
signal npc_unavailable(reason: String)

@export var npc_name: String = ""
@export var base_persona: String = ""
@export var max_history_turns: int = 8

var history: Array[Dictionary] = []

static func append_and_trim(history: Array, entry: Dictionary, max_turns: int) -> Array:
	var updated := history.duplicate()
	updated.append(entry)
	var max_entries := max_turns * 2
	if updated.size() > max_entries:
		updated = updated.slice(updated.size() - max_entries, updated.size())
	return updated

static func build_system_prompt(persona: String, facts_summary: String) -> String:
	return "%s\n\n%s\n\nStay in character at all times. Never mention that you are an AI or a language model. Keep responses concise, no more than three sentences." % [persona, facts_summary]

func send_player_message(text: String) -> void:
	history = append_and_trim(history, {"role": "user", "content": text}, max_history_turns)
	var facts := GameState.facts_summary()
	var system_prompt := build_system_prompt(base_persona, facts)
	var result: Dictionary = await OllamaClient.send_message(system_prompt, history)
	if result.get("ok", false):
		var reply_text: String = result["text"]
		history = append_and_trim(history, {"role": "assistant", "content": reply_text}, max_history_turns)
		npc_replied.emit(reply_text)
	else:
		npc_unavailable.emit(result.get("reason", "unknown_error"))
