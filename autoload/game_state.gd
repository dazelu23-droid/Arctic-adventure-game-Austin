extends Node

signal flag_changed(flag_name: String, value: bool)

var flags: Dictionary = {
	"radio_tuned": false,
	"archive_unlocked": false,
	"signal_decoded": false,
	"told_by_operator_about_frequency": false,
}

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func get_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

func facts_summary() -> String:
	var known: Array[String] = []
	for key in flags:
		if flags[key]:
			known.append(key)
	if known.is_empty():
		return "The player has not discovered anything notable yet."
	return "Facts the player has already discovered: " + ", ".join(known) + "."
