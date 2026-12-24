"""Mesh data as StringValues, so tools/upload.luau can upload without Studio's 3D importer (it crashes the PC).

     python3 -I models/payload.py [out.rbxmx [Model__piece ...]]     all meshes, or only the ones named
"""
import hashlib
import importlib.util
import json
import pathlib
import struct
import sys
from xml.sax.saxutils import escape

spec = importlib.util.spec_from_file_location("pack", pathlib.Path(__file__).with_name("pack.py"))
pack = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pack)
FORMATS = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}


def values(doc, blob, index):
    acc = doc["accessors"][index]
    view = doc["bufferViews"][acc["bufferView"]]
    count = acc["count"] * (3 if acc["type"] == "VEC3" else 1)
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    return struct.unpack_from(f"<{count}{FORMATS[acc['componentType']]}", blob, start)


def mesh(doc, blob, node):
    """Positions centred on the mesh's own box, as a MeshPart draws them."""
    first = doc["meshes"][node["mesh"]]["primitives"][0]
    points = values(doc, blob, first["attributes"]["POSITION"])
    middle = [(min(points[i::3]) + max(points[i::3])) / 2 for i in range(3)]
    return {"v": [round(p - middle[i % 3], 4) for i, p in enumerate(points)],
            "n": [round(n, 3) for n in values(doc, blob, first["attributes"]["NORMAL"])],
            "i": values(doc, blob, first["indices"])}


def item(name, data):
    text = json.dumps(data, separators=(",", ":"))
    # The key changes with the shape, so a rebuilt model is uploaded again and an unchanged one is not.
    key = f"{name}_{hashlib.sha1(text.encode()).hexdigest()[:8]}"
    return (f'<Item class="StringValue"><Properties><string name="Name">{name}</string>'
            f'<string name="Value">{escape(json.dumps({**data, "key": key}, separators=(",", ":")))}</string></Properties></Item>')


def items(wanted):
    for model, pieces in pack.book().items():
        doc, blob = pack.read(pack.OUT / f"{model}.glb")
        for piece in pieces:
            name = f"{model}__{piece['name']}"
            if not wanted or name in wanted:
                node = next(n for n in doc["nodes"] if n.get("name") == piece["name"])
                yield item(name, mesh(doc, blob, node))


def write(path, wanted=()):
    folder = '<Item class="Folder"><Properties><string name="Name">MeshData</string></Properties>'
    pathlib.Path(path).write_text(f'<roblox version="4">{folder}{"".join(items(set(wanted)))}</Item></roblox>')


if __name__ == "__main__":
    target = sys.argv[1] if sys.argv[1:] else pack.OUT / "meshdata.rbxmx"
    write(target, sys.argv[2:])
    print(f"wrote {target}")
