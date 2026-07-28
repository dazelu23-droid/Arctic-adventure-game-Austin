# Blue Planet Treasure Hunt Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the flat station route with a spherical blue-planet exploration game featuring variable-height jumping, three puzzle-awarded map fragments, an inventory/hotbar, a surface compass, hidden treasure, and a victory screen.

**Architecture:** Pure helper functions hold spherical movement and compass math so GUT can test them without running a full physics scene. `GameState` owns durable run progression, puzzle reward adapters translate existing `solved` signals into fragments, and focused CanvasLayer scripts render hotbar/inventory/compass/victory state. A new `planet_world.tscn` composes the imported planet, player, puzzle landmarks, treasure, and UI.

**Tech Stack:** Godot 4.7.1, GDScript, CharacterBody3D, GUT, GLTF assets, Control/CanvasLayer UI.

## Global Constraints

- Preserve existing uncommitted work in `scripts/player_controller.gd` and the untracked blue-planet assets; inspect and extend it rather than overwriting it.
- The planet is centered at `Vector3.ZERO`; one exported gameplay radius is shared by player spawn, collisions, landmarks, treasure, and compass math.
- Space performs one variable-height radial jump: tap for a short hop, hold for a higher jump, release to stop boost, and never jump again before landing.
- The three puzzles are independent and each awards one unique fragment exactly once.
- The hotbar has three fixed numbered slots; fragments cannot be dropped, consumed, equipped, or reordered.
- The compass is unavailable before all fragments and points along the local tangent surface, never through the planet.
- The existing station scene and NPC content remain in the repository but are not the main scene.
- Use the Godot console executable at `C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe`.
- Run GUT with `--headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`.

---

### Task 1: Inventory and Run Progression

**Files:**
- Modify: `autoload/game_state.gd`
- Create: `tests/test_inventory.gd`
- Modify: `tests/test_game_state.gd`

**Interfaces:**
- Consumes: existing `GameState.set_flag(flag_name: String, value: bool = true)` and `get_flag(flag_name: String) -> bool`.
- Produces: `signal fragment_added(fragment_id: String)`, `signal map_completed`, `signal run_reset`, `const REQUIRED_FRAGMENTS: Array[String]`, `add_fragment(fragment_id: String) -> bool`, `has_fragment(fragment_id: String) -> bool`, `get_fragments() -> Array[String]`, `is_map_complete() -> bool`, and `reset_run() -> void`.

- [ ] **Step 1: Write failing inventory tests**

Create `tests/test_inventory.gd`:

```gdscript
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
```

- [ ] **Step 2: Run the new test and verify failure**

Run:

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_inventory.gd -gexit
```

Expected: FAIL because the fragment methods and signals do not exist.

- [ ] **Step 3: Implement progression in `game_state.gd`**

Keep the existing flag API and add:

```gdscript
signal fragment_added(fragment_id: String)
signal map_completed
signal run_reset

const REQUIRED_FRAGMENTS: Array[String] = [
	"radio_fragment",
	"archive_fragment",
	"decoder_fragment",
]

var fragments: Array[String] = []
var _map_completion_emitted := false

func add_fragment(fragment_id: String) -> bool:
	if fragment_id not in REQUIRED_FRAGMENTS or fragment_id in fragments:
		return false
	fragments.append(fragment_id)
	fragment_added.emit(fragment_id)
	if is_map_complete() and not _map_completion_emitted:
		_map_completion_emitted = true
		map_completed.emit()
	return true

func has_fragment(fragment_id: String) -> bool:
	return fragment_id in fragments

func get_fragments() -> Array[String]:
	return fragments.duplicate()

func is_map_complete() -> bool:
	return fragments.size() == REQUIRED_FRAGMENTS.size()

func reset_run() -> void:
	for key in flags:
		flags[key] = false
	fragments.clear()
	_map_completion_emitted = false
	run_reset.emit()
