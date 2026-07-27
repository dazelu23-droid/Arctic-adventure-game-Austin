extends GutTest

const DecodePuzzleScript = preload("res://scripts/decode_puzzle.gd")

func test_decode_with_correct_mapping_yields_plaintext():
	var puzzle = autofree(DecodePuzzleScript.new())
	var result = puzzle.decode(DecodePuzzleScript.CIPHER_KEY)
	assert_eq(result, "IT WAKES", "correct mapping decodes to plaintext")

func test_decode_with_wrong_mapping_yields_gibberish():
	var puzzle = autofree(DecodePuzzleScript.new())
	var wrong_mapping = {"L": "X", "F": "X", "Q": "X", "Z": "X", "N": "X", "V": "X", "J": "X", " ": " "}
	var result = puzzle.decode(wrong_mapping)
	assert_ne(result, "IT WAKES", "wrong mapping does not decode to plaintext")

func test_check_decoded_true_for_correct_mapping():
	var puzzle = autofree(DecodePuzzleScript.new())
	assert_true(puzzle.check_decoded(DecodePuzzleScript.CIPHER_KEY), "correct mapping passes check")

func test_check_decoded_false_for_incomplete_mapping():
	var puzzle = autofree(DecodePuzzleScript.new())
	assert_false(puzzle.check_decoded({"L": "I"}), "incomplete mapping fails check")
