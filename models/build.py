"""The shape helpers and the writer for a game's models, in Sculta. See README.md and example.py.

Coordinates are Roblox ones: x right, y up, +z towards the player. Sizes are in studs.
A model is a list of solids (material, sculta expression[, motion]). Sculta cannot export animation,
so anything that moves is its own mesh, centred on the point it turns about, and the game moves it by its tag.
"""
import json
import pathlib
import struct
import subprocess

HERE = pathlib.Path(__file__).parent
CLI = HERE / "node_modules/sculta-3d/bin/sculta.mjs"
OUT = HERE / "out"
SHINY = ("Metal", "Foil", "CorrodedMetal", "DiamondPlate")


def at(x, y, z):
    return f"at=({x},{-z},{y})"


def box(mat, w, h, d, x, y, z, soft=0.08):
    edge = f" | bevel(all, {soft})" if soft else ""
    return mat, f"box({w},{d},{h}, {at(x, y, z)}){edge}"


def drum(mat, width, h, x, y, z, segs=20, top=None):
    """An upright drum, or a cone when `top` gives the width up there."""
    if top is None:
        return mat, f"cyl({width / 2},{h}, segs={segs}, {at(x, y, z)})"
    return mat, f"cone({width / 2},{top / 2},{h}, segs={segs}, {at(x, y, z)})"


def disc(mat, width, depth, x, y, z, segs=20):
    """A drum facing the player."""
    return mat, f"cyl({width / 2},{depth}, segs={segs}, axis=y, {at(x, y, z)})"


def ball(mat, width, x, y, z):
    return mat, f"icosphere({width / 2}, subdiv={2 if width > 0.9 else 1}, {at(x, y, z)})"


def cog(mat, teeth, width, depth, x, y, z):
    module = round(width / (teeth + 2), 3)
    return mat, f"gear({teeth}, module={module}, h={depth}) | rot(90,0,0) | move({x},{-z},{y})"


def tube(mat, r, *points):
    path = ",".join(f"({x},{-z},{y})" for x, y, z in points)
    return mat, f"tube([{path}], r={r})"


def ring(mat, big, small, x, y, z):
    return mat, f"torus({big},{small}, segs=20, rings=6, {at(x, y, z)})"


def moving(motion, mat, *exprs):
    """One mesh that turns about its own middle. The pieces must balance round that middle."""
    return mat, "union([" + ",".join(e if isinstance(e, str) else e[1] for e in exprs) + "])", motion


def tilted(mat, w, h, d, x, y, z, turn=0, lean=0):
    """A box turned `turn` degrees about z and leaned `lean` about x."""
    return mat, f"box({w},{d},{h}) | rot({lean},0,0) | rot(0,{-turn},0) | move({x},{-z},{y})"


def spokes(count, w, h, d, reach, x, y, z, lean=0):
    """`count` arms round a hub, facing the player."""
    step = 360 / count
    return [f"box({w},{d},{h}, at=({reach},0,0)) | rot({lean},0,0) | rot(0,{step * k},0) | move({x},{-z},{y})"
            for k in range(count)]


def dome(mat, width, h, x, y, z):
    return mat, f"icosphere({width / 2}, subdiv=2) | scale(1,1,{2 * h / width}) | move({x},{-z},{y})"


def grouped(solids):
    """Still solids share a mesh per material; every moving one keeps its own."""
    groups = {}
    for index, (mat, _, *motion) in enumerate(solids):
        key = (mat, f"{mat}_{motion[0]}{index}", motion[0]) if motion else (mat, mat, "")
        groups.setdefault(key, []).append(f"_s{index}")
    return groups


def script(solids, palette):
    lines = [f"_s{index} = {solid[1]}" for index, solid in enumerate(solids)]
    for (mat, name, _), names in grouped(solids).items():
        rgb, material = palette[mat]
        color = ",".join(f"{c / 255:.3f}" for c in rgb)
        metal, rough = (0.8, 0.35) if material in SHINY else (0, 0.65)
        lines.append(f'{name} = union([{",".join(names)}]) | mat("{name}", color=({color}), metallic={metal}, roughness={rough})')
    return "\n".join(lines)


def run(source, *args):
    command = ["node", str(CLI), "eval", "--scene", "--smooth", "40", *args]
    done = subprocess.run(command, input=source, capture_output=True, text=True, cwd=HERE)
    if done.returncode:
        raise SystemExit(f"{args}\n{done.stdout[-1500:]}\n{done.stderr[-1500:]}")


def read(glb):
    raw = glb.read_bytes()
    return json.loads(raw[20:20 + struct.unpack("<I", raw[12:16])[0]])


def triangles(doc):
    return sum(doc["accessors"][p["indices"]]["count"] // 3 for m in doc["meshes"] for p in m["primitives"])


def bounds(doc, name):
    """Size and middle of one named mesh, in studs. Exported nodes carry no turn or scale, only a shift."""
    node = next(n for n in doc["nodes"] if n.get("name") == name)
    assert "rotation" not in node and "scale" not in node and "matrix" not in node, name
    primitives = doc["meshes"][node["mesh"]]["primitives"]
    assert len(primitives) == 1, f"{name}: payload.py reads only one primitive"
    ends = doc["accessors"][primitives[0]["attributes"]["POSITION"]]
    shift = node.get("translation", [0, 0, 0])
    size = [round(h - l, 3) for l, h in zip(ends["min"], ends["max"])]
    return size, [round((h + l) / 2 + m, 3) for l, h, m in zip(ends["min"], ends["max"], shift)]


def rows(doc, solids, palette):
    for mat, name, motion in grouped(solids):
        size, offset = bounds(doc, name)
        rgb, material = palette[mat]
        yield {"name": name, "color": list(rgb), "material": material, "motion": motion, "size": size, "offset": offset}


def build(name, solids, palette, out=OUT):
    """Writes out/<name>.glb and .png, and returns what pieces.json keeps of it."""
    out.mkdir(exist_ok=True)
    glb = out.resolve() / f"{name}.glb"
    run(script(solids, palette), "--out", str(glb), "--render", str(glb.with_suffix(".png")), "--view", "iso")
    doc = read(glb)
    print(f"{name:16} {triangles(doc):5} tris {glb.stat().st_size:7} bytes")
    return list(rows(doc, solids, palette))


def main(models, palette, names=(), out=OUT):
    """`models`: {name: solids}. `palette`: {material: ((r, g, b), "Roblox material")}. No names builds all."""
    out.mkdir(exist_ok=True)
    book = out / "pieces.json"
    pieces = json.loads(book.read_text()) if book.exists() else {}
    for name in names or models:
        pieces[name] = build(name, models[name], palette, out)
        book.write_text(json.dumps(pieces, indent=1))
