"""Item icons for the garden tiers, paths, overgrown concretes and the seed bomb.

One studio for all of them, so they share vanilla's angle, light and proportions (README.md here):
    blender -b --factory-startup --python art/icons/icon_studio.py -- OUT_DIR [name ...]
Then art/icons/grade.py sizes and grades the renders into 64 px icons with mipmaps.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

TURN = math.radians(20)      # vanilla concrete's turn: a wide dark front, a narrow lit left side
SIDE = 0.74                  # block height for a 1 x 1 top, as concrete's
TO_CAMERA = Vector((0, -1, 1)).normalized()
UP = Vector((0, 0, 1))


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


# ------------------------------------------------------------------------------------ studio
def studio():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = kind
            prefs.get_devices()
            for d in prefs.devices:
                d.use = d.type == kind
            sc.cycles.device = "GPU"
            break
        except TypeError:
            pass
    sc.cycles.samples = 160
    sc.cycles.use_denoising = False
    sc.render.resolution_x = sc.render.resolution_y = 768
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.color_mode = "RGBA"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.4
    cam.location = Vector((0, 0, .5)) + TO_CAMERA * 10
    cam.rotation_euler = (math.radians(45), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    # key from the upper left (vanilla's sun, raised so tops outshine sides); a cool rim, back right; a weak fill
    for to, power, angle, col in (((-.50, .10, .86), 5.6, 4, (1, .96, .88)),
                                  ((.85, .45, .25), 1.5, 10, (.72, .84, 1)),
                                  ((-.35, -.8, .35), .22, 30, (1, .95, .9))):
        s = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        s.data.energy, s.data.angle, s.data.color = power, math.radians(angle), col
        s.rotation_euler = Vector(to).to_track_quat("Z", "Y").to_euler()
        sc.collection.objects.link(s)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.75, .85, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .13
    return sc


def material(name, dark, light, scale=8, rough=.8, edge=.0, bump=.3, vcol=False, gloss=.3, cut=False):
    """Two tones broken up by noise. `edge` paints convex edges pale, as vanilla's icons do;
    `cut` darkens toward the block's foot; `vcol` multiplies by the mesh's own colour."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = gloss
    tc = n.new("ShaderNodeTexCoord")
    nz = n.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value, nz.inputs["Detail"].default_value = scale, 5
    l.new(tc.outputs["Object"], nz.inputs["Vector"])
    rp = n.new("ShaderNodeValToRGB")
    e = rp.color_ramp.elements
    e[0].position, e[1].position = .36, .64
    e[0].color, e[1].color = (*lin(dark), 1), (*lin(light), 1)
    l.new(nz.outputs["Fac"], rp.inputs["Fac"])
    out = rp.outputs["Color"]

    def mix(mode, a, fac, colour):
        x = n.new("ShaderNodeMixRGB")
        x.blend_type = mode
        l.new(a, x.inputs[1])
        for value, socket in ((fac, x.inputs[0]), (colour, x.inputs[2])):
            if isinstance(value, bpy.types.NodeSocket):
                l.new(value, socket)
            else:
                socket.default_value = value
        return x.outputs["Color"]

    def ramp(value, lo, hi, top):
        mr = n.new("ShaderNodeMapRange")
        mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[4].default_value = lo, hi, top
        l.new(value, mr.inputs[0])
        return mr.outputs[0]

    if vcol:
        at = n.new("ShaderNodeAttribute")
        at.attribute_name = "col"
        out = mix("MULTIPLY", at.outputs["Color"], 1.0, out)
    geo = n.new("ShaderNodeNewGeometry")
    if edge:
        out = mix("MIX", out, ramp(geo.outputs["Pointiness"], .52, .60, edge), (*lin("#e6e0d0"), 1))
    if cut:
        xyz = n.new("ShaderNodeSeparateXYZ")
        l.new(geo.outputs["Position"], xyz.inputs[0])
        out = mix("MULTIPLY", out, ramp(xyz.outputs[2], .72, -.02, .75), (.18, .16, .18, 1))
    l.new(out, b.inputs["Base Color"])
    if bump:
        bp = n.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = bump, .03
        l.new(nz.outputs["Fac"], bp.inputs["Height"])
        l.new(bp.outputs["Normal"], b.inputs["Normal"])
    return m


