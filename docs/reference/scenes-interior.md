# Lighthouse interior (home screen)

Folder: `scenes/interior`

Back to [index](README.md).


---

## `scenes/interior/interior_npc.gd`

**What it is:** A resident of the lighthouse: strolls near home, stops and does little actions (wave, stretch, think, work, sweep, jump), faces you when you walk up. Actions come from `acts` in data/dialogue_data.gd.

**Script:** extends `Node3D`.

**Public functions:** `setup()`, `configure()`, `set_hold()`, `sit()`, `sleep_at()`, `wake()`, `face()`, `status_line()`, `pick_talk()`

**Constants:** `SPEED`, `DEFAULT_ACTS`, `ARM_REST`, `GREET_RANGE`, `LOOK_RANGE`, `CHAT_RANGE`, `SMALL_TALK`, `COWER_LINES`, `RELIEF_LINES`, `BARRACKS_LINES`, `GUARD_LINES`, `STORM_SHELTER_LINES`, `ERRAND_ACTS`, `RUN_SPEED`, `STORM_LINES`, `SIT_DROP`, `SEAT_ACTS`

**Notes:** To add an action: add a case in _apply_pose and use its name in someone's acts list.

**Used by:**

- `scenes/base/barracks_building.gd` (path reference (preload/load/scene change))
- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/grounds_kit.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_local.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/interior/interior_player.gd`

**What it is:** First-person walker for the lighthouse interior. WASD or arrows to move, mouse to look (click to capture, Esc to release). On a phone, `touch` (joystick and look area) is used.

**Script:** extends `CharacterBody3D`.

**Public functions:** `set_seated()`, `shake()`

**Constants:** `SPEED`, `SPRINT_SPEED`, `CROUCH_SPEED`, `EYE_HEIGHT`, `CROUCH_EYE`, `STAMINA_DRAIN`, `STAMINA_REGEN`, `STEP_LENGTH`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/interior/lighthouse_interior.gd`

**What it is:** The lighthouse interior: the game's home. Twelve round floors joined by an elevator. Floor 1 (top)  Command Centre (ids below are internal; the tower order is in ORDER: roof, airlock, then the rest underground): all the consoles, the big status screen, the crew. You land here. Floor 2        Conference Hall: the council table (hold a meeting) and the lighthouse leaders. Floor 3        Family quarters: Grandma Rose and Daniel live here. Bunk = rest and save. Floor 4        Galley and garden: the cook and the gardener. Floor 5        Hospital: Finch, Hart, Clara and Old Pete; beds, theatre, treatment bay. Floor 6        Workshop and airlock: repair bay, and the door out to the grounds. Floor 7        School: Sarah teaches Ben and Lily here. The classroom board gives a lesson. Floor 8        Library and archive: Edith and Arthur, the archive terminal (history lines). Floor 9        Training hall: sparring ring, weights, shooting range; Hale, Maya and Tom. Floor 10       Laboratory: captured aliens in cells and tanks; Whitlock, Ayres and Pike. Floor 11       Reactor control: screens, the schematic, Nora and Eddie; reactor controls = repair panel. Floor 12       Reactor core: vessel, fuel and control rods, coolant pool, pumps, crane; Marsh and Rachel. Only the floor you are on is visible. Walk up to a console, door or person and press E (or the fire button on a phone). People talk through data/dialogue_data.gd.

**Script:** extends `Node3D`.

**Constants:** `ROOM_RADIUS`, `ROOM_HEIGHT`, `FLOOR_GAP`, `FAR_FENCE_R`, `CONSOLE_RADIUS`, `USE_RANGE`, `TALK_RANGE`, `ACCENT`, `AMBER`, `CORE_LOW`, `LIFT_ANGLE`, `CORE_FLOOR`, `SERVER_FLOOR`, `ROOM_FLOOR`, `ORDER`, `ANNEX`, `ANNEX_DX`, `GROUP_NAMES`, `RECT_HALF_X`, `RECT_HALF_Z`, `FLOORS`, `NIGHT_CREW`, `COT_COUNT`, `DUTIES` ...

**Notes:** To add a console: add an entry to `_define_stations()` (id, label, icon name, action). Positions are laid out automatically around the ring.

**Used by:**

- `scenes/interior/lighthouse_interior.tscn` (path reference (preload/load/scene change))


---

## `scenes/interior/lighthouse_interior.tscn`

**What it is:** Scene for the lighthouse interior home screen. Just a Node3D with `lighthouse_interior.gd`; the whole room is built in code.

**Scene file.** Root node type: `Script`. Script: `scenes/interior/lighthouse_interior.gd`.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/base/telescope_view.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_select.gd` (path reference (preload/load/scene change))
- `scenes/story/story_screen.gd` (path reference (preload/load/scene change))
- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/loans.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))

