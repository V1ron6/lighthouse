# UI

Folder: `scenes/ui`

Back to [index](README.md).


---

## `scenes/ui/armoury.gd`

**What it is:** Armoury screen: every item grouped by type, with the rank it needs, what you own and what is still locked. Read-only; buying happens in the Market.

**Script:** extends `Control`.

**Constants:** `NOTES`

**Used by:**

- `scenes/ui/armoury.tscn` (path reference (preload/load/scene change))


---

## `scenes/ui/armoury.tscn`

**What it is:** Scene for the Armoury screen.

**Scene file.** Root node type: `Script`. Script: `scenes/ui/armoury.gd`.

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/audio_panel.gd`

**What it is:** Settings, laid out like a console settings screen: a back arrow and title on top, a column of tabs on the left (Graphics, Audio, Controls, Gameplay, Interface) and the options for the chosen tab on the right, grouped under small headings. Changes apply at once and are saved when the screen closes (Esc or the back arrow).

**Script:** extends `ColorRect`.

**Signals:** `closed`

**Constants:** `TABS`, `LINE`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/character_panel.gd`

**What it is:** Character screen, opened from the desk machine in your room. Weapons grid on the left (tap one for details, Equip / Unequip), the selected weapon's stats beside it, a silhouette in the middle, and on the right your name, rank, progress and what you command.

**Script:** extends `ColorRect`.

**Signals:** `closed`

**Constants:** `GOLD`, `DIM`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/combat_feedback.gd`

**What it is:** Combat feedback (Stage 97): a hit marker on the crosshair when a shot lands, and a kill-streak call-out ("Double kill", "Triple kill", ...) when aliens fall in quick succession.

**Script:** extends `CanvasLayer`.

**Constants:** `STREAK_WINDOW`, `CALLS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/controls_panel.gd`

**What it is:** The controls screen: every key grouped by activity.

**Script:** extends `ColorRect`.

**Signals:** `closed`

**Constants:** `GOLD`, `CAP`, `GROUPS`, `FIXED`

**Notes:** Opened from the title screen, pause menu and settings. Edit SECTIONS to change the list.

**Used by:**

- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/audio_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/crosshair.gd`

**What it is:** Aim reticle in the middle of the screen, a different shape per weapon, plus hit and kill markers. Kicks outward when you fire. Hidden while a panel is up.

**Script:** extends `Control`.

**Public functions:** `set_weapon()`, `kick()`

**Constants:** `STYLES`

**Used by:**

- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/dialogue_panel.gd`

**What it is:** Conversation overlay: speaker line plus choice buttons (keys 1-9). Emits `closed`. Opened by the interior with DialoguePanel.create(id).

**Script:** extends `Control`.

**Signals:** `closed`, `action(action_name: String)`

**Public functions:** `create()`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/error_log_panel.gd`

**What it is:** In-game error log (Stage 105, F9). Shows the errors and warnings from the engine's log file so you can screenshot them without opening the Godot editor. "Open folder" shows the log file itself. Godot 4.3 has no script hook for errors, so this reads the log file.

**Script:** extends `CanvasLayer`.

**Constants:** `LOG_PATH`, `MAX_LINES`, `MAX_BYTES`

**Used by:**

- `autoload/quality.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/game_hud.gd`

**What it is:** Shared in-game HUD: rank and qubits, a status line, heat bar, damage flash, banner messages, Back button and a game-over panel. Keeps working while the game is paused.

**Script:** extends `CanvasLayer`.

**Signals:** `back_pressed`, `panel_choice(index: int)`, `action_pressed`, `flight_toggle(which: String)`

**Public functions:** `bind_player()`, `set_status()`, `set_status_top()`, `feed()`, `show_action()`, `hide_action()`, `show_alert()`, `show_banner()`, `show_game_over()`, `show_panel()`, `show_flight_bar()`, `set_flight_states()`, `set_aircraft_mode()`

**Constants:** `HEALTH_COLOUR`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/loans.gd`

**What it is:** Loans desk, in the same frame as the Market: a summary column on the left (your qubits, what you owe, what you are owed, your borrow limit) and cards on the right: requests from colonies, your own loans, borrowing, the ledger between colonies and the news. Repayment is principal plus interest, due in missions.

**Script:** extends `Control`.

**Constants:** `BACK_SCENE`, `RED`, `GREEN`

**Used by:**

- `scenes/ui/loans.tscn` (path reference (preload/load/scene change))


---

## `scenes/ui/loans.tscn`

**What it is:** Scene for the Loans desk screen.

**Scene file.** Root node type: `Script`. Script: `scenes/ui/loans.gd`.

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/market.gd`

**What it is:** Market, laid out like a store: a column of category buttons on the left and a grid of item cards (art, name, type, buy / sell prices, Buy, Sell and the auto-trade switch) beside it. Buy and sell everything with a chosen colony, and set up automated trades that run once after every mission. Fallen colonies pay less and charge less.

**Script:** extends `Control`.

