# Autoloads (global singletons)

Folder: `autoload`

Back to [index](README.md).


---

## `autoload/audio_mix.gd`

**What it is:** Audio buses and volume settings (autoload: AudioMix). Creates the Music, Sfx and Voice buses at start-up, applies saved volumes and saves changes to user://audio.cfg.

**Script:** extends `Node`, **autoload** as `AudioMix`.

**Public functions:** `set_volume()`, `set_subtitles()`, `save()`

**Constants:** `PATH`, `BUSES`

**Used by:**

- `autoload/radio_voice.gd` (autoload `AudioMix`)
- `project.godot` (project setting (autoload or main scene))
- `scenes/story/story_screen.gd` (autoload `AudioMix`)
- `scenes/ui/audio_panel.gd` (autoload `AudioMix`)
- `scenes/ui/game_hud.gd` (autoload `AudioMix`)


---

## `autoload/event_bus.gd`

**What it is:** Global signal hub (autoload: EventBus). Scenes emit and listen here so they never depend on each other directly.

**Script:** extends `Node`, **autoload** as `EventBus`.

**Signals:** `qubits_changed(new_amount: int)`, `item_purchased(item_id: String, price: int)`, `item_sold(item_id: String, price: int)`, `points_changed(new_points: int)`, `rank_changed(new_index: int, old_index: int)`, `base_health_changed(current: int, maximum: int)`, `core_integrity_changed(current: int, maximum: int)`, `core_destroyed`, `base_attacked(strength: int)`, `hive_pulse(strength: int)`, `raid_launched(target: String, count: int, seconds: int, at_colony: bool)`, `raid_arrived(target: String, at_colony: bool)`, `base_attack_resolved(choice: String)`, `enemy_killed(enemy_type: String)`, `hit_landed`, `wave_started(wave: int)`, `wave_cleared(wave: int)`, `mission_started(mission_id: String)`, `mission_completed(mission_id: String, success: bool)`, `mission_abandoned(mission_id: String)`, `colony_fell(colony_id: String)`, `colony_retaken(colony_id: String)`, `survivor_rescued(survivor_name: String)`, `radio_message(message_id: String)`, `radio_spoken(title: String, text: String)`

**Notes:** To add an event: declare the signal here, `emit` it where it happens, `connect` where it matters. See docs/reference/events.md for who uses each.

**Used by:**

- `autoload/game_manager.gd` (autoload `EventBus`)
- `autoload/music.gd` (autoload `EventBus`)
- `autoload/radio_voice.gd` (autoload `EventBus`)
- `autoload/sfx.gd` (autoload `EventBus`)
- `project.godot` (project setting (autoload or main scene))
- `scenes/base/alien_nest.gd` (autoload `EventBus`)
- `scenes/base/base_defence.gd` (autoload `EventBus`)
- `scenes/base/coach_service.gd` (autoload `EventBus`)
- `scenes/base/colony_landmarks.gd` (autoload `EventBus`)
- `scenes/base/compound_life.gd` (autoload `EventBus`)
- `scenes/base/dispatch_service.gd` (autoload `EventBus`)
- `scenes/base/mission_runner.gd` (autoload `EventBus`)
- `scenes/base/radio_chatter.gd` (autoload `EventBus`)
- `scenes/base/raid_director.gd` (autoload `EventBus`)
- `scenes/base/turret.gd` (autoload `EventBus`)
- `scenes/base/wave_manager.gd` (autoload `EventBus`)
- `scenes/base/world_events.gd` (autoload `EventBus`)
- `scenes/enemies/flyer.gd` (autoload `EventBus`)
- `scenes/enemies/mothership.gd` (autoload `EventBus`)
- `scenes/enemies/scout.gd` (autoload `EventBus`)
- `scenes/enemies/soldier.gd` (autoload `EventBus`)
- `scenes/interior/interior_npc.gd` (autoload `EventBus`)
- `scenes/interior/lighthouse_interior.gd` (autoload `EventBus`)
- `scenes/levels/main.gd` (autoload `EventBus`)
- `scenes/levels/test_arena.gd` (autoload `EventBus`)
- `scenes/missions/mission_level.gd` (autoload `EventBus`)
- `scenes/missions/mission_select.gd` (autoload `EventBus`)
- `scenes/ui/combat_feedback.gd` (autoload `EventBus`)
- `scenes/ui/crosshair.gd` (autoload `EventBus`)
- `scenes/ui/game_hud.gd` (autoload `EventBus`)
- `scenes/ui/loans.gd` (autoload `EventBus`)
- `scenes/vehicles/aircraft.gd` (autoload `EventBus`)
- `scenes/vehicles/ground_vehicle.gd` (autoload `EventBus`)
- `scenes/weapons/energy_rifle.gd` (autoload `EventBus`)
- `scenes/weapons/machete.gd` (autoload `EventBus`)


