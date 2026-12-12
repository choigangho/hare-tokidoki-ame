"""JK 리본(tools/chars/blender/fit_jk.py 가 내보낸 셔츠 glb 안의 JKBow)만 꺼내, VRoid 블라우스를 입은 시오리 목 앞에 맞춰 glb 로 내보냄.
put_shirt.py 를 NEW_MAT=JKBow 로 돌려 VRM 에 덧붙임.

    Blender -b --python tools/chars/blender/put_bow.py -- <블라우스 입은 시오리.vrm> <fit_jk 셔츠.glb> <리본.glb>
"""
import bpy, bmesh, sys, os, shutil
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

vrm, shirt_glb, out = sys.argv[sys.argv.index("--") + 1:][:3]
DZ = float(os.environ.get("BOW_DZ", "0")); DY = float(os.environ.get("BOW_DY", "0"))
bpy.ops.wm.read_factory_settings(use_empty=True)
tmp = vrm + ".glb"; shutil.copy(vrm, tmp); bpy.ops.import_scene.gltf(filepath=tmp)
body = bpy.data.objects["Body"]
tops = [i for i, m in enumerate(body.data.materials) if "Tops" in m.name or "SKIN" in m.name]   # 블라우스 + 목 살
bm = bmesh.new(); bm.from_mesh(body.data)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index not in tops], context="FACES"); bm.normal_update()
coll = BVHTree.FromBMesh(bm)
neck = [v.co.copy() for v in bm.verts]; bm.free()
keep = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=shirt_glb)
new = [o for o in bpy.data.objects if o not in keep]
bow = next(o for o in new if o.type == "MESH" and o.data.materials and any("uniform" in m.name for m in o.data.materials) and o.name.startswith("JKBow"))
arm2 = next(o for o in new if o.type == "ARMATURE")
for o in new:
    if o not in (bow, arm2): bpy.data.objects.remove(o)
me = bow.data; P = np.array([tuple(bow.matrix_world @ v.co) for v in me.vertices])
P[:, 2] += DZ; P[:, 1] += DY
# 블라우스 겉에 붙게: 리본 전체를 한 덩어리로 앞뒤로 옮겨 가장 가까운 점이 겉에서 3 mm(모양 유지). 떠 있으면 뒤로 당김
def gap(Q):
    g = 1.0
    for q in Q:
        hit = coll.ray_cast(Vector(q), Vector((0, 1, 0)), 0.2)            # 뒤(+y)로 쏴서 블라우스 앞면까지
        if hit[0] is not None: g = min(g, hit[3])
    return g
knot = P[np.abs(P[:, 0]) < 0.012]                                     # 매듭(가운데)만 재서 목·깃 앞에 닿게
g0 = gap(knot); need = g0 - 0.003
P[:, 1] += need
# 날개는 블라우스 가슴에 박힐 수 있음: 박힌 점만 앞으로 빼고 이웃과 고르게
push = np.zeros(len(P))
for i, q in enumerate(P):
    hit = coll.ray_cast(Vector(q) + Vector((0, -0.05, 0)), Vector((0, 1, 0)), 0.2)   # 앞 5 cm 에서 뒤로 쏴서 겉면 y
    if hit[0] is not None:
        pen = q[1] - (hit[0].y - 0.003)
        if 0 < pen < 0.015: push[i] = pen                                       # 더 깊은 건 깃 뒤로 감기는 매듭 띠(그대로)
nb = [[] for _ in me.vertices]
for e in me.edges:
    a_, b_ = e.vertices; nb[a_].append(b_); nb[b_].append(a_)
for _ in range(20): push = np.maximum(push, np.array([push[n].mean() if n else 0 for n in nb]) * 0.9)
P[:, 1] -= push
print("리본 뒤로 %.1f mm, 날개 앞으로 최대 %.1f mm" % (need * 1000, push.max() * 1000))
print("리본 높이 %.3f~%.3f" % (P[:, 2].min(), P[:, 2].max()))
inv = bow.matrix_world.inverted()
for v, q in zip(me.vertices, P): v.co = inv @ Vector(q)
bpy.ops.object.select_all(action="DESELECT"); bow.select_set(True); arm2.select_set(True); bpy.context.view_layer.objects.active = arm2
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format="GLB", export_skins=True, export_animations=False, export_morph=False, export_yup=True)
print("→", out)
