# Shared scripts (builders, kits, helpers)

Folder: `scripts`

Back to [index](README.md).


---

## `scripts/accounts.gd`

**What it is:** Local passwords (Stage 92). Each username may have a password; it is stored only as a salted, iterated SHA-256 hash in user://accounts.cfg, never as text. A user with no password (made before this stage) can still log in, and is offered the chance to set one.

**Script:** extends `RefCounted`.

**Public functions:** `valid_password()`, `has_password()`, `set_password()`, `verify()`, `remove()`

**Constants:** `PATH`, `ITERATIONS`, `MIN_LENGTH`, `MAX_LENGTH`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/title/account_panel.gd` (path reference (preload/load/scene change))
- `scenes/title/login_panel.gd` (path reference (preload/load/scene change))


---

## `scripts/aircraft_kit.gd`

**What it is:** Code-built low-poly aircraft (same flat-shaded style as the character kit). Both face -Z, with the origin where the aircraft sits 0.6 m above the ground. The jet's rig carries meta "afterburner" (a material); the helicopter's carries "rotor" and "tail_rotor" (nodes the aircraft script spins).

**Script:** extends `RefCounted`.

**Public functions:** `jet()`, `helicopter()`

**Used by:**

- `scenes/base/hive_assault.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/fighter_jet.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/helicopter.gd` (path reference (preload/load/scene change))


---

## `scripts/animal_kit.gd`

**What it is:** Herds of grazing animals on the plains: low-poly beasts that wander slowly round a patch of grass, stopping now and then to graze. One MultiMesh per herd, off beyond 380 m, and herds keep clear of the fence, the runway, the roads and the colony mounds. Built by base_defence.gd.

**Script:** extends `Node3D`.

**Constants:** `HERDS`, `SPREAD`, `VIEW_RANGE`, `COATS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scripts/bird_kit.gd`

**What it is:** Flocks of birds wheeling over the plains, the forests and the colony mounds, so the outside world has something alive in it. Each flock is one MultiMesh; every bird flies a lazy circle of its own round the flock's centre and beats its wings. Flocks switch off by distance.

**Script:** extends `Node3D`.

**Constants:** `FLOCKS`, `SPREAD`, `VIEW_RANGE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))


---

## `scripts/character_kit.gd`

**What it is:** Low-poly characters built from primitives, with simple procedural animation. Every part is flat-shaded (faceted). A "rig" is a Node3D facing -Z whose limbs are pivots; `animate` swings them from the character's speed, `attack` adds a lunge. Each builder returns a rig; `body_material(rig)` is the material that flashes on hits.

**Script:** extends `RefCounted`.

**Public functions:** `comrade()`, `soldier()`, `heavy()`, `scout()`, `flyer()`, `animate()`, `attack()`, `body_material()`, `core_material()`, `triangles()`

**Constants:** `ATTACK_TIME`, `COMRADE_SKINS`

**Notes:** All alien and crew bodies come from here. Add a new creature as a new static builder that returns a rig built with `_new_rig()`, then call `Kit.animate(rig, delta, speed)` every frame.

**Used by:**

- `scenes/base/comrade.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scenes/enemies/flyer.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/enemies/scout.gd` (path reference (preload/load/scene change))
- `scenes/enemies/soldier.gd` (path reference (preload/load/scene change))
- `scenes/interior/interior_npc.gd` (path reference (preload/load/scene change))
- `scenes/levels/character_preview.gd` (path reference (preload/load/scene change))
- `scripts/aircraft_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/cloud_backup.gd`

**What it is:** Optional cloud backup client (Stage 92). Talks to the server in backend/ only when the player presses Back up or Restore. Every call returns {ok, error?, ...} and never throws, so a missing server just means "still offline". The cloud password is never stored.

**Script:** extends `Node`.

**Public functions:** `is_baked()`, `saved_url()`, `remember_url()`, `set_url()`, `sign_in()`, `upload()`, `download()`

**Constants:** `TIMEOUT`, `SERVER_URL`

**Used by:**

- `scenes/title/account_panel.gd` (path reference (preload/load/scene change))


---

## `scripts/coast_ring.gd`

