"""Item icons for the buildings and the rover: squat, simplified models, as vanilla draws its own.

    blender -b --factory-startup --python art/icons/building_icons.py -- OUT_DIR [name ...]
Then art/icons/grade.py. The materials, light and parts here follow README.md's rules for buildings.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from icon_studio import Mesh, ball, blades, crumbs, head, leaf, lin, link, lump, petals, studio, tube  # noqa: E402

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def rot(axis, deg):
    return Matrix.Rotation(math.radians(deg), 3, axis)


# ------------------------------------------------------------------------------------ materials
def paint(dark, light, scale=5, rough=.55, edge=.55, wear="#e4dccb", metal=.0, radius=.03, bump=.15, glow=0.0):
    """Mottled paint, stone or metal. Edges are rounded in shading and worn pale; corners gather dirt."""
    m = bpy.data.materials.new("paint")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
    at = n.new("ShaderNodeAttribute")
    at.attribute_name = "col"
    if glow:
        l.new(at.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = glow
        b.inputs["Base Color"].default_value = (0, 0, 0, 1)
        return m
    geo = n.new("ShaderNodeNewGeometry")
    nz = n.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = scale, 6
    tc = n.new("ShaderNodeTexCoord")
    l.new(tc.outputs["Object"], nz.inputs["Vector"])
    rp = n.new("ShaderNodeValToRGB")
    e = rp.color_ramp.elements
    e[0].position, e[1].position = .36, .62
    e[0].color, e[1].color = (*lin(dark), 1), (*lin(light), 1)
    l.new(nz.outputs["Fac"], rp.inputs["Fac"])

    def mix(mode, fac, a, c):
        x = n.new("ShaderNodeMixRGB")
        x.blend_type = mode
        for v, s in ((fac, x.inputs[0]), (a, x.inputs[1]), (c, x.inputs[2])):
            if isinstance(v, bpy.types.NodeSocket):
                l.new(v, s)
            else:
                s.default_value = v
        return x.outputs["Color"]

    def ramp(v, lo, hi, a, c):
        x = n.new("ShaderNodeMapRange")
        for i, val in enumerate((lo, hi, a, c), 1):
            x.inputs[i].default_value = val
        l.new(v, x.inputs[0])
        return x.outputs[0]

    out = mix("MULTIPLY", 1.0, rp.outputs["Color"], at.outputs["Color"])
    if edge:                                         # soot and damp, streaking down
        stretch = n.new("ShaderNodeMapping")
        stretch.inputs["Scale"].default_value = (5.5, 5.5, 1.5)
        l.new(tc.outputs["Object"], stretch.inputs["Vector"])
        gr = n.new("ShaderNodeTexNoise")
        gr.inputs["Scale"].default_value, gr.inputs["Detail"].default_value = 1, 7
        l.new(stretch.outputs["Vector"], gr.inputs["Vector"])
        out = mix("MULTIPLY", ramp(gr.outputs["Fac"], .46, .68, 0, .8), out, (.20, .15, .11, 1))
    ao = n.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = .22
    ao.samples = 8
    out = mix("MULTIPLY", ramp(ao.outputs["AO"], .85, .30, 0, .9), out, (.10, .08, .07, 1))
    bv = n.new("ShaderNodeBevel")
    bv.inputs["Radius"].default_value = radius
    bv.samples = 8
    dot = n.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    l.new(bv.outputs["Normal"], dot.inputs[0])
    l.new(geo.outputs["True Normal"], dot.inputs[1])
    ab = n.new("ShaderNodeMath")
    ab.operation = "ABSOLUTE"
    l.new(dot.outputs["Value"], ab.inputs[0])
    out = mix("MIX", ramp(ab.outputs[0], .985, .88, 0, edge), out, (*lin(wear), 1))
    l.new(out, b.inputs["Base Color"])
    bp = n.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = bump, .03
    l.new(nz.outputs["Fac"], bp.inputs["Height"])
    l.new(bv.outputs["Normal"], bp.inputs["Normal"])
    l.new(bp.outputs["Normal"], b.inputs["Normal"])
    return m


def steam():
    """White, as thick as the part's colour says."""
    m = bpy.data.materials.new("steam")
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    at, clear, white, both, out = (n.new("ShaderNode" + t) for t in ("Attribute", "BsdfTransparent", "Emission", "MixShader", "OutputMaterial"))
    at.attribute_name = "col"
    white.inputs["Color"].default_value = (.86, .92, .90, 1)
    l.new(at.outputs["Fac"], both.inputs[0])
    l.new(clear.outputs[0], both.inputs[1])
    l.new(white.outputs[0], both.inputs[2])
    l.new(both.outputs[0], out.inputs[0])
    return m


MATERIALS = {
    "steel": lambda: paint("#4c5256", "#888e90", metal=.25, rough=.42),
    "dark": lambda: paint("#24272a", "#4a4e50", edge=.45, wear="#a8a69c"),
    "pale": lambda: paint("#a3a094", "#cfcbbd", edge=.4, wear="#eeeadc", rough=.5),
    "vane": lambda: paint("#a3a5a1", "#cbcac1", 4, .5, 0),
    "roboport": lambda: paint("#676461", "#a39f9a", 5, .7, .5, "#ded8d0"),                 # vanilla's roboport: a warm grey, before grade.py adds colour
    "blue": lambda: paint("#34506a", "#6288a4", edge=.6, wear="#c8d4d8"),
    "rust": lambda: paint("#5c3420", "#94583a", edge=.45, wear="#d8b090"),
    "copper": lambda: paint("#8a4422", "#cc7a44", edge=.5, wear="#f0c098", metal=.2, rough=.45),
    "orange": lambda: paint("#a84a08", "#e27c14", edge=.6, wear="#ffe0b0", rough=.4),
    "yellow": lambda: paint("#844c02", "#d48806", edge=.45, wear="#ffd888", rough=.45),   # vanilla's car and tank
    "plate": lambda: paint("#b8b8b8", "#ffffff", 6, .5, .5, "#dccbb4", metal=.15),        # any colour of old steel
    "sheet": lambda: paint("#cdc9c0", "#ffffff", 2.2, .5, 0, bump=.05),                    # a wide pressed lid: calm, no soot
    "slurry": lambda: paint("#16110a", "#30260f", 7, .12, 0),
    "red": lambda: paint("#4e100a", "#98251a", edge=.45, wear="#e0a890", rough=.4),
    "enamel": lambda: paint("#6a160d", "#8e2417", 2.4, .38, .35, "#dc9c84", bump=.05),       # a train's calm, greasy paint
    "teal": lambda: paint("#1c4f42", "#3d8f78", edge=.5, wear="#c4e4d4", rough=.4),
    "wood": lambda: paint("#5c3010", "#a5662c", 4, .75, .55, "#f0c890"),
    "orange wood": lambda: paint("#8a4806", "#cc7c10", 4, .75, .4, "#f0b060"),              # the small electric pole's
    "rail": lambda: paint("#9a9c9c", "#d2d2ce", edge=.3, wear="#f4f2ec", metal=.2, rough=.4),
    "knob": lambda: paint("#d4d2ca", "#f6f4ee", edge=.2, wear="#ffffff", rough=.35, bump=0),
    "aged wood": lambda: paint("#756a5a", "#b3a893", 4, .75, .4, "#dcd6c8"),
    "stone": lambda: paint("#6e6450", "#aa9e80", 7, .9, .35, "#efe6cc", bump=.4),
    "concrete": lambda: paint("#7c745f", "#b0a688", 6, .85, .5, "#efe8d4", bump=.3),
    "cast": lambda: paint("#a29a88", "#d6cfbd", 6, .8, .25, "#f4eee0", bump=.12),       # clean cast concrete
    "rubber": lambda: paint("#1a1a1a", "#38362f", edge=.4, wear="#8a8474", rough=.8),
    "cell": lambda: paint("#16264a", "#2c4880", 4, .3, .25, "#8ea6c8"),
    "soil": lambda: paint("#2c1c10", "#5a3c22", 8, .95, 0),
    "glass": lambda: paint("#c4c4c0", "#f4f4f0", 3, .34, .02, bump=0),
    "pane": lambda: paint("#b4b8b8", "#f4f4f0", 4, .7, .02, bump=0),        # a solar cell: it does not glare
    "bloom": lambda: paint("#dcdcdc", "#ffffff", 9, .5, 0, bump=0),
    "glow": lambda: paint("", "", glow=1.0),
    "mist": lambda: steam(),
}


class Kit:
    """Parts gathered by material."""
    def __init__(self):
        self.m = {}

    def __getitem__(self, mat):
        return self.m.setdefault(mat, Mesh())

    def box(self, mat, at, size, R=None, colour=(1, 1, 1)):
        v = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * size
        self[mat].add(v @ np.array(R or Matrix.Identity(3)).T + np.array(at),
                      [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], colour)

    def cyl(self, mat, a, b, r, r1=None, n=28, colour=(1, 1, 1)):
        a, b, r1 = Vector(a), Vector(b), r if r1 is None else r1
        R = (b - a).to_track_quat("Z", "Y").to_matrix()
        ring = [Vector((math.cos(t), math.sin(t), 0)) for t in np.linspace(0, math.tau, n, False)]
        v = [a + R @ (p * r) for p in ring] + [b + R @ (p * r1) for p in ring]
        self[mat].add(v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] +
                      [tuple(range(n))[::-1], tuple(range(n, 2 * n))], colour)

    def ball(self, mat, at, r, colour=(1, 1, 1)):
        v, f = ball(3)
        self[mat].add(v * np.asarray(r) + np.array(at), f, colour)

    def ring(self, mat, at, r, thick, R=None, colour=(1, 1, 1), n=40):
        R = R or Matrix.Identity(3)
        tube(self[mat], [Vector(at) + R @ Vector((math.cos(t) * r, math.sin(t) * r, 0))
                         for t in np.linspace(0, math.tau, n + 1)], thick, colour)

    def tube(self, mat, pts, r, colour=(1, 1, 1), sides=12):
        tube(self[mat], pts, r, colour, sides)

    def lathe(self, mat, profile, n=96, colour=None):
        """Spin (radius, height) points about the z axis; `colour` takes angle and height."""
        m = len(profile)
        v = [(math.cos(a) * r, math.sin(a) * r, z) for a in np.linspace(0, math.tau, n, False) for r, z in profile]
        c = (1, 1, 1) if colour is None else [colour(a, z) for a in np.linspace(0, math.tau, n, False) for _, z in profile]
        self[mat].add(v, [(i * m + j, (i + 1) % n * m + j, (i + 1) % n * m + j + 1, i * m + j + 1)
                          for i in range(n) for j in range(m - 1)], c)

    def slab(self, mat, left, right, z0, z1, colour=(1, 1, 1)):
        """A flat bar of any outline: two edges, joined point to point, from z0 up to z1."""
        n = len(left)
        v = [(*p, z) for z in (z0, z1) for side in (left, right) for p in side]
        f = []
        for i in range(n - 1):
            a, b, c, d = i, i + 1, n + i, n + i + 1
            f += [(a, b, d, c), (2 * n + a, 2 * n + c, 2 * n + d, 2 * n + b),
                  (a, 2 * n + a, 2 * n + b, b), (c, d, 2 * n + d, 2 * n + c)]
        f += [(0, n, 3 * n, 2 * n), (n - 1, 3 * n - 1, 4 * n - 1, 2 * n - 1)]
        self[mat].add(v, f, colour)

    def build(self, turn=0.0):
        for name, mesh in self.m.items():
            mat = MATERIALS[name]()
            ob = mesh.build(name, mat, False)
            ob.rotation_euler.z = math.radians(turn)
            smooth = name in ("bloom", "glass", "glow")
            ob.data.polygons.foreach_set("use_smooth", [smooth] * len(ob.data.polygons))


def ivy(rng, k, spots, dark="#3f5c10", light="#b4cc44"):
    for x, y, z, r in spots:
        v, f = lump(rng, (x, y, z), (r, r, r * .9), .3, 1.8, 3)
        k["bloom"].add(v, f, lin("#3c5410"))
        blades(rng, k["bloom"], (x, y, z), (r, r, r * .9), int(700 * r), .13, .045, dark, light)


