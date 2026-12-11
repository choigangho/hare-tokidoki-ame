"""2036 세키네 1인칭 몸(머리·손 없음): UAL 마네킹(CC0) 뼈대 위에 코트·바지·구두를 입힘 → assets/chars_v10/sekine/SK_SekineFP.glb
Blender -b --factory-startup --python tools/chars/blender/sekine_fp.py   (뼈 이름 = UAL 그대로 → ual_bonemap 으로 리타깃)
블렌더 좌표: 위 +z, 앞 -y, 왼쪽 +x. 손은 SM_HandRig_*, 묶는 건 game10/acting/SekineFP10.gd"""
import bpy, os, math, random
import numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
OUT = os.path.join(ROOT, "assets/chars_v10/sekine"); os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "game10/anim/ual/UAL1_Standard.glb"))
arm = bpy.data.objects["Armature"]; man = bpy.data.objects["Mannequin"]
for o in list(bpy.data.objects):
    if o not in (arm, man): bpy.data.objects.remove(o)
arm.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
for p in arm.pose.bones: p.matrix_basis.identity()
bpy.context.view_layer.update()
M = man.matrix_world.copy()
gname = {g.index: g.name for g in man.vertex_groups}
import bmesh
_b = bmesh.new(); _b.from_mesh(man.data); bmesh.ops.remove_doubles(_b, verts=_b.verts, dist=0.0003); bmesh.ops.recalc_face_normals(_b, faces=_b.faces); _b.to_mesh(man.data); _b.free()      # 쪼개진 꼭짓점 붙이기
V = [M @ v.co for v in man.data.vertices]; NR = [(M.to_3x3() @ v.normal).normalized() for v in man.data.vertices]
WT = [{gname[g.group]: g.weight for g in v.groups if g.weight > 0.01} for v in man.data.vertices]
dom = [max(w, key=w.get) if w else "root" for w in WT]
FACES = [tuple(p.vertices) for p in man.data.polygons]
bvh = BVHTree.FromPolygons(V, FACES)
fold = lambda p, s: noise.noise(Vector((p.x * s, p.y * s, p.z * s)))
def mat(n, c, r=0.9, m=0.0):
    k = bpy.data.materials.get(n) or bpy.data.materials.new(n); k.use_nodes = True
    b = next(x for x in k.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r; b.inputs["Metallic"].default_value = m
    return k
def obj(n, vs, fs, m):
    me = bpy.data.meshes.new(n); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); o = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(o); me.materials.append(m); return o
def apply(o, *mods):
    bpy.context.view_layer.objects.active = o
    for f in mods: f(o)
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
def mod(t, **k):
    def f(o):
        m = o.modifiers.new(t, t)
        for a, b in k.items(): setattr(m, a, b)
    return f
def part(off, planes):      # 살을 off 만큼 부풀리고 planes(점, 버릴 쪽 방향)로 잘라 구멍을 막은 닫힌 덩어리
    o = obj("t", [V[i] + NR[i] * off(i) for i in range(len(V))], FACES, coat_m); b = bmesh.new(); b.from_mesh(o.data)
    for co, no in planes: bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary], sides=0)
    b.to_mesh(o.data); b.free(); vs = [v.co.copy() for v in o.data.vertices]; fs = [tuple(p.vertices) for p in o.data.polygons]; bpy.data.objects.remove(o); return vs, fs
def weight(o, fix=None):      # 마네킹 살에서 가장 가까운 면의 가중치
    for v in o.data.vertices:
        loc, nor, fi, d = bvh.find_nearest(v.co); f = FACES[fi]; ws = {}
        ds = [1.0 / ((V[i] - loc).length + 0.004) for i in f]; t = sum(ds)
        for i, q in zip(f, ds):
            for g, w in WT[i].items(): ws[g] = ws.get(g, 0) + w * q / t
        if fix: ws = fix(v.co, ws)
        t = sum(sorted(ws.values())[-4:])
        for g, w in sorted(ws.items(), key=lambda k: -k[1])[:4]:
            (o.vertex_groups.get(g) or o.vertex_groups.new(name=g)).add([v.index], w / t, "REPLACE")
    o.parent = arm; m = o.modifiers.new("Armature", "ARMATURE"); m.object = arm
