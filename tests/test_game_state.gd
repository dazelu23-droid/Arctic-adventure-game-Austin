extends GutTest

const GameStateScript = preload("res://autoload/game_state.gd")

func test_set_flag_updates_value():
	var gs = autofree(GameStateScript.new())
	gs.set_flag("radio_tuned", true)
	assert_true(gs.get_flag("radio_tuned"), "radio_tuned should be true after set_flag")

func test_get_flag_defaults_false_for_unknown():
	var gs = autofree(GameStateScript.new())
	assert_false(gs.get_flag("nonexistent_flag"), "unknown flags default to false")

func test_facts_summary_lists_only_true_flags():
	var gs = autofree(GameStateScript.new())
	gs.set_flag("radio_tuned", true)
	var summary = gs.facts_summary()
	assert_true(summary.find("radio_tuned") != -1, "summary should mention radio_tuned")
	assert_true(summary.find("archive_unlocked") == -1, "summary should not mention false flags")

func test_facts_summary_handles_no_flags_true():
	var gs = autofree(GameStateScript.new())
	assert_eq(gs.facts_summary(), "The player has not discovered anything notable yet.", "default summary text")

func test_set_flag_emits_signal():
	var gs = autofree(GameStateScript.new())
	watch_signals(gs)
	gs.set_flag("archive_unlocked", true)
	assert_signal_emitted_with_parameters(gs, "flag_changed", ["archive_unlocked", true])

func test_reset_run_clears_puzzle_flags():
	var gs = autofree(GameStateScript.new())
	gs.set_flag("radio_tuned", true)
	gs.set_flag("archive_unlocked", true)
	gs.set_flag("signal_decoded", true)
	gs.reset_run()
	assert_false(gs.get_flag("radio_tuned"))
	assert_false(gs.get_flag("archive_unlocked"))
	assert_false(gs.get_flag("signal_decoded"))
