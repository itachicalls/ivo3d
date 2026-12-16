"""Render the exported asset itself. Blender -b -t 8 -P tools/keeper_details.py [-- before]."""
from pathlib import Path
import sys
import subprocess

import bpy
import numpy as np
from mathutils import Vector as V


here = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(here.parent / "game/keeper/keeper.glb"))
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 10
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 4
scene.render.resolution_x = width = 720
scene.render.resolution_y = height = 672
scene.render.resolution_percentage = 100
scene.world = bpy.data.worlds.new("Studio")
scene.world.color = (.06, .055, .078)
for pos, color, energy, size in [((-1, 2, 3), (1., .84, .73), 172, 1.4),
                                 ((1, -1.6, 2.4), (.54, .72, 1.), 216, 1.5),
                                 ((2.3, 1., .8), (1., .69, .43), 65, 1.1)]:
    bpy.ops.object.light_add(type='AREA', location=pos)
    light = bpy.context.object
    light.data.energy, light.data.color, light.data.size = energy, color, size
    light.rotation_euler = (V((0, 0, 1.))-V(pos)).to_track_quat('-Z', 'Y').to_euler()
bpy.ops.object.camera_add()
camera = scene.camera = bpy.context.object
camera.data.type = 'ORTHO'
camera.data.clip_start = .005
bpy.context.view_layer.update()
objects = scene.objects
before = "before" in sys.argv
assert before == ("HandR" not in objects), "Don't overwrite the archived baseline"
grip = objects["Chain"].matrix_world.translation
free = (objects["BracerL"].matrix_world @ V((0, 0, -.274)) if before else
        objects["HandL"].matrix_world @ V((0, 0, -.083)))
views = [(grip, (-.38, 1, .35), .237), (free, (-.82, .8, .09), .273),
         (V((0, .143, 1.473)), (.38, 1., .12), .38)]
path = here / ("keeper_before.png" if before else "keeper_after.png")
if "contact" in sys.argv:
    views = [(grip, (.7, .8, -.4), .197), (grip, (-.7, .6, -.6), .213),
             (free, (-.4, .86, -.61), .229)]
    path = here / "keeper_contact.png"
frames = []
for focus, direction, scale in views:
    camera.location = focus+V(direction)*.78
    camera.rotation_euler = (-V(direction)).to_track_quat('-Z', 'Y').to_euler()
    camera.data.ortho_scale = scale
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(path))
    data = np.empty(height*width*4, np.float32)
    image.pixels.foreach_get(data)
    frames.append(data.reshape(height, width, 4))
    bpy.data.images.remove(image)
sheet = bpy.data.images.new("Macro", width=width*len(views), height=height, float_buffer=False)
sheet.pixels.foreach_set(np.concatenate(frames, axis=1).ravel())
sheet.save(filepath=str(path))
if not before and "contact" not in sys.argv:
    subprocess.run(["python", "-c", """
from PIL import Image
first = Image.open("keeper_before.png").convert("RGB")
last = Image.open("keeper_after.png").convert("RGB")
sheet = Image.new("RGB", (first.width, first.height*2))
sheet.paste(first)
sheet.paste(last, (0, first.height))
sheet.save("keeper_comparison.png")
"""], cwd=here, check=True)