def lens(k, at, w, h, R, frame, bar=.075, eye=0):
    """The sun-tracking Fresnel lens: a pale, milky sheet cut with bold rings, the sun caught in its middle. `eye`: the size of a bull's eye, and rings that narrow outward."""
    n = 180 if eye else 90
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
    p = np.stack([u * w / 2, np.full_like(u, -.03), v * h / 2], -1).reshape(-1, 3)
    d = np.hypot(u * w / h, v).ravel()               # rings round the middle, five to the frame
    q = (u * .5 - v * .6).ravel()
    turn = np.where(d < eye, d / max(eye, 1e-6) * .5, .5 + (d - eye) * 2.5 + (d - eye) ** 2 * .8) if eye else d * 3.1
    ring = .5 + .5 * np.cos(turn * math.tau)
    c = np.outer(.62 + .38 * ring - .10 * q, np.array(lin("#8fa9a9")))
    c *= (1 - .72 * np.clip((.22 - ring) / .22, 0, 1))[:, None]              # the dark groove between two rings
    if eye:                                                                  # glass, not pressed metal: flat between its lines, stones behind it, a piece of sky on it
        far = np.minimum(turn % 1, 1 - turn % 1) / np.gradient(turn.reshape(n, n), axis=0).__abs__().max()
        line, sunny = np.clip(1.6 - far / 1.3, 0, 1) * (d > eye * .9), np.clip((v * .75 - u * .65).ravel() / np.maximum(d, .1), -1, 1)
        rows = (v.ravel() + .10 * np.cos(turn * math.tau)) * 3.2                # courses, broken at every ring
        joint = np.minimum(rows % 1, 1 - rows % 1) < .10
        joint |= np.abs((u.ravel() * 2.6 + .5 * (np.floor(rows) % 2)) % 1 - .5) < .07
        c = np.outer(.80 - .10 * q, np.array(lin("#8fa9a9"))) * (1 - .38 * joint * np.clip(1.25 - d, 0, 1))[:, None]
        c *= (1 - .72 * line * (.75 - .25 * sunny))[:, None]
        beside = np.clip(1.4 - np.abs(np.where(turn % 1 < .5, turn % 1, 9) - .17) * 9, 0, 1) * np.clip(sunny, 0, 1) * (d > eye)
        c += np.outer(beside * .45, [1, 1, .95])
        sky = (u * .8 + v * .55).ravel()
        c += np.outer(((sky > .62) & (sky < 1.02) | (sky > .44) & (sky < .54)) * .22, [.80, .93, 1])
    c += np.outer(np.exp(-(d / .20) ** 2) * 1.1 + np.exp(-(d / .50) ** 2) * .22, [1, .86, .55])
    f = [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1) for i in range(n - 1) for j in range(n - 1)]
    k["glass"].add(p @ np.array(R).T + np.array(at), f, np.clip(c, 0, 1))
    at = Vector(at)
    k.box("dark", at + R @ Vector((0, .05, 0)), (w, .08, h), R)
    for s in (-1, 1):
        k.box(frame, at + R @ Vector((s * w / 2, 0, 0)), (bar, .14, h + bar), R)
        k.box(frame, at + R @ Vector((0, 0, s * h / 2)), (w + bar, .14, bar), R)
        for t in (-1, 1):
            k.ball(frame, at + R @ Vector((s * w / 2, -.08, t * h / 2)), .05)


def fire(k, at, w, h, bars=0):
    n = 24
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, n), indexing="ij")
    lick = v * 1.05 + .22 * np.sin(u * 7 + 1) * v + u * u * .55
    t = np.clip(lick, 0, 1).ravel()[:, None]
    hot, mid, cool = (np.array(lin(x)) for x in ("#fff3a8", "#ff9a18", "#b02a06"))
    c = np.where(t < .5, hot + (mid - hot) * t * 2, mid + (cool - mid) * (t * 2 - 1))
    p = np.stack([u * w / 2, np.zeros_like(u), v * h], -1).reshape(-1, 3) + np.array(at)
    k["glow"].add(p, [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1)
                      for i in range(n - 1) for j in range(n - 1)], c)
    for i in range(bars):
        x = at[0] + w * ((i + .5) / bars - .5)
        k.box("dark", (x, at[1] - .03, at[2] + h / 2), (.028, .03, h))


# ------------------------------------------------------------------------------------ icons
def planter_box(rng, k):
    """Weathered boards held by steel corners, brimming with a few big flowers. Square on, as chests are."""
    W, D, H = 2.0, 1.5, 1.0
    for i in range(3):
        z = H * (i + .5) / 3
        c = rng.uniform(.82, 1.12)
        for s in (-1, 1):
            k.box("wood", (0, s * D / 2, z), (W, .12, H / 3 - .03), None, (c, c, c))
            k.box("wood", (s * W / 2, 0, z), (.12, D, H / 3 - .03), None, (c, c, c))
    k.box("soil", (0, 0, H - .1), (W, D, .1))
    for x in (-1, 1):
        for y in (-1, 1):
            k.box("steel", (x * W / 2, y * D / 2, H / 2 + .02), (.26, .26, H + .06))
        for z in (.2, .8):
            k.ball("pale", (x * W / 2, -D / 2 - .14, z), .05)
    for s in (-1, 1):
        k.box("steel", (0, s * D / 2, H + .02), (W, .18, .09))
        k.box("steel", (s * W / 2, 0, H + .02), (.18, D, .09))
    for i in range(4):
        for j in range(3):                           # leafy cushions with a few broad leaves
            at = (-.72 + i * .48, -.44 + j * .42, H + .06)
            v, f = lump(rng, at, (.29, .27, .24), .25, 1.8, 3)
            k["bloom"].add(v, f, np.array(lin("#35520f")) * rng.uniform(.8, 1.2))
            blades(rng, k["bloom"], at, (.27, .25, .22), 16, .22, .085, "#35540f", "#7c9c30", .8)
    red, orange, cream, yellow = (("#c42a18", "#ea5038"), ("#dc7010", "#f29428"), ("#d8cfb4", "#f2ecd8"), ("#dca010", "#f4c62c"))
    for x, y, c in ((-.62, -.34, red), (.05, -.42, cream), (.70, -.28, orange), (-.32, .34, yellow), (.40, .36, red),
                    (-.88, .42, cream), (.92, .46, yellow)):
        head(rng, k["bloom"], "daisy", (x, y, H + .38), .30, *c, "#6a3408" if c is not cream else "#dca01c")
    return 0, 46


def rainwater_collector(rng, k):
    """A broad copper funnel over a stout round tank with a water gauge."""
    r, z0, n, tilt, tr = 1.16, 1.12, 8, rot("X", 9), .88

    def dish(a, q, h):
        return Vector((0, 0, z0)) + tilt @ Vector((math.cos(a) * q, math.sin(a) * q, h))
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        c = rng.uniform(.82, 1.12)
        v, m = [], 8
        for q, h in ((.26, .02), (r, .34)):
            v += [dish(a, q, h) for a in np.linspace(a0, a1, m)]
        k["copper"].add(v, [(j, j + 1, m + j + 1, m + j) for j in range(m - 1)], (c, c, c))
        k.tube("steel", [dish(a0, .26, .05), dish(a0, r, .37)], .034)
    k.ring("steel", dish(0, 0, .35), r, .09, tilt)
    k.cyl("copper", dish(0, 0, -.25), dish(0, 0, .12), .62, .70, colour=(.45, .45, .45))
    k.ring("steel", dish(0, 0, .05), .27, .06, tilt)
    k.cyl("dark", dish(0, 0, .03), dish(0, 0, .07), .24)
    k.cyl("glow", dish(0, 0, .07), dish(0, 0, .08), .17, colour=lin("#2f7ea8"))
    k.cyl("steel", (0, 0, .05), (0, 0, z0), tr, colour=(.72, .76, .78))
    for z in (.10, .90):
        k.ring("steel", (0, 0, z), tr + .01, .065)
    k.cyl("stone", (0, 0, -.08), (0, 0, .08), 1.04, .98)
    k.box("dark", (0, -tr, .50), (.42, .12, .66))
    k.box("glow", (0, -tr - .07, .42), (.24, .05, .42), None, lin("#2f9ad8"))
    k.box("glow", (0, -tr - .072, .64), (.24, .05, .05), None, lin("#a8dcf4"))
    k.tube("copper", [(-.70, -.50, .92), (-.90, -.66, .88), (-.98, -.72, .72), (-.98, -.72, .34), (-.94, -.86, .18),
                      (-.86, -1.06, .15)], .16, sides=20)
    k.ring("steel", (-.86, -1.07, .15), .17, .05, rot("X", 90))
    k.box("rust", (.62, -.66, .48), (.34, .05, .34), rot("Z", 43))
    return 0, 38


def insulator(k, at, s=1.0):
    x, y, z = at
    k.cyl("steel", at, (x, y, z + .14 * s), .05 * s)
    for i, r in enumerate((.13, .115, .09)):
        k.ball("pale", (x, y, z + (.15 + .09 * i) * s), (r * s, r * s, .062 * s))


def lamp_post_pole(rng, k):
    """As the small electric pole's icon: a tall orange pole in a blue iron sleeve, knobs on a pale rail; under the rail a hooded floodlight shines."""
    top = 2.78
    k.cyl("orange wood", (0, 0, .3), (0, 0, top), .185, .155, 16)
    k.cyl("blue", (0, 0, -.04), (0, 0, .56), .27, .25, 16)
    k.ring("blue", (0, 0, .56), .235, .065)
    k.ring("blue", (0, 0, .08), .27, .05)
    k.box("blue", (-.42, -.16, .0), (.62, .34, .10))
    k.tube("blue", [(-.62, -.16, .06), (-.2, -.06, .46)], .06)
    k.cyl("dark", (0, 0, top - .34), (0, 0, top - .2), .2)
    k.cyl("steel", (0, 0, top), (0, 0, top + .16), .19, .15)
    k.tube("rail", [(-.82, 0, top + .02), (.82, 0, top + .02)], .085)
    for s in (-1, 1):
        k.tube("dark", [(s * .50, -.02, top), (0, -.12, top - .36)], .045)
    for x, z, r in ((-.72, top + .08, 1.0), (.72, top + .08, 1.0), (0, top + .14, 1.1)):
        k.cyl("dark", (x, 0, z), (x, 0, z + .08 * r), .10 * r)
        k.ball("knob", (x, 0, z + .16 * r), (.155 * r, .155 * r, .12 * r))
        k.ball("knob", (x, 0, z + .31 * r), (.12 * r, .12 * r, .11 * r))
    R = rot("Z", -10) @ rot("X", -14)
    c = Vector((-.74, -.40, top - 1.0))
    k.tube("rail", [(0, 0, top - .46), (-1.12, -.24, top - .46)], .08)
    for x in (-1.08, -.38):
        k.tube("dark", [(x, -.24, top - .46), (x, -.30, top - .64)], .045)
    k.box("steel", c, (1.14, .30, .68), R)
    k.box("steel", c + R @ Vector((0, -.10, .38)), (1.26, .56, .11), R)
    n, w, h = 20, .98, .50                           # one frosted pane, brightest in the middle
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
    d = np.clip(np.sqrt(u ** 2 * .7 + v ** 2 * .8), 0, 1).ravel()[:, None]
    pts = np.stack([u * w / 2, np.full_like(u, -.16), v * h / 2], -1).reshape(-1, 3)
    k["glow"].add(pts @ np.array(R).T + np.array(c), [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1)
                                                      for i in range(n - 1) for j in range(n - 1)],
                  np.array(lin("#ffffff")) * (1 - d) ** .7 + np.array(lin("#d8c8a0")) * d ** .7)
    for x in (-.165, .165):
        k.box("dark", c + R @ Vector((x, -.17, 0)), (.035, .03, .52), R)
    ivy(rng, k, ((.17, -.12, .74, .16), (.19, -.10, 1.04, .12), (.27, -.16, .12, .19)), "#5c8418", "#c8d85c")
    return 14, 22


def lattice(k, mat, r0, r1, h, bays, t, brace):
    """A tapered four-legged tower with crossed braces."""
    def at(cx, cy, z):
        q = r0 + (r1 - r0) * z / h
        return Vector((cx * q, cy * q, z))
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    zs = [h * (1 - (1 - i / bays) ** 1.15) for i in range(bays + 1)]
    for c in corners:
        k.tube(mat, [at(*c, 0), at(*c, h)], t, sides=8)
    for a, b in (corners[:2], corners[1:3], (corners[3], corners[0])):    # not the far side: it only clutters
        for z0, z1 in zip(zs, zs[1:]):
            k.tube(mat, [at(*a, z0), at(*b, z1)], brace, sides=6)
            k.tube(mat, [at(*b, z0), at(*a, z1)], brace, sides=6)
            k.tube(mat, [at(*a, z1), at(*b, z1)], brace, sides=6)


