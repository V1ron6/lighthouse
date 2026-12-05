# Architecture

Godot 4.3, GDScript, Compatibility (OpenGL) renderer. Almost everything visible is **built in code** (primitives, flat-shaded materials, procedural animation). The `.tscn` files are tiny: a root node plus a script. That keeps scenes diff-friendly and means most behaviour is readable in the `.gd` files.

## 1. How the game flows

```
Launch
  └─ scenes/title/title_screen   (project main scene: New game / Load game / Settings)
       New game (erases save after a second tap) or Load game ->
  └─ scenes/interior/lighthouse_interior   (the home screen: 14 floors, elevator, conversations; door out to scenes/base/base_defence in stroll mode)
       first launch only: GameManager.open_story(intro) -> story_screen -> back here
       walk to a console and press E:
         Missions ........ scenes/missions/mission_select -> mission_level -> back to interior
         Market .......... scenes/ui/market
         Loans ........... scenes/ui/loans
         Armoury ......... scenes/ui/armoury
         Ranks ........... in-room overlay (no scene change)
         Radio log ....... story_screen (GameManager.open_story)
         Colonies ........ story_screen
         Hangar & defence  scenes/base/base_defence (waves, turrets, comrades, aircraft)
         Audio ........... in-room overlay (scenes/ui/audio_panel.gd)
         Command desk .... scenes/levels/main (old hub with Dev tools -> art test, characters, arena)
         Final transmission (appears when GameManager.can_make_final_choice()) -> story_screen with choices
```

Every "Back" button returns to the interior (a few dev scenes return to the old hub).

### During a mission (`scenes/missions/mission_level.gd`)
1. `GameManager.current_mission_id` selects the mission from `data/mission_data.gd`.
2. `data/environment_data.gd` gives the biome and time of day; `scripts/world_env.gd` builds sky, sun and fog; `scripts/nature_kit.gd` scatters plants.
3. Enemies spawn using the mission's `mix` weights (scout, soldier, flyer, heavy); the boss mission spawns the Mothership.
4. Maybe the base is attacked: the game pauses and the player chooses to **defend** (go to `base_defence`) or **carry on** (turrets stop some attackers, the rest damage base and core, rank points are lost).
5. On finish: `EventBus.mission_completed(id, success)`. `GameManager` reacts: trade orders run, `LoanSystem.tick()` runs, colonies may fall or be retaken, radio messages may play, the game saves.

## 2. Autoloads (global singletons)

Declared in `project.godot`. Order matters.

| Name | File | Role |
| --- | --- | --- |
| `EventBus` | `autoload/event_bus.gd` | Signals only. Decouples scenes: emit here, listen anywhere. |
| `AudioMix` | `autoload/audio_mix.gd` | Creates the Music/Sfx/Voice buses, stores volumes (`user://audio.cfg`) and the subtitles switch. |
| `GameManager` | `autoload/game_manager.gd` | **All persistent game state** and the rules: qubits, points, rank, base/core health, inventory, market prices, colonies, loans, radio log, save/load. |
| `Sfx` | `autoload/sfx.gd` | Plays synthesised sound effects (`Sfx.play("rifle")`). |
| `Music` | `autoload/music.gd` | Dynamic synthesised music driven by combat intensity. |
| `RadioVoice` | `autoload/radio_voice.gd` | Speaks radio messages (text-to-speech) and emits subtitles. |
| `UiTheme` | `autoload/ui_theme.gd` | Builds the one global UI theme (Baloo 2, dark glass, cyan accent). |

## 3. Data flow rules

- **State lives in `GameManager`.** Scenes read it and call its functions (`spend_qubits`, `add_points`, `damage_base`...). They do not keep their own copy of persistent state.
- **Changes are announced on `EventBus`.** UI listens (`qubits_changed`, `rank_changed`...) and redraws. Do not poll.
- **Tables live in `data/`.** Items, missions, weapons, colonies, biomes and story text are plain constants. Changing balance means editing these files, not logic.
- **Logic that is not a scene lives in `scripts/`.** For example `loan_system.gd` holds loan rules but stores its data in `GameManager` so it is saved.

## 4. Save data

`GameManager.save_game()` writes JSON to `user://lighthouse_save.json`: qubits, points, base and core health, inventory, fallen colonies and their progress, intro-seen flag, raw prices, trade orders, missions completed, radio heard and log, ending, **loans, loan requests, loan news**. Audio settings are separate (`user://audio.cfg`).

When you add persistent state, edit all three places in `game_manager.gd`: `new_game()` (reset), `save_game()` (write), `load_game()` (read, with defaults for old saves). JSON turns ints into floats, so convert on load.

## 5. Rendering and performance

- The Compatibility renderer is used so it runs on Android and on an Intel HD laptop with 4 GB RAM.
- The bottleneck found in testing was **draw calls**, not triangles. So imported models and plants are merged per material (`_flatten` in `nature_kit.gd`), and far plants hide with `visibility_range_end`.
- Characters and aircraft are tens to a few hundred triangles each, flat-shaded.
- Menus use `scenes/ui/menu_backdrop.gd`, a handful of 2D polygons redrawn at 30 fps.

## 6. Coordinates and conventions that cause bugs

- Characters and aircraft **face -Z** (Godot forward). Ben positive turns left.
- Node `rotation.x` positive = nose up. `rotate_object_local(Vector3.FORWARD, +)` rolls right.
- A character "rig" is a `Node3D` with metadata (`swing`, `phase`, `clock`...). `CharacterKit.animate(rig, delta, speed)` must be called every frame; `speed` is metres per second.
- Rank is an **index** (0 = Recruit ... 6 = Keeper of the Light) into `GameManager.RANK_NAMES`; `min_rank` fields use the same index.
- Money is the **qubit**. Always integers.

## 7. Where each system lives (one-line index)

| System | Files |
| --- | --- |
| Rank, points, demotion | `autoload/game_manager.gd` |
| Market and trade orders | `autoload/game_manager.gd` (rules), `scenes/ui/market.gd` (screen), `data/item_data.gd`, `data/colony_data.gd` |
| Loans | `scripts/loan_system.gd`, `scenes/ui/loans.gd`, state in `autoload/game_manager.gd` |
| Missions | `data/mission_data.gd`, `scenes/missions/*`, `data/environment_data.gd` |
| Base defence and waves | `scenes/base/*` |
| Enemies | `scenes/enemies/*`, bodies from `scripts/character_kit.gd` |
| Player and weapons | `scenes/player/player.gd`, `scenes/weapons/*`, `data/weapon_data.gd` |
| Aircraft | `scenes/vehicles/*`, models in `scripts/aircraft_kit.gd` |
| Mothership boss | `scenes/enemies/mothership.gd` |
| Home screen / crew | `scenes/interior/*` |
| HUD, crosshair, touch | `scenes/ui/game_hud.gd`, `scenes/ui/crosshair.gd`, `scenes/ui/touch_controls.gd` |
| Sky, day/night, plants | `scripts/world_env.gd`, `scripts/nature_kit.gd`, `data/environment_data.gd` |
| Audio | `autoload/sfx.gd`, `scripts/synth.gd`, `autoload/music.gd`, `autoload/radio_voice.gd`, `autoload/audio_mix.gd` |
| Story and radio text | `data/story_data.gd`, `scenes/story/story_screen.gd` |
