extends Node

signal solved

const CIPHER_KEY := {
	"L": "I", "F": "T", "Q": "W", "Z": "A",
	"N": "K", "V": "E", "J": "S", " ": " ",
}
const ENCODED_FRAGMENT := "LF QZNVJ"
const EXPECTED_PLAINTEXT := "IT WAKES"

var is_solved: bool = false

func decode(mapping: Dictionary) -> String:
	var result := ""
	for character in ENCODED_FRAGMENT:
		if mapping.has(character):
			result += mapping[character]
		else:
			result += character
	return result

func check_decoded(mapping: Dictionary) -> bool:
	return decode(mapping) == EXPECTED_PLAINTEXT

func submit(mapping: Dictionary) -> void:
	if is_solved:
		return
	if check_decoded(mapping):
		is_solved = true
		GameState.set_flag("signal_decoded", true)
		solved.emit()