---

## `autoload/game_manager.gd`

**What it is:** Central game state (autoload: GameManager). Tracks qubits, points and rank, base health, mission state and inventory. Other scenes read from here and listen to EventBus for changes.

**Script:** extends `Node`, **autoload** as `GameManager`.

**Public functions:** `retake_after()`, `has_research()`, `tower_level()`, `towers_built()`, `can_build_tower()`, `build_tower()`, `tower_upgrade_cost()`, `upgrade_tower()`, `gadget_count()`, `use_gadget()`, `add_gadget()`, `weapon_level()`, `tune_cost()`, `tune_weapon()`, `sleep_until_morning()`, `is_night()`, `new_game()`, `missile_unlocked()`, `missile_ready()`, `missile_status()`, `use_missile()`, `bump_stat()`, `add_qubits()`, `spend_qubits()`, `add_points()`, `remove_points()`, `get_rank_name()`, `points_to_next_rank()`, `rank_progress()`, `can_use()`, `usable_turrets()`, `usable_comrades()`, `garrisoned_total()`, `garrison_ready()`, `garrison_add()`, `garrison_arrived()`, `admit_wounded()`, `soldier_killed()`, `take_recovered()`, `garrison_remove()`, `max_comrades()`, `max_turrets()`, `damage_base()`, `repair_base()`, `repair_core()`, `reset_base()`, `core_off()`, `core_text()`, `damage_core()`, `trigger_base_attack()`, `preview_unattended_attack()`, `resolve_unattended_attack()`, `occupant_count()`, `fleet_rows()`, `repair_cost()`, `repair_all()`, `start_mission()`, `end_mission()`, `abandon_mission()`, `current_price()`, `roll_prices()`, `buy_price()`, `sell_price()`, `buy_item()`, `sell_item()`, `set_trade_order()`, `run_trade_cycle()`, `has_item()`, `add_item()`, `equipped_weapons()`, `is_equipped()`, `toggle_equipped()`, `remove_item()`, `mark_colony_fallen()`, `mark_colony_retaken()`, `is_mission_done()`, `refresh_contracts()`, `broadcast()`, `add_radio_entry()`, `open_story()`, `finish_story()`, `can_make_final_choice()`, `choose_ending()`, `has_save()`, `display_name()`, `clean_name()`, `save_path()`, `login()`, `delete_user()`, `slot_path()`, `slot_info()`, `has_slot()`, `save_game()`, `save_to_slot()`, `load_game()`

**Constants:** `LOAN_SCRIPT`, `STORY_SCENE`, `SAVE_PATH`, `PROFILE_PATH`, `NAME_MAX`, `STARTING_QUBITS`, `MAX_BASE_HEALTH`, `MAX_CORE_INTEGRITY`, `RANK_NAMES`, `RANK_THRESHOLDS`, `DEFENDED_PER_TURRET`, `DEFENDED_PER_COMRADE`, `BASE_COMRADE_SLOTS`, `DAMAGE_PER_LEAKED`, `BASE_TURRET_SLOTS`, `SELL_SHARE`, `FALLEN_SELL_FACTOR`, `FALLEN_BUY_FACTOR`, `MAX_TRADE_ORDERS`, `PRICE_SWING`, `FALL_CHANCE_WIN`, `FALL_CHANCE_LOSS`, `MAX_FALLEN`, `RETAKE_AFTER` ...

