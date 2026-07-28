# Blue Planet Treasure Hunt Design

## Goal

Transform the current flat arctic station game into a compact first-person
planet-exploration game. The astronaut can run and jump continuously around the
downloaded blue planet without falling off, solve three simplified puzzle
landmarks, collect three missing treasure-map fragments, and use a compass to
find hidden treasure.

## Core Player Loop

1. Spawn on the blue planet near the first visible landmark.
2. Explore the spherical surface using WASD and mouse look.
3. Discover and solve the radio, archive-lock, and decoder landmarks.
4. Receive one unique treasure-map fragment from each solved puzzle.
5. See collected fragments in the inventory and numbered hotbar.
6. Complete the map by collecting all three fragments.
7. Follow the newly activated compass around the planet.
8. Discover the hidden treasure and trigger the victory screen.

The puzzles can be found and solved in any order. Each puzzle awards its fragment
only once.

## Planet World

The imported `assets/models/blue_planet.gltf` is the visible world. A matching
spherical collision body provides a continuous walkable surface. The planet has
a single known center and gameplay radius shared by player movement, landmark
placement, treasure placement, and compass calculations.

The player uses radial gravity directed toward the planet center. Their local up
direction is always the normalized vector from the center to the player, and
their orientation smoothly follows the surface. Movement is projected onto the
local tangent plane so forward, backward, and strafing work at every latitude.
The controller maintains a stable surface distance, preventing accumulated
physics error from launching the player or allowing them to pass through the
planet. There are no world edges.

Space controls a variable-height radial jump. Pressing Space while grounded
applies an outward launch impulse for a short hop. Continuing to hold Space
briefly sustains additional outward acceleration, producing a higher jump up to a
fixed hold-time limit. Releasing Space ends the boost immediately. Radial gravity
then returns the astronaut to the surface, and jumping cannot be restarted until
the astronaut is grounded again. The player remains aligned to the planet during
the complete airborne arc.

The main scene contains:

- The blue planet mesh and spherical collision.
- The astronaut player, spawned just above the surface.
- Three puzzle landmarks distributed around different regions.
- One hidden treasure site placed away from the spawn and landmarks.
- Lighting and a space-like environment sufficient to keep the planet and
  landmarks readable.
- The inventory, hotbar, compass, and victory UI.

The flat ground, station walls, NPCs, and escape-timer route are not part of the
new main gameplay loop. Existing reusable puzzle scenes remain in the project.

## Puzzle Landmarks

The existing radio, archive lock, and decoder mechanics are retained but
presented as simple outdoor landmarks. Each landmark has a clear silhouette and
an interaction prompt. It opens its existing full-screen puzzle interface when
the player interacts.

Puzzle progression is independent:

- Solving the radio awards map fragment 1.
- Solving the archive lock awards map fragment 2.
- Solving the decoder awards map fragment 3.

Puzzle completion is stored in `GameState`. Reopening a completed puzzle does not
award a duplicate fragment. Existing clue props needed to solve a puzzle are
placed at or incorporated into that landmark so NPC dialogue is not required.

## Inventory and Hotbar

A small inventory model owns the set of collected map-fragment identifiers. It
exposes idempotent add and query operations and emits a change signal for UI and
progression systems.

The hotbar is always visible during normal gameplay. It has three numbered slots,
one per fragment:

- Empty slots show a muted map-piece outline.
- Collected slots show the corresponding map fragment.
- Newly collected fragments briefly highlight their slot.

The inventory can also be opened to view the collected fragments together. Its
purpose is inspection only; fragments cannot be dropped, reordered, consumed, or
manually equipped. Puzzle overlays and the inventory release mouse capture and
disable player movement while open, then restore both on close.

When the third unique fragment is added, the inventory emits a map-completed
event exactly once.

## Compass and Treasure

The compass is hidden or inactive until the map is complete. Once activated, it
appears on the HUD and continuously points along the planet surface toward the
treasure.

The compass direction is calculated by projecting the treasure direction onto
the player's local tangent plane. This avoids pointing through the planet and
continues to behave correctly on every side of the sphere. When the player is
very close to the treasure, the compass changes to a clear arrival state rather
than jittering.

The treasure remains concealed until the completed-map player enters its nearby
discovery area. It then becomes visible or opens, and interaction triggers a
short victory overlay. The victory overlay confirms the treasure was found and
offers replay/restart and quit controls.

## Components and Responsibilities

- `PlanetWorld`: owns the planet center/radius, landmark placement, treasure
  placement, and player spawn.
- `PlayerController`: applies radial gravity, surface alignment, tangent-plane
  movement, variable-height jumping, grounded detection, and surface-distance
  correction.
- `Inventory`: stores unique fragment IDs and announces changes/map completion.
- `PuzzleReward`: connects a puzzle's solved signal to its one-time fragment
  reward.
- `HotbarUI`: renders the three fragment slots from inventory state.
- `InventoryUI`: displays the assembled map fragments and controls input focus.
- `CompassUI`: converts player/treasure positions into a tangent direction and
  renders heading/arrival feedback.
- `TreasureSite`: gates discovery and victory on completed-map state.

These components communicate through signals and narrow methods rather than
directly controlling one another.

## State and Data Flow

On startup, `GameState` initializes or restores puzzle completion, fragment
ownership, map completion, and treasure completion. A puzzle solve flows through
`PuzzleReward` into `Inventory`. Inventory updates flow to both UIs. Map
completion activates the compass and enables treasure discovery. Treasure
interaction records completion and opens the victory overlay.

Restart clears run-specific puzzle, fragment, and treasure state before reloading
the planet scene.

## Error Handling and Safety

- Duplicate solve signals and repeated interactions cannot duplicate fragments.
- Missing or invalid fragment IDs are rejected without changing inventory state.
- Compass calculations handle zero-length and near-antipodal projected vectors
  by preserving the last stable heading until a valid direction is available.
- Player correction recovers the astronaut to a safe surface point if physics
  places them too far inside or outside the allowed surface band.
- A missing optional UI icon falls back to text so progression remains usable.

## Testing and Acceptance Criteria

Automated tests cover:

- Unique fragment insertion and duplicate rejection.
- Map completion firing only after all three fragments and only once.
- Compass tangent projection at several positions around the sphere.
- Radial up-vector and tangent movement calculations.
- Surface-distance correction for positions inside and outside the safe band.
- Short-hop versus held-jump impulse behavior and the maximum hold-time limit.
- Jump rejection while airborne.
- One-time puzzle reward behavior.
- Treasure remaining unavailable before map completion.

Headless scene checks verify that the main scene loads without parser or missing
resource errors.

Manual acceptance requires:

- The blue planet is the playable world.
- The astronaut can run over the poles and around the entire planet without
  falling off, flipping unexpectedly, or losing camera control.
- Tapping Space produces a short jump, holding Space produces a visibly higher
  jump, and releasing Space early shortens the jump.
- The astronaut lands back on the planet and cannot jump repeatedly in midair.
- All three landmarks are discoverable and solvable without NPC dialogue.
- Each puzzle fills exactly one hotbar slot.
- The inventory shows all collected fragments.
- The compass activates only after the third fragment and points along the
  surface toward the treasure.
- The hidden treasure can be found and produces a victory screen.
