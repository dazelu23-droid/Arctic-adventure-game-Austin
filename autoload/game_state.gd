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
var fragments: Array[String]:
	get:
		return get_fragments()

var _radio_fragment_collected := false
var _archive_fragment_collected := false
var _decoder_fragment_collected := false
var _map_completion_emitted := false

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func get_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

func add_fragment(fragment_id: String) -> bool:
	if fragment_id not in REQUIRED_FRAGMENTS or has_fragment(fragment_id):
		return false
	_set_fragment_collected(fragment_id)
	fragment_added.emit(fragment_id)
	if is_map_complete() and not _map_completion_emitted:
		_map_completion_emitted = true
		map_completed.emit()
	return true

func has_fragment(fragment_id: String) -> bool:
	match fragment_id:
		"radio_fragment":
			return _radio_fragment_collected
		"archive_fragment":
			return _archive_fragment_collected
		"decoder_fragment":
			return _decoder_fragment_collected
	return false

func get_fragments() -> Array[String]:
	var collected_fragments: Array[String] = []
	for fragment_id in REQUIRED_FRAGMENTS:
		if has_fragment(fragment_id):
			collected_fragments.append(fragment_id)
	return collected_fragments

func is_map_complete() -> bool:
	return _radio_fragment_collected and _archive_fragment_collected and _decoder_fragment_collected

func reset_run() -> void:
	for key in flags:
		flags[key] = false
	_radio_fragment_collected = false
	_archive_fragment_collected = false
	_decoder_fragment_collected = false
	_map_completion_emitted = false
	run_reset.emit()

func _set_fragment_collected(fragment_id: String) -> void:
	match fragment_id:
		"radio_fragment":
			_radio_fragment_collected = true
		"archive_fragment":
			_archive_fragment_collected = true
		"decoder_fragment":
			_decoder_fragment_collected = true

func facts_summary() -> String:
	var known: Array[String] = []
	for key in flags:
		if flags[key]:
			known.append(key)
	if known.is_empty():
		return "The player has not discovered anything notable yet."
	return "Facts the player has already discovered: " + ", ".join(known) + "."
