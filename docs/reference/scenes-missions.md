# Missions

Folder: `scenes/missions`

Back to [index](README.md).


---

## `scenes/missions/cargo_crate.gd`

**What it is:** A cargo crate (Stage 99). Walk onto it on foot to collect it.

**Script:** extends `Node3D`.

**Signals:** `collected`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))


---

## `scenes/missions/hive_nest.gd`

**What it is:** A brood nest (Stage 99). Shoot it down. Until it falls it keeps hatching aliens: the runner gives it a `spawner` callable that places an alien near a point.

**Script:** extends `StaticBody3D`.

**Signals:** `destroyed`

**Public functions:** `take_hit()`

**Constants:** `SPAWN_EVERY`, `MAX_HATCHED`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))


---

## `scenes/missions/mission_level.gd`

**What it is:** A mission away from the base. Types: eliminate, survive, hunt, boss. The base may be attacked while you are out. When that happens the game pauses and the player must pick: defend the base (mission lost) or carry on (the base fends for itself and the player loses rank points).

**Script:** extends `Node3D`.

**Constants:** `FIELD_SIZE`, `SPAWN_DISTANCE`

**Used by:**

- `scenes/missions/mission_level.tscn` (path reference (preload/load/scene change))


---

## `scenes/missions/mission_level.tscn`

**What it is:** Scene for a mission away from the base. It reads `GameManager.current_mission_id` to know which mission to run.

**Scene file.** Root node type: `Script`. Script: `scenes/missions/mission_level.gd`.

**Used by:** nothing found in code (opened directly, or by the editor).


---

## `scenes/missions/mission_select.gd`

**What it is:** Missions, laid out like a quest log: the list of missions on the left, the chosen one in detail in the middle (title bar coloured by risk, description, objective, reward, Start), and the state of the base on the right with the repair button.

**Script:** extends `Control`.

**Constants:** `RISK_COLOURS`

**Used by:**

- `scenes/missions/mission_select.tscn` (path reference (preload/load/scene change))


---

## `scenes/missions/mission_select.tscn`

**What it is:** Scene for the mission list screen.

**Scene file.** Root node type: `Script`. Script: `scenes/missions/mission_select.gd`.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/missions/relay_generator.gd`

**What it is:** The relay generator to defend (Stage 99). Aliens that get within reach of it damage it; the mission is lost if it falls. The runner reads `health` and listens for `destroyed`.

**Script:** extends `StaticBody3D`.

**Signals:** `destroyed`

**Public functions:** `take_hit()`, `fraction()`

**Constants:** `REACH`, `DPS_PER_ALIEN`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))


---

## `scenes/missions/survivor_pod.gd`

**What it is:** A stranded survivor in a rescue pod (Stage 99). Walk up to it on foot to free them.

**Script:** extends `Node3D`.

**Signals:** `rescued(survivor_name: String)`

**Constants:** `NAMES`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))

