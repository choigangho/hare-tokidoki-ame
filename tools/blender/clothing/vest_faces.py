"""make_vest.py 입력 만들기: VRoid VRM(glb 로 이름만 바꿔 복사)에서 셔츠(Tops) 텍스처와 면 목록(위치·UV·뼈 가중치)을 뽑음.
Blender -b --factory-startup -P tools/blender/clothing/vest_faces.py  (폴더는 VEST_OUT, 기본 ~/hare-cache/shiori_vroid/vest)"""
import bpy, json, sys
import os
OUT = os.environ.get("VEST_OUT", os.path.expanduser("~/hare-cache/shiori_vroid/vest"))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=OUT + "/s.glb")
out={"faces":[]}
for ob in bpy.data.objects:
    if ob.type!='MESH': continue
    me=ob.data
    mats=[m.name if m else "" for m in me.materials]
    ti=[i for i,n in enumerate(mats) if "Tops" in n]
    if not ti: continue
    mat=me.materials[ti[0]]
    img=None
    for n in mat.node_tree.nodes:
        if n.type=='TEX_IMAGE' and n.image: img=n.image; break
    print("IMG", img.name, img.size[:])
    img.filepath_raw=OUT + "/tops.png"; img.file_format='PNG'; img.save()
    uv=me.uv_layers.active.data
    gn={g.index:g.name for g in ob.vertex_groups}
    for p in me.polygons:
        if p.material_index!=ti[0]: continue
        vs=[]
        for li in p.loop_indices:
            v=me.vertices[me.loops[li].vertex_index]
            co=ob.matrix_world@v.co
            w={gn[g.group]:round(g.weight,3) for g in v.groups if g.weight>0.05}
            vs.append({"co":[round(co.x,4),round(co.y,4),round(co.z,4)],"uv":[round(uv[li].uv.x,5),round(uv[li].uv.y,5)],"w":w})
        out["faces"].append(vs)
json.dump(out,open(OUT + "/tops_faces.json","w"))
print("FACES",len(out["faces"]))
