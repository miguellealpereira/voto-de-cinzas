"""Blender 4.3+ | blender --background --python optimize_char.py -- [--enemy] [--front=-Y]
Paths are relative to the working directory. No external packages required.
"""
import argparse
import json
import math
import os
from pathlib import Path
import struct
import sys
import tempfile
import traceback
from urllib.parse import unquote
import zlib

import bmesh
import bpy
import numpy as np
from mathutils import Matrix


def options():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--enemy", action="store_true", help="6000 triangles instead of 12000")
    p.add_argument("--input", type=Path)
    p.add_argument("--budget", type=int, help="Limite menor para LOD")
    p.add_argument("--keep-pivots", action="store_true", help="Preserva origens das peças articuladas")
    p.add_argument("--geometry-only", action="store_true", help="Reutiliza material externo no jogo")
    p.add_argument("--ao", type=Path, help="AO externo para um único material (UV0, canal R)")
    p.add_argument("--front", choices=["+Y", "-Y", "+X", "-X"],
                   help="Character front in Blender after import (+Z up)")
    args = p.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    if not args.input:
        paths = [Path("raw/personagem"+ext) for ext in (".fbx", ".glb")]
        found = [path for path in paths if path.is_file()]
        if len(found) != 1:
            p.error("Forneça raw/personagem.fbx ou raw/personagem.glb. Use --input se houver dois.")
        args.input = found[0]
    if not args.input.is_file() or args.input.suffix.lower() not in (".fbx", ".glb"):
        p.error("Arquivo FBX ou GLB ausente ou inválido")
    if args.ao and not args.ao.is_file():
        p.error("Arquivo de oclusão ausente")
    return args


