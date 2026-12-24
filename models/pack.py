"""Puts the ids of the uploaded meshes into src/shared/Meshes.luau, between its markers.

     python3 -I models/pack.py dump.json     dump.json: what tools/upload.luau returned
"""
import json
import pathlib
import struct
import sys

HERE = pathlib.Path(__file__).parent
OUT = HERE / "out"
TARGET = HERE.parent / "src/shared/Meshes.luau"
BEGIN, END = "-- BEGIN imported (models/pack.py)\n", "-- END imported\n"


def book():
    return json.loads((OUT / "pieces.json").read_text())


def read(glb):
    raw = glb.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + size]), raw[28 + size:]


def found(dump):
    """The uploaded mesh of every piece in pieces.json, or a plain reason why not."""
    wanted = {f"{model}__{p['name']}": p for model, pieces in book().items() for p in pieces}
    parts = {}
    for part in dump:
        name = part["name"]
        if name not in wanted or name in parts:
            raise SystemExit(f"unknown or repeated mesh: {name}")
        if any(abs(a - b) > 0.05 for a, b in zip(part["size"], wanted[name]["size"])):
            raise SystemExit(f"{name}: size {part['size']}, wanted {wanted[name]['size']} (built again since the upload?)")
        parts[name] = part
    if missing := sorted(set(wanted) - set(parts)):
        raise SystemExit(f"missing {len(missing)} meshes, run the upload again: {missing[:8]}")
    return parts


def vector(values):
    return f"Vector3.new({', '.join(map(str, values))})"


def row(piece, mesh):
    motion = f', motion = "{piece["motion"]}"' if piece["motion"] else ""
    return (f'\t{{ mesh = "{mesh}", color = Color3.fromRGB({", ".join(map(str, piece["color"]))}), '
            f'material = Enum.Material.{piece["material"]}, size = {vector(piece["size"])}, offset = {vector(piece["offset"])}{motion} }},\n')


def entry(model, pieces, parts):
    rows = [row(piece, parts[f"{model}__{piece['name']}"]["mesh"]) for piece in pieces]
    return f'Meshes.pieces["{model}"] = {{\n{"".join(rows)}}}\n'


def fill(dump):
    parts = found(dump["dump"] if isinstance(dump, dict) else dump)
    table = BEGIN + "".join(entry(model, pieces, parts) for model, pieces in book().items()) + END
    head, rest = TARGET.read_text().split(BEGIN)
    TARGET.write_text(head + table + rest.split(END)[1])
    print(f"filled {TARGET.name} with {len(parts)} meshes")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    fill(json.loads(pathlib.Path(sys.argv[1]).read_text()))
