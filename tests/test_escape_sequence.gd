extends GutTest

const EscapeSequenceScript = preload("res://ending/escape_sequence.gd")

func test_start_resets_timer_and_activates():
	var escape = autofree(EscapeSequenceScript.new())
	escape.time_limit = 75.0
	escape.start()
	assert_true(escape.is_active(), "active after start")
	assert_eq(escape.time_remaining, 75.0, "timer reset to time_limit")

func test_tick_counts_down_while_active():
	var escape = autofree(EscapeSequenceScript.new())
	escape.time_limit = 75.0
	escape.start()
	escape.tick(10.0)
	assert_eq(escape.time_remaining, 65.0, "timer decrements by delta")

func test_tick_emits_escape_failed_at_zero():
	var escape = autofree(EscapeSequenceScript.new())
	escape.time_limit = 5.0
	escape.start()
	watch_signals(escape)
	escape.tick(10.0)
	assert_signal_emitted(escape, "escape_failed", "escape_failed emitted when time runs out")
	assert_false(escape.is_active(), "no longer active after timeout")

func test_tick_does_nothing_when_inactive():
	var escape = autofree(EscapeSequenceScript.new())
	watch_signals(escape)
	escape.tick(10.0)
	assert_signal_not_emitted(escape, "escape_failed", "inactive escape sequence does not emit")

func test_player_reached_vehicle_emits_success_while_active():
	var escape = autofree(EscapeSequenceScript.new())
	escape.time_limit = 75.0
	escape.start()
	watch_signals(escape)
	escape.player_reached_vehicle()
	assert_signal_emitted(escape, "escape_succeeded", "success emitted when reaching vehicle in time")
	assert_false(escape.is_active(), "no longer active after success")
