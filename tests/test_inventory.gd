extends GutTest

const GameStateScript = preload("res://autoload/game_state.gd")
var state: Node

func before_each() -> void:
	state = GameStateScript.new()
	add_child_autofree(state)

func test_accepts_each_required_fragment_once() -> void:
	assert_true(state.add_fragment("radio_fragment"))
	assert_false(state.add_fragment("radio_fragment"))
	assert_eq(state.get_fragments(), ["radio_fragment"])

func test_rejects_unknown_fragment() -> void:
	assert_false(state.add_fragment("fake_fragment"))
	assert_true(state.get_fragments().is_empty())

func test_direct_and_reflective_fragment_access_cannot_mutate_inventory() -> void:
	state.add_fragment("radio_fragment")
	var direct_snapshot = state.fragments
	direct_snapshot.clear()
	var reflective_snapshot = state.get("fragments")
	reflective_snapshot.append("decoder_fragment")
	assert_true(state.has_fragment("radio_fragment"))
	assert_eq(state.get_fragments(), ["radio_fragment"])
	assert_false(state.is_map_complete())

func test_map_completes_once_after_all_three() -> void:
	watch_signals(state)
	state.add_fragment("radio_fragment")
	state.add_fragment("archive_fragment")
	assert_false(state.is_map_complete())
	state.add_fragment("decoder_fragment")
	assert_true(state.is_map_complete())
	assert_signal_emit_count(state, "map_completed", 1)
	state.add_fragment("decoder_fragment")
	assert_signal_emit_count(state, "map_completed", 1)

func test_reset_clears_fragments_and_completion() -> void:
	state.add_fragment("radio_fragment")
	state.add_fragment("archive_fragment")
	state.add_fragment("decoder_fragment")
	state.reset_run()
	assert_true(state.get_fragments().is_empty())
	assert_false(state.is_map_complete())
