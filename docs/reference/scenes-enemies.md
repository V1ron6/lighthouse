# Enemies

Folder: `scenes/enemies`

Back to [index](README.md).


---

## `scenes/enemies/flyer.gd`

**What it is:** Flyer: a fast bio-mechanical wing-beast that attacks from the air in strafing passes. Decision loop every 0.4s: CIRCLE     orbit above the target at height, waiting for its moment DIVE       swoop at the target and fire BREAK_OFF  climb away after a pass RETREAT    below 35% health: flee high and far, heal, come back (at most twice) It hunts the player's jet first when one is airborne, then the player, then the lighthouse.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `MAX_HEALTH`, `CIRCLE_RADIUS`, `CIRCLE_ALTITUDE`, `START_ALTITUDE`, `CRUISE_SPEED`, `DIVE_SPEED`, `THINK_INTERVAL`, `FIRE_INTERVAL`, `FIRE_RANGE`, `SHOT_DAMAGE`, `MAX_RETREATS`, `MIN_ALTITUDE`, `MAX_ALTITUDE`, `REGEN_PER_SECOND`, `FALL_BACK_HEALTH`, `RECOVER_HEALTH`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`

**Used by:**

- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))
- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/heavy.gd`

**What it is:** Heavy: a slow armoured bio-mechanical brute. Uses the soldier's brain, always cunning (it flanks, judges the fight and retreats when it is going badly).  Armour: shots do half damage. Its weak spot is the organic core in its chest, which it has to open to fire. For a short moment after each shot the core glows and hits do double. Learn the rhythm: shoot it when it shoots.

**Script:** extends `res://scenes/enemies/soldier.gd`.

**Public functions:** `take_hit()`

**Constants:** `EXPOSED_TIME`, `ARMOUR_FACTOR`, `EXPOSED_FACTOR`, `CLOSED_COLOR`, `OPEN_COLOR`

**Used by:**

- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/mothership.gd`

**What it is:** The Mothership: the boss. A floating island of rock carrying an alien hive, with its glowing core hanging underneath, circling over the field.  The island breaks apart as it is hurt: three rim chunks fall away entering phase 2 and three more entering phase 3, and in phase 3 it sinks low so the core can be reached.  Shield: while any escort it has launched is alive, damage is cut to 10%. Kill the escorts, then hit the core before it launches more. It thinks in three phases, chosen by its health: 1 (above 66%)   launches flyers, slow bolts 2 (33% to 66%)  drops soldiers as well, faster fire 3 (below 33%)   drops heavies, rapid three-bolt volleys, launches faster It always hunts the player first, otherwise the lighthouse.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `phase_number()`, `take_hit()`

**Constants:** `MAX_HEALTH`, `ALTITUDES`, `CHUNK_PHASES`, `ORBIT_RADIUS`, `ORBIT_SPEED`, `SHIELD_FACTOR`, `FIRE_RANGE`, `BOLT_DAMAGE`, `FIRE_INTERVALS`, `LAUNCH_INTERVALS`, `MAX_ESCORTS`, `HULL_COLOR`, `ROCK_COLOR`, `TOP_COLOR`, `RING_COLOR`, `CORE_COLOR`

**Used by:**

- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/scout.gd`

**What it is:** Scout: small, fast, weak. Bio-mechanical: mostly flesh with a metal implant and a glowing eye. Chases the player in a weaving line and bites on contact. Goes for the lighthouse, but turns on the player if the player gets close. With no lighthouse in the level (the test arena) it just hunts the player. Steering only, no navigation mesh: it slides along walls and cover.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `MAX_HEALTH`, `SPEED`, `ATTACK_RANGE`, `ATTACK_DAMAGE`, `ATTACK_INTERVAL`, `TURN_SPEED`, `AGGRO_RANGE`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`

**Used by:**

- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/levels/test_arena.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/soldier.gd`

**What it is:** Soldier: the first alien that thinks. Bio-mechanical, armed with a ranged bio-bolt.  Scouts run on instinct. Soldiers run a small decision loop every 0.4s: intelligence 1 (tactical): holds range and strafes, shoots from a distance, falls back to heal when badly hurt, then returns. intelligence 2 (cunning): also flanks when it has allies, shoots while retreating, and judges the whole fight (allies, threats, recent losses). It pulls back early when the battle is going badly, and comes back when it has healed or help has arrived. The player's rank raises intelligence: from Sentinel up, soldiers are cunning. A soldier retreats at most twice, then fights on.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `BASE_MAX_HEALTH`, `TURN_SPEED`, `PREFERRED_RANGE`, `FIRE_RANGE`, `THINK_INTERVAL`, `MAX_RETREATS`, `REGEN_PER_SECOND`, `RETREAT_DISTANCE`, `RETREAT_MAX_TIME`, `REGROUP_MAX_TIME`, `FLANK_TIME`, `ALLY_RADIUS`, `TURRET_THREAT_RADIUS`, `LOSS_MEMORY`, `CUNNING_RANK`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`, `BOLT_COLOR`

**Used by:**

- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/enemies/heavy.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))

