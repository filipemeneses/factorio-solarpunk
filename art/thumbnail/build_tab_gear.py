"""The living gear in few, bold shapes, for the crafting tab: modelled again with fewer parts, made the way build_gear.py makes the logo.

    blender -b --factory-startup -P art/thumbnail/build_tab_gear.py -- FACTORIO-ART OUT-FOLDER [SAMPLES] [SS]
    FACTORIO-ART/.venv/Scripts/python art/thumbnail/paint_gear.py FACTORIO-ART OUT-FOLDER --out OUT-FOLDER/painted.png
    uv run --no-project --with pillow --with numpy python art/thumbnail/make_tab_icon.py OUT-FOLDER

The same kit metals, solar glass, leaf material, sun and form passes as the logo, and the same paint-over. What differs:
- Nothing is smaller than a bolt of three pixels: no covers, rivets, pipe, lamp cage or ivy. The teeth are still eight (the user tried five).
- The hedge is one bush a tooth, of big leaves that lie over each other like scales.
- It is built for 256 px, twice the icon, at the kit's 64 px a metre: the painter's lines are then one pixel wide in the icon.
OUT-FOLDER/shadow.png is the shadow on the ground, which falls to the lower right, as on the game's own tab icons.
Needs Blender 5 and a graphics card.
"""
import json, math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Vector
sys.dont_write_bytecode = True
args = sys.argv[sys.argv.index('--') + 1:]
KIT, OUT = Path(args[0]), Path(args[1]).resolve()
SAMPLES, SS = (int(v) for v in (args[2:] + ['64', '3'][len(args) - 2:])[:2])
sys.path[:0] = [str(KIT / 'blender')]
import factorio_rig as fr
from fakit import panel
from fakit.geo import Builder
from fakit.leaves import leaf_material
from fakit.parts import DEFAULTS as PARTS

T, GREEN, PANES = 8, (4, 5, 6, 7), 6                                      # teeth from the north, anticlockwise; which of them are hedge; panes of glass
H, ROOT, FILL, RIM, HUB = .36, .755, .47, .550, .245                  # the gear's radius is 1
TILT, VIEW, SIZE = 38, 2.26, 256
SHIFT = (.075, .030)                                                # the camera's: room for the shadow
K, LIFT = SIZE / VIEW / 64, .05                                      # metres to the gear's radius, for 64 px a metre
tau = math.tau
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
polar = lambda r, a, z=0.: np.array([r * math.cos(a), r * math.sin(a), z])
at = [math.pi / 2 + i / T * tau for i in range(T)]

for o in list(bpy.data.objects): bpy.data.objects.remove(o)
scene = bpy.context.scene
fr.create_material_library(edge_highlights={'amount': .45}, metals='matte',
                           weathering=dict(chips=0, rust_tones=0, streaks=0, stains=.2, dust=0, scratches=0, opaque_rust=0, walls=.4, dents=0, speckle=0))
paint = lambda h, base='FA_Paint_Cream': fr.hex_material(h, base)
BLOCK = [paint(h) for h in ('#a8a298', '#a09b91', '#aea89c')]        # the logo's cast steel, a shade lighter: it is seen at an eighth of its size
PLATE = [paint(h) for h in ('#b4ada1', '#aca598', '#b9b2a5')]
RING, LIP, FRAME = paint('#878176'), paint('#bbb3a5', 'FA_Steel_Bare'), paint('#c6bcae', 'FA_Steel_Bare')
DARK, BOLT = paint('#4a453f', 'FA_Steel_Dark'), paint('#c4bdb2', 'FA_Steel_Bare')
HULL = paint('#7a4631', 'FA_Iron_Rusty')
COPPER, CAST, GASKET = paint('#d28753', 'FA_Copper'), paint('#c17948', 'FA_Copper'), paint('#1d1c1b', 'FA_Rubber')


# --- meshes ---------------------------------------------------------------------------------------------------------------
def put(name, V, F, mat, bevel=0, seg=3, aged=None, smooth=35):
    V = np.asarray(V, float) + (0, 0, LIFT)
    me = bpy.data.meshes.new(name); me.from_pydata((V * K).tolist(), [], [list(map(int, f)) for f in F]); me.validate()
    me.materials.append(mat); me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(smooth))
    o = bpy.data.objects.new(name, me); scene.collection.objects.link(o)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bevel * K; b.segments = seg; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(38); b.harden_normals = True
    if aged: o['fa_aged'] = ','.join(f'{k}={v}' for k, v in aged.items())
    return o


