# Progress

Lighthouse is built in stages. After each stage this file and `CHANGELOG.md` are updated and a full project zip is delivered.

**Current stage:** 14j-14l, 15a-15c written, untested. Next: fixes from test feedback, more UI screens from the user's designs, then a release build.

| Stage | Goal | Status |
| --- | --- | --- |
| 0 | Repo skeleton, README with logo, shield logo, changelog, progress file | Done |
| 1 | Godot project file, Mobile renderer, `game_manager` and `event_bus` autoloads, test screen | Done (untested in Godot) |
| 2 | Test arena: first-person player, touch joystick and aim area, fire button | Done (untested in Godot) |
| 3 | Energy rifle and the first enemy (scout) with basic AI | Done (untested in Godot) |
| 4 | Lighthouse base scene, power core and wave defence | Done (untested in Godot) |
| 5 | Missions and the base-attack choice (defend or continue) | Done (untested in Godot) |
| 6 | Rank unlocks for weapons and defences, rank display, Armoury screen | Done (untested in Godot) |
| 7 | Qubits, automated colony trade and the Market screen | Done (untested in Godot) |
| 8 | Smarter aliens: soldier with a thinking AI (flank, retreat, regroup), scaled by player rank | Done (untested in Godot) |
| 9 | Comrades: your own soldiers at the lighthouse (fight beside you, hold the base while you are away) | Done (untested in Godot) |
| 10 | Hangar and fighter jet with touch flight controls | Done (untested in Godot) |
| 11 | Ten colonies, fall and retake, radio story, first-launch intro story, two endings | Done (untested in Godot) |
| 12 | Heavy and flyer aliens with the thinking AI; flyers hunt the jet | Done (untested in Godot) |
| 12b | Placeholder sound effects and a sound manager (`Sfx`) | Done (untested in Godot) |
| 13 | Mothership boss, machete and more weapons, the full 20 missions | Done (untested in Godot) |
| 14a | Test scene: imported models, lighthouse, trees, day-to-night slider (checks look and performance) | Done (untested in Godot) |
| 14b | Aliens (bio-mechanical, one silhouette per type) and humanoid comrades, built in code with procedural animation | Done (untested in Godot) |
| 14c | Aircraft: realistic flight, manual throttle and brake, assists on by default, jet catapult launch, helicopter vertical take-off, unlimited fleet | Done (untested in Godot) |
| 14d | Mothership as a floating island (breaks apart by phase, core exposed last) | Done (untested in Godot) |
| 14e | Environment (vegetation by biome, day and night), HUD restyle with the Baloo 2 font, crosshair and hit markers, and the icon set (items, ranks, HUD, resources) | Planned |
| 14f | Audio: varied sound effects, orchestral music with dynamic layers, radio text-to-speech | Planned |
| 14g | Menu rework (real main menu, restyled hub, mission, Market and Armoury screens, using the icons) | Planned |
| 14h | Walkable lighthouse interior with ambient NPCs (daily routines by time of day, talk to them, they react when the base is attacked); menu screens become in-world stations | Planned |
| 14j | Conversations: 16 people with branching dialogue, bonds, saved flags | Done (untested in Godot) |
| 14k | Five-floor lighthouse, elevator, family quarters, big status screen | Done (untested in Godot) |
| 14l | Walkable grounds (hangar, runway, tower, starport) and the perimeter fence | Done (untested in Godot) |
| 15a | Graphics quality presets and FPS counter | Done (untested in Godot) |
| 15b | Android export preset and build guide | Done (untested in Godot) |
| 15c | Pause menu | Done (untested in Godot) |
| 15 | Polish (Android launcher icon, final art pass), Android export | Planned |

## Decisions so far

