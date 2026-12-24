"""The living gear, a floating building: a steel gear that turns into hedge, with solar glass and a caged lamp.

    blender -b --factory-startup -P art/thumbnail/build_building.py -- PATH/factorio-art-style 34 600 14 6 ABSOLUTE/building.png

Arguments: factorio-art's folder (its materials, sun and sky), camera tilt, size, samples, threads, output. The game's
camera is at 45 degrees; 34 keeps the gear's shape at 72 px. solarglass.py is from factorio-art's sunflower tracker
branch. Drafts: size 280 and 6 samples, about 15 seconds. Made with Blender 4.5.9.
"""
import sys, math
import bpy, numpy as np
from mathutils import Vector
sys.dont_write_bytecode = True
sys.path[:0] = [sys.argv[sys.argv.index('--')+1]+'/blender', str(__import__('pathlib').Path(__file__).resolve().parent)]
import factorio_rig as fr, solarglass
TILT, size, samples, threads, out = sys.argv[sys.argv.index('--')+2:]; TILT = float(TILT)
T, H = 8, .36; RO, RR = 1.0, .765; RIM, HUB = .555, .235
rs = np.random.default_rng(5); tau = math.tau
unit = lambda v: v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc = bpy.context.scene; fr.create_material_library(metals='reflective'); M = bpy.data.materials
steel, pale, dark, rust, copper = fr.hex_material('#b3aca0', 'FA_Steel_Bare'), M['FA_Steel_Bare'], M['FA_Steel_Dark'], M['FA_Iron_Rusty'], M['FA_Copper']
pipe, flange = M['FA_Pipe'], M['FA_Pipe_Flange']
def R(t):
    x = np.abs(((np.asarray(t)*T/tau+.5) % 1)-.5)*2
    return np.interp(x, [0, .44, .60, 1], [RO, RO, RR, RR])
def link(name, me, mat):
    me.materials.append(mat); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
def bevel(o, w, seg=2):
    b = o.modifiers.new('b', 'BEVEL'); b.width = w; b.segments = seg; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(38); return o
def lathe(name, prof, mat, w=.02, n=T*40):      # radius: a number, or ('t', d): the toothed outline d further in
    V, F, k = [], [], len(prof)
    for a in np.arange(n)/n*tau:
        for r, z in prof:
            q = float(R(a))-r[1] if isinstance(r, tuple) else r; V.append((q*math.cos(a), q*math.sin(a), z))
    for i in range(n):
        for j in range(k-1): F.append((i*k+j, (i+1) % n*k+j, (i+1) % n*k+j+1, i*k+j+1))
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); return bevel(link(name, me, mat), w)
def box(c, s, turn, mat, w=.008):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=(0, 0, turn)); o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False); o.data.materials.append(mat); return bevel(o, w)
def cyl(x, y, z, r, h, mat, v=20):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, location=(x, y, z), vertices=v); o = bpy.context.object; o.data.materials.append(mat); return bevel(o, r*.18)
def tube(pts, r, mat):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 4
    s = c.splines.new('POLY'); s.points.add(len(pts)-1)
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    c.materials.append(mat); o = bpy.data.objects.new('t', c); sc.collection.objects.link(o); return o
arc = lambda r, z, a0, a1, n=40: [(r*math.cos(a), r*math.sin(a), z) for a in np.linspace(a0, a1, n)]
# --- body: a rusty hull at the waterline, a steel deck on it, a raised collar round the glass
lathe('hull', [(('t', .0), -.07), (('t', .0), H*.42), (RIM, H*.42)], rust, .018)
lathe('deck', [(('t', .03), H*.36), (('t', .03), H*.92), (RIM+.11, H*.92), (RIM+.11, H*.80), (RIM+.06, H*.80)], steel, .024)
lathe('collar', [(RIM+.085, H*.7), (RIM+.085, H*1.06), (RIM, H*1.06), (RIM, H*.4)], pale, .014)
for i in range(T):
    a = i/T*tau; c, s = math.cos(a), math.sin(a)
    box((c*.885, s*.885, H*.93), (.07, .15, .022), a, pale, .008)               # a plate on every tooth, four bolts
    for u, v in ((0, -.048), (0, .048)): cyl(c*(.875+u)-s*v, s*(.875+u)+c*v, H*.93+.026, .017, .02, dark, 6)
    b = a+tau/T/2; cyl(math.cos(b)*(RIM+.165), math.sin(b)*(RIM+.165), H*.93, .019, .025, dark, 6)