def wind_pole(rng, k):
    """The big electric pole, cut short: worn pale rails for a crossarm, under an outsized rotor of four twisted blades."""
    h = 1.26
    lattice(k, "blue", .62, .26, h, 2, .092, .050)
    for x in (-1, 1):
        for y in (-1, 1):
            k.box("blue", (x * .62, y * .62, 0), (.26, .26, .14))
    for y in (-.17, .17):
        k.box("vane", (0, y, h), (2.0, .11, .15), colour=(.80, .76, .70))
    for s in (-1, 1):
        k.box("orange", (s * .97, 0, h - .01), (.11, .46, .17))
        k.box("orange", (s * .48, 0, h + .01), (.10, .30, .12))
        k.tube("blue", [(s * .84, 0, h - .05), (s * .24, 0, h - .42)], .055)
        insulator(k, (s * .80, 0, h + .07), 1.35)
    q, H, z0, n, m, turn = .62, 1.10, h + .22, 12, 5, -160
    for j in range(4):                                # as the building's: sheet blades that wind a quarter round
        v = []
        for i in range(n):
            t = i / (n - 1)
            for u in range(m):
                a = math.radians(turn + 90 * j + 92 * t + (u / (m - 1) - .5) * 60)
                v.append(Vector((math.cos(a) * q, math.sin(a) * q, z0 + H * t)))
        k["vane"].add(v, [(i * m + u, i * m + u + 1, (i + 1) * m + u + 1, (i + 1) * m + u) for i in range(n - 1) for u in range(m - 1)],
                      ((1, .95, .84), (.66, .70, .74))[j % 2])
        for z, more in ((z0 - .02, 0), (z0 + H, 92)):
            a = math.radians(turn + 90 * j + more)
            k.tube("steel", [(0, 0, z), (math.cos(a) * q, math.sin(a) * q, z)], .045, sides=6)
    k.cyl("steel", (0, 0, h), (0, 0, z0 + H + .10), .075)
    k.cyl("blue", (0, 0, h + .04), (0, 0, h + .15), .30)
    k.cyl("orange", (0, 0, h + .15), (0, 0, h + .19), .20)
    k.cyl("steel", (0, 0, z0 + H + .02), (0, 0, z0 + H + .17), .13)
    return 14, 27


def rotor(k, hub, R, length, root, broad, spin, tip, whale=False, mat="vane"):
    """Three blades in the hub's own plane (R's columns: across, up, toward the wind)."""
    for b in range(3):
        a = math.radians(spin + 120 * b)
        d, s = Vector((math.sin(a), math.cos(a), 0)), Vector((math.cos(a), -math.sin(a), 0))
        n, m, v, c = 30, 5, [], []
        for i in range(n):
            t = i / (n - 1)
            w = root + (broad - root) * min(1, t / .22) if t < .22 else broad * (1 - .62 * ((t - .22) / .78) ** 1.3)
            w *= math.sqrt(max(.02, 1 - max(0, (t - .9) / .1) ** 2))
            bump = .05 * w * math.sin(t * 24) * (t > .3) if whale else 0
            for j in range(m):
                u = j / (m - 1)
                x = -w * .36 - bump * (1 - u) + u * (w + bump)
                p = d * (t * length) + s * x + Vector((0, 0, .05 * math.sin(math.pi * u) - x * .35 * (1 - t)))
                v.append(Vector(hub) + R @ p)
                c.append(lin("#e0561a") if t > tip else (1, 1, 1))
        k[mat].add(v, [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j)
                          for i in range(n - 1) for j in range(m - 1)], c)
    nose = Vector(hub) + R @ Vector((0, 0, .02))
    k.cyl("steel", nose - R @ Vector((0, 0, .18)), nose + R @ Vector((0, 0, .06)), .22)
    k.cyl("steel", nose + R @ Vector((0, 0, .06)), nose + R @ Vector((0, 0, .28)), .22, .07)


