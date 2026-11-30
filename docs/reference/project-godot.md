# Project settings

Folder: `project.godot`

Back to [index](README.md).


---

## `project.godot`

**What it is:** Godot project settings: name and icon, the main scene (the lighthouse interior), the autoload list (EventBus, AudioMix, GameManager, Sfx, Music, RadioVoice, UiTheme), window size 1280x720 with canvas_items stretch, landscape orientation, and the Compatibility (OpenGL) renderer for Android and old laptops.

**Notes:** Autoload ORDER matters: EventBus first (others connect to it), AudioMix before Sfx/Music (they use its buses). Change the start scene with `run/main_scene`.

