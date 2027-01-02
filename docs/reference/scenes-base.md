# Base defence scene

Folder: `scenes/base`

Back to [index](README.md).


---

## `scenes/base/alien_ecology.gd`

**What it is:** Alien ecology (Stage 77): the wilderness is not empty. - Eight satellite nests dot the plains between the base and the hive. - Three migrating swarms walk from nest to nest. Walk into one and scouts come for you. - Two wardens (huge heavies) patrol between the nests. They only exist as real bodies near you; far away they keep walking in the background. Kill one for points; it returns later. Everything stops once the hive is destroyed.

**Script:** extends `Node`.

**Public functions:** `setup()`

**Constants:** `NESTS`, `HERDS`, `HERD_SIZE`, `HERD_SPEED`, `HERD_DWELL`, `HERD_VIEW`, `HERD_ENGAGE`, `HERD_FREE`, `HERD_SCOUTS`, `WARDENS`, `WARDEN_SPEED`, `WARDEN_NEAR`, `WARDEN_FAR`, `WARDEN_RESPAWN`, `SPOT_RANGE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/alien_nest.gd`

**What it is:** The alien hive at the furthest north point of the map. Raids launch from here and fly back to it (see raid_director.gd). A jagged crater of dark spires around a tall hive heart with a pulsing magenta core, a slow ring and a pillar of light you can see for kilometres. Once the last mission is complete the hive goes dark: no glow, no beam, no raids. Solid: you stop on it, and aircraft crash into it.

**Script:** extends `Node3D`.

**Public functions:** `defeated()`

**Constants:** `POS`, `HIVE_SCALE`, `FINAL_MISSION`, `HEART`, `CRAWLERS`, `FLIERS`, `SWARM_RANGE`, `SWARM_STEP`, `GUARD_RANGE`, `GUARD_MAX`, `GUARD_TICK`, `PULSE_TIME`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/expedition_service.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_assault.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/radio_chatter.gd` (path reference (preload/load/scene change))
- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/mission_site.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/base/barracks_building.gd`

**What it is:** Stage 83e: the enterable Barracks. Walk in through the front door (it faces the troop bay). Centre: the command room with a holographic war table (press E at the table to open the dispatch board), a wall screen, a radio desk and Captain Novak, who runs the soldiers. West:   the bunk room with eight bunks and lockers; the soldiers currently at the lighthouse rest or stand about here. East:   the armoury racks and a small mess. Walls are solid; the doorway and the inner doorways are 3 to 4 m wide. World metres, built around Layout.BARRACKS (the front wall is 2 m north of that point).

**Script:** extends `Node3D`.

**Public functions:** `setup()`, `inside()`, `near_table()`

**Constants:** `HALF_W`, `FRONT_Z`, `BACK_Z`, `WALL_H`, `SOLDIER_NAMES`, `TABLE_LOCAL`, `SPOTS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/base_defence.gd`

**What it is:** Defend the lighthouse. Waves of scouts attack the base. The player and the turrets hold them off. If the power core is destroyed, it is game over.

**Script:** extends `Node3D`.

**Constants:** `MAIN_SCENE`, `SELECT_SCENE`, `WS`, `PLAYER_START`, `SILO_POS`, `DOOR_POS`, `DOOR_RANGE`, `DAY_LENGTH`, `FENCE_CENTRE`, `FENCE_RADIUS`, `RUNWAY_GATE`, `RUNWAY_START`, `TURRET_RING`, `TURRET_BEARINGS`, `HANGAR_POS`, `PAD_POS`, `DECK_Y`, `DECK_PAD_X`, `PAD_X`, `VEHICLE_ORDER`, `GROUND_ORDER`, `BOARD_DISTANCE`, `WAVE_REPAIR`, `FLIGHT_RADIUS` ...

**Used by:**

- `scenes/base/base_defence.tscn` (path reference (preload/load/scene change))


---

## `scenes/base/base_defence.tscn`

**What it is:** Scene for defending the lighthouse at the base: waves, turrets, comrades, hangar with aircraft.