```

- [ ] **Step 4: Add reset assertions to `test_game_state.gd` and run both suites**

Add a test confirming `reset_run()` sets the three puzzle flags back to false. Run:

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_inventory.gd -gtest=res://tests/test_game_state.gd -gexit
```

Expected: PASS.

- [ ] **Step 5: Commit**

```powershell
git add autoload/game_state.gd tests/test_inventory.gd tests/test_game_state.gd
git commit -m "feat: add treasure map inventory progression"
```

### Task 2: Spherical Movement and Variable-Height Jumping

**Files:**
- Create: `scripts/planet_motion.gd`
- Modify: `scripts/player_controller.gd`
- Modify: `project.godot`
- Modify: `tests/test_player_controller.gd`
- Create: `tests/test_planet_motion.gd`

**Interfaces:**
- Consumes: planet center/radius passed by `enter_planet_mode(center: Vector3, radius: float)`.
- Produces: `PlanetMotion.radial_up(position, center) -> Vector3`, `tangent_direction(basis, input_dir, up) -> Vector3`, `corrected_surface_position(position, center, minimum_radius) -> Vector3`, and `jump_boost_remaining(is_grounded, pressed, held, elapsed, max_hold) -> bool`.
- Produces input action `jump` bound to Space and controller exports `jump_velocity: float = 5.5`, `jump_hold_acceleration: float = 14.0`, `jump_hold_time: float = 0.22`.

- [ ] **Step 1: Write failing pure-math tests**

Create `tests/test_planet_motion.gd`:

```gdscript
extends GutTest

const PlanetMotion = preload("res://scripts/planet_motion.gd")

func test_radial_up_points_away_from_center() -> void:
	assert_eq(PlanetMotion.radial_up(Vector3(0, 0, 10), Vector3.ZERO), Vector3.FORWARD)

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
```

Extend `tests/test_player_controller.gd` with an assertion that a static `can_start_jump(is_grounded: bool, just_pressed: bool) -> bool` accepts grounded presses and rejects airborne presses.

- [ ] **Step 2: Run tests and verify failure**

Run the two test files with GUT. Expected: FAIL because `planet_motion.gd` and `can_start_jump` do not exist.

- [ ] **Step 3: Implement `planet_motion.gd`**

```gdscript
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
```

- [ ] **Step 4: Extend the player controller**

Add the three jump exports, `_jump_elapsed`, `_jump_started`, and:

```gdscript
static func can_start_jump(is_grounded: bool, just_pressed: bool) -> bool:
	return is_grounded and just_pressed
```

In planet physics, compute `up` from `PlanetMotion.radial_up`, use `PlanetMotion.tangent_direction`, preserve radial velocity rather than replacing it every frame, and apply:

```gdscript
var grounded := is_on_floor()
if can_start_jump(grounded, Input.is_action_just_pressed("jump")):
	velocity += up_direction * jump_velocity
	_jump_elapsed = 0.0
	_jump_started = true
if PlanetMotion.jump_boost_remaining(
		grounded, _jump_started, Input.is_action_pressed("jump"),
		_jump_elapsed, jump_hold_time):
	velocity += up_direction * jump_hold_acceleration * delta
	_jump_elapsed += delta
else:
	_jump_started = false
velocity += -up_direction * planet_gravity * delta
```

Only correct positions inside `planet_radius + 0.9`; do not clamp airborne positions outside the surface. Add `jump` with `physical_keycode=32` to `project.godot`.

- [ ] **Step 5: Run movement tests**

Run `test_planet_motion.gd` and `test_player_controller.gd`. Expected: PASS.

- [ ] **Step 6: Commit**

```powershell
git add scripts/planet_motion.gd scripts/player_controller.gd project.godot tests/test_planet_motion.gd tests/test_player_controller.gd
git commit -m "feat: add spherical movement and variable jumping"
```

### Task 3: One-Time Puzzle Fragment Rewards

**Files:**
- Create: `scripts/puzzle_reward.gd`
- Create: `tests/test_puzzle_reward.gd`
- Modify: `scenes/puzzle/radio_rig.tscn`
- Modify: `scenes/puzzle/archive_lock.tscn`
- Modify: `scenes/puzzle/decoder_console.tscn`

