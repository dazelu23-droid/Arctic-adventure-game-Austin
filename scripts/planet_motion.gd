class_name PlanetMotion
extends RefCounted

static func radial_up(position: Vector3, center: Vector3) -> Vector3:
	var offset := position - center
	return Vector3.UP if offset.is_zero_approx() else offset.normalized()

static func tangent_direction(basis: Basis, input_dir: Vector2, up: Vector3) -> Vector3:
	var raw := basis * Vector3(input_dir.x, 0.0, input_dir.y)
	var tangent := raw - raw.project(up)
	return Vector3.ZERO if tangent.is_zero_approx() else tangent.normalized()

static func corrected_surface_position(position: Vector3, center: Vector3, minimum_radius: float) -> Vector3:
	var up := radial_up(position, center)
	return center + up * maxf(position.distance_to(center), minimum_radius)

static func jump_boost_remaining(
		is_grounded: bool, jump_started: bool, jump_held: bool,
		elapsed: float, max_hold: float) -> bool:
	return not is_grounded and jump_started and jump_held and elapsed < max_hold