**Scene file.** Root node type: `Script`. Script: `scenes/base/base_defence.gd`.

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_select.gd` (path reference (preload/load/scene change))


---

## `scenes/base/coach_service.gd`

**What it is:** Stage 83: the civilian coach. A white-and-amber coach runs a loop from the lighthouse gate to every standing colony's bus stop and back, so ordinary people can travel between colonies. It halts 20 s at each stop: waiting passengers walk to the door and board, others step off and walk to the shelter. Fallen colonies are skipped (the route is rebuilt every lap), and the tower radio calls departures and arrivals. Stage 117: the station has a beacon, a sign and a live departures board; the player can call the coach, board it as a passenger (window seat), ride the loop and get off at any stop.

**Script:** extends `Node`.

**Signals:** `rider_exit(colony_id: String, forced: bool)`

**Public functions:** `setup()`, `ride_offer()`, `call_offer()`, `call_coach()`, `kiosk_position()`, `riding()`, `board()`

**Constants:** `COACH_SPEED`, `HALT_TIME`, `FIRST_DEPARTURE`, `PASSENGER_SPEED`, `SHELTER_OFFSET`, `SEAT`, `LOOK_SPEED`, `COATS`, `NAMES`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/coast.gd`

**What it is:** Stage 84: a sea to the south of the lighthouse. Between bearings 72 and 94 degrees (south is 90) the plains end in a sandy shore 2.4 km from the lighthouse, with rocks, a foam line, a shallow sea out to 10 km, a pier with three moored boats, a breakwater, and the Harbour Light standing on a pile of rocks at its end (red and green lamps on the breakwater). The sea is a visual sheet 0.3 m above the plains (the same water shader as the lakes): nothing drives there and it is not solid, so it is only walked into as shallows.

**Script:** extends `Node3D`.

**Public functions:** `at()`

**Constants:** `A0`, `A1`, `SHORE`, `FAR`, `SEA_Y`, `PIER_ANGLE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/coast_life.gd`

**What it is:** Stage 121: life on the shore. The ocean (ocean.gd) and the south bay (coast.gd) had sand and foam but nothing living on them. This adds, all round the coast: - leaning coconut palms on the dry edge of the beach (none across the bay mouth), - reed and cattail beds in the shallows along both banks of the bay, - driftwood logs and dark kelp lines on the sand. Each of 24 sectors of the coast is one PropBatch (a handful of meshes) that switches off when you are far from it, so the whole coast costs a few dozen draw calls. Fixed seed.

**Script:** extends `Node3D`.

**Public functions:** `at()`

**Constants:** `SWAY_CODE`, `SECTORS`, `VIEW`, `PALM_SPACING`, `REED_SPACING`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/colony_landmarks.gd`

**What it is:** Stage 84: every colony gets its own landmark, standing just outside its mound on the side away from the lighthouse, so each one is recognisable from the air: silos, a radar tower, a twisted spire, a windmill, a harbour crane, a smokestack, a hill fort, a light tower, a water tower and an observatory. Glowing parts shine at night and go dark while the colony is lost. One batched mesh per material per landmark; nothing is solid.

**Script:** extends `Node3D`.

**Constants:** `OUT_GAP`, `SEEN_FROM`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/colony_watch.gd`

**What it is:** Colony and convoy visibility (Stage 76). - Every colony shows a tall light column you can steer by from far away: cyan when standing, flashing red while it is under raid, a dark smoking column when it has fallen. - At night, convoys that are too far to draw show as a small travelling lamp. - The tower radio calls convoy departures, arrivals and halts.

**Script:** extends `Node`.

**Public functions:** `setup()`