**Constants:** `TYPE_TITLES`, `TYPE_SHORT`, `TYPE_COLOURS`, `SECTION_ORDER`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.tscn` (path reference (preload/load/scene change))


---

## `scenes/ui/market.tscn`

**What it is:** Scene for the Market screen.

**Scene file.** Root node type: `Script`. Script: `scenes/ui/market.gd`.

**Used by:**

- `scenes/colonies/colony_town.gd` (path reference (preload/load/scene change))
- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/menu_backdrop.gd`

**What it is:** Animated night scene behind every menu: starry sky, moon, sea, cliff and a lighthouse whose beam sweeps across. Drawn with a few polygons, so it costs almost nothing. Use: MenuBackdrop.add_to(self) as the first thing in a screen's _ready.

**Script:** extends `Control`.

**Public functions:** `add_to()`

**Constants:** `STAR_COUNT`

**Used by:**

- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/story/story_screen.gd` (path reference (preload/load/scene change))
- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/menu_kit.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/menu_kit.gd`

**What it is:** Shared frame for the shop-style screens (Missions, Market, Armoury): the animated backdrop, a tab strip at the top centre to hop between the three, your qubits top right, "Esc Back" bottom left, and a content area in the middle. Static helpers, nothing to instantiate.

**Script:** extends `RefCounted`.

**Public functions:** `style()`, `chrome()`, `refresh_chip()`, `is_back()`, `heading()`, `bar()`

**Constants:** `CYAN`, `GOLD`, `TABS`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_select.gd` (path reference (preload/load/scene change))
- `scenes/story/story_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/character_panel.gd` (path reference (preload/load/scene change))
- `scenes/ui/loans.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/minimap.gd`

**What it is:** Minimap drawn while flying or driving: heading-up map with the lighthouse, fence, stands, freight depot, trade trucks (amber dots) and colonies; off-map targets are pinned to the rim.

**Script:** extends `Control`.

**Public functions:** `dock()`, `set_craft()`, `cycle_zoom()`

**Constants:** `SIZE`, `RANGES`, `CYAN`, `RED`

**Notes:** M cycles the range. Building positions are passed in by base_defence.gd.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/ui/wrist_map.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/pause_menu.gd`

**What it is:** Pause menu shared by the HUD and the lighthouse interior. Pauses the tree while open. Emits `closed` when resumed, `leave` for the "Leave" button (only when `show_leave`). "Main menu" saves, unpauses and returns to the title screen.

**Script:** extends `ColorRect`.

**Signals:** `closed`, `leave`

**Public functions:** `resume()`

**Constants:** `TITLE`, `ACCENT`, `INTERIOR`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))
- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/room_panel.gd`

**What it is:** The two panels in the player's room: the cheat and sandbox console ("cheats") and the save, load and mission desk ("saves"). Opened by lighthouse_interior.gd as an overlay.

**Script:** extends `PanelContainer`.

**Signals:** `closed`, `go(what: String)`

**Public functions:** `setup()`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/save_slots_panel.gd`

**What it is:** Save slots (Stage 99b). Ten slots: slot 1 is the autosave (the game writes it by itself and you can only load it); slots 2 to 10 are yours to save into and load from. `can_save` is false on the title screen, where there is no running game to save. Emits `loaded` after a successful load; the caller then moves to the right scene.

**Script:** extends `CanvasLayer`.

**Signals:** `loaded`

**Constants:** `ACCENT`

**Used by:**

- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))
- `scenes/ui/room_panel.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/stats_panel.gd`

**What it is:** Service record (Stage 105): rank, counted stats and every service ribbon with its progress. Opens from the pause menu. Works while the tree is paused.

**Script:** extends `CanvasLayer`.

**Constants:** `ACCENT`, `GOLD`, `KILL_KINDS`

**Used by:**

- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/vehicle_hud.gd`

**What it is:** Racing-style cockpit HUD for every craft the player drives or flies: a speed dial with a big number (bottom right), a segmented throttle / hull bar (bottom centre), altitude, heading and flight time (top right) and the current objectives under them. The minimap sits bottom left. Set `craft` (null to hide) and, from the level, `objectives` (a list of short lines).

**Script:** extends `Control`.

**Public functions:** `set_craft()`

**Constants:** `CYAN`, `ORANGE`, `RED`, `PANEL`, `DIAL_START`, `DIAL_SWEEP`, `COMPASS`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/weapon_wheel.gd`

**What it is:** On-foot weapon wheel, bottom right: one big round button for the weapon in hand (with a ring that fills as the weapon heats up) and a small round button for each carried weapon on an arc beside it, numbered with the key that picks it. Reads the player; draws only.

**Script:** extends `Control`.

**Constants:** `CYAN`, `BIG`, `SMALL`

**Used by:**

- `scenes/ui/game_hud.gd` (path reference (preload/load/scene change))


---

## `scenes/ui/wrist_map.gd`

**What it is:** A map on the player's left wrist (Stage 78). The minimap is drawn into a small viewport that is shown on a screen strapped to the forearm, so on foot there is no map on the HUD: you look down at your arm. Child of the player's camera. M changes the zoom.

**Script:** extends `Node3D`.

**Public functions:** `setup()`, `set_active()`

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))

