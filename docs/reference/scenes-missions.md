# Missions

Folder: `scenes/missions`

Back to [index](README.md).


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

