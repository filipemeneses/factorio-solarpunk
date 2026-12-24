"""Solar glass: the etched, dirt-edged cells of a solar panel, and a band of sun that crosses them.

`paint: "solar#1f5869"` on a `mesh` part builds the material. The mesh needs two UV maps, in this
order: metres on the panel (the etching's hexagons are 15 cm across), then 0-1 across each cell
(its lit diagonal and the dirt along its edges). `glint: {frames: [5, 23]}` on the part adds the
reflection: a soft band of light that crosses the model once between those frames of the loop.
"""
import bpy

HEX = 0.150                         # metres across an etched hexagon
R3 = 3 ** 0.5


class _Nodes:
    """Short names for the maths nodes of one material."""

    def __init__(self, tree):
        self.nodes, self.links = tree.nodes, tree.links

    def put(self, v, socket):
        if isinstance(v, (int, float, tuple)):
            socket.default_value = v
        else:
            self.links.new(v, socket)

    def math(self, op, *args):
        n = self.nodes.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate(args):
            self.put(v, n.inputs[i])
        return n.outputs[0]

    def ramp(self, v, lo, hi, a=0.0, b=1.0):
        """Smoothstep from a at lo to b at hi."""
        n = self.nodes.new("ShaderNodeMapRange")
        n.interpolation_type = "SMOOTHSTEP"
        for name, q in zip(("Value", "From Min", "From Max", "To Min", "To Max"), (v, lo, hi, a, b)):
            self.put(q, n.inputs[name])
        return n.outputs[0]

    def mix(self, f, a, b):
        n = self.nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        self.put(f, n.inputs[0])
        self.put(a, n.inputs[6])
        self.put(b, n.inputs[7])
        return n.outputs[2]

    def noise(self, vector, scale, detail=3.0):
        n = self.nodes.new("ShaderNodeTexNoise")
        self.links.new(vector, n.inputs["Vector"])
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        return n.outputs[0]


