# Signal from the Deep Field Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the small, complete first-person adventure game described in `docs/superpowers/specs/2026-07-23-signal-from-the-deep-field-design.md` — one station scene, two Ollama-backed NPCs, three escalating logic puzzles, and a reveal + escape ending.

**Architecture:** Godot 4.7 project in GDScript. Two autoload singletons (`GameState` for shared boolean progress flags, `OllamaClient` for the local-LLM HTTP calls) sit underneath everything else. Puzzles and NPCs are self-contained scene+script pairs that only touch the rest of the game through `GameState` flags and signals — nothing reaches into another puzzle's or NPC's internals directly.

**Tech Stack:** Godot 4.7 (stable), GDScript, GUT (Godot Unit Test addon) for automated tests, Ollama (`llama3.1:8b-instruct`) via its local REST API, the `godot-ai` MCP server already available in this environment for editor-side operations.

## Global Constraints

- Engine: Godot **4.7 stable**, GDScript only — no C#.
- `winget` is disabled by Group Policy on this machine — do not use it for anything. Install Godot and Ollama via direct download instead (see Task 1).
- Perspective: 3D first-person (`CharacterBody3D` player, mouse-look camera, WASD movement).
- Art: greybox/primitives for environment and puzzle objects. Both NPCs use the placeholder mesh `res://assets/models/medieval_civilian_3.glb` (already committed).
- NPC dialogue model: `llama3.1:8b-instruct` (fallback `qwen2.5:7b-instruct`), called via `http://localhost:11434/api/chat`.
- Project root: `C:\Users\Oit-student\signal-from-the-deep-field` (git repo already initialized, 2 commits so far: design doc, placeholder model).
- No combat/enemy AI beyond the scripted escape beat. No inventory/key-item system beyond boolean flags. No save/load system. No cloud/remote LLM fallback.
- **Tooling note:** this plan uses the `godot-ai` MCP server (already available in this environment) for Godot-editor-side operations — creating the project, registering autoloads and input actions, building scene node trees, running the project, and taking screenshots. Those tool schemas are deferred; call `ToolSearch("select:<tool_name>")` before first use of each one. Where a step says "use `mcp__godot-ai__X`", the intent, target path/node, and expected outcome given in that step are fixed — the exact call shape comes from the tool's fetched schema. Everything else (GDScript file contents, test code, exact values) is written out in full below and must be used as-is.
- Automated tests use the **GUT** addon (github.com/bitwes/Gut), installed in Task 1, run headlessly via `tools/godot.ps1`. If the `godot-ai` MCP server's own `test_run`/`test_manage` tools already wrap GUT (or an equivalent runner) in this environment, prefer those tools over the raw CLI command shown below — the test file contents and assertions are what matter, not which runner invokes them.

---

### Task 1: Install Godot, Ollama, and the GUT test addon

**Files:**
- Create: `tools/godot.ps1`

**Interfaces:**
- Produces: `tools/godot.ps1` — a PowerShell wrapper that resolves the installed Godot executable and forwards all arguments and the exit code. Every later task that runs Godot headlessly (tests, smoke checks) calls it as `powershell -File tools/godot.ps1 <args>`.

- [ ] **Step 1: Place the Godot 4.7 executable in a stable location**