def facing(az, up=8):
    """A rotor's axes for a wind from azimuth `az` (0 = toward the viewer, positive to the left)."""
    a, e = math.radians(az), math.radians(up)
    n = Vector((-math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    x = Z.cross(n).normalized()
    return Matrix((x, n.cross(x), n)).transposed()


def pad(k, r, z=0):
    """A cast footing with steel corners, in place of the sprite's garden."""
    k.box("concrete", (0, 0, z - .10), (2 * r, 2 * r, .24), None, (.8, .8, .8))
    for x in (-1, 1):
        for y in (-1, 1):
            k.box("steel", (x * r, y * r, z - .10), (.20, .20, .28))


def wind_turbine(rng, k):
    """Riveted steel on splayed legs, cut short under a big rotor braced by stays: a gallery under a round hood with one blue plate."""
    pad(k, .70)
    top = 1.62
    for x in (-1, 1):
        for y in (-1, 1):
            k.tube("steel", [(x * .64, y * .64, 0), (x * .24, y * .24, .74)], .095, (1.0, 1.04, 1.02))
            k.box("dark", (x * .64, y * .64, .06), (.26, .26, .12))
    k.cyl("steel", (0, 0, .40), (0, 0, top), .36, .27, colour=(1.15, 1.2, 1.2))
    for z in (.44, .90):
        k.ring("steel", (0, 0, z), .37 - .09 * (z - .4), .05, colour=(1.2, 1.2, 1.2))
    k.cyl("dark", (0, 0, 1.22), (0, 0, 1.27), .50, .50)
    k.ring("yellow", (0, 0, 1.245), .50, .05)
    k.box("rust", (.44, -.66, .22), (.42, .34, .44))
    R = facing(24)
    n = R @ Z
    c = Vector((0, 0, top + .20))
    k.cyl("pale", c - n * .70, c + n * .34, .35, .35, 16)
    k.cyl("blue", c - n * .42, c - n * .06, .375, .375, 16, (1.25, 1.25, 1.2))
    for d in (-.42, -.06):
        k.cyl("dark", c + n * (d - .02), c + n * (d + .02), .385, .385, 16)
    hub = c + n * .52
    rotor(k, hub, R, 1.46, .15, .31, -14, .84)
    boom = hub + n * .42
    k.tube("steel", [hub, boom], .05)
    for b in range(3):
        a = math.radians(-14 + 120 * b)
        k.tube("steel", [boom, hub + R @ Vector((math.sin(a) * .88, math.cos(a) * .88, .03))], .022, sides=6)
    return 0, 24


def wind_turbine_2(rng, k):
    """A stout column of pale cast concrete, bare but for its casting grooves and a green door, a railed gallery, a closed pale pod with louvres, broad whale-fin blades."""
    k.cyl("concrete", (0, 0, -.22), (0, 0, .02), .92, .88, 14, (1.05, 1.05, 1.05))
    k.cyl("concrete", (0, 0, .02), (0, 0, .16), .74, .64, 24, (1.12, 1.12, 1.12))
    top = 1.70
    radius = lambda z: .60 - .22 * (z / top) ** .8
    joints = (.10, .52, .94, 1.34, top)
    for i, (a, b) in enumerate(zip(joints, joints[1:])):
        k.cyl("cast", (0, 0, a + .015), (0, 0, b - .015), radius(a), radius(b), 32, ((1, 1, 1), (.95, .95, .95), (1.02, 1.02, 1.02), (.97, .97, .97))[i])
    k.cyl("concrete", (0, 0, .02), (0, 0, top - .02), .55, .34, colour=(.62, .62, .62))        # what the grooves show
    d = Vector((math.sin(math.radians(-6)), -math.cos(math.radians(-6)), 0))
    k.box("teal", d * .57 + Vector((0, 0, .34)), (.26, .08, .46), colour=(1.3, 1.3, 1.3))
    k.cyl("steel", (0, 0, top - .14), (0, 0, top - .08), .56, .56, colour=(1.3, 1.3, 1.3))
    k.ring("yellow", (0, 0, top - .04), .56, .045)
    R = facing(24)
    n = R @ Z
    c = Vector((0, 0, top + .32))
    k.cyl("sheet", c - n * .80, c + n * .36, .40, .40, 20, (.70, .73, .70))
    for q in (-.44, -.02):
        k.cyl("steel", c + n * (q - .012), c + n * (q + .012), .408, .408, 20, (1.2, 1.2, 1.2))
    k.cyl("steel", c + n * .34, c + n * .40, .34, .34, 20, (1.2, 1.2, 1.2))
    rotor(k, c + n * .56, R, 1.56, .22, .50, 14, .84, True)
    k.box("teal", (.68, -.70, .16), (.50, .40, .46), colour=(1.35, 1.25, 1.3))
    for i in range(4):
        k.box("dark", (.50 + i * .12, -.91, .15), (.045, .03, .30))
    for i in range(3):
        insulator(k, (.53 + i * .15, -.70, .39), .8)
    return 0, 24


def timber_wind_turbine(rng, k):
    """Long silver staves held by dark iron hoops, as in a barrel, honey-coloured under the head: a boarded head with iron bands and a fin, wooden blades."""
    pad(k, .74)
    top = 1.74
    radius = lambda z: .60 - .27 * (z / top) ** .6
    k.cyl("dark", (0, 0, .02), (0, 0, top - .02), .52, .27)
    zs = np.linspace(.05, top, 6)
    for p in range(10):                              # few and broad: at 32 px each is a pixel and a half
        a0, a1 = (math.tau * (p + q) / 10 for q in (.09, .91))
        for i, (z0, z1) in enumerate(zip(zs, zs[1:])):
            v = [Vector((math.cos(a), math.sin(a), 0)) * radius(z) + Z * z for z in (z0, z1) for a in np.linspace(a0, a1, 7)]
            honey = i >= 3 or p in (8, 9, 0) or p == 7 and i in (1, 2)
            tone = (1.5, 1.05, 1.35, .9, 1.45, 1.15, 1.5, 1.2, 1.4, 1.0)[p] * (.95 if honey else 1.1)
            k["wood" if honey else "aged wood"].add(v, [(j, j + 1, j + 8, j + 7) for j in range(6)], (tone, tone, tone))
    for z in (.50, .95, 1.36):
        k.cyl("dark", (0, 0, z - .035), (0, 0, z + .035), radius(z) + .035, radius(z) + .035, colour=(1.5, 1.6, 1.7))
    k.cyl("steel", (0, 0, 0), (0, 0, .13), .74, .68, colour=(.62, .68, .72))
    R = facing(24)
    n = R @ Z
    c = Vector((0, 0, top + .27))
    k.box("wood", c - n * .24, (.66, .62, 1.16), R, (1.7, 1.6, 1.5))
    k.box("aged wood", c - n * .24 + R @ Y * .21, (.68, .24, 1.17), R, (1.35, 1.35, 1.3))
    for q in (-.70, -.24, .20):
        k.box("dark", c + n * q, (.72, .68, .08), R, (1.5, 1.6, 1.7))
    k.box("aged wood", c - n * 1.12 + R @ Y * .34, (.07, .80, .46), R, (1.3, 1.3, 1.25))
    rotor(k, c + n * .52, R, 1.52, .20, .40, -14, .86, mat="aged wood")
    k.box("steel", (.60, -.72, .20), (.44, .34, .42), None, (.75, .82, .86))
    return 0, 24


def solar_kiln(rng, k):
    """A kiln of a few fat stones that leans in, its mouth alight, under the lens."""
    H, foot, top = 1.42, (1.10, .56), (.68, .36)          # half width and depth, at the foot and at the top
    at = lambda z: [a + (b - a) * z / H for a, b in zip(foot, top)]
    v = [Vector((sx * (f[0] - .07), sy * (f[1] - .07), z)) for z, f in ((0, foot), (H - .03, top)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    k["dark"].add(v, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], (.6, .5, .4))
    rows = 4
    for face in ("front", "left", "right"):
        for i in range(rows):
            z = (i + .5) / rows * H
            w, d = at(z)
            edges = np.cumsum([0] + [1 + .28 * math.sin(2.3 * i + 1.9 * j) for j in range(5 if face == "front" else 2)])
            edges = edges / edges[-1] * 2 - 1
            for q0, q1 in zip(edges, edges[1:]):
                q, half = (q0 + q1) / 2, (q1 - q0) / 2 * .97
                if face == "front" and z < .72 and abs(q * w) < .36:
                    continue
                c = np.array(lin(rng.choice(["#cfc0a2", "#b9a98b", "#d9cbb0", "#c6b697", "#a99a80", "#cfc0a2", "#b9a98b", "#b98f6c"]))) * rng.uniform(.95, 1.35) * (.60 + .75 * (i + 1) / rows)
                size = H / rows * .485
                where, rad = {"front": ((q * w, -d, z), (half * w, .11, size)), "left": ((-w, q * d, z), (.11, half * d, size)), "right": ((w, q * d, z), (.11, half * d, size))}[face]
                k["stone"].add(*lump(rng, where, rad, .05, 1.6, 4, square=.66), c)
    k.box("dark", (0, -foot[1] - .02, .34), (.62, .12, .66))
    fire(k, (0, -foot[1] - .10, .10), .56, .58)
    for i in range(5):                               # the arch: five wedges on two jambs
        a = math.pi * (i + .5) / 5
        k["stone"].add(*lump(rng, (math.cos(a) * .40, -foot[1] - .10, .40 + math.sin(a) * .36), (.125, .11, .125), .05, 1.6, 4, square=.45), np.array(lin("#d3c4a6")) * rng.uniform(1.6, 1.9))
    for s in (-1, 1):
        k["stone"].add(*lump(rng, (s * .41, -foot[1] - .10, .22), (.12, .11, .19), .05, 1.6, 4, square=.6), np.array(lin("#cbbb9c")) * 1.6)
        k["stone"].add(*lump(rng, (s * .28, -foot[1] - .16, .02), (.27, .14, .08), .05, 1.6, 4, square=.6), np.array(lin("#b5a587")) * 1.5)
    k.cyl("steel", (.0, .0, H - .1), (0, 0, H + .40), .08)
    lens(k, (-.04, -.04, H + .42), 1.94, 1.30, rot("Z", 20) @ rot("Y", -10) @ rot("X", -30), "steel", .13, eye=.32)
    return 0, 30


def solar_furnace(rng, k):
    """A cut-down tank in blue enamel, strapped and riveted, with a glowing grate behind a pale studded door and a bigger lens."""
    H, r = .92, 1.02
    k.cyl("blue", (0, 0, 0), (0, 0, H), r + .03, r, 40, (1.15, 1.12, 1.1))
    k.cyl("steel", (0, 0, H), (0, 0, H + .16), r - .03, .45, 40)
    for z in (.07, H):
        k.ring("steel" if z > .5 else "rust", (0, 0, z), r + .03, .07 if z > .5 else .06)
    for a in range(200, 345, 18):                    # rivets round the front
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * (r + .04)
        for z in (.22, .72):
            k.ball("pale", d + Z * z, .035)
    k.box("rust", (-.69, -.78, .48), (.36, .05, .36), rot("Z", -42))
    R = Matrix.Identity(3)
    k.box("blue", (0, -1.00, .44), (1.06, .36, .90), R, (1.35, 1.3, 1.28))
    for s in (-1, 1):                                # the pale rim of the door
        k.box("pale", (s * .36, -1.19, .44), (.12, .08, .74), R, (1.25, 1.25, 1.25))
        k.box("pale", (0, -1.19, .44 + s * .33), (.84, .08, .12), R, (1.25, 1.25, 1.25))
        for z in (.20, .44, .68):
            k.ball("dark", (s * .36, -1.235, z), .032)
    k.box("dark", (0, -1.18, .44), (.62, .04, .56))
    fire(k, (0, -1.21, .18), .58, .50, 4)
    k.box("steel", (0, -1.26, .06), (1.0, .26, .12))
    k.tube("pale", [(1.0, .1, .95), (1.18, -.12, .92), (1.22, -.30, .70), (1.16, -.45, .30), (1.04, -.55, .15)], .11)
    k.ring("steel", (1.22, -.30, .70), .115, .04)
    k.cyl("steel", (0, 0, H), (0, 0, H + .5), .10)
    lens(k, (.06, -.22, H + .60), 2.06, 1.30, rot("Z", 20) @ rot("Y", -10) @ rot("X", -30), "steel", .13, eye=.32)
    return 0, 30


def solar_rover(rng, k):
    """The buggy three-quarters on, nose to the lower right like the car: fat tyres, golden wings and doors, the spray bar and the solar roof."""
    q = .47                                          # tyre radius

    def wheel(x, y):
        s = 1 if y > 0 else -1
        k.cyl("rubber", (x, y - .21, q), (x, y + .21, q), q, n=24)
        for i in range(12):
            a = math.tau * i / 12
            k.box("rubber", (x + math.cos(a) * q, y, q + math.sin(a) * q), (.09, .44, .13), rot("Y", -math.degrees(a)))
        k.cyl("steel", (x, y + s * .18, q), (x, y + s * .25, q), .27)
        k.cyl("dark", (x, y + s * .24, q), (x, y + s * .27, q), .17)
        k.cyl("steel", (x, y + s * .26, q), (x, y + s * .30, q), .09)
        ts = np.linspace(.35, math.pi - .35, 9)
        pts = [[Vector((x + math.cos(a) * u, y + w, q + math.sin(a) * u)) for a in ts] for u in (q + .09, q + .17) for w in (-.27, .27)]
        v, m = [p for row in pts for p in row], len(ts)
        f = [(a * m + i, a * m + i + 1, b * m + i + 1, b * m + i) for a, b in ((0, 1), (2, 3), (0, 2), (1, 3)) for i in range(m - 1)]
        f += [(e, m + e, 3 * m + e, 2 * m + e) for e in (0, m - 1)]
        k["yellow"].add(v, f)

    for x in (-.90, .90):
        k.tube("steel", [(x, -.70, q), (x, .70, q)], .09)
        for y in (-.74, .74):
            wheel(x, y)
    k.box("dark", (0, 0, .52), (2.2, .80, .30))
    k.box("yellow", (-.98, 0, .84), (.66, .84, .40))                  # nose
    k.box("dark", (-1.32, 0, .84), (.05, .50, .24))
    k.box("steel", (-1.42, 0, .50), (.14, 1.06, .20))
    for s in (-1, 1):
        k.ball("glow", (-1.32, s * .34, .88), (.06, .11, .10), lin("#ffe9b0"))
        k.tube("steel", [(-.64, s * .46, .70), (-.44, s * .46, 1.42), (.66, s * .46, 1.42), (.84, s * .46, .70)], .065)
        for i in range(3):                                            # battery cells between the wheels
            k.cyl("steel", (-.27 + i * .27, s * .66, .28), (-.27 + i * .27, s * .66, .62), .125)
            k.cyl("copper", (-.27 + i * .27, s * .66, .62), (-.27 + i * .27, s * .66, .69), .08)
        k.box("yellow", (.08, s * .47, .80), (1.42, .07, .42))        # the hull, and in it a door
        k.box("dark", (.06, s * .505, .82), (.78, .03, .34))
        k.box("yellow", (.06, s * .52, .82), (.68, .05, .26))
        k.box("dark", (.28, s * .55, .84), (.13, .02, .05))
    k.box("dark", (-.98, 0, 1.045), (.36, .46, .02))                  # the raked grille, its slats
    for i in range(4):
        k.box("steel", (-1.10 + i * .08, 0, 1.06), (.03, .44, .03))
    k.tube("copper", [(-1.66, -1.06, .62), (-1.66, 1.06, .62)], .055)  # the spray bar and its jets
    for i in range(5):
        k.cyl("steel", (-1.66, -.94 + i * .47, .62), (-1.66, -.78 + i * .47, .62), .11)
        k.cyl("copper", (-1.68, -.86 + i * .47, .62), (-1.86, -.86 + i * .47, .58), .05, .03)
    k.box("rust", (.10, 0, .84), (.62, .64, .30))                     # seat
    k.box("rust", (.40, 0, 1.08), (.16, .64, .42))
    k.box("yellow", (.98, 0, .88), (.72, .84, .46))
    k.box("dark", (1.0, 0, 1.12), (.46, .56, .08))
    c = Vector((.10, 0, 1.52))
    k.box("steel", c, (1.52, 1.24, .13))
    for x in (-1, 1):
        for y in (-1, 1):
            k.box("copper", c + Vector((x * .68, y * .54, .07)), (.26, .10, .05), rot("Z", -45 * x * y), (.55, .72, .62))
    for i in range(3):
        for j in range(2):
            g = np.array(lin("#2a567c")) * (.70 + .50 * ((2 - i) + j) / 3)
            k.box("glass", c + Vector((-.45 + i * .45, -.27 + j * .54, .065)), (.41, .50, .03), None, g)
    return 180 - 44, 42


def solar_locomotive(rng, k):
    """A short, fat nose to the lower left, as vanilla's trains: louvres, dark windscreen, lamps in steel buckets, solar roof, hoops, battery cells behind a frame."""
    X0 = np.array([-2.02, -1.96, -1.80, -1.50, -1.10, -.62, -.20, 1.70, 1.80])
    W0 = np.array([.34, .56, .74, .88, .95, .98, .98, .98, .90])
    H0 = np.array([.22, .40, .60, .82, 1.06, 1.36, 1.44, 1.44, 1.34])

    def hull(x, a, out=0.0):
        """Round-shouldered section at x; a runs 0-1 from one sill over the roof to the other."""
        w, h = np.interp(x, X0, W0) + out, np.interp(x, X0, H0) + out
        c, s = math.cos(a * math.pi), math.sin(a * math.pi)
        return Vector((x, math.copysign(abs(c) ** .62, c) * w, .50 + abs(s) ** .62 * h))

    def patch(mat, x0, x1, a0, a1, out, colour=(1, 1, 1), n=14):
        """A piece of skin, with edges running down into the body."""
        xs, As = np.linspace(x0, x1, n), np.linspace(a0, a1, n)
        v = [hull(x, a, out if 0 < i < n - 1 and 0 < j < n - 1 else -.05) for i, x in enumerate(
            np.r_[xs[0], xs[1:-1], xs[-1]]) for j, a in enumerate(As)]
        k[mat].add(v, [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1)
                       for i in range(n - 1) for j in range(n - 1)], colour)

    xs, m = np.unique(np.r_[X0, np.linspace(-1.96, -.2, 16)]), 36
    v = [hull(x, a) for x in xs for a in np.linspace(0, 1, m)]
    k["enamel"].add(v, [(i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1) for i in range(len(xs) - 1)
                     for j in range(m - 1)] + [tuple(range(m)), tuple(range(len(v) - m, len(v)))[::-1]])
    patch("dark", -1.36, -.56, .20, .80, .02)                         # windscreen
    for a in (.225, .515):
        patch("glass", -1.30, -.62, a, a + .26, .045, lin("#16303e"))
    for x, mat, wide in ((-1.46, "dark", .035), (-.40, "steel", .06), (1.36, "dark", .035)):      # a hoop of steel behind the cab, dark seams elsewhere
        patch(mat, x - wide, x + wide, .02, .98, (.02, .05)[mat == "steel"], n=24)
    patch("dark", -1.84, -1.56, .40, .60, .03)                        # louvres on the nose
    for i in range(3):
        patch("steel", -1.82 + i * .09, -1.775 + i * .09, .41, .59, .06, n=6)
    patch("steel", -.30, 1.26, .23, .77, .045)                        # the roof's cells in a worn frame
    for i in range(3):
        for j in range(2):
            g = np.array(lin("#2c587c")) * (.80 + .30 * (i + j) / 3)
            patch("glass", -.24 + i * .51, .22 + i * .51, .25 + j * .255, .485 + j * .255, .075, g)
    for s in (-1, 1):                                                 # battery cells behind a frame in either side
        k.box("dark", (.46, s * .98, .92), (1.50, .06, .56))
        for z in (.62, 1.20):
            k.box("enamel", (.46, s * 1.02, z), (1.66, .13, .12))
        for x in (-.34, 1.26):
            k.box("enamel", (x, s * 1.02, .91), (.12, .13, .66))
        duct = [hull(x, .5 - s * (.5 - .20), .07) for x in (-.22, .5, 1.16)]      # the fat duct along the edge of the roof, down into its pump
        k.tube("enamel", [hull(1.26, .5 - s * .20, -.06), *duct[::-1], hull(-.25, .5 - s * .40, .08), hull(-.25, .5 - s * .46, .0)], .105)
        for x in (.10, .84):
            at = hull(x, .5 - s * .30, .07)
            k.cyl("steel", at - Vector((.045, 0, 0)), at + Vector((.045, 0, 0)), .125)
        for i in range(4):
            k.cyl("plate", (-.08 + i * .36, s * 1.00, .68), (-.08 + i * .36, s * 1.00, 1.02), .125, colour=lin("#8d9296"))
            k.cyl("copper", (-.08 + i * .36, s * 1.00, 1.02), (-.08 + i * .36, s * 1.00, 1.12), .06)
        at = hull(-1.80, .5 - s * .27)                                 # lamps in steel buckets
        k.cyl("dark", at + Vector((.12, 0, -.05)), at + Vector((-.10, s * .02, .02)), .25)
        k.cyl("steel", at + Vector((.10, 0, -.04)), at + Vector((-.16, s * .02, .04)), .215)
        k.ball("glow", at + Vector((-.15, s * .02, .04)), (.06, .14, .14), lin("#ffe9b0"))
    k.box("dark", (0, 0, .42), (3.3, 1.66, .26))                      # running gear
    for s in (-1, 1):                                                 # a plough of two steel plates, a bar over it
        k.box("steel", (-1.86, s * .42, .26), (.16, .92, .40), rot("Z", -24 * s))
    k.cyl("pale", (-2.12, -.42, .52), (-2.12, .42, .52), .055)
    for s in (-1, 1):
        k.cyl("pale", (-2.12, s * .42, .52), (-1.84, s * .74, .52), .055)
        k.box("steel", (.05, s * .92, .50), (3.2, .10, .10))
        for x in (-1.15, -.45, .75, 1.40):
            k.cyl("dark", (x, s * .70, .30), (x, s * .92, .30), .30)
            k.cyl("steel", (x, s * .92, .30), (x, s * .97, .30), .19)
    return 47, 40


def charging_post(rng, k):
    """A steel cabinet in the accumulator's blue-grey under a broad pale lid, a lit gauge, a blue and a red wire on a bent tube, and the plug on its yellow cable, all in a dark tray."""
    body, pale, blue, red, hose = lin("#8c9fc0"), lin("#e6e6f0"), lin("#2f55d0"), lin("#c8321e"), lin("#e0b41c")
    for x in (-.50, .50):
        k.cyl("dark", (x, -.42, 0), (x, -.42, .14), .15)
    k.box("dark", (0, .02, .22), (1.12, 1.06, .26))
    k.box("steel", (0, -.52, .37), (1.20, .10, .11), None, lin("#f0bca4"))
    k.box("plate", (0, 0, .52), (.94, .90, .40), None, body)
    k.box("plate", (0, -.02, .74), (1.02, .98, .10), None, pale)
    k.box("plate", (0, .04, 1.18), (.94, .80, .84), None, body)
    k.box("plate", (0, .06, 1.64), (1.10, 1.06, .13), None, pale)
    k.box("dark", (.03, -.35, 1.12), (.56, .10, .66))                # gauge: four lit bars
    for i in range(4):
        k.box("glow", (.03, -.42, .90 + i * .15), (.40, .04, .105), None, lin("#59e46a"))
    k.cyl("steel", (0, .34, 1.70), (0, .34, 2.22), .075)
    k.tube("steel", [(-.52, .34, 2.44), (-.24, .34, 2.22), (.24, .34, 2.22), (.52, .34, 2.44)], .07, (1.2, 1.2, 1.2))
    for s, wire in ((-1, blue), (1, red)):
        insulator(k, (s * .54, .34, 2.42), 1.25)
        k.tube("plate", [(s * .54, .30, 2.62), (s * .74, .24, 2.42), (s * .58, .20, 2.16), (s * .40, .20, 1.98), (s * .38, .20, 1.70)], .055, wire)
    k.cyl("steel", (0, -.10, 1.70), (0, -.10, 1.80), .33, .32)
    k.cyl("steel", (0, -.10, 1.80), (0, -.10, 2.06), .24, .15)
    k.tube("plate", [(0, -.10, 2.02), (-.10, -.12, 2.20), (-.42, -.14, 2.18), (-.74, -.16, 1.94), (-.90, -.18, 1.46), (-.94, -.24, .84), (-.90, -.36, .36),
                     (-.76, -.46, .26), (-.66, -.48, .46)], .08, hose)
    k.cyl("orange", (-.66, -.46, .46), (-.68, -.40, .96), .17, .16)   # the plug, hung under its hood on the sunny side
    k.box("plate", (-.68, -.28, 1.12), (.38, .56, .13), None, pale)
    return 14, 37


def sunflower_tracker(rng, k):
    """Glass petals opened to the sun on a bolted steel cone with vines at its foot."""
    pale, worn, rust = lin("#f2ecdf"), lin("#7d6c5b"), lin("#8a4f2c")
    k.cyl("steel", (0, 0, 0), (0, 0, .07), .70, .68, 8, lin("#5b4f47"))
    k.cyl("plate", (0, 0, .05), (0, 0, 1.25), .50, .18, 8, pale)
    for i in range(8):                               # flat ribs, and feet with a bolt each
        a = math.tau * (i + .5) / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        k.tube("plate", [d * .54 + Vector((0, 0, .06)), d * .20 + Vector((0, 0, 1.24))], .035, worn, 6)
        k.cyl("copper", d * .72 + Vector((0, 0, .02)), d * .72 + Vector((0, 0, .15)), .085, .07, 6)
    k.ring("copper", (0, 0, .62), .36, .045)
    ivy(rng, k, [(-.44, -.36, .02, .19), (.44, -.36, .02, .19), (-.30, -.30, .40, .13)])
    R = facing(22, 38)
    c = Vector((0, -.10, 1.50))
    petals, n, m = 6, 14, 15               # the real one has ten, too thin to tell apart at 32 px
    for i in range(petals):
        a0 = math.tau * i / petals
        v, col, rim = [], [], []
        high = .5 + .5 * math.cos(a0 + .35)          # the glass shows the sky at the top of the flower and the ground at its foot
        tone = (.42 + .95 * high) * (1, .9, 1.05, .95, 1.08, .88)[i]
        for r in range(n):
            t = r / (n - 1)
            half = math.pi / petals * .94 * math.sqrt(max(0, 1 - max(0, (t - .62) / .38) ** 2))
            q = .24 + .92 * t
            for j in range(m):
                a = a0 + half * (j / (m - 1) * 2 - 1)
                pt = c + R @ Vector((math.sin(a) * q, math.cos(a) * q, .24 * t * t))
                v.append(pt)
                cell = (1, .72, 1.2, .86, 1.1)[(3 * i + 2 * (r > 7) + (j > 7)) % 5]      # no two cells of quite the same glass
                g = np.array(lin("#1c7f9d")) * tone * cell * (.35 + .95 * t)
                col.append(g + np.array([.10, .30, .34]) * max(0, high - .55) * t)
            rim.append((v[-m], v[-1]))
        k["pane"].add(v, [(r * m + j, r * m + j + 1, (r + 1) * m + j + 1, (r + 1) * m + j)
                           for r in range(n - 1) for j in range(m - 1)], np.clip(col, 0, 1))
        k["dark"].add([p - R @ Vector((0, 0, .03)) for p in v], [(r * m + j, r * m + j + 1, (r + 1) * m + j + 1, (r + 1) * m + j)
                                                                 for r in range(n - 1) for j in range(m - 1)])
        age = (lin("#b9aea0"), lin("#8f7d6a"), lin("#c9c0b3"), lin("#9a7352"), lin("#bdb2a4"), lin("#93877b"))[i]
        k.tube("plate", [x[0] for x in rim] + [x[1] for x in rim[::-1]], .052, age, 8)
        for r in (7,):                           # one row between the cells
            k.tube("plate", v[r * m:(r + 1) * m], .028, worn, 6)
        k.box("copper", c + R @ Vector((math.sin(a0) * .30, math.cos(a0) * .30, .04)), (.12, .12, .06), None, rust)
    k.cyl("steel", c - R @ Vector((0, 0, .10)), c + R @ Vector((0, 0, .10)), .25, .22, colour=lin("#8d857c"))
    k.cyl("copper", c + R @ Vector((0, 0, .10)), c + R @ Vector((0, 0, .20)), .14, .08)
    return 0, 30


def restoration_port(rng, k):
    """A round pool with the spiral hatch in front, two charging arms, and a drone over it, dripping."""
    r, z = 1.25, .55
    k.cyl("roboport", (0, 0, 0), (0, 0, z), r, colour=(.8, .8, .8))
    for h in (.06, .34):
        k.ring("roboport", (0, 0, h), r + .01, .05)
    k.ring("roboport", (0, 0, z), r - .02, .10)
    n = 120                                      # the game's clear water, with a few broad, soft glints, dark under the rim
    u, v = np.meshgrid(np.linspace(0, 1, 40), np.linspace(0, math.tau, n + 1), indexing="ij")
    x, y = (u * np.cos(v) * (r - .06)).ravel(), (u * np.sin(v) * (r - .06)).ravel()
    wave = np.sin(x * 5 + np.sin(y * 4) * 1.3) * np.sin(y * 7 + x * 2)
    glint = np.clip((wave[:, None] - .25) / .6, 0, 1) ** 2
    deep = np.array(lin("#157c90")) * (1 + .25 * wave[:, None]) * (1 - .55 * u.ravel()[:, None] ** 5)
    c = deep * (1 - glint) + np.array(lin("#3fd2e6")) * glint
    k["glow"].add(np.stack([x, y, np.full_like(x, z + .02)], -1),
                  [(i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1) for i in range(39) for j in range(n)], c)
    at = Vector((0, -.86, 0))                     # the hatch tower and its five blades
    k.cyl("roboport", at, at + Z * .86, .66, .62)
    k.cyl("pale", at + Z * .84, at + Z * .98, .72, .68)
    top = at + Z * .985                           # the roboport's gate: a pale lid cut by five thin dark curves, in a thick rim
    k.cyl("roboport", at + Z * .95, top, .62, colour=(1.3, 1.2, 1.1))
    square = [Vector((math.copysign(abs(math.cos(t)) ** .62, math.cos(t)), math.copysign(abs(math.sin(t)) ** .62, math.sin(t)), 0)) for t in np.linspace(0, math.tau, 65)]
    k.tube("dark", [at + Z * 1.0 + p * .55 for p in square], .055, (.4, .4, .4))
    k.tube("roboport", [at + Z * 1.05 + p * .65 for p in square], .10, (1.6, 1.36, 1.18))
    for b in range(5):
        a = math.tau * b / 5
        k.tube("dark", [top + Vector((math.cos(a + q * 1.5) * q * .52, math.sin(a + q * 1.5) * q * .52, .01)) for q in np.linspace(.10, 1, 12)], .024, (.12, .12, .12), 6)
    for s in (-1, 1):                             # the roboport's arms: two blue beams, a head, and a pale fork with copper tips
        k.box("steel", (s * 1.32, .12, .35), (.34, .56, .7))
        for y in (-.09, .33):
            k.tube("glow", [(s * 1.32, y, .62), (s * 1.50, y, 1.22)], .10, lin("#4d7590"))
            k.tube("pale", [(s * 1.50, y, 1.26), (s * 1.30, y, 1.66)], .07)
            k.tube("copper", [(s * 1.32, y, 1.62), (s * 1.24, y, 1.76)], .09)
        k.box("steel", (s * 1.50, .12, 1.24), (.20, .62, .12))
        for bow, x in ((.24, .06),):              # a red wire hangs from each to the tower, as the roboport's do
            k.tube("red", [Vector((s * (1.44 - x), -.10, 1.22)).lerp(Vector((s * (.66 + x), -.98, .72)), q) + Vector((s * .16, -.10, -bow)) * math.sin(math.pi * q)
                            for q in np.linspace(0, 1, 14)], .042, (2.0, 1.3, 1.3), 8)
    d = Vector((0, .22, 1.42))                    # the drone
    k.cyl("glow", d, d + Z * .10, .42, .50, colour=lin("#2f8cc4"))
    k.cyl("glow", d + Z * .10, d + Z * .30, .50, .52, colour=lin("#3ba0dc"))
    k.cyl("pale", d + Z * .30, d + Z * .74, .57, .60)
    k.ring("roboport", d + Z * .30, .555, .045)
    k.cyl("dark", d + Z * .73, d + Z * .76, .50)
    k.ring("steel", d + Z * .77, .50, .06)
    for b in range(7):
        a = math.tau * b / 7
        k.box("steel", d + Vector((math.cos(a) * .27, math.sin(a) * .27, .79)), (.40, .13, .03), rot("Z", math.degrees(a)) @ rot("X", 24), (1.2, 1.2, 1.2))
    k.ball("steel", d + Z * .80, .10)
    k.ball("glow", d + Vector((0, -.60, .52)), .085, lin("#7cf04a"))
    return 0, 42


GAS = "#c9d36a"                                      # the band painted on every biogas pipe


def biogas_digester(rng, k):
    """A dark drum under a pale pressed lid, standing high in a ring of slurry: its height is the gas gauge, so it is most of the icon."""
    R, r, H, top = 1.50, 1.12, .42, 1.52

    def plaster(a):                                  # pale, with a few patches of green mold
        m = max(0, 1 - min(abs(math.degrees(a) - at) for at in (205, 262, 334)) / 11)
        return np.array([1, 1, 1]) * (1 - m) + np.array(lin("#8fa052")) * m

    def soiled(a):                                   # sludge run over the wall here and there
        return 1.55 - .95 * min(1, max(0, noise.noise(Vector((math.cos(a) * 5, math.sin(a) * 5, 9))) * 3 + .25)) * np.array([.8, .95, 1.1])

    k.lathe("concrete", [(R - .02, 0), (R, .22), (R, H - .05), (R - .05, H), (R - .22, H), (R - .26, H - .04), (R - .26, .1)], 72,
            lambda a, z: plaster(a) * soiled(a) if z > .25 else np.array(lin("#c08a70")) * .9)
    for i in range(18):                              # joints in the coping, and brick where the plaster has gone
        a = math.tau * (i + .5) / 18
        d = Vector((math.cos(a), math.sin(a), 0))
        k.box("dark", d * (R - .135) + Z * (H - .05), (.15, .022, .104), rot("Z", math.degrees(a)), (.9, .8, .7))
        for t in (-1, 1):
            b = a + math.tau / 72 * t
            c = lin("#8f4c37") if rng.random() < .75 else lin("#b5a688")
            k.box("plate", Vector((math.cos(b), math.sin(b), 0)) * (R - .035) + Z * .11, (.10, .235, .17),
                  rot("Z", math.degrees(b)), np.array(c) * rng.uniform(.6, .95))
    k.lathe("slurry", [(.9, .30), (R - .2, .30)], 48)

    steel, rust, cream, wet = (np.array(lin(x)) for x in ("#7d6f52", "#5f3c22", "#b3a683", "#17120e"))

    def corrode(q, mottle):                          # steel, a dark brown edge, then brown rust
        q, e = min(1, max(0, q)), math.exp(-((q - .5) / .22) ** 2)
        return (steel * (1 - q) + rust * (1.1 + .6 * mottle) * q) * (1 - .35 * e)

    def skin(a, z):
        n = noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, z * 1.4 + 5)))
        drip = noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, z * .8)))
        c = corrode(1.1 - (top - z) / .16 + n * .8 + drip * .7, drip)
        if abs(z - 1.12) < .125 and drip + n * .5 < .42:      # the painted band, worn through here and there
            c = cream
        elif z < .98:
            c = c * .62
        w = min(1, max(0, (.53 + .10 * drip - z) / .05))
        return c * (1 - w) + wet * w

    side = [(r, z) for z in np.linspace(.2, top, 60)]
    k.lathe("plate", side, 160, skin)
    dome = [(r * q, top + .02 + .30 * (1 - q ** 2.1)) for q in np.linspace(1, .08, 26)]      # one pressed sheet, brown round the rim and the flange
    sheet, tarnish = np.array(lin("#b3a585")), np.array(lin("#5e3d22"))

    def lid(a, z):
        q = min(1, max(0, 1 - (z - top - .02) / .30)) ** (1 / 2.1)
        n = noise.noise(Vector((math.cos(a) * q * 2.6, math.sin(a) * q * 2.6, 3)))
        ray = noise.noise(Vector((math.cos(a) * 4, math.sin(a) * 4, q * .8)))
        w = min(1, max(0, max((q - .66) * 3.4, (.58 - q) * 3.2) + .5 * n + .5 * ray))
        swell = 1 + .30 * q * math.cos(a - math.radians(232))                            # bright to the front and the west
        return (sheet * (1 - w) + tarnish * w) * swell

    k.lathe("sheet", dome, 160, lid)
    k.lathe("plate", [(r - .08, top + .04), (r - .05, top + .13), (r + .06, top + .13), (r + .13, top + .07), (r + .13, top - .16), (r - .02, top - .16)], 72,
            lambda a, z: np.array(lin("#a89870" if z > top else "#5b4d33")))
    for i in range(20):
        a = math.tau * (i + .5) / 20
        k.ball("pale", (math.cos(a) * (r + .03), math.sin(a) * (r + .03), top + .145), .040)
    for a in (-128, -52):                            # bent-bar handles
        d, t = rot("Z", a) @ X, rot("Z", a) @ Y
        p = d * (r - .16) + Z * (top + .10)
        k.tube("pale", [p - t * .13, p - t * .13 + Z * .17, p + t * .13 + Z * .17, p + t * .13], .032, sides=8)

    k.cyl("dark", (0, 0, top + .24), (0, 0, top + .37), .36)
    k.cyl("steel", (0, 0, top + .34), (0, 0, top + .54), .16)
    pts = [Vector(p) for p in ((0, 0, top + .50), (-.10, .02, top + .70), (-.36, .06, top + .70), (-.72, .12, top + .46),
                               (-1.10, .18, top + .28), (-1.34, .20, top + .05), (-1.42, .20, top - .40), (-1.42, .20, .62))]
    curve = []                                       # a smooth hose through those points
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        curve += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                  for t in np.linspace(0, 1, 8, False)]
    k.tube("rubber", curve + pts[-1:], .115)
    k.cyl("steel", (-1.42, .20, .44), (-1.42, .20, .72), .17)
    k.cyl("pale", (-1.20, .20, .54), (-1.74, .20, .54), .17)
    k.cyl("glow", (-1.50, .20, .54), (-1.62, .20, .54), .20, colour=np.array(lin(GAS)) * .5)
    k.cyl("dark", (-1.62, .20, .54), (-1.70, .20, .54), .25)
    k.cyl("pale", (-1.70, .20, .54), (-1.79, .20, .54), .27)

    for a in (-62, -118):                            # guide rollers on the ring, touching the drum
        d = rot("Z", a) @ X
        T = rot("Z", a)
        k.box("dark", d * 1.36 + Z * .56, (.15, .17, .34), T, (1.3, 1.3, 1.3))
        k.box("dark", d * 1.38 + Z * .45, (.22, .27, .07), T, (1.5, 1.5, 1.5))
        t = T @ Y
        k.cyl("steel", d * 1.26 + Z * .74 - t * .09, d * 1.26 + Z * .74 + t * .09, .12)

    c = Vector((-1.16, -1.24, -.02))                 # the feed tank: logs, a fish and honeycomb on dark waste
    for s in (-1, 1):
        k.box("concrete", c + Vector((s * .47, 0, .30)), (.12, 1.06, .62), None, (1.05, 1.0, .9))
        k.box("concrete", c + Vector((0, s * .47, .30)), (1.06, .12, .62), None, (1.05, 1.0, .9))
    for x, z, w in ((-.30, .10, .30), (.08, .10, .34), (.38, .10, .20), (-.12, .28, .30), (.24, .28, .28)):   # bare brick below
        k.box("plate", c + Vector((x, -.53, z)), (w - .03, .04, .15), None, np.array(lin("#8f4c37")) * rng.uniform(.6, .95))
    k.box("soil", c + Z * .44, (.86, .86, .16), None, (.7, .6, .5))
    for x, y, z in ((-.26, .10, .60), (.02, .12, .60), (-.12, .16, .80)):
        k.cyl("wood", c + Vector((x, y - .22, z)), c + Vector((x, y + .28, z)), .135, colour=(1.0, .75, .55))
        k.cyl("glow", c + Vector((x, y - .235, z)), c + Vector((x, y - .22, z)), .115, colour=np.array(lin("#c0a070")) * .6)
    k.box("glow", c + Vector((-.24, -.26, .56)), (.30, .24, .10), rot("Z", 12), np.array(lin("#c07a20")) * .6)
    v, f = ball(3)
    q = rot("Z", -14)
    k["bloom"].add((v * np.array([.25, .11, .09])) @ np.array(q).T + np.array(c + Vector((.16, -.22, .60))), f, lin("#94a47a"))
    k["bloom"].add([c + Vector((.16, -.22, .60)) + q @ Vector(p)
                    for p in ((.20, 0, 0), (.36, .13, .02), (.32, 0, .02), (.36, -.13, .02))], [(0, 1, 2), (0, 2, 3)], lin("#97513f"))

    foot, tip = Vector((1.28, .62, .42)), Vector((1.52, .92, 1.62))      # the stirrer: a ribbed motor on its slanted shaft
    k.cyl("steel", foot, tip, .07)
    k.cyl("dark", foot.lerp(tip, .45), tip, .17, colour=(1.5, 1.5, 1.5))
    for i in range(4):
        k.cyl("steel", foot.lerp(tip, .55 + .12 * i), foot.lerp(tip, .60 + .12 * i), .215)

    c = Vector((1.14, -1.14, 0))                     # the compost, sliding down its chute
    T = rot("Z", -45)
    for s in (-1, 1):
        k.box("dark", c + T @ Vector((-.12, s * .25, .22)), (.46, .08, .26), T @ rot("Y", 22), (1.7, 1.7, 1.7))
    spots = []
    for n, lo, hi, w in ((14, .10, .14, .22), (34, .05, .08, .33)):
        for i in range(n):
            a, u = i * 2.4, w * math.sqrt((i + .5) / n)
            spots.append((c.x + .12 + math.cos(a) * u, c.y - .12 + math.sin(a) * u, max(.04, .26 - u * .75), rng.uniform(lo, hi)))
    crumbs(rng, k["soil"], spots, ("#a8a098", "#d0c8c0", "#ffffff", "#ffffff"))
    for x, y, s in ((-.62, -1.46, 1.0), (.66, -1.46, .8)):     # two tufts at the ring's foot
        blades(rng, k["bloom"], (x, y, .02), (.13 * s, .08, .06), 20, .36 * s, .06, "#4a6a14", "#b4cc48", .4)
    return 0, 38


