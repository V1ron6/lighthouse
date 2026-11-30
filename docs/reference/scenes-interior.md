# Lighthouse interior (home screen)

Folder: `scenes/interior`

Back to [index](README.md).


---

## `scenes/interior/interior_npc.gd`

**What it is:** An ambient crew member. Strolls around the inner ring of the room, stops now and then, and will talk when the player walks up and presses E.

**Script:** extends `Node3D`.

**Public functions:** `setup()`, `face()`

**Constants:** `SPEED`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/interior/interior_player.gd`

**What it is:** First-person walker for the lighthouse interior. WASD or arrows to move, mouse to look (click to capture, Esc to release). On a phone, `touch` (joystick and look area) is used.

**Script:** extends `CharacterBody3D`.

**Constants:** `SPEED`, `EYE_HEIGHT`

**Used by:**

- `scenes/interior/lighthouse_interior.gd` (path reference (preload/load/scene change))


---

## `scenes/interior/lighthouse_interior.gd`

**What it is:** The lighthouse interior: the game's home screen. A round control room with a console for each activity (missions, market, armoury, loans, ranks, radio, colonies, hangar, audio, menu), the glowing power core in the middle and crew members wandering about. Walk up to a console and press E (or the on-screen button on a phone).

**Script:** extends `Node3D`.

**Constants:** `ROOM_RADIUS`, `ROOM_HEIGHT`, `CONSOLE_RADIUS`, `NPC_RING`, `USE_RANGE`, `TALK_RANGE`, `ACCENT`, `AMBER`, `CORE_LOW`

**Notes:** To add a console: add an entry to `_define_stations()` (id, label, icon name, action). Positions are laid out automatically around the ring.

**Used by:**

- `scenes/interior/lighthouse_interior.tscn` (path reference (preload/load/scene change))


---

## `scenes/interior/lighthouse_interior.tscn`

**What it is:** Scene for the lighthouse interior home screen. Just a Node3D with `lighthouse_interior.gd`; the whole room is built in code.

**Scene file.** Root node type: `Script`. Script: `scenes/interior/lighthouse_interior.gd`.

**Used by:**

- `scenes/base/base_defence.gd` (path reference (preload/load/scene change))
- `scenes/levels/main.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_level.gd` (path reference (preload/load/scene change))
- `scenes/missions/mission_select.gd` (path reference (preload/load/scene change))
- `scenes/story/story_screen.gd` (path reference (preload/load/scene change))
- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))
- `scenes/ui/armoury.gd` (path reference (preload/load/scene change))
- `scenes/ui/loans.gd` (path reference (preload/load/scene change))
- `scenes/ui/market.gd` (path reference (preload/load/scene change))

