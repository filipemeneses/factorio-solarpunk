"""Biogas art that isn't an icon: the thrown fertilizer pouch, compost crumbs and the technology picture.

    blender -b --factory-startup --python art/icons/extras_studio.py -- OUT_DIR pouch|crumbs
    blender -b --factory-startup --python art/icons/extras_studio.py -- OUT_DIR technology DIGESTER.blend GENERATOR.blend
Then art/icons/pack_extras.py. The technology picture uses the building models themselves (factorio-art's
examples/*/build/fa-*.blend); they are only read.
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from building_icons import light  # noqa: E402
from icon_studio import Mesh, TO_CAMERA, UP, bloom, frame, lift, lin, lump, material, studio, tube, turn_key  # noqa: E402

FRAMES = 16                                          # one tumble, as vanilla's poison capsule
CRUMB = 12, 10                                       # frames, variations: as vanilla's stone particles
SHADOW = Matrix(((1, 0, .45, 0), (0, 1, 0, 0), (0, 0, 0, 0), (0, 0, 0, 1)))       # flattened, falling to the right


def render(scene, path, w, h, samples=64):
    scene.render.resolution_x, scene.render.resolution_y, scene.cycles.samples = w, h, samples
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def black():
    m = bpy.data.materials.new("black")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Specular IOR Level"].default_value = (0, 0, 0, 1), 0
    return m


def pouch():
    """The icon's sack, gathered and tied shut with its copper wire. Centred on the origin."""
    NT, NV = 200, 90
    prof = [(-.50, .0), (-.49, .26), (-.40, .43), (-.22, .50), (-.02, .45), (.12, .30), (.20, .155), (.26, .15), (.34, .25), (.44, .34),
            (.46, .30), (.36, .14), (.30, .02)]
    zs, rs = np.array(prof).T
    along = np.r_[0, np.cumsum(np.hypot(np.diff(zs), np.diff(rs)))]
    t = np.linspace(0, along[-1], NV)
    z, r = np.interp(t, along, zs), np.interp(t, along, rs)
    A, Z = np.meshgrid(np.linspace(0, math.tau, NT, False), z)
    pleat = np.cos(A * 11 + np.sin(A * 3))
    gather = np.exp(-((Z - .22) / .18) ** 2)
    R = r[:, None] * (1 + .10 * gather * pleat + .12 * (Z > .28) * np.sin(A * 6))
    c = np.array(lin("#c9ab78")) * (1 + .35 * gather * pleat)[..., None]
    patch = np.clip((1 - np.maximum(np.abs(A - 4.3) / .50, np.abs(Z + .20) / .17)) * 9, 0, 1)[..., None]
    c = c * (1 - patch) + np.array(lin("#3a5784")) * patch
    m = Mesh()
    m.add(np.stack([np.cos(A) * R, np.sin(A) * R, Z], -1).reshape(-1, 3),
          [(i * NT + j, i * NT + (j + 1) % NT, (i + 1) * NT + (j + 1) % NT, (i + 1) * NT + j)
           for i in range(NV - 1) for j in range(NT)], np.clip(c, 0, 1).reshape(-1, 3))
    cloth = material("burlap", "#b4b4b4", "#ffffff", 9, .95, edge=.25, bump=.5, vcol=True)
    parts = [m.build("sack", lift(cloth, "#1e150e"), False)]
    wire = Mesh()
    for h in (.18, .245):
        tube(wire, [Vector((math.cos(a) * .185, math.sin(a) * .185, h)) for a in np.linspace(0, math.tau, 50)], .042, lin("#c27a3e"))
    tube(wire, [(.1, -.17, .21), (.2, -.27, .20), (.26, -.32, .06)], .04, lin("#c27a3e"))
    parts.append(wire.build("wire", material("wire", "#c0c0c0", "#ffffff", 14, .4, edge=.1, bump=0, vcol=True, gloss=.5), False))
    st = Mesh()
    for x in (4.02, 4.3, 4.58):                      # stitches along the patch's top
        tube(st, [Vector((math.cos(x) * q, math.sin(x) * q, h)) for q, h in ((.505, -.10), (.475, .02))], .022, lin("#e6cf9c"))
    parts.append(st.build("stitches", bloom(), False))
    return parts