def link(name, me, mat, turn):
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.rotation_euler.z = TURN if turn else 0
    return ob


class Mesh:
    """Gathers coloured pieces into one mesh."""
    def __init__(self):
        self.v, self.f, self.c, self.n = [], [], [], 0

    def add(self, v, f, colour=(1, 1, 1)):
        v = np.asarray(v, float)
        self.v.append(v)
        self.f += [tuple(i + self.n for i in q) for q in f]
        self.c.append(np.broadcast_to(np.asarray(colour, float), (len(v), 3)))
        self.n += len(v)

    def build(self, name, mat, turn=True):
        me = bpy.data.meshes.new(name)
        v = np.concatenate(self.v)
        me.from_pydata(v.tolist(), [], self.f)
        a = me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.c_[np.concatenate(self.c), np.ones(len(v))].astype(np.float32).ravel())
        return link(name, me, mat, turn)


_ball = {}


def ball(sub=3):
    if sub not in _ball:
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        bm.verts.ensure_lookup_table()
        _ball[sub] = (np.array([v.co[:] for v in bm.verts]), [tuple(v.index for v in f.verts) for f in bm.faces])
        bm.free()
    return _ball[sub]


def lump(rng, at, size, rough=.12, freq=1.6, sub=4, square=0.0):
    """A ball pushed about by noise; `square` pulls it toward a cushion."""
    v, f = ball(sub)
    off = Vector((rng.uniform(-90, 90), rng.uniform(-90, 90), 0))
    if square:
        v = np.sign(v) * np.abs(v) ** (1 - square)
    k = np.array([1 + rough * (noise.noise(Vector(p) * freq + off) + .5 * noise.noise(Vector(p) * freq * 2.7 + off))
                  for p in v])
    return v * k[:, None] * np.asarray(size) + np.asarray(at), f


# ------------------------------------------------------------------------------------ parts
def sod(rng, mat, ragged=.075, height=SIDE):
    """The cut earth under a tile: facetted sides and a torn foot, like landfill's."""
    N = 44
    m = Mesh()
    a = np.linspace(-.5, .5, N)
    off = Vector((rng.uniform(0, 90), rng.uniform(0, 90), 0))

    def put(p):
        d = max(0, 1 - p.z / height)
        r = noise.noise(p * 3 + off) * .8 + noise.noise(p * 8 + off) * .4
        ridge = abs(noise.noise(Vector((p.x * 7, p.y * 7, p.z * 1.6)) + off))
        k = .94 - .13 * d ** 1.6 + .09 * r - .10 * ridge
        z = p.z
        if d > .55:                                  # the foot hangs in uneven teeth
            z += (d - .55) / .45 * ragged * (1.7 * noise.noise(Vector((p.x * 5, p.y * 5, 7)) + off) + .1)
        return p.x * k, p.y * k, z

    for side in range(5):
        v = []
        for i in a:
            for j in a:
                z = (j + .5) * height
                v.append(put(Vector([(i, -.5, z), (.5, i, z), (-i, .5, z), (-.5, -i, z), (i, j, height)][side])))
        m.add(v, [(i * N + j, (i + 1) * N + j, (i + 1) * N + j + 1, i * N + j + 1)
                  for i in range(N - 1) for j in range(N - 1)])
    return m.build("sod", mat)


def blades(rng, m, centre, radii, count, length, width, dark, light, lean=.8):
    """Broad short leaves growing out of a cushion: few and chunky, they survive 32 px."""
    for _ in range(count):
        t, z = rng.uniform(0, math.tau), rng.uniform(.0, 1)
        r = math.sqrt(1 - z * z)
        nrm = Vector((r * math.cos(t), r * math.sin(t), z))
        p = Vector(centre) + Vector((nrm.x * radii[0], nrm.y * radii[1], nrm.z * radii[2])) * .94
        d = (nrm * lean + UP * (1 - lean) + Vector([rng.gauss(0, .3) for _ in range(3)])).normalized()
        s = d.cross(Vector([rng.gauss(0, 1) for _ in range(3)])).normalized() * width * rng.uniform(.7, 1.2)
        L = length * rng.uniform(.6, 1.25)
        droop = Vector((nrm.x, nrm.y, -.4)) * L * .25
        c0, c1 = np.array(lin(dark)), np.array(lin(light)) * rng.uniform(.7, 1.25)
        mid = p + d * L * .55 + droop * .3
        m.add([p - s * .6, p + s * .6, mid - s, mid + s, p + d * L + droop],
              [(0, 1, 3, 2), (2, 3, 4)], [c0, c0, (c0 + c1) / 2, (c0 + c1) / 2, c1])