def _bsdf(mat):
    return next(n for n in mat.node_tree.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled")


def solar_material(h):
    """'solar#1f5869': matte glass of that colour, etched with hexagons in vanilla's cyan."""
    import factorio_rig as fr
    name = "FA_Solar" + h.lstrip("#").lower()
    mat = bpy.data.materials.get(name)
    if mat is not None:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = fr.hex_lin(h)
    mat.diffuse_color = (*rgb, 1.0)
    N = _Nodes(mat.node_tree)
    M = N.math
    metres, cell = (N.nodes.new("ShaderNodeUVMap") for _ in range(2))
    metres.uv_map, cell.uv_map = "metres", "cell"
    xy = N.nodes.new("ShaderNodeSeparateXYZ")
    N.links.new(metres.outputs[0], xy.inputs[0])
    vu = N.nodes.new("ShaderNodeSeparateXYZ")
    N.links.new(cell.outputs[0], vu.inputs[0])
    v, u = vu.outputs[0], vu.outputs[1]

    # hexagons, a little uneven: the nearer centre of two staggered grids
    wobble = M("MULTIPLY", M("SUBTRACT", N.noise(metres.outputs[0], 5.0, 1.0), 0.5), 0.3)
    px = M("ADD", M("MULTIPLY", M("ADD", xy.outputs[0], 5.0), 1 / HEX), wobble)
    py = M("ADD", M("MULTIPLY", M("ADD", xy.outputs[1], 5.0), 1 / HEX), wobble)

    def offset(p, period, shift):
        return M("SUBTRACT", M("FLOORED_MODULO", M("ADD", p, shift), period), period / 2)

    ax, ay = offset(px, 1.0, 0.0), offset(py, R3, 0.0)
    bx, by = offset(px, 1.0, 0.5), offset(py, R3, R3 / 2)

    def square(x, y):
        return M("ADD", M("MULTIPLY", x, x), M("MULTIPLY", y, y))

    first = M("LESS_THAN", square(ax, ay), square(bx, by))

    def nearer(a, b):
        return M("ADD", M("MULTIPLY", first, a), M("MULTIPLY", M("SUBTRACT", 1.0, first), b))

    hx, hy = nearer(ax, bx), nearer(ay, by)
    rim = M("MAXIMUM", M("ABSOLUTE", hx),
            M("ADD", M("MULTIPLY", M("ABSOLUTE", hx), 0.5), M("MULTIPLY", M("ABSOLUTE", hy), R3 / 2)))
    line = N.ramp(rim, 0.405, 0.485)
    which = N.nodes.new("ShaderNodeCombineXYZ")
    N.links.new(M("ROUND", M("MULTIPLY", M("SUBTRACT", px, hx), 2.0)), which.inputs[0])
    N.links.new(M("ROUND", M("MULTIPLY", M("SUBTRACT", py, hy), 2 / R3)), which.inputs[1])
    white = N.nodes.new("ShaderNodeTexWhiteNoise")
    white.noise_dimensions = "2D"
    N.links.new(which.outputs[0], white.inputs["Vector"])
    facet = white.outputs["Value"]

    # a lit diagonal through each cell, falling to dark corners; each hexagon its own shade
    diagonal = M("ABSOLUTE", M("SUBTRACT", M("ADD", M("MULTIPLY", v, 0.75), M("MULTIPLY", u, 0.5)), 0.62))
    light = M("MULTIPLY", N.ramp(diagonal, 0.0, 0.55, 1.45, 0.30), M("ADD", 0.70, M("MULTIPLY", facet, 0.45)))
    shade = N.nodes.new("ShaderNodeVectorMath")
    shade.operation = "SCALE"
    shade.inputs[0].default_value = rgb
    N.links.new(light, shade.inputs["Scale"])
    # the etched lines fade in and out over the glass
    faded = M("MULTIPLY", line, M("MULTIPLY", N.ramp(N.noise(metres.outputs[0], 4.0), 0.36, 0.60, 0.12, 1.0), 0.55))
    colour = N.mix(faded, shade.outputs[0], (0.060, 0.36, 0.48, 1.0))
    # dirt gathered along the cell's edges
    edge = M("MINIMUM", M("MINIMUM", v, M("SUBTRACT", 1.0, v)), M("MINIMUM", u, M("SUBTRACT", 1.0, u)))
    dirt = M("MULTIPLY", N.ramp(edge, 0.0, 0.16, 1.0, 0.0), N.ramp(N.noise(metres.outputs[0], 9.0), 0.30, 0.65, 0.35, 0.95))
    colour = N.mix(dirt, colour, (0.030, 0.034, 0.028, 1.0))
    bsdf = _bsdf(mat)
    N.links.new(colour, bsdf.inputs["Base Color"])
    N.links.new(M("ADD", 0.42, M("MULTIPLY", dirt, 0.4)), bsdf.inputs["Roughness"])
    # how much of a reflection each spot returns, for `glint`: less through dirt
    clean = M("MULTIPLY", M("SUBTRACT", 1.0, M("MULTIPLY", dirt, 0.8)), M("ADD", 0.75, M("MULTIPLY", facet, 0.5)))
    clean.node.label = "fa_reflects"
    return mat


GLINT = {"frames": None, "direction": [0.86, -0.42], "reach": 2.3, "width": 0.26, "strength": 0.2}


def glinting(mat, opts):
    """A copy of a solar material with a band of reflected sun crossing it between two frames of the
    loop: a soft band and a thin streak ahead of it, moving along `direction` (x, y) from `reach`
    metres before the model's centre to as far past it. Outside `frames` there is no reflection."""
    if not mat.name.startswith("FA_Solar"):
        raise ValueError("glint needs a solar paint, as 'solar#1f5869'")
    unknown = set(opts) - set(GLINT)
    if unknown:
        raise ValueError(f"glint: unknown {', '.join(sorted(unknown))}. Options: {', '.join(GLINT)}")
    o = {**GLINT, **opts}
    if not o["frames"] or len(o["frames"]) != 2 or o["frames"][0] >= o["frames"][1]:
        raise ValueError("glint: frames is [first, last], the loop frames the band crosses in")
    key = "FA_SolarGlint" + mat.name[8:] + "-" + "-".join(str(o[k]) for k in GLINT)
    found = next((m for m in bpy.data.materials if m.get("fa_glint") == key), None)
    if found is not None:
        return found
    out = mat.copy()
    out.name = "FA_SolarGlint" + mat.name[8:]
    out["fa_glint"] = key
    N = _Nodes(out.node_tree)
    M = N.math
    geo = N.nodes.new("ShaderNodeNewGeometry")
    along = N.nodes.new("ShaderNodeVectorMath")
    along.operation = "DOT_PRODUCT"
    along.inputs[1].default_value = (float(o["direction"][0]), float(o["direction"][1]), 0.0)
    N.links.new(geo.outputs["Position"], along.inputs[0])
    centre = N.nodes.new("ShaderNodeValue")
    a, b = (int(f) for f in o["frames"])
    far = 1000.0
    for f in range(a - 1, b + 2):                             # one key a frame: nothing in between is drawn
        centre.outputs[0].default_value = o["reach"] * (2 * (f - a) / (b - a) - 1) if a <= f <= b else far
        centre.outputs[0].keyframe_insert("default_value", frame=f + 1)
    d = M("SUBTRACT", along.outputs["Value"], centre.outputs[0])

    def band(offset, width):
        q = M("DIVIDE", M("SUBTRACT", d, offset), width)
        return M("EXPONENT", M("MULTIPLY", M("MULTIPLY", q, q), -1.0))

    w = o["width"]
    sun = M("ADD", band(0.0, w), M("MULTIPLY", band(-2 * w, 0.3 * w), 0.6))
    reflects = next(n for n in out.node_tree.nodes if n.label == "fa_reflects").outputs[0]
    bsdf = _bsdf(out)
    bsdf.inputs["Emission Color"].default_value = (0.78, 0.93, 1.0, 1.0)
    N.links.new(M("MULTIPLY", M("MULTIPLY", sun, float(o["strength"])), reflects), bsdf.inputs["Emission Strength"])
    return out