def joined(parts):
    V, F, n = [], [], 0
    for v, f in parts: V.append(np.asarray(v, float)); F += [[i + n for i in q] for q in f]; n += len(v)
    return np.concatenate(V), F


def prism(poly, z0, z1):
    n = len(poly); poly = np.asarray(poly, float)
    return np.r_[np.c_[poly, np.full(n, z0)], np.c_[poly, np.full(n, z1)]], [list(range(n))[::-1], list(range(n, 2 * n)), *([i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n))]


def turned(prof, n=160):
    """A closed profile [(r, z)], anticlockwise with r to the right, turned about z."""
    k, prof, A = len(prof), np.asarray(prof, float), np.arange(n) / n * tau
    V = np.concatenate([np.c_[prof[:, 0] * math.cos(a), prof[:, 0] * math.sin(a), prof[:, 1]] for a in A])
    return V, [[i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k] for i in range(n) for j in range(k)]


def dome(r, h, z, n=64, m=16):
    A = np.arange(n) / n * tau
    V = np.concatenate([[[0, 0, z + h]]] + [np.c_[r * math.sin(t) * np.cos(A), r * math.sin(t) * np.sin(A), np.full(n, z + h * math.cos(t))] for t in np.linspace(0, math.pi / 2, m + 1)[1:]])
    return V, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n] for j in range(m - 1) for i in range(n)]


def shrunk(poly, d):
    """An anticlockwise outline moved d inwards."""
    p = np.asarray(poly, float); a, b = p - np.roll(p, 1, 0), np.roll(p, -1, 0) - p
    na, nb = unit(np.c_[-a[:, 1], a[:, 0]]), unit(np.c_[-b[:, 1], b[:, 0]])
    m = unit(na + nb); return p + m * (d / np.maximum((m * nb).sum(1), .35))[:, None]


def tooth(a, foot=ROOT - .10):
    half = lambda r: np.interp(r, [ROOT, 1], [FILL + .13, FILL]) * tau / T / 2
    return np.array([polar(foot, a - half(ROOT))[:2], *(polar(1, a + t)[:2] for t in np.linspace(-half(1), half(1), 9)), polar(foot, a + half(ROOT))[:2]])


def bolt(p, r=.027, h=.024):
    A = np.arange(6) / 6 * tau + .3; ring = lambda q, z: np.c_[p[0] + q * np.cos(A), p[1] + q * np.sin(A), np.full(6, p[2] + z)]
    return np.r_[ring(r, -.004), ring(r, h * .75), ring(r * .74, h)], [[j * 6 + i, j * 6 + (i + 1) % 6, (j + 1) * 6 + (i + 1) % 6, (j + 1) * 6 + i] for j in range(2) for i in range(6)] + [list(range(12, 18))]


# --- the body: a rusty hull, cast teeth with a bolted plate, a ring, the lip round the glass -------------------------------------
put('hull', *turned([(RIM, -.04), (ROOT - .01, -.04), (ROOT - .01, .11), (RIM, .11)]), HULL, .012)
put('shadow-gap', *turned([(RIM, .09), (ROOT - .05, .09), (ROOT - .05, .17), (RIM, .17)]), DARK)
bolts = []
for i, a in enumerate(at):
    put(f'hull-tooth-{i}', *prism(shrunk(tooth(a), .012), -.04, .11), HULL, .014, aged=dict(rust=.7))
    if i in GREEN: continue
    put(f'gap-{i}', *prism(shrunk(tooth(a), .05), .09, .17), DARK)
    put(f'tooth-{i}', *prism(shrunk(tooth(a), .004), .145, H - .012), BLOCK[i % 3], .024, 4)
    put(f'tooth-plate-{i}', *prism(shrunk(tooth(a, ROOT - .01), .034), H - .03, H + .012), PLATE[i % 3], .012, 3, aged=dict(soot=.35, outline=.6))
    c, s = polar(1, a), polar(1, a + tau / 4)
    bolts += [bolt(c * .885 + s * v + (0, 0, H + .012)) for v in (-.088, .088)]
