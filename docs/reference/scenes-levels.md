# Hub, test and preview scenes

Folder: `scenes/levels`

Back to [index](README.md).


---

## `scenes/levels/art_test.gd`

**What it is:** Stage 14a art test. Not part of the game: a place to judge the imported models, the day and night cycle and the performance on your machine.  Controls: WASD move, Q/E down/up, Shift fast, hold right mouse (or left mouse) to look. Everything is built in code. Models are loaded at run time; anything missing is skipped with a warning in the Output panel, so a failed import never crashes the scene.

**Script:** extends `Node3D`.

**Constants:** `MODELS`, `DAY_TOP`, `DAY_HORIZON`, `DUSK_TOP`, `DUSK_HORIZON`, `NIGHT_TOP`, `NIGHT_HORIZON`, `ALIEN_SCOUT`, `ALIEN_SOLDIER`, `ALIEN_HEAVY`, `ALIEN_FLYER`, `AGENCY`, `ANIM_SETS`, `VIEWS`

**Used by:**

- `scenes/levels/art_test.tscn` (path reference (preload/load/scene change))


---

## `scenes/levels/art_test.tscn`

**What it is:** Scene for the Stage 14a art test (imported models, day/night, performance counters). Dev only.

**Scene file.** Root node type: `Script`. Script: `scenes/levels/art_test.gd`.

**Used by:**

- `scenes/levels/main.gd` (path reference (preload/load/scene change))


---

## `scenes/levels/character_preview.gd`

**What it is:** Stage 14b preview: every code-built character on a turntable. Left/Right orbit, Up/Down zoom, buttons switch idle, walk, run and attack. Not part of the game; use it to judge the look before tuning.

**Script:** extends `Node3D`.

**Constants:** `SPEEDS`

**Used by:**

- `scenes/levels/character_preview.tscn` (path reference (preload/load/scene change))


---

## `scenes/levels/character_preview.tscn`

**What it is:** Scene for the character turntable preview (Stage 14b). Dev only.

**Scene file.** Root node type: `Script`. Script: `scenes/levels/character_preview.gd`.

**Used by:**

- `scenes/levels/main.gd` (path reference (preload/load/scene change))


---

## `scenes/levels/main.gd`

**What it is:** The old hub menu: a status card (rank, qubits, base and core bars, colonies standing) and big buttons to every screen, plus a Dev tools panel with test buttons (points, qubits, attack base, new game, art test, characters, test arena). Reached from the Command desk in the interior.

**Script:** extends `Control`.

**Constants:** `ACCENT`

**Notes:** The dev tools are meant to be removed before release.

**Used by:**

- `scenes/levels/main.tscn` (path reference (preload/load/scene change))


---

## `scenes/levels/main.tscn`

**What it is:** Scene for the old hub menu (status card and big buttons). Reached from the Command desk console in the interior; also holds the Dev tools panel.

**Scene file.** Root node type: `Script`. Script: `scenes/levels/main.gd`.

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/art_test.gd` (path reference (preload/load/scene change))
- `scenes/levels/character_preview.gd` (path reference (preload/load/scene change))
- `scenes/levels/test_arena.gd` (path reference (preload/load/scene change))


---

## `scenes/levels/target.gd`

**What it is:** Shootable practice target. Flashes when hit, disappears when destroyed, and comes back after a couple of seconds.

**Script:** extends `StaticBody3D`.

**Public functions:** `take_hit()`

**Constants:** `MAX_HEALTH`, `RESPAWN_TIME`, `NORMAL_COLOR`

**Used by:**

- `scenes/levels/test_arena.gd` (path reference (preload/load/scene change))


---

## `scenes/levels/test_arena.gd`

**What it is:** Test arena: a flat floor, walls, some cover, practice targets, the player, the on-screen touch controls and a timed spawner of scouts. Everything is built in code.

**Script:** extends `Node3D`.

**Constants:** `MAX_SCOUTS`, `SPAWN_INTERVAL`, `PLAYER_START`

**Used by:**

- `scenes/levels/test_arena.tscn` (path reference (preload/load/scene change))


---

## `scenes/levels/test_arena.tscn`

**What it is:** Scene for the early test arena (practice targets and a timed spawner). Dev only.

**Scene file.** Root node type: `Script`. Script: `scenes/levels/test_arena.gd`.

**Used by:**

- `scenes/levels/main.gd` (path reference (preload/load/scene change))

