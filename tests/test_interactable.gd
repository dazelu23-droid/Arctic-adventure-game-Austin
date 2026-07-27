extends GutTest

const InteractableScript = preload("res://scripts/interactable.gd")

func test_set_player_in_range_updates_flag_true():
	var interactable = autofree(InteractableScript.new())
	interactable.set_player_in_range(true)
	assert_true(interactable.player_in_range, "flag set true")

func test_set_player_in_range_updates_flag_false():
	var interactable = autofree(InteractableScript.new())
	interactable.set_player_in_range(true)
	interactable.set_player_in_range(false)
	assert_false(interactable.player_in_range, "flag reset false")
