# Assets

## Fonts (`assets/fonts/`)
Baloo 2 Regular, SemiBold, Bold (SIL OFL 1.1, licence in `OFL.txt`). Loaded by `autoload/ui_theme.gd` (UI) and the interior (3D labels). The code checks the files exist, so deleting them falls back to the default font.

## Icons (`assets/icons/*.svg`)
Original set, white strokes on a 64x64 grid so they can be tinted with `modulate`. Loaded by name through `scripts/icons.gd` (`Icons.get_icon("missions")`). To add one: drop an SVG here with a lowercase name and ask for it by that name.
Current icons: qubit, rank, health, core, base, heat, energy_rifle, machete, scatter_blaster, pulse_carbine, plasma_cannon, arc_launcher, jet, helicopter, assist, land, launch, brake, plus, minus, radio, repair, market, armoury, missions, back, swap, colonies, audio, dev.
Weapon icons are named after the weapon id, which is how the HUD finds them.

## Logo (`assets/logo/`)
`logo.png` (used by the README, project icon and hub) and editable `logo.svg`.

## 3D models (`assets/models/`)
Quaternius packs, kept only if actually used:
- `scifi_modular/` hangar and base props (CC0, licence included).
- `nature_vol3/` trees, bushes, grass and rocks (used by `scripts/nature_kit.gd`; colours are applied in code because the pack ships grey materials).
- `spaceships/` (kept for aircraft reference).
Aliens, crew and aircraft are **not** imported models: they are built in code (`scripts/character_kit.gd`, `scripts/aircraft_kit.gd`).
Licences are listed in `CREDITS.md`; two packs still need their CC0 status confirmed on the download page.

## Audio
- Sound effects are generated in code (`scripts/synth.gd`) and music is synthesised at start-up (`autoload/music.gd`). Nothing to import.
- `audio/sfx/*.wav` are older placeholder files, kept as a fallback and the engine hum (`hum.wav`).
- `audio/music/` and `audio/radio/` are empty; radio lines are spoken by the system text-to-speech voice. To use recorded voice or music later, add files there and load them from `radio_voice.gd` / `music.gd`.

## Replacing assets
Keep the same file name for fallbacks (sfx), or the same icon name. Update `CREDITS.md` for anything not original.