- Engine: Godot 4, GDScript, Mobile renderer. First platform: Android.
- Everything uses a futuristic sci-fi look, including icons and interface.
- Aliens are bio-mechanical and attack because they feed on the power core.
- Seven ranks: Recruit, Cadet, Operative, Sentinel, Warden, Commander, Keeper of the Light.
- Currency is the qubit. It buys jets and military vehicles, and comes from missions and automated colony trade. The player picks items to buy and sell in the Market, which sells everything, including weapons and defences.
- Some item prices change during the game, others stay fixed. Fallen colonies pay less and sell their goods cheaper.
- On first launch the player sees a short filler story about how things got this messy.
- Using a bought item needs the matching rank.
- Changing prices: raw goods (ammo, fuel, supplies). Fixed prices: jets, vehicles, weapons, defences.
- Starting loadout: a jet, a turret, 3,500 qubits, a gun (starter energy rifle) and a sword or machete (new melee weapon).
- Story is told by radio. Two endings.
- Attacks on the lighthouse hit base health first, then the power core. Core at 0 is game over.
- Base attack during a mission: defend (mission reward lost, repel the attack for points) or carry on (each turret stops 4 attackers, the rest do 60 damage each to the base then core, and cost 10 + 12 per leaked attacker in rank points).
- Rank points come from completed missions and repelled attacks. Base damage persists until repaired with qubits.
- Rank gating: every item has a minimum rank (`data/item_data.gd`). Turret slots = 1 + rank index, so a higher rank runs more turrets (the base scene has 4 spots for now).
- Market: sells everything. Raw goods (ammo, fuel, supplies) change price after each mission (within 50% to 150% of base); other items are fixed. Selling returns 50% of the price. Fallen colonies pay 70% of that and charge 80% when you buy.
- Auto trades: up to 6 orders (auto-buy or auto-sell one unit each), run after every mission with the colony chosen when the order was set.
- Alien intelligence: scouts are instinct only (swarm, never retreat). Soldiers think: tactical (hold range, strafe, shoot, fall back to heal when under 30% health) and, from player rank Sentinel, cunning (flank with allies, shoot while retreating, retreat early when allies are few, threats many or comrades are dying). Soldiers retreat at most twice. Later enemy types get higher intelligence.
- Waves 1 and 2 are scouts only. Soldiers join from wave 3 (15% per wave, up to 60%). In missions, soldiers appear after the first 3 kills, 15% chance per risk level.
- Comrades: your own soldiers, stationed at the lighthouse. You start with 2. They fight beside you in base defence, and while you are away on a mission each stops 2 attackers (turrets stop 4). Slots = 2 + rank index. Bought in the Market (900 qubits). A downed comrade returns to its post after 25s, so none are lost for good. Missions are solo.
- Comrade AI: picks targets (enemies nearest the lighthouse first, weakest first), keeps range and strafes, falls back behind the lighthouse below 35% health and heals. Aliens attack comrades that get close, and cunning soldiers count comrades as threats.
- Jet: a hangar and launch pad stand beside the lighthouse in base defence. Walk to the pad, press Board (or E), and fly. Stick turns and pitches (push up = nose up), throttle is automatic, the fire button shoots twin cannons with aim assist. Land back at the pad with the Land button. Needs the fighter jet in your inventory and the rank to use it. Missions are on foot, so no jet there.
- While you are in the jet, aliens do not target you (your character is parked). The jet cannot be hurt until flyers arrive in a later stage.
- Colonies: after every ended mission a colony may fall (25% after a win, 35% after a failed or abandoned mission, at most 5 down at once). A fallen colony is retaken automatically after 3 won missions, with a radio message. Fallen colonies use the cheaper trade prices.
- Story: intro pages on first launch, 10 once-only radio messages (missions won and rank-ups), plus dynamic colony lost and retaken transmissions, all kept in the Radio log. At Keeper of the Light the hub shows FINAL TRANSMISSION with two choices: Sever the Core (The Dark Dawn) or Keep the light (The Eternal Watch).
- Heavy: slow, 220 health, always cunning. Armour halves damage, but the chest core glows for 1.2s after each shot it fires and then hits do double. Heavies join from wave 5 (up to 25%).
- Flyer: 45 health, circles above its target then dives and strafes, breaks off, retreats to heal when hurt. Hunts the jet first. Flyers join from wave 4 (up to 30%).
- The jet now has 200 hull. At 0 it is shot down: you are put back on the pad and the jet needs 20s of repairs. A normal landing repairs it fully.
- Sound: 11 generated placeholder sounds in `audio/sfx/` (rifle, turret, alien bolt, hit, death, jet cannon, base alert, radio, click, promotion, base hum). Replace any file with a better one of the same name. `Sfx.play("name", volume_db)` plays one. Icons, models, textures, fonts, music and voiced radio are still empty.