**What it is:** Stage 118: the map is an island. A wavy shoreline runs round it at about 18 km from the lighthouse and the ocean lies beyond. The three shore colonies (Tidewater, Sable Bay, Halcyon) stand on that coast, a few hundred metres from the water, so their stilt houses, drying racks and harbours make sense. Every other colony has at least 700 m of land between its mound and the sea.

**Script:** extends `RefCounted`.

**Public functions:** `shore_radius()`, `is_coastal()`, `bay_width()`, `bay_half_angle()`, `bay_mouth_deg()`, `is_sea()`

**Constants:** `BASE`, `OUTER`, `COASTAL`, `BAY_C`, `BAY_W0`, `BAY_START`, `BAY_END`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/coast.gd` (path reference (preload/load/scene change))
- `scenes/base/coast_life.gd` (path reference (preload/load/scene change))
- `scenes/base/expedition_service.gd` (path reference (preload/load/scene change))
- `scenes/base/far_colonies.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/ocean.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/cockpit_kit.gd`

**What it is:** First-person interiors for aircraft and ground vehicles (Stage 74). Everything is simple boxes in the craft's own model units; the aircraft scales the result like its exterior. The returned node carries metadata: eye       Vector3  where the pilot's head is readout   Label3D  speed / altitude / hull text, filled in by the aircraft bar       Node3D   throttle bar (scale.x is set 0..1) control   Node3D   stick or steering wheel that moves with the input control_kind  "stick" or "wheel"

**Script:** extends `RefCounted`.

**Public functions:** `build()`

**Used by:**

- `scenes/vehicles/aircraft.gd` (path reference (preload/load/scene change))


---

## `scripts/detail_kit.gd`

**What it is:** Stage 111: detailed geometry for the outdoors. A leaf script (no dependencies). Everything a building or structure is dressed with (frames, mullions, sills, roofs, railings, ribs, bands) is collected in a `Batch`, which merges all the boxes and cylinders of one material into a single mesh, so a fully detailed house or tower costs only a handful of draw calls. None of it has collision; the plain solid body underneath stays the physical shape.

**Script:** extends `RefCounted`.

**Public functions:** `mat()`, `lit()`, `pool()`, `set_night()`, `polish()`, `wall_box()`, `window()`, `door_frame()`, `house()`, `hall()`, `lighthouse()`

**Constants:** `GLOW_SCALE`

**Used by:**

- `scenes/base/compound_props.gd` (path reference (preload/load/scene change))
- `scenes/base/lighthouse_base.gd` (path reference (preload/load/scene change))
- `scenes/base/missile.gd` (path reference (preload/load/scene change))
- `scenes/base/missile_silo.gd` (path reference (preload/load/scene change))
- `scenes/base/ocean.gd` (path reference (preload/load/scene change))
- `scenes/base/turret.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/ground_vehicle.gd` (path reference (preload/load/scene change))
- `scripts/aircraft_kit.gd` (path reference (preload/load/scene change))
- `scripts/world_env.gd` (path reference (preload/load/scene change))


---

## `scripts/dialogue_engine.gd`

**What it is:** Evaluates dialogue conditions, applies effects (flags, bond, qubits, points) and fills {placeholders}. State lives in GameManager.npc_flags and npc_bond.

**Script:** extends `RefCounted`.

**Public functions:** `start_node()`, `check()`, `apply()`, `fill()`

**Used by:**

- `scenes/ui/dialogue_panel.gd` (path reference (preload/load/scene change))


---

## `scripts/fx.gd`

**What it is:** Small visual-effect helpers shared by weapons and turrets.

**Script:** extends `RefCounted`.

**Public functions:** `glow_material()`, `tracer()`, `burst()`, `damage_number()`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/comrade.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_assault.gd` (path reference (preload/load/scene change))
- `scenes/base/night_life.gd` (path reference (preload/load/scene change))
- `scenes/base/perimeter_fence.gd` (path reference (preload/load/scene change))
- `scenes/base/turret.gd` (path reference (preload/load/scene change))
- `scenes/enemies/flyer.gd` (path reference (preload/load/scene change))
- `scenes/enemies/mothership.gd` (path reference (preload/load/scene change))
- `scenes/enemies/scout.gd` (path reference (preload/load/scene change))
- `scenes/enemies/soldier.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/aircraft.gd` (path reference (preload/load/scene change))
- `scenes/weapons/energy_rifle.gd` (path reference (preload/load/scene change))
- `scenes/weapons/machete.gd` (path reference (preload/load/scene change))
- `scripts/aircraft_kit.gd` (path reference (preload/load/scene change))
- `scripts/character_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/game_clock.gd`