def turf(rng, dark="#4d6812", light="#cadb4c", cells=3, rise=.17, blade=.062, count=260):
    """The top as a few cushions of turf, the way landfill's and the Gleba soils' tops are quilted."""
    base, leaves = Mesh(), Mesh()
    s = 1 / cells
    for i in range(cells):
        for j in range(cells):
            at = ((i + .5) * s - .5 + rng.uniform(-.09, .09) * s, (j + .5) * s - .5 + rng.uniform(-.09, .09) * s,
                  SIDE - .01)
            rad = (s * .50, s * .50, rise * rng.uniform(.85, 1.25))
            v, f = lump(rng, at, rad, .16, square=.25)
            base.add(v, f, np.array(lin(dark)) * rng.uniform(.85, 1.15))
            if count:
                blades(rng, leaves, at, rad, count, blade, .023, dark, light)
    tone = material("tone", "#c8c8c8", "#ffffff", 14, .8, bump=.2, vcol=True)
    base.build("turf", tone)
    if leaves.n:
        leaves.build("blades", tone)


def frame(normal, spin=0.0):
    q = Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix()
    return np.array(q @ Matrix.Rotation(spin, 3, "Z"))


def petals(m, at, R, r, n, length, width, reach, lift, colour, tip=None, thick=.10, cup=0.0):
    """A ring of n petals: flattened balls about the head's axis (the columns of R)."""
    v, f = ball(2)
    c0, c1 = np.array(lin(colour)), np.array(lin(tip or colour))
    p0 = v * np.array([length, width, thick]) * r
    t = (p0[:, 0] / (length * r) + 1) / 2
    p0[:, 2] += cup * r * t ** 2
    p0[:, 0] += reach * r
    M = Matrix.Rotation(-lift, 3, "Y")
    for i in range(n):
        p = p0 @ np.array(Matrix.Rotation(math.tau * i / n, 3, "Z") @ M).T
        m.add(p @ R.T + np.asarray(at), f, c0 + (c1 - c0) * t[:, None])


def heart(m, at, R, r, colour, squash=.6, lift=.12):
    v, f = ball(3)
    m.add((v * np.array([1, 1, squash]) * r + np.array([0, 0, lift * r])) @ R.T + np.asarray(at), f, lin(colour))


def head(rng, m, kind, at, r, colour, tip=None, centre="#f2b41c", face=.75):
    """A flower head at `at` (block space), turned most of the way to the camera."""
    cam = Matrix.Rotation(-TURN, 3, "Z") @ TO_CAMERA
    d = (cam * face + UP * (1 - face) + Vector([rng.gauss(0, .1) for _ in range(3)])).normalized()
    R = frame(d, rng.uniform(0, 6))
    if kind == "daisy":
        petals(m, at, R, r, 9, .38, .17, .60, .12, colour, tip)
        heart(m, at, R, r * .33, centre, .7, .4)
    elif kind == "poppy":
        petals(m, at, R, r, 5, .48, .46, .46, .30, colour, tip, .07, .15)
        heart(m, at, R, r * .27, centre, .8, .7)
    elif kind == "rose":                             # rings of petals closing on the middle
        for n, L, reach, lift in ((7, .42, .58, .12), (6, .36, .42, .55), (5, .28, .25, .95)):
            petals(m, at, R, r, n, L, .36, reach, lift, colour, tip, .08, .12)
        heart(m, at, R, r * .24, centre, 1, 1)


def tube(m, pts, r, colour, sides=8, taper=0.0):
    pts = [Vector(p) for p in pts]
    v, f = [], []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        R = d.to_track_quat("Z", "Y").to_matrix()
        k = r * (1 - taper * i / (len(pts) - 1))
        v += [p + R @ Vector((math.cos(a) * k, math.sin(a) * k, 0)) for a in np.linspace(0, math.tau, sides, False)]
    for i in range(len(pts) - 1):
        f += [(i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j)
              for j in range(sides)]
    m.add(v, f, colour)


