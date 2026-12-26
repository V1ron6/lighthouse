# scenes/title

Folder: `scenes/title`

Back to [index](README.md).


---

## `scenes/title/account_panel.gd`

**What it is:** Account screen (Stage 92): change this user's local password, and optionally back the save up to (or restore it from) a cloud server. The game never needs the server to play. Emits `changed` after a restore so the title screen can refresh its Load button.

**Script:** extends `ColorRect`.

**Signals:** `changed`

**Used by:**

- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))


---

## `scenes/title/login_panel.gd`

**What it is:** Login: type a username (or pick one already on this computer). The game calls you by it everywhere, and each username keeps its own save. Emits `done` once someone is logged in.

**Script:** extends `ColorRect`.

**Signals:** `done`

**Public functions:** `setup()`

**Used by:**

- `scenes/title/title_screen.gd` (path reference (preload/load/scene change))


---

## `scenes/title/title_screen.gd`

**What it is:** Title screen: the first page when the app launches. Matches the wireframe: three stacked buttons (New game, Load game, Settings) on the left, a framed picture on the right. The picture is `assets/title/title.png` if it exists, otherwise the animated lighthouse night scene. New game starts fresh (and the intro story); Load game continues the save.

**Script:** extends `Control`.

**Constants:** `INTERIOR`, `PICTURE`, `ACCENT`

**Used by:**

- `scenes/title/title_screen.tscn` (path reference (preload/load/scene change))


---

## `scenes/title/title_screen.tscn`

**What it is:** Scene for the title screen (first page on launch). Control with `title_screen.gd`; built in code.

**Scene file.** Root node type: `Script`. Script: `scenes/title/title_screen.gd`.

**Used by:**

- `project.godot` (project setting (autoload or main scene))
- `scenes/ui/pause_menu.gd` (path reference (preload/load/scene change))

