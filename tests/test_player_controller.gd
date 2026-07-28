extends GutTest

const PlayerControllerScript = preload("res://scripts/player_controller.gd")

func test_clamp_pitch_stays_within_limit_when_under():
	var result = PlayerControllerScript.clamp_pitch(0.0, 0.1, 1.0)
	assert_almost_eq(result, 0.1, 0.0001, "small delta within limit passes through")

func test_clamp_pitch_caps_at_positive_limit():
	var result = PlayerControllerScript.clamp_pitch(0.9, 0.5, 1.0)
	assert_eq(result, 1.0, "sum exceeding limit is capped at the limit")

func test_clamp_pitch_caps_at_negative_limit():
	var result = PlayerControllerScript.clamp_pitch(-0.9, -0.5, 1.0)
	assert_eq(result, -1.0, "sum below negative limit is capped at negative limit")

func test_can_start_jump_only_accepts_grounded_presses() -> void:
	assert_true(PlayerControllerScript.can_start_jump(true, true))
	assert_false(PlayerControllerScript.can_start_jump(false, true))

func test_jump_state_survives_launch_and_ends_without_boost() -> void:
	assert_true(PlayerControllerScript.should_keep_jump_active(true, true, false))
	assert_false(PlayerControllerScript.should_keep_jump_active(true, false, false))

func test_disabled_input_cancels_active_jump_state() -> void:
	assert_false(PlayerControllerScript.should_keep_jump_active(false, false, true))