## Open items

- Rank thresholds, item prices and unlock ranks are placeholders. Tune after playtesting.
- Sounds are crude synth placeholders. Godot imports the .wav files the first time you open the project.
- Weapon stats, Mothership numbers and mission mixes are untested guesses.
- Heavy and flyer numbers are untested guesses, as are the spawn shares.
- Retaking a colony is automatic. If you would rather fight a special retake mission, say so.
- Story text is a first draft (original, written by Claude). Edit `data/story_data.gd` freely.
- All 20 missions exist; rewards and difficulty are untuned.
- The hub is a test screen with a debug column; a proper menu comes in the polish stage.
- Jet handling (speed, turn rates, aim assist cone, camera) is a first guess. Report how it feels on the phone. The interceptor and gunship are in the Market but not flyable yet.
- Comrade numbers (damage, health, slots, price, starting 2) are guesses. Starting with 2 comrades goes beyond the stated loadout, so say if you want to start with none.
- Alien AI numbers (retreat thresholds, ranges, accuracy, soldier share) are untested guesses. Report how fights feel.
- Colonies cannot fall yet (Stage 9), so the fallen-colony prices are in place but unused. Raw goods are tradable but nothing consumes them yet.
- Only 4 turret spots exist in the base scene, but slots reach 7 at the top rank.

## Imported assets

- `assets/models/scifi_modular/`: Quaternius Ultimate Modular Sci-Fi (91 modular floor, wall, roof, door, stair, column and prop pieces). Not yet used in any scene.
- `assets/models/nature_vol3/`: Quaternius Nature pack vol. 3 (4 trees, 3 bushes, 3 grass, 3 rocks). Not yet used in any scene.
- Credits and licences in `CREDITS.md`. Still wanted: sci-fi soldier characters and more alien types if possible, a helicopter, and more vegetation.

- Characters (aliens and comrades) are built in code from Stage 14b. The Quaternius monster and RPG character packs were removed; only the sci-fi modular, nature and spaceship packs are kept.

- Stage 15h: far colonies and flight range 5 km; core severance turns the lighthouse fully dark. Untested.

- Stage 15i: School floor (5), core chamber now floor 6; people look different by gender. Untested.

- Stage 15j: floors 6 to 9, reactor core, seven new people, stale met-flag fix. Untested.

- Stage 15k: code-built hangar; sci-fi modular pack and art test removed. Untested.

- Stage 15l: land vehicles (buggy, armoured car, battle tank) and the motor pool. Untested.

- Stage 15m: automatic fence gate, solid fence for vehicles. Untested.

- Stage 15n: patrol guards (foot and vehicle) along the fence. Untested.