# a pipe that runs round the steel side and dives into the collar
a0, a1 = math.radians(98), math.radians(208)
tube(arc(RIM+.108, H*.92+.030, a0, a1), .021, copper)
for a in np.linspace(a0, a1, 5): tube(arc(RIM+.108, H*.92+.030, a-.030, a+.030, 4), .030, flange)
# --- solar glass: eight petals of two cells, sloping up to the rim, in pale frames
g = solarglass.solar_material('#1f638c'); b = solarglass._bsdf(g)
old = b.inputs['Base Color'].links[0].from_socket; g.node_tree.links.new(old, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .34
b.inputs['Coat Weight'].default_value = .25; b.inputs['Coat Roughness'].default_value = .12
zz = lambda r: H*(.60+.30*(r-HUB)/(RIM-HUB)); MID = (HUB+RIM)/2+.02
for i in range(T):
    for lo, hi in ((HUB, MID), (MID, RIM)):
        V, F, UM, UC, nA, nR = [], [], [], [], 10, 4
        for j in range(nR+1):
            for k in range(nA+1):
                r = lo+(hi-lo)*j/nR; am = (i+1)/T*tau; w = (k/nA-.5)*2*r*math.tan(tau/T/2)*.93; dd = r*(.985 if hi == RIM else 1); V.append((dd*math.cos(am)-w*math.sin(am), dd*math.sin(am)+w*math.cos(am), zz(r)+.05*(k/nA-.5)*(1 if i % 2 else -1))); UM.append(V[-1][:2]); UC.append((j/nR, k/nA))
        for j in range(nR):
            for k in range(nA): q = j*(nA+1)+k; F.append((q, q+nA+1, q+nA+2, q+1))
        me = bpy.data.meshes.new('cell'); me.from_pydata(V, [], F)
        for name, uv in (('metres', UM), ('cell', UC)):
            l = me.uv_layers.new(name=name)
            for lp in me.loops: l.data[lp.index].uv = uv[lp.vertex_index]
        link('cell', me, g)
    a = (i+.5)/T*tau; tube([(HUB*.9*math.cos(a), HUB*.9*math.sin(a), zz(HUB)+.012), (RIM*math.cos(a), RIM*math.sin(a), zz(RIM)+.012)], .026, pale)
tube([(MID/math.cos(tau/T/2)*math.cos((i+.5)/T*tau), MID/math.cos(tau/T/2)*math.sin((i+.5)/T*tau), zz(MID)+.012) for i in range(T+1)], .016, pale)
tube([(.985*RIM*math.cos(a), .985*RIM*math.sin(a), zz(RIM)+.01) for a in np.linspace(0, tau, 80)], .020, pale)
# --- the sun: a ribbed amber lens in a copper housing, caged; hot in the middle, deep orange at its edge
lathe('house', [(HUB+.01, H*.5), (HUB+.01, H*.98), (HUB-.055, H*1.12), (HUB-.085, H*1.12), (HUB-.085, H*.9)], copper, .012)
m = M.new('sun'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']
lw, rp, geo, sep = N.new('ShaderNodeLayerWeight'), N.new('ShaderNodeValToRGB'), None, None
lw.inputs['Blend'].default_value = .42; e = rp.color_ramp.elements
e[0].position, e[0].color = .0, (1, .80, .34, 1); e[1].position, e[1].color = .85, (.50, .055, .004, 1); q = e.new(.32); q.color = (1, .40, .035, 1)
L.new(lw.outputs['Facing'], rp.inputs[0]); L.new(rp.outputs[0], b.inputs['Emission Color']); L.new(rp.outputs[0], b.inputs['Base Color'])
b.inputs['Emission Strength'].default_value = 1.15; b.inputs['Roughness'].default_value = .15; b.inputs['Coat Weight'].default_value = .7
V, F, seg, ring = [], [], 48, 26; RL = HUB-.085
for j in range(ring+1):
    t = j/ring*math.pi/2; rr = 1+.035*(1 if (j//3) % 2 else -1)*(j > 5)
    for k in range(seg): a = k/seg*tau; V.append((RL*math.sin(t)*rr*math.cos(a), RL*math.sin(t)*rr*math.sin(a), H*1.05+RL*.78*math.cos(t)*rr))
for j in range(ring):
    for k in range(seg): F.append((j*seg+k, (j+1)*seg+k, (j+1)*seg+(k+1) % seg, j*seg+(k+1) % seg))
me = bpy.data.meshes.new('lens'); me.from_pydata(V, [], F); me.shade_smooth(); link('lens', me, m)
for a in (math.radians(45), math.radians(135)):
    tube([((RL+.022)*math.sin(t)*math.cos(a), (RL+.022)*math.sin(t)*math.sin(a), H*1.05+(RL*.78+.022)*math.cos(t)) for t in np.linspace(-math.pi/2, math.pi/2, 30)], .011, dark)
ld = bpy.data.lights.new('sunlight', 'POINT'); ld.energy = 5; ld.color = (1, .50, .14); ld.shadow_soft_size = .16
lo = bpy.data.objects.new('sunlight', ld); lo.location = (0, 0, H*1.05+.34); sc.collection.objects.link(lo)

# --- the hedge: big clumps carry the light, small ones fill the teeth to their corners (docs/VEGETATION.md)
RAMPS = np.array([[fr.hex_lin('#'+h)[:3] for h in r] for r in (
    ('2f4216', '4b7020', '6d9c2b', '92c03c', 'bedb62'), ('2a451c', '417328', '5b9c35', '7cbd4a', 'a8d86c'), ('3a4a1a', '5f7623', '86a02e', 'aac245', 'cfdf70'))])
D = np.array([math.cos(math.radians(-38)), math.sin(math.radians(-38))]); clumps = []
def side(x, y): return x*D[0]+y*D[1]+.05*math.sin(9*x-5*y)+.04*math.sin(13*y+2)
inner, top = RIM+.055, H*.93
for big in (1, 0):
    for _ in range(26000 if big else 34000):
        a, q = rs.uniform(0, tau), math.sqrt(rs.uniform(inner**2, 1)); r = rs.uniform(.075, .105) if big else rs.uniform(.045, .07)
        lim = float(min(R(a), R(a-.03), R(a+.03)))-(.06 if big else .02)
        if q > lim: continue
        x, y = q*math.cos(a), q*math.sin(a); s = side(x, y)
        if s < 0 and (big or s < -.30 or rs.random() > .02*(1+s/.30)): continue
        edge = max(min(1, (lim-q)/.12, (q-inner)/.08), 0); p = np.array([x, y, top+(.045*edge if big else -.01)])
        if all(np.linalg.norm(p-c) > (.74 if big and t > .07 else .62)*(r+t) for c, t, *_ in clumps): clumps.append((p, r, 0))
for a in np.linspace(0, tau, 330):          # down the sides, nearly to the water
    q = float(R(a))-.03; x, y = q*math.cos(a), q*math.sin(a)
    if side(x, y) > .0:
        for z in (.08, .18, .27): clumps.append((np.array([x, y, z+rs.uniform(-.03, .03)]), rs.uniform(.05, .07), 1))
P, O, Q, K = [], [], [], []
for p, r, w in clumps:
    n = int((600 if not w else 210)*(r/.09)**1.9); d = unit(rs.normal(size=(n, 3))); d[:, 2] = np.where(w, d[:, 2]*.6, np.abs(d[:, 2]))
    far = rs.uniform(.15, 1, n)**.45; rag = 1+.22*np.sin(d[:, 0]*5+p[0]*20)*np.cos(d[:, 1]*4+p[1]*20); loose = np.where(rs.random(n) < .05, 1.35, 1)
    P.append(p+d*(far*rag*loose*r)[:, None]*(1.08, 1.08, .92)); O.append(unit(d+(0, 0, .2)))
    south = max(0, -p[1]/max(np.hypot(p[0], p[1]), .1))
    Q.append((.52 if not w else .34+.10*south)+.045*rs.normal()+.25*(d[:, 2]-.45)*far-.17*d[:, 0]*far+.08*d[:, 1]*far-.24*(1-far)+rs.normal(0, .04, n))
    v = .5+.5*math.sin(3.1*p[0]+1.3)*math.cos(2.7*p[1]-.4); K.append(np.tile([max(0, 1-2*abs(v-.5)), max(0, 2*v-1), max(0, 1-2*v)], (n, 1)))
P, O, Q, K = map(np.concatenate, (P, O, Q, K)); n = len(P); print('leaves', n, 'clumps', len(clumps))
face = unit(O+rs.normal(0, .42, (n, 3))); al = unit(np.cross(face, rs.normal(size=(n, 3)))); sd = np.cross(face, al); z = (.040*rs.uniform(.75, 1.25, n))[:, None]
quad = np.stack((P-al*z*.5, P-sd*z*.32, P+al*z*.5, P+sd*z*.32), 1)
me = bpy.data.meshes.new('leaves'); me.from_pydata(quad.reshape(-1, 3).tolist(), [], np.arange(n*4).reshape(-1, 4).tolist())
x = np.clip(Q, 0, 1)*4; lo = np.minimum(x.astype(int), 3); f = (x-lo)[:, None]; st = np.einsum('nk,ksc->nsc', K, RAMPS); ii = np.arange(n)
rgb = (st[ii, lo]*(1-f)+st[ii, lo+1]*f)*(1+rs.normal(0, .035, (n, 3)))
me.color_attributes.new('tone', 'FLOAT_COLOR', 'CORNER').data.foreach_set('color', np.column_stack((np.clip(rgb, 0, 1), np.ones(n))).repeat(4, 0).ravel())
m = M.new('Leaf'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']; b.inputs['Roughness'].default_value = .75; b.inputs['Specular IOR Level'].default_value = .15
a, t, mx = N.new('ShaderNodeAttribute'), N.new('ShaderNodeBsdfTranslucent'), N.new('ShaderNodeMixShader'); a.attribute_name = 'tone'; mx.inputs[0].default_value = .36
L.new(a.outputs['Color'], b.inputs['Base Color']); L.new(a.outputs['Color'], t.inputs['Color']); L.new(b.outputs[0], mx.inputs[1]); L.new(t.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], N['Material Output'].inputs['Surface'])
me.shade_smooth(); link('leaves', me, m); me.normals_split_custom_set(unit(O*.86+face*.14).repeat(4, 0).tolist())

# --- the kit's sun and sky
fr.setup_rig(sc, {'name': 'gear', 'tiles': [2, 2], 'canvas': [4, 4], 'metals': 'reflective', 'anchor': 'center'})
for q in ('FA_Ground', 'FA_TileSquareGuide', 'FA_FootprintGuide'): bpy.data.objects[q].hide_render = True
cam = sc.camera; tilt = math.radians(TILT); v = Vector((0, -math.sin(tilt), math.cos(tilt)))
cam.location = Vector((0, 0, H/2))+v*20; cam.rotation_euler = (tilt, 0, 0); cam.data.ortho_scale = 2.3
r = sc.render; r.resolution_x = r.resolution_y = int(size); r.resolution_percentage = 100; r.film_transparent = True; r.use_compositing = False
r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'; r.threads_mode = 'FIXED'; r.threads = int(threads)
c = sc.cycles; c.samples = int(samples); c.max_bounces = 4; c.diffuse_bounces = 2; r.filepath = out; bpy.ops.render.render(write_still=True)