**Constants:** `BEAM_HEIGHT`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/compound_life.gd`

**What it is:** The compound lives on a clock and remembers raids (Stage 75). - Lamps: every light in the grounds fades up at dusk (and in storms) and goes off by day. - Shifts: the day crew head off at dusk, leaving only the night shift (guard, electrician). - Damage: a raid on the lighthouse leaves scorch marks, wreckage and fires around it. They burn down and are repaired over a few minutes, and are remembered if you leave and return.

**Script:** extends `Node`.

**Public functions:** `setup()`

**Constants:** `REPAIR_TIME`, `NIGHT_ROLES`, `MAX_MARKS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/compound_props.gd`

**What it is:** Stage 83b: fills the enlarged compound (fence radius 190) with the things a base this size needs. Everything is merged into one mesh per material, so hundreds of props cost a handful of draw calls. World metres, lighthouse at the origin, fence centred on (21, 0). Central Bus Station + barracks / troop bay (north), watchtowers and floodlights on the inner fence ring, sandbag nests, a solar field, water tower, fuel depot, medical tent, firing range, radio mast, wind turbines, container stacks, a rest garden and scattered trees and rocks. Nothing here is solid (you walk through it); the existing structures are left alone.

**Script:** extends `Node3D`.

**Public functions:** `build()`

**Constants:** `FENCE_CENTRE`, `GATE_ANGLE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/comrade.gd`

**What it is:** Comrade: one of the player's own soldiers, stationed at the lighthouse. Fights beside the player when the base is attacked. The player goes on missions alone, so while away the comrades hold the base (see GameManager.DEFENDED_PER_COMRADE).  Decision loop every 0.3s: GUARD      stand at an assigned post near the lighthouse ENGAGE     pick the best target in range (enemies closest to the base first, weakest first among those), keep distance, strafe, shoot FALL_BACK  below 35% health: take cover on the far side of the lighthouse from the nearest enemy, heal, return at 70% DOWN       out of the fight; back at the post after a delay (never lost for good)

**Script:** extends `CharacterBody3D`.

**Signals:** `downed`

**Public functions:** `take_damage()`

**Constants:** `MAX_HEALTH`, `SPEED`, `TURN_SPEED`, `FIRE_RANGE`, `PREFERRED_RANGE`, `FIRE_INTERVAL`, `DAMAGE`, `ACCURACY`, `THINK_INTERVAL`, `LEASH`, `FALL_BACK_HEALTH`, `RECOVER_HEALTH`, `REGEN_PER_SECOND`, `RESPAWN_TIME`, `BODY_COLOR`, `ARMOUR_COLOR`, `BOLT_COLOR`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/patrol_guard.gd` (path reference (preload/load/scene change))


---

## `scenes/base/dispatch_service.gd`

**What it is:** Stage 83: troop dispatch. Press K (rebindable) to open the dispatch board, pick how many soldiers (comrades) to send to a standing colony, and a military bus carries them from the gate to the colony's bus stop. Garrisoned colonies are much harder for a raid to overrun (raid_director scales its fall damage by GameManager.garrison_ready) and the soldiers shoot raiders during the attack, but some do not come home. The soldiers wait at the colony stop.

**Script:** extends `Node`.

**Public functions:** `setup()`, `stop_position()`, `open_board()`, `tracer()`, `resolve_raid()`

**Constants:** `BUS_SPEED`, `EMERGENCY_SPEED`, `LEADER`, `SOLDIER_POOL`, `STOP_GAP`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))


---

## `scenes/base/expedition_service.gd`

**What it is:** Stage 120: expeditions and caves. Twelve hidden sites are scattered over the island (six caves, three ore veins, three ruins, fixed for every game by a seed). Every game day a party of two soldiers and a scientist drives out from the lighthouse to the nearest site nobody has found, digs in for a few seconds and reports what they found (radio, points, qubits). You can find a site yourself by walking within 150 m of it. Found sites get a marker beam: - Ore veins pay 25 qubits every game day. - Ruins pay points and a scrap of history. - Caves can be entered (E at the mouth): a tunnel and a crystal chamber built out of sight above the map, with hive guards and a chest (once per cave). Found and looted sites are saved in GameManager.expedition.

**Script:** extends `Node`.

**Public functions:** `prompt()`, `act()`, `inside()`

**Constants:** `SITE_COUNT`, `PARTY_SPEED`, `DISCOVER_RANGE`, `ENTER_RANGE`, `ORE_INCOME`, `CAVE_BASE`, `NAMES`, `SOLDIERS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/far_colonies.gd`

**What it is:** Builds the ten far colonies (platform, buildings, tower, light pillar, name tag) 1.2 to 4.2 km out, plus nearest-colony and compass helpers. Distances are the DISTANCES const.

**Script:** extends `RefCounted`.

**Public functions:** `build()`, `position_of()`, `update_lod()`, `platform_top()`, `nearest()`, `compass()`

**Constants:** `DISTANCES`, `ANGLES`, `CYAN`, `RUIN_RED`, `PLATFORM_R`, `PLATFORM_H`, `RAMP_END`, `NEAR_BUILD`, `NEAR_FREE`, `GROUNDS`, `MOUND_BASE`, `WATER_SHADER`

