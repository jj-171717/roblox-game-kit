# Roblox game kit

An empty Roblox game that already runs: saving, money, checked messages, a phone screen, sounds, a model pipeline and tests.
Every new game starts as a copy of it. Version 1: tested offline only, not yet seen in Roblox Studio (see KNOWN.md).

## The files you write for a game

| File | What goes in |
|---|---|
| `src/shared/Theme.luau` | name, colours, font, words, sounds, light |
| `src/shared/Config.luau` | every number |
| `src/shared/Fields.luau` | what is saved, with a test for each field |
| `src/server/Rules.luau` | what players may do (`acts`) and what happens each second |
| `src/client/Play.luau` | what the player presses, sees and hears |
| `tools/pace_play.luau` | how a player plays, for the pace simulation |

The other files stay as they are, so a fix in the kit can go into every game. The example in them is "Click a Box".

## What the kit does for you

- **Saving:** one server holds a save at a time, broken or newer saves are never written over, the last save is retried.
- **Messages:** a device can send only what `Rules.acts` lists, so many times a second, and each value has to pass its test.
- **Money:** only `Money.add` and `Money.spend` change it, so the counter is always right.
- **Screen:** one big button by the thumb, money and the next goal top left, all pages behind MENU. `tests/thumbs.spec.luau` keeps the buttons under 13% of a phone.

## Commands

- `bash tools/check.sh`: every check that needs no Studio. Needs lune, rojo and Python 3; selene if you have it.
- `lune run tools/pace.luau 6 2`: how long each goal takes with 6 clicks a second, and with 2.
- `bash tools/build-push.sh`, then `tools/push.luau` in Studio: puts the scripts in a place, after a backup.
- Models: `models/README.md`.

Once per place, by hand in Studio: `Workspace.StreamingEnabled` off, `LightingStyle` Realistic, `PrioritizeLightingQuality` on.
