extends GutTest

const ArchivePuzzleScript = preload("res://scripts/archive_puzzle.gd")

func test_check_code_true_for_correct_code():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_true(puzzle.check_code("3719"), "correct code passes")

func test_check_code_false_for_incorrect_code():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_false(puzzle.check_code("0000"), "incorrect code fails")

func test_check_code_false_for_partial_match():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_false(puzzle.check_code("371"), "partial code fails")
