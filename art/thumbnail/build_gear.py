"""The living gear, second version: the same floating gear as build_building.py, made like the mod's new buildings.

    python FACTORIO-ART/tools/slots.py render -- blender -b --factory-startup -P art/thumbnail/build_gear.py -- FACTORIO-ART OUT-FOLDER [SAMPLES] [SS]

It writes OUT-FOLDER/render.png (600 px times SS) with its form passes and meta.json; paint_gear.py paints over it and saves gear.png.
Needs Blender 5 (form passes) and a graphics card: half a minute. Draft: 16 samples, SS 1.

Outline, camera, sizes and the places of the hedge's clumps are those of the first version, so both pictures lie over each other.
Everything is written in the gear's own measure (its radius is 1) and built K times as large, so that the kit's metal, which is
made for 64 px a metre, has its grain and wear at the right size.
"""
import json, math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Vector
sys.dont_write_bytecode = True
args = sys.argv[sys.argv.index('--') + 1:]
KIT, OUT = Path(args[0]), Path(args[1]).resolve()
SAMPLES, SS = (int(v) for v in (args[2:] + ['96', '3'][len(args) - 2:])[:2])
sys.path[:0] = [str(KIT / 'blender'), str(Path(__file__).resolve().parent)]
import factorio_rig as fr, solarglass

K, LIFT = 4.0, .075                                                # metres to the gear's radius; the hull goes under water, the kit's ground does not
T, H = 8, .36
RO, RR, RIM, HUB = 1.0, .765, .555, .235
TILT, VIEW, SIZE = 34, 2.3, 600                                    # the camera's tilt, how much it sees, and the picture's width
tau = math.tau
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
polar = lambda r, a, z=0.: np.array([r * math.cos(a), r * math.sin(a), z])

for o in list(bpy.data.objects): bpy.data.objects.remove(o)
scene = bpy.context.scene
fr.create_material_library(edge_highlights={'amount': .3}, metals='matte',
                           weathering=dict(chips=0, rust_tones=0, streaks=0, stains=.2, dust=0, scratches=0, opaque_rust=0, walls=.4, dents=0, speckle=0))
paint = lambda h, base='FA_Paint_Cream': fr.hex_material(h, base)
BLOCK = [paint(h) for h in ('#9a948b', '#948f86', '#a09a8f', '#979289')]            # cast teeth, each its own tone
PLATE = [paint(h) for h in ('#9f988d', '#999288', '#a39c90', '#9c958a')]            # the plates bolted on them
RING, LIP, FRAME = paint('#979186'), paint('#aba396', 'FA_Steel_Bare'), paint('#aba094', 'FA_Steel_Bare')
DARK, BOLT = paint('#4a453f', 'FA_Steel_Dark'), paint('#b3aca1', 'FA_Steel_Bare')
HULL, KEEL = paint('#6b3d2b', 'FA_Iron_Rusty'), paint('#4a2c22', 'FA_Iron_Rusty')
COPPER, CAST, FLANGE = paint('#cc8150', 'FA_Copper'), paint('#c17948', 'FA_Copper'), paint('#6d6354', 'FA_Pipe_Flange')
GASKET = paint('#1d1c1b', 'FA_Rubber')


# --- meshes ---------------------------------------------------------------------------------------------------------------
def put(name, V, F, mat, bevel=0, seg=2, aged=None, smooth=35):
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


def prism(poly, z0, z1, grow=0.):
    """An outline (n, 2), anticlockwise, between two heights."""
    n = len(poly); poly = np.asarray(poly, float)
    V = np.r_[np.c_[poly, np.full(n, z0)], np.c_[poly * (1 + grow), np.full(n, z1)]]
    return V, [list(range(n))[::-1], list(range(n, 2 * n)), *([i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n))]


def slab(poly, z0, z1, hole=.5):
    """The same for the whole gear, as a ring round a hole: a flat cap of 480 corners would be filled across the gaps between the teeth."""
    p = np.asarray(poly, float); q = unit(p) * hole; n = len(p)
    V = np.concatenate([np.c_[a, np.full(n, z)] for a, z in ((q, z0), (p, z0), (p, z1), (q, z1))])
    return V, [[j * n + i, j * n + (i + 1) % n, (j + 1) % 4 * n + (i + 1) % n, (j + 1) % 4 * n + i] for i in range(n) for j in range(4)]


