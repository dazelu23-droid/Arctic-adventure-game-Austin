extends Node

signal flag_changed(flag_name: String, value: bool)
signal fragment_added(fragment_id: String)
signal map_completed
signal run_reset

const REQUIRED_FRAGMENTS: Array[String] = [
	"radio_fragment",
	"archive_fragment",
	"decoder_fragment",
]

var flags: Dictionary = {
	"radio_tuned": false,
	"archive_unlocked": false,
	"signal_decoded": false,
	"told_by_operator_about_frequency": false,
}
var _fragments: Array[String] = []
var _map_completion_emitted := false

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func get_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

func add_fragment(fragment_id: String) -> bool:
	if fragment_id not in REQUIRED_FRAGMENTS or fragment_id in _fragments:
		return false
	_fragments.append(fragment_id)
	fragment_added.emit(fragment_id)
	if is_map_complete() and not _map_completion_emitted:
		_map_completion_emitted = true
		map_completed.emit()
	return true

func has_fragment(fragment_id: String) -> bool:
	return fragment_id in _fragments

func get_fragments() -> Array[String]:
	return _fragments.duplicate()

func is_map_complete() -> bool:
	return _fragments.size() == REQUIRED_FRAGMENTS.size()

func reset_run() -> void:
	for key in flags:
		flags[key] = false
	_fragments.clear()
	_map_completion_emitted = false
	run_reset.emit()

func facts_summary() -> String:
	var known: Array[String] = []
	for key in flags:
		if flags[key]:
			known.append(key)
	if known.is_empty():
		return "The player has not discovered anything notable yet."
	return "Facts the player has already discovered: " + ", ".join(known) + "."
