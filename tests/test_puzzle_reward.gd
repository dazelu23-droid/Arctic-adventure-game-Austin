extends GutTest

const RewardScript = preload("res://scripts/puzzle_reward.gd")

signal fake_solved

class FakeState:
	extends RefCounted
	var added: Array[String] = []

	func add_fragment(id: String) -> bool:
		if id in added:
			return false
		added.append(id)
		return true

func test_solved_awards_fragment_once() -> void:
	var reward := RewardScript.new()
	autofree(reward)
	var state := FakeState.new()
	reward.fragment_id = "radio_fragment"
	reward.state_override = state
	reward._on_solved()
	reward._on_solved()
	assert_eq(state.added, ["radio_fragment"])
