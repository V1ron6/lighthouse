# Data tables

Folder: `data`

Back to [index](README.md).


---

## `data/colony_data.gd`

**What it is:** The fourteen NPC colonies (ten at first, four more added in Stage 94). Trade partners for the Market. A fallen colony pays less when you sell and charges less when you buy.

**Script:** extends `RefCounted`.

**Public functions:** `colony_name()`, `ids()`, `platform_top()`, `mound_radius()`, `mound_profile()`, `mound_height()`

**Constants:** `COLONIES`, `EXT_SCALE`, `PLATFORM_R`, `PLATFORM_THICK`, `ELEVATION`, `GRADE`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `data/colony_people.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/coach_service.gd` (path reference (preload/load/scene change))
- `scenes/base/colony_landmarks.gd` (path reference (preload/load/scene change))
- `scenes/base/colony_watch.gd` (path reference (preload/load/scene change))
- `scenes/base/dispatch_service.gd` (path reference (preload/load/scene change))
- `scenes/base/far_colonies.gd` (path reference (preload/load/scene change))
- `scenes/base/grounds_kit.gd` (path reference (preload/load/scene change))
- `scenes/base/ocean.gd` (path reference (preload/load/scene change))
- `scenes/base/raid_director.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/interior_npc.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/character_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/loans.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))
- `scenes/ui/room_panel.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))
- `scripts/landscape_kit.gd` (path reference (preload/load/scene change))
- `scripts/loan_system.gd` (path reference (preload/load/scene change))
- `scripts/mission_site.gd` (path reference (preload/load/scene change))
- `scripts/relief_kit.gd` (path reference (preload/load/scene change))
- `scripts/trade_sim.gd` (path reference (preload/load/scene change))
- `scripts/vegetation_kit.gd` (path reference (preload/load/scene change))


---

## `data/colony_people.gd`

**What it is:** The people of the ten colonies: per-colony profile (tint, specialty, mayor, place), the list of locals for a town, and their dialogue built on the fly (live convoy and price talk).

**Script:** extends `RefCounted`.

**Public functions:** `profile()`, `locals_for()`, `person()`

**Constants:** `PROFILES`, `FEMALE`, `MALE`, `HAIRS`, `GOODS`

**Notes:** Ids look like col:<colony>:<kind><n>. dialogue_data.get_person routes them here. Option effect action:trade opens the Market.

**Used by:**

- `data/dialogue_data.gd` (path reference (preload/load/scene change))
- `scenes/base/far_colonies.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))


---

## `data/crew_talk.gd`

**What it is:** Stage 86: what the ground crew (ids "gr_<role>") say when you press E on them. One shared script per role; the speaker's own name and what they are doing right now are set by the scene just before the talk opens. Options are filtered by the dialogue engine's conditions (base_low, core_low, fallen, raid, storm, bond>=N...), so the same question gets a different answer depending on what is happening. Bond opens up their story and a small gift.

**Script:** extends `RefCounted`.

**Public functions:** `person()`, `doing_text()`

**Constants:** `ROLES`

**Used by:**

- `data/dialogue_data.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))


---

## `data/dialogue_data.gd`

**What it is:** Everyone you can talk to and what they say: per-person branching trees with conditions and effects.

**Script:** extends `RefCounted`.

**Public functions:** `get_person()`, `ids()`, `people()`

**Notes:** Add a person: a new entry in people() (floor, ring, angle, arc, colour, scale, variant, start, nodes). Condition and effect syntax is at the top of the file.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/dialogue_panel.gd` (path reference (preload/load/scene change))
- `scripts/dialogue_engine.gd` (path reference (preload/load/scene change))


---

## `data/environment_data.gd`

**What it is:** Biome looks and the fixed time of day for each mission. Time is 0..1 (0.5 = noon, 0 = midnight).

**Script:** extends `RefCounted`, class name `EnvironmentData`.

**Public functions:** `for_mission()`

**Constants:** `BIOMES`, `MISSIONS`

**Notes:** Biomes: meadow, badlands, alien, frost. `for_mission(id)` returns [biome, time].

**Used by:**

- `scenes/missions/mission_level.gd` (class name `EnvironmentData`)
- `scripts/nature_kit.gd` (class name `EnvironmentData`)
- `scripts/vegetation_kit.gd` (class name `EnvironmentData`)


---

## `data/item_data.gd`

**What it is:** Every item in the game (weapons, defences, crew, vehicles, raw goods) with its type, the rank needed to use it (`min_rank`, an index into GameManager.RANK_NAMES) and its base price in qubits. Helper functions look items up.

**Script:** extends `RefCounted`.

**Public functions:** `base_price()`, `is_raw()`, `exists()`, `get_item()`, `item_name()`, `min_rank()`, `ids_of_type()`

**Constants:** `ITEMS`, `TYPE_ORDER`

**Notes:** Add a new item here first; the Market and Armoury list items from this table automatically. Weapons also need an entry in weapon_data.gd; vehicles need a spec in scenes/vehicles/aircraft.gd.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `data/colony_people.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/character_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))
- `scripts/trade_sim.gd` (path reference (preload/load/scene change))


