# Enemies

Folder: `scenes/enemies`

Back to [index](README.md).


---

## `scenes/enemies/flyer.gd`

**What it is:** Flyer: a fast bio-mechanical wing-beast that attacks from the air in strafing passes. Decision loop every 0.4s: CIRCLE     orbit above the target at height, waiting for its moment DIVE       swoop at the target and fire BREAK_OFF  climb away after a pass RETREAT    below 35% health: flee high and far, heal, come back (at most twice) It hunts the player's jet first when one is airborne, then the player, then the lighthouse. It has no weapon: it dives screeching and rakes its prey with its talons.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `MAX_HEALTH`, `CIRCLE_RADIUS`, `CIRCLE_ALTITUDE`, `START_ALTITUDE`, `CRUISE_SPEED`, `DIVE_SPEED`, `THINK_INTERVAL`, `FIRE_INTERVAL`, `STRIKE_RANGE`, `JET_STRIKE_RANGE`, `JET_DIVE_SPEED`, `CLAW_DAMAGE`, `MAX_RETREATS`, `MIN_ALTITUDE`, `MAX_ALTITUDE`, `REGEN_PER_SECOND`, `FALL_BACK_HEALTH`, `RECOVER_HEALTH`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`

**Used by:**

- `scenes/base/alien_nest.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))
- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/heavy.gd`

**What it is:** Heavy: a tall, thin, almost human brute. Uses the soldier's brain, always cunning (it flanks, judges the fight and retreats when it is going badly), but it does not circle or pounce: it walks straight in and swings its long arms from three metres away.  Armour: shots do half damage. Its weak spot is the organic core between its ribs, which flares open for a short moment after each swing and takes double damage. Learn the rhythm: shoot it right after it hits.

**Script:** extends `res://scenes/enemies/soldier.gd`.

**Public functions:** `take_hit()`

**Constants:** `EXPOSED_TIME`, `ARMOUR_FACTOR`, `EXPOSED_FACTOR`, `CLOSED_COLOR`, `OPEN_COLOR`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/alien_nest.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/enemies/queen.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/mothership.gd`

**What it is:** The Mothership: the boss. A floating island of rock carrying an alien hive, with its glowing core hanging underneath, circling over the field.  The island breaks apart as it is hurt: three rim chunks fall away entering phase 2 and three more entering phase 3, and in phase 3 it sinks low so the core can be reached.  Shield: while any escort it has launched is alive, damage is cut to 10%. Kill the escorts, then hit the core before it launches more. It thinks in three phases, chosen by its health: 1 (above 66%)   launches flyers, slow bolts 2 (33% to 66%)  drops soldiers as well, faster fire 3 (below 33%)   drops heavies, rapid three-bolt volleys, launches faster It always hunts the player first, otherwise the lighthouse.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `phase_number()`, `take_hit()`

**Constants:** `MAX_HEALTH`, `ALTITUDES`, `CHUNK_PHASES`, `ORBIT_RADIUS`, `ORBIT_SPEED`, `SHIELD_FACTOR`, `FIRE_RANGE`, `BOLT_DAMAGE`, `FIRE_INTERVALS`, `LAUNCH_INTERVALS`, `MAX_ESCORTS`, `HULL_COLOR`, `ROCK_COLOR`, `TOP_COLOR`, `RING_COLOR`, `CORE_COLOR`

**Used by:** nothing found in code (entry point, attached in the editor, or unused).


---

## `scenes/enemies/queen.gd`

**What it is:** Stage 119: the Queen. No floating island any more: she is a huge, intelligent heavy that rules a hive. The old queen (the boss mission) is 2.4 times a man's size; a young queen, born when the hive has eaten enough, is 1.5 times and founds a daughter hive elsewhere (see hive_mind.gd). She fights like a heavy (flanks, judges the fight, exposed core after each swing) and calls her guards: a pair of soldiers every few seconds, faster when she is hurt.

**Script:** extends `res://scenes/enemies/heavy.gd`.

**Public functions:** `phase_number()`

**Constants:** `MAX_GUARDS`

**Used by:**

- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/scout.gd`

**What it is:** Scout: small, fast, weak, and vicious. A snapping, six-legged hunting animal: it chases the player in a weaving line, leaps the last few metres and bites on contact. Goes for the lighthouse, but turns on the player if the player gets close. With no lighthouse in the level (the test arena) it just hunts the player. Steering only, no navigation mesh: it slides along walls and cover.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `MAX_HEALTH`, `SPEED`, `ATTACK_RANGE`, `ATTACK_DAMAGE`, `ATTACK_INTERVAL`, `TURN_SPEED`, `AGGRO_RANGE`, `LEAP_RANGE`, `LEAP_TIME`, `LEAP_SPEED`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/alien_nest.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scenes/levels/test_arena.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/enemies/soldier.gd`

**What it is:** Soldier: a pack-stalker, the first alien that thinks. It behaves like a hunting animal, not a gunman: it has no weapon, only claws, teeth and a pounce.  Scouts run on instinct. Soldiers run a small decision loop every 0.4s: intelligence 1 (tactical): stalks, then circles its prey at a distance, snarling, and pounces from there (a fast leap that rakes on contact). Slinks away to heal when badly hurt. intelligence 2 (cunning): also flanks when it has allies, pounces while retreating, and judges the whole fight (allies, threats, recent losses). It pulls back early when the battle is going badly, and comes back when it has healed or help has arrived. The player's rank raises intelligence: from Sentinel up, soldiers are cunning. A soldier retreats at most twice, then fights on.

**Script:** extends `CharacterBody3D`.

**Signals:** `died`

**Public functions:** `take_hit()`

**Constants:** `BASE_MAX_HEALTH`, `TURN_SPEED`, `PREFERRED_RANGE`, `POUNCE_RANGE`, `POUNCE_TIME`, `POUNCE_SPEED`, `CLAW_RANGE`, `THINK_INTERVAL`, `MAX_RETREATS`, `REGEN_PER_SECOND`, `RETREAT_DISTANCE`, `RETREAT_MAX_TIME`, `REGROUP_MAX_TIME`, `FLANK_TIME`, `ALLY_RADIUS`, `TURRET_THREAT_RADIUS`, `LOSS_MEMORY`, `CUNNING_RANK`, `FLESH_COLOR`, `METAL_COLOR`, `EYE_COLOR`

**Used by:**

- `scenes/base/alien_nest.gd` (path reference (preload/load/scene change))
- `scenes/base/expedition_service.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/base/wave_manager.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scenes/enemies/heavy.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/enemies/queen.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))