**What it is:** Stage 90: the game calendar. One game day lasts 240 real seconds (GameManager.DAY_SECONDS), so a second is six game minutes. Slow things (recovery, repairs, deliveries) are shown in hours, days, weeks and months instead of seconds; urgent things (raids, waves) stay in seconds.

**Script:** extends `RefCounted`.

**Public functions:** `span()`, `date_text()`

**Constants:** `DAY_SECONDS`, `MONTHS`, `START_DAY`

**Used by:**

- `data/colony_people.gd` (path reference (preload/load/scene change))
- `scenes/base/barracks_building.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))


---

## `scripts/grenade.gd`

**What it is:** A thrown grenade (Stage 101). "grenade" explodes after a short fuse and hurts everything near it. "emp" freezes every alien in a wide radius for a few seconds and does light damage.

**Script:** extends `RigidBody3D`.

**Constants:** `FUSE`, `FRAG_RADIUS`, `FRAG_DAMAGE`, `EMP_RADIUS`, `EMP_SECONDS`, `EMP_DAMAGE`

**Used by:**

- `scenes/player/player.gd` (path reference (preload/load/scene change))


---

## `scripts/ground_kit.gd`

**What it is:** The plains: a flat green ground with the lake and river beds dug into it (see water_kit.gd). Built as a grid of big cells. A cell with no water is one flat rectangle (long runs of them are merged into one); a cell with water is split four ways again and again, down to about 23 m, and those smallest squares take their corner heights from the bed. Every piece has its own collision, so you can walk down a bank and into the water.

**Script:** extends `RefCounted`.

**Public functions:** `build()`

**Constants:** `RANGE`, `ROOT`, `LEVELS`, `GROUND_SHADER`, `VISIBLE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scripts/hive_state.gd`

**What it is:** Stage 119: the alien hive as a society, saved with the game (GameManager.hive). food       eaten-and-examined food the queen holds pending    food that raiders just carried home and the examiners have not looked at yet delivered  all food ever delivered; rejected  all food the examiners threw out daughters  hives founded by young queens: {id, angle, dist, born (game day), destroyed} A daughter hive is being built on its birth day, growing for the next days and mature after MATURE_DAYS, when it can launch raids of its own.

**Script:** extends `RefCounted`.

**Public functions:** `data()`, `geti()`, `bump()`, `deliver()`, `daughters()`, `state_of()`, `position_of()`, `alive()`, `mature()`, `compass()`

**Constants:** `FOOD_PER_DAUGHTER`, `MAX_DAUGHTERS`, `BUILD_DAYS`, `MATURE_DAYS`

**Used by:**

- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))


---

## `scripts/icons.gd`

**What it is:** The game's own icon set (assets/icons/*.svg, white strokes so they can be tinted).

**Script:** extends `RefCounted`.

**Public functions:** `get_icon()`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/character_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))
- `scenes/ui/weapon_wheel.gd` (path reference (preload/load/scene change))


---

## `scripts/interior_kit.gd`

**What it is:** Lighthouse interior detailing (Stage 106). A leaf script (no dependencies): everything is plain boxes, cylinders and torus strips with no collision, laid over the bare shell so the walls, floors and ceilings read as built rooms: skirting, wainscot band, cornice, pilasters, ceiling beams, light fixtures, vents, pipe runs and floor tiles.

**Script:** extends `RefCounted`.

**Public functions:** `polish_env()`, `mat()`, `box()`, `pipe()`, `ring()`, `fixture()`, `vent()`, `detail_round()`, `detail_rect()`, `detail_wing()`, `solid()`, `blob()`, `table()`, `chair()`, `shelf()`, `bed()`, `lockers()`, `crates()`, `sofa()`, `plant()`, `cot()`, `barrel()`, `tank()`, `monitor()`, `ward_bed_extras()`, `place_setting()`, `serving_extras()`, `rifle()`, `helmet()`, `pew_extras()`, `altar_dress()`, `glass_frame()`, `chandelier()`, `microscope()`, `beaker()`, `valve_wheel()`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scripts/keybinds.gd`