**Notes:** Docking is handled in base_defence.gd (_colony_near, DOCK_RANGE).

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coast.gd` (path reference (preload/load/scene change))
- `scenes/base/colony_landmarks.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/base/ocean.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/mission_site.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))
- `scripts/trade_sim.gd` (path reference (preload/load/scene change))


---

## `scenes/base/fence_segment.gd`

**What it is:** One fence section (StaticBody3D) with health; aliens call take_damage on it.

**Script:** extends `StaticBody3D`.

**Public functions:** `get_attack_radius()`, `take_damage()`, `take_hit()`

**Used by:**

- `scenes/base/perimeter_fence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/flak_tower_body.gd`

**What it is:** Collision body of a hive flak tower. Rays and cannon fire call take_hit; the assault director listens to the `hit` signal.

**Script:** extends `StaticBody3D`.

**Signals:** `hit(amount: int)`

**Public functions:** `take_hit()`

**Used by:**

- `scenes/base/hive_assault.gd` (path reference (preload/load/scene change))


---

## `scenes/base/ground_detail.gd`

**What it is:** Stage 84: ground cover that follows the eye. Grass tufts and pebbles are scattered in a ring around the camera (deterministic per 5 m cell, so a spot always looks the same), as two MultiMeshes of under 1000 instances. Hidden when you are high up, inside the compound fence, in water, or on a road.

**Script:** extends `Node3D`.

**Public functions:** `setup()`

**Constants:** `CELL`, `HALF`, `TUFTS_PER_CELL`, `HIDE_ABOVE`, `FENCE_CENTRE`, `FENCE_CLEAR`, `MOVE_TO_REFRESH`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/grounds_kit.gd`

**What it is:** Builds everything outside the tower: hangar, taxiway, runway, control tower, starport, lighthouse door.

**Script:** extends `RefCounted`.

**Public functions:** `build()`, `runway_for_world()`, `deck_for_world()`, `heli_pad()`, `bay_position()`

**Constants:** `WS`, `CYAN`, `STEEL`, `TARMAC`, `AMBER`, `MOTOR_POOL_X0`, `MOTOR_POOL_STEP`, `MOTOR_POOL_Z`, `MOTOR_POOL_BAYS`, `DECK_H`, `RUNWAY_CX`, `RUNWAY_HALF_W`, `RUNWAY_Z0`, `RUNWAY_Z1`, `HELI_PADS`, `HANGAR_X0`, `HANGAR_X1`, `HANGAR_Z0`, `HANGAR_Z1`, `HANGAR_H`, `DEPOT_BAYS`, `ERRAND_CHANCE`, `TOWER_POS`, `TOWER_H` ...

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/base/hive_assault.gd`

**What it is:** The hive assault (Stage 79): the approach to the hive is a set piece. - Eight flak towers ring the hive. They throw bursts of flak at aircraft and spore mortars at anyone on foot, from a long way out. - When you fly toward the hive, a wing of three allied jets forms up on you and strafes the towers. Call-outs on the radio keep count. - Take every tower down and the hive is exposed: a bonus and a radio call. The towers stay down for the rest of the session. Everything stops once the hive is destroyed.

**Script:** extends `Node`.

**Public functions:** `setup()`

**Constants:** `TOWERS`, `TOWER_HEALTH`, `FIRE_RANGE`, `WING_RANGE`, `WING_DROP`, `FLAK_DAMAGE`, `MORTAR_DAMAGE`, `WING_NAMES`, `WING_SLOTS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/hive_mind.gd`

**What it is:** Stage 119: the hive behaves like a hive of bees. - Foragers: raiders are the foragers. Those that fly home alive carry food (raid_director.gd). - Examiners: the intelligent ones look at every load before the queen eats it. About one in four is rejected. What passes becomes hive food. - Chimera brood: with enough food the queen produces a young queen. She leaves the home hive with an escort and founds a daughter hive 3 to 16 km away. It is built by the next dawn, grows for a few days and then sends raids of its own. Humans taken when colonies fall come back as replicas (skin-toned soldiers) guarding the daughter hives. - Kill the young queen at her hive and it dies (points). Nothing runs once the home hive is down. Real bodies (the young queen and her replicas) exist only while the camera is within 700 m.