**Interfaces:**
- Consumes: a sibling/assigned puzzle node exposing `signal solved`; `GameState.add_fragment(fragment_id)`.
- Produces: `@export var fragment_id: String`, `@export var puzzle_logic_path: NodePath`, and `_on_solved() -> void`.

- [ ] **Step 1: Write a failing reward test**

Create a fake state and puzzle signal in `tests/test_puzzle_reward.gd`; inject the state through a `state_override` property and assert two solve emissions add exactly one fragment.

```gdscript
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
	var state := FakeState.new()
	reward.fragment_id = "radio_fragment"
	reward.state_override = state
	reward._on_solved()
	reward._on_solved()
	assert_eq(state.added, ["radio_fragment"])
```

- [ ] **Step 2: Run test and verify failure**

Expected: FAIL because `puzzle_reward.gd` does not exist.

- [ ] **Step 3: Implement the reward adapter**

```gdscript
extends Node

@export var fragment_id: String
@export var puzzle_logic_path: NodePath
var state_override: Object

func _ready() -> void:
	var puzzle := get_node(puzzle_logic_path)
	puzzle.solved.connect(_on_solved)

func _on_solved() -> void:
	var state: Object = state_override if state_override != null else GameState
	state.add_fragment(fragment_id)
```

- [ ] **Step 4: Attach rewards to all puzzle scenes**

Add one `PuzzleReward` child to each scene pointing to `../PuzzleLogic`, with IDs `radio_fragment`, `archive_fragment`, and `decoder_fragment`. Ensure the radio rig also closes its overlay after solve, matching the other puzzle wrappers.

- [ ] **Step 5: Run reward and existing puzzle tests**

Expected: all PASS.

- [ ] **Step 6: Commit**

```powershell
git add scripts/puzzle_reward.gd tests/test_puzzle_reward.gd scenes/puzzle/radio_rig.tscn scenes/puzzle/archive_lock.tscn scenes/puzzle/decoder_console.tscn scripts/radio_rig.gd
git commit -m "feat: award map fragments from puzzles"
```

### Task 4: Hotbar and Inventory UI

**Files:**
- Create: `ui/treasure_hud.gd`
- Create: `ui/treasure_hud.tscn`
- Create: `tests/test_treasure_hud.gd`
- Modify: `project.godot`

**Interfaces:**
- Consumes: `GameState.fragment_added`, `run_reset`, `get_fragments()`, and input action `inventory`.
- Produces: `slot_index(fragment_id: String) -> int`, `refresh(fragments: Array[String]) -> void`, and inventory toggle behavior.

- [ ] **Step 1: Write failing slot-mapping tests**

```gdscript
extends GutTest

const HudScript = preload("res://ui/treasure_hud.gd")

func test_fragment_slots_are_stable() -> void:
	assert_eq(HudScript.slot_index("radio_fragment"), 0)
	assert_eq(HudScript.slot_index("archive_fragment"), 1)
	assert_eq(HudScript.slot_index("decoder_fragment"), 2)
	assert_eq(HudScript.slot_index("unknown"), -1)
```

- [ ] **Step 2: Run test and verify failure**

Expected: FAIL because the HUD script does not exist.

- [ ] **Step 3: Implement the HUD controller**

Create a `CanvasLayer` script with:

```gdscript
const SLOT_IDS: Array[String] = ["radio_fragment", "archive_fragment", "decoder_fragment"]

static func slot_index(fragment_id: String) -> int:
	return SLOT_IDS.find(fragment_id)

func refresh(fragments: Array[String]) -> void:
	for index in SLOT_IDS.size():
		var slot := %Hotbar.get_child(index) as Label
		slot.text = "%d\n%s" % [index + 1, "MAP" if SLOT_IDS[index] in fragments else "EMPTY"]
```