def turned(prof, n=192, a0=0., a1=tau):
    """A closed profile [(r, z)], anticlockwise seen from the south with r to the right, turned about z: all round, or an arc with end caps."""
    whole, k, prof = a1 - a0 > tau - 1e-6, len(prof), np.asarray(prof, float)
    A = np.linspace(a0, a1, n, endpoint=not whole); m = len(A)
    V = np.concatenate([np.c_[prof[:, 0] * math.cos(a), prof[:, 0] * math.sin(a), prof[:, 1]] for a in A])
    F = [[i * k + j, (i + 1) % m * k + j, (i + 1) % m * k + (j + 1) % k, i * k + (j + 1) % k] for i in range(m if whole else m - 1) for j in range(k)]
    return V, F if whole else F + [list(range(k)), list(range((m - 1) * k, m * k))[::-1]]


def swept(path, section, up=(0, 0, 1), closed=False):
    """A section (n, 2: sideways, up) drawn along a path."""
    P, S = np.asarray(path, float), np.asarray(section, float); m, k = len(P), len(S)
    t = unit(np.roll(P, -1, 0) - np.roll(P, 1, 0)) if closed else unit(np.gradient(P, axis=0))
    side = np.cross(t, up); bad = np.linalg.norm(side, axis=1) < .05
    if bad.any(): side[bad] = side[~bad][0] if (~bad).any() else (1, 0, 0)
    side = unit(side); top = np.cross(side, t)
    V = (P[:, None] + side[:, None] * S[None, :, :1] + top[:, None] * S[None, :, 1:]).reshape(-1, 3)
    F = [[i * k + j, i * k + (j + 1) % k, (i + 1) % m * k + (j + 1) % k, (i + 1) % m * k + j] for i in range(m if closed else m - 1) for j in range(k)]
    return V, F if closed else F + [list(range(k))[::-1], list(range((m - 1) * k, m * k))]


rounds = lambda r, n=14: np.c_[np.cos(np.arange(n) / n * tau) * r, np.sin(np.arange(n) / n * tau) * r]
flat = lambda w, h: np.array([(-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)])


def stud(p, n=(0, 0, 1), r=.012, h=.012, sides=6, washer=0.):
    """A bolt head (six sides, on a washer) or a rivet (round, domed), standing at p along n."""
    n = unit(np.asarray(n, float)); u = unit(np.cross(n, (0, 0, 1) if abs(n[2]) < .9 else (0, 1, 0))); w = np.cross(n, u); out = []
    def stack(rows, m):
        A = np.arange(m) / m * tau + .3
        V = np.concatenate([p + n * z + (u * np.cos(A)[:, None] + w * np.sin(A)[:, None]) * q for q, z in rows])
        return V, [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(len(rows) - 1) for j in range(m)] + [list(range((len(rows) - 1) * m, len(rows) * m))]
    if washer: out.append(stack([(washer, -.002), (washer, h * .22), (washer * .9, h * .3)], 16))
    out.append(stack([(r, -.002), (r, h * .8), (r * .8, h)], 6) if sides == 6 else stack([(r, -.002), (r * .92, h * .5), (r * .55, h * .92), (r * .2, h)], 12))
    return joined(out)


# --- the gear's outline ---------------------------------------------------------------------------------------------------
def R(t):
    x = np.abs(((np.asarray(t) * T / tau + .5) % 1) - .5) * 2
    return np.interp(x, [0, .44, .60, 1], [RO, RO, RR, RR])


def shrunk(poly, d):
    """An anticlockwise outline moved d inwards."""
    p = np.asarray(poly, float); a, b = p - np.roll(p, 1, 0), np.roll(p, -1, 0) - p
    na, nb = unit(np.c_[-a[:, 1], a[:, 0]]), unit(np.c_[-b[:, 1], b[:, 0]])
    m = unit(na + nb); return p + m * (d / np.maximum((m * nb).sum(1), .35))[:, None]


def tooth(d, foot=.0, side=None):
    """One tooth's outline from its foot (a radius) out, d inside the gear's at its end and `side` (a third of d) at its flanks; it points east."""
    side = d / 3 if side is None else side
    half = lambda r: np.interp(r, [RR, RO], [.60, .44]) * tau / T / 2
    A = np.linspace(-half(RO), half(RO), 9)
    far = np.c_[np.cos(A), np.sin(A)] * (1 - d + side); root = [polar(foot, half(RR) * RR / foot * .985)[:2], polar(foot, -half(RR) * RR / foot * .985)[:2]]
    return shrunk(np.r_[far, root], side)


def spun(poly, a):
    return np.asarray(poly) @ np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]])


gear = np.array([polar(float(R(a)), a)[:2] for a in np.arange(T * 60) / (T * 60) * tau])