---

## `data/mission_data.gd`

**What it is:** Mission definitions: 20 main missions, the 10-mission "Hallucination" arc (Stage 99) and daily contracts that are generated fresh every game day (see make_contracts). type             "eliminate" (kill `goal` aliens), "survive" (last `goal` seconds), "hunt" (kill `goal` of `target`), "boss" (kill the Queen) goal             kills, seconds, or number of the target type target           alien type to hunt (hunt missions only) mix              spawn weights: scout, soldier, flyer, heavy risk             1 to 3, shown to the player. Higher risk pays more. min_rank         rank index needed (0 = Recruit) attack_chance    chance (0 to 1) that the base is attacked during the mission attack_after     seconds into the mission when the attack hits (plus or minus 5) attack_strength  number of attackers in the base attack New in Stage 99 (all optional): type "rescue"    free `goal` stranded survivors (walk up to their pods) type "retrieve"  collect `goal` cargo crates lying around the site type "nest"      destroy `goal` hive nests; they keep spawning aliens until they fall type "defend"    keep the relay generator alive for `goal` seconds requires         ids of missions that must be won first time_limit       seconds inside the site before the mission is lost par              seconds for the "swift" bonus (0 or missing: no swift bonus) mods             modifiers always on for this mission (see MODS)

**Script:** extends `RefCounted`.

**Public functions:** `all()`, `get_mission()`, `is_contract()`, `site_index()`, `lock_reason()`, `par_time()`, `objective_text()`, `make_contracts()`

**Constants:** `MISSIONS`, `MODS`, `NAMES_A`, `NAMES_B`

**Notes:** To add a mission: add an entry here and an entry for its id in data/environment_data.gd (biome and time of day).

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/base/mission_runner.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_select.gd` (path reference (preload/load/scene change))
- `scripts/mission_site.gd` (path reference (preload/load/scene change))


---

## `data/ribbon_data.gd`

**What it is:** Service ribbons (Stage 94). Each is earned when a counted stat reaches `need`, and pays qubits. Stats are counted by GameManager.bump_stat: kills, kills_<type>, missions, retaken, rescues, recovered (soldiers healed in the ward).

**Script:** extends `RefCounted`.

**Public functions:** `count()`

**Constants:** `RIBBONS`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/ui/stats_panel.gd` (path reference (preload/load/scene change))


---

## `data/story_data.gd`

**What it is:** All story text: the first-launch intro, radio transmissions and the two endings. Radio messages play once, when their trigger fires (see GameManager).

**Script:** extends `RefCounted`.

**Constants:** `INTRO_PAGES`, `RADIO`, `FINAL_PAGES`, `ARC_EPILOGUE`, `ENDINGS`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))


---

## `data/weapon_data.gd`

**What it is:** Firing stats for the ranged weapons. The machete is separate (scenes/weapons/machete.gd). `pellets` shots per trigger pull, `spread` in radians, `splash` radius of an area blast, `chain` extra enemies an arc jumps to. All numbers are placeholders to tune.

**Script:** extends `RefCounted`.

**Public functions:** `stats()`

**Constants:** `ORDER`, `MELEE`, `BLURBS`, `STATS`

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))
- `scenes/player/player.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/character_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/room_panel.gd` (path reference (preload/load/scene change))
- `scenes/weapons/energy_rifle.gd` (path reference (preload/load/scene change))
- `scenes/weapons/machete.gd` (path reference (preload/load/scene change))

