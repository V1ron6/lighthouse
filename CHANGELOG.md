# Changelog

All notable changes to Lighthouse are recorded here, one entry per stage.
Format follows [Keep a Changelog](https://keepachangelog.com/).

## Stage 123 - Outdoor reality: water, clouds, mountains

- Water (`FarColonies.WATER_SHADER`, shared by the ocean, the bay, lakes, rivers and colony ponds): the repeating sine lattice you saw in the screenshots is gone. Three rotated, scrolling layers of value noise make wandering swells; the normal comes from the height slope and fades flat with distance (no far shimmer); crests pick up foam; sky reflection at grazing angles; a little glint on the tops.
- Clouds (`weather_kit.gd`, `CLOUD_SHADER`): were flat white ellipsoids with a hard edge. Now 5 to 8 thicker, rounder puffs per clump (34 to 70 m), soft edges that fade where the blob turns away, bright tops and blue-grey undersides, noise-thinned. Darkening at night and in rain goes through the new `tint` parameter.
- Mountains and cone hills (`LandscapeKit._massif`): were 3-ring pyramids. Now 5 rings that narrow unevenly, 2 to 4 ridges down the flanks, ragged vertices, a wandering snow line, 10 to 14 sides for mountains and 8 to 11 for hills.

## Stage 122 - Rolling ground and wind on the coast

- New `scripts/relief_kit.gd`: 70 smooth swells of ground (350 to 1300 m wide, up to 42 m high, slopes 2 to 5 degrees). Height is the sum of the bells (`ReliefKit.height_at`); mesh blocks of 80 m cells (1600 m per block) are built from the same function, flat-shaded, coloured by height and steepness, with trimesh collision (layers 1 and 128). Added before the landscape in `base_defence.gd`.
- Swells keep clear of the compound (2.3 km plus radius), colonies, mission sites, the hive, all roads and the lighthouse-to-colony lines, the sea and the south bay. Lakes, rivers, cone hills and crystals (`LandscapeKit._clear`), satellite nests, daughter hives and expedition sites keep clear of the swells (`ReliefKit.blocked`). Lake and nest layouts therefore change.
- Palms, reeds and cattails now sway in the shared wind (`coast_life.gd`, shader with the global `wind_strength`).
- `docs/ENVIRONMENT_DECISIONS.md` extended with the terrain and wind decisions.

## Stage 121 - Environment, lighting and the game clock

- Less glow: bloom threshold 1.0 to 1.6, intensity 0.9 to 0.45, strength 1.0 to 0.7, bloom 0.04 to 0.015 (`DetailKit.polish`). Emissive surfaces are 60% of their old energy (`DetailKit.GLOW_SCALE`, `GroundsKit._mat`), compound glow colours and lit windows lowered, light pools 30% fainter at night, daytime sun 1.1 to 1.0, ambient 0.8 to 0.65.
- One clock: `WorldEnv.follow_game_clock` makes the sun, sky, fog, ambient light, stars, lamps and windows follow `GameManager.day_time` (the game clock), so sleeping, the room panel and colony visits move the sun too. Set in the base and in colony towns.
- HUD game clock (`game_hud.gd`, bottom right): HH:MM, part of the day (Morning, Afternoon, Evening, Night) and the date.
- New `scenes/base/coast_life.gd`: leaning coconut palms along the dry edge of the beach (none at the bay mouth), reed and cattail beds on both bay banks, driftwood and kelp on the sand. 24 sectors, one PropBatch each, hidden beyond 5.5 km.
- New `docs/ENVIRONMENT_DECISIONS.md`: the tree-of-thought write-up (what was chosen, rejected and postponed, including terrain relief).

## Stage 120b - Gap fixes

- New `CoastRing.is_sea(x, z, margin)` (beyond the shoreline or inside the south bay).
- Expedition jeeps now steer round lakes, rivers, the bay and the sea (`_steer`, `_wet`), and a jeep stuck for 10 minutes is moved to its site. Expedition sites are never placed in or beside water or the sea.
- Daughter hive sites (`hive_mind.gd`) and the eight satellite nests (`alien_ecology.gd`) are never placed in the sea, the bay, a lake or a river. (The nest layout changes as a result.)

## Stage 120 - Expeditions and caves

- New `scenes/base/expedition_service.gd` (free roam): twelve hidden sites fixed by a seed (six caves, three ore veins, three ruins), 2.5 to 15 km out, away from the coast, the south bay, colonies and the hive.
- Every game day (and once, 45 s after load) an expedition jeep (two soldiers and a scientist: speleologist, geologist, anthropologist or archaeologist, names from Ghana and elsewhere) drives from the lighthouse to the nearest undiscovered site at 28 m/s, digs in for 20 s and reports by radio. Found sites get a beam marker. You can find a site yourself by walking within 150 m of it (bonus points).
- Ore veins pay 25 qubits per day each. Ruins pay points and a line of history. Caves can be entered.
- Caves: E at the mouth teleports you into a tunnel (40 m) and crystal chamber (28 x 30 m, pillars, glowing crystals, two lights) built out of sight at y 3000 when you enter and freed when you leave. Three hive soldiers guard it. A chest holds 150 to 400 qubits (once per cave). E on the glowing ring leaves.
- `GameManager.expedition` (found and looted ids) is saved. Prompts hook into `base_defence.gd` (`_expedition_prompt`, action handler).

## Stage 119 - The hive

- New `scenes/enemies/queen.gd` (extends the heavy): the Queen replaces the floating Mothership as the boss. 2.4 times man size, 1200 hp, intelligence 3, bone crown and glowing brood sac, calls two guard soldiers every 16 s (12 s under half health). The boss mission (`the_mothership` id kept, now named "The Queen") uses her in `mission_runner.gd` and `mission_level.gd`; kill credit is `queen`; ribbon "Queen Slayer" (`kills_queen`); texts, dialogue and story updated; the missile treats her as a boss. `mothership.gd` is left in the project, unused.
- Foragers (`raid_director.gd`): raiders that fly home alive carry glowing loads of food (group `carrier`). Shoot one down on the way home for +30 points. Those that arrive hand their load to the hive. `_prune` now returns how many were removed.
- New `scripts/hive_state.gd` and `GameManager.hive` (saved): food, pending loads, delivered, rejected, daughter hives.
- New `scenes/base/hive_mind.gd`, added in free roam:
  - Examiners: every 45 s the pending loads are inspected, about 1 in 4 thrown out, the rest becomes hive food (radio note).
  - Chimera brood: at 5 food a young queen leaves with an escort and founds a daughter hive 3 to 16 km out (not near colonies, other hives, the coast or the south bay). A radio line gives her bearing. The hive is built by the next game day, grows for 3 days, then is mature.
  - Mature daughter hives launch raids of their own (half of all raids; `_from` in the raid director).
  - Within 700 m of a hive a real young queen (1.5x, 500 hp) spawns with replica guards: soldiers in human skin tone, 1 per fallen colony (2 when mature), up to 6. Killing the young queen destroys the hive (+400 points). Everything is freed beyond 1.4 km and stops when the home hive falls.

## Stage 118b - South bay opens into the ocean, curved aurora

- The south sea (Stage 84) was a narrow wedge between two bearings that just stopped at 10 km. It is now a bay (`coast.gd`, `_sea`, `_bay_point`, `_bay_banks`): it starts as the old harbour beach and widens with wandering banks (`CoastRing.bay_width`, `bay_half_angle`, `bay_mouth_deg`) until it runs straight into the ocean sheet at the shoreline, about 19.7 degrees either side of the pier bearing at the mouth. Sand and foam strips and rocks follow both banks. The ocean's beach skips the bay mouth so the two waters join with no sand wall.
- Colonies kept out of the bay: Vantage moved from bearing 80 to 48 degrees and the one at 100 to 112 degrees (`far_colonies.gd` ANGLES). Every colony near the bay now has at least 1.7 km of land to the bank.
- Aurora (`night_life.gd`): the flat sheet is replaced by a curved curtain (150 degree arc, 1200 m out, north side) with a ray shader that sways, fades at the sides and top and shifts green to violet.
- `GameManager.hive` dictionary added with save and load (for Stage 119, not used yet).

## Stage 118 - Coast and shore colonies

- Wrist map removed (`base_defence.gd`): the dark slab on the player's left hand filled the screen. `_wrist_on` now just frees any wrist map and shows the HUD minimap (docked top on foot, bottom in vehicles). `wrist_map.gd` is left in the project, unused.
- New `scripts/coast_ring.gd`: the map is an island. A wavy shoreline (about 17.5 to 18.7 km from the lighthouse) runs all round it. Every non-coastal colony has at least 700 m of land between its mound and the water (Vantage is the tightest, about 940 m).
- Shore colonies: Tidewater (300 degrees), Sable Bay (330) and Halcyon (355) are placed 850, 900 and 800 m inland of the shoreline along their bearings, so they now stand on the coast (Tidewater moved from 12.9 km to about 17.1 km). Roads, convoys, minimap and the bus route follow automatically because they read the colony positions.
- New `scenes/base/ocean.gd`, added in the base scene: an ocean sheet from the shoreline to 46 km (same water shader as the lakes and the south sea, visual only), a sand beach and foam line along the whole coast, 260 shoreline rocks, rock stacks in the water off each shore colony, and nine fishing boats (lofted hull, cabin, mast and lamp) anchored off each.
- The south sea from Stage 84 is unchanged.
- NOT TESTED. Things to check: Tidewater's platform and the lake round it, the beach edges, and whether hills beyond the shore show as islands (intended).

## Stage 117 - Bus station and coach rides

- Findable station (`coach_service.gd`): a 90 m cyan beacon column and light over the station, a big lit "BUS STATION" sign on two posts, a "BUS" painted on the road at the bay, a live departures board (coach at the platform / out on its route, next stop, seconds to departure) and an always-on pointer at the top right of the screen ("Bus station 135 m NE") while you are outside and more than 14 m away.
- Call the coach: stand at the departures board while the coach is away and press Use to recall it to the platform.
- Ride as a passenger: Use at the parked coach boards you. Your body is parked and hidden (like on a turret) and the camera sits in a window seat of the coach with mouse look. The coach drives its loop; the screen shows the next stop, distance and the stops after it. While it is halted at a colony stop, Use gets you off and takes you into that colony. At Central Station it drops you at the platform. Boarding makes the coach leave about 3 s later.
- A raid recalls you: if the base is attacked while you ride, you are put back at the station with an alert.
- Fix: coming back from a colony by coach never moved the player (the branch in `_resume_dock` was unreachable); you now step off at the station.
- Stage 117b, coach interior (`road_bus.gd`): the coach body is now a hollow shell (side walls with window openings, front and rear walls, roof, floor) with see-through glass. Inside: five rows of paired seats either side of an aisle runner, yellow grab poles and a ceiling rail, stop buttons, ceiling light strips with a soft light, a cab with dash, glowing gauges, steering wheel and driver's seat, and a "NEXT: stop" display over the windscreen that the coach service keeps up to date. Up to 16 seated passengers appear, matching the rider count. The window seat camera moved to (-0.85, 2.6, -1.2). The troop bus is still solid.
- Known limit: you can only board at the station, not at colony stops.

## Stage 116 - Jet and buggy remodel

- `detail_kit.gd`: new `Batch.loft(material, sections, sides, x)` builds a flat-shaded lofted body along Z from cross-sections (z, half width, half height, centre y).
- Jet (`aircraft_kit.gd`): the stretched-blob fuselage, prism nose and blob canopy are replaced by lofted shapes (pointed nose, chined forward body, wide waist, tapering tail, glass canopy). Added a cockpit tub with ejection seat, harness, stick and HUD glass; IRST ball and chin sensor; nose strakes and wing-root fairings; intake splitter plates and ramps; nozzle liner rings with glowing cores; flare dispensers; fin tip lights; a lofted drop tank on the centreline with fins; wingtip missiles; leading-edge rivet rows; and canard strakes on the interceptor.
- Buggy (`ground_vehicle.gd`, `_detail116_buggy`): round-tube roll cage with hoops and cross braces, bucket seats with bolsters, headrests and harnesses, dash with dials and steering wheel, rear engine bay with finned block, air filter, snorkel and twin exhausts, coil-over springs, a lofted bonnet and fuel cell, LED bar, tow hooks, spare tyre, mud flaps and a sump guard. Wheels with radius 0.45 or more (buggy, armoured car) get eight tread blocks and a brake disc.
- NOT TESTED in Godot. Loft winding is chosen per triangle (front face away from the section centre), so if a lofted part looks inside-out or missing, report it.

## Stage 115 - First-run fixes

First fixes from the user's first run in Godot (screenshots).

- Silo moved from (-45, 0, 20), which was inside the freight depot, to (-10, 0, -60) north of the garden.
- First-person gloves: the right sleeve ran back through the camera and filled the screen with a black block. It is now short and stops in front of the lens.
- Interior: the briefing-room board is taller with smaller text so it fits, and it refreshes its text every floor change (it showed "Rank: Recruit" at max rank). Server-hall boards are taller, with a smaller body, and moved 30 degrees off the wing doors so they no longer cover the "Cold Aisle" label. 3D label outlines thinned from 10 to 6.
- Missile model: segmented body with panel rings, seeker band and tip, stripes, canards, bigger tail fins with strakes, nozzle lip and cable fairings.
- Not fixed (need a clearer screenshot): HUD text overlapping near "Base / Shield" at the top left.

## Stage 114 - Missile silo

- New `scenes/base/missile_silo.gd`: a buried silo on the compound at (-45, 0, 20): flush concrete apron, two sliding hatch doors with chevrons, a dark pit, hazard stripes, glowing rim lights and a console with a status lamp and label (LOCKED / RELOADING / READY). The hatch opens during a launch.
- New `scenes/base/missile.gd`: the guided missile. Cold launch straight up for 1.3 s, then the motor burns until 7 s while you steer with the mouse from the nose camera. After burnout gravity takes over, so it flies a ballistic arc. Steering needs airspeed, is rate limited and bleeds speed. A red ring on the ground shows where it would land if the motor cut now. Left click or Fire detonates early; it also explodes on impact, after 60 s, or below the ground. Smoke trail, exhaust flame and light, and a fireball with a flash; the view holds in the blast for 1.8 s.
- Damage: 42 m radius, 620 at the centre falling to half at the edge. The Mothership takes 380 at most, so one missile never kills it.
- Rules (`game_manager.gd`): only rank Keeper of the Light can launch (`missile_unlocked`); one launch per game day (`missile_day`, saved; reloading ends at dawn, so sleeping until morning reloads). Works in raids and between waves, and the target is wherever you steer it. A missile that lands within 30 m of the lighthouse costs 80 base health.
- `base_defence.gd`: silo prompt and launch (E). The player's body stays put and is removed from the "player" group, like the turrets, while the camera rides the missile.
- New ribbon: Long Reach (5 launches). `Batch.cone_z` added to `detail_kit.gd`.
- Mouse only; no gamepad steering yet. Not tested in Godot.

## Stage 113 - Lighting and atmosphere

- Bloom (`glow`) and colour grading on every environment: outdoors (`world_env.gd`), the lighthouse interior and the roof deck. Contrast rises and saturation drops a little at night. Soft aerial-perspective fog. New "Glow (bloom on lights)" switch in Settings, saved with the other graphics options (`Quality.glow`).
- Day and night lights (`detail_kit.gd`): `lit()` materials are dim by day and bright at night, driven by the world's time of day. Used for colony house and hall windows, door lamps, the lighthouse slits and floodlights, and the compound's amber and cyan lamps and signs.
- Light pools: `pool()` makes a soft additive disc on the ground, invisible by day and fading in at night. Under every compound lamp, in front of each house door and the town hall, and around the lighthouse floodlights.
- Glass reads as dark glass by day (the colour is darkened; only the glow shows the colour).
- Not tested in Godot. Bloom needs Godot 4.3 Compatibility glow support; if it is missing, the switch does nothing and nothing else changes.

## Stage 112 - Detailing part 2 (machines and people)

- `detail_kit.gd`: `Batch.tube_z` and `tube_x` for barrels, axles and tyres.
- Ground vehicles (`ground_vehicle.gd`, `_detail112`): buggy gets mudguards, bull bar, bonnet slats, mirrors, a steering wheel, a spare wheel and a rear panel. Armoured car gets fenders, bumper and tow pins, rear deck slats, a stowage rack, turret hatches, smoke dischargers, a mantlet and gun sleeve. Tank gets track skirts, track links, engine grilles, exhausts, a bore evacuator, mantlet, muzzle brake with slots, a turret bustle, hatches and smoke dischargers. Turret parts are merged under the turret so they rotate with it.
- Aircraft (`aircraft_kit.gd`): jet gets a canopy frame, pilot helmet and headrest, intake rings, nozzle petals, gear legs with tyres, hubs and doors, flap and slat lines, a tailhook and a refuelling probe. Helicopter gets engine cowlings and exhausts, canopy frame, fuel pods, skid crossbars, a tail gearbox and a chin cannon on the gunship.
- First-person weapons (`weapon_models.gd`): gloved right hand on the grip, a sleeve back to the camera, and a support hand under the handguard on two-handed weapons.
- Gun towers (`turret.gd`): X bracing, foot plates with anchor bolts, deck joists, ladder cage hoops, corner floodlights; on the gun, cooling fins, muzzle brakes, ammo boxes, a front armour wedge, hatch, sensor eye, exhaust slats and a counterweight.
- People (`character_kit.gd`): belt and buckle, hip pouches, gloves, chin strap, shoulder lamp and a radio antenna on every biped (aliens unchanged).
- Not tested in Godot.

## Stage 111 - Detailing part 1 (outdoors)

- New `scripts/detail_kit.gd`: a `Batch` that merges all boxes, cylinders, prisms, rings and balls of one material into one mesh, plus builders for framed windows, door frames, houses, halls and the lighthouse tower. No collision; the plain solid underneath stays the physical shape. One fixed look (no quality scaling).
- Lighthouse tower: stepped plinth, 8 tapered ribs, 5 bands, 6 framed slit windows, a door, a flared gallery with posts and two rails, lantern mullions and rims, finial, lightning rod and 4 floodlights.
- Colony houses: plinth, corner posts, framed windows on every wall and storey, door frame with porch awning and lamp, and one of three roofs (steep gable, flat with parapet and rooftop gear, low gable). The roof is picked from the house position, so town layouts are unchanged.
- Colony town hall: plinth, cornice, parapet, portico with columns, pilasters, framed door and windows on all four walls, roof lantern.
- Compound: lamps get a base, tapered pole, arm and hood; watchtowers get bracing, ladder rungs, a cabin rail, a pyramid roof and a searchlight; water tower bands, catwalk, bracing, pipe and pump roof; radio mast plinth, platforms, antennas and strobe; bus station canopy ribs, post plates and post lamps.
- Vehicles, aircraft, weapons, towers and characters follow in Stage 112.
- Not tested in Godot.

## Stage 110 - Interior movement, feel and duties

- Walking feel (`interior_player.gd`): Sprint (Shift) with a stamina bar (about 4.5 s, then a short winded lockout), Crouch (Ctrl, slow and low), head bob, sway, footstep sounds that match your pace, sprint FOV kick, and camera shake.
- Camera shakes when the base is attacked and hard when the core is destroyed.
- Daily duties (`lighthouse_interior.gd`): five per game day, listed on the HUD. Share a meal, sit in the worship centre, work out, talk with 3 crew, visit 4 floors. Each pays 40 qubits, all five pay a 150 bonus. They reset every day.
- New ribbons: Dutiful (3 full days), Steady Hand (25 duties).
- Not tested in Godot.

## Stage 109 - Human life
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- NPCs sit. About a quarter to a third of the time a free crew member or resident gets up from their rounds, walks to a nearby chair, sofa, mess-hall bench or pew on their own floor, sits for 15 to 40 seconds and then walks back. While sitting they act it out: working, thinking, reading, eating at the mess benches, talking, stretching, or praying in the worship centre. New poses: eat, read, pray.
- Talk to a seated person and they stand up and face you. Raids and storms make them drop everything and run for cover as before. Night routines (cots) are unchanged.
- You can sit too: walk up to a chair, sofa, bench or pew and press Use to sit (the camera drops, you can look round), then Use again or any move key to stand.
- You can sleep: press Use at any bed to sleep until morning. The clock jumps to dawn (a new day if it wraps, with the daily grenade), wounded soldiers heal for the time skipped, and the game saves.
- You can work out on the gym treadmills: half an hour passes and the "workouts" stat counts up.
- Seats are registered in one list (`NpcScript.seats`), so new furniture only needs one `_register_seat` call to become usable.

## Stage 108 - Interior remodel 3: key rooms
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Hospital: every ward bed gets side rails, wheels, a drip bag and tube, and a bedside cabinet with a water jug.
- Mess hall: place settings (plate, cup, cutlery) on every table, a sneeze guard, tray stack and bread basket on the counter, and a fridge, oven and extractor hood behind it.
- Armoury: every weapon rack gets three detailed rifles (stock, receiver, barrel, scope, magazine, glowing cell) and a row of helmets.
- Worship centre: pew end panels, kneelers and hymn racks with books; an altar cloth with gold trim, candlesticks and an open book; frames and mullions round the stained glass; three chandeliers over the nave.
- Laboratory: microscopes and glass beakers with glowing liquids on the three benches.
- Reactor core: yellow handrails between the posts round the pool (the lift and door gaps stay open), pool-edge lights, the crane cable and hook, red valve wheels on the coolant pipes, and gauge panels on the generator pillars.
- Reactor control, server hall and the Command Centre already had hand-built detail and are unchanged.

## Stage 107 - Interior remodel 2: furniture and props
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- `scripts/interior_kit.gd` gained detailed furniture builders. The interior's shared helpers now call them, so every room that uses them is upgraded at once (dorms, wings, family quarters, dressed rooms, cots, props). Collision matches the old boxes, so movement and sitting are unchanged.
- Table: top, apron, legs, stretchers on long tables, and mugs, papers, tablets and files on top.
- Chair: cushioned seat, legs, backrest and top rail. Bed: frame, legs, headboard and footboard, mattress, blanket with a folded top, two pillows.
- Shelf: uprights, boards, back panel, rows of varied books and boxes. Lockers: plinth, doors with vent slits, handles, name plates, cap.
- Crates: corner posts, slat bands, lids. Sofa: legs, base, seat and back cushions, arms with caps, throw pillow. Plant: pot with rim and soil, six leaf clumps. Camp cot: rails, canvas, legs, blanket, fold, pillow.
- Props: barrels (staves, steel bands, bung), storage tanks (glowing bands, dome, gauge), desk terminals (monitor, stand, keyboard).
- Rooms that build their furniture by hand (reactor, hospital, lab, armoury, worship centre, mess hall and others) are not changed yet; that is Stage 108.

## Stage 106 - Interior remodel 1: shell and corridors
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- New `scripts/interior_kit.gd`: detail pieces laid over the bare walls of every interior room (no collision, so movement is unchanged).
- Round floors (Command Centre, Airlock): skirting, wainscot band, cornice, pilasters between the windows, four crossing ceiling beams, a ceiling pipe ring, eight light fixtures, floor tile rings and four vents. The lift wall (and the big screen in the Command Centre) stay clear.
- Square underground rooms: skirting, band and cornice on all four walls (stopping at doorways), pilasters, a coffer grid of ceiling beams, six light fixtures, two pipe runs with brackets, floor tile seams every 2.5 m and four wall vents.
- Wings (the joint rooms behind doorways): the same skirting, band, cornice, pilasters, beams, fixtures, pipe, vents and floor seams.
- Next in the overhaul: 107 furniture and props, 108 key rooms, 109 human life, 110 interior movement and objectives.

## Stage 105 - Quality of life
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Service record screen (pause menu > Service record): rank, points, qubits, day, kills by alien type, missions won, colonies retaken, survivors, soldiers healed, and every service ribbon with EARNED or progress (for example 12 / 25).
- Photo mode (F10): pauses the game, hides the interface and gives you a free camera (mouse look, move keys, jump/crouch for up/down, Sprint for fast, mouse wheel for zoom). F12 saves a clean picture (the hint text is hidden for it), H hides the hint, F10 or Esc exits. Gamepad cannot use it.
- In-game error log (F9, press again or Esc to close): shows the latest errors and warnings from the engine log file with their locations, so you can screenshot them. Buttons: Copy, Open folder. Godot 4.3 has no script hook for errors, so it reads `user://logs/godot.log`; file logging is now switched on in project.godot.
- Controls screen lists F9, F10 and F12.

## Stage 104 - Vehicle gameplay
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Gunner seat: in the armoured car and battle tank the mouse swings the turret independently of the hull (full 360 degrees); the chase camera and shots follow it. The Crouch key re-centres it. The mouse is captured while you drive these and released when you get out.
- Tank shell splash: the tank's round also hurts everything within 7 m of where it lands (half damage).
- Boost: hold Sprint while accelerating for 45% more speed and faster acceleration. It drains in about 3 s and recharges when released.
- Ramming: driving into aliens above 10 m/s damages them by speed (buggy x1, armoured car x1.6, tank x2.4). The buggy takes 3 hull damage per hit. The status line shows boost and ram count.
- aircraft.gd: `_fire_dir()` hook and stored shot impact point; base_defence.gd: mouse capture on board and exit.

## Stage 103 - Gun tower building
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- 16 tower pads on the perimeter ring (glowing "TOWER PAD" markers). Stand on one and press Use to build a gun tower for 800 qubits. It needs a free turret: one you own (Market) and your rank allows (slots grow with rank).
- Upgrade the tower you stand beside with U (new rebindable key): level 2 costs 600 qubits, level 3 costs 1200. Each level adds 35% damage, 15% faster fire and 15 m of range, for the auto gun and your own manual shots. The deck plate and tag change colour per level (cyan, gold, red).
- Towers and levels are saved. Older saves put the turrets you already owned on the first pads at level 1.
- Towers can still be manned during raids and at any time.

## Stage 102 - Story of the Hallucination arc
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Every Hallucination mission now has a radio briefing when it starts and a debrief when you win it (20 new transmissions, in the radio log too). The story builds across the arc: a voice on dead channels, the nests that sing at the Core's pitch, drivers who "stopped when it asked", and a signal coming from beneath the lighthouse.
- Fever dream ends the arc with the signal going silent.
- If Fever dream is won, both endings gain one extra closing page about the voice.
- New radio keys: start_<mission id> and done_<mission id> in `data/story_data.gd`.

## Stage 101 - Weapons and gear
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Throwables on foot: frag grenade (H, 1.6 s fuse, 130 damage in 8 m with falloff, shoves props) and EMP charge (J, freezes every alien within 15 m for 5 s and does light damage). Counts show at the bottom right. You carry up to 6 grenades and 3 EMPs; winning a mission gives +2 and +1, each new game day +1 grenade, and each destroyed nest +1 grenade (alien tech).
- Weapon tuning: in the Armoury every owned ranged weapon can be tuned up to level 3 (+15% damage per level, 500, 1000, 1500 qubits). Saved with the game.
- New game resets throwables and tuning. Both new keys are rebindable on the controls screen. Aim zoom and the rail sniper's scope zoom already existed.

## Stage 100b - Hotfix
- `turret.gd`: added the missing `Keybinds` const and typed the fire trigger (two parse errors that stopped `base_defence.gd` compiling).
- `lighthouse_interior.gd`: animation loops (spinners, rods, crowd, equaliser bars, lab aliens) skip nodes that have already been freed; this was the "Trying to assign invalid previously freed instance" crash on entering the lighthouse.

## Stage 100 - Save slots
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run. Testing is next year.
- Ten save slots per user. Slot 1 is the autosave (written by the game, load only). Slots 2 to 10 are the player's: choose where to save, and an occupied slot asks "Overwrite?" first.
- Every slot shows rank, points, qubits, day, missions, colonies standing and the time it was saved.
- Load game on the title screen now opens the slot list (autosave plus all manual saves). The pause menu has a new "Save / Load" entry, and the lighthouse system screen's save buttons became "Save / Load (10 slots)".
- Slots are encrypted like every save and each keeps a .bak. Deleting a user removes all their slots. Old saves become slot 1.
- Cloud backup still backs up the autosave only.

## Stage 99 - Hallucination (mission rework)
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run. Testing is next year.
- Four new objective types: rescue (walk up to survivor pods, each rescue counts for the compound), retrieve (collect cargo crates), nest (shoot brood nests that keep hatching aliens until they fall) and defend (keep a relay generator alive while aliens hit it; it is lost if it falls).
- The Hallucination arc: ten new missions (Lost patrol, Dead drop, Hive tap, Hold the relay, Lightning raid, Ghost signal, Burn the brood, Convoy salvage, Siege of the relay, Fever dream). Some require earlier wins, and Fever dream needs four of them. 30 missions in all; the Mothership stays last.
- Daily contracts: three generated missions per game day, scaled to your rank, always full reward, gone once done. They are saved and shown at the top of the board.
- Modifiers (a new mission may roll one; contracts may carry one): Swarm, Ambush, Elite guard, Supply line, Blitz (time limit). Each changes the fight and the reward.
- Mid-mission events: ambushes and supply drops while you fight at the site.
- Time limits (Lightning raid has one) and bonus goals: Flawless (never hurt) and Swift (under par time) each add 20% to the pay. The result screen shows a grade, S, A or B.
- Mission board shows objectives, limits, modifiers and bonuses, and why a mission is locked.
- Old saves still load; they simply start with fresh contracts.

## Stage 98 - Save vault
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run. Testing is next year.
- New `scripts/save_vault.gd`: saves, the user list (`profile.cfg`) and the password hashes (`accounts.cfg`) are now written encrypted (AES-256 with an integrity check). Editing them in a text editor does nothing; a changed or damaged file fails to open and the game falls back to the last good copy.
- Safer writes: each save is written to a temp file first, then swapped in, with the previous save kept as `.bak`. A crash mid-save can no longer destroy the save. Deleting a user also removes the `.bak` and `.tmp`.
- Old plain-text saves still load once and become encrypted at the next save, so nobody loses progress. Cloud backup uploads the readable save over https and restoring writes it back encrypted.
- Limit: the key is inside the game, so this stops casual editing, not someone who dismantles the game. Settings files (graphics, audio, keys) stay plain on purpose.

## Stage 97 - Night life and combat feedback
Free-hand stage (NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run). Testing is next year.
- Night sky (`scenes/base/night_life.gd`): a slow green-to-violet aurora curtain to the north over the hive, shooting stars every 7 to 16 s, and 90 fireflies drifting over the compound. All fade in only when it is properly dark.
- Combat feedback (`scenes/ui/combat_feedback.gd`): a hit marker on the crosshair (red on a kill) and kill-streak call-outs inside a 4 s window: Double, Triple, Multi, Rampage, Unstoppable, Legendary. Streaks give the music a small push. Works from the turret too.

## Stage 96 - Piano and battle music, gaps
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run. Testing moved to next year (97 testing, 98 export .exe).
- Music: new calm classical-style piano (rolling arpeggios and a singing melody over A minor, F, C, G), synthesised in code, original. It plays in quiet times and fades out as a fight builds.
- Battle: a driving sixteenth-note piano ostinato (from intensity 0.55) and a double-time kick and snare layer (from 0.82) join the drums and brass. Intensity now climbs faster (0.8/s), kills bump it more, and waves start at a higher floor, so fights reach full intensity quickly and ease back down slowly.
- Fix: the Account screen's Close button was below the bottom of a 720p window. The panel now scrolls, has Close at the top, and Esc closes it.
- Gap fill: gamepad bindings for Jump (R-Stick click) and Flashlight (Back), which had keyboard only. The mounted turret already uses the stick for aim and the right trigger to fire.

## Stage 95 - Gun towers, mountable turrets, detail
NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run.
- Turrets rebuilt as 7 m gun towers (legs, bracing, ladder, deck with rails and armour, twin 4 m barrels, radar dish, beacon, floodlight, sandbags, crates). Range 95 (was 42), damage 26, shown from 230 m.
- Moved from beside the lighthouse to vantage points on the radius-178 ring inside the fence (up to ten, north/hive side first, runway gate skipped, slid along the ring if a spot is in water). Ladder faces the compound.
- Mountable: walk to the foot of a tower, press Use ("Man the turret") to climb up and take the gun. Mouse/touch aims, Fire shoots (0.12 s, 30 damage, 170 m hitscan), heat gauge with overheat lockout, Use again to climb down. Works during attacks.
- Ground vehicles pitch with acceleration and braking (body dip and lift).

## Stage 94 - Claude addons 2
Free-hand stage (NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run).
- Four new colonies, fourteen in all: Halcyon (shore, fish and supplies, 8.2 km), Obsidian Gate (rocky, ammo, 13.4 km), Wren's Rest (mountain, wind-made fuel, 10.8 km) and Solace (desert garden city, supplies, 15.6 km). Placed to keep roads and mounds clear of the others. Each has its own mayor, town layout, people, dialogue, trade profile, vegetation and tint. Three new convoys (Cargo C-14, Tanker T-15, Air A-17). Everything that counts colonies already used `ColonyData.COLONIES.size()`, so fall/retake, the map, market, memorial and council banners (now spaced by count) all scale.
- Story and dialogue text says "fourteen" instead of "ten".
- Service ribbons (`data/ribbon_data.gd`): 14 ribbons for kills, heavies, flyers, a Mothership, missions won, colonies retaken, survivors rescued and soldiers healed. Each pays qubits and is announced over the radio. Stats and ribbons are saved. The lighthouse Command screen shows "Ribbons n of 14".
- Compass: a heading strip at the top of the screen on foot (north is the hive's direction).
- Saves from before this stage load fine (new fields default to empty). Note: the four new colonies start standing.

## Stage 93 - Claude addons
Realistic physics plus extras I chose (NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run).
Physics:
- Player momentum: speed builds and bleeds off (ground accel 42, friction 36 m/s2); in the air you keep your momentum and only nudge it (5 m/s2).
- Jump (default X, rebindable, about 1 m), with a 0.12 s grace after walking off an edge and a jump buffer.
- Fall damage: landing faster than 9 m/s (about a 4 m drop) costs 7 health per extra m/s; water softens it fully. Every landing dips the camera.
- Slopes: you stick to the ground walking downhill and slide off anything steeper than 50 degrees.
- Weapon sway: the gun lags behind the view and settles back (less when aiming).
- Bullets nudge crates and barrels where they hit; splash weapons blast nearby props away, falling off with distance. Colony crates and barrels are in group `phys_props`.
- Dead aliens burst into tumbling shards (real rigid bodies that bounce and settle, capped at 36 live) instead of just shrinking.
Addons:
- Footsteps by distance walked (louder sprinting, quiet crouching), a jump and landing thud.
- Health packs: aliens sometimes drop one (scout 10%, flyer 15%, soldier 18%, heavy 45%). It bounces, glows and heals 15 to 35 when you walk over it; fades after 40 s.
- Flashlight (default Z, rebindable).
- F12 saves a screenshot to `user://screenshots/`.
- New `scripts/phys_kit.gd` and `scenes/pickups/health_pickup.gd`.

## Stage 92d
- Backend tables renamed `lh_users`, `lh_saves`, `lh_meta`: other databases already have a `users` table with different columns, and `CREATE TABLE IF NOT EXISTS users` would have skipped it and then failed. Tests pass.
- `CloudBackup.SERVER_URL` set to https://lighthouse-zm99.onrender.com. NOT TESTED in Godot.

## Stage 92c
- Backend storage moved from JSON files to Postgres (Neon): `users`, `saves` and `meta` tables, created on first start; set `DATABASE_URL`. Survives redeploys. `npm test` now runs against an in-memory Postgres (pg-mem) and passes. Not run against a real Neon database yet.

## Stage 92b
- `CloudBackup.SERVER_URL` (scripts/cloud_backup.gd): put your deployed backend address there and it is built into the game; the Account screen then hides the address box. Left empty, players type an address as before. NOT TESTED.

## Stage 92
Backend: user accounts with passwords, and optional cloud backup (NOT TESTED in Godot; the Node server WAS run and its API tests pass; GDScript only had the bracket/indent, duplicate-local and duplicate-const scans).
- Passwords on this computer (`scripts/accounts.gd`): salted, iterated SHA-256 in `user://accounts.cfg`, never stored as text. New users must choose a password (4+ characters) at login; users from before this stage can still log in and set one on the Account screen. Deleting a user removes their password.
- Login panel has a password field; known users with a password must enter it.
- New Title > Account screen (`scenes/title/account_panel.gd`): set or change the password; back up the save to a server, or restore it (the old local save is kept as `.bak`). Server address is remembered; the cloud password is never stored.
- `scripts/cloud_backup.gd`: small HTTP client. Every call returns `{ok, error}` and never crashes; no server just means "still offline". The game only talks to the network when you press Back up or Restore.
- New `backend/` (Node + Express): register, login (scrypt, HMAC tokens, throttle), save upload/download (2 MB cap), delete account. `npm test` runs a self-contained API test. See `backend/README.md`.

## Stage 91
Sounds and the first colony interior (NOT TESTED in Godot; only the bracket/indent, duplicate-local and duplicate-const scans were run).
- New synthesized sounds (`scripts/synth.gd`, listed in `Sfx.SYNTH`): `siren`, `horn`, `engine` (loops), `wave`, `gull`, `step`, `chime`, `bell`.
- `Sfx.play_at(sound, position, volume_db, max_distance)` plays a 3D sound that frees itself; `Sfx.make_loop_player(sound)` makes a looping 3D player.
- Road buses hum while driving and honk when they leave and arrive. Ambulance buses (wounded) sound a siren. The coast has quiet surf and the odd gull. NPCs running for shelter have footsteps when near you. The ward round chimes; the Memorial Book tolls a bell.
- Colony towns have a Town Hall + Clinic you can walk into (door faces the plaza): cots and a medicine cabinet in the west half, a desk, notice board and map in the east half, lit inside.
- Two new locals: the Clerk (news, raid advice, how many colonies still stand, convoys) and the Medic (tells you which soldiers from that colony are healing in the lighthouse ward, live).

## Stage 90b
Hotfix for the load errors reported from Stage 89/90 (NOT TESTED in Godot; checked with a bracket/indent scan, a new duplicate-local scan and the duplicate-const scan only).
- `autoload/game_manager.gd`: `saved_fallen` was declared twice in `load_game()` (Stage 89 reused the name). Renamed the second to `saved_soldiers`. This one parse error stopped the GameManager autoload compiling, which caused almost every "cannot infer the type" error listed (armoury, barracks, base_defence, lighthouse_interior, login_panel, title_screen...).
- `scenes/base/barracks_building.gd`: `var c` read from a dictionary literal now has an explicit `Color` type.
- `scenes/interior/lighthouse_interior.gd`: `east` and `fallen` now have explicit `bool` types.

## Stage 90
In-game calendar and realistic time spans (NOT TESTED in Godot; only the bracket/indent check and duplicate-const scan were run).
- New `scripts/game_clock.gd`: one game day is 240 real seconds. `GameClock.span(seconds)` says "2 hours", "5 days", "3 weeks" or "2 months"; `GameClock.date_text(day)` gives a date such as "3 March, Year 1". `GameManager.day_count` counts days since the story began (saved).
- Wounded soldiers now recover in 4 to 14 days (was 240 s); the ward round, the radio and the barracks screen use days. The Command Centre screen and the barracks command screen show today's date.
- Aircraft repairs ("needs 2 hours of repairs") and colony deliveries ("due in about 12 hours") use game time. Raid and wave countdowns, mission timers and bus ETAs stay in seconds because they are urgent.

## Stage 89
Casualties, hospital and raid reactions (NOT TESTED in Godot; only the bracket/indent check and duplicate-const scan were run).
- Soldiers hit in a colony raid are now either wounded (60%, 45% if the colony falls) or killed (40%, 55% if it falls). Before this, casualties simply returned to the pool. Wounded soldiers ride an ambulance bus home and are admitted to the lighthouse hospital for 240 s (`GameManager.wounded`, `admit_wounded`); they do not count as available soldiers until they recover, and the radio announces each recovery. Killed soldiers are gone for good (one comrade removed from the inventory) and their names go on the memorial (`fallen_soldiers`). Both lists are saved.
- Hospital: wounded soldiers lie in the Recovery Ward beds (up to six) with their name tags and leave when healed (`_refresh_patients`). New "Ward round" console in the Hospital lists who is recovering and for how long. The Memorial Book and the Memorial Hall now also name soldiers lost in service.
- Barracks command screen shows soldiers in hospital and fallen.
- Raid reactions: barracks soldiers and the captain call "Stand to!"; people inside the lighthouse who are not seated take cover for 30 s when a raid hits the base (this only fires while the lighthouse interior is loaded during a raid).

## Stage 88
Re-furnishing the rectangular rooms (NOT TESTED in Godot; only the bracket/indent check and duplicate-const scan were run).
- Door lanes: after furnishing, anything standing in the lane in front of a doorway is removed (`_clear_door_lanes`), and consoles are moved at least 30 degrees away from door angles (`_away_from_doors`).
- Corners and walls: eight props per room (four corners, two spots on each of the north and south walls) from a theme per floor (`THEMES`, `THEME_OF`): crew, larder, medical, school, military, tech, utility, rec. Props: crates, lockers, shelves, plants, benches, terminals, tanks, barrels, pipes, banners (`_dress_prop`).
- Wayfinding: a lit guide strip on the floor from the middle of the room to every door; a sign over each joining doorway naming the room behind it; a directory of the whole floor (rooms and wings) on the north wall.
- Annex rooms have their own elevator console again, so you can leave from any room.

## Stage 87
Lighthouse floors merged (NOT TESTED in Godot; only the bracket/indent check and duplicate-const scan were run). 25 floors became 16 elevator stops. A merged floor keeps its own id, furniture, people and consoles, but its room is built beside its host at the same height and joined by a doorway (`ANNEX` in `lighthouse_interior.gd`).
- Reactor: Control (13) joins Core (14), on the east. Medical and Research: Hospital (6) joins Laboratory (12), west. School and Library: Library (9) joins School (8), west. Mess, Galley and Farm: Galley (4) west and Farm (21) east of the Mess Hall (5). Armoury, Training and Security: Training (11) west and Security (23) east of the Armoury (10). Depot and Utilities: Utilities (24) east of the Depot (22). Gym and Cinema: Cinema (20) east of the Gym (19).
- The elevator lists one stop per group (`GROUP_NAMES`); only the host has an elevator console. The room you stand in is the current floor (`_track_room`), so the floor label, lab/server/control animations, people, stations and crowd follow you from room to room.
- Wings can chain (`"slot": 1`): a second wing opens through the far wall of the first. Wings that would have blocked a joining doorway moved to the outer side (e.g. Kitchen and Cold Store west of the Galley, Locker Room and Firing Lane west of Training, Arcade then Swimming Pool east of the Cinema).
- Dialogue, stations and saves use the same floor ids as before.

## Stage 86
Deeper human intelligence (NOT TESTED in Godot; nothing was run, only the bracket/indent check and duplicate-const scan).
- Pathfinding: new `scripts/npc_nav.gd` (grid A* with string pulling around building boxes/circles, plus shelters and points of interest). `base_defence._register_nav()` registers the lighthouse, barracks, station and control tower, three shelters and six places to visit.
- Shelter: ground crew (`gr_*`) run (3.3 m/s) along a path to the nearest shelter when a raid hits the base or a storm passes 0.6, stay there (cowering in a raid, idling in a storm) and walk home when the raid is over and the storm below 0.2. Guards and the marshal hold their ground instead.
- Plans: Walkers, Settlers, Children (and rarely Mechanics, Fuel tech, Dockhand, Gardener) pick errands on their own: walk to the bus station, barracks, garden, tower or fuel depot, linger 8 to 16 s, walk home. `GroundsKit.ERRAND_CHANCE`.
- Conversations: press E on any ground crew member (`InteriorNpc.pick_talk`, `base_defence._crew_target`). New `data/crew_talk.gd`: per-role dialogue whose options change with the base state (base/core low, fallen colonies, raid, storm), what they are doing right now (`{doing}`, `status_line()`), bond (story at 2, a gift of 60 qubits at 3). New dialogue conditions `raid` and `storm`.
- Building footprints for routes are estimates; people do not collide with walls.

## Stage 85b
- All banners use the small notice now: `GameHud.show_banner` just calls `show_alert` (20 pt, 3 s at most), so wave, mission, flight and landing messages are small too.
- Raid and event notices are small now: new `GameHud.show_alert` (a slim dark strip, 20 pt instead of the 40 pt banner, gone after 3 s at most). Used for raid launched, arrived, repelled and fallen messages (`raid_director`, `colony_town`), the lighthouse and fence alerts, dispatch notices and radio titles when subtitles are off. Mission and flight messages keep the big banner. NOT TESTED in Godot.

## Stage 85
UI polish and performance (NOT TESTED in Godot). The dialogue box, HUD plates, room panels, colony HUD, story screens and controls screen were already restyled in Stages 47 to 49; this stage finishes what was left.
- Auto quality (`autoload/quality.gd`): if the frame rate stays between 1 and 20 fps for 12 s in a row (counted only after 15 s in the same scene, so loading hitches do not count), the graphics preset drops one step and a toast says so. Settings > Graphics > Auto quality turns it off. On by default.
- Interface size slider (Settings > Interface, 0.8x to 1.5x): scales the whole UI (text was small at 1280x720). Saved.
- Ground cover toggle (Settings > Graphics) for the grass and pebbles of Stage 84.
- Settings > Gameplay > Soldiers: switch for the leader's automatic dispatch (same flag as the dispatch board).
- Compound props are culled beyond 1500 m (700 m on the Minimal preset) so they cost nothing at range.
- Already in place and unchanged: Low and Minimal presets, FPS counter with per-category breakdown, display mode and resolution options.

## Stage 84
World pass (additions only: the ground height, compound, runway and roads are untouched). NOT TESTED in Godot.
- Sea and coast (`scenes/base/coast.gd`): to the south (bearings 72 to 94 degrees) the plains end in a sandy shore 2.4 km from the lighthouse. Foam line, 70 shore rocks, a shallow sea out to 10 km (the lake water shader, 0.3 m above the plains: visual only, not solid, nothing drives there), a pier with lamps and three moored boats, a rock breakwater with red and green lamps, and the Harbour Light on a pile of rocks (a real lamp that lights up at night).
- Colony landmarks (`scenes/base/colony_landmarks.gd`): each colony has its own silhouette just outside its mound on the side away from the lighthouse: Ashgrove silos, Northreach radar tower, Helix Point twisted spire, Dunmore windmill, Sable Bay harbour crane, Ironvale smokestack, Kestrel Hold hill fort, Lumen Reach light tower, Tidewater water tower, Vantage observatory. Their lights glow at night and go dark while the colony is lost. Visible from 16 km.
- Road furniture (`scenes/base/road_furniture.gd`): glowing lamp posts every 90 m on alternating sides of every trade road out to 3.6 km (skipping bridges, water and the compound) and a distance board each kilometre.
- Ground cover (`scenes/base/ground_detail.gd`): grass tufts and pebbles around the camera (an 85 m square, under 1000 instances in two MultiMeshes, stable per 5 m cell), hidden when you are above 70 m, inside the fence, in water or on a road; thinner on lower graphics settings.
- Shared batcher `scripts/prop_batch.gd`: one mesh per material.
- Not done: real terrain relief near the compound. The compound, runway, trucks and colonies all assume flat ground, so the hills and mountains stay where they were (far ring plus scattered hills).

## Stage 83
- Fleet detail (`scripts/aircraft_kit.gd`): jets gain panel lines, pitot tube, antenna, air brake, nose cannon, intake and nozzle rims, under-wing pylons with missiles, red/green navigation lights, tail strobe, wing stripes and wheels. Helicopters gain tail-boom ribs, strobe, antenna, exhaust stacks, sensor ball, searchlight, rotor hub and glowing blade tips, cabin windows and door seams, skid toes, navigation lights and under-wing missiles.
- Troop dispatch (`scenes/base/dispatch_service.gd`, key K, rebindable "dispatch"): open the board, choose how many soldiers (comrades) to send to a standing colony and press Send. A military bus (`scenes/vehicles/road_bus.gd`, olive, armoured, roof turret) drives them from the gate to the colony bus stop; Recall sends them home by bus. Posted soldiers wait at the stop.
  - Garrisons: `GameManager.garrison` (saved) reserves soldiers, so fewer defend the lighthouse while they are away. Each posted soldier makes a colony 60% harder to overrun in a raid and shoots the swarm every 3 s. After a raid each soldier has a 30% chance of being lost; if the colony falls, the garrison is lost. Losses are reported on the radio.
- Civilian coach (`scenes/base/coach_service.gd`): a white-and-amber coach loops from the lighthouse gate through every standing colony's bus stop and back, halting 20 s at each. Passengers walk from the shelter to the door and board, others step off and walk to the shelter. Fallen colonies are skipped; the tower radio calls departures and arrivals. Bus stops have shelters.
- Cockpit views cleaned up (`scripts/cockpit_kit.gd`): removed the thick canopy bows, glare shield and nose block that filled the screen; slim side rails, a small low instrument panel, dimmer gauge lights, a lower car hood. Interior camera near plane 0.3 (was 0.1) to stop depth flicker.
- Central Bus Station and Barracks (`scripts/station_layout.gd`, `scenes/base/compound_props.gd`): the coach and troop bus used to start at the runway gate, far from the player, so nothing was seen. Now the coach leaves from a signed station with platform, canopy, benches, kiosk and a 30 m cyan beacon at world (-20, -140) (north of the lighthouse); the troop bus leaves from the Barracks at (50, -152) (bay at (50, -136)).
- Compound fill for the enlarged fence: 8 watchtowers and sandbag nests, 24 floodlight poles on the inner fence, solar field, water tower, fuel depot, field hospital, firing range, radio mast, wind turbines, container yard, rest garden, ~90 trees and rocks. Merged per material (a handful of draw calls); not solid.
- Automatic reinforcement (`dispatch_service.gd`): when a raid is launched at a colony, Captain Novak (the soldiers' leader) orders soldiers out on his own, without asking. He sends about half the swarm's size (1 to 4), keeps at least one soldier at the lighthouse, and the troop bus drives faster (150 m/s). He announces it on the radio and as a banner. After the raid the surviving soldiers are sent home by bus (if the colony held). Soldiers you posted yourself stay put. A switch on the dispatch board (K) turns this off; it is saved (`GameManager.auto_dispatch`, default on).
- Enterable Barracks (`scenes/base/barracks_building.gd`): a real walk-in building at the troop bay with solid walls, a 4 m front door and three rooms. Command room: holographic war table showing every colony with live garrison counts (red when lost), a wall screen with soldier totals and auto-dispatch state, a radio desk and Captain Novak. Bunk room (8 bunks, lockers), armoury racks and a mess. The soldiers currently at the lighthouse stand about inside. Stand at the table and press E to open the dispatch board. K now only works inside the barracks (elsewhere it tells you to go there).
- 83f polish pass:
  - The bus station and barracks are on the minimap (pulsing markers) and on the signpost by the door ("^ BUS STATION", "^ BARRACKS").
  - You can ride the coach: stand next to it while it waits at the station and press E to travel to its next colony (opens that colony's town); coming back puts you at the station.
  - Coach passengers have names (mixed nationalities plus rescued survivors) and the radio announces who stepped off from where.
  - Props are solid now: watchtower legs, water tower legs, fuel tanks, tents, containers, radio hut, turbine bases, station posts and kiosk, range wall, tree trunks, and the barracks bunks, lockers, racks, crates and mess benches.
  - Soldiers inside the barracks now follow the real number at the lighthouse (refreshed every 5 s).
  - Captain Novak's dispatch call gives the bus ETA and says honestly if the swarm will get there first.
  - Posted soldiers fire visible tracers at the swarm during a raid.
- Fix: `base_defence.gd` assigned the minimap markers before the minimap existed (crash on start).

## Stage 82
- Human minds (`scenes/interior/interior_npc.gd`): every person in the game now has awareness, memory and small talk.
  - They notice you: heads turn to follow you within 8 m, and anyone who walks past within about 5 m greets you. First meetings are introductions ("I don't think we've met"), later ones use your name or rank, and they mention fallen colonies or an ongoing raid. Meetings are remembered in the save.
  - They talk to each other: idle neighbours pair up, face each other, gesture and trade short exchanges shown above their heads (a dozen scripts plus ones about fallen colonies).
  - They react: when the swarm arrives at the lighthouse, ground crew crouch and shout, tower staff warn each other, and afterwards they check on each other. Ground crew comment on storms.
  - Speech bubbles only show within about 18 m.

## Stage 81
- Rescued survivors move in: every survivor you reach from a distress beacon is saved with your game and settles in the garden as a "Settler" (look chosen from their name). They head off with the day crew at dusk.
- Memorial wall at the north edge of the garden lists every colony that has ever fallen, marked "lost" or "retaken", with candles. Updates when the base scene loads. Memorial list and survivors are in the save file and cleared on a new game.
- World events no longer repeat a survivor name already living in the compound.

## Stage 80
- World events (`scenes/base/world_events.gd`): while the base is quiet, one event at a time every 5-9 minutes (first after ~2.5 min), announced on the radio with bearing and distance, with a light column and a pulsing map marker (HUD map and wrist map).
  - Supply drop: a pod parachutes down; reach it on foot for qubits and points. Three scouts guard it.
  - Meteor shower (night only): streaks cross the sky for 20 s, then a crystal lands at the impact site worth double.
  - Distress beacon: a stranded survivor guarded by scouts and a soldier. Reach them for points and qubits. Emits `EventBus.survivor_rescued` for Stage 81.
- Events time out if ignored and stop once the hive is destroyed.

## Stage 79
- Hive assault (`scenes/base/hive_assault.gd`): eight flak towers ring the hive. Within 1.5 km they throw flak bursts at your aircraft (small hull damage when a burst is close) and spore mortars at you on foot. Towers have 220 health and can be shot with rifles, cannons and by your wingmen.
- Allied wing: flying toward the hive, three allied jets (Kato, Ortiz, Singh) form up on you and strafe the towers, with radio call-outs.
- Destroy all eight towers and the hive is exposed: +300 points and a radio call. Towers stay down for the rest of the session. Everything stops once the hive is destroyed.

## Stage 78
- Wrist map (`scenes/ui/wrist_map.gd`): on foot the minimap is no longer on the HUD. It is drawn on a screen strapped to your left wrist (lower left of the view). M still changes the zoom. In vehicles the HUD minimap returns.
- Weapon heat on the weapon: a glowing strip floats above the gun, growing with heat (cyan, amber, red) and blinking while overheated.
- Mission board: the Briefing Room wall now shows live information: next open mission and its description, open/done counts, colonies lost and your rank.

## Stage 77
- Alien ecology (`scenes/base/alien_ecology.gd`): eight satellite nests (spires, creep, glowing heart) between the base and the hive, fixed positions. Radar calls the first time you come near one.
- Migrating swarms: three herds of crawlers walk between the nests all the time. Walk into one and scouts break off and hunt you; they are freed when you leave.
- Wardens: two huge heavies (1000 health, hit hard) patrol between the nests. They are only real bodies near you and keep walking in the background; kill one for +150 points, it returns after ten minutes.
- All of it stops when the hive is destroyed.

## Stage 76
- Colony beacons (`scenes/base/colony_watch.gd`): every colony has a tall light column visible from far away. Cyan when standing, flashing red while under raid, a dim red flicker with a dark smoke column once fallen. Brighter at night.
- Convoys at night: trucks and planes too far to draw show as a small travelling lamp.
- Convoy radio: the tower calls departures and arrivals (always for lighthouse runs, now and then for others) and warns when a convoy is halted by a fallen colony.

## Stage 75
- Compound life (`scenes/base/compound_life.gd`): all lamps in the grounds fade up at dusk and in storms and switch off by day (also saves GPU by day).
- Shifts: at dusk the day crew leave one by one; only the guard and the electrician stay on night shift. They return at dawn. The chief announces each shift change on the radio.
- Raid damage: a raid on the lighthouse leaves scorch marks, wreckage and fires around it. Fires die down, the wreckage is cleared over about five minutes, and the tower reports when repairs are done. Damage is remembered if you leave the base and come back during the same session.
- Fire is now a rebindable key (Controls panel, COMBAT). Left click still fires too. In-game hint texts show your key.

## Stage 74
- Cockpit view (key V, remappable, remembered): first-person interiors for the jets, helicopters and ground vehicles (`scripts/cockpit_kit.gd`). Canopy/roll-cage frames, instrument dash with live speed / altitude / hull readout and a throttle bar, a stick or steering wheel that moves with your input, collective in helicopters, a gunner's sight slit in the tank. Head lags slightly behind the craft for a sense of weight. Exterior model hides while inside.

## Stage 73
- Hive pulse: the hive core throbs and sends out an expanding pink shock ring (small idle heartbeat every 90-150 s, big ring before a raid). New EventBus signals `hive_pulse`, `raid_launched`, `raid_arrived`.
- Raid warnings: 25 s before launch the hive spikes and the tower warns; on launch radar gives target, count and ETA; on arrival the tower/comms call it. Lighthouse raids also flash a soft red screen alert until the swarm is dealt with.
- Voice rework: radio and story speech sound more natural. Picks the best-sounding system voice (neural/natural first), a stable voice and pitch per speaker, brisk radio pace, radio click on open/close, text cleaned for speech (no shouted caps, units spelled out), and the queue waits for the speech to really end instead of a fixed timer.
- Story screen: narration is read sentence by sentence with pauses; the text is revealed in time with the voice (typewriter when no voice). First Next press shows the whole page, the second turns it.

## Stage 72
- Radio chatter (`radio_chatter.gd`): tower crew speak on take-off, landing, raids, colony events, missions, storms, gusts, hive proximity, plus ambient talk.
- Fix: duplicate `const WeatherKit` in base_defence.gd (parse error).
- Names: tower staff and ground crew now a mix of Ghanaian and world names (Yuki, Priya, Lars, Sofia, Dmitri, Mei, Mateo, Ingrid, Tariq added; Kojo, Abena, Efia, Nana etc. kept). Dialogue, desks and radio updated to match.

## Stage 71

Weather and wind. Not run in Godot yet.

- `WeatherKit` now publishes the wind (`wind_dir`, `wind_strength`, `gust`, `storm`): gusts come and go, the direction drifts, rain strengthens it. Showers (55%) and rare storms (10%, heavy rain with thunder) replace the old all-or-nothing rain.
- Lightning: a white screen flash with a flicker, a moment before the thunder.
- Aircraft in the air are pushed by the wind and shaken by gusts and storms (not cars).
- Aircraft are grounded while a storm is overhead (banner on trying to board).
- New `scenes/base/wind_prop.gd`: the heliport windsock points downwind and lifts with the wind; the power-yard turbine faces into the wind and spins with its strength. Trees already sway from the same wind value.

## Stage 70

Helipads, realistic jet landing, detailed ground vehicles, a lived-in compound. Not run in Godot yet.

- **Helicopters** now park on six ground helipads on an apron south of the aircraft stand (lit ring, big H, perimeter lights, numbers, windsock, fuel bowser, fire station, floodlights). They lift off vertically from their own pad and auto-land by flying over the pad, hovering and settling straight down, then spooling the rotors down. They no longer touch the runway or taxiway.
- **Jets** auto-land on the runway: intercept the extended centre line, fly a 3.5 degree glide slope at about 64 to 52 m/s, flare at 11 m, touch down 70 m past the threshold and roll out on the brakes (go-around if it overshoots). Available within 1100 m of the threshold. Approach lights added at the threshold. Needs `AircraftScript.runway` (set from `GroundsKit.runway_for_world`).
- **Ground vehicles** (buggy, armoured car, tank) get many more parts: fenders, suspension, light bars, bull bar and winch, mirrors, dashboards, track links, sprockets, reactive armour, smoke dischargers, cupolas, stowage, exhausts, spare wheels, antennas, plates, stripes. Materials are cached.
- **Compound life**: heliport, garden with fountain, hedges, trees, benches, flower beds, obelisk, play corner; power yard (generator hall, tanks, solar rows, wind turbine, radar, beacon mast); cargo yard with containers and crane; signpost by the door; 11 ground crew and walkers.
- Fix (after first test): power and cargo yards moved north of the transport road (it runs along local z -42 to -46 and x -42), garden moved between that road and the lighthouse and made compact, signpost text no longer overflows (5 shorter planks).
- **Compound enlarged**: fence radius 132 to 190 (about double the area, 64 panels). The gate moved along the ring to under the runway at z -158; the depot road now runs north along x -63 to z -150, east to the gate (`trade_sim.gd`). Minimap, telescope view, vegetation clearing, guards, patrols and wave spawns follow the constants.
- Jet auto-land lines up faster: intercept at 100 m/s with a 0.95 rad/s turn rate, a closer final-approach point (360 m), looser capture window, steeper allowed descent; slows to 52 m/s only on final.
- **Alien hive swarm**: 420 crawlers walk the actual hive rock (each patrols a line across one mesh triangle, so they sit on the surface) and 70 winged fliers circle the heart. Two multimeshes updated at 20 Hz, only while the camera is within 7 km; they disappear when the hive goes dormant. 
- **Hive guards**: when the player is on foot within 1.5 km of the hive, real hostile aliens (scouts 50%, soldiers 30%, heavies 10%, flyers 10%, set to hunt the player) spawn 55-90 m away, 5 to 14 at once (more the closer you are), respawning as they die; they are removed when you leave or after the final mission. Not triggered while you are in a vehicle.
- Files: `aircraft.gd`, `fighter_jet.gd`, `helicopter.gd`, `ground_vehicle.gd`, `base_defence.gd`, `grounds_kit.gd`.

## Stage 69
- **Rivers look natural.** The course is now a smooth meander (the bend drifts slowly instead of zigzagging, with width that varies along the way) built from shorter steps. Rivers look ahead and bend away from colonies, the hive and the lighthouse zone instead of stopping, so they flow around them.
- **Bridges where a road crosses a river.** Roads are no longer a ford: the river runs on and the road goes over a bridge (deck 3.4 m up, 48 m ramps each end, guard rails, piers standing in the water). The road strip is cut under the bridge. Cars and convoy trucks follow the deck and ramps, drive over without being slowed by the water, and the player walks across it; stand in the river under it and you still swim.
- Water queries are faster on long rivers (segments are grouped into bounding boxes). Nothing has been run in Godot.

## Stage 68
- **Flight tower staff now have the full dialogue screen** (same as the lighthouse crew): the receptionist, Chief Nana and the five controllers each have a greeting and three topics, with bond and "met" tracking. The player is frozen and the mouse freed while you talk.
- **Tower text fixed.** The lobby lift sign, the lobby notice, the door sign, the control-room sign and the lift-down sign were far too big and ran into each other; they are smaller and split over lines. Nothing has been run in Godot.

## Stage 67
- **The lighthouse staff have jobs.** Half of the extra people on every working floor now stand at a wall workbench with a lit screen and a small sign (DISPATCH, TRIAGE, SAMPLES, STOCKTAKE, INVENTORY and so on) and keep working; the rest still stroll, but their idle actions are stretch, look, think and work instead of waving. Named crew no longer wave either (unless it is their only action; kids and the plaza keep it). Nothing has been run in Godot.

## Stage 66
- **The flight control tower is open and staffed.** Walk in through the door on its west face (sign "FLIGHT CONTROL"); the lobby has a receptionist, benches and a lift pad. Ride the lift up to the glass control room at the top: five controllers (Ama, Kojo, Efua, Yaw, Abena) sit at desks along the windows looking out, and Chief Nana walks round a glowing radar table. Press use on a person to talk (their lines change with night/day and the aircraft on the field); stand on the corner pad to ride back down.
- The tower is rebuilt hollow in real metres (walls, doorway, glass walls and roof with collision, mast and beacon). Only available on peaceful visits to the grounds. Nothing has been run in Godot.

## Stage 65
- **Eight new floors** in the tower (elevator now scrolls, 25 floors): Commons Plaza (fountain, benches, cafe, shopfronts), Worship Centre (nave with pews, dais, choir risers, sunburst and stained glass; open to every belief), Gymnasium and Pool, Cinema and Arcade, Hydroponic Farm, Supply Depot, Security and Brig, Utilities and Cistern. Each has a station (colony news board, quiet moment, Memorial Book listing fallen colonies, projector, arcade, supply manifest that opens the market, etc.) and its own crowd.
- **Joint rooms (wings).** Every underground floor now has a doorway in its east and/or west wall leading to an annex 14 m deep: Briefing Room, Bunk Dorm, Laundry, Cold Store, Kitchen, Recovery Ward, Pharmacy, Art Room, Reading Room, Firing Lane, Locker Room, Clean Room, Coolant Pump Room, Turbine Hall, Cold Aisle, Wardrobe and Bath, Market Arcade, Barber and Tailor, Prayer Room, Memorial Hall (a lit plaque per standing colony, dark for fallen ones), Swimming Pool, Sauna, Arcade, Seed Vault, Loading Dock, Cell Block, Water Cistern. Door frames glow and a sign hangs over each doorway.
- Everything is built in code from boxes and cylinders in `lighthouse_interior.gd` (`WINGS` table, `_build_wings`, `_wing_*`, `_furnish_*`). Nothing has been run in Godot.

## Stage 64
- **Gamepad replaces the touch controls** (those are removed; the game is PC only). New `Gamepad` autoload: left stick moves, drives and flies (roll and pitch); right stick looks and, in aircraft, is the throttle (up = more); right trigger fires; left trigger zooms in. Cars: stick up is gas, down is brake and reverse, sideways steers.
- **Remappable gamepad buttons.** Defaults: A use / board, B crouch, X brake, Y next weapon, L-Stick sprint, LB throttle down, RB throttle up, D-pad Up flight assist, Down auto-land, Left launch assist, Right minimap zoom, Start pause. The controls screen has a new GAMEPAD column (click, press a button; swaps if the button is taken; saved in `keybinds.cfg`; Reset restores them) and lists the stick and trigger controls.
- A button press is turned into a press of whatever key the action is bound to, so every existing key action works on the pad. In menus (game paused, or no player in the scene) the first press of any pad button gives focus to the first button of the open panel so the d-pad and A work.
- Not done: in-world panels while playing (market, dialogue, council) are still mouse-driven; they go in the UI polish phase. Nothing has been run in Godot, and I have no pad here to try.

## Stage 63
- **Solid ground everywhere.** The flat plains are now thick collision boxes (one per run of cells, 20 m deep) instead of huge single triangles; the dug cells around water are split so no collision triangle is bigger than about 375 m. As a safety net the player is put back on top of the ground if they ever fall below it in the grounds.
- **Ground colour.** The plain green is replaced by a shader that makes the colour from world position: lush and meadow greens, dry yellow-green patches, bare earth patches and fine grain that fades out with distance. River and lake beds show brown earth.
- Nothing has been run in Godot.

## Stage 62
- **Real depth.** The plains are now built by `scripts/ground_kit.gd` (a grid of cells, merged where flat, split down to about 23 m where there is water) with the river and lake beds dug in: rivers 3 to 8 m deep with a rounded bed and sloping banks, lakes 5 to 12 m deep, deepest in the middle. The water surface sits just under the land, so water shows only where the bed is lower. Rivers are 50 to 140 m across, still broken where a road crosses (a ford). Every dug cell has its own collision, so you walk down the bank into the water.
- **On foot:** wading slows you the deeper it gets (up to 60%), no sprinting; deeper than 1.3 m you swim, floating with your eyes at the surface, at 40% speed, with the view drifting and the screen tinted blue.
- **Cars** slow as the water deepens (down to a crawl at 0.9 m) and are stopped at the bank in anything deeper ("DEEP WATER - CAN'T CROSS"); in a ford the car sits lower with the bed.
- Lakes keep 1.5 km from colonies and 2.8 km from the hive; rivers keep 1.2 km from colonies. Trees and rocks skip the dug ground. The old flat ground box is now only a dark floor 14 m below.
- The plains now also have collision out to 48 km (before, only 750 m round the lighthouse had any), so walking on foot at far mission sites no longer drops you through.
- Not done: aircraft, aliens and animals ignore water; no splash sound. Nothing has been run in Godot.

## Stage 61
- **Rivers.** Seven rivers wander in from the far plains and from the lakes toward the middle of the world, widening as they go (about 30 to 100 m across). They stop short of colonies, mounds and the lighthouse, and are broken where a road crosses (the road is a causeway over a ford). Lakes and rivers use the animated water shader (drifting ripples, foam, clear edges) and sit 0.4 m above the plains.
- **Water behaves like water** (`scripts/water_kit.gd` holds the shapes and answers "is this water?"). On foot you wade at under half speed, cannot sprint, your eyes sink to the surface, the view drifts with the waves and the screen turns blue. Cars are bogged down to 28% of their top speed and slow quickly when they drive in. Trees, bushes and rocks no longer grow in water.
- Not done: aircraft and aliens ignore water, and there is no splash sound yet. Nothing has been run in Godot.

## Stage 60
- **Colonies seen from outside are twice as big** (`ColonyData.EXT_SCALE = 2`): platform radius 260 m, towers up to about 150 m, the whole shell, the mound it stands on, the far-away version, the pillar of light and its lamp. Streets and people inside the town you walk in are unchanged. Docking range 520 m and ceiling 180 m, jet and helicopter landing deck doubled, return pad and launch point follow the new size, trade trucks and planes keep their true size on the bigger shell, the shell builds from 2 km.
- **Control tower** is about three times taller (roughly 70 m) and wider, with a bigger cab. Sizes are written out so collision stays square.
- Nothing has been run in Godot.

## Stage 59
- **The world is about twice as wide.** Colonies are now 4.9 to 16.3 km from the lighthouse (was 2.6 to 8.6) and sit at scattered bearings instead of evenly round a circle, the closest pair 4.7 km apart. The alien hive moved from 10 km to 22 km north and is drawn 2.2 times larger (a crater nearly 2 km wide, a heart almost 900 m tall, a pillar of light about 4 km high). The mission at the hive is fought south of it, scaled to match. Raiders leave from the crater rim, not inside the heart.
- The world was widened to match: flight limit 25 km, camera range 34 km, ground and telescope plane 90 km, mountain ring at 27 km (more and bigger mountains, kept clear of the hive), hills, lakes and crystals spread out to 23 km, the minimap has a fifth zoom (30 km). Raiders fly twice as fast (210 m/s) and trade convoys 1.9 times faster so the timings are about as before.
- Colony size is unchanged for now (see the note in chat).
- Nothing has been run in Godot.

## Stage 58
- Colonies now share the lighthouse's look. Every building, wall, tower, shed and street in a colony is painted in the lighthouse's palette (dark navy steel, lit by cyan and amber) instead of sand, brown and white. Plain colours keep their light and dark but turn steel blue; glowing lights, crystals and the colony ground (the biome sand, snow or rock) are unchanged. Seen from far away, the colonies' buildings and towers are the same steel blue. Fallen colonies stay dark ruins with their red beacon.
- Nothing has been run in Godot. This was my reading of "look very out modern compared to the lighthouse": the colonies looked plain and old-fashioned next to the sci-fi lighthouse. If you meant the opposite, tell me.

## Stage 57
- Fix: you still could not leave the car at the mission. Ground vehicles have their own exit check that only allowed it within a radius of the lighthouse; it now works anywhere once you are stopped (under 2.5 m/s).
- Nothing has been run in Godot.

## Stage 56
- Fix: no aliens at the mission site. Spawning only happened while you were on foot, and you arrive in a vehicle that you could only leave next to its own bay. Now the site tells you "Get out of your vehicle to start the fight" (banner, and the objective line reads "Leave your vehicle to begin").
- Cars can be left anywhere: stop (under 3 m/s) and press the use key. The car stays exactly where you left it, with its heading; walk up and press the use key to get back in. Jets and helicopters still leave only near their pad. A car left within 14 m of its bay still returns to the bay as before.
- Nothing has been run in Godot.

## Stage 55
- **Missions are now played in the real grounds.** Pick a mission as before; you appear at the lighthouse door in the free-roam world, and the mission has a marked site out in the world: a gold beacon visible for kilometres, a gold ring (75 m radius) on the ground and some cover. Fly or drive there (the status panel and cockpit objectives show "Site: 1.4 km NE"). Each mission has its own fixed site, 600 m to 2.5 km out, always clear of colonies and kept free of hills and lakes. The last mission (the Mothership) is fought at the alien hive.
- The mission runs while you are inside the ring: aliens spawn around you (on foot only), kills only count at the site, and "survive" missions only tick inside the ring. Mission aliens always hunt you, wherever the lighthouse is. Move more than 320 m away and they are removed, so a horde never follows you home. The Mothership wakes when you come within 600 m.
- The base can still be attacked mid-mission, with the same choice (defend the base and lose the mission, or carry on and lose rank points). Raids from the hive pause while a mission is running.
- Progress survives a trip into a colony or the lighthouse and back (`GameManager.mission_progress`, not saved to disk). Dying fails the mission; finishing pays out as before and the result panel offers "Keep roaming" or "Back to missions".
- The old arena scene (`mission_level`) is no longer used by the game.
- New: `scripts/mission_site.gd`, `scenes/base/mission_runner.gd`. Enemies gained a `hunt_only` flag.
- Nothing has been run in Godot.

## Stage 54
- The aliens are animals now, not gunmen. No more lasers from scouts, soldiers or flyers (only the Mothership still shoots).
  - **Soldier** (new model): a hunched pack-stalker with a skull full of fangs and a snapping jaw, bone spikes along the back, ribs showing, clawed feet and a barbed tail. It stalks, then circles you at about 8 m (creeping in when you are further), snarling, and pounces: a fast 0.5 s leap that rakes for 1.5x claw damage on contact (12 per claw swipe). Soldiers tear straight into the lighthouse, gates and comrades. Retreat, flank and the "cunning from Sentinel" thinking are unchanged.
  - **Scout** (new model): six-legged jackal-insect, six burning eyes, a jaw that never stops chattering, back spines and a barbed tail. It now also leaps the last 5 m at you.
  - **Heavy** (new model): tall, thin and almost human, about 3 m high, with long legs, an open ribcage with the core glowing between the ribs, arms that hang to the knees and end in claws, a long horned skull. It walks straight in (no circling) and swings from 3.4 m for 26 damage with a slam. The core still flares open for 1.2 s after each swing and takes double damage; armour still halves other hits.
  - **Flyer** (new model): fanged, snapping maw, hanging hooked talons, jagged wing tips. It dives screeching and rakes with its talons (14 damage, at most once per 0.7 s) instead of firing. Against jets it dives faster (46 m/s). Flyers could not climb above 70 m, which put raiders under the high colonies; the ceiling is now 650 m. Raid damage to a colony is tripled per hit to make up for the slower attacks.
  - New synthesised sounds: `snarl`, `screech`, `slam`.
- Nothing has been run in Godot. The models are built from boxes, prisms and blobs; if a part looks misplaced, tell me which alien and where and I will nudge it.

## Stage 53
- Fix: landing at a colony during a raid showed nothing. The raid was only shared with the colony town once the swarm had reached the colony, so landing while it was still flying in found no raid: no aliens, and weapons stayed holstered. It is now shared from launch, so the swarm is in the town the moment you land (weapons out) whenever the colony is the target.
- Nothing has been run in Godot.

## Stage 52
- Users can be deleted. The login screen's "On this computer" list now has a Delete button beside each user; it asks twice, then removes the user and their save file (`GameManager.delete_user`). The user who is logged in shows "In use" and cannot be deleted (switch to someone else first).
- Nothing has been run in Godot.

## Stage 51
- Faster vehicles: buggy 32 to 60, armoured car 24 to 46, battle tank 15 to 30 (m/s top speed); jets have less drag (fighter about 720 km/h, interceptor about 830); helicopters and gunship drag halved (about 215 km/h). The speed dial for cars scales itself. Maximum altitude raised from 140 to 600.
- Leaving a colony puts you back in the vehicle you arrived in, on the colony pad (cars drive off, helicopters lift off, jets leave already airborne over the rim). The pad prompt reads "Return to your <craft>". Auto-land and leaving the craft still use the lighthouse as home. Colony platforms now count as floors for jets and helicopters. Walking out the lighthouse door still works as before.
- Raided colonies are no longer peaceful: if you land while a swarm is attacking, the survivors follow you down and attack the town (weapons come out, 60 s minimum to beat them). Kill them all for the raid reward; run out of time and the colony falls. Leave early and the survivors resume the attack over the colony in the grounds with the damage so far. State lives in `GameManager.raid` and `GameManager.dock` (not saved).
- Nothing has been run in Godot.

## Stage 50
- Structures are solid. Aircraft now crash into things (new `_obstacle_sweep` in `aircraft.gd`, physics layer 8): the lighthouse, control tower, runway pillars and pier caps, gantry posts, colony buildings (the outer shell of a colony is now solid too, it used to be scenery only), and the new far scenery. A hit stops you at the surface, bounces you off and costs hull by speed (20 to 160, at most once per 0.8 s); at zero hull you are shot down as usual. The runway deck is left out so you can still land on it. Mountains, hills, crystal fields, floating islands and the hive are solid for walking and driving as well.
- Alien hive at the furthest north point of the map (10 km north, `scenes/base/alien_nest.gd`): a dark crater with nine spires, a hive heart with a pulsing core, a slow ring and a magenta pillar of light, with glowing gems. It appears in free roam, and "Alien hive: distance direction" is added to the flight objectives.
- Raids (`scenes/base/raid_director.gd`), free roam only: the first about 90 s after you step outside, then every 4 to 7 minutes, a swarm of 3 to 8 flyers (more as you complete missions) launches from the hive at either a standing colony (60%) or the lighthouse (40%). You get a banner and a radio entry with the target and ETA. They fly out at 110 m/s, attack for 45 s (70 s at the lighthouse) with the normal flyer AI, then fly home and vanish into the hive. Kill them all and the raid is repelled (points). If a swarm does 1100 damage to a colony it falls, as after a lost mission (at most 5 fallen at once). Colonies already fallen are not raided.
- The raids stop for good, and the hive goes dark (no glow, no beam), once the last mission ("The Mothership") has been completed.
- Nothing has been run in Godot.

## Stage 49
- Colonies pushed far out: 2.6 to 8.6 km from the lighthouse (was 1.2 to 4.2), still in every direction. Flight area 10.4 km, ground plane 60 km, cameras see 16 km, minimap zooms 250 m / 800 m / 3 km / 12 km. Lorry and plane trips take proportionally longer.
- New far landscape (`scripts/landscape_kit.gd`, a few draw calls): a ring of snow-capped mountains at 12 km that ignores fog and is tinted by the time of day; rolling hills; lakes; glowing crystal fields that brighten at night; six floating islands drifting up and down with a crystal under each; and a ringed planet with a moon in the sky. Placement keeps clear of every colony and every trade road. Everything is scenery (not solid). Counts drop on lower quality presets.
- HUD plates: the lighthouse HUD (floor name, rank, qubits), the bottom prompt and the toast now sit on navy plates with a cyan or gold stripe; the prompt only shows while it has text and reads "[E] ACTION". The story pages have a gold title with a cyan rule, a text plate and square navy buttons. The colony town uses the shared game HUD, so it already matches.
- Nothing has been run in Godot.

## Stage 48
- Character screen (`scenes/ui/character_panel.gd`), opened from the desk machine in your room (floor 16, the desk with your name above it): weapons grid on the left (owned, equipped and selected borders), item details with stat bars and Equip / Unequip, a gold silhouette in the centre, and on the right your name, rank, level, points to the next rank, lighthouse and core health, missions won, colonies standing, turret and comrade slots. Esc closes.
- Minimap keeps its design and gains a blue grid, faint broken outer rings, compass ticks, a pulsing glow around your marker and four zoom dots (current range lit, M still cycles).
- Interior stations can now have a fixed angle and a "desk" style (no console box) so the desk itself is the interaction point.
- One look for every menu: global theme (`ui_theme.gd`) now uses the same square corners, navy fills and cyan edges as the shop screens, so every popup (ranks, cheats, saves, radio, colonies and the rest) matches. Settings and the pause menu moved to the same navy/cyan, and the dialogue's lime accent is now cyan with gold speaker name. Popup titles are gold.
- Runway raised into the sky: the deck now sits on pairs of concrete pillars (caps between them) with truss girders under both edges, 11 units up (16.5 in the world), with an aircraft lift frame at the end of the taxiway. The road and the fence gate pass underneath it, with no pillars in the road's gap, so the car track no longer merges with the runway. Markings and edge lights moved up with it.
- Aircraft now have a per-position floor (`_floor_y()` and `Aircraft.decks`): jets launch from, land on and auto-land onto the deck, and fly off its end or under it normally. Jets start on the deck (`RUNWAY_START` y is the deck height). The deck is cleared when the grounds scene closes.
- Jets are no longer capped near 300 km/h: drag was tuned for that ceiling (thrust 24 gave about 260, thrust 32 about 300). Drag is now 0.0012, so the fighter tops out near 510 km/h and the interceptor near 590. Throttle and the assist behave as before.
- Fixed being stuck with the nose pointing at the sky: with almost no airflow the stall check never fired and the controls had no authority. Below 35 m/s with the nose high, the nose now drops by itself (and shows STALL), so you tail-slide out and recover.
- Aircraft now park on the raised deck, in a row along its east edge (pads are smaller), instead of on the ground. Helicopters lift off from the deck. The deck is solid, so you can stand on it. An open lift (`scenes/base/lift_platform.gd`: a flat platform with no sides, slow, 3.2 units a second) at the deck's west edge carries you up: step on, it waits a moment, then rises to deck level; step off and on again at the top to come back down.
- Nothing has been run in Godot.

## Stage 47
- Dialogue restyled: dimmed scene with thin lines top and bottom, big speaker name, your replies as full-width bars at the bottom left (lime accent stripe, `+` on the right, bright lime when hovered), "[Esc] LEAVE" bottom left and your name bottom right. Number keys still pick replies. No portrait yet.
- Controls screen rebuilt: framed centred panel with scrolling groups (Movement, Combat, Vehicles, Interface, Fixed), two bindings per action (Key A and Key B), key caps that turn gold while waiting, Backspace clears Key B, Reset to defaults, Esc to go back.
- Keybinds: second slot per action saved in `user://keybinds.cfg` (`[alt]` section), `matches()` / `held()` / `hit()` check both keys, conflicts swap, both keys are written to the InputMap. Pause, map, use, assist, land and launch all follow either key.
- Loans screen redone in the Market's frame: animated backdrop, tab strip (Loans is now a fourth tab next to Missions, Market and Armoury), qubit chip, a summary column (Qubits, You owe, Owed to you, Borrow limit) and cards with a coloured stripe for requests, your loans (lent in green, owed in red with Repay now), borrowing, the colony ledger and news. Esc goes back to the lighthouse.
- Nothing has been run in Godot.

## Stage 46
- Fix (root cause of "nothing shows"): `set_anchors_preset(FULL_RECT)` on a Control made in code leaves its size at 0. All 49 uses now call `set_anchors_and_offsets_preset`. That restores the dim and panels behind the settings terminal in the room, the centred login (and its dim), the animated lighthouse backdrop on the title screen, the pause and loading overlays, the telescope scope and more.
- Title screen: rank, colonies and qubits panel stays hidden until someone is logged in.
- HUD on foot: stats panel moved up and made smaller, Pause button smaller, "under repair" lines removed from the status text.
- Pause menu is now one shared script (`scenes/ui/pause_menu.gd`): Resume, Settings, Controls, Leave (levels only), Main menu (saves, then the title screen). It also works inside the lighthouse (P or Esc).
- Lighthouse menus: only one can be open at a time, and a dark dim sits behind them.
- Command-centre FLEET screen: one line per craft and a rolling ticker if the list is longer than the panel.
- Armoury floor: the weapon racks and the vault console open the real Armoury screen.
- Armoury: the right-hand column scrolls vertically, more stat rows (accuracy, heat per shot, DPS, pellets, blast, chain), descriptions for defences, crew and vehicles.
- Pictures: 14 new 2D icons (fighter jet, interceptor, gunship, buggy, armoured car, tank, turret, heavy turret, shield barrier, beam amplifier, comrade, ammo, fuel, supplies) so every Market and Armoury item has a picture; Market card art is larger.
- Missions are now tracked as completed (saved per user). Completed ones are marked [DONE] in the list. A replay pays 25% of the qubits and no rank points, so one easy mission can't be farmed for rank. Older saves start with none marked.
- Fix: starting a new game (or loading one whose intro hadn't been seen) showed a blank grey screen. The interior asks for the intro story while the loading screen was still busy, and the loader dropped that request. It now queues it and carries on to the story.
- Text-to-speech enabled in project settings, so the radio voice works and the log errors stop.
- Tower order changed: roof, then the Workshop and Airlock as floor 1, then the Command Centre as floor 2 and everything else below. The roof and airlock are above ground; every floor from the third down is underground with square-cornered walls (no windows, light strips instead), keeping the same console and furniture layout. Floor numbers in the elevator, labels and tips follow the new order. Internal floor ids are unchanged, so dialogue and stations still work.
- Nothing has been run in Godot.

## Stage 45
- Fix: the title screen declares `ColonyData` (it was used without a declaration, a parse error).
- Missions, Market and Armoury redone with a shared frame (`scenes/ui/menu_kit.gd`): a tab strip at the top centre to hop between the three, your qubits top right, "Esc Back" bottom left (Esc also goes back), a content area between. Placement taken from the references, with the game's own colours.
  - Missions (quest log): the mission list on the left (selected one outlined, locked ones dimmed), the chosen mission in the middle (title bar coloured by risk, description, objective with a tick box, reward, Start), the lighthouse on the right (base and core bars, repair).
  - Market (store): a column of category buttons on the left, a grid of item cards (art, name, owned, buy / sell price, Buy, Sell, auto-trade switch), the colony picker top right.
  - Armoury (inventory): details and stat bars of the chosen item on the left, a big picture in the middle, a grid of weapons plus smaller tiles for defences, crew and vehicles on the right; Equip / Unequip under the details.
- Loading screen restyled: deep blue with a soft beam of light, the title top right, a diamond-framed label and a long thin bar along the bottom with a glowing end and a percent. The percent is a guess (it eases to 90%, then finishes when the scene is ready), since the real build time is unknown.
- End-of-run panel (game over, mission result, attack alert) restyled: a big title (the first line of the text), the rest in smaller type under it, then the choices: the first as a filled bar, the others as plain text. Game over screens now say GAME OVER. Untested.

## Stage 44
- Pause menu restyled from the reference: darkened screen with a vignette, a big "PAUSE MENU" title with "Paused" under it, and centred rounded pill buttons (Resume, Settings, Controls, Leave) that light up cyan on hover. Same actions as before. Untested.

## Stage 43
- Settings screen redone in a console-menu layout (`scenes/ui/audio_panel.gd`, same entry points: title, pause menu, lighthouse terminals): back arrow and title on top, tabs on the left (Graphics, Audio, Controls, Gameplay, Interface), the options for the chosen tab on the right in framed rows under small headings (dropdowns, "< value >" steppers, On/Off, sliders with a percent). Graphics: display mode, resolution, V-sync, overall quality, fog, shadows. Audio: music, effects and radio-voice volumes, speech voice, test buttons. Controls: mouse speed and the key bindings screen. Gameplay: flight assist, auto-land, launch assist. Interface: subtitles and the FPS counter. Esc or the arrow closes it and saves.
- On-foot HUD in the style of the reference: small round minimap top left (the mission text sits under it), your level (rank number), name, a thin green health bar, rank and qubits bottom left, a pickup feed above it (qubit gains and weapon changes, newest highlighted), and a weapon wheel bottom right (big ring for the weapon in hand that fills with heat, small numbered buttons for the other weapons on an arc, the swap key shown). The old top-centre weapon bar is hidden. In an aircraft the racing HUD takes over as before. Untested.

## Stage 42
- Racing-style vehicle HUD (new `scenes/ui/vehicle_hud.gd`) for every craft you drive or fly: a speed dial bottom right (numbers, red zone, big km/h readout, gear D/N/R for cars or throttle % for aircraft, ASSIST / AUTO-LAND / BRAKE flags), a segmented bar bottom centre (blue throttle, orange hull, red when low), a panel top right with flight time, altitude and heading, and an OBJECTIVES box (wave status, colony hint, way home). The minimap moved to the bottom left. The long text readout of the craft is gone (the same facts are on the new HUD); the warning line shows big in red mid-screen. No other players, scores or laps.
- Title screen restyled from the reference menus: the picture (or night scene) fills the screen, a dark column down the left holds the logo and a plain text menu with an arrow on the line under the mouse and a one-line description (New game, Load game, Switch user, Settings, Controls, Quit), a framed status panel top right (rank, colonies standing, qubits) and a dark bar along the bottom with who is logged in. Untested.

## Stage 41
- Loading screen: new autoload `SceneLoader` (`autoload/scene_loader.gd`). Every scene change (interior, grounds, colonies, telescope, missions, shops, title) now goes through `SceneLoader.go(path)`: a "Loading..." screen with a moving bar and a tip is drawn first, then the scene is built, then it fades out. The bar stops moving while the grounds or lighthouse build (the build blocks the game for a moment), but the screen stays up, so it never looks frozen. This does not make loading faster; the load time itself is still to do (the UI polish phase is the place for that). Untested.

## Stage 40
- Login: new `scenes/title/login_panel.gd`. On first launch the title asks for a username (letters, numbers, space, dot, dash, underscore; up to 16). The title shows "Logged in as NAME" and a Switch user button listing the usernames on this computer. Each username has its own save file (`user://lighthouse_save_<name>.json`); the first user adopts the old single save so no progress is lost. The profile is stored in `user://profile.cfg`.
- You are called by name everywhere: dialogue ("keeper" said to you becomes your name, and `{name}` works in dialogue text; the job in general stays "a keeper"), the welcome tip, the room floor ("NAME's Room" in the floor list, floor label and the sign), and the nameplate on your desk. Title buttons made slightly shorter to fit the extra button. Untested.

## Stage 39
- Prompts follow your keys: the on-screen hints ("Board the jet [E]", "[E] Talk to ...", the welcome tip, the vehicle hint line) show whatever key is bound to use, forward, back, left and right. The written lists on the Controls screen now follow your current keys too. Untested.

## Stage 38
- Weather moves the trees: the sway shader reads a global `wind_strength` (set by `VegetationKit.set_wind`). WeatherKit raises it from a breeze to 3.2x as rain builds, and eases it back when the rain stops. Untested; if the shader fails to compile, the cause is the `global uniform` line in `scripts/vegetation_kit.gd`.

## Stage 37
- Remappable keys: new `scripts/keybinds.gd` (saved in `user://keybinds.cfg`). Move, use/talk, next weapon, sprint, crouch, throttle up/down, brake, flight assist, auto-land, launch assist, minimap zoom and pause can all be rebound from the Controls screen (title, pause menu, settings): click a key, press the new one, Esc cancels, "Reset all" restores defaults. Binding a key that is already in use swaps the two. Arrow keys, Space/mouse fire and Esc stay fixed. The written key lists in the Controls screen still show the defaults.
- Wind in the trees: trees, bushes and grass in the vegetation kit sway with a vertex shader (top moves most, every plant on its own phase, slow gusts). No extra draw calls.
- Colony life: inside a colony, stray dogs and goats wander the streets and rest, and a flock of birds circles the tower. All in-town only (the exterior shells stay as they were). Untested.
- Left out on request: fps and the Low preset (UI polish phase).

## Stage 36
- Rooftop telescope: the telescope on floor 0 now opens a real view from the lamp gallery (new `scenes/base/telescope_view`): turn with the mouse, scroll to zoom up to 30x, Esc or E to step away. You see the actual world: colonies on their mounds with the pillars of light, roads, forests, herds, birds, clouds and weather, day and night. Zoom in on a colony and its detailed town builds in front of you. No names or status text; the list of colonies and who has fallen is still at the Colonies console. Untested.

## Stage 35
- Living water: the shore lakes beside Sable Bay and Tidewater now use a moving-water shader (drifting ripples, deeper colour in troughs, faint foam on crests, clearer at the edges). One small shader, no extra geometry. Untested.

## Stage 34
- Lit windows seen from outside: the glowing windows and doors of colony houses are now part of the exterior shell too, so colonies show lit windows at night as you fly up to them. Untested.

## Stage 33
- Colony smoke: up to four houses per colony (not the desert ones) now have a chimney and a slow plume of smoke, visible from the walkable town and from outside as you approach. Small particle systems only (18 puffs each). Untested.

## Stage 32
- Grazing herds: nine herds of low-poly animals (new `scripts/animal_kit.gd`) wander the open plains, each animal circling its patch of grass and pausing to graze. One MultiMesh per herd, off beyond 380 m; herds keep off roads, mounds, the runway and the fence. Untested.

## Stage 31
- Weather sounds: rain hiss that follows the shower, a faint wind that rises in rain, and thunder rolling in a moment after the heaviest rain. All are made from filtered noise when the scene loads (no audio files) and play on the Sfx bus, so the Sfx volume slider controls them. Untested.

## Stage 30
- Wildlife: 12 flocks of birds (new `scripts/bird_kit.gd`) wheel over the plains and mounds, each bird on its own lazy circle and beating its wings. One MultiMesh per flock, off beyond 520 m. Untested.

## Stage 29
- Weather over the grounds and the wide world (new `scripts/weather_kit.gd`): drifting clouds that darken at night and in rain, and now and then a rain shower that thickens the fog. Clouds are one MultiMesh and rain is a camera-following particle box; rain is off on low quality presets. Untested.

## Stage 28
- First-steps guide: on a new save the lighthouse shows five short tips in turn (use consoles with E, the elevator, the grounds door, trading, your room). They show once and are skipped after your first completed mission. Untested.

## Stage 27
- Combat rebalanced for the bigger compound: turret range 28 to 42 m, comrade fire range 24 to 36 m (preferred 12 to 18 m), scouts 7 to 9 m/s, soldiers 5 to 6.5 m/s (they cross 1.5x the distance), flyers circle wider and higher (radius 21, altitude 18) and shoot from 40 m.
- Colonies: each town tower is now about 55 to 65 m tall and twice as wide, matching the landmark seen from afar; about 4 in 10 houses are two or three storeys. Saving was already done at every landing, trade and mission end, so no extra autosave was needed. Untested.

## Stage 26
- A living world: new `scripts/vegetation_kit.gd` replaces the old ring of plants. Forests grow in clumps across the plains, with bushes, rocks and thick grass round the compound. Every colony mound has plants that suit it: dry scrub and rocks on the desert rises, pines on the lower mountain slopes with bare rock and snow above, rocks and scrub on the rocky hills, lush grass and trees round the shores.
- Plants keep clear of the fence, the runway, depot, roads and colony platforms. All of it is drawn with MultiMesh in 200 m cells (no shadows, switched off by distance), so it costs a few dozen draw calls. Low quality presets thin it out. New palettes in environment_data.gd: dry, highland, shore. Untested; if fps drops outside the fence, tell me and I will shorten the view distances.

## Stage 25
- The compound is half as big again (new `scripts/world_scale.gd`, factor 1.5): the lighthouse is now three times its original size (about 30 m tall), and the hangar, runway, control tower, starport, motor pool, freight depot, turrets, aircraft pads and the fence all grow with it. The fence ring is 132 m in radius (was 88 m), with taller panels (4.5 m) and a wider gate.
- Matching changes: the door, player start, boarding distance, minimap, wave spawn ring, guard beats, patrol laps, comrades' ring, trade-truck roads and depot apron, vehicle obstacle and hangar rectangles, light fade and actor draw distances, invisible walls and the ground slab. Lawn plants start outside the new fence.
- People, guards, vehicles and aircraft keep their own sizes (they were scaled in earlier stages). Untested; if any position looks off (a pad, the gate, a road end), tell me where.

## Stage 24
- Bigger land vehicles and starship: buggy 1.35x, armoured car 1.6x, battle tank 1.8x, starship 1.6x. Camera and gun muzzles follow. Untested.

## Stage 23
- Bigger aircraft: jets, interceptors, helicopters and gunships are drawn about twice their old size (jet 1.8x, helicopter 1.9x). The chase camera, gun muzzles and hangar pads are scaled to match (pads are 14 m apart with larger markers). Land vehicles and the starship are unchanged for now; the rest of the world scales up in later stages.
- Floor 16, Your Room: a new floor below the server hall, reached by the elevator. Bed, desk with three screens, shelf, sofa and plants. Three terminals: Settings and controls (the full settings panel, which has the Controls button), Cheats and sandbox (+10,000 qubits, max rank, every weapon, every aircraft, repair lighthouse and core, retake all colonies, god mode, time of day, clear radio log), and Save, load and missions (stats, save now, load last save, mission select, abandon mission).
- God mode protects you and your aircraft; it is never saved. Untested.

## Stage 22
- Smarter drivers: every truck keeps to the right-hand lane (oncoming trucks pass side by side), never closes up on a truck ahead going the same way, and at crossings the lower-numbered convoy goes first; trucks that are loading or unloading are always given way to. Worked out fresh from the clock, so it holds in the air, in the colony towns and on the lighthouse boards.
- Transport planes: Air A-11 (Helix Point to Kestrel Hold), A-12 (Sable Bay to Vantage) and A-13 (Ironvale to Ashgrove) run the same load, fly, unload, return cycle as the trucks and trade the same goods (they move prices too). Each takes off from a parking spot on its colony platform, climbs to its own cruise height, and lands at the other end. They show on the live convoy boards and in colony talk; over a walkable town they are seen only while airborne. Untested.

## Stage 21
- Colonies now stand on real raised land. Each colony sits on a mound: mountain colonies on tall peaks (Kestrel Hold, Vantage, Northreach), rocky ones on hills, desert ones on gentle rises, shore colonies at the water's edge beside a lake. The land slopes down smoothly to the plain, with snow on the high mountain tops.
- Roads climb up to their colony and detour around other colonies' mounds, so no mountain, hill or dune lies across a road any more. Trucks, the buggy and the road mesh all follow the terrain height.
- Outside scenery (peaks, dunes, boulders, spires) is placed clear of roads, mounds and the lighthouse.
- Performance: no vegetation inside the fence, lights fade out sooner. Compound fps cause still unknown; send the overlay photo from inside the compound. Untested.

## Stage 20
- Colonies are real places now. Press E over a colony in the aircraft ("Visit <colony> [E]") to land on its pad and walk it: a round platform with a plaza and beacon tower, six market stalls, houses, streets, a depot yard with a loading shed and a rail round the edge.
- Locals: every colony has about 17 residents (traders, mayor, engineer, guards, dockhands, kids, an elder, residents) who stand at their stalls or walk the streets, turn to you when you come near, and can be talked to with E. Their talk is live: convoy arrivals, which goods are cheap or dear right now, and the lighthouse.
- Trade: stall traders, the mayor and dockhands open the Market for that colony ("Show me your stock"); Back returns you to the town. A price board near the pad shows the three prices and the next delivery.
- Physics: the platform, rail, houses, stalls, people, tower and board are solid. Crates and barrels are rigid bodies that fall, stack and slide, and you shove them by walking into them. Convoy trucks are solid bodies on the same schedule as in the air, so a convoy you watched leave the lighthouse pulls into the depot yard here. No weapons in town.
- Every colony has its own land and layout. Four biomes: shore (water below, piles, moored boats, palms, red-and-white tower), desert (sand, dunes, cacti, stepped tower), mountain (snow, tall peaks round a deep valley, pines, stone tower) and rocky (boulder field, spires, solid boulders, glowing crystals, crystal tower). Each colony also differs in house layout (rows along streets, rings, hamlet clusters or scattered), stall arrangement (ring, arc or two facing rows), number and angle of streets, and the spot of the landing pad.
- Seen from outside: fly within about a kilometre of a colony and the real town appears (same land, tower, stalls, houses, streets, depot yards and landing pad as the walkable town; shore colonies sit in a bay). Beyond that a cheap version shows with the same platform and biome colour, the tall tower and the light pillar. Convoy roads climb a ramp onto the platform and trucks follow it.
- Roads: corners are rounded into curves (trucks follow them), roads are one continuous raised strip with sloped shoulders, white edge lines and a dashed yellow centre line, and the depot apron is a sloped slab. Roads have collision near the lighthouse so you can walk on them.
- Fix: the buggy and other land vehicles no longer sink into roads. They now ride the road height, the depot apron, the ramps and the colony platforms (TradeSim.surface_height). Colony ramps are solid.
- Fix: base_defence.gd "Cannot infer the type of here / forward" parse error in the home readout.
- Pause > Leave, or E on the pad, returns to the lighthouse grounds.

## Stage 19
- Trade: the starships are gone (the starport is now the Freight Depot). Ten convoys of tankers, cargo trucks and flatbed haulers drive between the colonies and the lighthouse depot all day on built roads, load and unload at depot pads, and show their route and cargo above them. They appear on the minimap as amber dots. Halted when a colony on their route has fallen.
- Market: deliveries move prices. A colony that just received a load of ammo, fuel or supplies sees it get cheaper, one that just shipped it out sees it get dearer, on top of a slow swing; the Market uses these live prices.
- New floor 15, the Server Hall (below the reactor core): racks with blinking lights, twelve operators typing behind their monitors, wall boards with the live convoy list and the market swing per colony, and a trade console that opens the Market.
- People: every floor except the reactor core now has extra residents wandering and working (4 to 12 per floor, more in the mess hall). Only the current floor runs, and at night most floors empty out except the command, hospital, control, server and roof floors.
- Reactor Control is fitted out: five manned operator desks round the reactor table, a primary-loop mimic board, animated control-rod bars, an annunciator panel, a SCRAM button on a pedestal, floor markings and cable trays.
- Roof: the bench in front of the elevator is moved.
- Fix: the starship load error disappears with the starships.
- Trade routes: trucks leave the depot northward round the lighthouse and motor pool, go out through the runway gate (which now opens for them) and loop round outside the fence to face their colony; colony roads bend away from the lighthouse. The name labels over colonies and trucks are gone (the minimap and flight hint still name colonies).
- The FPS overlay's second line now also totals meshes, labels, lights and nodes, and lists the ten heaviest parts of the scene.

## Stage 19b
- PC only: the on-screen touch controls, Swap weapon button and the flight/throttle/brake button bar are gone, outdoors and in the lighthouse. Only Pause remains. The "press E" prompt is plain text at the bottom of the screen.
- Flight readout gains a Home line (distance, bearing, current heading) next to the nearest-colony line; the keys for assist, auto-land and launch (T / L / G) are listed on the aircraft readout and the Controls screen.

## Stage 17
- Weapons: new first-person models per weapon (`weapon_models.gd`) with recoil; new weapons: Plasma pistol, Burst rifle, Rail sniper, Rocket launcher, Vibro blade (melee, 85 dmg).
- Loadout: carry up to 4 weapons; the Armoury shows stats and Equip/Unequip buttons; keys 1-4 pick a slot in the field, Q cycles. New weapons bought auto-equip when a slot is free. Saved with the game.
- Starships redrawn with tapered hulls, swept wings, glass canopies, per-ship colours and engine glow.
- Performance: the FPS overlay (Settings) now also shows draw calls, objects, triangles and render scale; a second line lists which parts of the scene hold the most meshes. Far actors (guards, comrades, turrets, parked craft) are hidden beyond 55-90 m. (The automatic render-scale drop was removed: it only made the picture blurry.)

## Stage 18
- Fix: the nature pack folder is `fbx` (lower case) on disk, so the trees/bushes/rocks never loaded (case-mismatch errors); the path now matches. Starships now drive the jet engine-glow material.
- Feel: sprint (Shift while moving forward), crouch (Ctrl), head bob, camera shake on firing (scaled by weapon damage), right-mouse zoom (the rail sniper zooms furthest, look speed drops while zoomed).
- Combat feedback: floating damage numbers on hits, glowing chunk bursts when aliens die (soldiers, scouts, flyers).
- Performance: new "Minimal" graphics preset (renamed from Minimal) plus separate Fog and Shadows switches in Settings (shadows default off) (50% render size, 40% of the trees, actors hidden closer); Low trims trees and actor distance too.
- Autosave every 90 seconds once a game is running.

## Stage 17b
- Minimap (top right) while flying or driving: heading-up, shows the lighthouse, fence ring, aircraft stand, motor pool, starport and every colony (cyan standing, red lost); anything off the map is pinned to the rim as an arrow, so home is always findable. Shows distance to home; M cycles the range (250 m, 700 m, 2 km, 6 km).
- New top floor: the Observation Deck (elevator button "Roof"), open to the sky above the Command Centre: railing, central lamp (glows with a sweeping beam at night), benches, compass rose, a telescope console (opens the colonies screen), real sky with the day/night clock, and a view of the tower, ground, fence ring, aircraft stand, motor pool, starport pads and trees far below.
- The walled hangar (hundreds of draw calls) is replaced by a light aircraft stand: service slab, gantry sign, two light posts, fuel tanks, crates and a bench. Aircraft park on the same pads.
- Starships now take off vertically on belly thrusters (spin up, rise 16 m level, nose over), then fly like the fighter jet (plane physics, A/D bank-turn, arrows pitch, W throttle). Auto-land and landing limits tuned for them.
- Starship models gain plating ribs, belly lift pods, intakes, weapon pods, antennas and radar.

## Stage 16d
- Story screen packs short pages together (about 900 characters a page; ending title pages stand alone), body text is 24 pt inside a scroll area. The intro is now about 4 pages instead of 12.

## Stage 16c
- Story expanded: intro from 5 to 12 pages (the landing, the lines to the cliff, the Core, the Agency, the people inside); 10 new radio transmissions (missions 2, 4, 5, 8, 12, 15, 18, 20, first colony lost, first colony retaken); the final transmission now reveals the Builders, the ten-thousand-year cycle and the ninety-one lanterns; each ending runs 6 pages and references the lighthouse residents.
- Existing saves keep their heard-radio list, so new messages arrive as their triggers are reached.

## Stage 16b
- Voice: story pages (intro, endings, radio log) are now read aloud; before, only radio messages were. Settings has a speech-voice picker listing the voices installed on the PC, and says so when none is found. With no voice available, radio messages play a radio crackle instead of silence.

## Stage 16 (PC)
- Display settings: window mode (Windowed, Fullscreen, Borderless), resolution (1280x720 to 2560x1440), V-sync, mouse speed; F11 / Alt+Enter toggles fullscreen anywhere. Saved in `user://graphics.cfg`.
- Controls screen (title screen, pause menu, settings): every key grouped by on foot, interior, land vehicles, jets, helicopter and starships.
- Export presets for Windows Desktop and Linux (single executable with embedded data); Android preset kept for later. Window is resizable.
- README: PC first, Android later; export steps; display options.

## Stage 15z
- Helicopters and starships: S now brings them down (same as F); B is the brake. HUD hints updated. Jets are unchanged.

## Stage 15y
- Starships rebuilt from code (shuttle, fighter, freighter, scout, skiff); parts merged per material. The Quaternius spaceship pack is deleted from the project and CREDITS.

## Stage 15x
- Land vehicle handling softened: steering eases in and out instead of snapping, turns less at speed, lower turn rates and gentler acceleration.

## Stage 15w
- Grounds performance: hangar, taxiway, tower, starport and motor pool pieces that stand still are merged into one mesh per material (hundreds of draw calls down to a handful); guards and ground vehicles stop drawing beyond 75 m.
- Elevator lists floors in order (5 and 10 were at the bottom).
- Workshop and airlock rebuilt much richer: hazard-striped floor, rotating warning beacons, suit lockers, pressure gauges, overhead hoist with engine block, welding bay with a light, half-built drone, tool wall, cable drums, pipes.

## Stage 15v
- Sleepers now go to bed: at night every resident outside the night crew lies down on a cot in the family quarters (floor 3), cots appear only at night, and in the morning they get up and walk back to their own floors.

## Stage 15u
- Lab rulings have effects: humane lab gives +10% points per mission, ruthless gives +10% qubits. Ayres and Pike react to your ruling.
- Night routines: a world clock (GameManager.day_time) now drives the grounds sky and the interior. At night most residents go to bed (hidden); the night crew (Ken, Nora, Eddie, Finch, Clara, Irene, Tamsin) stays on duty.
- Interior arrival floor is validated after the floor renumbering. Saves hold no floor numbers, so old saves load fine.

## Stage 15t
- The lighthouse lamp, its light and the rotating beam now only run at night (fading in at dusk, out at dawn). Core severed still keeps everything dark.

## Stage 15s
- Grounds performance: the giant ground plane was lit by up to 8 point lights per pixel. It is now on its own layer, lit by the sun only; point lights fade out beyond 110 m; max lights per object 4; tree draw distance 75 to 55 m.

## Stage 15q
- Two new floors: 5 Mess Hall (tables, serving counter, jukebox, vending machine, pool table, dartboard) and 10 Armoury and Vault (weapon racks, display case, armour stands, round vault door, vault console listing your inventory). Floors now 14; the core is floor 14, the lab floor 12.
- New residents: Dot, Gus (mess), Bram, Quill (armoury).
- Research: Whitlock sells four permanent upgrades (turret damage +30%, fence health +50%, comrade damage +30%, mission qubits +20%). Saved with the conversation flags.
- Council rulings now matter: Patrols adds two foot guards; Aid retakes fallen colonies one mission sooner; Fund all three costs 150 qubits.
- Alert mode: the interior pulses red when the base or core is below half.
- Nora, Eddie and Dawn react differently once the core is severed.
- Range console is now a paid drill: 30 qubits for +5 points.

## [Unreleased]

### Added
- Three new floors, so the lighthouse now has twelve. Floors were renumbered: 1 Command, 2 Conference Hall, 3 Family, 4 Galley and Garden, 5 Hospital, 6 Workshop and Airlock (the door to the grounds), 7 School, 8 Library, 9 Training Hall, 10 Laboratory, 11 Reactor Control, 12 Reactor Core. The elevator is now a two-column list.
- **Conference Hall:** a council table with twelve chairs, a holographic colony map (red beacons for fallen colonies), ten colony banners, and four leaders: Commander Brooks, Chief Ellis, Speaker Dawn and Warden Hollis. The Council table console holds a meeting: Dawn chairs and you rule on defence, the colonies, the captured aliens, the power core and funding for the hospital, school and library. Each ruling is recorded once (flags such as `lab_humane`, `policy_aid`, `policy_sever`) and some give points or qubits.
- **Hospital:** eight beds with curtains, IV stands and heart monitors, an operating theatre with a big lamp, a red cross sign, a pharmacy and wheelchairs. People: Finch (moved here), Hart, Clara and Old Pete. A treatment bay gives a check-up line.
- **Laboratory:** four containment cells with energy bars and living aliens pacing, an examination table with a sedated specimen and scanner ring, four specimen tanks with floating aliens, benches and a biohazard sign. People: Whitlock, Ayres and Pike; the lab terminal shows the experiment log. Whitlock asks whether the experiments should be humane. Everything powered goes dark when the core is severed.
- Two armed sentries stand either side of the gate (about 24 m from it, so they never trigger it) and face it. Same fighting behaviour as the other guards.
- Guards patrol the inside of the fence. 4 on foot at the start (one more per rank, up to 8), each walking their own stretch of fence with a pause at each end, plus 2 guard vehicles (buggies; every other one is an armoured car from rank 2; one more per three ranks, up to 4) driving longer stretches. They shoot aliens that come near, and foot guards fall back when hurt like comrades do. Every beat stays about 35 m clear of the gate, and guards are never counted as people for the gate, so they cannot open it. `scenes/base/patrol_guard.gd`; `start_guard_route` in `ground_vehicle.gd`.
- The runway gap in the fence is now a real automatic gate: solid like the rest of the fence while closed, it slides open when you come near on foot or driving a land vehicle (and aliens can follow you through while it is open), then closes again. It can be broken like any section. Land vehicles can no longer drive through the fence, only through the gate or a broken section; the lighthouse stays solid (vehicles keep 4 m off the tower).
- Land vehicles you can drive on the grounds: Buggy (rank 0, 1500 qubits, fast and light, everyone starts with one), Armoured car (rank 2, 5500) and Battle tank (rank 4, 13000, slow, heavy cannon). They wait in a new motor pool of six bays (x 10 to 55, z -22). Walk up and press E to get in. W accelerate, S brake then reverse, A/D steer (needs speed), Space fire with aim assist; the turret tracks the nearest alien. They are pushed round the lighthouse, the control tower and the hangar, and can drive all the way out to the colonies (press E near one to dock). Stop within 150 m of the lighthouse and press E to get out; the vehicle drives itself back to its bay. `scenes/vehicles/ground_vehicle.gd`, extends the aircraft base so boarding, hull damage and repair work the same.
- Lighthouse interior grows to nine floors: 6 Library and Archive (shelves, reading tables, orrery, archive terminal with history lines), 7 Training Hall (sparring ring, bags, weights, treadmills, shooting range with a range console), 8 Reactor Control (screen banks, reactor hologram, gauges, Reactor controls = repair panel), 9 Reactor Core.
- The core is now a reactor: coolant pool with a concrete rim, glass vessel, eight glowing fuel rods, four control rods that slide up and down, overhead crane, hazard ring and rail, four coolant pipes with pumps and spinning flywheels, radiation sign. Everything powered goes dark when the core is severed.
- Seven new people with their own dialogue: Edith and Arthur (library), Hale, Maya and Tom (training), Nora and Eddie (reactor control). Edith and Hale give a small gift once.
- A sixth floor: floor 5 is now the School. Sarah teaches Ben and Lily there (blackboard, desks, bookshelves, globe) and the classroom board gives a different lesson each time you use it. The Core Chamber moved one floor down to floor 6, with Marsh, Rachel and the core terminal. The elevator lists all six floors.
- Men and women look different: women have a slimmer torso and shoulders, a skirt and long hair, a bun or pigtails; men have broader shoulders and short hair, some with beards. Each person has a `look` entry (female, hair colour, style) in `data/dialogue_data.gd`.
- The map is much bigger: the ten colonies stand 1.2 to 4.2 km from the lighthouse in every direction, each a low-poly town with a tower, a name tag and a pillar of light you can see across the fog. Fly there (jets, helicopter, starships now reach 5 km). The flight status shows "Nearest colony: name, distance, compass". Come within 260 m and below 90 m height and press E to dock and trade; fallen colonies are dark ruins with a red beacon and cannot be docked. `scenes/base/far_colonies.gd`.
- Residents do things instead of only strolling: wave, stretch, look around, think (hand to chin), work (at the wall, like at a desk), sweep, and the kids jump and spin. Each person has their own `acts` list in `data/dialogue_data.gd`. Poses blend over the walk cycle; `CharacterKit` rigs now expose their arms, head and torso as meta.

### Added
- Flyable starships: the five ships on the starport apron now sit on their landing rings and can be boarded (free, always available). They fly like the helicopter (straight up, hover, tilt to fly). `scenes/vehicles/starship.gd`; they also appear on the Command Centre fleet screen.

### Changed
- The hangar is rebuilt as a low-poly design made in code (slab floor with lane lines and hazard strip, hexagonal columns, roof trusses, numbered bays, gantry crane, robot arm, fuel tanks, barrels, crates, parts racks, workbench). The Quaternius sci-fi modular pack (4.8 MB), its door model and the art test scene are removed.
- A full day and night at the base now lasts 4 minutes (2 of day, 2 of night) instead of 12 (`DAY_LENGTH` in `base_defence.gd`).
- Jets take off from the runway: boarding a jet puts you on the runway threshold heading down it, and landing assist brings you back to the runway. When you leave the jet it taxis back to its hangar pad and you are placed beside it.

### Fixed
- Load errors in `ground_vehicle.gd` (untyped fence radius, Vector2 given to a Vector3 lerp) and `lighthouse_interior.gd` (a material passed where a colour was expected).
- The "welcome back" opening for every resident never played: their saved "met" flags used the old names. They now use the English ids.
- Starships were flying nose-first toward the camera (you saw the front). The model is now turned 180 degrees in `starship.gd`.
- Severing the core now switches it off for good: no glow, light or beam on the lighthouse, dark core, rings and holo ring in the interior, bar hidden on the HUD, "OFFLINE" on the status screen, mission and hub texts, no core damage or repair cost, and the dialogue knows.
- Talking to people: you can now start a conversation from 2.4 m, the person closest to you wins over a console behind them, and whoever you walk up to stops, turns and faces you. Everyone has a name tag over their head. The conversation overlay is sized to the full screen explicitly.
- Residents are unarmed indoors: the raised rifle arm is gone and both arms swing naturally (`CharacterKit.comrade(..., armed)`).
- Helicopter: it needed rank 1 to use and nobody started with one, so it never appeared. It is now usable from rank 0 and every game starts with one (older saves get one on load).
- Patrols: with the helicopter in the fleet, patrols start from 3 aircraft (1 patrol), 5 aircraft (2), 7 aircraft (3).

### Changed
- Flight keys: W throttle up (it falls back by itself when released), S brake, A/D turn (stronger yaw so turns work without pulling), Up arrow nose down, Down arrow nose up. F cuts throttle or descends the helicopter. Helicopter: Up/Down arrows tilt forward/back, W climbs. Touch stick behaves the same as before.
- Spare aircraft (up to three, never more than half the fleet) now fly laps round the fence and shoot aliens in range. They cannot be boarded or shot at while patrolling.

### Fixed
- First-load parse errors: type inference from Variant in `game_hud.gd`, `dialogue_panel.gd` and `perimeter_fence.gd` (the scout, soldier, wave manager, base and interior errors were knock-on effects).

## [Stage 15c] - 2026-12-03 - Pause menu

### Changed
- The in-game Back button is now Pause (or press P): Resume, Settings (volume, graphics, FPS) and Leave. Leaving does what Back did, so a stray tap no longer abandons a mission.

## [Stage 15b] - 2026-12-03 - Android export setup

### Added
- `export_presets.cfg` with an Android preset (arm64, immersive, `com.bytebandit.lighthouse`), ETC2/ASTC texture import, and `docs/ANDROID.md` with the build steps (SDK, keystore, export).

### Notes
- Needs your Android SDK, JDK 17 and keystore paths set in Godot's editor settings; I cannot build an APK from here.

## [Stage 15a] - 2026-12-03 - Graphics quality

### Added
- `Quality` autoload: Low (60% render size), Medium (80%), High (full size, 2x anti-aliasing), plus a Show FPS switch. Saved in `user://graphics.cfg`. The audio panel is now the Settings panel and holds these.

### Changed
- All people have English names: Oliver, Irene, Ken, Jack (crew with Tamsin); Grandma Rose, Daniel, Sarah, Ben, Lily (family); Charlie, Hazel, Walt, Doctor Finch, Marsh, Rachel.

## [Stage 14l] - 2026-12-03 - Grounds and perimeter fence

### Added
- Walkable grounds (`scenes/base/grounds_kit.gd`, `scripts/model_kit.gd`): modelled hangar, taxiway, runway with lights, control tower, starport with hovering ships. Go out through the Airlock door (floor 4) and take a stroll; walk back to the green door to return. No waves in a stroll.
- Fenced perimeter (`scenes/base/perimeter_fence.gd`, `fence_segment.gd`): a 48-section ring of radius 88 around the lighthouse, hangar, apron and starport, with an open runway gate. Ground aliens (scouts, soldiers, heavies) spawn outside it and must break the section in their way first; a broken section leaves a gap they walk through. Flyers and the Mothership ignore it. The fence is rebuilt whole at each visit.

## [Stage 14k] - 2026-12-03 - Five floors, elevator and status screen

### Added
- Interior is now five floors joined by an elevator (same spot every floor, with a fade). You land on floor 1 (top). 1 Command Centre (all existing consoles kept, plus holo-map table, desks, plants, banners), 2 Family Quarters (bunk beds, sofa, shelves, toys; Bunk = rest and save), 3 Galley and Garden, 4 Workshop and Airlock (repair bay, medbay, engine, exit to the grounds), 5 Core Chamber (the big power core and its terminal, repair also here).
- Big status screen on floor 1: lighthouse structure and core health bars, occupant count, colonies, turrets, qubits, and the fleet (type, count, hull, READY).
- `GameManager.occupant_count()`, `fleet_rows()`.

### Notes
- Aircraft are repaired on the pads after each flight, so the fleet panel reports hull and READY rather than a damage percentage.

## [Stage 14j] - 2026-12-03 - Conversations

### Added
- Real conversations: press E on anyone and choose from options (keys 1-9 or tap). `data/dialogue_data.gd` holds 16 people; options depend on your rank, debts, fallen colonies, core and base damage, and earlier choices. Kind choices raise a bond (0-5) that unlocks gifts and secrets (Lily's drawing, Grandma's tea, Marsh's warning). Flags and bonds are saved.
- Civilian occupants who are not soldiers: Grandma Rose, Daniel, Sarah, Ben and Lily (a family, kids are smaller), cook Charlie, gardener Hazel, mechanic Walt, Doctor Finch, old keeper Marsh and engineer Rachel. The five crew stay on floor 1.
- `scripts/dialogue_engine.gd`, `scenes/ui/dialogue_panel.gd`.

## [Stage 14i] - 2026-11-30

### Added
- Title screen (`scenes/title/`) is now the first page on launch, following the supplied wireframe: New game, Load game and Settings stacked on the left, a framed picture on the right. New game asks for a second tap before erasing a save; Load game is greyed out with no save; Settings opens the audio panel.
- The picture is `assets/title/title.png` if present, otherwise the animated lighthouse scene. Drop your artwork there to replace it.
- `GameManager.has_save()`.

## [Stage 14h] - 2026-11-30

### Added
- Lighthouse interior (`scenes/interior/`) is now the home screen: log in and you stand in a round control room around the glowing power core (colour and pulse follow core integrity). Walk with WASD and mouse, or the touch joystick.
- Consoles for Missions, Market (trade with colonies), Loans, Armoury, Ranks (all ranks, thresholds, what each unlocks, where you are), Radio log, Colonies, Hangar and defence, Audio, and the Command desk (save, old hub menu). The Final transmission console appears when unlocked. Walk up and press E (touch: the fire button). You come back standing at the console you last used.
- Five ambient crew members stroll the room. Press E near one to hear a line that reflects the game: rank, fallen colonies, core damage, debts and loan requests.
- Every Back button now returns to the interior. Dev scenes still return to the old hub; the hub has a "Back to the lighthouse" button.
- Loan system (`scripts/loan_system.gd`, `scenes/ui/loans.tscn`): colonies lend to each other with interest (ledger and news on the Loans desk); colonies ask you for loans and you may lend (principal plus 6-15% interest repaid after 3-5 missions; a fallen colony defaults and you lose it); you may borrow from a standing colony (10%, 4 missions, limit 1,000 qubits per rank step); repay early any time. An unpaid debt pays what it can, rolls over at 10% for 2 missions, and costs 20 points. Loans tick after every mission and are saved.

### Notes
- Not run in Godot. Crew do not collide with the player. Room layout, lighting and loan numbers are first guesses to tune after testing.

## [Stage 14g] - 2026-11-30

### Added
- Hub rebuilt as a proper main menu: logo and title, status card (rank with progress bar, qubits, base and core bars, colonies standing, ending), and big icon buttons (Missions, Defend the lighthouse, Market, Armoury, Radio log, Colonies, Audio, Final transmission when unlocked).
- `scenes/ui/menu_backdrop.gd`: animated night scene (stars, moon, sea, cliff, lighthouse with sweeping beam) behind the hub, mission list, market, armoury and story pages.
- Test buttons moved into a closed-by-default Dev tools panel.
- Icons: colonies, audio, dev.

### Notes
- Not run in Godot. Mission list, market and armoury keep their layouts and pick up the new backdrop and theme; deeper rework of those lists can follow if wanted.
- Next: 14h walkable lighthouse interior.

## [Stage 14f] - 2026-11-30

### Added
- `scripts/synth.gd`: sound effects built from maths, four random variants each (rifle, carbine, scatter, cannon, turret, hit, die, alien bolt, alert, radio, click, promote, explosion). `autoload/sfx.gd` picks a variant per play; old .wav files are only a fallback.
- `autoload/music.gd`: orchestral-style dynamic music synthesised on a background thread. Four synced layers (strings, tremolo strings, war drums, brass) fade in with combat intensity: kills, hits, waves and base attacks raise it, and it falls back on its own.
- `autoload/radio_voice.gd`: radio messages are spoken with the system text-to-speech voice (if the device has one), queued, with subtitles in the HUD. `EventBus.radio_spoken(title, text)`.
- `autoload/audio_mix.gd`: Music, Sfx and Voice buses, saved volumes (`user://audio.cfg`), subtitles switch.
- `scenes/ui/audio_panel.gd`: volume sliders, subtitles toggle, test radio and test shot. Opened from the hub's Audio button.
- Scatter blaster and pulse carbine get their own shot sounds; aircraft shot-down and Mothership death get an explosion.

### Notes
- Not run in Godot. Music takes about a second to appear after launch while it is built.
- TTS depends on the device voices; on Android it uses the system engine. Subtitles always work.
- Menu rework is 14g.

## [Stage 14e] - 2026-11-30

### Added
- UI: Baloo 2 font (OFL) and a rounded dark-glass theme (`autoload/ui_theme.gd`), 27 original SVG icons (`assets/icons`, `scripts/icons.gd`).
- HUD rework: stats panel with rank, qubits and health icons/bar; weapon icon; flight bar and buttons with icons.
- Crosshair per weapon (`scenes/ui/crosshair.gd`), fire kick, white hit marker and red kill marker (`EventBus.hit_landed`); aircraft reticle.
- Environment: `scripts/world_env.gd` (sky, sun, fog, ambient, stars driven by time of day; night shortens vision with denser fog), `scripts/nature_kit.gd` (biome-coloured, mesh-merged plants and rocks), `data/environment_data.gd` (four biomes: meadow, badlands, alien, frost; biome and fixed time for all 20 missions).
- Lighthouse scaled 2x at the base; turrets, comrades and player spawn moved outward to match.
- Base: slow day/night cycle (about 12 minutes per day) and meadow vegetation outside the walls.

### Notes
- Not run in Godot. Plant counts are modest for the Intel HD laptop; `density` in `NatureKit.scatter` lowers them.
- Audio is Stage 14f.

## [Stage 14d] - 2026-11-29

### Changed
- The Mothership is now a floating island: a faceted rock top, an inverted cone with spikes underneath, a hive tower with four glowing spires, a rotating ring of eight glowing segments, small rocks drifting around it, and its core hanging underneath in claws (the core pulses, and glows brighter when the shield is down). It bobs and rotates slowly. Bolts now come from the core.
- It breaks apart as it is hurt: three rim chunks fall away entering phase 2, three more entering phase 3. In phase 3 it also sinks (altitude 20, 15, then 9 m), so the core is within reach on foot.
- Bigger hit shape and shield to match. Health, shield rule, phases, escorts and AI are unchanged.

### Notes
- Not yet run in Godot. Try mission "The Mothership".

## [Stage 14c] - 2026-11-29

### Added
- `scenes/vehicles/aircraft.gd`: shared base for flyable aircraft (boarding, launch, landing, damage, weapons, chase camera, readout).
- Jet flight model (`fighter_jet.gd`): thrust from a manual throttle, lift from airspeed and angle of attack, stall, drag, airbrake, gravity. Controls bite harder with speed.
- `helicopter.gd`: rotor physics (thrust along the rotor axis, tilt to fly), spinning rotors.
- `scripts/aircraft_kit.gd`: code-built low-poly jet (with twin fins and glowing engines) and helicopter. Interceptor and gunship variants.
- Manual control: R/F throttle, B brake (airbrake in the jet, wheel brake on the ground), W/S pitch, A/D roll or turn, Space fire. On touch: THR +, THR -, BRAKE buttons.
- Flight assist (T, default on): wings and flight path level when you let go, stall protection with power added when slow, pull-up near the ground; in the helicopter the collective becomes a climb-rate command so it hovers when you let go. Off gives raw control.
- Launch assist (G, default on): jets leave by catapult (40 m/s in 1.25 s), helicopters spin up and rise straight up to 9 m. Off: take off on your own from the pad.
- Landing assist (L, default off): near the pad, [E] hands over to an autopilot that sets you down safely. Off: you land yourself. Touchdown is judged on sink rate, speed and attitude: smooth is free, rough costs 12 to 45 hull, a crash 60 to 140 and may down the aircraft. Landing damage is paid in qubits (6 per hull) when you leave the aircraft; if you cannot pay, it is grounded for 40 s. Combat damage is still repaired free.
- Any number of aircraft: one per owned vehicle item, each on its own pad (six shown). New item: Helicopter (rank 1, 4,500 qubits).
- HUD: ASSIST, AUTO-LAND, LAUNCH toggles and flight readout (speed, altitude, throttle, hull, warnings such as STALL and PULL UP).

### Changed
- The base-defence ground is 500 by 500 and the flight area is 170 m in radius.
- Aircraft hull is now `max_hull`, set per type.

### Notes
- Not yet run in Godot; the flight tuning (lift, drag, thrust) is calculated, not flown. Expect to adjust numbers after you try it. Settings reset each session.

## [Stage 14b] - 2026-11-29

### Added
- `scripts/character_kit.gd`: low-poly, flat-shaded characters built in code from primitives, with procedural animation (leg and arm swing, body bob, wing flap, tail sway, attack lunge). Builders: `scout`, `soldier`, `heavy`, `flyer` (bio-mechanical aliens, one silhouette each) and `comrade` (humanoid agency soldier with four skin tones, helmet, rifle and pack). About a few hundred triangles each.
- `scenes/levels/character_preview.tscn`: turntable of every character with triangle counts, idle, walk, run and attack buttons, orbit and zoom. Reached from the hub ("Characters (14b)").

### Changed
- Scout, soldier, heavy, flyer and comrade now use the kit instead of spheres and capsules. They animate from their speed; scouts and soldiers lunge when they bite or fire. The heavy's chest core is part of its body and still glows when it fires. Hit flash, collision shapes and AI are unchanged.
- Mothership untouched (Stage 14d).

### Changed (14b, second pass)
- Aliens made less human. Soldier: hunched stalker with reverse-jointed legs, a faceless wedge head, two scythe arms, two small arms and a whip tail. Heavy: four-legged armoured crawler with shell, horns, club tail and the core under its chin (collision capsule resized to match). Flyer: manta-like glider with rippling two-part wings, segmented whip tail, three eyes and a glowing underside, no beak or feathers. Scout and comrade unchanged.

### Notes
- Not yet run in Godot. Facing is -Z, as before.

## [Stage 14a] - 2026-11-29

### Changed (14a, fifth pass)
- Readings after the camera fix: 4 FPS, 3,852 draw calls; real mesh triangles are only about 30,000, so the cost is draw calls, not triangles. Hangar, ships and plants are now merged into one mesh per model (one surface per distinct material). Info line shows "Draw surfaces" per group.

### Changed (14a, cleanup)
- Removed the Quaternius monster and RPG character packs (heavy, and aliens and comrades will be built in code in 14b). Kept: sci-fi modular, nature, spaceships.
- Art test: aliens and humans groups are empty until 14b. CREDITS.md and PROGRESS.md updated.

### Added
- Imported Quaternius CC0 packs under `assets/models/`: Ultimate Modular Sci-Fi, Nature pack vol. 3, Spaceship pack, animated Monsters (Bat, Dragon, Skeleton, Slime) and RPG Characters (6 humans). See `CREDITS.md`.
- `scenes/levels/art_test.tscn`: art test scene reached from the hub ("Art test (14a)"). Shows the aliens (monsters tinted), comrades (RPG characters), a modular hangar mock-up, the ships, vegetation and a lighthouse built from shapes, with a day-to-night slider (moons, stars, sunset, rotating lighthouse beam), FPS and draw-call counters, shadow and vegetation toggles, and animation switching.

### Changed (14a, second pass)
- Art test: animation names now matched per model (Bat and Dragon have Flying instead of Idle; Skeleton has Running). Raw model sizes are listed with the animation names.
- Added a triangle counter, toggles for Aliens, Humans, Hangar, Ships, Beam, Fog and animation pause (hidden groups also stop processing), jump keys 1 to 5 to view each group, fewer plants, and distance culling for plants. These are for finding what costs frames: the first run gave 8 to 10 FPS.

### Changed (14a, third pass)
- The nature pack's files carry only plain grey materials (no colours were exported), which is why its models look white. They are now coloured in code by material name (leaves green, trunks brown, rocks grey, grass green). Tree1's two unnamed materials are a guess.
- Tinting now keeps each model's shading and brightness instead of washing it with a flat glow.
- The info line shows how many models loaded and how many failed.

### Changed (14a, fourth pass)
- First readings: 7 FPS, 837,820 triangles, 536 draw calls, 91 of 91 models loaded. The triangle count is the problem. The info line now lists triangles per group (aliens, humans, hangar, ships, plants, lighthouse).
- Removed the lighthouse SpotLight (each light adds another pass over every object in the OpenGL renderer); the beam is now only the glowing cone.
- Camera: arrow keys look, click the view to capture the mouse (Esc releases), R resets the view. Three bright unlit cubes sit ahead of the start position as a rendering check.

### Notes
- Not yet run in Godot. First open will re-import the models (this takes a while). Models that fail to load are skipped with a warning in the Output panel.
- Model scale is auto-fitted in code because the pack scales are unknown. The "Animation names" button lists what each model contains, which is what the next step needs.
- Several packs have no licence file; confirm CC0 on their pages.

## [Stage 13] - 2026-11-28

### Added
- `scenes/enemies/mothership.gd`: the boss. Circles overhead, three phases by health, launches flyers then soldiers then heavies, shield cuts damage to 10% while escorts live, fires bolts at the player.
- `data/weapon_data.gd` and configurable `energy_rifle.gd`: scatter blaster (8 pellets), pulse carbine (fast, low heat), plasma cannon (splash), arc launcher (chains to 3 more enemies).
- `scenes/weapons/machete.gd`: melee, short forward cone.
- Weapon swapping: Q key or the Swap weapon button; the heat bar follows the active weapon. Only owned weapons your rank can use are carried.
- All 20 main missions in `data/mission_data.gd`, in four types: eliminate, survive, hunt (a named alien type), boss. Each has an enemy mix. The mission list now scrolls.
- Radio message when the Mothership falls.

### Changed
- Mission schema: `kills` replaced by `type`, `goal`, `mix` (and `target` for hunts).

### Notes
- Not yet run in Godot. Mothership health, phase timings, weapon stats and mission mixes are untested guesses.
- Inactive weapons keep their heat until swapped back to.
- Final-ending trigger after the Mothership is still Stage 11's logic; check it fires.

## [Stage 12c] - 2026-11-28

### Changed
- `project.godot` now uses the Compatibility renderer (OpenGL) instead of Mobile (Vulkan), so the project runs on older graphics hardware. Launch Godot 4 with `--rendering-driver opengl3 --rendering-method gl_compatibility` if the editor crashes.

## [Stage 12b] - 2026-11-28

### Added
- `audio/sfx/`: eleven generated placeholder sounds (rifle, turret, alien bolt, hit, death, jet cannon, base alert, radio, click, promotion, base hum).
- `autoload/sfx.gd` (`Sfx`): plays them with a small player pool, a minimum gap per sound and slight pitch variation. Reacts to EventBus (kills, radio, base attack, buying and selling, promotion). Gunfire and hit sounds are called from the weapons and enemies. The base hum runs while a level HUD is on screen.
- `assets/README.md` explaining why the other asset folders are empty.

## [Stage 12] - 2026-11-28

The Mothership, machete and extra weapons move to Stage 13.

### Added
- `scenes/enemies/heavy.gd`: an armoured brute built on the soldier brain, always cunning. Armour halves damage. The core in its chest opens when it fires and then takes double damage for 1.2 seconds.
- `scenes/enemies/flyer.gd`: an air attacker with its own decision loop (circle, dive, break off, retreat and heal). It hunts the jet first, then the player, then the lighthouse.
- The jet has hull (200). Flyers can shoot it down: the pilot lands on the pad and the jet is under repair for 20 seconds. The HUD shows hull and repair time.
- Waves: flyers from wave 4, heavies from wave 5. Missions: heavies and flyers on riskier missions after enough kills.

### Changed
- `soldier.gd` uses variables for health, speed, fire rate and damage so subclasses can tune them. Soldiers report their `enemy_type` when killed.

## [Stage 11] - 2026-11-28

### Added
- `data/story_data.gd`: the intro story, ten radio transmissions, the final transmission and two endings.
- `scenes/story/story_screen.tscn`: a page reader used for the intro, radio log, colony status and endings.
- First launch shows the filler intro story before the hub.
- Colonies can fall after missions and are retaken after 3 won missions. Radio messages announce both. `GameManager`: `missions_completed`, `colony_progress`, `broadcast`, `add_radio_entry`, `open_story`, `choose_ending`, `can_make_final_choice`.
- Hub buttons: Radio log, Colonies, and FINAL TRANSMISSION (at Keeper of the Light). Two endings: The Dark Dawn and The Eternal Watch.
- HUD shows a RADIO banner when a transmission arrives.
- Saved: missions won, colony progress, radio messages and log, and the chosen ending.

### Changed
- Hub rebuilt in two columns so every button fits on a phone screen.

## [Stage 10] - 2026-11-28

### Added
- `scenes/vehicles/fighter_jet.gd`: a flyable jet. Stick turns (the jet banks) and pitches, throttle is automatic, twin cannons on the fire button (20 damage, 10 shots a second) with aim assist toward enemies near the nose. Chase camera. Stays between 5 and 90 metres up and turns back at the edge of the map.
- A hangar with a glowing launch pad beside the lighthouse. Walk to the pad and use the Board button (or E). Land by flying near the pad, low, and using the Land button (or E).
- HUD context button (`show_action`, `hide_action`, `action_pressed`).
- Requires owning a fighter jet and the rank to use it.

### Changed
- While flying, the player leaves the `player` group, so aliens ignore the parked character. Scouts and soldiers drop a stale player reference.

## [Stage 9] - 2026-11-28

Hangar and jet moved to Stage 10.

### Added
- `scenes/base/comrade.gd`: the player's own soldiers. States: guard, engage, fall back, down. They choose targets (enemies nearest the lighthouse first, weakest first), keep distance, strafe, shoot (12 damage, 80% accuracy), and take cover behind the lighthouse when below 35% health. A downed comrade returns to its post after 25 seconds.
- Comrades defend the lighthouse beside the player in base defence. Missions stay solo.
- While the player is away, each comrade stops 2 attackers in the carry-on calculation (`DEFENDED_PER_COMRADE`). The choice panel shows turrets and comrades.
- `comrade` item (crew type, 900 qubits) in the Market and Armoury. Comrade slots = 2 + rank index. New games start with 2 comrades.
- Scouts and soldiers now attack comrades that get close. Cunning soldiers count comrades as threats when deciding to retreat.

## [Stage 8] - 2026-11-27

Hangar and jet moved to Stage 9 so the alien AI could come first.

### Added
- `scenes/enemies/soldier.gd`: a ranged alien with a decision loop (advance, engage, flank, retreat, regroup) that thinks every 0.4s.
  - Tactical (intelligence 1): holds range, strafes, shoots, retreats to heal below 30% health.
  - Cunning (intelligence 2, when the player is Sentinel or higher): flanks when it has allies, shoots while retreating, judges the whole fight (allies, turrets and player as threats, recent losses) and pulls back early when it is going badly. Comes back when healed or reinforced. At most two retreats each.
  - Uses line of sight, and a cunning soldier that cannot see a hiding player attacks the lighthouse.
- Turrets join the `turrets` group so aliens can count them as threats.

### Changed
- Wave manager mixes in soldiers from wave 3. Missions mix them in after 3 kills, more often on riskier missions.
- Scouts are unchanged: pure instinct.

## [Stage 7] - 2026-11-27

### Added
- `data/colony_data.gd`: the ten colonies (Ashgrove, Northreach, Helix Point, Dunmore, Sable Bay, Ironvale, Kestrel Hold, Lumen Reach, Tidewater, Vantage).
- Raw goods in `data/item_data.gd`: ammo, fuel, supplies, with changing prices.
- `scenes/ui/market.tscn`: pick a colony, buy and sell any item, and set automated trades (off, auto-buy, auto-sell). Shows prices, owned count and the rank needed to use each item.
- `GameManager`: `buy_item`, `sell_item`, `buy_price`, `sell_price`, `current_price`, `roll_prices`, `set_trade_order`, `run_trade_cycle`. Trades run after every mission. Prices and orders are saved.
- Fallen colonies pay 70% of the sell value and charge 80% on purchases.

### Changed
- Hub has a Market button and says Stage 7.

## [Stage 6] - 2026-11-27

### Added
- `data/item_data.gd`: 13 items (weapons, lighthouse defences, vehicles) with a minimum rank and a fixed price each.
- `scenes/ui/armoury.tscn`: lists every item by type, showing owned, unlocked or locked (with the rank needed). Opened from the hub.
- `GameManager`: `can_use`, `usable_turrets`, `max_turrets` (1 + rank index), `rank_progress`.
- HUD shows points to the next rank and a PROMOTED or DEMOTED banner when the rank changes.

### Changed
- Turrets in the base defence and the carry-on calculation are capped by rank slots.
- Hub label shows turret slots and says Stage 6.

## [Stage 5] - 2026-11-27

### Added
- `data/mission_data.gd`: three starter missions (Perimeter sweep, Nest raid, Deep strike) with kills, risk, minimum rank, rewards, and base-attack chance, timing and strength.
- `scenes/missions/mission_select.tscn`: mission list showing rewards and risk, locked missions with the rank they need, base and core status, and a repair button (1 qubit per 5 base health, 1 qubit per 2 core integrity).
- `scenes/missions/mission_level.tscn`: a field mission. Scouts spawn around you until you have eliminated the required number. Complete pays qubits and points. Dying fails the mission.
- The base-attack choice. At a random time (chance depends on the mission) the game pauses with the attack strength and what each option costs.
  - Defend the base: mission abandoned, reward lost, you fight a single wave of attackers at the lighthouse. Repelling it earns 25 points plus 2 per attacker.
  - Carry on: each turret stops 4 attackers, every other attacker does 60 damage to the base (then core) and costs 12 rank points, plus a flat 10. If the core falls the lighthouse is rebuilt and the mission fails.
- `GameManager`: `preview_unattended_attack`, `resolve_unattended_attack`, `repair_cost`, `repair_all`, `pending_attack`, and the tuning constants for all of the above.
- `scripts/level_builder.gd`: shared environment, ground and box helpers.
- Wave manager `single_wave` and `wave_size_override` options.
- Progress is saved when a mission ends or an attack is repelled.
- "Missions" button on the main test screen.

### Changed
- The HUD centre panel is now generic: `show_panel(text, labels)` and a `panel_choice(index)` signal replace the old restart signal.
- The defence level has an attack mode (one wave, base health carried over) alongside the endless mode.

### Notes
- Rank points and demotion now flow from missions. Stage 6 adds the rank unlocks.
- The test arena and defence level still build their own floors. They can move to the level builder later.
- Not yet run in Godot. Report any errors from the editor and they will be fixed in the next update.

## [Stage 4] - 2026-11-26

### Added
- `scenes/base/base_defence.tscn` and `base_defence.gd`: the defence level. Big flat map with invisible boundary walls, the lighthouse in the middle, your turret(s), and the player starting in front of the tower. "Defend the lighthouse" button on the main test screen.
- `scenes/base/lighthouse_base.gd`: the lighthouse. Striped tower, glowing lamp room with a rotating beam, and a window showing the power core that pulses and shifts from amber to red as core integrity drops. Damage hits base health first, then the core. Enemy bites do 40% damage to the lighthouse.
- `scenes/base/turret.gd`: automatic turret. Range 28, 18 damage every 0.45s. One is placed per turret in the inventory, up to 4 spots.
- `scenes/base/wave_manager.gd`: endless waves of scouts. Wave n has 4 + 2 x (n - 1) scouts, at most 8 alive, 1.2s between spawns, 8s break between waves, 4s before the first wave. Scouts spawn on a ring around the map.
- `scenes/ui/game_hud.gd`: shared in-game HUD with touch controls, rank and qubits, status line, heat bar, damage flash, wave banners, Back button and a game-over panel. Works while paused.
- `scripts/fx.gd`: shared tracer and glow-material helpers.
- `GameManager.reset_base()` and `repair_core()`.
- `EventBus.wave_started` and `wave_cleared`.
- Game over when the core is destroyed, with Try again and Back to menu. 150 base health restored when a wave is cleared. Dying as the player respawns you at the start.

### Changed
- Scouts now go for the lighthouse and switch to the player when the player is within 12 metres. In the test arena (no lighthouse) they still hunt the player.
- Scouts slide along walls and cover when blocked, so they do not get stuck pushing into them.

### Notes
- No navigation mesh yet. Scouts steer in a straight line and slide off obstacles. A real navigation mesh can come later if needed.
- Wave rewards, points and mission links come in Stages 5 to 7.
- Not yet run in Godot. Report any errors from the editor and they will be fixed in the next update.

## [Stage 3] - 2026-11-26

### Added
- `scenes/weapons/energy_rifle.gd`: starter energy rifle. Hitscan, hold to fire, 25 damage, 0.15s between shots. Builds heat (8 per shot), overheats at 100 and locks until cooled to 40. Visible rifle model, muzzle flash, bolt tracer and impact spark.
- `scenes/enemies/scout.gd`: scout enemy. 40 health, speed 7, weaving chase toward the player, bites for 10 damage every 0.8s. Bio-mechanical look from simple shapes (flesh body, metal plate, glowing eye). Flashes when hit and shrinks away on death.
- Player health (100), `take_damage`, `reset`, and `died` and `health_changed` signals.
- Arena: scouts spawn every 2.5s on the arena edge (max 6 alive), kill counter, health readout, heat bar, red flash when hurt, respawn on death.
- `EventBus.enemy_killed(enemy_type)`.

### Changed
- The placeholder hitscan shot moved out of the player and into the rifle.

### Notes
- Scouts steer in a straight line toward the player. Navigation around obstacles comes with the base in Stage 4.
- Kills do not give points or qubits yet. That is wired up with missions and rank.
- Not yet run in Godot. Report any errors from the editor and they will be fixed in the next update.

## [Stage 2] - 2026-11-26

### Added
- `scenes/player/player.tscn` and `player.gd`: first-person player with gravity, WASD and mouse look on desktop, and a placeholder hitscan shot (25 damage, 0.15s between shots).
- `scenes/ui/touch_controls.tscn` and `touch_controls.gd`: floating move joystick on the left, drag-to-look on the right, fire button bottom right, crosshair. Shown automatically on touchscreens.
- `scenes/levels/test_arena.tscn` and `test_arena.gd`: floor, walls, glowing cover, five practice targets, HUD with rank and qubits, and a Back button.
- `scenes/levels/target.gd`: shootable target that flashes when hit and respawns after 2 seconds.
- "Start test arena" button on the main test screen.
- README: Controls table.

### Notes
- The shot is a placeholder. The real energy rifle comes in Stage 3.
- Input actions (move, fire) are registered in code, so `project.godot` is unchanged.
- Not yet run in Godot. Report any errors from the editor and they will be fixed in the next update.

## [Stage 1] - 2026-11-26

### Added
- `project.godot`: Godot 4.3, Mobile renderer, landscape orientation, 1280x720 viewport, logo as project icon.
- `autoload/event_bus.gd`: global signals for economy, rank, base, missions, colonies and story.
- `autoload/game_manager.gd`: qubits (start 3,500), points and the seven ranks with demotion, base health and core integrity, mission state, inventory with the starting loadout (jet, turret, energy rifle, machete), fallen colonies, and JSON save and load.
- `scenes/levels/main.tscn` and `main.gd`: test screen showing the game state, with buttons to try points, demotion, spending, a base attack, save and new game.
- README: Getting started section.

### Notes
- Rank point thresholds are placeholders (0, 100, 300, 600, 1000, 1600, 2500), to be tuned in Stage 6.
- Not yet run in Godot. Report any errors from the editor and they will be fixed in the next update.

## [Stage 0] - 2026-11-26

### Added
- Repository skeleton: `autoload/`, `scenes/` (player, weapons, enemies, jet, base, colonies, missions, levels, ui), `scripts/`, `assets/`, `audio/`, `data/`.
- `README.md` with the logo at the top.
- Logo: a shield made of honeycomb cells with a lighthouse inside, as `assets/logo/logo.png` and editable `assets/logo/logo.svg`.
- Godot 4 `.gitignore`.
- `CHANGELOG.md` and `PROGRESS.md`.

### Design
- Currency named qubit. The Market sells everything. Raw goods have changing prices, everything else is fixed. Fallen colonies pay less and sell cheaper.
- Bought items need the matching rank.
- Starting loadout: jet, turret, 3,500 qubits, gun, sword or machete.
- First-launch intro story added to the plan.
