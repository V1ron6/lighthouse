# Contributing

## Setup
1. Install **Godot 4.3** (standard build, not .NET).
2. Import `project.godot` and press F5.
3. On a weak or old GPU, launch with `--rendering-driver opengl3 --rendering-method gl_compatibility`.
4. The project was written without being run in the author's environment: expect small errors on first run. Fix them and note them in `CHANGELOG.md`.

Controls: WASD move, mouse look (click to capture, Esc to release), left click or Space fire, E interact, Q swap weapon. In aircraft: W throttle (falls back when released), S brake, A/D turn, Up/Down arrows nose down/up, F cut throttle or descend, T/L/G toggle assist, landing assist, launch. Phone: on-screen joystick, drag to look, fire button.

## Code style
- GDScript with tabs; type hints where they help (`var x: int`, `-> void`).
- Start **every** script with a `##` comment saying what it is. The docs generator reads it.
- Prefer `EventBus` signals over direct references between scenes.
- Persistent state belongs in `GameManager` (and its save/load), not in scenes.
- Numbers you will want to tune go in `const`s at the top of the file or in `data/`.
- Build with primitives and flat-shaded materials; merge meshes per material if you add many (draw calls are the limit on weak devices).
- No magic strings for scene paths that are used often: keep a `const`.

## Recipes

**Add a mission.** Add an entry to `data/mission_data.gd` (see its header for the keys), then an entry for its id in `data/environment_data.gd` (`[biome, time]`). If it should trigger a radio message, add one in `data/story_data.gd` (`mission_<n>`).

**Add an item.** Add it to `data/item_data.gd` (type, `min_rank`, price). Market and Armoury pick it up. A weapon also needs stats in `data/weapon_data.gd` (and an icon named after its id); a vehicle needs a spec in `scenes/vehicles/aircraft.gd`, a model in `scripts/aircraft_kit.gd` and a place in `VEHICLE_ORDER` in `scenes/base/base_defence.gd`.

**Add a weapon.** Stats in `data/weapon_data.gd` (include `sound` and `color`), item in `data/item_data.gd`, icon `assets/icons/<id>.svg`, crosshair style in `scenes/ui/crosshair.gd` if it needs its own shape, a sound recipe in `scripts/synth.gd` if it needs its own.

**Add an alien.** Body: a static builder in `scripts/character_kit.gd` plus its `animate` handling. Brain: a script in `scenes/enemies/` (copy the closest one). Spawn: add the type to the `mix` keys in `data/mission_data.gd` and `_pick_enemy()` in `scenes/missions/mission_level.gd`. Preview it in `scenes/levels/character_preview.gd`.

**Add a console to the home screen.** Add an entry to `_define_stations()` in `scenes/interior/lighthouse_interior.gd` (id, label, icon, action). Layout is automatic.

**Add a sound.** Recipe in `Synth.make()` (`scripts/synth.gd`), name in `Sfx.SYNTH`, then `Sfx.play("name", volume_db)`.

**Add an event.** Declare in `autoload/event_bus.gd`, emit where it happens, connect where it matters.

**Add persistent state.** `new_game()`, `save_game()` and `load_game()` in `autoload/game_manager.gd`.

**Add a biome.** An entry in `BIOMES` in `data/environment_data.gd` (ground, tree, trunk, grass, rock colours and plant counts).

## Known caveats
- Most code has been checked by reading, not by running. Flight tuning, creature limb angles and the interior layout were worked out on paper and need play-testing.
- TTS voices depend on the device; subtitles always show.
- Crew in the interior do not collide with the player.
- Audio volumes are saved; flight assist toggles reset each session.
- Two Quaternius packs (nature, spaceships) need their CC0 status confirmed.
- Dev tools in the old hub must be removed before release.

## Before you commit
1. Run the game: interior, a mission, the base, market, loans.
2. `python3 docs/tools/gen_docs.py`
3. Add a short entry to `CHANGELOG.md` and update `PROGRESS.md`.


## Add a conversation or a person

Edit `data/dialogue_data.gd`: add an entry to `people()` with a floor (1 = top), position (ring, angle in degrees, arc), and `nodes`. Options use conditions like `rank>=3`, `flag:x`, `bond>=1` and effects like `flag:x,bond:+1,points:+10`. The interior spawns them automatically.

## Tune the fence

`FENCE_CENTRE`, `FENCE_RADIUS` and `RUNWAY_GATE` in `scenes/base/base_defence.gd`; section health is `SEGMENT_HEALTH` in `scenes/base/perimeter_fence.gd`.
