"""Run from the project root with blender -b -t 4 -P modelos/lobo.py."""
import bpy as b
from math import exp, sin, cos
from mathutils import Vector
from pathlib import Path
root = Path(__file__).resolve().parents[1]
b.ops.wm.read_factory_settings(use_empty=True)
parts = []
def mass(x,y,z,w,h,d,tilt=0):
    b.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=20,location=(0,0,0))
    obj=b.context.object
    for v in obj.data.vertices:
        u,a,c=v.co
        v.co=(x+w*u+tilt*c,-z-d*a,y+h*c)
    parts.append(obj)
def sculpt(name):
    b.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    obj=parts[0]
    b.context.view_layer.objects.active=obj
    b.ops.object.join()
    parts.clear()
    obj.name=name
    obj.data.remesh_voxel_size=.018
    b.ops.object.voxel_remesh()
    def apply(kind, **settings):
        mod=obj.modifiers.new(kind,kind)
        for k,v in settings.items(): setattr(mod,k,v)
        b.ops.object.modifier_apply(modifier=mod.name)
    apply('SMOOTH',factor=.68,iterations=6)
    apply('SUBSURF',levels=1)
    # Symmetric subtractive brushes for sockets, jaw seam and shoulder folds.
    normals = [v.normal.copy() for v in obj.data.vertices]
    for v,n in zip(obj.data.vertices,normals):
        x,z,y=v.co
        x=abs(x)
        def brush(cx,cy,cz,w,h,d):
            return exp(-(((x-cx)/w)**2+((y-cy)/h)**2+((z-cz)/d)**2))
        if name=='Skull':
            cut=.075*brush(.215,.38,.53,.116,.069,.083)+.042*brush(.12,.19,.79,.14,.022,.16)
            cut+=.045*brush(.076,.306,.956,.034,.026,.032)
        else:
            cut=.038*brush(.44,.02,.21+y*.48,.16,.34,.043)
        v.co+=n*(-cut+.004*sin(61*y+16*z)*cos(32*x+7*z))
    obj.data.update()
    for p in obj.data.polygons: p.use_smooth=True
    return obj
mass(0,0,-.23,.48,.535,.57)
mass(0,.018,.28,.37,.36,.475)
for s in [-1,1]:
    mass(s*.334,.02,-.414,.195,.454,.28,-s*.038)
    mass(s*.272,.01,.45,.214,.37,.325)
mass(0,.237,-.49,.385,.37,.39)
body=sculpt('Torso')
mass(0,.124,-.117,.33,.342,.42)
mass(0,.315,-.35,.297,.292,.323)
mass(0,.273,-.665,.163,.14,.283)
mass(0,.128,-.675,.142,.075,.222)
mass(0,.282,-.9,.128,.084,.079)
for s in [-1,1]:
    mass(s*.214,.23,-.35,.137,.185,.207)
    mass(s*.18,.465,-.502,.116,.065,.147,s*.04)
    mass(s*.216,.526,-.236,.104,.206,.103,s*.06)
    mass(s*.278,.187,-.196,.121,.127,.207)
head=sculpt('Skull')
head.location.y=.65  # neutral neck offset, restored by the animation pivot in game
def save(path):
    for o in [body,head]:
        o.data.calc_loop_triangles()
        print(path.name,o.name,len(o.data.loop_triangles))
    b.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_yup=True)
save(root/'modelos/Lobo-HD.glb')
for o,budget in [(body,980),(head,1600)]:
    b.context.view_layer.objects.active=o
    mod=o.modifiers.new('Reduce','DECIMATE')
    mod.ratio=budget/len(o.data.loop_triangles)
    mod.use_collapse_triangulate=True
    b.ops.object.modifier_apply(modifier=mod.name)
save(root/'modelos/Lobo-base.glb')