def spire(rng, m, stem, foot, height, r, colour, tip, lean=(0, 0)):
    """A lupin: whorls of florets narrowing to the tip."""
    foot = Vector(foot)
    axis = Vector((lean[0], lean[1], 1)).normalized()
    v, f = ball(2)
    rows = 8
    for i in range(rows):
        t = i / (rows - 1)
        rad = r * (1.05 - .82 * t)
        n = max(3, int(round(7 - 4 * t)))
        c = np.array(lin(colour)) * (1 - t) + np.array(lin(tip)) * t
        for k in range(n):
            a = math.tau * (k + .5 * (i % 2)) / n + rng.uniform(-.1, .1)
            p = foot + axis * height * (.22 + .78 * t) + Vector((math.cos(a), math.sin(a), 0)) * rad * .62
            s = rad * .55 + .012
            m.add(v * np.array([s, s, s * 1.15]) + np.array(p), f, c * rng.uniform(.8, 1.2))
    tube(stem, [foot, foot + axis * height], .018, lin("#5c8a2a"))


def leaf(m, foot, direction, normal, length, width, dark, light, fold=.35, curl=.25):
    """A broad leaf: folded along a pale midrib, curling at the tip."""
    d, nrm = Vector(direction).normalized(), Vector(normal).normalized()
    s = d.cross(nrm).normalized()
    nrm = s.cross(d)
    rows, cols, v, c = 14, 9, [], []
    for i in range(rows):
        t = i / (rows - 1)
        w = width * math.sin(math.pi * min(1, t * .94 + .05) ** .8) ** .9
        for j in range(cols):
            u = j / (cols - 1) * 2 - 1
            vein = .5 + .5 * math.cos((t * 7 - abs(u) * 1.2) * math.tau)
            v.append(Vector(foot) + d * length * t + s * u * w +
                     nrm * (abs(u) * w * fold - curl * length * t * t + .012 * vein * abs(u)))
            k = 1.0 if abs(u) < .15 else .25 + .4 * vein * abs(u) + .2 * t
            c.append(np.array(lin(dark)) * (1 - k) + np.array(lin(light)) * k)
    m.add(v, [(i * cols + j, i * cols + j + 1, (i + 1) * cols + j + 1, (i + 1) * cols + j)
              for i in range(rows - 1) for j in range(cols - 1)], c)


def soil():
    return material("soil", "#3b2817", "#8a6440", 6, .95, edge=.22, bump=.7, cut=True)


def bloom():
    return material("bloom", "#d8d8d8", "#ffffff", 10, .55, bump=0, vcol=True, gloss=.35)


# ------------------------------------------------------------------------------------ icons
WHITE = ("#f4eee0", "#ffffff", "#f2b41c")


def garden_grass(rng):
    """Tier 1: lawn first, three small daisies."""
    sod(rng, soil())
    turf(rng)
    m = Mesh()
    for x, y, r in ((-.24, .20, .135), (.22, .05, .125), (-.12, -.27, .125)):
        head(rng, m, "daisy", (x, y, SIDE + .19), r, *WHITE)
    m.build("flowers", bloom())


def flower_meadow(rng):
    """Tier 2: long grass, and red poppies standing over it."""
    sod(rng, soil())
    turf(rng, "#5a6c14", "#dcd85c", blade=.13, count=200)
    m, s = Mesh(), Mesh()
    red = ("#b81408", "#f2492a", "#241a16")
    for x, y, h, r, kind, colours in ((-.24, .24, .36, .19, "poppy", red), (.24, .16, .31, .18, "poppy", red),
                                      (-.04, -.18, .27, .20, "poppy", red), (.02, .40, .30, .12, "daisy", WHITE),
                                      (-.36, -.14, .22, .12, "daisy", WHITE), (.32, -.24, .22, .12, "daisy", WHITE)):
        tube(s, [(x, y, SIDE), (x, y, SIDE + h)], .016, lin("#5c8a2a"))
        head(rng, m, kind, (x, y, SIDE + h), r, *colours)
    s.build("stems", bloom())
    m.build("flowers", bloom())