put('bolts', *joined(bolts), BOLT, .004, 2, smooth=25, aged=dict(outline=.45, soot=.2, rust=0))
put('ring', *turned([(RIM + .03, .145), (ROOT - .012, .145), (ROOT - .012, H - .030), (RIM + .03, H - .030)]), RING, .022, 4)
put('lip', *turned([(RIM - .004, .22), (RIM + .088, .22), (RIM + .088, H + .020), (RIM + .070, H + .045), (RIM + .014, H + .045), (RIM - .004, H + .030)]), LIP, .008, 3)
put('floor', *turned([(.05, .06), (RIM + .05, .06), (RIM + .05, .10), (.05, .10)], 64), GASKET)

# --- the roof: the sunflower tracker's glass in the logo's blue, as six panes with cells so large that they still show ----------------
GLASS = dict(glass=('#07183a', '#0c306a', '#175aa8', '#3a92dc'), lines=('#1d5490', '#2f7cc0', '#55a8e2', '#96d6f8'), dim=('#124178', '#205fa4', '#388bcb', '#68b5e6'), etch=('#05122a', '#0c2a56', '#164c88', '#2870b0'))
zz = lambda r: H * (.66 + .26 * (r - HUB) / (RIM - HUB)); slope = math.atan2(zz(RIM) - zz(HUB), RIM - HUB)
for i in range(PANES):
    am = (i + .5) / PANES * tau + math.pi / 2; k = K / math.cos(slope)
    root = bpy.data.objects.new(f'petal-{i}', None); scene.collection.objects.link(root); root.location = (0, 0, (zz(0) + LIFT + .010) * K); root.rotation_euler = (0, -slope, am)
    light = (1, 1.05, .96, 1.04, .95, 1.05)[i] * (.90 + .42 * math.cos(am - math.radians(25)))          # the roof is a shallow dish: its eastern side lies towards the sun
    tone = {n: ['#' + ''.join(f'{min(round(int(c[q:q + 2], 16) * light), 255):02x}' for q in (1, 3, 5)) for c in v] for n, v in GLASS.items()}
    cell = .150 * K
    panel.petal(Builder(f'petal-{i}', root, scene.collection), {**PARTS['petal'], 'radii': [(HUB - .03) * k, .462 * k, .551 * k], 'spread': math.degrees(2 * math.atan(math.tan(tau / PANES / 2) * math.cos(slope))),
                'gap': .013 * K, 'frame': .012 * K, 'depth': .022 * K, 'sunk': .006 * K, 'fall': .002 * K, 'seal': .006 * K, 'bars': [], 'bar': .022 * K, 'cells': [cell, cell * .866, cell * .577, .031 * K * i % cell],
                'tones': [.76, .88, .96, 1, 1.08, 1.18], 'seed': i, 'line': .023, 'clamp': None, 'paint': 'bare_steel#a3988c', 'bar_paint': 'bare_steel#aba094', **tone})
    a = i / PANES * tau + math.pi / 2; d, s = polar(1, a), polar(1, a + tau / 4)
    q0, q1 = d * HUB * .9 + (0, 0, zz(HUB) + .006), d * (RIM + .008) + (0, 0, zz(RIM) + .006)
    V = [q + s * w * .024 + (0, 0, z) for z in (0, .040) for q, w in ((q0, -1), (q1, -1), (q1, 1), (q0, 1))]
    put(f'bar-{i}', V, [[3, 2, 1, 0], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], FRAME, .008)