def biogas_generator(rng, k):
    """A gas engine laid flat: a broad five-spoke flywheel in its ring of copper coils."""
    grey = (1.0, .84, .68)                           # takes the blue paint down to blue-grey
    brick = np.array(lin("#8a3a26"))
    F, cut, z = 1.42, .52, .52                       # half the frame, its cut corners, its deck
    octo = [(F - cut, -F), (F, -F + cut), (F, F - cut), (F - cut, F), (-F + cut, F), (-F, F - cut), (-F, -F + cut), (-F + cut, -F)]

    def prism(mat, scale, z0, z1, colour=(1, 1, 1)):
        v = [(x * scale, y * scale, h) for h in (z0, z1) for x, y in octo]
        k[mat].add(v, [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)] +
                   [tuple(range(8))[::-1], tuple(range(8, 16))], colour)

    prism("dark", .93, .0, z - .03, (.35, .3, .28))
    for i in range(5):                               # one course of brick between the feet
        k.box("plate", ((i - 2) * .345, -F * .93 - .02, .13), (.31, .10, .22), None, brick * rng.uniform(.75, 1.15))
    for s in (-1, 1):
        for i in range(3):
            T = rot("Z", s * 45)
            p = Vector((s * (F - cut / 2), -F + cut / 2, 0)) * .955 + T @ X * (i - 1) * .24
            k.box("plate", p + Z * .13, (.21, .10, .22), T, brick * rng.uniform(.6, 1))
    prism("blue", 1.0, z - .20, z, grey)
    for x, y in ((F - cut, -F), (-F + cut, -F), (F, -F + cut), (-F, -F + cut)):
        k.box("blue", (x * 1.01, y * 1.01, .22), (.24, .24, .44), None, grey)
        k.box("blue", (x * 1.03, y * 1.03, .05), (.34, .34, .13), None, grey)
        k.ball("pale", (x * 1.05, y * 1.05 - .04, .13), .055)
    k.lathe("blue", [(1.36, z - .1), (1.36, z + .14), (1.24, z + .14), (1.24, z - .1)], 80, lambda a, h: (1.05, 1.0, .95))
    for i in range(16):                              # bolts round the housing
        a = math.tau * (i + .5) / 16
        k.ball("pale", (math.cos(a) * 1.30, math.sin(a) * 1.30, z + .14), .034)
    for x in (-1, 1):                                # louvres in the cut corners
        for i in range(3):
            p = (x * (F - cut / 2 - .09 + (i - 1) * .08), -F + cut / 2 + .09 + (i - 1) * .08, z)
            k.box("dark", p, (.05, .20, .03), rot("Z", x * 45), (.3, .3, .3))
    k.lathe("dark", [(1.25, z + .02), (0, z + .02)], 60, lambda a, h: (.10, .09, .09))
    for i in range(24):                              # the coils
        a = math.tau * (i + .5) / 24
        d, t = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
        p = d * 1.12 + Z * (z + .08)
        k.cyl("copper", p - t * .105, p + t * .105, .125, n=16, colour=(1.35, 1.2, 1.1))

    iron, h = (1.45, 1.34, 1.22), z + .24
    k.lathe("steel", [(1.00, z + .06), (1.00, h), (.83, h), (.83, z + .06)], 80, lambda a, u: iron)
    bend, first = .75, 20 - math.degrees(.75) / 2    # the spoke under the crank pin crosses 20 degrees at half its length
    for i in range(5):
        a0 = math.radians(first + 72 * i)
        left, right = [], []
        for t in np.linspace(0, 1, 16):
            q, a = .16 + .70 * t, a0 + bend * t * t * (3 - 2 * t)
            w = .078 + .06 * abs(2 * t - 1) ** 2.5
            side = Vector((-math.sin(a), math.cos(a)))
            c = Vector((math.cos(a), math.sin(a))) * q
            left.append(c + side * w)
            right.append(c - side * w)
        k.slab("steel", left, right, h - .14, h - .02, iron)
    a = np.radians(np.linspace(200 - 21, 200 + 21, 10))      # the counterweight, across from the pin
    k.slab("steel", [Vector((math.cos(u), math.sin(u))) * .85 for u in a], [Vector((math.cos(u), math.sin(u))) * .46 for u in a],
           h - .16, h - .10, (.42, .38, .34))
    k.cyl("steel", (0, 0, z), (0, 0, h + .05), .25, colour=iron)
    k.cyl("steel", (0, 0, h + .05), (0, 0, h + .12), .16)

    pin = Vector((math.cos(math.radians(20)), math.sin(math.radians(20)), 0)) * .52 + Z * h
    ax = Vector((1, -1, 0)).normalized()             # the cylinder, aimed at the wheel's middle
    foot = Vector((-1.20, 1.20, h + .16))
    k.box("blue", foot + Vector((.05, -.05, -.26)), (.60, .60, .40), rot("Z", -45))
    k.cyl("steel", foot - ax * .22, foot + ax * .42, .33, colour=(1.0, .98, .86))
    k.cyl("steel", foot + ax * .42, foot + ax * .52, .39, colour=(1.1, 1.08, .98))
    k.cyl("steel", foot - ax * .30, foot - ax * .18, .39, colour=(1.1, 1.08, .98))
    k.cyl("pale", foot + ax * .5, foot + ax * .72, .10)
    joint = foot + ax * .72
    end = pin + Z * .16
    k.cyl("steel", pin - Z * .04, pin + Z * .26, .10)
    k.tube("glass", [joint, end], .055, (.62, .65, .68))
    for p in (joint, end):
        k.cyl("glass", p - Z * .07, p + Z * .08, .125, colour=(.58, .60, .62))
    k.cyl("rust", (-.62, 1.30, z), (-.62, 1.30, z + .78), .13)
    k.cyl("rust", (-.62, 1.30, z + .70), (-.62, 1.30, z + .80), .17)
    k.cyl("dark", (-.62, 1.30, z + .79), (-.62, 1.30, z + .81), .11, colour=(.3, .3, .3))

    for s in (-1, 1):                                # the gas passes straight through
        k.cyl("steel", (s * 1.3, 0, .34), (s * 1.62, 0, .34), .17)
        k.cyl("glow", (s * 1.45, 0, .34), (s * 1.57, 0, .34), .19, colour=np.array(lin(GAS)) * .8)
        k.cyl("steel", (s * 1.57, 0, .34), (s * 1.68, 0, .34), .24)
    return 0, 46