def cottage_garden(rng):
    """Tier 3: lupin spires; the only tier that breaks upward."""
    sod(rng, soil())
    turf(rng)
    m, s = Mesh(), Mesh()
    for x, y, h, r, c, t, lean in ((-.25, .20, .56, .125, "#5a35c8", "#b49af4", (-.10, 0)),
                                   (.05, .28, .66, .13, "#5a35c8", "#b49af4", (0, 0)),
                                   (.31, .14, .50, .12, "#c02c86", "#f59ad0", (.10, 0))):
        spire(rng, m, s, (x, y, SIDE + .04), h, r, c, t, lean)
    for x, y in ((-.26, -.18), (.04, -.12), (.30, -.24)):
        head(rng, m, "daisy", (x, y, SIDE + .20), .115, *WHITE)
    s.build("stems", bloom())
    m.build("flowers", bloom())


def flower_garden(rng):
    """Tier 4: big roses filling the top."""
    sod(rng, soil())
    turf(rng, "#3c6014", "#a4c844")
    m = Mesh()
    pink, cream, red = ("#d0326c", "#ff9cc0", "#a81c50"), ("#f0cf8c", "#fff4d8", "#e09a30"), ("#a01224", "#ee4a4a", "#700a18")
    for x, y, r, colours in ((-.25, .22, .225, pink), (.22, .24, .20, cream), (.02, -.08, .245, red),
                             (-.33, -.25, .165, cream), (.34, -.16, .19, pink)):
        head(rng, m, "rose", (x, y, SIDE + .20), r, *colours)
    m.build("flowers", bloom())


def flower_carpet(rng):
    """Tier 5: no lawn left; each cushion is one drift of blossom."""
    sod(rng, soil())
    turf(rng, "#24400e", "#24400e", rise=.15, count=0)
    P, V, Y, W, R = (("#b02c74", "#f088b8"), ("#4a30b4", "#9a86e0"), ("#c88010", "#f0c040"),
                     ("#a89e88", "#ece6d6"), ("#a01810", "#e4553a"))
    drifts = {(0, 2): V, (1, 2): W, (2, 2): R, (0, 1): Y, (1, 1): P, (2, 1): V, (0, 0): P, (1, 0): V, (2, 0): Y}
    m = Mesh()
    s = 1 / 3
    for (i, j), (c, t) in drifts.items():
        for k in range(12):                          # a sunflower-seed spread over the cushion
            a, q = k * 2.399963, math.sqrt((k + .5) / 12)
            nrm = Vector((math.cos(a) * q, math.sin(a) * q, 1.1)).normalized()
            at = ((i + .5) * s - .5 + math.cos(a) * q * s * .5, (j + .5) * s - .5 + math.sin(a) * q * s * .5,
                  SIDE + .03 + .17 * math.sqrt(1 - q * q * .85))
            petals(m, at, frame(nrm, a), .078, 5, .50, .40, .50, .15, c, t, .14)
            heart(m, at, frame(nrm), .021, "#a05010" if (c, t) == Y else "#f0c040", 1, .5)
    m.build("flowers", bloom())


def gravel_path(rng):
    """Chunky grey and buff stones heaped over a block of dry earth."""
    sod(rng, material("dry", "#4a3a28", "#957a55", 6, .95, edge=.22, bump=.7, cut=True), height=SIDE - .02)
    m = Mesh()
    tones = ["#7f7c74", "#7f7c74", "#918d83", "#66645f", "#94805f", "#7d6748", "#a39e90"]
    placed = []
    for r0, tries in ((.125, 160), (.095, 400), (.065, 900), (.045, 900)):
        for _ in range(tries):
            r = r0 * rng.uniform(.88, 1.12)
            x, y = rng.uniform(-.47, .47), rng.uniform(-.47, .47)
            if any((x - a) ** 2 + (y - b) ** 2 < (.86 * (r + c)) ** 2 for a, b, c in placed):
                continue
            placed.append((x, y, r))
            v, f = lump(rng, (0, 0, 0), (r * rng.uniform(1, 1.2), r, r * .66), .34, 1.3, 3, square=.12)
            v = v @ np.array(Matrix.Rotation(rng.uniform(0, 3.1), 3, "Z")).T
            m.add(v + np.array([x, y, SIDE + r * .28]), f, np.array(lin(rng.choice(tones))) * rng.uniform(.85, 1.15))
    m.build("stones", material("stone", "#b4b4b4", "#ffffff", 9, .85, edge=.3, bump=.5, vcol=True))
    g = Mesh()                                       # one weed in the corner
    blades(rng, g, (.33, -.36, SIDE + .02), (.07, .07, .05), 55, .17, .024, "#3c4f0e", "#a4b83c", .5)
    g.build("weed", bloom())