# --- the hull: a rusty body in the water, a rubbing strake, rivets -----------------------------------------------------------
put('hull', *slab(shrunk(gear, .006), -.07, .135), HULL, .010, aged=dict(rust=.7))
put('strake', *slab(shrunk(gear, .0), .078, .112), KEEL, .010)
rows = []
for q in range(0, len(gear), 6):
    a, b = gear[q - 1], gear[(q + 1) % len(gear)]; n = unit(np.array([(b - a)[1], -(b - a)[0], 0.]))
    rows.append(stud(np.r_[gear[q], .032] - n * .006, n, .0085, .008, 12))
put('hull-rivets', *joined(rows), HULL)
put('shadow-gap', *slab(shrunk(gear, .045), .12, .17), DARK)

# --- eight cast teeth, set against a ring of eight castings, each with its plate and bolts --------------------------------------
TOP = .331
bolts, rivets = [], []
for i in range(T):
    a, m = i / T * tau, i % 4
    put(f'tooth-foot-{i}', *prism(spun(tooth(.014, .70, .0), a), .148, .186), RING, .006)
    put(f'tooth-{i}', *prism(spun(tooth(.030, .70, .001), a), .180, TOP - .010), BLOCK[m], .013, 3)
    put(f'tooth-plate-{i}', *prism(spun(shrunk(tooth(.030, .708, .001), .011), a), TOP - .016, TOP + .006), PLATE[m], .006, aged=dict(soot=.35, outline=.6))
    c, s = polar(1, a), polar(1, a + tau / 4)
    for u, v in ((.920, .126), (.920, -.126), (.768, .138), (.768, -.138)):
        bolts.append(stud(c * u + s * v + (0, 0, TOP + .006), r=.0135, h=.011, washer=.019))
    # the little cover the first version had: now a frame with a lid and two bolts
    lid = np.array([(.838, -.066), (.914, -.066), (.914, .066), (.838, .066)])
    put(f'cover-{i}', *prism(spun(lid, a), TOP + .004, TOP + .013), BLOCK[m], .005)
    put(f'cover-lid-{i}', *prism(spun(shrunk(lid, .012), a), TOP + .012, TOP + .025), LIP, .005)
    for v in (-.034, .034): bolts.append(stud(c * .876 + s * v + (0, 0, TOP + .025), r=.0125, h=.013, washer=.018))
    # ribs and rivets on the walls that face the viewer
    wall = spun(tooth(.030, .70, .001), a)
    for p, q in zip(wall, np.roll(wall, -1, 0)):
        d = q - p; n = unit(np.array([d[1], -d[0], 0.])); L = np.hypot(*d)
        if L > .12 and n[1] < .3:
            for t in (.2, .5, .8): rivets.append(stud(np.r_[p + d * t, .222], n, .0095, .009, 12)); rivets.append(stud(np.r_[p + d * t, .290], n, .0095, .009, 12))
    A = np.linspace(-.15, .15, 4)
    for t in A: rivets.append(stud(np.r_[polar(RO - .030, a + t)[:2], .204], polar(1, a + t), .0095, .009, 12)); rivets.append(stud(np.r_[polar(RO - .030, a + t)[:2], .290], polar(1, a + t), .0095, .009, 12))
    g = .010
    put(f'ring-{i}', *turned([(RIM + .06, .16), (RR - .030, .16), (RR - .030, .328), (RIM + .06, .328)], 28, a - tau / T / 2 + g, a + tau / T / 2 - g), RING, .012, 3)
    b = a + tau / T / 2                                               # a strap over every joint of the ring
    put(f'strap-{i}', *turned([(RIM + .140, .30), (RR - .034, .30), (RR - .034, .337), (RIM + .140, .337)], 5, b - .050, b + .050), PLATE[(i + 1) % 4], .005)
    for t in (-.030, .030): bolts.append(stud(polar(.7135, b + t, .337), r=.010, h=.012))
put('ring-core', *turned([(RIM + .05, .14), (RR - .045, .14), (RR - .045, .29), (RIM + .05, .29)], 96), DARK)

# --- the machined rim round the glass: a bolted flange, a groove, a rounded lip ------------------------------------------------
put('flange', *turned([(RIM + .045, .29), (RIM + .094, .29), (RIM + .094, .342), (RIM + .045, .342)]), PLATE[1], .007, 3)
put('groove', *turned([(RIM + .035, .28), (RIM + .059, .28), (RIM + .059, .346), (RIM + .035, .346)]), DARK)
put('lip', *turned([(RIM - .004, .24), (RIM + .052, .24), (RIM + .052, .366), (RIM + .042, .380), (RIM + .008, .380), (RIM - .004, .372)]), LIP, .005, 2)
for i in range(24): bolts.append(stud(polar(RIM + .077, (i + .5) / 24 * tau, .342), r=.0095, h=.010, washer=.013))
put('bolts', *joined(bolts), BOLT, smooth=25, aged=dict(outline=.45, soot=.2, rust=0))
put('rivets', *joined(rivets), PLATE[0])

