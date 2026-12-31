"""Blender 4.3.2: blender -b -t 4 --python-exit-code 1 -P modelos/bake.py"""
import bpy as b
from pathlib import Path

root = Path(__file__).resolve().parents[1]
b.ops.wm.read_factory_settings(use_empty=True)
scene = b.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 1
b.ops.import_scene.gltf(filepath=str(root/'modelos/Lobo-HD.glb'))
sources = {}
for obj in list(scene.objects):
    sources[obj.name] = obj
    obj.name += '_HD'
b.ops.import_scene.gltf(filepath=str(root/'modelos/Lobo-base.glb'))
targets = list(b.context.selected_objects)
assert {o.name for o in targets} == {'Torso', 'Skull'}
b.context.view_layer.objects.active = targets[0]
b.ops.object.mode_set(mode='EDIT')
b.ops.mesh.select_all(action='SELECT')
b.ops.uv.smart_project(angle_limit=1.05, island_margin=.012, margin_method='FRACTION')
b.ops.object.mode_set(mode='OBJECT')
image = b.data.images.new('LoboNormal', width=1024, height=1024, alpha=False)
image.colorspace_settings.name = 'Non-Color'
mat = b.data.materials.new('Pelagem')
mat.use_nodes = True
nodes = mat.node_tree.nodes
tex = nodes.new('ShaderNodeTexImage')
tex.image = image
nodes.active = tex
# Isolate pairs so the neck cannot project into the chest.
for i, target in enumerate(targets):
    target.data.materials.clear()
    target.data.materials.append(mat)
    b.ops.object.select_all(action='DESELECT')
    sources[target.name].select_set(True)
    target.select_set(True)
    b.context.view_layer.objects.active = target
    b.ops.object.bake(type='NORMAL', normal_space='TANGENT', use_selected_to_active=True,
                      use_clear=i==0, cage_extrusion=.032, max_ray_distance=.075,
                      margin=5, margin_type='EXTEND')
image.filepath_raw = str(root/'modelos/LoboNormal.png')
image.file_format = 'PNG'
image.save()
normal = nodes.new('ShaderNodeNormalMap')
shader = nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = .84
mat.node_tree.links.new(tex.outputs['Color'], normal.inputs['Color'])
mat.node_tree.links.new(normal.outputs['Normal'], shader.inputs['Normal'])
b.ops.object.select_all(action='DESELECT')
for obj in targets:
    obj.select_set(True)
b.ops.export_scene.gltf(filepath=str(root/'lobo.glb'), export_format='GLB',
                        use_selection=True, export_tangents=True)
