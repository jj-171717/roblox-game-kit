"""The way from a built model to Meshes.luau, on a tiny hand-written glb, and the example if Sculta is installed."""
import contextlib
import io
import json
import struct
import tempfile
import unittest
import xml.etree.ElementTree as XML
from pathlib import Path
from unittest.mock import patch

import build
import example
import payload

pack = payload.pack
PIECE = {"name": "plank", "color": [1, 2, 3], "material": "Wood", "motion": "", "size": [2.0, 4.0, 0.0], "offset": [0, 1, 0]}


def glb(path):
    """One triangle, 2 wide and 4 high."""
    blob = struct.pack("<9f", 0, 0, 0, 2, 0, 0, 0, 4, 0) + struct.pack("<9f", *[0, 0, 1] * 3) + struct.pack("<3H", 0, 1, 2) + b"\0\0"
    views = [{"byteOffset": o, "byteLength": n} for o, n in ((0, 36), (36, 36), (72, 6))]
    accessors = [{"bufferView": i, "componentType": kind, "count": 3, "type": shape}
                 for i, (kind, shape) in enumerate([(5126, "VEC3"), (5126, "VEC3"), (5123, "SCALAR")])]
    primitive = {"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2}
    text = json.dumps({"bufferViews": views, "accessors": accessors, "meshes": [{"primitives": [primitive]}],
                       "nodes": [{"name": "plank", "mesh": 0}]}).encode()
    text += b" " * (-len(text) % 4)
    head = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob))
    path.write_bytes(head + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


class PackTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.out = Path(folder.name)
        self.target = self.out / "Meshes.luau"
        for name, value in (("OUT", self.out), ("TARGET", self.target)):
            patcher = patch.object(pack, name, value)
            patcher.start()
            self.addCleanup(patcher.stop)
        glb(self.out / "Box.glb")
        (self.out / "pieces.json").write_text(json.dumps({"Box": [PIECE]}))
        self.target.write_text("before\n" + pack.BEGIN + "old\n" + pack.END + "after\n")

    def test_payload(self):
        payload.write(self.out / "data.rbxmx")
        item = XML.parse(self.out / "data.rbxmx").getroot().find("Item/Item/Properties")
        data = json.loads(item.find("string[@name='Value']").text)
        self.assertEqual(item.find("string[@name='Name']").text, "Box__plank")
        self.assertEqual(data["v"], [-1, -2, 0, 1, -2, 0, -1, 2, 0])
        self.assertEqual(data["i"], [0, 1, 2])
        self.assertTrue(data["key"].startswith("Box__plank_"))

    def test_fill(self):
        good = {"name": "Box__plank", "mesh": "rbxassetid://7", "size": PIECE["size"]}
        with contextlib.redirect_stdout(io.StringIO()):
            pack.fill({"dump": [good]})
        text = self.target.read_text()
        self.assertTrue(text.startswith("before\n" + pack.BEGIN) and text.endswith(pack.END + "after\n"))
        self.assertIn('Meshes.pieces["Box"]', text)
        self.assertIn('mesh = "rbxassetid://7", color = Color3.fromRGB(1, 2, 3), material = Enum.Material.Wood', text)
        for reason, bad in [("missing", []), ("repeated", [good, good]), ("size", [dict(good, size=[9, 4, 0])])]:
            with self.assertRaisesRegex(SystemExit, reason):
                pack.fill(bad)
        self.assertEqual(self.target.read_text(), text)


@unittest.skipUnless(build.CLI.exists(), "npm install in models/ for this one")
class ExampleTest(unittest.TestCase):
    def test_crate(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            pieces = build.build("Crate", example.MODELS["Crate"], example.PALETTE, Path(folder))
            self.assertLess(build.triangles(build.read(Path(folder, "Crate.glb"))), 1500)
        self.assertEqual([p["name"] for p in pieces], ["plank", "frame", "iron"])


if __name__ == "__main__":
    unittest.main()