# --- the copper line round the steel side: saddles, flanged joints, both ends bent down into the ring --------------------------
a0, a1, rp, zp = math.radians(97), math.radians(207), RIM + .1185, .350
way = [polar(rp, a, zp) for a in np.linspace(a0, a1, 60)]
for end, da in ((0, -1), (-1, 1)):
    a = (a0, a1)[end]; bend = [polar(rp, a + da * (.062 / rp) * math.sin(t), zp - .062 * (1 - math.cos(t))) for t in np.linspace(.2, math.pi / 2, 8)]
    way = bend[::-1] + way if end == 0 else way + bend
    foot = polar(rp, a + da * .062 / rp, .31)
    put(f'pipe-foot-{end}', *joined([stud(foot, r=.036, h=.026, sides=12)]), FLANGE)
put('pipe', *swept(way, rounds(.0235, 18)), COPPER, aged=dict(rust=.5))
for j, a in enumerate(np.linspace(a0 + .10, a1 - .10, 4)):
    for t in (-.011, .011): put(f'pipe-flange-{j}{t > 0:d}', *swept([polar(rp, a + t - .0085, zp), polar(rp, a + t + .0085, zp)], rounds(.0320, 20)), FLANGE, .002)
for j, a in enumerate(np.linspace(a0 + .10, a1 - .10, 4)[:-1] + (a1 - a0 - .2) / 6):
    put(f'saddle-{j}', *turned([(rp - .020, .322), (rp + .040, .322), (rp + .040, .334), (rp - .020, .334)], 3, a - .018, a + .018), DARK, .003)
    put(f'saddle-band-{j}', *swept([polar(rp + math.cos(t) * .0275, a, zp + math.sin(t) * .0275) for t in np.linspace(-.5, math.pi + .5, 16)], flat(.024, .005) - (0, .002), polar(1, a + tau / 4)), DARK)