def activate(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.hide_set(False)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def prepare(args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0
    fbx = args.input.suffix.lower() == ".fbx"
    path = str(args.input.resolve())
    if fbx:
        bpy.ops.import_scene.fbx(filepath=path, use_anim=True, automatic_bone_orientation=False)
    else:
        bpy.ops.import_scene.gltf(filepath=path, import_pack_images=True)
    objects = list(scene.objects)
    meshes = [o for o in objects if o.type == 'MESH' and o.data.polygons]
    if not meshes:
        raise ValueError("Nenhuma malha encontrada")
    # Blender +Y becomes -Z with export_yup. A static parent keeps root motion local.
    front = args.front or ("-Y" if fbx else "+Y")
    angle = {"+Y": 0, "-Y": math.pi, "+X": math.pi/2, "-X": -math.pi/2}[front]
    print("Frente após importação:", front, "-> Godot -Z")
    axis = None
    if angle:
        for obj in objects:
            if obj.parent:
                continue
            if obj.type == "MESH" and not obj.animation_data and not obj.children and not obj.find_armature():
                obj.matrix_world = Matrix.Rotation(angle, 4, 'Z') @ obj.matrix_world
            else:
                # A skinned mesh and its rig must share the same conversion parent.
                if axis is None:
                    axis = bpy.data.objects.new("GodotFront", None)
                    scene.collection.objects.link(axis)
                    axis.rotation_euler.z = angle
                obj.parent = axis
    bpy.context.view_layer.update()
    for obj in meshes:
        if obj.data.users > 1:
            obj.data = obj.data.copy()
        if obj.animation_data or obj.children or obj.constraints or obj.parent_type == 'BONE':
            print("Transformação animada/hierárquica preservada:", obj.name)
            continue
        activate(obj)
        bpy.ops.object.transform_apply(location=not args.keep_pivots, rotation=True, scale=True)
    return meshes


def triangles(obj):
    return sum(len(p.vertices)-2 for p in obj.data.polygons)


def protect(obj):
    """Protect open borders, UV splits and silhouette extrema from collapse."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv_layers = list(bm.loops.layers.uv.values())
    fixed = set()
    for edge in bm.edges:
        split = not edge.is_manifold or edge.seam or not edge.smooth
        if not split:
            a,b = edge.link_loops
            split = a.face.material_index != b.face.material_index
            for uv in uv_layers:
                for v in edge.verts:
                    u1 = (a if a.vert == v else a.link_loop_next)[uv].uv
                    u2 = (b if b.vert == v else b.link_loop_next)[uv].uv
                    if (u1-u2).length_squared > 1e-10:
                        split = True
        if split:
            fixed.update(v.index for v in edge.verts)
    bm.free()
    coords = np.empty(len(obj.data.vertices)*3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", coords)
    coords = coords.reshape(-1,3)
    for x in (-1,0,1):
        for y in (-1,0,1):
            for z in (-1,0,1):
                if x or y or z:
                    fixed.add(int(np.argmax(coords @ np.array([x,y,z],dtype=np.float32))))
    group = obj.vertex_groups.new(name="__collapse_interior")
    free = [v.index for v in obj.data.vertices if v.index not in fixed]
    if free:
        group.add(free, 1.0, 'REPLACE')
    return group


def reduce_mesh(obj, target):
    start = triangles(obj)
    if start <= target or obj.data.shape_keys:
        return
    activate(obj)
    group = protect(obj)
    mod = obj.modifiers.new("Mobile", 'DECIMATE')
    bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
    mod.decimate_type = 'COLLAPSE'
    group_name = group.name
    mod.vertex_group = group_name
    mod.vertex_group_factor = 1.0
    mod.use_collapse_triangulate = True
    mod.ratio = max(.000001,(target-1)/start)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.vertex_groups.remove(obj.vertex_groups[group_name])
    print(obj.name, start, "->", triangles(obj))


def optimize(meshes, budget):
    # Reserve shape-key meshes intact. Carry unused triangle capacity forward.
    locked = [m for m in meshes if m.data.shape_keys]
    work = sorted((m for m in meshes if not m.data.shape_keys), key=triangles)
    left = budget-sum(map(triangles,locked))
    pending = sum(map(triangles,work))
    for i, obj in enumerate(work):
        n = triangles(obj)
        if left <= 0:
            raise ValueError("Orçamento insuficiente para todas as peças e morph targets")
        share = min(n,max(min(32,left//(len(work)-i)),int(left*n/pending)))
        reduce_mesh(obj,share)
        left -= triangles(obj)
        pending -= n
    total = sum(map(triangles,meshes))
    if total > budget:
        raise ValueError(f"{total} > {budget}. Costuras, bordas ou morph targets exigem retopologia.")
    print("Triângulos:",total,"/",budget)


def png(pixels):
    # Encode raw channels without a display transform, including data maps.
    def chunk(tag, data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
    h,w,c = pixels.shape
    header = struct.pack(">IIBBBBB",w,h,8,6 if c==4 else 2,0,0,0)
    rows = b''.join(b'\0'+row.tobytes() for row in pixels[::-1])
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',header)+chunk(b'IDAT',zlib.compress(rows,9))+chunk(b'IEND',b'')


def pack(doc, folder, ao_path):
    # Blender already maps Principled inputs into glTF metallic-roughness channels.
    buffer = doc['buffers'][0]
    data = bytearray((folder/unquote(buffer.pop('uri'))).read_bytes())
    images = doc.get('images',[])
    textures = doc.get('textures',[])
    views = doc.setdefault('bufferViews',[])
    cache = {}
    if ao_path:
        if len(doc.get('materials',[])) != 1:
            raise ValueError("--ao requer exatamente um material")
        doc.setdefault('images',images).append(dict(name='AO',uri=ao_path.resolve().as_posix()))
        doc.setdefault('textures',textures).append(dict(source=len(images)-1))
        doc['materials'][0]['occlusionTexture'] = dict(index=len(textures)-1)


    def source(info):
        return textures[info['index']]['source']

    def read(idx, size=None):
        key = (idx,size)
        if key in cache:
            return cache[key]
        path = folder/unquote(images[idx]['uri'])
        img = bpy.data.images.load(str(path),check_existing=False)
        img.colorspace_settings.name = 'Non-Color'
        img.alpha_mode = 'CHANNEL_PACKED'
        w,h = img.size
        if not w or not h:
            raise ValueError(f"Imagem inválida: {path}")
        ratio = min(1,1024/max(w,h))
        dims = size or (max(1,round(w*ratio)),max(1,round(h*ratio)))
        if dims != (w,h):
            img.scale(*dims)
        arr = np.empty(dims[0]*dims[1]*4,dtype=np.float32)
        img.pixels.foreach_get(arr)
        bpy.data.images.remove(img)
        result = np.rint(np.clip(arr.reshape(dims[1],dims[0],4),0,1)*255).astype('uint8')
        cache[key] = result
        return result

    packed = {}
    extra = []
    for mat in doc.get('materials',[]):
        pbr = mat.setdefault('pbrMetallicRoughness',{})
        ao = mat.get('occlusionTexture')
        mr = pbr.get('metallicRoughnessTexture')
        if not (ao or mr):
            continue  # Constant factors require no texture.
        key = (source(ao) if ao else None,source(mr) if mr else None)
        if key not in packed:
            ref = read(source(mr or ao))
            h,w = ref.shape[:2]
            pixels = np.full((h,w,3),255,dtype=np.uint8)
            if mr:
                pixels[:,:,1:] = ref[:,:,1:3]
            if ao:
                ao_idx = source(ao)
                pixels[:,:,0] = (ref if ao_idx==source(mr or ao) else read(ao_idx,(w,h)))[:,:,0]
            packed[key] = len(images)+len(extra)
            extra.append(pixels)
        for slot, field, info in [(mat,'occlusionTexture',ao),(pbr,'metallicRoughnessTexture',mr)]:
            old = info or mr or ao
            tex = dict(textures[old['index']],source=packed[key])
            slot[field] = dict(old,index=len(textures))
            if field=='metallicRoughnessTexture':
                slot[field].pop('strength',None)
            textures.append(tex)

    # Prune superseded textures and their files, preserving UV transforms and samplers.
    refs = []
    def scan(node):
        if isinstance(node,list):
            for v in node: scan(v)
        elif isinstance(node,dict):
            for k,v in node.items():
                if k.endswith('Texture') and isinstance(v,dict) and 'index' in v:
                    refs.append(v)
                scan(v)
    scan(doc.get('materials',[]))
    if refs:
        ids = sorted({r['index'] for r in refs})
        doc['textures'] = [textures[i] for i in ids]
        for ref in refs:
            ref['index'] = ids.index(ref['index'])
        used = sorted({t['source'] for t in doc['textures']})
        doc['images'] = []
        for idx in used:
            arr = read(idx) if idx<len(images) else extra[idx-len(images)]
            if arr.shape[2]==4 and np.all(arr[:,:,3]==255):
                arr = arr[:,:,:3]
            encoded = png(arr)
            data.extend(b'\0'*(-len(data)%4))
            doc['images'].append(dict(mimeType='image/png',bufferView=len(views),
                name=images[idx].get('name',f'Image_{idx}') if idx<len(images) else f'ORM_{idx}'))
            views.append(dict(buffer=0,byteOffset=len(data),byteLength=len(encoded)))
            data.extend(encoded)
        for tex in doc['textures']:
            tex['source'] = used.index(tex['source'])
    buffer['byteLength'] = len(data)
    data.extend(b'\0'*(-len(data)%4))
    meta = json.dumps(doc,separators=(',',':')).encode()
    meta += b' '*(-len(meta)%4)
    return (struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(data),len(meta),b'JSON')+
            meta+struct.pack('<I4s',len(data),b'BIN\0')+data)


def main():
    args = options()
    out = Path("assets/characters/char_ready.glb").resolve()
    if out == args.input.resolve():
        raise ValueError("Entrada e saída devem ser diferentes")
    budget = 6000 if args.enemy else 12000
    if args.budget is not None:
        if not 0 < args.budget <= budget:
            raise ValueError("Orçamento fora do limite")
        budget = args.budget
    expected_clips = 0
    if args.input.suffix.lower() == '.glb':
        with args.input.open('rb') as stream:
            magic,version,_,size,kind = struct.unpack('<4sIII4s',stream.read(20))
            if (magic,version,kind) != (b'glTF',2,b'JSON'):
                raise ValueError("GLB 2.0 inválido")
            expected_clips = len(json.loads(stream.read(size)).get('animations',[]))
    objects = prepare(args)
    skinned = any(o.find_armature() for o in objects)
    if bpy.data.actions:
        expected_clips = max(expected_clips,1)
    expected_rigs = {o.find_armature() for o in objects if o.find_armature()}
    joints = {bone.name for rig in expected_rigs for bone in rig.data.bones}
    optimize(objects,budget)
    out.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        folder = Path(tmp)
        path = folder/'model.gltf'
        bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLTF_SEPARATE',
            export_materials="NONE" if args.geometry_only else "EXPORT",
            export_yup=True,export_skins=True,export_all_influences=True,
            export_animations=True,export_animation_mode='ACTIONS',export_frame_range=False,
            export_optimize_animation_size=False,export_morph=True,export_apply=False,
            export_tangents=True,export_image_format='AUTO',export_cameras=False,export_lights=False)
        doc = json.loads(path.read_text(encoding='utf-8'))
        count = sum(doc['accessors'][p['indices']]['count']//3 for node in doc['nodes']
                    if 'mesh' in node for p in doc['meshes'][node['mesh']]['primitives']
                    if p.get('mode',4)==4)
        if not 0<count<=budget or (skinned and not doc.get('skins')) or len(doc.get('animations',[])) < expected_clips:
            raise ValueError("Exportação incompleta ou acima do orçamento")
        exported = {doc['nodes'][i].get('name') for skin in doc.get('skins',[]) for i in skin['joints']}
        if not joints.issubset(exported):
            raise ValueError(f"Ossos ausentes na exportação: {joints-exported}")
        for node in doc['nodes']:
            if 'skin' in node:
                for primitive in doc['meshes'][node['mesh']]['primitives']:
                    if not {'JOINTS_0','WEIGHTS_0'}.issubset(primitive['attributes']):
                        raise ValueError("Malha do esqueleto sem pesos")
        candidate = folder/'ready.glb'
        candidate.write_bytes(pack(doc,folder,args.ao))
        os.replace(candidate,out)
        print(f"OK: {out} | {count} triângulos | {len(doc.get('animations',[]))} animações")


if __name__ == '__main__':
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.stderr.flush()
        os._exit(1)