Connect `fragment_added` and `run_reset`, briefly tween a collected slot's scale/color, and toggle `%InventoryPanel` on the new `inventory` action. Use `PuzzleUI.set_open(self, visible, get_tree())` semantics adapted for the panel so movement and mouse capture are restored correctly.

- [ ] **Step 4: Build `treasure_hud.tscn`**

Use a bottom-centered `HBoxContainer` named `Hotbar` with three styled `Label` slots, a hidden centered `InventoryPanel` showing the three map pieces together, an instruction label `"[I] Inventory"`, and no external art requirement.

Add input action `inventory` bound to physical key `I` in `project.godot`.

- [ ] **Step 5: Run HUD test and headless scene load**

Run the HUD test, then:

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . --editor --quit
```

Expected: test PASS and no parser/missing-resource errors.

- [ ] **Step 6: Commit**

```powershell
git add ui/treasure_hud.gd ui/treasure_hud.tscn tests/test_treasure_hud.gd project.godot
git commit -m "feat: add map inventory and hotbar"
```

### Task 5: Surface Compass

**Files:**
- Create: `scripts/planet_compass.gd`
- Create: `ui/compass_ui.gd`
- Create: `ui/compass_ui.tscn`
- Create: `tests/test_planet_compass.gd`

**Interfaces:**
- Consumes: player transform, treasure global position, planet center, and `GameState.is_map_complete()`.
- Produces: `PlanetCompass.surface_direction(player_position, treasure_position, center, fallback) -> Vector3`, `signed_heading(forward, target, up) -> float`, and `CompassUI.configure(player: Node3D, treasure: Node3D, center: Vector3)`.

- [ ] **Step 1: Write failing compass math tests**

```gdscript
extends GutTest

const Compass = preload("res://scripts/planet_compass.gd")

func test_direction_is_tangent_to_player_surface() -> void:
	var direction := Compass.surface_direction(
		Vector3(0, 10, 0), Vector3(10, 0, 0), Vector3.ZERO, Vector3.FORWARD)
	assert_almost_eq(direction.dot(Vector3.UP), 0.0, 0.0001)
	assert_eq(direction, Vector3.RIGHT)

func test_degenerate_projection_preserves_fallback() -> void:
	var fallback := Vector3.FORWARD
	assert_eq(Compass.surface_direction(
		Vector3(0, 10, 0), Vector3(0, -10, 0), Vector3.ZERO, fallback), fallback)

func test_signed_heading_distinguishes_left_and_right() -> void:
	assert_almost_eq(
		Compass.signed_heading(Vector3.FORWARD, Vector3.RIGHT, Vector3.UP),
		-PI / 2.0, 0.0001)
```

- [ ] **Step 2: Run and verify failure**

Expected: FAIL because `planet_compass.gd` does not exist.

- [ ] **Step 3: Implement compass math**

```gdscript
class_name PlanetCompass
extends RefCounted

static func surface_direction(
		player_position: Vector3, treasure_position: Vector3,
		center: Vector3, fallback: Vector3) -> Vector3:
	var up := (player_position - center).normalized()
	var projected := (treasure_position - player_position).slide(up)
	return fallback if projected.is_zero_approx() else projected.normalized()

static func signed_heading(forward: Vector3, target: Vector3, up: Vector3) -> float:
	return forward.signed_angle_to(target, up)
```

- [ ] **Step 4: Implement compass UI**

Build a top-center compass strip with an arrow label and status label. `configure` stores references. On `_process`, hide the layer until `GameState.is_map_complete()`, update the arrow rotation from `signed_heading`, preserve `_last_direction` for degenerate projections, and display `"TREASURE NEAR"` within 3 meters.

- [ ] **Step 5: Run tests and scene import check**

Expected: PASS and no resource errors.

- [ ] **Step 6: Commit**

```powershell
git add scripts/planet_compass.gd ui/compass_ui.gd ui/compass_ui.tscn tests/test_planet_compass.gd
git commit -m "feat: add spherical treasure compass"
```

### Task 6: Treasure Discovery and Victory

**Files:**
- Create: `scripts/treasure_site.gd`
- Create: `scenes/treasure/treasure_site.tscn`
- Create: `ui/victory_screen.gd`
- Create: `ui/victory_screen.tscn`
- Create: `tests/test_treasure_site.gd`

**Interfaces:**
- Consumes: bodies in group `player`, `GameState.is_map_complete()`, `GameState.set_flag("treasure_found")`, and `GameState.reset_run()`.
- Produces: `signal treasure_found`, `can_discover(map_complete: bool, already_found: bool) -> bool`.

- [ ] **Step 1: Write failing treasure gate tests**

```gdscript
extends GutTest