def pond(rng, k, line, stones, pads, flower, rush):
    """A pond in a ring of a few thick stones: dark water, big lily pads, one white flower and a rush. `line` is a closed outline."""
    line = [Vector((*p, 0)) for p in line]
    n = len(line)
    out = []
    for i in range(n):
        a, b = (line[i] - line[i - 1]).normalized(), (line[(i + 1) % n] - line[i]).normalized()
        q = Vector((a.y + b.y, -a.x - b.x, 0)).normalized()
        out.append(q / max(.6, q.dot(Vector((a.y, -a.x, 0)))))
    T, H = .15, .34
    ends = [round(i * n / stones) for i in range(stones + 1)]
    for a, b in zip(ends, ends[1:]):
        idx = range(a, b + 1)
        c, up = rng.uniform(.86, 1.12), rng.uniform(-.02, .02)
        pts = [line[i % n].copy() for i in idx]
        pts[0], pts[-1] = pts[0].lerp(pts[1], .11), pts[-1].lerp(pts[-2], .11)
        k.slab("concrete", [(p + out[i % n] * -T).xy for i, p in zip(idx, pts)], [(p + out[i % n] * T).xy for i, p in zip(idx, pts)], 0, H + up, (c * .84, c * .89, c * .97))
        if rng.random() < .4:                        # moss on the outer foot
            i = (a + b) // 2 % n
            v, f = lump(rng, line[i] + out[i] * T * 1.05 + Z * .06, (.16, .13, .09), .3, 2, 2)
            k["bloom"].add(v, f, lin("#4c6018"))
    k["glow"].add([(*p.xy, .12) for p in line], [tuple(range(n))], lin("#174c56"))
    for x, y, w in ((-.35, .30, .30), (.18, .12, .22), (.55, .38, .18), (-.1, -.28, .2)):
        k.ball("glow", (x, y, .122), (w, .018, .002), lin("#3d98a6"))
    for x, y, r, turn in pads:
        m = 22
        v = [(x, y, .17)] + [(x + r * math.cos(turn + t), y + r * math.sin(turn + t), .20) for t in np.linspace(.35, math.tau - .35, m)]
        c = np.array(lin("#7f9a36")) * rng.uniform(.85, 1.15)
        k["bloom"].add(v, [(0, i, i + 1) for i in range(1, m)], [c * .55] + [c] * m)
    x, y = flower
    R = np.array(Matrix.Identity(3))
    petals(k["bloom"], (x, y, .30), R, .27, 8, .5, .2, .55, .35, "#e6ddd0", "#fffaf0")
    petals(k["bloom"], (x, y, .32), R, .27, 6, .42, .2, .32, .95, "#f0e6da", "#fffaf0")
    k.ball("bloom", (x, y, .40), .075, lin("#eeb020"))
    x, y = rush
    for dx, h in ((-.10, .72), (.09, .92)):
        k.tube("bloom", [(x, y, .1), (x + dx, y, h)], .022, lin("#7d8c3a"))
        k.cyl("bloom", (x + dx * .8, y, h - .30), (x + dx, y, h), .055, colour=lin("#6e3d1c"))
    blades(rng, k["bloom"], (x, y, .1), (.1, .1, .05), 14, .55, .035, "#4a5c18", "#93a53c", .25)
    return 0, 47