**Script:** extends `Node`.

**Constants:** `POLL`, `EXAM_TIME`, `REJECT_CHANCE`, `SPAWN_RANGE`, `FREE_RANGE`, `MAX_REPLICAS`, `SKIN`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/lift_platform.gd`

**What it is:** A slow open lift: a flat platform with no sides. Step on and it carries you between the ground and the runway deck. It stays where it stops; stepping off and on again sends it the other way. The player is anything in the "player" group.

**Script:** extends `AnimatableBody3D`.

**Public functions:** `setup()`

**Constants:** `SPEED`, `START_DELAY`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/lighthouse_base.gd`

**What it is:** The lighthouse. Enemies attack it. Damage hits the structure (base health) first. Once that is gone, damage goes to the power core. Core at 0 is game over. Built at unit size; the base scene scales the node (2x).

**Script:** extends `StaticBody3D`.

**Public functions:** `get_attack_radius()`, `take_damage()`

**Constants:** `ATTACK_RADIUS`, `DAMAGE_FACTOR`, `STEEL`, `DARK`, `CYAN`, `AMBER`, `CORE_LOW`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/missile.gd`

**What it is:** Stage 114: the guided missile. It is ejected upward from the silo, the motor lights, and from then on you steer it with the mouse from the nose camera. It flies a ballistic arc: the motor burns for a few seconds, then gravity takes over and it falls. Steering needs airspeed and costs speed, so over-correcting shortens the range. Left click (or Fire) detonates it early; otherwise it explodes on whatever it hits.

**Script:** extends `Node3D`.

**Signals:** `finished(impact: Vector3)`

**Public functions:** `launch()`

**Constants:** `GRAVITY`, `EJECT_TIME`, `BURN_TIME`, `THRUST`, `MAX_SPEED`, `TURN_RATE`, `SPEED_LOSS`, `LIFE`, `BLAST_RADIUS`, `BLAST_DAMAGE`, `BOSS_DAMAGE`, `ARM_TIME`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/missile_silo.gd`

**What it is:** Stage 114: the buried missile silo. A flush concrete pad in the compound with two sliding hatch doors, a pit, warning stripes, rim lights and a console that shows whether the silo is locked (rank), reloading (one missile per game day) or ready. The base scene decides what E does here; this script is only the model and its status.

**Script:** extends `Node3D`.

**Public functions:** `open_doors()`, `is_open()`, `launch_point()`, `near()`, `refresh()`

**Constants:** `HALF_X`, `HALF_Z`, `REACH`, `DOOR_SLIDE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/mission_runner.gd`

**What it is:** A mission played in the real grounds. Each mission has a marked site out in the world (a gold beacon and ring); fly or drive there, and the mission runs while you are inside the ring. Types: eliminate, survive, hunt, boss, and (Stage 99) rescue, retrieve, nest, defend (see data/mission_data.gd). Missions may carry modifiers, a time limit and bonus goals (flawless, swift).  The base may still be attacked while you are out. The game pauses and you pick: defend the base (mission lost) or carry on (the base fends for itself and you lose rank points). Progress survives a trip into a colony or the lighthouse and back.

**Script:** extends `Node`.

**Public functions:** `status()`

**Constants:** `SELECT_SCENE`, `BASE_SCENE`, `GOLD`, `ZONE_R`, `SPAWN_DISTANCE`, `FREE_DISTANCE`, `BOSS_WAKE_DISTANCE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/night_life.gd`

**What it is:** Night sky and night life (Stage 97): a slow aurora to the north over the hive, shooting stars, and fireflies drifting over the compound. All of it fades in with WorldEnv.night_amount().

**Script:** extends `Node3D`.

**Constants:** `FIREFLIES`, `AURORA_SHADER`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/ocean.gd`

**What it is:** Stage 118: the ocean round the island. A water sheet from the shoreline (scripts/coast_ring.gd) out to 46 km, a sand beach and a foam line along the whole coast, rocks along the shore and round the three shore colonies, and fishing boats anchored off them. Like the south sea (coast.gd) the sheet is visual, 0.3 m above the plains, and not solid.

**Script:** extends `Node3D`.

**Public functions:** `at()`

**Constants:** `SEA_Y`, `STEP`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/patrol_guard.gd`