`winget` is disabled by Group Policy on this machine, so Godot is not installed via a package manager. A portable executable, `Godot_v4.7.1-stable_win64.exe`, already exists in `C:\Users\Oit-student\Downloads`. Move it (don't copy — avoid leaving two copies) to a stable per-user location outside the repo:

```powershell
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\Programs\Godot" | Out-Null
Move-Item "C:\Users\Oit-student\Downloads\Godot_v4.7.1-stable_win64.exe" "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.1-stable_win64.exe" -Force
```
Expected: the file exists at `$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.1-stable_win64.exe` and no longer in Downloads.

- [ ] **Step 2: Install Ollama via direct download**

Download the official Windows installer directly from ollama.com (not winget) and run it:

```powershell
Invoke-WebRequest -Uri "https://ollama.com/download/OllamaSetup.exe" -OutFile "$env:TEMP\OllamaSetup.exe"
Start-Process -FilePath "$env:TEMP\OllamaSetup.exe" -ArgumentList "/VERYSILENT /NORESTART" -Wait
```
Expected: the process exits without error and `Get-Command ollama` resolves afterward (the installer adds it to PATH and starts the background service). If the installer opens an interactive window instead of installing silently (the `/VERYSILENT` flag isn't guaranteed to be honored by every installer build), stop and report back — ask the user to run `$env:TEMP\OllamaSetup.exe` themselves via the `!` prefix in chat, then continue once `Get-Command ollama` succeeds.

- [ ] **Step 3: Pull the NPC dialogue model**

Run:
```powershell
ollama pull llama3.1:8b-instruct
```
Expected: download completes; `ollama list` includes `llama3.1:8b-instruct`.

- [ ] **Step 4: Write the Godot launcher wrapper**

Create `C:\Users\Oit-student\signal-from-the-deep-field\tools\godot.ps1`:

```powershell
param([Parameter(ValueFromRemainingArguments=$true)] $Args)

function Resolve-Godot {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $stable = Get-ChildItem "$env:LOCALAPPDATA\Programs\Godot" -Filter "Godot*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($stable) { return $stable.FullName }
    $linked = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Links" -Filter "Godot*.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($linked) { return $linked.FullName }
    throw "Godot executable not found. Re-run Task 1 Step 1."
}

$godotPath = Resolve-Godot
& $godotPath @Args
exit $LASTEXITCODE
```

- [ ] **Step 5: Verify the wrapper resolves Godot**

Run:
```powershell
powershell -File tools/godot.ps1 --version
```
Expected: prints a version string starting with `4.7`.

- [ ] **Step 6: Verify Ollama serves the model over HTTP**

Run:
```powershell
Invoke-RestMethod -Uri "http://localhost:11434/api/chat" -Method Post -ContentType "application/json" -Body '{"model":"llama3.1:8b-instruct","messages":[{"role":"user","content":"Say hello in five words or fewer."}],"stream":false}'
```
Expected: a JSON object with a `message.content` field containing text. If it fails to connect, run `ollama serve` in a separate terminal first, then retry.

- [ ] **Step 7: Commit**

```bash
git add tools/godot.ps1
git commit -m "Add Godot launcher wrapper for headless CLI use"
```

---

### Task 2: Godot project scaffold + GUT addon

**Files:**
- Create: `project.godot`
- Create: `addons/gut/` (via clone, not hand-written)
- Create: `scenes/station.tscn` (empty placeholder root scene)
- Modify: `.gitignore`

**Interfaces:**
- Produces: a loadable Godot 4.7 project at the repo root, with input actions `move_forward` (W), `move_back` (S), `move_left` (A), `move_right` (D), `interact` (E) registered, `run/main_scene` set to `res://scenes/station.tscn`, and the GUT plugin enabled so later tasks can add `tests/*.gd` files and run them.

- [ ] **Step 1: Create the Godot project**

Use `mcp__godot-ai__project_manage` (fetch its schema via `ToolSearch("select:project_manage")` first) to create a new Godot 4.7 project named "Signal from the Deep Field" at the worktree root, GDScript as the scripting language, Forward+ renderer.

Expected: `project.godot` exists at the repo root and `mcp__godot-ai__editor_state` reports the project as open/ready.

- [ ] **Step 2: Register input actions**

Use `mcp__godot-ai__input_map_manage` (`ToolSearch("select:input_map_manage")`) to add these actions:
- `move_forward` → key `W`
- `move_back` → key `S`
- `move_left` → key `A`
- `move_right` → key `D`
- `interact` → key `E`

Expected: `input_map_manage` (op `list`) shows all five actions with their bound keys.

- [ ] **Step 3: Create the placeholder main scene**

Use `mcp__godot-ai__scene_manage` (`ToolSearch("select:scene_manage")`) to create `res://scenes/station.tscn` with a single root `Node3D` named `Station`, and set it as `run/main_scene` in project settings (via `project_manage`).

Expected: `res://scenes/station.tscn` exists; opening the project runs it with no errors (an empty gray viewport is correct at this stage).

- [ ] **Step 4: Install the GUT addon**

Run:
```powershell
git clone --depth 1 https://github.com/bitwes/Gut.git tools/_gut_download
Copy-Item -Recurse -Force tools/_gut_download/addons/gut addons/gut
Remove-Item -Recurse -Force tools/_gut_download
```
Expected: `addons/gut/plugin.cfg` exists.

- [ ] **Step 5: Enable the GUT plugin**

Use `mcp__godot-ai__project_manage` (op `settings_set` or equivalent — check the fetched schema) to enable the plugin at `res://addons/gut/plugin.cfg`, equivalent to adding to `project.godot`:
```
[editor_plugins]

enabled=PackedStringArray("res://addons/gut/plugin.cfg")
```

Expected: `project.godot` contains that `[editor_plugins]` section.

- [ ] **Step 6: Create an empty tests folder and prove the runner works**

Create `tests/test_smoke.gd`:
```gdscript
extends GutTest

func test_true_is_true():
	assert_true(true, "sanity check")
```

Run:
```powershell
powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1
```
Expected: output reports 1 test, 1 pass, 0 fail; process exits 0.

- [ ] **Step 7: Update .gitignore for Godot-specific files**

Append to `.gitignore`:
```
.godot/
*.translation
```

- [ ] **Step 8: Commit**

```bash
git add project.godot addons/gut scenes/station.tscn tests/test_smoke.gd .gitignore
git commit -m "Scaffold Godot project, input map, and GUT test runner"
```

---

### Task 3: GameState autoload

**Files:**
- Create: `autoload/game_state.gd`
- Create: `tests/test_game_state.gd`
- Modify: `project.godot` (register autoload)

**Interfaces:**
- Produces: global singleton `GameState` exposing
  `set_flag(flag_name: String, value: bool = true) -> void`,
  `get_flag(flag_name: String) -> bool`,
  `facts_summary() -> String`,
  `signal flag_changed(flag_name: String, value: bool)`.
  Later tasks (puzzles, NPC dialogue, ending) call these exact names.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_game_state.gd`:
```gdscript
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://autoload/game_state.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `autoload/game_state.gd`:
```gdscript
extends Node

signal flag_changed(flag_name: String, value: bool)

var flags: Dictionary = {
	"radio_tuned": false,
	"archive_unlocked": false,
	"signal_decoded": false,
	"told_by_operator_about_frequency": false,
}

func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)

func get_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

func facts_summary() -> String:
	var known: Array[String] = []
	for key in flags:
		if flags[key]:
			known.append(key)
	if known.is_empty():
		return "The player has not discovered anything notable yet."
	return "Facts the player has already discovered: " + ", ".join(known) + "."
```

- [ ] **Step 4: Register the autoload**

Use `mcp__godot-ai__autoload_manage` (`ToolSearch("select:autoload_manage")`) to register `GameState` → `res://autoload/game_state.gd`, equivalent to this `project.godot` section:
```
[autoload]

GameState="*res://autoload/game_state.gd"
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: 5 new tests (6 total with smoke test) all PASS, exit code 0.

- [ ] **Step 6: Commit**

```bash
git add autoload/game_state.gd tests/test_game_state.gd project.godot
git commit -m "Add GameState autoload for shared progress flags"
```

---

### Task 4: OllamaClient autoload

**Files:**
- Create: `autoload/ollama_client.gd`
- Create: `tests/test_ollama_client.gd`
- Modify: `project.godot` (register autoload)

**Interfaces:**
- Consumes: nothing from earlier tasks.
- Produces: global singleton `OllamaClient` exposing
  `static func build_payload(model: String, system_prompt: String, history: Array) -> Dictionary`,
  `static func parse_response(body_text: String) -> String`,
  `func send_message(system_prompt: String, history: Array) -> Dictionary` — an `await`-able coroutine returning `{"ok": true, "text": String}` on success or `{"ok": false, "reason": String}` on failure. Task 6 (`npc_dialogue.gd`) is the sole consumer of `send_message`.
- **Constraint:** `OllamaClient` holds exactly one `HTTPRequest` node, so only one `send_message` call may be in flight at a time. This is safe because the game only ever has one dialogue box open at once.

- [ ] **Step 1: Write the failing tests (pure functions only — no live network)**

Create `tests/test_ollama_client.gd`:
```gdscript
extends GutTest

const OllamaClientScript = preload("res://autoload/ollama_client.gd")

func test_build_payload_includes_system_prompt_first():
	var payload = OllamaClientScript.build_payload("llama3.1:8b-instruct", "You are Nils.", [])
	assert_eq(payload["model"], "llama3.1:8b-instruct", "model name passed through")
	assert_eq(payload["messages"][0], {"role": "system", "content": "You are Nils."}, "system prompt is first message")
	assert_false(payload["stream"], "stream must be false for a single response")

func test_build_payload_appends_history_after_system():
	var history = [{"role": "user", "content": "Hello"}, {"role": "assistant", "content": "Hi there."}]
	var payload = OllamaClientScript.build_payload("llama3.1:8b-instruct", "sys", history)
	assert_eq(payload["messages"].size(), 3, "system + 2 history entries")
	assert_eq(payload["messages"][1], history[0], "history preserved in order")

func test_parse_response_extracts_message_content():
	var body = JSON.stringify({"message": {"role": "assistant", "content": "Hello there."}, "done": true})
	assert_eq(OllamaClientScript.parse_response(body), "Hello there.", "extracts content field")

func test_parse_response_returns_empty_on_malformed_json():
	assert_eq(OllamaClientScript.parse_response("not json"), "", "malformed JSON yields empty string")

func test_parse_response_returns_empty_when_message_missing():
	var body = JSON.stringify({"done": true})
	assert_eq(OllamaClientScript.parse_response(body), "", "missing message field yields empty string")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://autoload/ollama_client.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `autoload/ollama_client.gd`:
```gdscript
extends Node

const OLLAMA_URL := "http://localhost:11434/api/chat"
const MODEL_NAME := "llama3.1:8b-instruct"

var http_request: HTTPRequest

func _ready() -> void:
	http_request = HTTPRequest.new()
	add_child(http_request)

static func build_payload(model: String, system_prompt: String, history: Array) -> Dictionary:
	var messages: Array = [{"role": "system", "content": system_prompt}]
	for entry in history:
		messages.append(entry)
	return {
		"model": model,
		"messages": messages,
		"stream": false,
	}

static func parse_response(body_text: String) -> String:
	var json := JSON.new()
	var err := json.parse(body_text)
	if err != OK:
		return ""
	var data = json.data
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	var message = data.get("message", {})
	if typeof(message) != TYPE_DICTIONARY:
		return ""
	return message.get("content", "")

func send_message(system_prompt: String, history: Array) -> Dictionary:
	var payload := build_payload(MODEL_NAME, system_prompt, history)
	var body := JSON.stringify(payload)
	var headers := ["Content-Type: application/json"]
	var err := http_request.request(OLLAMA_URL, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		return {"ok": false, "reason": "could_not_start_request"}
	var completion: Array = await http_request.request_completed
	var result: int = completion[0]
	var response_code: int = completion[1]
	var body_bytes: PackedByteArray = completion[3]
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return {"ok": false, "reason": "http_error_%d" % response_code}
	var text := parse_response(body_bytes.get_string_from_utf8())
	if text.is_empty():
		return {"ok": false, "reason": "empty_or_unparsable_response"}
	return {"ok": true, "text": text}
```

- [ ] **Step 4: Register the autoload**

Use `mcp__godot-ai__autoload_manage` to register `OllamaClient` → `res://autoload/ollama_client.gd`.

- [ ] **Step 5: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS, exit code 0.

- [ ] **Step 6: Manual verification against the live model**

With Ollama running (Task 1), temporarily call `OllamaClient.send_message("You are a helpful assistant.", [{"role": "user", "content": "Reply with exactly the word: pong"}])` from a scratch scene or the Godot remote debugger console.
Expected: returns `{"ok": true, "text": "..."}` containing "pong" (allow for minor phrasing variance).

- [ ] **Step 7: Commit**

```bash
git add autoload/ollama_client.gd tests/test_ollama_client.gd project.godot
git commit -m "Add OllamaClient autoload for local LLM chat requests"
```

---

### Task 5: Player controller

**Files:**
- Create: `scripts/player_controller.gd`
- Create: `tests/test_player_controller.gd`
- Create/Modify: `scenes/player/player.tscn`

**Interfaces:**
- Produces: `player.tscn` root node `Player` (`CharacterBody3D`) with script `player_controller.gd`, child `Camera3D`. Group membership: `Player` node must be in group `"player"` (Task 6's `interactable.gd` checks `body.is_in_group("player")`).
- Produces pure helper: `static func clamp_pitch(current: float, delta: float, limit: float) -> float`.

- [ ] **Step 1: Write the failing test**

Create `tests/test_player_controller.gd`:
```gdscript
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/player_controller.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/player_controller.gd`:
```gdscript
extends CharacterBody3D

@export var move_speed: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var pitch_limit_degrees: float = 85.0

@onready var camera: Camera3D = $Camera3D

var pitch: float = 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch = clamp_pitch(pitch, -event.relative.y * mouse_sensitivity, deg_to_rad(pitch_limit_degrees))
		camera.rotation.x = pitch

static func clamp_pitch(current: float, delta: float, limit: float) -> float:
	return clamp(current + delta, -limit, limit)

func _physics_process(_delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	move_and_slide()
```

- [ ] **Step 4: Build `player.tscn`**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` (`ToolSearch("select:scene_manage,node_create")`) to create `res://scenes/player/player.tscn`:
- Root: `CharacterBody3D` named `Player`, script `res://scripts/player_controller.gd`, added to group `"player"`
- Child: `CollisionShape3D` with a `CapsuleShape3D` (height 1.8, radius 0.4)
- Child: `Camera3D` named `Camera3D` at local position `(0, 1.6, 0)`, `current = true`

Expected: `mcp__godot-ai__scene_get_hierarchy` on `player.tscn` shows this tree.

- [ ] **Step 5: Run test to verify it passes**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 6: Manual playtest**

Instance `player.tscn` as a child of `station.tscn`'s root, run the project (`mcp__godot-ai__project_run` or the Godot editor's Play button).
Expected: WASD moves the player smoothly across the floor, mouse look rotates the camera, and looking straight up/down stops at roughly ±85° without flipping past vertical.

- [ ] **Step 7: Commit**

```bash
git add scripts/player_controller.gd tests/test_player_controller.gd scenes/player/player.tscn scenes/station.tscn
git commit -m "Add first-person player controller"
```

---

### Task 6: Interactable base + interaction prompt

**Files:**
- Create: `scripts/interactable.gd`
- Create: `tests/test_interactable.gd`
- Create: `ui/interact_prompt.tscn`

**Interfaces:**
- Consumes: input action `"interact"` (Task 2), group `"player"` (Task 5).
- Produces: `interactable.gd` attached to an `Area3D` node, exposing `signal interacted`, `var player_in_range: bool`, `func set_player_in_range(value: bool) -> void`. Expects a sibling node named `InteractPrompt` under the same parent for showing/hiding the prompt. Tasks 8, 9, 10, 11, 12 (NPCs and puzzles) all use this same `Area3D` + script pattern.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_interactable.gd`:
```gdscript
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/interactable.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/interactable.gd`:
```gdscript
extends Area3D

signal interacted

@export var prompt_text: String = "Talk"

var player_in_range: bool = false

@onready var prompt: Node = get_node_or_null("../InteractPrompt")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_prompt_visibility()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		set_player_in_range(true)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		set_player_in_range(false)

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	_update_prompt_visibility()

func _update_prompt_visibility() -> void:
	if prompt:
		prompt.visible = player_in_range

func _unhandled_input(event: InputEvent) -> void:
	if player_in_range and event.is_action_pressed("interact"):
		interacted.emit()
```

- [ ] **Step 4: Build the interact prompt scene**

Use `mcp__godot-ai__scene_manage` to create `res://ui/interact_prompt.tscn`: root `Label3D` named `InteractPrompt`, text `"[E] Talk"`, `billboard = Label3D.BILLBOARD_ENABLED`, `visible = false` by default, positioned at local `(0, 2.0, 0)`.

- [ ] **Step 5: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 6: Commit**

```bash
git add scripts/interactable.gd tests/test_interactable.gd ui/interact_prompt.tscn
git commit -m "Add shared interactable base and floating interact prompt"
```

---

### Task 7: NPC dialogue system + dialogue box UI

**Files:**
- Create: `scripts/npc_dialogue.gd`
- Create: `tests/test_npc_dialogue.gd`
- Create: `ui/dialogue_box.tscn` + `ui/dialogue_box.gd`

**Interfaces:**
- Consumes: `OllamaClient.send_message(system_prompt: String, history: Array) -> Dictionary` (Task 4), `GameState.facts_summary() -> String` (Task 3).
- Produces: `npc_dialogue.gd` attached as a child `Node` of each NPC, exposing `@export var base_persona: String`, `func send_player_message(text: String) -> void`, `signal npc_replied(text: String)`, `signal npc_unavailable(reason: String)`. Tasks 8 and 9 set `base_persona` per NPC and connect `npc_replied`/`npc_unavailable` to the shared `dialogue_box.tscn` UI.

- [ ] **Step 1: Write the failing tests (pure functions only)**

Create `tests/test_npc_dialogue.gd`:
```gdscript
extends GutTest

const NpcDialogueScript = preload("res://scripts/npc_dialogue.gd")

func test_append_and_trim_adds_entry():
	var history = []
	var result = NpcDialogueScript.append_and_trim(history, {"role": "user", "content": "hi"}, 8)
	assert_eq(result.size(), 1, "entry appended")
	assert_eq(result[0], {"role": "user", "content": "hi"}, "entry content preserved")

func test_append_and_trim_keeps_within_max_turns():
	var history = []
	for i in range(20):
		history = NpcDialogueScript.append_and_trim(history, {"role": "user", "content": str(i)}, 8)
	assert_eq(history.size(), 16, "capped at max_turns * 2 entries")
	assert_eq(history[0]["content"], "4", "oldest entries dropped, keeps most recent")

func test_build_system_prompt_includes_persona_and_facts():
	var prompt = NpcDialogueScript.build_system_prompt("You are Nils, the researcher.", "Facts the player has already discovered: radio_tuned.")
	assert_true(prompt.find("Nils") != -1, "persona text included")
	assert_true(prompt.find("radio_tuned") != -1, "facts summary included")
	assert_true(prompt.find("Never mention that you are an AI") != -1, "shared constraint included")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/npc_dialogue.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/npc_dialogue.gd`:
```gdscript
extends Node

signal npc_replied(text: String)
signal npc_unavailable(reason: String)

@export var npc_name: String = ""
@export var base_persona: String = ""
@export var max_history_turns: int = 8

var history: Array[Dictionary] = []

static func append_and_trim(history: Array, entry: Dictionary, max_turns: int) -> Array:
	var updated := history.duplicate()
	updated.append(entry)
	var max_entries := max_turns * 2
	if updated.size() > max_entries:
		updated = updated.slice(updated.size() - max_entries, updated.size())
	return updated

static func build_system_prompt(persona: String, facts_summary: String) -> String:
	return "%s\n\n%s\n\nStay in character at all times. Never mention that you are an AI or a language model. Keep responses concise, no more than three sentences." % [persona, facts_summary]

func send_player_message(text: String) -> void:
	history = append_and_trim(history, {"role": "user", "content": text}, max_history_turns)
	var facts := GameState.facts_summary()
	var system_prompt := build_system_prompt(base_persona, facts)
	var result: Dictionary = await OllamaClient.send_message(system_prompt, history)
	if result.get("ok", false):
		var reply_text: String = result["text"]
		history = append_and_trim(history, {"role": "assistant", "content": reply_text}, max_history_turns)
		npc_replied.emit(reply_text)
	else:
		npc_unavailable.emit(result.get("reason", "unknown_error"))
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 5: Build the dialogue box UI**

Create `ui/dialogue_box.gd`:
```gdscript
extends CanvasLayer

@onready var log_label: RichTextLabel = $Panel/LogLabel
@onready var input_field: LineEdit = $Panel/InputField
@onready var thinking_label: Label = $Panel/ThinkingLabel

var current_npc: Node = null

func open_for(npc_dialogue: Node) -> void:
	current_npc = npc_dialogue
	if not current_npc.npc_replied.is_connected(_on_npc_replied):
		current_npc.npc_replied.connect(_on_npc_replied)
	if not current_npc.npc_unavailable.is_connected(_on_npc_unavailable):
		current_npc.npc_unavailable.connect(_on_npc_unavailable)
	visible = true
	thinking_label.visible = false
	input_field.grab_focus()

func close() -> void:
	visible = false
	current_npc = null

func _on_input_submitted(text: String) -> void:
	if text.strip_edges().is_empty() or current_npc == null:
		return
	log_label.append_text("\n[b]You:[/b] %s" % text)
	input_field.text = ""
	thinking_label.visible = true
	current_npc.send_player_message(text)

func _on_npc_replied(text: String) -> void:
	thinking_label.visible = false
	log_label.append_text("\n[b]%s:[/b] %s" % [current_npc.npc_name, text])

func _on_npc_unavailable(_reason: String) -> void:
	thinking_label.visible = false
	log_label.append_text("\n[i]They don't respond right away.[/i]")
```

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__ui_manage` to build `res://ui/dialogue_box.tscn`:
- Root: `CanvasLayer` named `DialogueBox`, script `res://ui/dialogue_box.gd`, `visible = false`
- Child `Panel`, anchored to the bottom third of the screen
  - Child `RichTextLabel` named `LogLabel`, `bbcode_enabled = true`, scroll-active, fills most of the panel
  - Child `LineEdit` named `InputField`, docked at the bottom, `text_submitted` signal connected to `_on_input_submitted`
  - Child `Label` named `ThinkingLabel`, text `"..."`, `visible = false`

Expected: `mcp__godot-ai__scene_get_hierarchy` on `dialogue_box.tscn` matches this tree.

- [ ] **Step 6: Commit**

```bash
git add scripts/npc_dialogue.gd tests/test_npc_dialogue.gd ui/dialogue_box.gd ui/dialogue_box.tscn
git commit -m "Add NPC dialogue controller and chat UI"
```

---

### Task 8: Researcher NPC

**Files:**
- Create/Modify: `scenes/npc/researcher.tscn`

**Interfaces:**
- Consumes: `interactable.gd` (Task 6), `npc_dialogue.gd` (Task 7), `ui/dialogue_box.tscn` (Task 7), `res://assets/models/medieval_civilian_3.glb`.
- Produces: an NPC instance that other tasks (Task 13, station assembly) place in the common room.

- [ ] **Step 1: Build the scene**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to build `res://scenes/npc/researcher.tscn`:
- Root: `Node3D` named `Researcher`
  - Child: instance of `res://assets/models/medieval_civilian_3.glb`, named `Model`
  - Child: `Area3D` named `InteractionArea`, script `res://scripts/interactable.gd`, with a `CollisionShape3D` (`SphereShape3D`, radius 2.0), `prompt_text = "Talk to Dr. Voss"`
  - Child: instance of `res://ui/interact_prompt.tscn`, named `InteractPrompt`
  - Child: `Node` named `DialogueController`, script `res://scripts/npc_dialogue.gd`, with exported values:
    - `npc_name = "Dr. Elin Voss"`
    - `base_persona`:
      ```
      You are Dr. Elin Voss, an astrophysicist stationed at a remote arctic listening post. You are thoughtful, a little obsessive about the strange signal the station picked up, and quick to theorize about its origin, but you don't understand the technical radio equipment yourself and readily admit that. You believe the signal might be evidence of something ancient. If 'archive_unlocked' does not appear in the facts below, deflect questions about the station's sealed archive room, saying only that it is "not cleared for casual conversation." Once 'archive_unlocked' appears, speculate freely about what's inside it. Once 'signal_decoded' appears, you are unsettled and speak in shorter, warier sentences.
      ```

- [ ] **Step 2: Wire interaction to the dialogue box**

Use `mcp__godot-ai__signal_manage` to connect `Researcher/InteractionArea.interacted` to a small connector — either an inline script on `Researcher` root or a direct connection that calls the scene-tree-global `DialogueBox.open_for(researcher_dialogue_controller)`. (The `DialogueBox` instance itself is added once to `station.tscn` in Task 13; for now, verify the `interacted` signal fires.)

- [ ] **Step 3: Manual playtest**

Instance `researcher.tscn` alone in a scratch test scene alongside `player.tscn` and `dialogue_box.tscn`. Run the project.
Expected: walking into range shows "[E] Talk to Dr. Voss"; pressing E opens the dialogue box; typing "What is the signal?" and pressing Enter shows a "..." thinking indicator, then a reply from "Dr. Elin Voss" within a few seconds (first request may be slower — model cold start). Asking about the archive room should get a deflection, not real information.

- [ ] **Step 4: Commit**

```bash
git add scenes/npc/researcher.tscn
git commit -m "Add Researcher NPC scene with Ollama-backed dialogue"
```

---

### Task 9: Operator NPC

**Files:**
- Create/Modify: `scenes/npc/operator.tscn`

**Interfaces:**
- Same pattern as Task 8, reusing `interactable.gd`, `npc_dialogue.gd`, `interact_prompt.tscn`, the same placeholder mesh.

- [ ] **Step 1: Build the scene**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to build `res://scenes/npc/operator.tscn`, mirroring `researcher.tscn`'s structure:
- Root: `Node3D` named `Operator`
  - Child: instance of `res://assets/models/medieval_civilian_3.glb`, named `Model`
  - Child: `Area3D` named `InteractionArea`, script `res://scripts/interactable.gd`, `prompt_text = "Talk to Hansen"`
  - Child: instance of `res://ui/interact_prompt.tscn`, named `InteractPrompt`
  - Child: `Node` named `DialogueController`, script `res://scripts/npc_dialogue.gd`:
    - `npc_name = "Hansen"`
    - `base_persona`:
      ```
      You are Hansen, the station's radio and communications operator. You are blunt, practical, and proud of your equipment, and you're the person who actually knows how to tune the radio rig — if the player seems stuck on the dial, you're willing to give a small technical hint. You are cagey and evasive about the archive room and change the subject if pushed about it, unless 'archive_unlocked' appears in the facts below, in which case you speak about it plainly, if grudgingly. Once 'signal_decoded' appears in the facts below, you become visibly unsettled, short-tempered, and start talking about leaving.
      ```

- [ ] **Step 2: Wire interaction to the dialogue box**

Use `mcp__godot-ai__signal_manage` to connect `Operator/InteractionArea.interacted` to a small connector — either an inline script on `Operator` root or a direct connection that calls the scene-tree-global `DialogueBox.open_for(operator_dialogue_controller)`. (The `DialogueBox` instance itself is added once to `station.tscn` in Task 13; for now, verify the `interacted` signal fires.)

- [ ] **Step 3: Manual playtest**

Instance `operator.tscn` alone in a scratch test scene alongside `player.tscn` and `dialogue_box.tscn`. Run the project. Expected: walking into range shows "[E] Talk to Hansen"; pressing E opens the dialogue box. Ask "How do I use the radio?" and confirm Hansen offers a tuning hint. Ask about the archive room and confirm evasion before any flags are set.

- [ ] **Step 4: Commit**

```bash
git add scenes/npc/operator.tscn
git commit -m "Add Operator NPC scene with Ollama-backed dialogue"
```

---

### Task 10: Radio tuning puzzle

**Files:**
- Create: `scripts/radio_puzzle.gd`
- Create: `tests/test_radio_puzzle.gd`
- Create: `scenes/puzzle/radio_rig.tscn`

**Interfaces:**
- Consumes: `GameState.set_flag` (Task 3), `interactable.gd` (Task 6).
- Produces: `signal solved`, `func set_frequency(value: float) -> void`, `func is_locked_in() -> bool`, `func lock_in() -> void`. Sets `GameState` flag `"radio_tuned"` on success. Task 13 listens for `solved` to reveal the signal fragment.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_radio_puzzle.gd`:
```gdscript
extends GutTest

const RadioPuzzleScript = preload("res://scripts/radio_puzzle.gd")

func test_is_locked_in_true_at_exact_target():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(47.3)
	assert_true(puzzle.is_locked_in(), "exact match locks in")

func test_is_locked_in_true_within_tolerance():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(48.5)
	assert_true(puzzle.is_locked_in(), "within tolerance locks in")

func test_is_locked_in_false_outside_tolerance():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.target_frequency = 47.3
	puzzle.tolerance = 1.5
	puzzle.set_frequency(60.0)
	assert_false(puzzle.is_locked_in(), "outside tolerance does not lock in")

func test_set_frequency_clamps_to_valid_range():
	var puzzle = autofree(RadioPuzzleScript.new())
	puzzle.set_frequency(150.0)
	assert_eq(puzzle.current_frequency, 100.0, "clamped to max 100")
	puzzle.set_frequency(-10.0)
	assert_eq(puzzle.current_frequency, 0.0, "clamped to min 0")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/radio_puzzle.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/radio_puzzle.gd`:
```gdscript
extends Node

signal solved

@export var target_frequency: float = 47.3
@export var tolerance: float = 1.5

var current_frequency: float = 0.0
var is_solved: bool = false

func set_frequency(value: float) -> void:
	current_frequency = clamp(value, 0.0, 100.0)

func is_locked_in() -> bool:
	return abs(current_frequency - target_frequency) <= tolerance

func lock_in() -> void:
	if is_solved:
		return
	if is_locked_in():
		is_solved = true
		GameState.set_flag("radio_tuned", true)
		solved.emit()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 5: Build the radio rig scene**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to build `res://scenes/puzzle/radio_rig.tscn`:
- Root: `Node3D` named `RadioRig` (greybox: a box mesh for the radio body, a cylinder for the dial knob)
  - Child: `Area3D` named `InteractionArea`, script `res://scripts/interactable.gd`, `prompt_text = "Use radio"`
  - Child: instance of `res://ui/interact_prompt.tscn`, named `InteractPrompt`
  - Child: `Node` named `PuzzleLogic`, script `res://scripts/radio_puzzle.gd`
  - Child: `Control` named `TuningUI` (hidden by default) with a `HSlider` (range 0-100) connected so `value_changed` calls `PuzzleLogic.set_frequency`, and a `Button` labeled "Lock In" connected to `PuzzleLogic.lock_in`
  - Wire `InteractionArea.interacted` to toggle `TuningUI.visible`
  - Add an `AudioStreamPlayer3D` named `StaticNoise` whose volume/pitch is updated each time `set_frequency` is called, scaling with `abs(current_frequency - target_frequency)` (louder/harsher further from target) — use any short static/noise loop asset available, or a `AudioStreamGenerator` white-noise stream if no asset is on hand.

- [ ] **Step 6: Manual playtest**

Run the project with the rig placed near the player start. Approach, press E, drag the slider toward 47.3, confirm static feedback sharpens near the target, click "Lock In" within tolerance, confirm `solved` fires (check via a temporary print statement or breakpoint) and `GameState.get_flag("radio_tuned")` becomes true.

- [ ] **Step 7: Commit**

```bash
git add scripts/radio_puzzle.gd tests/test_radio_puzzle.gd scenes/puzzle/radio_rig.tscn
git commit -m "Add radio tuning puzzle"
```

---

### Task 11: Archive deduction puzzle

**Files:**
- Create: `scripts/archive_puzzle.gd`
- Create: `tests/test_archive_puzzle.gd`
- Create: `scenes/puzzle/archive_lock.tscn`

**Interfaces:**
- Consumes: `GameState.set_flag` (Task 3), `interactable.gd` (Task 6).
- Produces: `signal solved`, `func check_code(input_code: String) -> bool`, `func submit_code(input_code: String) -> void`. Sets `GameState` flag `"archive_unlocked"` on success. Task 13 wires the archive room door's `locked` state to this flag.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_archive_puzzle.gd`:
```gdscript
extends GutTest

const ArchivePuzzleScript = preload("res://scripts/archive_puzzle.gd")

func test_check_code_true_for_correct_code():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_true(puzzle.check_code("3719"), "correct code passes")

func test_check_code_false_for_incorrect_code():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_false(puzzle.check_code("0000"), "incorrect code fails")

func test_check_code_false_for_partial_match():
	var puzzle = autofree(ArchivePuzzleScript.new())
	assert_false(puzzle.check_code("371"), "partial code fails")
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/archive_puzzle.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/archive_puzzle.gd`:
```gdscript
extends Node

signal solved

const CORRECT_CODE := "3719"

var is_solved: bool = false

func check_code(input_code: String) -> bool:
	return input_code == CORRECT_CODE

func submit_code(input_code: String) -> void:
	if is_solved:
		return
	if check_code(input_code):
		is_solved = true
		GameState.set_flag("archive_unlocked", true)
		solved.emit()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 5: Build the archive lock scene and clue notes**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to build `res://scenes/puzzle/archive_lock.tscn`:
- Root: `Node3D` named `ArchiveLock` (greybox: a door mesh with a 4-digit keypad panel)
  - Child: `Area3D` named `InteractionArea`, script `res://scripts/interactable.gd`, `prompt_text = "Use keypad"`
  - Child: instance of `res://ui/interact_prompt.tscn`, named `InteractPrompt`
  - Child: `Node` named `PuzzleLogic`, script `res://scripts/archive_puzzle.gd`
  - Child: `Control` named `KeypadUI` (hidden by default) with a `LineEdit` (4-character max) and a `Button` labeled "Enter" connected to call `PuzzleLogic.submit_code(line_edit.text)`
  - Wire `InteractionArea.interacted` to toggle `KeypadUI.visible`
  - Connect `PuzzleLogic.solved` to set the door's `locked` export/flag to `false` and play an open animation or simply hide the door mesh

Place three clue-note props (greybox: flat `Sprite3D` or `Label3D` readable objects) in the interior scene with fixed text, e.g.:
- Note A: "Founded in '19. Season: 3rd."
- Note B: "The old logbook always started counting from 7, never 1."
- Note C (only findable in the radio room, i.e. logically tied to the station): "Ask Hansen what year he arrived — that's your last digit."
- Hansen's dialogue (already covers this via his persona; no code change needed) answers "I arrived in '19" when asked directly, giving the player the last digit "9" — the full derivation ("3", "7", "1", "9") is intentionally a light logic puzzle, not a rigorous cipher.

- [ ] **Step 6: Manual playtest**

Run the project, read all three notes plus ask Hansen the arrival-year question, enter `3719` on the keypad, confirm the door unlocks and `GameState.get_flag("archive_unlocked")` becomes true. Try an incorrect code first and confirm it's rejected without side effects.

- [ ] **Step 7: Commit**

```bash
git add scripts/archive_puzzle.gd tests/test_archive_puzzle.gd scenes/puzzle/archive_lock.tscn
git commit -m "Add archive deduction puzzle"
```

---

### Task 12: Final decode puzzle

**Files:**
- Create: `scripts/decode_puzzle.gd`
- Create: `tests/test_decode_puzzle.gd`
- Create: `scenes/puzzle/decoder_console.tscn`

**Interfaces:**
- Consumes: `GameState.set_flag` (Task 3), `interactable.gd` (Task 6).
- Produces: `signal solved`, `func decode(mapping: Dictionary) -> String`, `func check_decoded(mapping: Dictionary) -> bool`, `func submit(mapping: Dictionary) -> void`. Sets `GameState` flag `"signal_decoded"` on success. Task 13 wires the `flag_changed` listener and Task 14 uses it to trigger the ending.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_decode_puzzle.gd`:
```gdscript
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://scripts/decode_puzzle.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `scripts/decode_puzzle.gd`:
```gdscript
extends Node

signal solved

const CIPHER_KEY := {
	"L": "I", "F": "T", "Q": "W", "Z": "A",
	"N": "K", "V": "E", "J": "S", " ": " ",
}
const ENCODED_FRAGMENT := "LF QZNVJ"
const EXPECTED_PLAINTEXT := "IT WAKES"

var is_solved: bool = false

func decode(mapping: Dictionary) -> String:
	var result := ""
	for character in ENCODED_FRAGMENT:
		if mapping.has(character):
			result += mapping[character]
		else:
			result += character
	return result

func check_decoded(mapping: Dictionary) -> bool:
	return decode(mapping) == EXPECTED_PLAINTEXT

func submit(mapping: Dictionary) -> void:
	if is_solved:
		return
	if check_decoded(mapping):
		is_solved = true
		GameState.set_flag("signal_decoded", true)
		solved.emit()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 5: Build the decoder console scene**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to build `res://scenes/puzzle/decoder_console.tscn`, placed inside the archive room (unlocked by Task 11):
- Root: `Node3D` named `DecoderConsole` (greybox: a console/terminal mesh)
  - Child: `Area3D` named `InteractionArea`, script `res://scripts/interactable.gd`, `prompt_text = "Use decoder"`
  - Child: instance of `res://ui/interact_prompt.tscn`, named `InteractPrompt`
  - Child: `Node` named `PuzzleLogic`, script `res://scripts/decode_puzzle.gd`
  - Child: `Control` named `DecoderUI` (hidden by default) displaying `PuzzleLogic.ENCODED_FRAGMENT` and 8 dropdown/`OptionButton` letter pickers (one per unique symbol: L, F, Q, Z, N, V, J, and the fixed space), plus a "Decode" button that calls `PuzzleLogic.submit(mapping)` built from the current dropdown selections
  - Connect `PuzzleLogic.solved` to display the decoded plaintext prominently and to trigger `EndingSequence` (built in Task 13)

The cipher-key document unlocked by Task 11's archive puzzle (a `Label3D`/readable prop) should list the 7 letter-symbol pairs so the player can look them up rather than guess blindly: `L=I, F=T, Q=W, Z=A, N=K, V=E, J=S`.

- [ ] **Step 6: Manual playtest**

Run the project, reach the console (requires `archive_unlocked` first), read the cipher-key document, set each dropdown per the key, click "Decode", confirm it reveals "IT WAKES" and `GameState.get_flag("signal_decoded")` becomes true. Try an incomplete/incorrect mapping first and confirm it's rejected.

- [ ] **Step 7: Commit**

```bash
git add scripts/decode_puzzle.gd tests/test_decode_puzzle.gd scenes/puzzle/decoder_console.tscn
git commit -m "Add final decode puzzle"
```

---

### Task 13: Station scene assembly

**Files:**
- Modify: `scenes/station.tscn`

**Interfaces:**
- Consumes: `player.tscn` (Task 5), `researcher.tscn` (Task 8), `operator.tscn` (Task 9), `radio_rig.tscn` (Task 10), `archive_lock.tscn` (Task 11), `decoder_console.tscn` (Task 12), `ui/dialogue_box.tscn` (Task 7).
- Produces: the single playable scene combining every zone described in the spec (common room, radio room, archive room, exterior yard with parked snow vehicle), with the archive door's visibility/collision gated by `GameState`'s `"archive_unlocked"` flag via `flag_changed`.

- [ ] **Step 1: Assemble the scene**

Use `mcp__godot-ai__scene_manage` / `mcp__godot-ai__node_create` to edit `res://scenes/station.tscn`:
- Add greybox geometry (boxes/planes with `CollisionShape3D`) for: common room, radio room, archive room (behind a door), and a connecting hallway.
- Add a `Node3D` named `ExteriorYard` (reachable through an exit door from the hallway) containing the yard's greybox geometry and a simple parked-vehicle placeholder box named `SnowVehicle` (so the full path is `$ExteriorYard/SnowVehicle`).
- Instance `player.tscn` in the common room as the spawn point.
- Instance `researcher.tscn` in the common room.
- Instance `operator.tscn` in the radio room.
- Instance `radio_rig.tscn` in the radio room.
- Instance `archive_lock.tscn` as the archive room's door.
- Instance `decoder_console.tscn` inside the archive room.
- Instance `ui/dialogue_box.tscn` once, as a direct child of the `Station` root (global UI layer).
- Wire each NPC's `InteractionArea.interacted` signal to call `DialogueBox.open_for(<that NPC's DialogueController>)` (finalizing the connection deferred in Tasks 8–9).
- Attach a small script `scenes/station.gd` on the `Station` root:
  ```gdscript
  extends Node3D

  @onready var archive_door: Node3D = $ArchiveLock

  func _ready() -> void:
  	GameState.flag_changed.connect(_on_flag_changed)
  	_apply_archive_lock_state(GameState.get_flag("archive_unlocked"))

  func _on_flag_changed(flag_name: String, value: bool) -> void:
  	if flag_name == "archive_unlocked":
  		_apply_archive_lock_state(value)

  func _apply_archive_lock_state(unlocked: bool) -> void:
  	if archive_door.has_node("DoorMesh"):
  		archive_door.get_node("DoorMesh").visible = not unlocked
  	if archive_door.has_node("DoorCollision"):
  		archive_door.get_node("DoorCollision").disabled = unlocked
  ```
  (This assumes `archive_lock.tscn`'s door mesh/collision are named `DoorMesh`/`DoorCollision` — adjust names to match whatever was actually created in Task 11 Step 5, keeping the visible/disabled toggle behavior.)

- [ ] **Step 2: Manual full walkthrough**

Run the project from the beginning:
1. Confirm the door to the archive room is visibly closed/blocked at start.
2. Talk to Dr. Voss and Hansen; confirm archive-room questions are deflected by both.
3. Solve the radio puzzle; confirm Hansen's dialogue changes afterward.
4. Gather the clue notes and the arrival-year fact from Hansen; enter the keypad code; confirm the archive door opens.
5. Enter the archive, read the cipher-key document, use the decoder console, confirm `signal_decoded` becomes true.

Expected: every step above works in order, and repeating an already-solved puzzle's UI doesn't crash or re-trigger its `solved` signal (per each puzzle's `is_solved` guard).

- [ ] **Step 3: Commit**

```bash
git add scenes/station.tscn scenes/station.gd
git commit -m "Assemble full station scene from all NPCs and puzzles"
```

---

### Task 14: Ending — reveal + escape sequence

**Files:**
- Create: `ending/escape_sequence.gd`
- Create: `tests/test_escape_sequence.gd`
- Modify: `scenes/station.tscn` (add ending trigger + escape zone)

**Interfaces:**
- Consumes: `GameState.get_flag("signal_decoded")` / `flag_changed` (Task 3), the `SnowVehicle` node and archive room placed in Task 13.
- Produces: `signal escape_succeeded`, `signal escape_failed`, `func start() -> void`, `func tick(delta: float) -> void`, `func is_active() -> bool`, `func player_reached_vehicle() -> void`.

- [ ] **Step 1: Write the failing tests**

Create `tests/test_escape_sequence.gd`:
```gdscript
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: FAIL — `res://ending/escape_sequence.gd` does not exist yet.

- [ ] **Step 3: Write the implementation**

Create `ending/escape_sequence.gd`:
```gdscript
extends Node

signal escape_succeeded
signal escape_failed

@export var time_limit: float = 75.0

var time_remaining: float = 0.0
var active: bool = false

func start() -> void:
	time_remaining = time_limit
	active = true

func is_active() -> bool:
	return active

func tick(delta: float) -> void:
	if not active:
		return
	time_remaining -= delta
	if time_remaining <= 0.0:
		time_remaining = 0.0
		active = false
		escape_failed.emit()

func player_reached_vehicle() -> void:
	if not active:
		return
	active = false
	escape_succeeded.emit()
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: all tests PASS.

- [ ] **Step 5: Wire the ending into the station scene**

Add to `scenes/station.gd` (from Task 13):
```gdscript
const EscapeSequenceScript = preload("res://ending/escape_sequence.gd")

@onready var escape_sequence: Node = EscapeSequenceScript.new()
@onready var snow_vehicle: Node3D = $ExteriorYard/SnowVehicle
@onready var player: CharacterBody3D = $Player
var escape_started: bool = false

func _ready() -> void:
	add_child(escape_sequence)
	escape_sequence.time_limit = 75.0
	escape_sequence.escape_succeeded.connect(_on_escape_succeeded)
	escape_sequence.escape_failed.connect(_on_escape_failed)
	GameState.flag_changed.connect(_on_flag_changed)
	_apply_archive_lock_state(GameState.get_flag("archive_unlocked"))

func _process(delta: float) -> void:
	escape_sequence.tick(delta)

func _on_flag_changed(flag_name: String, value: bool) -> void:
	if flag_name == "archive_unlocked":
		_apply_archive_lock_state(value)
	elif flag_name == "signal_decoded" and value and not escape_started:
		_start_ending()

func _start_ending() -> void:
	escape_started = true
	_play_reveal_cues()
	escape_sequence.start()

func _play_reveal_cues() -> void:
	var lights := $ArchiveLock.get_tree().get_nodes_in_group("flicker_lights")
	for light in lights:
		var tween := create_tween()
		tween.set_loops(4)
		tween.tween_property(light, "light_energy", 0.1, 0.15)
		tween.tween_property(light, "light_energy", 1.0, 0.15)
	var rumble: AudioStreamPlayer3D = $ArchiveLock/RevealRumble
	rumble.play()

func _on_escape_succeeded() -> void:
	get_tree().paused = true
	print("You made it. Roll credits.")

func _on_escape_failed() -> void:
	player.global_position = $ArchiveLock.global_position
	escape_sequence.start()
```
(Merge this with the existing `_ready`/`_on_flag_changed`/`_apply_archive_lock_state` from Task 13 rather than duplicating those functions — this is additive to that same script.)

Add an `Area3D` named `VehicleTrigger` as a child of `SnowVehicle` (in `station.tscn`), connected so entering it while `escape_sequence.is_active()` calls `escape_sequence.player_reached_vehicle()`.

Add the environmental cues `_play_reveal_cues()` depends on, inside the archive room built in Task 11 Step 5: add 1-2 `OmniLight3D` nodes to the group `"flicker_lights"`, and an `AudioStreamPlayer3D` named `RevealRumble` (any short low-rumble audio clip, or an `AudioStreamGenerator` tone if no asset is on hand) as a child of `$ArchiveLock`, not yet playing.

- [ ] **Step 6: Manual playtest**

Run the project, play through to `signal_decoded` (per Task 13 Step 2's walkthrough). Confirm:
1. Reveal cues (flicker/rumble) play immediately.
2. Control returns to the player with the timer running.
3. Reaching `SnowVehicle` within 75s pauses the game and prints the success message.
4. Letting the timer expire respawns the player at the archive door with the timer reset, and the sequence can be retried without needing to reload.

- [ ] **Step 7: Commit**

```bash
git add ending/escape_sequence.gd tests/test_escape_sequence.gd scenes/station.tscn scenes/station.gd
git commit -m "Add reveal cues and escape sequence for the ending"
```

---

### Task 15: Full end-to-end validation pass

**Files:** none (verification only).

**Interfaces:** exercises the complete integrated system from Tasks 1–14.

- [ ] **Step 1: Run the full automated suite one final time**

Run: `powershell -File tools/godot.ps1 --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -glog=1`
Expected: every test across all `tests/*.gd` files PASSES, exit code 0.

- [ ] **Step 2: Full manual playthrough, start to finish**

With Ollama running, play the entire arc once: talk to both NPCs before and after each flag flip (confirm gating holds — no early secrets, correct tone shifts after), solve all three puzzles in order, trigger the ending, and confirm both the success and the timeout/retry paths for the escape sequence (trigger the ending twice if needed to see both outcomes).
Expected: no crashes; each puzzle unlocks the right dialogue/room; the ending plays as designed.

- [ ] **Step 3: Fallback-path check**

Stop the Ollama service (`Stop-Process -Name ollama -Force` or via Task Manager), then try talking to an NPC in-game.
Expected: the dialogue box shows "They don't respond right away." (from `_on_npc_unavailable` in Task 7) instead of a crash or a raw HTTP error. Restart Ollama afterward and confirm dialogue resumes normally.

- [ ] **Step 4: Final commit**

```bash
git add -A
git commit -m "Complete end-to-end validation of Signal from the Deep Field vertical arc"
```