**Notes:** Biggest file. Sections in order: new game, qubits, points and rank, base health, repairs, missions, market (prices, trading, automated trade orders), inventory, colonies (fall and retake), radio and story, save/load (JSON at user://lighthouse_save.json). Anything that must persist is added in BOTH `save_game()` and `load_game()` (and reset in `new_game()`).

**Used by:**

- `data/colony_people.gd` (autoload `GameManager`)
- `data/item_data.gd` (autoload `GameManager`)
- `data/mission_data.gd` (autoload `GameManager`)
- `data/ribbon_data.gd` (autoload `GameManager`)
- `project.godot` (project setting (autoload or main scene))
- `scenes/base/alien_ecology.gd` (autoload `GameManager`)
- `scenes/base/alien_nest.gd` (autoload `GameManager`)
- `scenes/base/barracks_building.gd` (autoload `GameManager`)
- `scenes/base/base_defence.gd` (autoload `GameManager`)
- `scenes/base/coach_service.gd` (autoload `GameManager`)
- `scenes/base/colony_watch.gd` (autoload `GameManager`)
- `scenes/base/compound_life.gd` (autoload `GameManager`)
- `scenes/base/comrade.gd` (autoload `GameManager`)
- `scenes/base/dispatch_service.gd` (autoload `GameManager`)
- `scenes/base/expedition_service.gd` (autoload `GameManager`)
- `scenes/base/grounds_kit.gd` (autoload `GameManager`)
- `scenes/base/hive_assault.gd` (autoload `GameManager`)
- `scenes/base/hive_mind.gd` (autoload `GameManager`)
- `scenes/base/lighthouse_base.gd` (autoload `GameManager`)
- `scenes/base/missile_silo.gd` (autoload `GameManager`)
- `scenes/base/mission_runner.gd` (autoload `GameManager`)
- `scenes/base/perimeter_fence.gd` (autoload `GameManager`)
- `scenes/base/raid_director.gd` (autoload `GameManager`)
- `scenes/base/telescope_view.gd` (autoload `GameManager`)
- `scenes/base/turret.gd` (autoload `GameManager`)
- `scenes/base/world_events.gd` (autoload `GameManager`)
- `scenes/colonies/colony_town.gd` (autoload `GameManager`)
- `scenes/enemies/soldier.gd` (autoload `GameManager`)
- `scenes/interior/interior_npc.gd` (autoload `GameManager`)
- `scenes/interior/lighthouse_interior.gd` (autoload `GameManager`)
- `scenes/levels/main.gd` (autoload `GameManager`)
- `scenes/levels/test_arena.gd` (autoload `GameManager`)
- `scenes/missions/mission_level.gd` (autoload `GameManager`)
- `scenes/missions/mission_select.gd` (autoload `GameManager`)
- `scenes/player/player.gd` (autoload `GameManager`)
- `scenes/story/story_screen.gd` (autoload `GameManager`)
- `scenes/title/account_panel.gd` (autoload `GameManager`)
- `scenes/title/login_panel.gd` (autoload `GameManager`)
- `scenes/title/title_screen.gd` (autoload `GameManager`)
- `scenes/ui/armoury.gd` (autoload `GameManager`)
- `scenes/ui/audio_panel.gd` (autoload `GameManager`)
- `scenes/ui/character_panel.gd` (autoload `GameManager`)
- `scenes/ui/combat_feedback.gd` (autoload `GameManager`)
- `scenes/ui/dialogue_panel.gd` (autoload `GameManager`)
- `scenes/ui/game_hud.gd` (autoload `GameManager`)
- `scenes/ui/loans.gd` (autoload `GameManager`)
- `scenes/ui/market.gd` (autoload `GameManager`)
- `scenes/ui/menu_kit.gd` (autoload `GameManager`)
- `scenes/ui/pause_menu.gd` (autoload `GameManager`)
- `scenes/ui/room_panel.gd` (autoload `GameManager`)
- `scenes/ui/save_slots_panel.gd` (autoload `GameManager`)
- `scenes/ui/stats_panel.gd` (autoload `GameManager`)
- `scenes/vehicles/aircraft.gd` (autoload `GameManager`)
- `scenes/weapons/energy_rifle.gd` (autoload `GameManager`)
- `scripts/cloud_backup.gd` (autoload `GameManager`)
- `scripts/dialogue_engine.gd` (autoload `GameManager`)
- `scripts/game_clock.gd` (autoload `GameManager`)
- `scripts/hive_state.gd` (autoload `GameManager`)
- `scripts/loan_system.gd` (autoload `GameManager`)
- `scripts/trade_sim.gd` (autoload `GameManager`)
- `scripts/world_env.gd` (autoload `GameManager`)


---

## `autoload/gamepad.gd`

**What it is:** Gamepad support (replaces the old on-screen touch controls; the game is PC only).  It has the same shape the touch controls had, so the player, aircraft and cars read it as their `touch`: left stick = move (and fly: roll and pitch, or drive), right stick = look (and the aircraft throttle), right trigger = fire, left trigger = zoom in. Every button is remappable on the controls screen (Keybinds): a press is turned into a press of whatever key that action is bound to, so all the existing key code just works.

**Script:** extends `Node`, **autoload** as `Gamepad`.

**Public functions:** `consume_look()`

**Constants:** `DEADZONE`, `LOOK_SPEED`

**Used by:**

- `project.godot` (project setting (autoload or main scene))
- `scenes/ui/controls_panel.gd` (autoload `Gamepad`)


---

## `autoload/music.gd`

**What it is:** Dynamic orchestral-style music (autoload: Music), synthesised in code on a background thread. Four layers loop in sync; combat intensity fades them in and out: strings pad (always) -> tremolo strings (alert) -> war drums (fight) -> brass (heavy fight) Intensity rises with kills and attacks and drifts back down on its own.

**Script:** extends `Node`, **autoload** as `Music`.

**Public functions:** `bump()`, `set_floor()`

**Constants:** `RATE`, `LOOP`, `ROOTS`, `CHORDS`, `THRESHOLDS`, `LAYER_DB`

**Notes:** Music is synthesised on a thread at start-up, so it starts about a second after launch. Intensity rises with kills, hits, waves and base attacks and falls on its own; `Music.set_floor(x)` sets the calm level for a scene.

**Used by:**

- `project.godot` (project setting (autoload or main scene))
- `scenes/base/base_defence.gd` (autoload `Music`)
- `scenes/colonies/colony_town.gd` (autoload `Music`)
- `scenes/enemies/mothership.gd` (autoload `Music`)
- `scenes/interior/lighthouse_interior.gd` (autoload `Music`)
- `scenes/levels/main.gd` (autoload `Music`)
- `scenes/title/title_screen.gd` (autoload `Music`)
- `scenes/ui/combat_feedback.gd` (autoload `Music`)


---

## `autoload/quality.gd`

**What it is:** Graphics quality presets (Low, Medium, High) and the FPS counter. Applies render scale and anti-aliasing to the root viewport; saved to user://graphics.cfg.

**Script:** extends `Node`, **autoload** as `Quality`.

**Public functions:** `detail()`, `set_auto_quality()`, `set_ground_cover()`, `set_ui_scale()`, `apply_ui_scale()`, `set_preset()`, `set_window_mode()`, `set_resolution()`, `set_fog()`, `set_glow()`, `set_shadows()`, `set_vsync()`, `set_mouse_sens()`, `apply_vsync()`, `apply_display()`, `set_show_fps()`, `apply()`, `save()`

**Constants:** `PATH`, `PRESETS`, `ORDER`, `WINDOW_MODES`, `RESOLUTIONS`

**Notes:** Autoload, listed last in project.godot. Change preset numbers in PRESETS.

**Used by:**

- `project.godot` (project setting (autoload or main scene))
- `scenes/base/base_defence.gd` (autoload `Quality`)
- `scenes/base/compound_props.gd` (autoload `Quality`)
- `scenes/base/ground_detail.gd` (autoload `Quality`)
- `scenes/base/missile.gd` (autoload `Quality`)
- `scenes/base/telescope_view.gd` (autoload `Quality`)
- `scenes/base/turret.gd` (autoload `Quality`)
- `scenes/colonies/colony_town.gd` (autoload `Quality`)
- `scenes/interior/interior_player.gd` (autoload `Quality`)
- `scenes/interior/lighthouse_interior.gd` (autoload `Quality`)
- `scenes/missions/mission_level.gd` (autoload `Quality`)
- `scenes/player/player.gd` (autoload `Quality`)
- `scenes/ui/audio_panel.gd` (autoload `Quality`)
- `scripts/animal_kit.gd` (autoload `Quality`)
- `scripts/bird_kit.gd` (autoload `Quality`)
- `scripts/interior_kit.gd` (autoload `Quality`)
- `scripts/landscape_kit.gd` (autoload `Quality`)
- `scripts/weather_kit.gd` (autoload `Quality`)
- `scripts/world_env.gd` (autoload `Quality`)


---

## `autoload/radio_voice.gd`

**What it is:** Radio voice and subtitles (autoload: RadioVoice). Radio lines: spoken with the best system voice available, a different voice/pitch per speaker, radio clicks either side, and the queue waits for the speech to really finish. Story narration: read sentence by sentence with natural pauses and reports its progress so the story screen can reveal the text in time with the voice.

**Script:** extends `Node`, **autoload** as `RadioVoice`.

**Signals:** `subtitle(text: String, seconds: float)`, `subtitle_cleared`, `narration_progress(end: int, seconds: float)`, `narration_finished`

**Public functions:** `voices()`, `voice_id()`, `set_voice()`, `has_voice()`, `narrate()`, `stop()`, `say()`

**Constants:** `VOICE_PATH`, `GOOD_WORDS`, `BAD_WORDS`

**Used by:**

- `project.godot` (project setting (autoload or main scene))
- `scenes/base/radio_chatter.gd` (autoload `RadioVoice`)
- `scenes/story/story_screen.gd` (autoload `RadioVoice`)
- `scenes/ui/audio_panel.gd` (autoload `RadioVoice`)
- `scenes/ui/game_hud.gd` (autoload `RadioVoice`)


---

## `autoload/scene_loader.gd`

**What it is:** Every scene change goes through SceneLoader.go(path). The "Loading" screen is drawn first (two frames), then the scene is built, so while the world builds (it can take a few seconds, especially the grounds and the lighthouse) the player sees a loading screen, not a frozen game.

**Script:** extends `CanvasLayer`, **autoload** as `SceneLoader`.

**Public functions:** `go()`

**Constants:** `HINTS`

**Used by:**

- `autoload/game_manager.gd` (autoload `SceneLoader`)
- `project.godot` (project setting (autoload or main scene))
- `scenes/base/base_defence.gd` (autoload `SceneLoader`)
- `scenes/base/mission_runner.gd` (autoload `SceneLoader`)
- `scenes/base/telescope_view.gd` (autoload `SceneLoader`)
- `scenes/colonies/colony_town.gd` (autoload `SceneLoader`)
- `scenes/interior/lighthouse_interior.gd` (autoload `SceneLoader`)
- `scenes/levels/character_preview.gd` (autoload `SceneLoader`)
- `scenes/levels/main.gd` (autoload `SceneLoader`)
- `scenes/levels/test_arena.gd` (autoload `SceneLoader`)
- `scenes/missions/mission_level.gd` (autoload `SceneLoader`)
- `scenes/missions/mission_select.gd` (autoload `SceneLoader`)
- `scenes/story/story_screen.gd` (autoload `SceneLoader`)
- `scenes/title/title_screen.gd` (autoload `SceneLoader`)
- `scenes/ui/armoury.gd` (autoload `SceneLoader`)
- `scenes/ui/loans.gd` (autoload `SceneLoader`)
- `scenes/ui/market.gd` (autoload `SceneLoader`)
- `scenes/ui/menu_kit.gd` (autoload `SceneLoader`)
- `scenes/ui/pause_menu.gd` (autoload `SceneLoader`)


---

## `autoload/sfx.gd`

**What it is:** Sound effects (autoload: Sfx). Every sound is synthesised in code by `scripts/synth.gd` (four random variants each) at start-up; the .wav files in audio/sfx/ are only a fallback and for the engine hum. Plays through a pool of 12 players on the Sfx bus, reacts to some EventBus signals, and is called directly for gunfire (`Sfx.play(name, volume_db)`).

**Script:** extends `Node`, **autoload** as `Sfx`.

**Public functions:** `play()`, `play_at()`, `make_loop_player()`, `start_ambience()`, `stop_ambience()`

**Constants:** `SOUNDS`, `SYNTH`, `VARIANTS`, `HUM_PATH`, `POOL_SIZE`, `MIN_GAP`

**Notes:** To add a sound: add a recipe name to `Synth.make()` and to the SYNTH list here, then call `Sfx.play("name")`.

**Used by:**

- `autoload/quality.gd` (autoload `Sfx`)
- `autoload/radio_voice.gd` (autoload `Sfx`)
- `project.godot` (project setting (autoload or main scene))
- `scenes/base/base_defence.gd` (autoload `Sfx`)
- `scenes/base/coast.gd` (autoload `Sfx`)
- `scenes/base/comrade.gd` (autoload `Sfx`)
- `scenes/base/dispatch_service.gd` (autoload `Sfx`)
- `scenes/base/hive_assault.gd` (autoload `Sfx`)
- `scenes/base/missile.gd` (autoload `Sfx`)
- `scenes/base/mission_runner.gd` (autoload `Sfx`)
- `scenes/base/perimeter_fence.gd` (autoload `Sfx`)
- `scenes/base/turret.gd` (autoload `Sfx`)
- `scenes/colonies/colony_town.gd` (autoload `Sfx`)
- `scenes/enemies/flyer.gd` (autoload `Sfx`)
- `scenes/enemies/heavy.gd` (autoload `Sfx`)
- `scenes/enemies/mothership.gd` (autoload `Sfx`)
- `scenes/enemies/scout.gd` (autoload `Sfx`)
- `scenes/enemies/soldier.gd` (autoload `Sfx`)
- `scenes/interior/interior_npc.gd` (autoload `Sfx`)
- `scenes/interior/interior_player.gd` (autoload `Sfx`)
- `scenes/interior/lighthouse_interior.gd` (autoload `Sfx`)
- `scenes/levels/main.gd` (autoload `Sfx`)
- `scenes/missions/cargo_crate.gd` (autoload `Sfx`)
- `scenes/missions/hive_nest.gd` (autoload `Sfx`)
- `scenes/pickups/health_pickup.gd` (autoload `Sfx`)
- `scenes/player/player.gd` (autoload `Sfx`)
- `scenes/title/account_panel.gd` (autoload `Sfx`)
- `scenes/title/login_panel.gd` (autoload `Sfx`)
- `scenes/title/title_screen.gd` (autoload `Sfx`)
- `scenes/ui/audio_panel.gd` (autoload `Sfx`)
- `scenes/ui/dialogue_panel.gd` (autoload `Sfx`)
- `scenes/ui/game_hud.gd` (autoload `Sfx`)
- `scenes/vehicles/aircraft.gd` (autoload `Sfx`)
- `scenes/vehicles/ground_vehicle.gd` (autoload `Sfx`)
- `scenes/vehicles/road_bus.gd` (autoload `Sfx`)
- `scenes/weapons/energy_rifle.gd` (autoload `Sfx`)
- `scenes/weapons/machete.gd` (autoload `Sfx`)
- `scripts/grenade.gd` (autoload `Sfx`)


---

## `autoload/ui_theme.gd`

**What it is:** Autoload: UiTheme. One look for every menu and HUD: Baloo 2 type, rounded dark glass panels with a cyan edge, set on the root window so it reaches every scene.

**Script:** extends `Node`, **autoload** as `UiTheme`.

**Constants:** `ACCENT`, `INK`

**Notes:** The theme is set once on the root Window, so every scene (including ones added later) inherits it. Change colours here, not per scene.

**Used by:**

- `project.godot` (project setting (autoload or main scene))