**What it is:** Remappable keys. A leaf script (no dependencies) so anything can preload it. Keys are stored in user://keybinds.cfg; arrow keys, the mouse and Esc stay fixed.

**Script:** extends `RefCounted`.

**Public functions:** `key()`, `alt()`, `matches()`, `held()`, `hit()`, `label()`, `label_alt()`, `pad_button()`, `has_pad()`, `pad_action()`, `pad_label()`, `set_pad()`, `describe()`, `set_key()`, `reset()`, `save()`, `sync_input_map()`

**Constants:** `PATH`, `ACTIONS`, `PAD_DEFAULTS`, `PAD_NAMES`, `MAPPED`

**Used by:**

- `autoload/gamepad.gd` (path reference (preload/load/scene change))
- `autoload/quality.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))
- `scenes/base/missile.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scenes/base/turret.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/interior_player.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/player/player.gd` (path reference (preload/load/scene change))
- `scenes/ui/combat_feedback.gd` (path reference (preload/load/scene change))
- `scenes/ui/controls_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))
- `scenes/ui/minimap.gd` (path reference (preload/load/scene change))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))
- `scenes/ui/vehicle_hud.gd` (path reference (preload/load/scene change))
- `scenes/ui/weapon_wheel.gd` (path reference (preload/load/scene change))
- `scenes/ui/wrist_map.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/aircraft.gd` (path reference (preload/load/scene change))


---

## `scripts/landscape_kit.gd`

**What it is:** The far landscape, everything past the colonies' own neighbourhood: a ring of snow-capped mountains on the horizon, rolling hills, lakes, glowing crystal fields, floating islands and a ringed planet with a moon hanging in the sky. Each kind is one batched mesh (or a handful of instances), so it costs a few draw calls. Mountains, hills, crystals and islands are solid (you stop on them, aircraft crash into them); lakes and the sky bodies are not.  Placement keeps clear of the colonies and of every trade road, so lorries never drive through a hill. The mountains, planet and moon ignore fog (they are too far for it) and are tinted by the time of day instead.

**Script:** extends `Node3D`.

**Constants:** `MOUNTAIN_RING`, `SKY_DISTANCE`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scripts/level_builder.gd`

**What it is:** Helpers for building simple levels in code.

**Script:** extends `RefCounted`.

**Public functions:** `build_environment()`, `build_ground()`, `add_box()`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scripts/loan_system.gd`

**What it is:** Loans between colonies, and between the player and the colonies. State lives in GameManager (loans, loan_requests, loan_news, next_loan_id) so it is saved. A loan: {id, lender, borrower, principal, rate, due, late}. lender and borrower are a colony id or "player". `due` counts missions (won or lost) until repayment. Repayment = principal x (1 + rate). A fallen colony cannot repay: the lender loses it.

**Script:** extends `RefCounted`.

**Public functions:** `owed()`, `name_of()`, `borrow_limit()`, `total_debt()`, `total_lent()`, `standing_colonies()`, `fund_request()`, `borrow()`, `repay()`, `tick()`, `clean_loans()`, `clean_requests()`

**Constants:** `PLAYER`, `MAX_COLONY_LOANS`, `MAX_REQUESTS`, `REQUEST_LIFETIME`, `BORROW_RATE`, `BORROW_TERM`, `LATE_RATE`, `LATE_TERM`, `LATE_PENALTY_POINTS`, `NEWS_LIMIT`

**Notes:** Pure logic; the data lives in GameManager so it saves. `tick()` is called by GameManager after every mission. GameManager loads this script with `load()` (not `preload`) because this file refers back to the GameManager autoload.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/loans.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))


---

## `scripts/mission_site.gd`

**What it is:** Where each mission is played in the grounds. Every mission has a fixed site out in the world, 600 m to 2.5 km from the lighthouse, always clear of the colonies. The last mission (the Mothership) is fought at the alien hive.

**Script:** extends `RefCounted`.

**Public functions:** `position_of()`, `all_positions()`

**Constants:** `GOLDEN_ANGLE`, `MIN_FROM_COLONY`

**Used by:**

- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/model_kit.gd`

**What it is:** Helpers to load and place Quaternius models fitted to a height or width, and to merge them per material.

**Script:** extends `RefCounted`, class name `ModelKit`.

**Public functions:** `group()`, `load_model()`, `place_height()`, `place_width()`, `place_tile()`, `finish()`, `finish_each()`

**Constants:** `ROOT`

**Used by:** nothing found in code (entry point, attached in the editor, or unused).


---

## `scripts/nature_kit.gd`

**What it is:** Scatters plants and rocks from the nature pack, coloured by biome, merged per kind so the whole field costs a handful of draw calls.

**Script:** extends `RefCounted`, class name `NatureKit`.

**Public functions:** `scatter()`

**Constants:** `MODELS`, `KINDS`

**Used by:**

- `scenes/missions/mission_level.gd` (class name `NatureKit`)
- `scripts/model_kit.gd` (class name `NatureKit`)
- `scripts/vegetation_kit.gd` (class name `NatureKit`)


---

## `scripts/npc_nav.gd`

**What it is:** Stage 86: walking help for the people in the grounds. Keeps the obstacles (buildings), shelters and points of interest of the compound (world metres, x and z), and finds paths around the obstacles with a small grid A* followed by string pulling. People have no physics bodies; the obstacles only keep their routes out of buildings.

**Script:** extends `RefCounted`.

**Public functions:** `reset()`, `add_box()`, `add_circle()`, `add_shelter()`, `add_poi()`, `raid_on()`, `nearest_shelter()`, `blocked()`, `clear_line()`, `find_path()`

**Constants:** `CELL`, `PAD`, `MAX_NODES`, `MAX_STEPS`, `MARGIN`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/interior/interior_npc.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))


---

## `scripts/phys_kit.gd`

**What it is:** Shared physics helpers (Stage 93): blast shoves, tumbling debris and health drops. Not a global class: use `const PhysKit := preload("res://scripts/phys_kit.gd")`.

**Script:** extends `RefCounted`.

**Public functions:** `blast()`, `nudge()`, `debris()`, `maybe_drop()`, `death()`

**Constants:** `MAX_DEBRIS`, `WORLD_MASK`

**Used by:**

- `scenes/base/missile.gd` (path reference (preload/load/scene change))
- `scenes/enemies/flyer.gd` (path reference (preload/load/scene change))
- `scenes/enemies/scout.gd` (path reference (preload/load/scene change))
- `scenes/enemies/soldier.gd` (path reference (preload/load/scene change))
- `scenes/missions/hive_nest.gd` (path reference (preload/load/scene change))
- `scenes/missions/relay_generator.gd` (path reference (preload/load/scene change))
- `scenes/weapons/energy_rifle.gd` (path reference (preload/load/scene change))
- `scripts/grenade.gd` (path reference (preload/load/scene change))


---

## `scripts/prop_batch.gd`

**What it is:** Stage 84: collects boxes, cylinders and spheres per material and turns each material into ONE mesh, so a whole landmark or a road's worth of lamps costs a handful of draw calls. Keys starting with "glow" are bright (emissive). Colours are registered with colour().

**Script:** extends `RefCounted`.

**Public functions:** `colour()`, `box()`, `box_xf()`, `cyl()`, `sphere()`, `flush()`

**Used by:**

- `scenes/base/coast.gd` (path reference (preload/load/scene change))
- `scenes/base/coast_life.gd` (path reference (preload/load/scene change))
- `scenes/base/colony_landmarks.gd` (path reference (preload/load/scene change))
- `scenes/base/ocean.gd` (path reference (preload/load/scene change))
- `scenes/base/road_furniture.gd` (path reference (preload/load/scene change))


---

## `scripts/relief_kit.gd`

**What it is:** Stage 122: rolling ground. The plains were a flat slab with cone hills stuck on top. This adds wide, gentle swells of ground (40 to 70 smooth bells, up to 42 m high and 350 to 1300 m wide, slopes of 2 to 5 degrees) so the land rolls. The height of the land is the SUM of the bells (`height_at`), so overlapping swells blend, and every block of mesh is cut from that same function, so nothing floats or sinks.  The swells are solid (stop on them, aircraft crash into them). They keep clear of: the compound (nothing within 2.3 km of the lighthouse plus the swell's own radius), every colony, mission site and the hive (1.3 km plus radius), every road and the straight lines from the lighthouse to the colonies (350 m plus radius), the sea and the south bay. Lakes, rivers, satellite nests, daughter hives and expedition sites in turn keep clear of the swells (`blocked`).

**Script:** extends `Node3D`.

**Public functions:** `bells()`, `height_at()`, `blocked()`

**Constants:** `COUNT`, `CELL`, `BLOCK`, `VIEW`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/expedition_service.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/save_vault.gd`

