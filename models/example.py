"""An example of a game's model file: a wooden crate with bevelled planks and metal corners.

     python3 -I models/example.py [name ...]     writes models/out/Crate.glb, Crate.png and pieces.json
"""
import importlib.util
import pathlib
import sys

spec = importlib.util.spec_from_file_location("build", pathlib.Path(__file__).with_name("build.py"))
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)

PALETTE = {
    "plank": ((150, 112, 72), "WoodPlanks"), "frame": ((104, 74, 48), "Wood"), "iron": ((92, 90, 96), "Metal"),
}
ROWS = (-0.98, 0, 0.98)  # middles of three planks side by side
ENDS = (-1.6, 1.6)


def walls():
    """Three planks a side, with a gap between them; the lid has three too. The floor is never seen, so it has none."""
    front = [b.box("plank", 3.0, 0.92, 0.2, 0, 1.6 + y, z, 0.06) for y in ROWS for z in (-1.5, 1.5)]
    side = [b.box("plank", 0.2, 0.92, 3.0, x, 1.6 + y, 0, 0.06) for y in ROWS for x in (-1.5, 1.5)]
    lid = [b.box("plank", 0.92, 0.2, 3.0, x, 3.1, 0, 0.06) for x in ROWS]
    return front + side + lid


def posts():
    return [b.box("frame", 0.34, 3.2, 0.34, x, 1.6, z, 0.07) for x in ENDS for z in ENDS]


def corners():
    """A metal shoe on each of the eight corners, with a stud facing the player."""
    shoes = [b.box("iron", 0.55, 0.55, 0.55, x, y, z, 0.1) for x in ENDS for y in (0.24, 2.96) for z in ENDS]
    studs = [b.disc("iron", 0.18, 0.1, x, y, 1.9, 5) for x in ENDS for y in (0.24, 2.96)]
    return shoes + studs


MODELS = {"Crate": walls() + posts() + corners()}

if __name__ == "__main__":
    b.main(MODELS, PALETTE, sys.argv[1:])