# --- the hub: cast copper with a broad foot, and the lamp without its cage --------------------------------------------------------
zf, ZL, RL = zz(HUB), H * 1.12, HUB - .052
put('hub-seal', *turned([(HUB - .02, zf - .03), (HUB + .045, zf - .03), (HUB + .045, zf + .016), (HUB - .02, zf + .016)], 96), GASKET)
put('hub-foot', *turned([(HUB - .06, zf - .02), (HUB + .032, zf - .02), (HUB + .032, zf + .040), (HUB - .06, zf + .040)], 96), CAST, .010, 3)
put('hub', *turned([(.10, zf), (HUB - .004, zf), (HUB - .008, zf + .075), (RL + .028, ZL + .006), (.10, ZL + .006)], 96), COPPER, .012, 3)
m = bpy.data.materials.new('Lamp_Sun'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']
lw, rp = N.new('ShaderNodeLayerWeight'), N.new('ShaderNodeValToRGB'); lw.inputs['Blend'].default_value = .42; e = rp.color_ramp.elements        # pale in the middle, deep orange at its edge
glow = lambda h: (*fr.hex_lin(h)[:3], 1)
e[0].position, e[0].color = .02, glow('#fff3b0'); e[1].position, e[1].color = .85, glow('#b04a0c')
for x, h in ((.24, '#ffd450'), (.54, '#f8a024')): q = e.new(x); q.color = glow(h)
L.new(lw.outputs['Facing'], rp.inputs[0]); L.new(rp.outputs[0], b.inputs['Emission Color'])
b.inputs['Base Color'].default_value = (.05, .02, 0, 1); b.inputs['Emission Strength'].default_value = .95; b.inputs['Roughness'].default_value = .15; b.inputs['Coat Weight'].default_value = .3
put('lens', *dome(RL, RL * .84, ZL), m, smooth=80)
ld = bpy.data.lights.new('sunlight', 'POINT'); ld.energy = 3.5 * K * K; ld.color = (1, .50, .14); ld.shadow_soft_size = .16 * K
lo = bpy.data.objects.new('sunlight', ld); lo.location = Vector((0, 0, H * 1.1 + .36 + LIFT)) * K; scene.collection.objects.link(lo)

# --- the hedge: a bush a tooth, and small ones between that carry it round the ring. Leaves in the logo's four greens ------------------
RAMPS = np.array([[fr.hex_lin('#' + h)[:3] for h in r] for r in (
    ('1e3210', '3f701c', '669f28', '95c63c', 'c4e06a'), ('172d15', '2b5e29', '478a36', '72b04b', 'a4d474'),
    ('2a3711', '55741b', '84a02a', 'b2c544', 'd8de78'), ('18300e', '32661a', '539626', '80bf3a', 'b2e064'))])
DEEP = paint('#16270f', 'FA_Paint_Green')
rs = np.random.default_rng(4); V, F, C, NORMALS, count = [], [], [], [], 0


def leaf(p, along, out, length, width, tone, kind, curl=.25, fold=.16, n=9):
    """A pointed leaf: its halves rise from a pale rib, its tip bends down. Its normals lean to `out`, the way its bush faces there."""
    global count
    along = unit(np.asarray(along, float)); up = unit(out - along * (out @ along)); side = np.cross(up, along)
    t = np.linspace(0, 1, n); w = width / 2 * np.sin(math.pi * t**.80)**.85; w[0], w[-1] = width * .03, 0; c = np.minimum(w * .5, width * .05)
    mid = np.asarray(p, float) + along * (t * length)[:, None] - up * (curl * length * t**2)[:, None]
    V.append(np.concatenate([mid + side * (s * x)[:, None] + up * (x * fold * 2)[:, None] for s, x in ((-1, w), (-1, c), (1, c), (1, w))]))
    x = np.clip(tone, 0, 1) * 4; lo = min(int(x), 3); rgb = RAMPS[kind][lo] * (1 - x + lo) + RAMPS[kind][lo + 1] * (x - lo)
    for i in range(n - 1):
        for j in range(3):
            F.append([count + q for q in ((j + 1) * n + i, j * n + i, j * n + i + 1, (j + 1) * n + i + 1)])
            C.extend([np.r_[np.clip(rgb * (1.10, 1.45, .88)[j], 0, 1), 1]] * 4); NORMALS.extend([unit(.62 * out + .38 * up + side * (.16, 0, -.16)[j])] * 4)
    count += 4 * n


def bush(p, r, size=.86):
    kind = lambda: int(rs.choice(4, p=(.36, .28, 0, .36)))
    X, G = turned([(.005, -.03), (r * .80, -.03), *((r * .84 * math.sin(t), p[2] + r * .84 * math.cos(t)) for t in np.linspace(math.pi / 2, .02, 9))], 28)
    put(f'core-{len(V)}', X + (p[0], p[1], 0), G, DEEP)
    for deg, n in ((0, 1), (36, 5), (66, 8), (94, 10)):                # rows from the top down
        t, a0 = math.radians(deg), rs.uniform(0, tau)
        for i in range(n):
            a = a0 + i / n * tau + rs.normal(0, .10); d = np.array([math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)])
            down = np.array([math.cos(t) * math.cos(a), math.cos(t) * math.sin(a), -math.sin(t)]); l = r * size * rs.uniform(.92, 1.10)
            leaf(p + d * r * .86 - down * l * .45, down + d * .34, d, l, l * .66, .36 + .34 * d[2] - .15 * d[0] + .05 * d[1] + rs.normal(0, .06), kind())
    for z in np.arange(p[2] - .02, .05, -r * .40):                     # and down the side, nearly to the ground
        a0 = rs.uniform(0, tau)
        for k in range(11):
            a = a0 + k / 11 * tau + rs.normal(0, .1); d = polar(1, a)
            leaf((p[0], p[1], z) + d * r * .84, d * .22 + (0, 0, -1), d, min(r * .95, z * 1.05), r * .66, .17 + .17 * z / p[2] - .10 * d[0] + rs.normal(0, .05), kind())


