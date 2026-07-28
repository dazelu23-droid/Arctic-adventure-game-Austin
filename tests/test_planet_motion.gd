extends GutTest

const PlanetMotion = preload("res://scripts/planet_motion.gd")

func test_radial_up_points_away_from_center() -> void:
	assert_eq(PlanetMotion.radial_up(Vector3(0, 0, 10), Vector3.ZERO), Vector3.BACK)

func test_tangent_direction_has_no_radial_component() -> void:
	var direction := PlanetMotion.tangent_direction(Basis.IDENTITY, Vector2(1, 1), Vector3.UP)
	assert_almost_eq(direction.dot(Vector3.UP), 0.0, 0.0001)
	assert_almost_eq(direction.length(), 1.0, 0.0001)

func test_surface_correction_pushes_inside_position_out() -> void:
	var corrected := PlanetMotion.corrected_surface_position(Vector3(0, 0, 8), Vector3.ZERO, 10.0)
	assert_almost_eq(corrected.length(), 10.0, 0.0001)

func test_jump_boost_stops_on_release_or_limit() -> void:
	assert_true(PlanetMotion.jump_boost_remaining(false, true, true, 0.1, 0.22))
	assert_false(PlanetMotion.jump_boost_remaining(false, true, false, 0.1, 0.22))
	assert_false(PlanetMotion.jump_boost_remaining(false, true, true, 0.3, 0.22))