**What it is:** Save-file vault (Stage 98). Saves, the user list and the password hashes are written encrypted (AES-256 with an integrity check), so editing them in a text editor does nothing: a changed or broken file simply fails to open and the game falls back to the last good copy (.bak). Old plain-text files are still read once and are encrypted the next time the game saves.  Honest limit: the key lives inside the game, so this stops casual editing and copying of values (qubits, rank, items) but not someone who takes the game apart. Real protection against cheating would need a server that owns the save. Cloud backup already sends the save over https.

**Script:** extends `RefCounted`.

**Public functions:** `read_text()`, `write_text()`, `load_config()`, `save_config()`

**Constants:** `MAGIC`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/title/account_panel.gd` (path reference (preload/load/scene change))
- `scripts/accounts.gd` (path reference (preload/load/scene change))
- `scripts/cloud_backup.gd` (path reference (preload/load/scene change))


---

## `scripts/station_layout.gd`

**What it is:** Stage 83b: where the compound's bus station and troop bay stand (world metres, north of the lighthouse inside the fence, in plain view of the motor pool). Shared by the coach, the troop dispatch and the props builder.

**Script:** extends `RefCounted`.

**Constants:** `STATION`, `COACH_BAY`, `BARRACKS`, `TROOP_BAY`

**Used by:**

- `scenes/base/barracks_building.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))
- `scenes/base/compound_props.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))


---

## `scripts/synth.gd`

**What it is:** Builds sound effects from maths, so the game needs no audio files. Every recipe takes a random generator, so each call gives a slightly different variant.

**Script:** extends `RefCounted`, class name `Synth`.

**Public functions:** `to_wav()`, `make()`

**Constants:** `RATE`

**Used by:**

- `autoload/music.gd` (class name `Synth`)
- `autoload/sfx.gd` (class name `Synth`)


---

## `scripts/trade_sim.gd`

**What it is:** The colonies' trade, as a pure function of the clock: ten convoys (tankers, cargo trucks, flatbed haulers) load, drive their route, unload and return with another cargo. Gives each convoy's position/status/cargo and a price multiplier per colony and good.

**Script:** extends `RefCounted`.

**Public functions:** `clock()`, `place_name()`, `place_pos()`, `stop_pos()`, `route()`, `route_length()`, `period()`, `state()`, `line()`, `price_mod()`, `terrain_height()`, `road_lateral()`, `road_distance()`, `surface_height()`

**Constants:** `DEPOT_POS`, `DEPOT_HALF`, `DEPOT_ID`, `DEPOT_NAME`, `GATE_POS`, `STOP_DISTANCE`, `DWELL`, `ROAD_Y`, `MOUND_MARGIN`, `ROAD_HALF`, `ROAD_SHOULDER`, `FENCE_CENTRE`, `DEPOT_WAYPOINTS`, `AVOID_RADIUS`, `CONVOYS`, `GAP`, `LANE`, `CELL`

**Notes:** Add a convoy by appending to CONVOYS (colony ids from data/colony_data.gd, or 'lighthouse' for the depot). GameManager.buy_price/sell_price apply price_mod to raw goods.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `data/colony_people.gd` (path reference (preload/load/scene change))
- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))
- `scenes/base/colony_watch.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scenes/base/world_events.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/ground_vehicle.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/road_bus.gd` (path reference (preload/load/scene change))
- `scripts/animal_kit.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))
- `scripts/vegetation_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/vegetation_kit.gd`

**What it is:** Life for the world outside the fence: forests, bushes, grass and rocks over the plains, and plants on each colony's mound that suit its biome (dry scrub on the desert rises, pines on the mountains, rocks and scrub on the rocky hills, lush grass round the shores).  Everything is drawn with MultiMesh, one per kind per 200 m cell, so a whole forest costs a few draw calls and far cells switch off by distance. Plants keep clear of the fence, the runway, the roads and the colony platforms. Built once by base_defence.gd.

**Script:** extends `RefCounted`.