def garden_pond_rectangle(rng, k):
    w, d = 1.32, .98
    line = [(-w + 2 * w * i / 12, -d) for i in range(12)] + [(w, -d + 2 * d * i / 9) for i in range(9)]
    line += [(-x, -y) for x, y in line]
    return pond(rng, k, line, 14, ((-.75, -.42, .33, 1), (-.22, -.60, .22, 4), (.62, -.48, .36, 2.6), (-.72, .42, .26, 5)), (.62, -.40), (.82, .45))


def garden_pond_bean(rng, k):
    p = [(-1.42, .12), (-1.05, .78), (-.3, .98), (.5, .78), (1.2, .25), (1.4, -.45), (1.0, -.98), (.45, -.92), (0, -.5), (-.55, -.42), (-1.15, -.36)][::-1]
    line = []
    for i in range(len(p)):
        a, b, c, e = (Vector(p[(i + j) % len(p)]) for j in (-1, 0, 1, 2))
        line += [tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)) for t in (0, .25, .5, .75)]
    return pond(rng, k, line, 13, ((-.85, .08, .32, 1), (-.32, .50, .26, 4), (.82, -.50, .33, 2.6)), (.80, -.42), (.55, .30))


def garden_pond_round(rng, k):
    line = [(1.3 * math.cos(t), 1.3 * math.sin(t)) for t in np.linspace(0, math.tau, 48, False)]
    return pond(rng, k, line, 13, ((-.60, -.40, .36, 1), (-.02, -.72, .24, 4), (.62, -.38, .36, 2.6), (-.62, .40, .27, 5)), (.62, -.30), (.55, .58))


def sun_lily(rng, k):
    """Three petals of a few big solar plates, each in its float pipe with rusty clamps, round an orange hub with copper hoses and the pole for the wires,
    on a round patch of water. The real one has five petals: their small plates turned to dots at 32 px."""
    k.cyl("glass", (0, 0, -.06), (0, 0, 0), 1.62, 1.62, 64, lin("#2a6a74"))

    def plate(mat, r0, r1, a0, a1, z0, z1, colour=(1, 1, 1)):
        turn = np.linspace(a0, a1, 9)
        k.slab(mat, [(math.cos(t) * r0, math.sin(t) * r0) for t in turn], [(math.cos(t) * r1, math.sin(t) * r1) for t in turn], z0, z1, colour)

    for i in range(3):
        a = math.tau * i / 3 + math.tau / 4
        half = math.radians(49)
        plate("vane", .42, 1.50, a - half, a + half, .02, .09)
        rim = [(1.50, t) for t in np.linspace(-half + .10, half - .10, 15)] + [(1.44, half - .02), (.52, half - .06)]
        rim += [(.44, t) for t in np.linspace(half - .22, -half + .22, 5)] + [(.52, -half + .06), (1.44, -half + .02)]
        rim = [Vector((r * math.cos(a + t), r * math.sin(a + t), .12)) for r, t in rim]
        for p, q in zip(rim, rim[1:] + rim[:1]):
            k.cyl("pale", p, q, .062, .062, 10)
            k.ball("pale", p, .062)
        for q in (2, 7, 12, 15, 18, 22):                  # a clamp over each joint of the pipe
            p, n = rim[q % len(rim)], (rim[(q + 1) % len(rim)] - rim[q % len(rim)]).normalized()
            k.cyl("rust", p - n * .05, p + n * .05, .088, .088, 12)
        k.cyl("copper", (.3 * math.cos(a), .3 * math.sin(a), .16), (.62 * math.cos(a), .62 * math.sin(a), .15), .075, .075, 14)      # the hose to the hub
        for (r0, r1), n in (((.48, .92), 2), ((.99, 1.44), 3)):
            for c in range(n):
                lo, hi, gap = a - half + 2 * half * c / n, a - half + 2 * half * (c + 1) / n, .036 / ((r0 + r1) / 2)
                tone = (1.35, 1.05)[(c + n) % 2]
                plate("cell", r0, r1, lo + gap, hi - gap, .09, .12, (tone * .9, tone, tone * 1.1))
        s = a + math.tau / 6
        c = Vector((math.cos(s), math.sin(s), 0))
        turn = Matrix.Rotation(s, 3, "Z")
        k.box("aged wood", c * .95 + Vector((0, 0, .08)), (1.0, .17, .10), turn)
        k.ball("orange", c * 1.46 + Vector((0, 0, .10)), .15)
    k.cyl("orange", (0, 0, 0), (0, 0, .24), .46, .42, 32)
    k.cyl("dark", (0, 0, .24), (0, 0, .252), .34, .34, 32)
    k.cyl("orange", (0, 0, .24), (0, 0, .265), .27, .26, 32)
    k.cyl("pale", (0, 0, .24), (0, 0, .30), .16, .13, 20)
    k.cyl("pale", (0, 0, .29), (0, 0, .62), .085, .085, 14)
    for z in (.56, .68, .80):
        k.cyl("copper", (0, 0, z), (0, 0, z + .08), .15, .13, 16)
    return 0, 52