w = FILL * tau / T / 2
for i in GREEN: bush(polar(1.03 - w * 1.2, at[i], H * 1.06), w * 1.24)
for a in (at[GREEN[0]] + (i - .5) * tau / T for i in range(len(GREEN) + 1)): bush(polar(RIM + .125, a, H * .74), .11)
me = bpy.data.meshes.new('leaves'); me.from_pydata(((np.concatenate(V) + (0, 0, LIFT)) * K).tolist(), [], F)
me.color_attributes.new('tone', 'FLOAT_COLOR', 'CORNER').data.foreach_set('color', np.array(C, np.float32).ravel())
me.materials.append(leaf_material(.30)); me.shade_smooth(); me.normals_split_custom_set(np.array(NORMALS).tolist())
scene.collection.objects.link(bpy.data.objects.new('leaves', me))

# --- the kit's sun and sky -------------------------------------------------------------------------------------------------------
wide = VIEW * K
cfg = fr.merged_config({'name': 'gear', 'tiles': [2 * K, 2 * K], 'canvas': [wide, wide], 'px_per_tile': 64, 'metals': 'matte', 'anchor': 'center', 'samples': SAMPLES, 'look': 'None',
                        'exposure': 0, 'sun_strength': 5, 'world_strength': .55, 'sun_soft_deg': None, 'sun_angle_deg': 5, 'pass_ao_distance': .3})
rig = fr.setup_rig(scene, cfg)
for q in ('FA_Ground', 'FA_TileSquareGuide', 'FA_FootprintGuide'): bpy.data.objects[q].hide_render = True
cam, tilt = scene.camera, math.radians(TILT); mid = (H / 2 + LIFT) * K
cam.location = Vector((SHIFT[0] * K, SHIFT[1] * K, mid)) + Vector((0, -math.sin(tilt), math.cos(tilt))) * 60; cam.rotation_euler = (tilt, 0, 0); cam.data.ortho_scale = wide
r = scene.render; r.resolution_x = r.resolution_y = SIZE * SS; r.filepath = str(OUT / 'render.png')
OUT.mkdir(parents=True, exist_ok=True)
form = fr.FormPasses(scene, cfg); form.frame(str(OUT), 0); bpy.context.view_layer.update()
meta = fr.form_pass_meta(rig, cfg)
bpy.ops.render.render(write_still=True)
ppm = SIZE / wide
(OUT / 'meta.json').write_text(json.dumps({**meta, 'ss': SS, 'px_per_m': ppm, 'tilt': TILT, 'lift': LIFT * K, 'k': K,
                                          'center': [SIZE / 2 - SHIFT[0] * K * ppm, SIZE / 2 + (mid * math.sin(tilt) + SHIFT[1] * K * math.cos(tilt)) * ppm]}))

# --- the shadow alone: the gear hides from the camera, the ground catches what it keeps from a high sun at the upper left ----------------
scene.render.use_compositing = False                                # or the form passes of the gear would be written over
for o in scene.objects: o.visible_camera = False
bpy.ops.mesh.primitive_plane_add(size=12 * K); bpy.context.object.is_shadow_catcher = True
ld.energy = 0; rig['sun'].rotation_euler = (-Vector((-.42, .24, 1.50))).to_track_quat('-Z', 'Y').to_euler()
for n in scene.world.node_tree.nodes:
    if n.type == 'BACKGROUND':
        for q in list(n.inputs['Strength'].links): scene.world.node_tree.links.remove(q)
        n.inputs['Strength'].default_value = 0
scene.cycles.samples, scene.cycles.use_denoising, r.film_transparent, r.filepath = 16, False, True, str(OUT / 'shadow.png')
bpy.ops.render.render(write_still=True)
print('done', OUT)