- Stage 15p: conference hall, hospital, laboratory (12 floors). Untested.
- Stage 15q: 14 floors (Mess Hall, Armoury and Vault), lab research, council rulings with effects, alert mode, core-off reactions, 4 new NPCs. Untested.
- Stage 15s: grounds fps fix (lights vs ground layer). Untested; report fps.
- Stage 15t: lamp only at night. Untested.
- Stage 15u: lab ruling effects, night routines, floor sanity. Untested. Next: PC stage.
- Stage 15v: sleepers on cots in family quarters. Untested.
- Stage 15w: grounds batching, elevator order, workshop/airlock detail. Untested.
- Stage 15x: gentler land vehicle steering. Untested.
- Stage 15y: code-built starships, spaceship pack removed. Untested.
- Stage 15z: S descends helicopters/starships, B brakes. Untested.
- Stage 16 (PC): display settings, controls screen, Windows/Linux export presets, README. Untested. Android returns after the PC release.
- Stage 16b: story narration, voice picker, no-voice fallback. Untested.
- Stage 16c: longer story (intro, radio, final, endings). Untested.
- Stage 16d: denser story pages. Untested.
- Stage 17: weapon models and varieties, armoury loadout, redrawn starships, adaptive render scale. Untested.
- Stage 17b: aircraft stand replaces hangar, starships VTOL then jet flight, more detailed models. Untested.
- Stage 18: sprint/crouch/zoom/shake, damage numbers, death bursts, Minimal preset, autosave. Untested.
- Stage 19: trade convoys replace starships, price moves from deliveries, server floor, crowds on every floor, fuller reactor control room, roof bench moved. Untested.
- Stage 19b: touch UI removed (PC only), prompt as text, home/heading readout. Untested.
- Stage 20: walkable colony towns with locals, dialogue, stalls, Market trade, trucks and rigid-body crates. Untested.
- Stage 20b: four biomes (shore, desert, mountain, rocky) and per-colony layouts. Untested.
- Stage 20d: colonies built from the real town layout when approached by air; platform ramps for trucks. Untested.
- Stage 20e: curved raised roads with markings, vehicles ride road height, ramps solid. Untested.

- Stage 21: colonies on mounds, roads climb and detour, outside scenery avoids roads, fence vegetation removed. Untested.

- Stage 22: traffic rules for convoy trucks (lanes, following gap, right of way); 3 transport planes on the trade cycle. Untested.

- Stage 23: aircraft scaled up (jets 1.8x, helis 1.9x); floor 16 Your Room with settings, cheats and save/mission terminals. Untested.

- Stage 24: land vehicles and starship scaled up. Untested.

- Stage 25: compound scaled 1.5x (lighthouse ~3x original, fence radius 132 m). Untested.

- Stage 26: vegetation kit (forests on plains, biome plants on colony mounds, MultiMesh chunks). Untested.

- Stage 27: combat ranges/speeds rebalanced for the 1.5x compound; taller colony towers, multi-storey houses. Untested.

- Stage 28: first-steps tips for new saves. Untested.

- Stage 29: clouds and rain showers. Untested.

- Stage 30: bird flocks. Untested.

- Stage 31: rain, wind and thunder sounds. Untested.

- Stage 32: grazing herds. Untested.

- Stage 33: chimney smoke in colonies. Untested.

- Stage 34: lit windows in colony exteriors. Untested.

- Stage 35: animated lake water shader. Untested.

- Stage 36: rooftop telescope view of the real world. Untested.

- Stage 37: remappable keys, tree wind sway, colony strays and birds. Untested.

- Stage 38: rain strengthens tree sway via a global wind uniform. Untested.

- Stage 39: key prompts and Controls lists follow rebinds. Untested.

- Stage 40: login with usernames, per-user saves, name used throughout and in your room. Untested.

- Stage 41: loading screen on every scene change (SceneLoader autoload). Untested.

- Stage 42: racing-style vehicle HUD, minimap bottom-left, title screen restyle. Untested.

- Stage 43: console-style settings screen, on-foot HUD (minimap, level/health, feed, weapon wheel). Untested.

- Stage 44: pause menu restyle. Untested.

- Stage 45: Missions / Market / Armoury frame, loading screen, game-over panel restyled. Untested.
- Stage 46: anchors fix, HUD tidy, shared pause menu + main menu, menu guard/dim, fleet ticker, armoury floor + scroll, 2D item pictures. Untested.