coat_m = mat("SK_Coat", (0.020, 0.021, 0.026), 0.95); pant_m = mat("SK_Pants", (0.035, 0.034, 0.036), 0.92); shoe_m = mat("SK_Shoe", (0.022, 0.016, 0.013), 0.42)
sole_m = mat("SK_Sole", (0.012, 0.011, 0.010), 0.8); btn_m = mat("SK_Button", (0.012, 0.010, 0.009), 0.35); shirt_m = mat("SK_Shirt", (0.42, 0.43, 0.46), 0.9)
COAT = ("spine", "clavicle", "upperarm", "lowerarm", "pelvis", "neck")
# ── 코트 몸판·소매 ──
vs, fs = part(lambda i: 0.017 if dom[i].startswith(("upperarm", "lowerarm")) else 0.016, [((0, 0, 0.82), (0, 0, -1)), ((0, 0, 1.475), (0, 0, 1)), ((0.735, 0, 0), (1, 0, 0)), ((-0.735, 0, 0), (-1, 0, 0))])
base = len(vs); N = 72; rows = 14
R = [0.0] * N; rows = 20
for r in range(rows):
    q = r / (rows - 1); z = 1.10 - q * 0.50
    for k in range(N):
        th = 2 * math.pi * (k + 0.5) / N; d = Vector((math.sin(th), -math.cos(th), 0)); c = Vector((0, 0.012, z))
        h = bvh.ray_cast(c + d * 0.7, -d)[0] if z > 0.74 else None
        want = ((h - c).length + 0.017) if h is not None and (h - c).dot(d) > 0 else 0
        R[k] = max(want, R[k] + 0.0016) if r else want
    if r: R[:] = [max(R[k], (R[k - 1] + R[k] * 2 + R[(k + 1) % N]) / 4) for k in range(N)]
    for k in range(N):
        th = 2 * math.pi * (k + 0.5) / N; s = (math.sin(th * 5 + 0.6) * 0.007 + math.sin(th * 9 + 2) * 0.004) * max(0, q - 0.25)
        vs.append(Vector((math.sin(th) * (R[k] + s), 0.012 - math.cos(th) * (R[k] + s), z - 0.004 * math.cos(th * 3) * q)))
tf = []
for r in range(rows - 1):
    for k in range(N):
        if k == N - 1 and r > 8: continue                # 앞트임
        q = (k + 1) % N; tf.append([base + r * N + k, base + r * N + q, base + (r + 1) * N + q, base + (r + 1) * N + k])
body = obj("b0", vs[:base], fs, coat_m)
skirt = obj("b1", vs[base:], [[i - base for i in f] for f in tf], coat_m); apply(skirt, mod("SOLIDIFY", thickness=0.014, offset=0))
bpy.ops.object.select_all(action="DESELECT"); body.select_set(True); skirt.select_set(True); bpy.context.view_layer.objects.active = body; bpy.ops.object.join()
apply(body, mod("REMESH", mode="VOXEL", voxel_size=0.0085))
for v in body.data.vertices:      # 천 주름: 팔꿈치·허리·앞품
    p = v.co; n = v.normal; ax = abs(p.x); k = 0.004
    if ax > 0.25: k = 0.005 + 0.006 * math.exp(-((ax - 0.466) / 0.07) ** 2); w = noise.noise(Vector((p.x * 32, p.y * 9, p.z * 9)))
    else: k = 0.004 + 0.004 * math.exp(-((p.z - 1.02) / 0.10) ** 2); w = noise.noise(Vector((p.x * 9, p.y * 9, p.z * 22 + p.x * 8)))
    v.co = p + n * (w * k)
apply(body, mod("SMOOTH", factor=0.5, iterations=5), mod("DECIMATE", ratio=0.42))
body.name = "SK_Coat"
def coatfix(c, ws):
    if c.z < 0.86 and abs(c.x) < 0.3:      # 코트 자락: 골반을 많이, 허벅지를 조금 따라감
        t = min(1, (0.86 - c.z) / 0.25); s = "l" if c.x > 0 else "r"; side = min(1, abs(c.x) / 0.07); leg = 0.50 * t
        return {"pelvis": 1 - leg, "thigh_l": leg * (0.5 + 0.5 * side * (1 if s == "l" else -1)), "thigh_r": leg * (0.5 - 0.5 * side * (1 if s == "l" else -1))}
    return {g: w for g, w in ws.items() if not g.startswith(("index", "middle", "ring", "pinky", "thumb"))} or ws
