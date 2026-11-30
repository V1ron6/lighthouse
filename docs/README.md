# Lighthouse developer documentation

Start here if you want to understand, fix, improve or extend the game.

| Read this | When you want to |
| --- | --- |
| [GAME_DESIGN.md](GAME_DESIGN.md) | know what the game is meant to be (story, ranks, colonies, loans, aliens, aircraft) |
| [ARCHITECTURE.md](ARCHITECTURE.md) | see how the code fits together: scene flow, autoloads, events, save data |
| [reference/README.md](reference/README.md) | look up ONE file: what it does, what it means, **where it is used** |
| [reference/events.md](reference/events.md) | find who emits and who listens to each game event |
| [ASSETS.md](ASSETS.md) | find fonts, icons, models, audio and their licences |
| [CONTRIBUTING.md](CONTRIBUTING.md) | set up, follow the code style, and add a mission, item, weapon, alien, console or sound |
| [GLOSSARY.md](GLOSSARY.md) | decode game words (qubit, core, fallen colony, rank...) |
| [../CHANGELOG.md](../CHANGELOG.md) | see what changed in each stage |
| [../PROGRESS.md](../PROGRESS.md) | see the plan and what is done |

## Quick map of the project

```
autoload/     global singletons: GameManager (state), EventBus (signals), Sfx, Music, RadioVoice, AudioMix, UiTheme
data/         plain tables: items, missions, weapons, colonies, story text, biomes
scenes/       one folder per area: interior, base, missions, enemies, player, weapons, vehicles, ui, story, levels
scripts/      shared code with no scene of its own: character and aircraft builders, loan logic, sound synth, world/nature
assets/       logo, icons (SVG), fonts, 3D models
audio/        a few fallback sound files (most sound is generated in code)
docs/         you are here
```

## Keeping these docs true

`docs/reference/` is **generated** from the source by `python3 docs/tools/gen_docs.py` (run it from the project root). It reads each file's top `##` comment, its public functions, signals and constants, and searches the project for every place the file is referenced. So:

1. Start every new script with a `##` comment that says what it is.
2. Run the generator before you commit.
3. For extra hand-written notes on a file, add it to `docs/tools/descriptions.json` (`"what"` replaces the description, `"notes"` adds a note).
