# Models

How a model is made and gets into the game. Once: `npm install` in this folder (gets Sculta).

1. Copy `example.py` to `<game>.py`: a PALETTE of materials and a MODELS list of solids, built with the helpers in `build.py`.
2. `python3 -I models/<game>.py [name]` writes `out/<name>.glb`, a picture `out/<name>.png` and `out/pieces.json`. Look at the picture.
3. **Ask the owner before any upload.**
4. `python3 -I models/payload.py` writes `out/meshdata.rbxmx`. Copy it into Studio's `content/gamekit/`.
5. Run `tools/upload.luau` in Studio (Edit). Repeat until `total` equals the number of meshes. Save the place: it keeps the ids.
6. Save the returned JSON as `out/dump.json`, then `python3 -I models/pack.py models/out/dump.json`.
7. In the game: `if not Meshes.place(model, cframe, "Name") then` build it from parts. `place` can wait while meshes download.

Moving pieces: `moving("Spin", material, ...)` makes its own mesh, tagged "Spin"; the game's client moves it.
The 3D importer is not used: it crashes the owner's PC.
