extends GutTest

const RadioPuzzleScript = preload("res://scripts/radio_puzzle.gd")

func test_is_locked_in_true_at_exact_target():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(47.3)
	assert_true(puzzle.is_locked_in(), "exact match locks in")

func test_is_locked_in_true_within_tolerance():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(48.5)
	assert_true(puzzle.is_locked_in(), "within tolerance locks in")

func test_is_locked_in_false_outside_tolerance():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(60.0)
	assert_false(puzzle.is_locked_in(), "outside tolerance does not lock in")

func test_set_frequency_clamps_to_valid_range():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.set_frequency(150.0)
	assert_eq(puzzle.current_frequency, 100.0, "clamped to max 100")
	puzzle.set_frequency(-10.0)
	assert_eq(puzzle.current_frequency, 0.0, "clamped to min 0")