**What it is:** A guard comrade walking a beat (an arc of the fence ring) and fighting aliens that come close. Spawned by base_defence._build_guards.

**Script:** extends `res://scenes/base/comrade.gd`.

**Public functions:** `begin_route()`

**Constants:** `WALK_SPEED`, `LEAD`, `PAUSE_AT_ENDS`

**Notes:** Beat limits are arc_start and arc_end in radians; the gate sector is excluded by the spawner.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/perimeter_fence.gd`

**What it is:** The fence ring around the grounds. Segments have health; `target_for(pos, tree)` tells ground aliens which section to attack, or null once they may walk through.

**Script:** extends `Node3D`.

**Signals:** `segment_destroyed(alive: int, total: int)`

**Public functions:** `build()`, `solid_at()`, `segment_broken()`, `alive_count()`, `integrity()`, `target_for()`

**Constants:** `SEGMENT_HEALTH`, `HEIGHT`, `CYAN`, `GATE_SPAN`, `GATE_TRIGGER`, `GATE_HEALTH`, `TRUCK_TRIGGER`

**Notes:** The segments near each gate position form an automatic gate (GATE_SPAN, GATE_TRIGGER): it opens for people near it, and solid_at() tells vehicles whether the fence blocks them.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/enemies/scout.gd` (path reference (preload/load/scene change))
- `scenes/enemies/soldier.gd` (path reference (preload/load/scene change))


---

## `scenes/base/radio_chatter.gd`

**What it is:** Ambient and event-driven radio chatter: the tower crew, radar and comms talk to each other and to the player. Everything goes through RadioVoice.say (subtitles, speech voice or a crackle), so it follows the Voice and subtitles settings. Lines are throttled so it never becomes spam.

**Script:** extends `Node`.

**Public functions:** `takeoff()`, `landing()`, `shift_change()`, `repairs_done()`, `assault_call()`, `ecology_call()`, `convoy_call()`

**Constants:** `CREW`, `AMBIENT`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/raid_director.gd`

**What it is:** Free-roam raids. From the alien hive in the far north, swarms of flyers launch at a colony or at the lighthouse, attack for a while, then fly back to the hive. They keep coming until the last mission has been completed (then the hive goes dark and the raids stop for good).  Out and home they fly in a straight line at 110 m/s with their own AI switched off; at the target their normal flyer AI takes over (they dive, fire, break off). Kill them and the raid is repelled (a few points). A swarm that spends its time over a colony and has done enough damage to it takes the colony: it falls, as after a lost mission. Colonies already fallen are not raided. Tuning: RAID_GAP, ATTACK_TIME, FALL_DAMAGE and the count formula in _launch().

**Script:** extends `Node`.

**Constants:** `TRANSIT_SPEED`, `CRUISE_ALT`, `FIRST_DELAY`, `GAP_MIN`, `GAP_MAX`, `ARRIVE_DISTANCE`, `COLONY_ATTACK_TIME`, `LIGHTHOUSE_ATTACK_TIME`, `FALL_DAMAGE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/raid_target.gd`

**What it is:** A stand-in target over a colony: raiders shoot at it, and the damage it collects decides whether the colony holds. The raid director reads `damage`.

**Script:** extends `Node3D`.

**Public functions:** `take_damage()`

**Used by:**

- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))


---

## `scenes/base/road_furniture.gd`

**What it is:** Stage 84: street furniture for the trade roads near the lighthouse: lamp posts every 90 m on alternating sides (they glow), and a distance board every kilometre. Skips bridges, water and the compound itself. Batched into a handful of meshes.

**Script:** extends `RefCounted`.

**Public functions:** `build()`

**Constants:** `LAMP_GAP`, `REACH`, `SIDE`, `FENCE_CENTRE`, `KEEP_OUT`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/road_kit.gd`

**What it is:** Builds the trade roads: raised asphalt strip with sloped shoulders, edge lines and a dashed centre line along each convoy route, trimesh collision near the lighthouse, and the sloped depot apron.

**Script:** extends `RefCounted`.

**Public functions:** `build()`

