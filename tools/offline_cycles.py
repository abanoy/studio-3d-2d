"""Blender background entry point: genuine Cycles CPU path tracing of one frame.

Input is an app-created evaluated GLB and JSON, never executable project code.
Run with Blender --background --factory-startup --disable-autoexec --python ... .
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix


def render(folder):
    folder = Path(folder)
    recipe = json.loads((folder / 'frame.json').read_text(encoding='utf-8'))
    if recipe.get('format') != 'studio_offline_frame_1':
        raise ValueError('Unsupported offline frame')
    settings = recipe['settings']
    if not (1 <= settings['samples'] <= 4096 and 0 <= settings['bounces'] <= 32):
        raise ValueError('Invalid sample or bounce limit')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(folder / 'scene.glb'))
    scene = bpy.context.scene
    # GLB provides geometry/PBR materials/camera; lighting comes from live Godot
    # nodes, including imported lights, so no duplicate glTF lamps are retained.
    for obj in list(scene.objects):
        if obj.type == 'LIGHT':
            bpy.data.objects.remove(obj, do_unlink=True)
    cameras = [o for o in scene.objects if o.type == 'CAMERA']
    if len(cameras) != 1:
        raise ValueError('Offline frame needs exactly one shot camera')
    scene.camera = cameras[0]
    convert = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for index, row in enumerate(recipe['lights']):
        data = bpy.data.lights.new('Scene light %d' % index, row['type'].upper())
        data.color = row['color']
        # Godot's artistic energy has no universal watt equivalent. This fixed
        # mapping is documented; exposure remains an explicit project setting.
        data.energy = row['energy'] * (1 if row['type'] == 'sun' else 1000)
        if row['type'] == 'sun':
            data.angle = math.radians(.5)
        elif row['type'] == 'spot':
            data.spot_size = math.radians(row['angle'] * 2)
            data.spot_blend = .15
        if row['type'] != 'sun':
            data.shadow_soft_size = .05
        obj = bpy.data.objects.new(data.name, data)
        scene.collection.objects.link(obj)
        obj.matrix_world = convert @ Matrix(row['matrix'])
    world = bpy.data.worlds.new('Authored ambient environment')
    world.use_nodes = True
    background = world.node_tree.nodes.get('Background')
    background.inputs['Color'].default_value = (*recipe['ambient'], 1)
    background.inputs['Strength'].default_value = recipe['ambient_energy']
    scene.world = world
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = int(settings['samples'])
    scene.cycles.use_adaptive_sampling = False
    scene.cycles.use_denoising = False
    scene.cycles.seed = 7
    scene.cycles.use_animated_seed = False
    scene.cycles.max_bounces = int(settings['bounces'])
    scene.cycles.diffuse_bounces = int(settings['bounces'])
    scene.cycles.glossy_bounces = int(settings['bounces'])
    scene.cycles.transmission_bounces = int(settings['bounces'])
    scene.cycles.transparent_max_bounces = max(8, int(settings['bounces']))
    scene.render.resolution_x = int(recipe['width'])
    scene.render.resolution_y = int(recipe['height'])
    scene.render.resolution_percentage = 100
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 4  # Leave CPU capacity for Studio/the owner's work.
    scene.render.film_transparent = recipe.get('transparent', False)
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.view_settings.exposure = float(settings['exposure'])
    scene.view_settings.gamma = 1
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.filepath = str(folder / 'traced.png')
    bpy.ops.render.render(write_still=True)
    (folder / 'result.json').write_text(json.dumps({
        'engine': 'CYCLES', 'device': 'CPU', 'samples': scene.cycles.samples,
        'max_bounces': scene.cycles.max_bounces, 'blender': bpy.app.version_string,
        'width': scene.render.resolution_x, 'height': scene.render.resolution_y,
    }, indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    render(sys.argv[sys.argv.index('--') + 1])