# --- the solar roof: eight petals of two panes, each its own shade, in bars with a rib, on dark gaskets -------------------------
def glass(name, h, glow):
    m = solarglass.solar_material(h).copy(); m.name = f'FA_Pane_{name}'; b = solarglass._bsdf(m)
    old = b.inputs['Base Color'].links[0].from_socket; m.node_tree.links.new(old, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = glow
    b.inputs['Coat Weight'].default_value = .25; b.inputs['Coat Roughness'].default_value = .12; return m


solarglass.HEX = .132
PANES = [glass(n, h, g) for n, h, g in (('a', '#1f638c', .34), ('b', '#1c5a84', .26), ('c', '#246e98', .42))]
zz = lambda r: H * (.60 + .30 * (r - HUB) / (RIM - HUB)); MID = (HUB + RIM) / 2 + .02; tone = np.random.default_rng(3)
for i in range(T):
    am = (i + 1) / T * tau
    for lo, hi in ((HUB, MID), (MID, RIM)):
        V, F, UM, UC, nA, nR = [], [], [], [], 10, 4
        for j in range(nR + 1):
            for k in range(nA + 1):
                r = lo + (hi - lo) * j / nR; w = (k / nA - .5) * 2 * r * math.tan(tau / T / 2) * .97
                V.append((r * math.cos(am) - w * math.sin(am), r * math.sin(am) + w * math.cos(am), zz(r) + .05 * (k / nA - .5) * (1 if i % 2 else -1))); UM.append(V[-1][:2]); UC.append((j / nR, k / nA))
        F = [(q, q + nA + 1, q + nA + 2, q + 1) for j in range(nR) for q in range(j * (nA + 1), j * (nA + 1) + nA)]
        o = put(f"pane-{i}-{'HUB' if lo == HUB else 'MID'}", V, F, PANES[tone.integers(3)])
        for name, uv in (('metres', UM), ('cell', UC)):
            l = o.data.uv_layers.new(name=name)
            for lp in o.data.loops: l.data[lp.index].uv = uv[lp.vertex_index]
    a = (i + .5) / T * tau; inner, outer = polar(HUB * .9, a, zz(HUB) + .008), polar(RIM + .004, a, zz(RIM) + .008)
    put(f'gasket-{i}', *swept([inner, outer], flat(.062, .008)), GASKET)
    put(f'bar-{i}', *swept([inner + (0, 0, .006), outer + (0, 0, .006)], flat(.044, .012)), FRAME, .003)
    put(f'bar-rib-{i}', *swept([inner + (0, 0, .016), outer + (0, 0, .016)], flat(.019, .020)), LIP, .004)
    shoe = polar(RIM - .030, a, zz(RIM - .03) + .010)
    put(f'shoe-{i}', *swept([shoe - polar(.026, a), shoe + polar(.028, a)], flat(.078, .026)), FRAME, .005)
    put(f'shoe-bolts-{i}', *joined([stud(shoe + polar(t, a + tau / 4) + (0, 0, .025), r=.010, h=.011) for t in (-.026, .026)]), BOLT, smooth=25)
cross = [(MID / math.cos(tau / T / 2) * math.cos((i + .5) / T * tau), MID / math.cos(tau / T / 2) * math.sin((i + .5) / T * tau), zz(MID) + .006) for i in range(T)]
for i in range(T):
    p, q = np.array(cross[i]), np.array(cross[(i + 1) % T]); d = (q - p) * .06
    put(f'cross-gasket-{i}', *swept([p + d, q - d], flat(.044, .007)), GASKET)
    put(f'cross-{i}', *swept([p + d + (0, 0, .005), q - d + (0, 0, .005)], flat(.027, .014)), FRAME, .003)
put('glass-seat', *turned([(RIM - .024, zz(RIM) - .02), (RIM + .004, zz(RIM) - .02), (RIM + .004, zz(RIM) + .022), (RIM - .024, zz(RIM) + .022)]), FRAME, .004)
put('glass-seal', *turned([(RIM - .036, zz(RIM) - .02), (RIM - .020, zz(RIM) - .02), (RIM - .020, zz(RIM) + .010), (RIM - .036, zz(RIM) + .010)]), GASKET)
put('floor', *turned([(.05, .06), (RIM + .05, .06), (RIM + .05, .10), (.05, .10)], 64), GASKET)

# --- the hub: cast copper with a bolted foot and eight webs, a steel bezel, and the lamp ---------------------------------------
zf = zz(HUB)
put('hub-seal', *turned([(HUB - .02, zf - .03), (HUB + .040, zf - .03), (HUB + .040, zf + .014), (HUB - .02, zf + .014)], 96), GASKET)
put('hub-foot', *turned([(HUB - .06, zf - .02), (HUB + .030, zf - .02), (HUB + .030, zf + .030), (HUB - .06, zf + .030)], 96), CAST, .007, 3)
put('hub', *turned([(.12, zf), (HUB - .012, zf), (HUB - .012, zf + .062), (HUB - .022, zf + .084), (HUB - .044, H * 1.08), (.12, H * 1.08)], 96), COPPER, .008, 3)
put('hub-band', *turned([(HUB - .05, zf + .046), (HUB - .002, zf + .046), (HUB - .002, zf + .066), (HUB - .05, zf + .066)], 96), CAST, .006, 3)
webs = []
for i in range(T):
    a = i / T * tau
    webs.append(prism([(HUB - .055, -.010), (HUB + .018, -.010), (HUB + .018, .010), (HUB - .055, .010)], zf + .02, zf + .05))
    V, F = webs.pop(); V[5:7, 0] = HUB - .008; V[4:, 2] = H * 1.06; V[5:7, 2] = zf + .070
    webs.append((np.c_[spun(V[:, :2], a), V[:, 2]], F))
put('hub-webs', *joined(webs), CAST, .004)
put('hub-bolts', *joined([stud(polar(HUB + .011, (i + .5) / T * tau + t, zf + .030), r=.0115, h=.013, washer=.016) for i in range(T) for t in (-.17, .17)]), BOLT, smooth=25)
RL, ZL = HUB - .076, H * 1.08
put('bezel', *turned([(RL - .006, ZL - .05), (RL + .034, ZL - .05), (RL + .034, ZL + .012), (RL + .028, ZL + .022), (RL + .004, ZL + .022), (RL - .006, ZL + .010)], 96), CAST, .004, 2)

m = bpy.data.materials.new('Lamp_Sun'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']
lw, rp = N.new('ShaderNodeLayerWeight'), N.new('ShaderNodeValToRGB'); lw.inputs['Blend'].default_value = .42; e = rp.color_ramp.elements
e[0].position, e[0].color = .0, (1, .84, .42, 1); e[1].position, e[1].color = .85, (.42, .040, .003, 1); q = e.new(.40); q.color = (1, .38, .026, 1)
tint, dim = N.new('ShaderNodeAttribute'), N.new('ShaderNodeMix'); tint.attribute_name = 'groove'; dim.data_type = 'RGBA'; dim.blend_type = 'MULTIPLY'; dim.inputs[0].default_value = 1
L.new(lw.outputs['Facing'], rp.inputs[0]); L.new(rp.outputs[0], dim.inputs[6]); L.new(tint.outputs['Color'], dim.inputs[7])
L.new(dim.outputs[2], b.inputs['Emission Color']); L.new(dim.outputs[2], b.inputs['Base Color'])
b.inputs['Emission Strength'].default_value = 1.32; b.inputs['Roughness'].default_value = .15; b.inputs['Coat Weight'].default_value = .7
prof, col = [(0, RL * .80)], [1.0]                                     # a Fresnel lens: a bull's eye, then prisms, each with a dark step
for t0, t1 in zip(np.linspace(.30, 1.5, 7)[:-1], np.linspace(.30, 1.5, 7)[1:]):
    for f, rise, c in ((.0, .97, .45), (.16, 1.035, 1.), (.9, 1.0, .92)):
        t = t0 + (t1 - t0) * f; prof.append((RL * math.sin(t) * rise, RL * .80 * math.cos(t) * rise)); col.append(c)
prof, seg = np.array(prof), 64
V = np.concatenate([np.c_[r * np.cos(np.arange(seg) / seg * tau), r * np.sin(np.arange(seg) / seg * tau), np.full(seg, ZL + z)] for r, z in prof[1:]] + [[[0, 0, ZL + prof[0, 1]]]])
F = [[j * seg + k, (j + 1) * seg + k, (j + 1) * seg + (k + 1) % seg, j * seg + (k + 1) % seg] for j in range(len(prof) - 2) for k in range(seg)] + [[len(V) - 1, k, (k + 1) % seg] for k in range(seg)]
o = put('lens', V, F, m, smooth=24)
shade = o.data.color_attributes.new('groove', 'FLOAT_COLOR', 'POINT')
shade.data.foreach_set('color', np.repeat(np.array(col[1:] + [1.0]), [seg] * (len(prof) - 1) + [1])[:, None].repeat(4, 1).astype(np.float32).ravel())

RC = RL + .020                                                     # the cage: two flat hoops, a ring round them, a boss on top, feet on the bezel
dome = lambda t, a, r=RC: np.array([r * math.sin(t) * math.cos(a), r * math.sin(t) * math.sin(a), ZL + (RL * .80 + r - RL) * math.cos(t)])
for j, a in enumerate((math.radians(45), math.radians(135))):
    put(f'cage-{j}', *swept([dome(t, a) for t in np.linspace(-math.pi / 2, math.pi / 2, 36)], flat(.020, .012) - (0, .006), (0, 0, 1)), DARK, .003)
put('cage-ring', *swept([dome(.86, a, RC + .003) for a in np.arange(64) / 64 * tau], rounds(.0065, 10), closed=True), DARK)
put('cage-boss', *stud(dome(0, 0, RC + .004), r=.021, h=.012, sides=12), DARK)
put('cage-feet', *joined([stud(polar(RL + .018, math.radians(45 + 90 * i), ZL + .020), r=.022, h=.012, sides=12) for i in range(4)]), DARK)

ld = bpy.data.lights.new('sunlight', 'POINT'); ld.energy = 5 * K * K; ld.color = (1, .50, .14); ld.shadow_soft_size = .16 * K
lo = bpy.data.objects.new('sunlight', ld); lo.location = Vector((0, 0, H * 1.05 + .34 + LIFT)) * K; scene.collection.objects.link(lo)

# --- the hedge: the first version's clumps, now of separate folded leaves in four greens -----------------------------------------
RAMPS = np.array([[fr.hex_lin('#' + h)[:3] for h in r] for r in (
    ('1e3210', '3f701c', '669f28', '95c63c', 'c4e06a'),              # box, spring green
    ('172d15', '2b5e29', '478a36', '72b04b', 'a4d474'),              # deeper, a little blue
    ('2a3711', '55741b', '84a02a', 'b2c544', 'd8de78'),              # olive to lime
    ('18300e', '32661a', '539626', '80bf3a', 'b2e064'))])           # fresh leaf green
rs = np.random.default_rng(5); D = np.array([math.cos(math.radians(-38)), math.sin(math.radians(-38))]); clumps = []
side_of = lambda x, y: x * D[0] + y * D[1] + .05 * math.sin(9 * x - 5 * y) + .04 * math.sin(13 * y + 2)
inner, top = RIM + .055, H * .93
for big in (1, 0):
    for _ in range(26000 if big else 34000):
        a, q = rs.uniform(0, tau), math.sqrt(rs.uniform(inner**2, 1)); r = rs.uniform(.075, .105) if big else rs.uniform(.045, .07)
        lim = float(min(R(a), R(a - .03), R(a + .03))) - (.06 if big else .02)
        if q > lim: continue
        x, y = q * math.cos(a), q * math.sin(a); s = side_of(x, y)
        if s < 0 and (big or s < -.30 or rs.random() > .02 * (1 + s / .30)): continue
        edge = max(min(1, (lim - q) / .12, (q - inner) / .08), 0); p = np.array([x, y, top + (.045 * edge if big else -.01)])
        if all(np.linalg.norm(p - c) > (.74 if big and t > .07 else .62) * (r + t) for c, t, *_ in clumps): clumps.append((p, r, 0))
for a in np.linspace(0, tau, 330):                                   # down the sides, nearly to the water
    q = float(R(a)) - .03; x, y = q * math.cos(a), q * math.sin(a)
    if side_of(x, y) > .0:
        for z in (.08, .18, .27): clumps.append((np.array([x, y, z + rs.uniform(-.03, .03)]), rs.uniform(.05, .07), 1))
rs = np.random.default_rng(11); P, O, Q, C, Z = [], [], [], [], []
for p, r, w in clumps:
    n = int((430 if not w else 150) * (r / .09)**1.9); d = unit(rs.normal(size=(n, 3))); d[:, 2] = np.where(w, d[:, 2] * .6, np.abs(d[:, 2]))
    d = unit(d); far = rs.uniform(.35, 1, n)**.5; rag = 1 + .20 * np.sin(d[:, 0] * 5 + p[0] * 20) * np.cos(d[:, 1] * 4 + p[1] * 20); loose = np.where(rs.random(n) < .05, 1.28, 1)
    P.append(p + d * (far * rag * loose * r)[:, None] * (1.08, 1.08, 1.0)); O.append(unit(d + (0, 0, .2)))
    south = max(0, -p[1] / max(np.hypot(p[0], p[1]), .1)); young = .10 * (loose > 1)
    Q.append((.51 if not w else .32 + .10 * south) + .06 * rs.normal() + .34 * (d[:, 2] - .45) * far - .21 * d[:, 0] * far + .08 * d[:, 1] * far - .42 * (1 - far) + young + rs.normal(0, .025, n))
    v = .5 + .5 * math.sin(3.1 * p[0] + 1.3) * math.cos(2.7 * p[1] - .4)                # which green: it drifts along the hedge, and single clumps step out of line
    kind = int(np.clip(v * 4 + rs.normal(0, .8), 0, 3.99)); K4 = np.full((n, 4), .10); K4[:, kind] = .70; C.append(K4); Z.append(np.full(n, .040 + .008 * rs.normal()).clip(.030, .054))
# ivy: runners that leave the hedge over the steel, a leaf at every turn; and sprigs of green in the seams
def runner(path, step, size, tone):
    path = np.asarray(path, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]
    at = np.arange(0, s[-1], step); X = np.stack([np.interp(at, s, path[:, k]) for k in range(3)], 1); n = len(X)
    fade = np.linspace(1, .55, n); X = X + rs.normal(0, .55, (n, 3)) * (.030, .030, .006) * fade[:, None] + (0, 0, .008)
    P.append(X); O.append(unit(np.c_[rs.normal(0, .22, (n, 2)), np.ones(n)])); Q.append(tone + rs.normal(0, .11, n)); K4 = np.full((n, 4), .1); K4[:, 3] = .7; C.append(K4); Z.append(size * fade * rs.uniform(.8, 1.2, n))
    put(f'stem-{len(P)}', *swept(path + (0, 0, .004), rounds(.0045, 6)), paint('#4d4a2a', 'FA_Paint_Green'))


deg = math.radians
curl = lambda r, a, z, k: [polar(r(t), deg(a(t)), z(t) if callable(z) else z) + (0, 0, .004 * math.sin(k * t)) for t in np.linspace(0, 1, 40)]
runner(curl(lambda t: RIM + .072 + .018 * math.sin(9 * t), lambda t: 50 + 30 * t, .352, 5), .0085, .040, .50)
runner(curl(lambda t: RIM + .030 + .022 * math.sin(7 * t + 1), lambda t: 236 - 27 * t, .386, 5), .0085, .040, .52)
runner(curl(lambda t: .80 + .10 * t, lambda t: 228 - 8 * t + 3 * math.sin(6 * t), TOP + .008, 5), .009, .038, .50)
for a, r, n in [(deg(119), .716, 14), (deg(163), .716, 14), (deg(203), .722, 26), (deg(78), .720, 14), (deg(151), .716, 10), (deg(208), .712, 12)]:
    X = polar(r, a, .336) + rs.normal(0, 1, (n, 3)) * (.015, .015, .004); P.append(X); O.append(unit(np.c_[rs.normal(0, .4, (n, 2)), np.ones(n)]))
    Q.append(.46 + rs.normal(0, .12, n)); K4 = np.full((n, 4), .1); K4[:, 0] = .7; C.append(K4); Z.append(rs.uniform(.022, .036, n))
P, O, Q, C, Z = map(np.concatenate, (P, O, Q, C, Z)); n = len(P); print('leaves', n, 'clumps', len(clumps))
face = unit(O + rs.normal(0, .40, (n, 3))); along = unit(np.cross(face, rs.normal(size=(n, 3)))); across = np.cross(face, along); z = (Z * rs.uniform(.75, 1.2, n))[:, None]
fold = face * z * .13
V = np.stack((P - along * z * .5, P - across * z * .30 + fold - along * z * .04, P + along * z * .52, P + across * z * .30 + fold - along * z * .04), 1) + (0, 0, LIFT)
me = bpy.data.meshes.new('leaves'); me.vertices.add(n * 4); me.loops.add(n * 6); me.polygons.add(n * 2)
me.vertices.foreach_set('co', (V * K).astype(np.float32).ravel())
me.loops.foreach_set('vertex_index', (np.arange(n)[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])[None]).astype(np.int32).ravel())
me.polygons.foreach_set('loop_start', np.arange(0, n * 6, 3, dtype=np.int32)); me.update(calc_edges=True)
x = np.clip(Q, 0, 1) * 4; lo4 = np.minimum(x.astype(int), 3); f = (x - lo4)[:, None]; st = np.einsum('nk,ksc->nsc', C, RAMPS); ii = np.arange(n)
rgb = (st[ii, lo4] * (1 - f) + st[ii, lo4 + 1] * f) * (1 + rs.normal(0, .025, (n, 3)) * (1, .5, 1))
half = np.array([1.07, .93])[None, :, None] * rgb[:, None]              # one half of a leaf a little lighter than the other: the fold shows
me.color_attributes.new('tone', 'FLOAT_COLOR', 'CORNER').data.foreach_set('color', np.concatenate([np.clip(half, 0, 1), np.ones((n, 2, 1))], -1).repeat(3, 1).astype(np.float32).ravel())
from fakit.leaves import leaf_material
me.materials.append(leaf_material(.34)); me.shade_smooth()
bent = unit(O[:, None] * .82 + face[:, None] * .18 + np.stack((across, -across), 1) * .11)
me.normals_split_custom_set(bent.repeat(3, 1).reshape(-1, 3).tolist())
scene.collection.objects.link(bpy.data.objects.new('leaves', me))

# --- the kit's sun and sky, seen from the first version's angle ------------------------------------------------------------------
wide = VIEW * K
cfg = fr.merged_config({'name': 'gear', 'tiles': [2 * K, 2 * K], 'canvas': [wide, wide], 'px_per_tile': 64, 'metals': 'matte', 'anchor': 'center', 'samples': SAMPLES, 'look': 'None',
                        'exposure': 0, 'sun_strength': 5, 'world_strength': .55, 'sun_soft_deg': None, 'sun_angle_deg': 5, 'pass_ao_distance': .3})
rig = fr.setup_rig(scene, cfg)
for q in ('FA_Ground', 'FA_TileSquareGuide', 'FA_FootprintGuide'): bpy.data.objects[q].hide_render = True
cam, tilt = scene.camera, math.radians(TILT); mid = (H / 2 + LIFT) * K
cam.location = Vector((0, 0, mid)) + Vector((0, -math.sin(tilt), math.cos(tilt))) * 60; cam.rotation_euler = (tilt, 0, 0); cam.data.ortho_scale = wide
r = scene.render; r.resolution_x = r.resolution_y = SIZE * SS; r.filepath = str(OUT / 'render.png')
OUT.mkdir(parents=True, exist_ok=True)
form = fr.FormPasses(scene, cfg); form.frame(str(OUT), 0); bpy.context.view_layer.update()
meta = fr.form_pass_meta(rig, cfg)
bpy.ops.render.render(write_still=True)
ppm = SIZE / wide
(OUT / 'meta.json').write_text(json.dumps({**meta, 'ss': SS, 'px_per_m': ppm, 'tilt': TILT, 'center': [SIZE / 2, SIZE / 2 + mid * math.sin(tilt) * ppm], 'lift': LIFT * K, 'k': K}))
print('done', r.filepath)