const TreasureScript = preload("res://scripts/treasure_site.gd")

func test_discovery_requires_complete_map_and_unfound_treasure() -> void:
	assert_false(TreasureScript.can_discover(false, false))
	assert_true(TreasureScript.can_discover(true, false))
	assert_false(TreasureScript.can_discover(true, true))
```

- [ ] **Step 2: Run and verify failure**

Expected: FAIL because the treasure script does not exist.

- [ ] **Step 3: Implement treasure site**

Create a `Node3D` root with a concealed chest mesh, `Area3D`, prompt, and:

```gdscript
signal treasure_found

static func can_discover(map_complete: bool, already_found: bool) -> bool:
	return map_complete and not already_found

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and can_discover(
			GameState.is_map_complete(), GameState.get_flag("treasure_found")):
		%Chest.visible = true
		GameState.set_flag("treasure_found")
		treasure_found.emit()
```

- [ ] **Step 4: Implement victory overlay**

Create a hidden full-screen `CanvasLayer` with title `"TREASURE FOUND!"`, Restart, and Quit. Connect treasure signal to `show_victory()`. Restart calls `GameState.reset_run()` then reloads the current scene; Quit calls `get_tree().quit()`.

- [ ] **Step 5: Run treasure tests and import check**

Expected: PASS and no missing resources.

- [ ] **Step 6: Commit**

```powershell
git add scripts/treasure_site.gd scenes/treasure/treasure_site.tscn ui/victory_screen.gd ui/victory_screen.tscn tests/test_treasure_site.gd
git commit -m "feat: add hidden treasure and victory flow"
```

### Task 7: Compose the Blue Planet World

**Files:**
- Create: `scenes/planet_world.gd`
- Create: `scenes/planet_world.tscn`
- Modify: `project.godot`
- Modify: `tests/test_smoke.gd`
- Delete: `tools/_inspect_planet.gd`
- Delete: `tools/_inspect_planet.gd.uid`
- Add existing: `assets/models/blue_planet.gltf`
- Add existing: `assets/models/blue_planet_Atlas.png`

**Interfaces:**
- Consumes: all components from Tasks 1–6 and existing packed puzzle/player scenes.
- Produces: exported `planet_radius: float`, `surface_transform(direction: Vector3, altitude: float = 0.0) -> Transform3D`, and main scene `res://scenes/planet_world.tscn`.

- [ ] **Step 1: Extend the smoke test to load the new world**

```gdscript
func test_planet_world_loads() -> void:
	var scene := load("res://scenes/planet_world.tscn") as PackedScene
	assert_not_null(scene)
	var world := scene.instantiate()
	add_child_autofree(world)
	assert_not_null(world.get_node("Planet"))
	assert_not_null(world.get_node("Player"))
	assert_not_null(world.get_node("Landmarks/RadioRig"))
	assert_not_null(world.get_node("TreasureSite"))
```

- [ ] **Step 2: Run smoke test and verify failure**

Expected: FAIL because `planet_world.tscn` does not exist.

- [ ] **Step 3: Implement world placement**

In `planet_world.gd`, define:

```gdscript
@export var planet_radius := 20.0

func surface_transform(direction: Vector3, altitude: float = 0.0) -> Transform3D:
	var up := direction.normalized()
	var forward := Vector3.FORWARD.slide(up).normalized()
	if forward.is_zero_approx():
		forward = Vector3.RIGHT.slide(up).normalized()
	var basis := Basis.looking_at(forward, up)
	return Transform3D(basis, up * (planet_radius + altitude))
```