def sprinkler(rng, k):
    """A squat concrete block with a bolted flange on each side, a woven waist, the honey bamboo tube across it, and a wide copper ring of brass jets on top."""
    k.box("concrete", (0, 0, .24), (1.24, 1.10, .50))
    k.box("concrete", (0, -.02, .02), (1.40, 1.24, .16), colour=(.8, .8, .8))
    for s in (-1, 1):                                                                       # where the pipes join
        k.cyl("rust", (s * .60, 0, .30), (s * .76, 0, .30), .40, .40, 24, (.8, .75, .75))
        k.cyl("dark", (s * .74, 0, .30), (s * .84, 0, .30), .44, .44, 24, (1.15, .95, .82))
    k.cyl("dark", (0, -.52, .26), (0, -.64, .26), .27, .27, 24, (1.15, .95, .82))
    k.cyl("copper", (0, -.62, .26), (0, -.68, .26), .21, .21, 24)
    k.cyl("slurry", (0, -.66, .26), (0, -.69, .26), .15, .15, 24)
    foot, top = .48, 1.92
    radius = lambda q: .27 + (.13 * ((.45 - q) / .45) ** 1.5 if q < .45 else .20 * ((q - .45) / .55) ** 1.5)
    k.lathe("slurry", [(radius(q) - .07, foot + (top - foot) * q) for q in np.linspace(0, 1, 12)], 24)
    for way in (-1, 1):                                                                     # the weave: six broad strips each way
        for i in range(6):
            pts = []
            for q in np.linspace(0, 1, 14):
                a = i * math.tau / 6 + way * 1.9 * q + (way > 0) * .5
                r = radius(q) + .025 * way * math.sin(q * 16 + i * math.pi)
                pts.append((math.cos(a) * r, math.sin(a) * r, foot + (top - foot) * q))
            k.tube("wood" if (way, i) in ((1, 4), (-1, 5)) else "aged wood", pts, .062, (1.1, 1.1, 1.08) if way > 0 else (.85, .84, .82), 8)
    for q in (.02, .97):
        k.ring("dark", (0, 0, foot + (top - foot) * q), radius(q) + .05, .045)
    # the tube that tips, in its iron straps
    a, c = Vector((-.74, -.50, .72)), Vector((.72, -.50, 1.24))
    way = (c - a).normalized()
    k.cyl("pale", a, c, .17, .17, 24, (1.08, .76, .34))
    k.cyl("slurry", c - way * .02, c + way * .012, .125, .125, 24)
    for d in (.50, .94):
        k.cyl("wood", a + way * (d - .30), a + way * (d - .26), .182, .182, 24, (.8, .7, .6))
        k.cyl("dark", a + way * d, a + way * (d + .12), .192, .192, 24, (1.0, .85, .75))
    k.cyl("steel", a + way * .78 - Y * .16, a + way * .78 - Y * .24, .075, .075, 12, (1.4, 1.35, 1.3))
    # the ring, leaning to the viewer, with its four jets
    R = rot("X", 14)
    m = Vector((0, 0, top + .20))
    big = .80
    k.ring("copper", m, big, .12, R, (.92, .90, .98), 64)
    k.cyl("steel", m - Z * .24, m + R @ Z * .02, .10, .12, 16)
    k.ball("yellow", m + R @ Z * .07, (.15, .15, .12), (.95, 1.0, 1.6))
    for i in range(4):
        t = math.radians(90 * i + 24)
        out = R @ Vector((math.cos(t), math.sin(t), 0))
        k.cyl("copper", m, m + out * big, .06, .06, 12, (.7, .66, .7))
        side = R @ Vector((-math.sin(t), math.cos(t), 0))
        k.cyl("yellow", m + out * big - side * .07, m + out * big + side * .07, .155, .155, 20, (.92, 1.0, 1.6))
        k.cyl("yellow", m + out * (big + .08), m + out * (big + .27) + Z * .05, .065, .05, 12, (.95, 1.0, 1.6))
        for off in (30, 60):
            u = math.radians(90 * i + 24 + off)
            p, q = R @ Vector((math.cos(u), math.sin(u), 0)), R @ Vector((-math.sin(u), math.cos(u), 0))
            k.cyl("dark", m + p * big - q * .022, m + p * big + q * .022, .13, .13, 20, (1.0, .82, .7))
    # grass and moss at the corners
    for x, y, z, r in ((-.62, -.60, .06, .20), (.64, -.60, .06, .20), (-.52, .10, .52, .15), (.50, .02, .52, .15), (.74, .5, .1, .2), (-.76, .46, .1, .2)):
        v, f = lump(rng, (x, y, z), (r, r, r * .7), .3, 1.8, 3)
        k["bloom"].add(v, f, lin("#46601a"))
        blades(rng, k["bloom"], (x, y, z), (r, r, r * .8), int(620 * r), .17, .045, "#4f7016", "#c4dc58")
    return -4, 33


def rock(rng, k, at, size, turn=0, colour=(1, 1, 1)):
    """A block with a few flat faces, sunk a little into the ground: the hull of points on a rounded box."""
    bm = bmesh.new()
    for _ in range(15):
        p = Vector([rng.gauss(0, 1) for _ in range(3)]).normalized()
        p /= max(abs(c) for c in p) ** .72
        bm.verts.new((p.x * size[0] / 2, p.y * size[1] / 2, p.z * size[2] / 2))
    hull = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[e for e in hull["geom_interior"] if isinstance(e, bmesh.types.BMVert)], context="VERTS")
    bm.verts.index_update()
    R = rot("Z", turn)
    k["stone"].add([tuple(R @ v.co + Vector(at)) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces], colour)
    bm.free()


def warm_pool(rng, k):
    """A ring of a few fat rocks round milky turquoise water, a deck of five boards, and an iron pipe that pours in at the back, under a wisp of steam."""
    grey, warm, pale = (.56, .58, .56), (.66, .52, .38), (.80, .78, .70)
    ring = [Vector((math.cos(t) * 1.2, math.sin(t) * 1.16, .16)) for t in np.linspace(0, math.tau, 64, False)]
    k["glow"].add([(0, 0, .16)] + [tuple(p * .62 + Z * .06) for p in ring] + [tuple(p) for p in ring],
                  [(0, 1 + i, 1 + (i + 1) % 64) for i in range(64)] + [(1 + i, 65 + i, 65 + (i + 1) % 64, 1 + (i + 1) % 64) for i in range(64)],
                  [lin("#1c6a68")] + [lin("#227672")] * 64 + [lin("#6fb09e")] * 64)
    for r in (.17, .34, .52):                                                                 # rings where the water lands
        k["glow"].add([(q * math.cos(t) + .22, .52 + q * .8 * math.sin(t), .185) for q in (r, r + .05) for t in np.linspace(0, math.tau, 40, False)],
                      [(i, (i + 1) % 40, 40 + (i + 1) % 40, 40 + i) for i in range(40)], lin("#a4d8c8" if r < .3 else "#5ba89b"))
    for x, y, w in ((-.35, -.42, .22), (.52, -.30, .20), (.05, -.60, .16), (-.62, -.10, .13)):
        k.ball("glow", (x, y, .19), (w, .022, .002), lin("#8fd6cc"))
    for deg, out, w, d, h, turn, c in ((68, 1.16, .52, .40, .52, 8, grey), (40, 1.24, .80, .62, .98, 20, pale), (12, 1.24, .50, .56, .64, 60, warm), (-14, 1.24, .48, .56, .58, 100, grey),
                                       (-38, 1.25, .56, .46, .54, -40, warm), (-62, 1.22, .52, .40, .46, -22, grey), (-88, 1.18, .60, .40, .48, 3, pale), (-114, 1.20, .50, .42, .44, 20, warm),
                                       (-138, 1.24, .62, .48, .58, 38, grey), (-163, 1.24, .50, .54, .52, 80, pale), (174, 1.26, .46, .46, .48, 95, warm), (90, 1.2, .5, .4, .5, 0, grey)):
        t = math.radians(deg)
        at = (math.cos(t) * out * 1.06, math.sin(t) * out * 1.05, h * .28)
        rock(rng, k, at, (w * 1.34, d * 1.16, h * 1.3), turn, c)
        if deg in (40, -38, -114, -163):
            v, f = lump(rng, (at[0], at[1], at[2] + h * .50), (.17, .13, .05), .3, 2, 2)
            k["bloom"].add(v, f, lin("#5a7020"))
            blades(rng, k["bloom"], (at[0], at[1], at[2] + h * .50), (.15, .12, .06), 70, .11, .045, "#5a7a1a", "#c0d85c")
    for i, c in enumerate(((1.05, 1.02, .96), (.84, .82, .78), (1.0, .97, .92), None, (.92, .90, .86))):       # the deck: long boards, one mended
        x = -1.36 + i * .225
        k.box("aged wood" if c else "wood", (x, .80 + (i % 2) * .03, .52), (.20, 1.02, .10), colour=c or (1.15, 1.05, .95))
    k.box("dark", (-.91, .33, .38), (1.1, .10, .20), colour=(1.3, 1.05, .8))
    for i in range(2):
        k.box("aged wood", (-.78, .16 - i * .20, .36 - i * .11), (.74, .16, .07), colour=(.86, .84, .8))
    # the pipe: out of a block, over the rim, pouring
    k.box("concrete", (.22, 1.10, .34), (.60, .42, .72), colour=(.8, .78, .74))
    k.cyl("rust", (.22, 1.06, .80), (.22, .66, .74), .20, .20, 28, (.85, .75, .7))
    k.cyl("pale", (.22, .98, .79), (.22, .76, .755), .205, .205, 28, (.80, .76, .70))
    k.cyl("rust", (.22, .72, .75), (.22, .60, .73), .26, .26, 28, (.95, .8, .75))
    k.cyl("slurry", (.22, .61, .73), (.22, .595, .73), .19, .19, 28)
    k.ring("rust", (.22, 1.10, .96), .19, .04)
    k.cyl("dark", (.22, 1.10, .7), (.22, 1.10, .98), .05)
    for i in range(5):
        x = .22 + (i - 2) * .062
        k.tube("glow", [(x, .60, .66), (x * 1.0, .54, .60), (x + (i - 2) * .008, .50, .40), (x + (i - 2) * .02, .49, .17)], .040, lin(("#8fd0cc", "#d4f4ee", "#a4dcd6", "#e6fbf6", "#84c6c2")[i]))
    for x, y, r in ((.10, .46, .07), (.22, .42, .09), (.34, .46, .07)):
        k.ball("glow", (x, y, .18), (r, r * .6, .04), lin("#eefcf8"))
    mist(k, [(.46, .0, .45, .36, .55), (.60, .10, .85, .36, .48), (.50, .15, 1.30, .34, .42), (.64, .2, 1.7, .30, .30), (-.34, -.25, .45, .30, .45), (-.26, -.1, .85, .28, .32)], 5)
    return 0, 54


def mist(k, puffs, seed):
    """Steam: one sheet that faces the viewer, as thick as its puffs (x, y, z, radius, strength), torn by noise."""
    n, rng = 90, np.random.default_rng(seed)
    e = math.radians(54)
    up = np.array((0, math.sin(e), math.cos(e)))
    pts = np.array([p[:3] for p in puffs])
    x, y = pts[:, 0], pts @ up
    u, v = np.meshgrid(np.linspace(x.min() - .8, x.max() + .8, n), np.linspace(y.min() - .8, y.max() + .8, n), indexing="ij")
    waves = [(rng.uniform(2, 9, 2) * rng.choice((-1, 1), 2), rng.uniform(0, 6)) for _ in range(9)]
    torn = sum(np.sin(u * a + v * b + p + 1.2 * np.sin(v * 3 + p)) for (a, b), p in waves) / 9 ** .5
    thick = 1 - np.prod([1 - s * np.exp(-((u - a) ** 2 + (v - b) ** 2) / (r * .7) ** 2) for a, b, (*_, r, s) in zip(x, y, puffs)], 0)
    thick = np.clip(thick * (1 + .45 * torn) - .04, 0, .8).reshape(-1, 1)
    front = np.array((0, -math.cos(e), math.sin(e))) * 3
    k["mist"].add(np.array((1, 0, 0)) * u.reshape(-1, 1) + up * v.reshape(-1, 1) + front, [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1) for i in range(n - 1) for j in range(n - 1)], np.repeat(thick, 3, 1))


ICONS = {f.__name__.replace("_", "-"): f for f in (planter_box, rainwater_collector, lamp_post_pole, wind_pole, wind_turbine,
                                                   timber_wind_turbine,
                                                   wind_turbine_2, solar_kiln, solar_furnace, solar_rover,
                                                   sunflower_tracker, restoration_port, solar_locomotive, charging_post,
                                                   biogas_digester, biogas_generator, garden_pond_rectangle, garden_pond_bean,
                                                   garden_pond_round, sun_lily, sprinkler, warm_pool)}


def frame_up(scene, elev):
    """Point the camera down by `elev` degrees and fit the model; buildings show more front than tiles do."""
    cam = scene.camera
    e = math.radians(elev)
    back, up = Vector((0, -math.cos(e), math.sin(e))), Vector((0, math.sin(e), math.cos(e)))
    bpy.context.view_layer.update()
    pts = np.concatenate([np.array([ob.matrix_world @ v.co for v in ob.data.vertices])
                          for ob in scene.objects if ob.type == "MESH"])
    x, y = pts[:, 0], pts @ np.array(up)
    cam.data.ortho_scale = 1.04 * max(np.ptp(x), np.ptp(y))
    cam.location = X * (x.min() + x.max()) / 2 + up * (y.min() + y.max()) / 2 + back * 20
    cam.rotation_euler = (math.pi / 2 - e, 0, 0)


def light(scene):
    """The tiles' light brought round to the front, so walls and doors read."""
    for ob in [o for o in scene.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(ob)
    for to, power, angle, col in (((-.55, -.50, .75), 4.1, 5, (1, .95, .86)),
                                  ((.9, .25, .35), 1.8, 12, (.70, .84, 1)),
                                  ((.3, -.9, .25), .18, 40, (1, .95, .9))):
        s = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        s.data.energy, s.data.angle, s.data.color = power, math.radians(angle), col
        s.rotation_euler = Vector(to).to_track_quat("Z", "Y").to_euler()
        scene.collection.objects.link(s)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = .13


if __name__ == "__main__":
    out, *names = sys.argv[sys.argv.index("--") + 1:]
    for name in names or ICONS:
        scene = studio()
        light(scene)
        kit = Kit()
        turn, elev = ICONS[name](random.Random(name), kit)
        kit.build(turn)
        frame_up(scene, elev)
        scene.render.filepath = os.path.join(os.path.abspath(out), name + ".png")
        bpy.ops.render.render(write_still=True)
