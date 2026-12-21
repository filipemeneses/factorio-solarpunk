"""Run in Blender on the battery rover .blend before factorio_rig.py renders main and shadow.

Use factorio-art's examples/solar-rover/build/fa-solar-rover.blend and matching render config.
The source file stays unchanged. Run rover_mask.cjs after packing the main sheets.
"""
import bpy

objects = bpy.context.scene.objects
for side in ("l", "r"):
    rear = objects[f"fender-r{side}/mesh"]
    front = rear.copy()
    front.name = f"fender-f{side}/mesh"
    rear.users_collection[0].objects.link(front)
    front.parent = objects[f"tyre-f{side}"]
    front.matrix_world = rear.matrix_world.copy()
    front.location.y = 0

rubber = objects["tyre-fl/mesh"].active_material.copy()
rubber.node_tree.nodes["FA_Paint"].outputs[0].default_value = (0.012, 0.013, 0.015, 1)
shader = rubber.node_tree.nodes["Principled BSDF"]
for name, value in (("Metallic", 0), ("Roughness", 0.86), ("Specular IOR Level", 0.15)):
    socket = shader.inputs[name]
    for link in list(socket.links):
        rubber.node_tree.links.remove(link)
    socket.default_value = value
for wheel in ("fl", "fr", "rl", "rr"):
    objects[f"tyre-{wheel}/mesh"].active_material = rubber

glass = objects["cell-1/box"].active_material.copy()
glass.node_tree.nodes["FA_Paint"].outputs[0].default_value = (0.012, 0.037, 0.092, 1)
for i in range(1, 17):
    objects[f"cell-{i}/box"].active_material = glass

# factorio_rig assigns pass indices in name order. Catch changes before a long render.
ordered = sorted(obj.name for obj in objects)
panels = [ordered[i - 1] for i in (125, 126, 128, 130, 132, 288)]
if panels != ["fender-fl/mesh", "fender-fr/mesh", "fender-rl/mesh", "fender-rr/mesh",
              "hood/wedge", "tint/panel"]:
    raise ValueError("Update the rover_mask.cjs object indices for this Blender scene")