def box(at, size, bevel, mat, jitter, rng):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=4, affect="EDGES", profile=.6)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > .08], cuts=14, use_grid_fill=True)
    off = Vector((rng.uniform(0, 90),) * 3)
    for v in bm.verts:
        v.co += Vector([noise.noise(v.co * 6 + off + Vector((k * 9, 0, 0))) for k in range(3)]) * jitter
    me = bpy.data.meshes.new("box")
    bm.to_mesh(me)
    bm.free()
    link("box", me, mat, True).location = Matrix.Rotation(TURN, 3, "Z") @ Vector(at)


def moss(rng, spots, tufts=()):
    m, g = Mesh(), Mesh()
    for x, y, z, r in spots:
        v, f = lump(rng, (x, y, z), (r, r, r * .55), .3, 1.8, 4)
        m.add(v, f, np.array(lin("#4a6414")) * rng.uniform(.8, 1.2))
        blades(rng, g, (x, y, z), (r, r, r * .55), int(2600 * r), .034, .015, "#526a12", "#c6d44a")
    for at in tufts:
        blades(rng, g, at, (.05, .05, .04), 32, .17, .022, "#3c4f0e", "#b0c040", .45)
    w = material("moss", "#b0b0b0", "#ffffff", 16, .95, bump=.6, vcol=True)
    m.build("moss", w)
    g.build("mossleaf", w)


def concrete(dark, light):
    return material("concrete", dark, light, 9, .85, edge=.6, bump=.6, cut=True)


def overgrown_concrete(rng):
    """Vanilla concrete's block and paver pattern, its joints and front corner taken by moss."""
    mat = concrete("#6c6c69", "#95948f")
    box((0, 0, (SIDE - .07) / 2), (.98, .98, SIDE - .07), .025, mat, .012, rng)
    j = .045
    # columns of pavers: x edges, then the y cuts of each column
    for x0, x1, cuts in ((-.5, -.14, (-.5, .02, .5)), (-.14, .22, (-.5, -.16, .30, .5)), (.22, .5, (-.5, .10, .5))):
        for y0, y1 in zip(cuts, cuts[1:]):
            box(((x0 + x1) / 2, (y0 + y1) / 2, SIDE - .05 + rng.uniform(-.012, .012)),
                (x1 - x0 - j, y1 - y0 - j, .13), .022, mat, .010, rng)
    z = SIDE
    spots = [(-.14, y, z, rng.uniform(.045, .075)) for y in np.linspace(-.46, .1, 6)]
    spots += [(.22, y, z, rng.uniform(.04, .07)) for y in np.linspace(-.48, -.1, 4)]
    spots += [(x, -.16, z, rng.uniform(.045, .07)) for x in np.linspace(-.12, .2, 4)]
    spots += [(x, .02, z, .05) for x in np.linspace(-.46, -.2, 3)]
    spots += [(-.46, -.42, z + .02, .15), (-.33, -.48, z, .12), (-.49, -.27, z, .10), (-.47, -.49, z - .14, .12),
              (-.40, -.50, z - .27, .08), (-.22, -.50, z - .08, .08), (.24, -.50, z - .05, .08)]
    moss(rng, spots, [(-.40, -.36, z + .08), (.22, -.06, z + .02)])


def overgrown_refined(rng):
    """Vanilla refined concrete's notched slab, moss filling the notches."""
    mat = concrete("#747472", "#969694")
    for w, d in ((1.06, .62), (.62, 1.06)):
        box((0, 0, SIDE / 2), (w, d, SIDE), .03, mat, .005, rng)
    z = SIDE
    moss(rng, [(-.37, -.37, z - .16, .15), (-.40, -.33, z - .02, .12), (-.31, -.42, z - .02, .11),
               (-.36, -.42, z - .32, .10), (-.27, -.30, z + .02, .10), (.37, -.36, z - .10, .11), (.33, -.33, z, .08),
               (-.18, -.45, z + .01, .06), (.37, .37, z, .12), (-.47, -.16, z + .01, .07), (-.37, .36, z - .02, .10)],
         [(-.35, -.33, z + .06), (.36, .34, z + .06)])