# 목 구멍 뚫기: 위로 솟은 목 부분 없앰 + 소매 끝 열기
import bmesh
def cut(o, test):
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.delete(b, geom=[f for f in b.faces if test(f.calc_center_median())], context="FACES"); b.to_mesh(o.data); b.free()
_b = bmesh.new(); _b.from_mesh(body.data)      # 소매 끝을 곧게
for s in (1, -1): bmesh.ops.bisect_plane(_b, geom=_b.verts[:] + _b.edges[:] + _b.faces[:], plane_co=(s * 0.726, 0, 0), plane_no=(s, 0, 0), clear_outer=True)
_b.to_mesh(body.data); _b.free()
for p in body.data.polygons: p.use_smooth = True
# ── 바지 ──
vs, fs = part(lambda i: 0.012, [((0, 0, 1.06), (0, 0, 1)), ((0, 0, 0.74), (0, 0, -1))])
for sx in (1, -1):
    bs = len(vs); n = 40; R = [0.0] * n; rr = 46
    for r in range(rr):
        z = 0.80 - (0.80 - 0.045) * r / (rr - 1); c = Vector((sx * 0.089, 0.002 + 0.030 * max(0, (0.5 - z) / 0.5), z))
        for k in range(n):
            th = 2 * math.pi * k / n; d = Vector((math.sin(th), -math.cos(th), 0)); cap = 0.098 if z > 0.16 else 0.074
            if d.x * sx < -0.3: cap = min(cap, 0.080)
            h = bvh.ray_cast(c, d, 0.2)[0]; want = min(cap, (h - c).length + 0.010) if h is not None else 0.06
            R[k] = max(want, R[k] - (0.0012 if z > 0.2 else 0.0)) if r else want
        for k in range(n):
            th = 2 * math.pi * k / n; vs.append(c + Vector((math.sin(th), -math.cos(th), 0)) * ((R[k - 1] + R[k] * 2 + R[(k + 1) % n]) / 4))
    fs += [(bs + r * n + k, bs + r * n + (k + 1) % n, bs + (r + 1) * n + (k + 1) % n, bs + (r + 1) * n + k) for r in range(rr - 1) for k in range(n)]
    fs += [tuple(bs + k for k in range(n))[::-1], tuple(bs + (rr - 1) * n + k for k in range(n))]
pants = obj("SK_Pants", vs, fs, pant_m); apply(pants, mod("REMESH", mode="VOXEL", voxel_size=0.008))
for v in pants.data.vertices:
    p = v.co; k = 0.004 + 0.007 * math.exp(-((p.z - 0.52) / 0.06) ** 2) + 0.008 * math.exp(-((p.z - 0.11) / 0.06) ** 2); v.co = p + v.normal * (k * noise.noise(Vector((p.x * 10, p.y * 10, p.z * 26 + p.y * 10))))
    cx = 0.089 * (1 if p.x > 0 else -1)
    if p.z < 0.85 and v.co.y < 0: v.co.y -= 0.006 * math.exp(-((p.x - cx) / 0.008) ** 2)      # 앞주름
apply(pants, mod("SMOOTH", factor=0.4, iterations=2), mod("DECIMATE", ratio=0.4)); cut(pants, lambda c: c.z < 0.056)
for p in pants.data.polygons: p.use_smooth = True
# ── 구두 ──
vs, fs = part(lambda i: 0.009, [((0, 0, 0.14), (0, 0, 1))])
shoe = obj("SK_Shoes", vs, fs, shoe_m); apply(shoe, mod("REMESH", mode="VOXEL", voxel_size=0.0055), mod("SMOOTH", factor=0.5, iterations=10))
for v in shoe.data.vertices: v.co.z = max(v.co.z, 0.004); v.co.y = v.co.y * 1.06 if v.co.y < 0 else v.co.y
apply(shoe, mod("DECIMATE", ratio=0.5)); shoe.data.materials.append(sole_m)
for p in shoe.data.polygons: p.use_smooth = True; p.material_index = 1 if p.center.z < 0.024 else 0
for v in shoe.data.vertices:
    if v.co.z < 0.022: v.co += Vector((v.normal.x, v.normal.y, 0)) * 0.005      # 밑창 테