**Constants:** `TOP`, `HALF`, `OUTER`, `EDGE_LINE`, `LINE_Y`, `DASH_PERIOD`, `DASH_ON`, `NEAR_COLLISION`

**Notes:** Road numbers (top 0.3 m, half-width 5, shoulder 6.4) match TradeSim.surface_height, which vehicles use to ride the road.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))


---

## `scenes/base/telescope_view.gd`

**What it is:** The telescope on the lighthouse rooftop: a real look out over the world from the top of the tower. Move the mouse to turn, scroll to zoom (up to 30x), Esc or E to step away. Colonies are the real thing: zoom in on one and its detailed town builds in front of you, lit windows, smoke, tower and all. No labels; you find them by looking.

**Script:** extends `Node3D`.

**Constants:** `WS`, `RETURN_SCENE`, `EYE`, `FOV_WIDE`, `FOV_MIN`, `TURN`

**Used by:**

- `scenes/base/telescope_view.tscn` (path reference (preload/load/scene change))


---

## `scenes/base/telescope_view.tscn`

**What it is:** (no description yet: add one to docs/tools/descriptions.json)

**Scene file.** Root node type: `Script`. Script: `scenes/base/telescope_view.gd`.

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/base/turret.gd`

**What it is:** Vantage-point gun tower (Stage 95). A steel tower with a twin-barrel gun on top, placed on the perimeter where it can see over the fence. It fires on its own at the nearest alien in range. Walk to the foot of the tower and take the "Man the turret" prompt to sit behind the gun yourself: the mouse aims, fire shoots (faster and harder than the automatic gun), the gun heats up and locks briefly if you hold the trigger too long. base_defence.gd handles the prompt and moves the player; this script handles the rest.

**Script:** extends `StaticBody3D`.

**Public functions:** `damage_scale()`, `fire_interval()`, `shot_range()`, `apply_level()`, `can_mount_from()`, `exit_point()`, `seat_point()`, `mount()`, `dismount()`

**Constants:** `RANGE`, `FIRE_INTERVAL`, `DAMAGE`, `BOLT_COLOR`, `TOWER_HEIGHT`, `MOUNT_REACH`, `MANUAL_RANGE`, `MANUAL_INTERVAL`, `MANUAL_DAMAGE`, `HEAT_PER_SHOT`, `COOL_RATE`, `PITCH_MIN`, `PITCH_MAX`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/wave_manager.gd`

**What it is:** Spawns scouts in waves around the edge of the map. Wave n has 4 + 2 * (n - 1) aliens, at most 8 alive at once. Waves 1 and 2 are all scouts. Soldiers join from wave 3 (15% more each wave, up to 60%), flyers from wave 4 (up to 30%), heavies from wave 5 (up to 25%). Short break between waves. Waves keep coming until the core falls.

**Script:** extends `Node`.

**Public functions:** `is_active()`, `seconds_to_next_wave()`, `enemies_left()`

**Constants:** `FIRST_WAVE_DELAY`, `INTERMISSION`, `BASE_COUNT`, `COUNT_STEP`, `MAX_ALIVE`, `SPAWN_INTERVAL`, `SPAWN_RADIUS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/base/wind_prop.gd`

**What it is:** A prop that reacts to the weather's wind: a windsock that points downwind and lifts with the strength, or a wind turbine whose blades spin faster in gusts. Built from boxes.

**Script:** extends `Node3D`.

**Public functions:** `make()`

**Used by:**

- `scenes/base/grounds_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/base/world_events.gd`

**What it is:** Procedural world events (Stage 80). While the base is quiet, a director picks something to happen out on the plains every five to nine minutes, one at a time: supply drop     a pod falls from the sky; grab it (with a few scouts that come to guard it) meteor shower   at night, streaks across the sky and a rare crystal at the impact site distress beacon a stranded survivor guarded by aliens; reach them to be credited a rescue Each event is announced on the radio with a bearing and distance, shown as a light column and as a marker on the map, and times out if ignored.

**Script:** extends `Node`.

**Public functions:** `setup()`

**Constants:** `FIRST_DELAY`, `GAP_MIN`, `GAP_MAX`, `PICKUP_RANGE`, `AMBUSH_RANGE`, `SUPPLY_TIMEOUT`, `DISTRESS_TIMEOUT`, `SURVIVORS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))

