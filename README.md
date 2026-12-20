<p align="center">
  <img src="assets/logo/logo.png" alt="Lighthouse logo" width="200">
</p>

<h1 align="center">Lighthouse</h1>

<p align="center">
  A futuristic first-person shooter with base defence, built in Godot. PC first (Windows and Linux), Android later.
</p>

---

## About

You are an operative of a secret agency whose home base is a lighthouse. Inside it sits the power core that drives the planet. Bio-mechanical aliens from beyond Earth are invading, because they feed on that core.

Missions take you out into the world, but the base can be attacked at any moment. Defend it or finish the mission: you can only pick one, and every choice has consequences for your rank. You can also launch a fighter jet from the base hangar to fight in the sky.

## Status

In active development (see `PROGRESS.md`). The home screen is a walkable lighthouse interior; missions, base defence, aircraft, market, loans, ranks, audio and story are in. Built for PC, with keyboard and mouse or a gamepad.

## Tech

- Engine: Godot 4.3 (Compatibility / OpenGL renderer)
- Language: GDScript
- First platform: PC (Windows and Linux). Android comes later.

## Getting started

1. Install Godot 4.3 or newer (standard version, not .NET).
2. Open Godot, choose Import, and select `project.godot`.
3. Press F5 to run. You start inside the lighthouse: walk to a console and press E.

### Building for PC

Open **Project > Export**. Presets for **Windows Desktop** and **Linux** are ready (they embed the data in one executable): install the export templates for your Godot version (Editor > Manage Export Templates), choose a preset and press **Export Project**. Output goes to `build/`.

Display options are in **Settings**: window mode (Windowed, Fullscreen, Borderless), resolution, V-sync, mouse speed and graphics quality. **F11** (or Alt+Enter) toggles fullscreen anywhere. The in-game **Controls** screen lists every key.

### Controls

| | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Move | WASD | Left stick |
| Look | Mouse (click to capture, Esc to release) | Right stick |
| Fire (hold) | Left click or Space | Right trigger |
| Zoom in | Right mouse | Left trigger |
| Use / board | E | A |
| Next weapon | Q | Y |

Every key and gamepad button can be changed on the Controls screen.

### What to try in the arena

Scouts spawn around the edge and rush you. Each takes two rifle hits. The rifle builds heat as you fire (bar at the top), locks if it overheats, and recovers once cooled. Scouts bite for 10 damage. At 0 health you respawn at the start.

### Missions

Press **Missions**. Pick a mission and eliminate the required scouts. While you are out, the base may be attacked. The game pauses and you choose:

- **Defend the base:** the mission is abandoned and its reward is lost. You fight off the attackers at the lighthouse and earn points for repelling them.
- **Carry on:** your turrets stop some of the attackers (4 per turret). The rest damage the base, then the core, and you lose rank points.

Rewards (qubits and points) are paid on completion. Missions need a minimum rank. Damage to the base stays until you repair it from the mission screen.

### Defend the lighthouse

Press **Defend the lighthouse** on the test screen. Waves of scouts attack the tower. Damage hits the base health first, then the power core. If the core reaches 0 it is game over. A turret from your starting loadout helps. Between waves the base is repaired a little.

## Documentation

Developer docs are in [`docs/`](docs/README.md): architecture, game design, a reference for every file (what it does and where it is used), and how to add missions, items, weapons and aliens.

## Project structure

```
autoload/    global singletons (game manager, event bus, audio, theme)
scenes/      interior, base, missions, enemies, player, weapons, vehicles, ui, story, levels
scripts/     shared code not tied to one scene (character and aircraft builders, loans, synth)
docs/        developer documentation
assets/      models, textures, fonts, icons, logo
audio/       music, sfx, radio
data/        items, missions, weapons, colonies, story, biomes
```

## Logo

The logo lives at `assets/logo/logo.png`. Replace that file with the final version and the image at the top of this README updates automatically.

## License

To be decided (personal or open source).

## Audio

Sound effects and music are generated in code. Radio is spoken by the system voice with subtitles. See `docs/ASSETS.md`.