# ── 앞섶·깃·단추·주머니(코트 겉에 붙임) ──
cb = BVHTree.FromPolygons([v.co.copy() for v in body.data.vertices], [tuple(p.vertices) for p in body.data.polygons])
def front(x, z, off): 
    h = cb.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)))[0]
    if h is None: h = cb.find_nearest(Vector((x, -0.12, z)))[0]
    return Vector((x, h.y - off, z))
def panel(n, corners, off, thick, m, nu=10, nv=16):      # 네 귀(x,z) 사이를 코트에 눌러 붙인 판
    P = []
    for j in range(nv + 1):
        for i in range(nu + 1):
            u, w = i / nu, j / nv; a = [c * (1 - u) + d * u for c, d in zip(corners[0], corners[1])]; b = [c * (1 - u) + d * u for c, d in zip(corners[3], corners[2])]
            x, z = [c * (1 - w) + d * w for c, d in zip(a, b)]; P.append(front(x, z, off))
    F = [[j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i] for j in range(nv) for i in range(nu)]
    o = obj(n, P, F, m); apply(o, mod("SMOOTH", factor=0.5, iterations=3), mod("SOLIDIFY", thickness=thick, offset=0), mod("BEVEL", width=thick * 0.35, segments=2))
    for p in o.data.polygons: p.use_smooth = True
    return o
det = [panel("shirt", [(-0.040, 1.20), (0.040, 1.20), (0.075, 1.45), (-0.075, 1.45)], 0.003, 0.004, shirt_m),
       panel("placket", [(-0.030, 0.63), (0.034, 0.63), (0.034, 1.22), (-0.030, 1.22)], 0.005, 0.008, coat_m, 6, 40),
       panel("lapL", [(0.002, 1.20), (0.030, 1.18), (0.125, 1.36), (0.036, 1.45)], 0.011, 0.008, coat_m),
       panel("lapR", [(-0.030, 1.18), (-0.002, 1.20), (-0.036, 1.45), (-0.125, 1.36)], 0.009, 0.008, coat_m),
       panel("colL", [(0.036, 1.435), (0.118, 1.375), (0.130, 1.45), (0.070, 1.475)], 0.012, 0.010, coat_m, 10, 8),
       panel("colR", [(-0.118, 1.375), (-0.036, 1.435), (-0.070, 1.475), (-0.130, 1.45)], 0.012, 0.010, coat_m, 10, 8)]
for s in (1, -1): det.append(panel("pocket", [(s * 0.075, 0.845), (s * 0.155, 0.86), (s * 0.155, 0.905), (s * 0.075, 0.89)] if s > 0 else [(-0.155, 0.86), (-0.075, 0.845), (-0.075, 0.89), (-0.155, 0.905)], 0.005, 0.008, coat_m, 10, 6))
for z in (1.16, 1.02, 0.88):
    c = front(0.012, z, 0.013); bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.011, depth=0.005, location=c, rotation=(math.pi / 2, 0, 0)); o = bpy.context.object; o.data.materials.append(btn_m); apply(o, mod("BEVEL", width=0.0015, segments=2))
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o], selected_editable_objects=[o]): bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    det.append(o)
bpy.ops.object.select_all(action="DESELECT")
for o in det: o.select_set(True)
bpy.context.view_layer.objects.active = det[0]; bpy.ops.object.join(); detail = det[0]; detail.name = "SK_CoatDetail"
for o, fx in ((body, coatfix), (detail, coatfix), (pants, None), (shoe, None)): weight(o, fx)
bpy.data.objects.remove(man)
for o in (body, detail, pants, shoe): print("[sekine]", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), "면")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "SK_SekineFP.glb"), export_format="GLB", export_animations=False, export_skins=True, export_yup=True)