**Public functions:** `ensure_wind()`, `set_wind()`, `build()`

**Constants:** `CELL`, `PLAIN_RADIUS`, `SWAY_AMP`, `SWAY_CODE`, `KINDS`, `COLONY_BIOME`, `MOUND_DENSITY`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coast_life.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scripts/weather_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/water_kit.gd`

**What it is:** Lakes and rivers: where the water is, how deep the bed is, and what the water does to whoever is in it. landscape_kit.gd registers the shapes while it builds the water meshes; ground_kit.gd digs the beds into the ground from the same shapes; the player, the cars and the vegetation ask here. Rivers are missing where a road crosses them (the road is a causeway over a ford).  The land is at y = 0 and the water surface a little below it, so water only shows where the bed has been dug lower than SURFACE. A river's bed is a parabola across its width; a lake's is a bowl that deepens toward the middle.

**Script:** extends `RefCounted`.

**Public functions:** `clear()`, `add_bridge()`, `deck_height()`, `on_span()`, `add_lake()`, `add_river()`, `depth_at()`, `water_depth()`, `in_water()`, `car_factor()`, `touches()`

**Constants:** `SURFACE`, `MAX_FORD`, `SWIM_DEPTH`, `CHUNK`

**Used by:**

- `scenes/base/alien_ecology.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/expedition_service.gd` (path reference (preload/load/scene change))
- `scenes/base/ground_detail.gd` (path reference (preload/load/scene change))
- `scenes/base/hive_mind.gd` (path reference (preload/load/scene change))
- `scenes/base/road_furniture.gd` (path reference (preload/load/scene change))
- `scenes/base/road_kit.gd` (path reference (preload/load/scene change))
- `scenes/player/player.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/ground_vehicle.gd` (path reference (preload/load/scene change))
- `scripts/ground_kit.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/vegetation_kit.gd` (path reference (preload/load/scene change))


---

## `scripts/weather_kit.gd`

**What it is:** Drifting clouds and the odd rain shower over the lighthouse grounds and the wide world.  Clouds: one MultiMesh of flat blobs laid out as a repeating pattern, 5 x 5 tiles of TILE metres, that follows the camera and drifts with the wind, so the sky never runs out. Rain: a particle box that follows the camera; the world fog thickens while it falls. Built by base_defence.gd.

**Script:** extends `Node3D`.

**Constants:** `TILE`, `CLOUD_HEIGHT`, `WIND`, `CLOUD_SHADER`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/compound_life.gd` (path reference (preload/load/scene change))
- `scenes/base/radio_chatter.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scenes/base/wind_prop.gd` (path reference (preload/load/scene change))
- `scenes/interior/interior_npc.gd` (path reference (preload/load/scene change))
- `scenes/vehicles/aircraft.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))


---

## `scripts/world_env.gd`

**What it is:** Sky, sun, fog and ambient light driven by one time-of-day value (0..1, 0.5 = noon). Night is darker AND shortens vision through denser fog. Set `cycle_speed` > 0 for a slow day/night cycle (the hub); missions keep a fixed time.

**Script:** extends `Node3D`, class name `WorldEnv`.

**Public functions:** `setup()`, `is_night()`, `night_amount()`

**Constants:** `DAY_TOP`, `DAY_HORIZON`, `NIGHT_TOP`, `NIGHT_HORIZON`, `DUSK_TOP`, `DUSK_HORIZON`

**Used by:**

- `scenes/base/base_defence.gd` (class name `WorldEnv`)
- `scenes/base/night_life.gd` (class name `WorldEnv`)
- `scenes/base/telescope_view.gd` (class name `WorldEnv`)
- `scenes/colonies/colony_town.gd` (class name `WorldEnv`)
- `scenes/interior/lighthouse_interior.gd` (class name `WorldEnv`)
- `scenes/missions/mission_level.gd` (class name `WorldEnv`)
- `scripts/weather_kit.gd` (class name `WorldEnv`)


---

## `scripts/world_scale.gd`

**What it is:** How much bigger the lighthouse compound is than the first version. The lighthouse, the grounds (hangar, runway, tower, starport, motor pool, depot), the fence and every position that refers to them are multiplied by this. People, vehicles and aircraft keep their own sizes.

**Script:** extends `RefCounted`.

**Constants:** `S`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/grounds_kit.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))