def tumble(out):
    scene = studio()
    turn_key((-.52, -.38, .76), .6, 1.5)
    scene.camera.location, scene.camera.data.ortho_scale = TO_CAMERA * 10, 1.28
    parts, dark = pouch(), black()
    points = [np.array([v.co[:] for v in ob.data.vertices]).ravel() for ob in parts]
    axis = Vector((.92, .25, .30)).normalized()      # end over end, a little off true
    for shadow in (False, True):
        bpy.context.view_layer.material_override = dark if shadow else None
        scene.camera.data.ortho_scale = 1.6 if shadow else 1.28              # the same scale in a wider frame
        for i in range(FRAMES):
            turn = Matrix.Rotation(math.tau * i / FRAMES, 4, axis) @ Matrix.Rotation(math.radians(24), 4, "Y")
            for ob in parts:                         # moved point by point: an object can't hold a shear
                ob.data.transform((SHADOW if shadow else Matrix()) @ turn)
                ob.data.update()
            render(scene, os.path.join(out, f"pouch{'-shadow' if shadow else ''}-{i:02}.png"), 320 if shadow else 256, 256,
                   8 if shadow else 64)
            for ob, first in zip(parts, points):
                ob.data.vertices.foreach_set("co", first)


def crumb_sheet(out):
    """Every frame of every crumb in one render: columns turn, rows differ."""
    scene = studio()
    turn_key((-.52, -.38, .76), .5, 1.5)
    cols, rows = CRUMB
    rng = random.Random("crumbs")
    m, up = Mesh(), Vector((0, 1, 1)).normalized()
    for j in range(rows):
        size = .18 + .18 * (j / (rows - 1))
        v, f = lump(rng, (0, 0, 0), (size, size * rng.uniform(.7, .95), size * rng.uniform(.65, .9)), .55, 2.1, 4)
        c = np.array(lin(("#33211a", "#452c20", "#583a2a")[j % 3])) * rng.uniform(.95, 1.2)
        q = Matrix([list(x) for x in frame([rng.gauss(0, 1) for _ in range(3)])])
        for i in range(cols):
            at = Vector((i - (cols - 1) / 2, 0, 0)) - up * (j - (rows - 1) / 2)
            m.add(v @ np.array(Matrix.Rotation(math.tau * i / cols, 3, q @ UP) @ q).T + np.array(at), f, c)
    m.build("crumbs", lift(material("compost", "#a0a0a0", "#ffffff", 6, .9, bump=.6, vcol=True, gloss=.25), "#23170f"), False)
    scene.camera.location, scene.camera.data.ortho_scale = TO_CAMERA * 20, cols
    render(scene, os.path.join(out, "crumbs.png"), cols * 128, rows * 128)


def technology(out, digester, generator):
    """The digester with its drum high, and the generator before it, on a shadow as vanilla's machines have."""
    bpy.ops.wm.open_mainfile(filepath=digester)
    scene = bpy.context.scene
    with bpy.data.libraries.load(generator) as (src, dst):
        dst.objects = list(src.objects)
    lead = None
    for ob in dst.objects:
        if ob.name.startswith("FA_") and not ob.name.startswith("FA_Pivot"):     # one camera, sun and ground
            continue
        scene.collection.objects.link(ob)
        if ob.parent is None and ob.type == "EMPTY":
            lead = ob
    lead.location = (2.25, -2.75, 0)
    scene.frame_set(FRAMES)                          # the drum's highest level
    cam = scene.camera
    cam.animation_data_clear()
    e = math.radians(40)
    back = Vector((0, -math.cos(e), math.sin(e)))
    up = Vector((0, math.sin(e), math.cos(e)))
    bpy.context.view_layer.update()
    pts = np.concatenate([np.array([ob.matrix_world @ Vector(c) for c in ob.bound_box])
                          for ob in scene.objects if ob.type == "MESH" and max(ob.dimensions) < 8])
    x, y = np.append(pts[:, 0], pts[:, 0].max() + 1.5), pts @ np.array(up)       # room for the shadow
    cam.data.type, cam.data.ortho_scale = "ORTHO", 1.06 * max(np.ptp(x), np.ptp(y))
    cam.data.shift_x = cam.data.shift_y = 0
    cam.rotation_mode, cam.rotation_euler, cam.scale = "XYZ", (math.pi / 2 - e, 0, 0), (1, 1, 1)
    cam.location = Vector(((x.min() + x.max()) / 2, 0, 0)) + up * float(y.min() + y.max()) / 2 + back * 40
    cam.data.clip_end = 200
    bpy.data.objects["FA_Ground"].is_shadow_catcher = True
    scene.render.film_transparent = True
    scene.render.resolution_percentage = 100
    scene.render.pixel_aspect_x = scene.render.pixel_aspect_y = 1
    scene.render.image_settings.color_mode = "RGBA"
    render(scene, os.path.join(out, "technology.png"), 768, 768, 128)


if __name__ == "__main__":
    out, what, *rest = sys.argv[sys.argv.index("--") + 1:]
    {"pouch": tumble, "crumbs": crumb_sheet, "technology": technology}[what](os.path.abspath(out), *rest)
