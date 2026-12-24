# Known gaps

- Nothing has run in Roblox Studio or on a real phone yet: looks, touch, sounds, uploads and real saving.
- `tests/support/Fake.luau` accepts any property name. A typo in a property passes here and fails in Roblox. Next: check names against Roblox's API list.
- `purse`, `thumbs` and `save` specs still lean on the example game (its levels, its HOW TO page, 0 starting cash). Next: give them a small game of their own.
- `src/shared/Meshes.luau` has no test of its own; `tools/bot.luau` knows the example's word COLLECT.
- With saving switched off in Studio, a test starts after about 15 seconds of tries.
- Four small type warnings from luau-lsp; no type check in `check.sh` yet.
- Not in the kit: a store for Robux, pets, trading, leaderboards. A part moves in once two games need it.
