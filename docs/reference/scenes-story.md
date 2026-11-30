# Story screen

Folder: `scenes/story`

Back to [index](README.md).


---

## `scenes/story/story_screen.gd`

**What it is:** Plain full-screen page reader used for the intro, the radio log, colony status and the endings. Reads its content from GameManager.pending_story: pages    Array of strings title    shown at the top return   scene to go to afterwards (default: the hub) done     key passed to GameManager.finish_story when the last page is closed choices  optional: [{label, key}]. Shown on the last page instead of Done.

**Script:** extends `Control`.

**Constants:** `MAIN_SCENE`

**Used by:**

- `scenes/story/story_screen.tscn` (path reference (preload/load/scene change))


---

## `scenes/story/story_screen.tscn`

**What it is:** Scene for the full-screen story reader (intro, radio log, colonies page, endings). Opened through `GameManager.open_story()`.

**Scene file.** Root node type: `Script`. Script: `scenes/story/story_screen.gd`.

**Used by:**

- `autoload/game_manager.gd` (path reference (preload/load/scene change))

