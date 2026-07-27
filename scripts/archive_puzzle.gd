extends Node

signal solved

const CORRECT_CODE := "3719"

var is_solved: bool = false

func check_code(input_code: String) -> bool:
	return input_code == CORRECT_CODE

func submit_code(input_code: String) -> void:
	if is_solved:
		return
	if check_code(input_code):
		is_solved = true
		GameState.set_flag("archive_unlocked", true)
		solved.emit()
