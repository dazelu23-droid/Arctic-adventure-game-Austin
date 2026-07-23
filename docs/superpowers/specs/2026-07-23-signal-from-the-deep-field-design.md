# Signal from the Deep Field — Vertical Arc Design

**Date:** 2026-07-23
**Status:** Approved for planning

## Summary

A small, complete first-person adventure game built in Godot 4 (GDScript). The
player explores an isolated arctic listening station, talks to two AI-driven
NPCs (via a local Ollama LLM) whose knowledge unlocks as the player
progresses, solves three escalating logic puzzles to decode a mysterious
signal, and reaches an ending: the signal turns out to originate from a
massive, ice-entombed alien creature stirring awake, followed by a short
scripted escape beat. Playable start to finish in roughly 20-30 minutes.

This is a small complete arc, not an open-ended slice — it has a defined
start, middle, and ending.

## Tech stack

- **Engine:** Godot 4, GDScript (no C#)
- **Perspective:** 3D first-person (`CharacterBody3D` player, mouse-look camera, WASD)
- **Art:** Greybox/primitives for the environment and puzzle objects. NPCs use a placeholder humanoid mesh (`assets/models/medieval_civilian_3.glb`, user-supplied) shared by both the Researcher and the Operator for now — it's a stylistic mismatch for an arctic station, but stands in for "a person" until replaced with setting-appropriate models later. Focus stays on mechanics and dialogue, not art production.
- **NPC dialogue:** Local LLM via [Ollama](https://ollama.com), model `llama3.1:8b-instruct` (fallback: `qwen2.5:7b-instruct`), called over Ollama's local HTTP API (`http://localhost:11434/api/chat`)
- **Project location:** `~/signal-from-the-deep-field`, own git repository

## World layout & scenes

Everything lives in a single scene, `station.tscn`, with distinct zones —
no level loading/transitions needed at this scope.

```
station.tscn
├── Interior
│   ├── Common room            (Researcher NPC found here)
│   ├── Radio room             (Operator NPC + radio_rig puzzle)
│   └── Archive room           (locked until puzzle 2; decoder_console puzzle inside)
└── Exterior yard
    ├── Short walkable area, wind/weather ambience
    └── Parked snow vehicle    (escape-sequence goal point)
```

The archive room is a door with a `locked: bool` flag flipped by puzzle 2 —
no inventory/key-item system required.

### Project structure

```
signal-from-the-deep-field/
  project.godot
  assets/
    models/
      medieval_civilian_3.glb  # placeholder humanoid mesh, both NPCs
  scenes/
    station.tscn
    player/player.tscn
    npc/researcher.tscn
    npc/operator.tscn
    puzzle/radio_rig.tscn
    puzzle/archive_lock.tscn
    puzzle/decoder_console.tscn
  ui/
    dialogue_box.tscn        # scrolling log + text input for NPC chat
    interact_prompt.tscn     # "[E] Talk" / "[E] Examine" floating prompt
  autoload/
    ollama_client.gd         # singleton: HTTP calls to local Ollama API
    game_state.gd            # singleton: shared progress flags
  scripts/
    player_controller.gd
    interactable.gd          # shared base: detect player in range, show prompt, handle "E"
    npc_dialogue.gd          # conversation state + system-prompt construction
    radio_puzzle.gd
    archive_puzzle.gd
    decode_puzzle.gd
  ending/
    escape_sequence.gd       # tremor FX/audio + countdown + win/retry logic
```

## NPCs & dialogue system

Both NPCs use the same shared infrastructure:

- `autoload/ollama_client.gd` wraps an `HTTPRequest` node and exposes an
  async `send_message(system_prompt: String, history: Array) -> String`
  (via signal), hitting Ollama's local `/api/chat` endpoint. Both NPCs share
  this one client — no duplicated HTTP logic.
- `scripts/npc_dialogue.gd` holds per-NPC conversation history (capped to
  the last N turns to bound latency/context) and rebuilds the system prompt
  from current game-state flags before every request.
- `autoload/game_state.gd` holds shared boolean flags (e.g. `radio_tuned`,
  `archive_unlocked`, `signal_decoded`, `told_by_operator_about_frequency`).
  Puzzles set these flags on completion; NPCs read them to gate what they're
  willing to discuss.

**Knowledge-gating, not scripted branches:** each NPC's system prompt
includes a running list of "facts the player has discovered" built from
`game_state` flags. The LLM naturally won't reveal certain truths until the
matching flag is present, and shifts tone once it is — so conversations
branch organically based on game state rather than hand-authored dialogue
trees.

**Shared prompt constraints for both NPCs:** stay in character, never
mention being an AI, keep responses concise. If Ollama is slow/unreachable,
show an in-fiction fallback ("they don't respond right away") instead of an
error dialog.

### Researcher (`npc/researcher.tscn`)

Theoretical angle. Speculates about the signal's meaning/origin, pushes the
player toward decoding it, but doesn't know radio-tuning specifics. Won't
discuss archive contents until `archive_unlocked`.

### Operator (`npc/operator.tscn`)

Technical angle. Runs the radio equipment; natural in-fiction hint source
for puzzle 1 if the player is stuck. Cagey about the archive room until
pushed. Reacts with escalating unease once `signal_decoded` becomes true —
this NPC's tone shift sells the horror turn at the end.

## Puzzle chain

Three escalating puzzles. Each is a self-contained scene + script exposing
a `solved: bool` signal; `game_state.gd` listens for completion and flips
flags without needing to know puzzle internals.

1. **Radio tuning** (`radio_rig.tscn` / `radio_puzzle.gd`) — player rotates
   a dial (float 0-100); static volume/pitch feedback sharpens near a hidden
   target frequency. Locking it sets `radio_tuned = true`, reveals a
   fragment of the signal's raw pattern (used in puzzle 3), and unlocks new
   Operator dialogue.

2. **Archive deduction** (`archive_lock.tscn` / `archive_puzzle.gd`) — a
   combination/deduction puzzle. The player gathers 2-3 clue notes placed
   in the interior, plus one piece of info obtainable only by asking the
   right question to whichever NPC currently permits it (per the fact-gate
   system). Combining clues yields a code that unlocks the archive door,
   sets `archive_unlocked = true`, and reveals a cipher-key document inside.

3. **Final decode** (`decoder_console.tscn` / `decode_puzzle.gd`) — using
   the signal fragment from puzzle 1 and the cipher key from puzzle 2, the
   player performs a substitution/pattern-matching decode at the console.
   Completing it sets `signal_decoded = true`, which immediately shifts the
   Operator's dialogue tone and triggers the ending sequence.

## Ending: reveal + escape

Triggered when `signal_decoded = true`:

1. **Reveal beat** (scripted, no input required): the decoder console shows
   the true decoded content — not a message, but a bio-signature/shape
   match indicating the signal source is massive, alive, and encased in the
   ice near the station. Environmental cue sells it: flickering lights, a
   low tremor sound, and a real-time reaction line from the Operator.

2. **Escape sequence** (`ending/escape_sequence.gd`): control returns to
   the player with visible urgency — repeating tremor FX/audio, one or two
   interior lights failing or a door jamming (forcing a slightly longer
   path once). Goal: reach the parked snow vehicle in the exterior yard
   within a time limit (60-90s). No enemy AI, no combat — pressure comes
   from screen shake, sound escalation, and a visible countdown/pulse
   effect.
   - **Success:** reaching the vehicle in time triggers the end-credits beat.
   - **Timeout:** softly retry — respawn the player near the start of the
     escape sequence and reset the timer. This is a narrative capstone, not
     a challenge run, so there's no hard fail state.

## Ollama setup

- Install Ollama for Windows (installer from ollama.com, or
  `winget install Ollama.Ollama` if available)
- Pull one shared model for both NPCs (they differ only by system prompt,
  not by model): `llama3.1:8b-instruct`. Fits comfortably in 12GB VRAM
  (RTX A2000) with headroom; `qwen2.5:7b-instruct` is a faster fallback if
  response latency feels sluggish.
- Verify with `ollama run llama3.1:8b-instruct` once, then confirm the API
  server responds on `localhost:11434`.
- Expect a slow first request after Ollama starts (model load into VRAM);
  subsequent turns should take a few seconds on this GPU.

## Testing / validation

No automated test suite for LLM dialogue content itself (output isn't
deterministic) — validation is manual playtest:

- Walk the full arc once: talk to both NPCs before/after each flag flips;
  confirm gating holds (no early secrets, appropriate tone shifts after)
- Solve all 3 puzzles in order; confirm each flips its flag and unlocks the
  right dialogue/room
- Trigger the ending; confirm the reveal beat plays and the escape
  timer/retry works
- Kill the Ollama process mid-playtest once; confirm the fallback text
  shows instead of a crash/hard error

## Out of scope (this pass)

- Full game (multiple areas/chapters) — this is one arc, one station
- Combat, enemy AI, or any threat beyond the scripted escape beat
- Inventory system / key items beyond simple boolean flags
- Save/load system
- Non-greybox art beyond the one placeholder NPC mesh, custom modeling, or voice acting
- Cloud/remote LLM fallback — Ollama must be running locally