On `_ready`, call `player.enter_planet_mode(Vector3.ZERO, planet_radius)`, configure the compass, and connect treasure to victory.

- [ ] **Step 4: Build `planet_world.tscn`**

Compose:

- `Planet` as `StaticBody3D` containing the scaled `blue_planet.gltf` and a `SphereShape3D` collision at radius `20`.
- Player at direction `(0, 1, 0)` and altitude `1`.
- Radio at normalized `(1, 0.35, 0.1)`.
- Archive at normalized `(-0.4, 0.25, 1)`.
- Decoder at normalized `(0.1, -0.25, -1)`.
- Puzzle clue labels/props beside their matching landmarks, including radio frequency `47.3`, archive code `3719`, and decoder key `L=I F=T Q=W Z=A N=K V=E J=S`.
- Treasure at normalized `(-1, -0.2, -0.35)`, away from spawn and landmarks.
- A `WorldEnvironment`, directional light, and star-colored background.
- Instances of `TreasureHUD`, `CompassUI`, and `VictoryScreen`.

Scale the imported planet mesh so its visible radius matches the collision radius, using the output of `tools/_inspect_planet.gd`; then remove that temporary inspection script.

- [ ] **Step 5: Set the main scene and run headless validation**

Set `run/main_scene="res://scenes/planet_world.tscn"`. Run:

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . --editor --quit
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Expected: project imports cleanly and all tests PASS.

- [ ] **Step 6: Commit**

```powershell
git add assets/models/blue_planet.gltf assets/models/blue_planet_Atlas.png scenes/planet_world.gd scenes/planet_world.tscn project.godot tests/test_smoke.gd
git rm tools/_inspect_planet.gd tools/_inspect_planet.gd.uid
git commit -m "feat: make blue planet the explorable world"
```

Do not add `drive-download-20260728T172426Z-1-001.zip`; it is a source archive, not a runtime asset.

### Task 8: Full Verification and Gameplay Tuning

**Files:**
- Modify if required by observed behavior: `scripts/player_controller.gd`
- Modify if required by observed behavior: `scenes/planet_world.tscn`
- Modify if required by observed behavior: `ui/treasure_hud.tscn`
- Modify if required by observed behavior: `ui/compass_ui.tscn`

**Interfaces:**
- Consumes: the complete game.
- Produces: verified acceptance behavior; no new public API.

- [ ] **Step 1: Run the complete automated suite**

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Expected: all tests PASS, zero parser errors, zero leaked-node failures.

- [ ] **Step 2: Launch and traverse the whole planet**

Run:

```powershell
& 'C:\Users\Oit-Student\Downloads\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64.exe' --path .
```

Walk over a pole and around the planet. Verify camera orientation is stable, the player remains outside collision, and all landmarks stand upright relative to their local surface.

- [ ] **Step 3: Verify variable-height jumping**

Tap Space and record the approximate peak altitude; hold Space through the boost window and confirm a visibly higher peak. Release early and confirm intermediate height. Attempt Space repeatedly in midair and confirm no extra launch.

- [ ] **Step 4: Verify the complete treasure loop**

Solve the three landmarks in a non-scripted order. Confirm exactly one hotbar slot fills per puzzle, inventory opens/closes with `I`, compass remains hidden through two fragments, activates on the third, points along the surface, enters the near state, and treasure triggers victory.

- [ ] **Step 5: Tune only measured failures and rerun validation**

If a manual check fails, adjust only the related exported values or placement transforms, add a regression test for logic changes, rerun the full suite, and repeat the relevant manual check.

- [ ] **Step 6: Commit verified tuning**

If tuning changed files:

```powershell
git add scripts/player_controller.gd scenes/planet_world.tscn ui/treasure_hud.tscn ui/compass_ui.tscn tests
git commit -m "fix: tune blue planet exploration"
```

If no files changed, do not create an empty commit.