## Remaining plan (agreed 2026-12-15)
- Final stages, before the UI polish phase: missions play inside the real grounds world (base_defence) instead of the separate mission_level arena. Mission rules (eliminate, survive, hunt, boss) run on top of the grounds, rewards, base attacks and the result screen stay, and mission_level is removed.
- UI polish phase (after that): compound fps and a Low preset, dialogue box, lighthouse HUD, room panels, colony town HUD, story screens, controls screen.
- Stage 46 (cont.): fixed intro grey screen (SceneLoader queue), text-to-speech on, airlock moved to floor 1 and underground floors made rectangular. Untested.
- Stage 47: dialogue restyle, controls screen with Key A / Key B. Untested.
- Stage 47 (cont.): Loans screen restyled like the Market, with a Loans tab. Untested.
- Stage 48: Character screen at the room desk, minimap grid/rings/zoom dots. Untested.
- Stage 48 (cont.): unified menu palette and corners (theme, dialogue, settings, pause, popups). Untested.
- Stage 48 (cont.): runway raised on pillars, aircraft floor height per deck. Untested.
- Stage 48 (cont.): jet top speed raised, nose-high stuck fix, aircraft parked on the runway deck with a ramp. Untested.
- Stage 48 (cont.): ramp replaced by an open lift platform to the runway deck. Untested.
- Stage 49: colonies pushed out, far landscape kit, HUD plates, story restyle. Untested.
- Stage 50: solid structures and aircraft collisions, alien hive in the north, raids on colonies and lighthouse until the last mission. Untested.
- Stage 51: faster vehicles and higher ceiling, return to your vehicle when leaving a colony, raid fight inside a raided colony. Untested.
- Stage 52: delete users from the login screen. Untested.
- Stage 53: fix raid not following you into a colony while the swarm is still in transit. Untested.
- Stage 54: new alien models (soldier, scout, heavy, flyer) and animal behaviour (pounce, leap, slam, talon dive); no more lasers except the Mothership. Untested.
- Stage 55: missions played at marked sites in the real grounds (beacon, ring, compass hint), mission runner, progress kept across colony trips. Untested.
- Stage 56: mission site tells you to leave the vehicle (aliens spawn on foot); cars can be left anywhere and stay put. Untested.
- Stage 57: ground vehicles can be exited anywhere (override fix). Untested.
- Stage 58: colonies repainted in the lighthouse palette (town shell and far view). Untested.
- Stage 59: world roughly twice as wide (colonies scattered 4.9 to 16.3 km, hive at 22 km and 2.2x larger), world constants widened to match. Untested.
- Stage 60: colony exteriors x2 (EXT_SCALE), docking and decks to match, control tower about 3x taller. Untested.
- Stage 61: rivers, water shader on lakes, wading/swim feel for the player, cars bogged in water (WaterKit). Untested.
- Stage 62: dug river and lake beds (GroundKit), swimming/wading by depth, cars stopped at deep water, plains collision to 48 km. Untested.
- Stage 63: boxes for flat ground collision (no more sinking), procedural ground colour shader, rescue floor. Untested.
- Stage 64: gamepad support replaces touch controls (Gamepad autoload, remappable pad buttons in the controls screen). Untested.
- Stage 65: eight new lighthouse floors (plaza, worship centre, gym and pool, cinema and arcade, farm, depot, security, utilities) and joint wing rooms on every underground floor. Untested.
- Stage 66: enterable, staffed flight control tower (lobby, lift, glass control room, controllers). Untested.
- Stage 67: lighthouse crowd gets posted workers at job benches, waving removed from staff. Untested.
- Stage 68: tower staff dialogue screens, tower label sizes fixed. Untested.
- Stage 69: meandering rivers that steer round colonies, bridges where roads cross. Untested.
- Stage 70: helipads + vertical heli landing, runway jet landing (glide slope, flare, rollout), detailed ground vehicles, compound props and crew. Untested.
- Stage 71: gusts, storms, lightning, aircraft buffeting, storm grounding, animated windsock and turbine. Untested.
- Stage 72: radio chatter, duplicate-const fix, mixed-nation staff names. Untested.
- Stage 73: hive pulse ring, raid pre-warning, launch/arrival radio calls, red alert flash. Untested.
- Stage 73 voice fix: natural radio voices per speaker, sentence-by-sentence story narration with synced text reveal. Untested.
- Stage 74: V-key cockpit view with interiors for every aircraft and vehicle. Untested.
- Stage 75: lamps at dusk, crew shifts, persistent raid damage and repairs; rebindable fire key. Untested.
- Stage 76: colony light columns, night convoy lamps, convoy radio calls. Untested.
- Stage 77: satellite nests, migrating swarms, patrolling wardens. Untested.
- Stage 78: wrist map, heat gauge on weapon, live mission board. Untested.
- Stage 79: hive flak towers, allied wing, exposure bonus. Untested.
- Stage 80: procedural world events (supply drop, meteor shower, distress beacon), map markers. Untested.
- Stage 81: rescued survivors settle in the compound, memorial wall, saved. Untested. Immersion stages 71-81 complete.
- Stage 82: human minds (greetings with memory, head tracking, NPC small talk, raid and storm reactions). Untested. Roadmap now: 83 UI polish, 84 backend, 85 testing, 86 export.
- Stage 83: jet/helicopter detail, troop dispatch by military bus (K), colony garrisons, civilian coach between colonies. Untested.
- Stage 83b/c: cockpit views cleaned up; bus station + barracks placed in view; compound props fill. Untested.
- Stage 83d: leader (Captain Novak) auto-dispatches soldiers to raided colonies. NOT TESTED.
- Stage 83e: enterable Barracks with command room, war table, bunks, armoury. NOT TESTED.
- Stage 83f: minimap markers and signposts, coach rides to colonies, named passengers, solid props, live barracks soldiers, bus ETA call, soldier tracers. NOT TESTED (nothing from 83 to 83f has been run in Godot; user tests the evening of 2026-12-24).
- Stage 84: world pass (sea and harbour, colony landmarks, road lamps and km boards, ground cover). NOT TESTED.
- Stage 85: UI polish (auto quality, interface size slider, ground cover and auto-dispatch switches, prop culling). NOT TESTED.
- Stage 85b: raid and event notices small (20 pt, 3 s). NOT TESTED.
- Stage 95: gun towers on perimeter vantage points, mountable turrets, vehicle pitch, tower detail. NOT TESTED.
- Stage 96: piano track, intense battle music layers, gamepad jump/flashlight. NOT TESTED.
- Stage 97: night sky (aurora, shooting stars, fireflies), hit markers and kill-streak call-outs. NOT TESTED.
- Stage 98: encrypted saves, user list and passwords (save vault), safe swap writes with .bak. NOT TESTED.
- Stage 99 "Hallucination": mission rework (rescue, retrieve, nest, defend; 10-mission arc; daily contracts; modifiers; events; grades). NOT TESTED.
- Stage 100: ten save slots (autosave + 9 manual), slot picker on title, pause menu and system screen. NOT TESTED.
- Stage 101: grenades, EMP, weapon tuning. NOT TESTED.
- Stage 102: story for the Hallucination arc (20 radio transmissions, ending epilogue). NOT TESTED.
- Stage 103: gun tower pads, building and upgrading towers (levels 1-3). NOT TESTED.
- Stage 118b: south bay opens into the ocean, colonies moved off it, curved aurora. NOT TESTED.
- Stage 119: the hive (Queen boss, foragers, examiners, daughter hives, replicas). NOT TESTED.
- Stage 120: expeditions and enterable caves. NOT TESTED.
- Stage 120b: jeeps, hives and nests keep out of water and the bay. NOT TESTED.
- Stage 121: less glow, sun and lamps follow the game clock, HUD clock, coast life (palms, reeds, driftwood). NOT TESTED.
- Stage 122: rolling ground (relief swells) and wind on coast plants. NOT TESTED.
- Stage 123: outdoor reality - water, clouds, mountains. NOT TESTED.
- Roadmap: 124 outdoor interface (waiting for what to change), 125 testing (next year), 126 export .exe.
- Stage 86: human intelligence (A* paths, run to shelter in raids/storms, errands, E-conversations with ground crew). NOT TESTED.
- Stage 87: similar lighthouse floors merged (25 floors to 16 stops, annex rooms joined by doorways). NOT TESTED.
- Stage 88: rooms re-furnished (door lanes cleared, themed corner and wall props, guide strips, door signs, floor directory, annex lifts). NOT TESTED.
- Stage 89: casualties (wounded to the hospital ward, killed on the memorial), barracks and interior raid reactions. NOT TESTED.
- Stage 90: in-game calendar; slow timers shown in hours/days/weeks/months. NOT TESTED.
- Stage 90b: hotfix for duplicate `saved_fallen` in game_manager.gd and three untyped locals. NOT TESTED.
- Stage 91: new sounds (siren, horn, engine, waves, gulls, footsteps, chime, bell) and the colony Town Hall + Clinic with Clerk and Medic. NOT TESTED.
- Stage 92: accounts with passwords, Account screen, optional cloud backup and the backend/ server (server tested, game side NOT TESTED).
- Stage 92b: backend URL can be built into the game (CloudBackup.SERVER_URL). NOT TESTED.
- Stage 92c: backend storage on Neon Postgres (tests pass on in-memory Postgres; not yet run on real Neon).
- Stage 92d: backend tables prefixed lh_; game points at the Render server. NOT TESTED in game.
- Stage 93: Claude addons: player momentum, jump, fall damage, weapon sway, prop physics, debris, health packs, flashlight, footsteps, F12 screenshot. NOT TESTED.
- Stage 94: Claude addons 2: 14 colonies (4 new), service ribbons, compass. NOT TESTED.
- Stage 104: vehicle gameplay: gunner seat (mouse turret), tank splash, boost, ramming; plus base_defence.gd:518 type hotfix. NOT TESTED.
- Stage 105: quality of life: service record screen, photo mode (F10), in-game error log (F9). NOT TESTED.
- Stage 106: interior remodel 1 (shell and corridors: trim, beams, fixtures, vents, floor tiles). NOT TESTED.
- Stage 107: interior remodel 2 (detailed furniture and props kit, shared helpers upgraded). NOT TESTED.
- Stage 108: interior remodel 3 (key rooms: hospital, mess, armoury, worship, lab, reactor core). NOT TESTED.
- Stage 109: human life (NPCs sit, eat, read, pray; player sits, sleeps until morning, works out). NOT TESTED.
- Stage 110: interior movement, feel and daily duties (sprint/stamina, crouch, head bob, footsteps, camera shake, duties, 2 ribbons). NOT TESTED.
- Stage 111: detailing part 1 (detail kit, tower, colony houses and hall, compound structures). NOT TESTED.
- Stage 112: detailing part 2 (vehicles, aircraft, first-person weapons, gun towers, people gear). NOT TESTED.
- Stage 113: lighting and atmosphere (bloom, grading, night lights, light pools, Glow setting). NOT TESTED.
- Stage 114: missile silo (rank-locked, one a day, mouse-guided ballistic missile with nose camera). NOT TESTED.
- Stage 115: first-run fixes (silo off depot, glove block, interior boards, detailed missile). NOT TESTED.
- Stage 116: jet and buggy remodel (lofted fuselage, cockpit, finer buggy). NOT TESTED.
- Stage 117: bus station landmark, call the coach, ride as a passenger to any colony. NOT TESTED.
- Stage 117b: coach interior (hollow shell, seats, cab, display, passengers). NOT TESTED.
- Stage 118: coast (island shoreline, ocean, beach, boats; Tidewater, Sable Bay, Halcyon moved to the coast), wrist map removed. NOT TESTED.