def seed_bomb(rng):
    """A fist of clay and seed, bound with twine, a sprout breaking out: the grenade's tilt and light."""
    R, C = .60, Vector((0, 0, .5))
    right, up = Vector((1, 0, 0)), Vector((0, 1, 1)).normalized()

    def seen(x, y, z):                               # a direction as the camera sees it: right, up, toward it
        return (right * x + up * y + TO_CAMERA * z).normalized()

    v, f = ball(6)
    off = Vector((4, 9, 2))
    k = []
    for p in v:                                      # clods with creases between them
        p = Vector(p)
        d = noise.voronoi(p * 3.1 + off)[0]
        k.append(.955 + .20 * min(.22, d[1] - d[0]) + .012 * noise.noise(p * 9))
    m = Mesh()
    m.add(v * np.array(k)[:, None] * R + np.array(C), f)
    m.build("clay", material("clay", "#42230f", "#8c4e20", 4, .5, edge=.3, bump=.15, gloss=.6, cut=True), False)

    s = Mesh()                                       # seeds pressed in, big enough to count
    b, bf = ball(3)
    t = b[:, :1] * .5 + .5
    for p, a in (((-.70, -.05, .70), .4), ((-.05, .58, .80), 1.6), ((-.05, -.72, .70), -.5), ((.68, .10, .72), 2.2),
                 ((.50, -.68, .52), .9), ((-.48, -.66, .56), 2.7)):
        n = seen(*p)
        shape = b * np.array([.105, .066, .055]) * np.c_[np.ones(len(b)), 1 - .35 * t[:, 0], np.ones(len(b))]
        s.add(shape @ frame(n, a).T + np.array(C + n * R * .99), bf, np.array(lin("#e8c37c")) * (1 - .45 * t))
    s.build("seeds", bloom(), False)

    rope = Mesh()
    wide = .042
    for axis, lay in (((.50, .82, .10), 0), ((-.80, .55, .14), .035)):     # two turns each way, two strands a turn
        q = frame(seen(*axis))
        for side in (-1, 1):
            for strand in range(2):
                pts = []
                for i in range(420):
                    a = math.tau * i / 419
                    tw = a * 24 + strand * math.pi
                    rad = math.sqrt(1 - .085 ** 2) * R * (1.02 + lay) + math.cos(tw) * wide * .5
                    pts.append(np.array(C) + q @ np.array([math.cos(a) * rad, math.sin(a) * rad,
                                                           side * .085 * R + math.sin(tw) * wide * .5]))
                tube(rope, pts, wide * .6, lin("#d0a25a"), 8)
    rope.build("twine", material("twine", "#b8b8b8", "#ffffff", 22, .85, edge=.2, bump=.3, vcol=True, cut=True), False)

    top = C + seen(-.12, 1, .25) * R * .98
    fork = top + Vector((.05, 0, .13))
    st = Mesh()
    tube(st, [top - UP * .05, top + Vector((.02, 0, .08)), top + Vector((.05, 0, .15))], .038, lin("#8fae48"))
    leaf(st, fork, (.86, .10, .52), (-.35, -.62, .70), .60, .20, "#34620f", "#a8d23e")
    leaf(st, fork, (-.72, -.05, .62), (.35, -.70, .62), .44, .16, "#34620f", "#a8d23e")
    st.build("sprout", material("leaf", "#d0d0d0", "#ffffff", 7, .55, bump=0, vcol=True, gloss=.3), False)


ICONS = {"garden-grass": garden_grass, "flower-meadow": flower_meadow, "cottage-garden": cottage_garden,
         "flower-garden": flower_garden, "flower-carpet": flower_carpet, "gravel-path": gravel_path,
         "overgrown-concrete": overgrown_concrete, "overgrown-refined-concrete": overgrown_refined,
         "seed-bomb": seed_bomb}

if __name__ == "__main__":
    out, *names = sys.argv[sys.argv.index("--") + 1:]
    for name in names or ICONS:
        scene = studio()
        ICONS[name](random.Random(name))
        scene.render.filepath = os.path.join(os.path.abspath(out), name + ".png")
        bpy.ops.render.render(write_still=True)
