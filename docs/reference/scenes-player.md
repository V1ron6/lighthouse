# Player

Folder: `scenes/player`

Back to [index](README.md).


---

## `scenes/player/player.gd`

**What it is:** First-person player. Desktop: WASD to move, mouse to look (click to capture, Esc to release), left click or Space to fire. Gamepad: the Gamepad autoload is assigned to `touch` (sticks, triggers); buttons act as keys.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`, `health_changed(current: int, maximum: int)`, `weapon_changed(weapon_name: String)`, `weapon_heat_changed(heat: float, overheated: bool)`

**Public functions:** `weapon_index()`, `next_weapon()`, `take_damage()`, `needs_healing()`, `heal()`, `reset()`, `weapon_id_now()`

**Constants:** `SPEED`, `EYE_HEIGHT`, `CROUCH_EYE`, `SPRINT_MULT`, `CROUCH_MULT`, `BASE_FOV`, `MAX_PITCH`, `MAX_HEALTH`, `ACCEL`, `FRICTION`, `AIR_ACCEL`, `JUMP_SPEED`, `COYOTE_TIME`, `FALL_SAFE`, `FALL_DAMAGE`, `STRIDE`

**Used by:**

- `scenes/player/player.tscn` (path reference (preload/load/scene change))


---

## `scenes/player/player.tscn`

**What it is:** The first-person player (CharacterBody3D with `player.gd`). Instanced by the test arena, missions and base defence; camera, weapons and collision are created in code.

**Scene file.** Root node type: `Script`. Script: `scenes/player/player.gd`.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/levels/test_arena.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))

