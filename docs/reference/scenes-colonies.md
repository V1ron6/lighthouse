# scenes/colonies

Folder: `scenes/colonies`

Back to [index](README.md).


---

## `scenes/colonies/colony_local.gd`

**What it is:** A colony resident: the lighthouse crew body and poses, walking between ground points instead of round a ring; stops and faces you when you are near.

**Script:** extends `res://scenes/interior/interior_npc.gd`.

**Public functions:** `set_route()`

**Constants:** `WALK_SPEED`

**Notes:** set_route(points). Stall traders have no route.

**Used by:**

- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))


---

## `scenes/colonies/colony_town.gd`

**What it is:** The walkable colony: platform, rail, plaza, stalls, houses, streets, depot yards, landing pad, price board, rigid-body crates, convoy trucks and the locals. E talks, trades or leaves.

**Script:** extends `Node3D`.

**Constants:** `BASE_SCENE`, `TOWN_SCENE`, `RADIUS`, `TOWER_STRETCH`, `RAIL_RADIUS`, `PLAZA_RADIUS`, `STALL_RADIUS`, `YARD_RADIUS`, `DAY_LENGTH`, `TALK_RANGE`, `PAD_RANGE`, `TRUCK_SHOW`, `GOODS`, `GOOD_COLORS`, `BIOMES`, `KIND_TINT`, `ACTS`, `NAVY_DARK`, `STEEL_LIGHT`

**Notes:** Set ColonyTown.pending to a colony id, then load colony_town.tscn. Trucks follow scripts/trade_sim.gd.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/far_colonies.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.tscn` (path reference (preload/load/scene change))


---

## `scenes/colonies/colony_town.tscn`

**What it is:** Scene shell for colony_town.gd.

**Scene file.** Root node type: `Script`. Script: `scenes/colonies/colony_town.gd`.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))

