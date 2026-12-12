"""받은 JK 교복(Sketchfab "Jk School Uniform", Style3D CG, CC BY 4.0)을 VRoid 시오리 몸에 맞춰 셔츠·치마 glb 둘로 내보냄.
tools/chars/put_shirt.py 가 VRM 의 Tops(셔츠)·Bottoms(치마) 자리에 끼움.

    Blender -b --python tools/chars/blender/fit_jk.py -- <시오리.vrm> <교복 scene.gltf> <셔츠.glb> <치마.glb> [사진 앞이름]

방법: 옷 마네킹은 팔을 내린 자세라, 시오리 팔도 같은 각도로 내린 자세에서 맞춘 뒤(밀어내기·뼈 무게 옮기기)
뼈 변형을 거꾸로 풀어 T 자세 옷으로 되돌림 → 게임에서 팔을 내리면 맞춘 모양 그대로 돌아옴.
멜빵 같은 끈은 이 옷엔 따로 없음(앞판 장식선). 리본은 살림(사용자 2026-12-12).
블렌더 좌표: z 위, 앞 = -y, 인물 왼쪽 = +x. 길이 m.
"""
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, JK, OUT_SHIRT, OUT_SKIRT = argv[:4]
SHOT = argv[4] if len(argv) > 4 else ""
DOWN = float(os.environ.get("ARM_DOWN", "72"))                    # 옷 마네킹 팔 각도(수평에서 아래로, 도)
DZ = float(os.environ.get("DZ", "-0.130")); DY = float(os.environ.get("DY", "-0.018"))
SXY = float(os.environ.get("SXY", "1.0")); SZ = float(os.environ.get("SZ", "1.0"))
EASE = float(os.environ.get("EASE_SHIRT", "0.005")); EASE_SK = float(os.environ.get("EASE_SKIRT", "0.02"))

bpy.ops.wm.read_factory_settings(use_empty=True)
tmp = SRC if SRC.endswith(".glb") else SRC + ".glb"
if tmp != SRC:
    import shutil; shutil.copy(SRC, tmp)
bpy.ops.import_scene.gltf(filepath=tmp)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = bpy.data.objects["Body"]
for o in list(bpy.data.objects):
    if o.type == "MESH" and o is not body: bpy.data.objects.remove(o)
    elif o.type == "EMPTY": bpy.data.objects.remove(o)
def bone_head(n): return Vector(arm.matrix_world @ arm.data.bones[n].head_local)

# ── 1. 시오리 팔 내리기 ──
for s in "LR":
    pb = arm.pose.bones["J_Bip_%s_UpperArm" % s]; b = pb.bone
    rest = (arm.data.bones["J_Bip_%s_LowerArm" % s].head_local - b.head_local).normalized()   # 뼈 축(tail)은 팔 방향이 아님
    sg = 1 if rest.x > 0 else -1
    tgt = Vector((sg * math.cos(math.radians(DOWN)), 0, -math.sin(math.radians(DOWN))))
    R = rest.rotation_difference(tgt)
    B = b.matrix_local.to_quaternion()
    pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = B.inverted() @ R @ B
bpy.context.view_layer.update()

def eval_mesh(obj):
    dg = bpy.context.evaluated_depsgraph_get(); ev = obj.evaluated_get(dg)
    m = bpy.data.meshes.new_from_object(ev, depsgraph=dg); return m

# 몸 재질별로: 살(부딪힘용), Tops·Bottoms(뼈 무게 원본) — 모두 팔 내린 자세의 좌표로
bm_all = eval_mesh(body)
MAT = [m.name for m in body.data.materials]
def sub_mesh(keys, name, exclude=False):
    bm = bmesh.new(); bm.from_mesh(bm_all)
    idx = {i for i, n in enumerate(MAT) if any(k in n for k in keys)}
    kill = [f for f in bm.faces if (f.material_index in idx) == exclude]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o); return o
skin = sub_mesh(["Tops", "Bottoms"], "SkinPosed", exclude=True)
# 뼈 무게 원본은 원래 몸 메시에서 꼭짓점 번호가 같으므로(평가 메시도 같은 순서) 무게를 그대로 읽음
def weights_of(keys):
    idx = {i for i, n in enumerate(MAT) if any(k in n for k in keys)}
    vs = sorted({v for p in body.data.polygons if p.material_index in idx for v in p.vertices})
    P = np.array([tuple(bm_all.vertices[v].co) for v in vs])
    W = [[(body.vertex_groups[g.group].name, g.weight) for g in body.data.vertices[v].groups if g.weight > 1e-4] for v in vs]
    return P, W
TOPS_P, TOPS_W = weights_of(["Tops"]); BOT_P, BOT_W = weights_of(["Bottoms"])
SKIN_P, SKIN_W = weights_of(["SKIN"])
skin_bvh = BVHTree.FromObject(skin, bpy.context.evaluated_depsgraph_get())
print("몸 준비: 살 %d 점, Tops %d, Bottoms %d" % (len(skin.data.vertices), len(TOPS_P), len(BOT_P)))

# ── 2. 교복 불러와 조각 나누기 ──
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=JK)
new = [o for o in bpy.data.objects if o not in before]
pieces = {"shirt": [], "skirt": [], "bow": [], "button": []}
def comps(me):
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); seen = set(); out = []
    for v in bm.verts:
        if v.index in seen: continue
        st = [v]; c = []; seen.add(v.index)
        while st:
            a = st.pop(); c.append(a.index)
            for e in a.link_edges:
                w = e.other_vert(a)
                if w.index not in seen: seen.add(w.index); st.append(w)
        out.append(c)
    bm.free(); return out
for o in new:
    if o.type != "MESH": continue
    me = o.data; me.transform(Matrix.Scale(0.001, 4) @ o.matrix_world)
    P = np.array([tuple(v.co) for v in me.vertices])
    btn = any(m and "Button" in m.name for m in me.materials)
    for ci, c in enumerate(comps(me)):
        q = P[c]; cen = q.mean(0); inner = (ci % 2 == 1) and not btn          # 조각마다 겉(큰 것)·안(작은 것) 두 겹이 차례로 나옴
        if btn: kind = "button"
        elif o.name in ("Object_4", "Object_8", "Object_7"): kind = "skirt"
        elif abs(cen[2] - 1.105) < 0.02 and q[:, 2].max() < 1.14: kind = "skirt"            # 뒤 허리띠(Object_9 안)
        elif abs(cen[0]) < 0.03 and cen[1] < -0.07 and 1.28 < cen[2] < 1.40 and o.name == "Object_5": kind = "bow"
        else: kind = "shirt"
        pieces[kind].append((o, c, inner))
def build(name, lst):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); mats = []; inn = []
    for o, c, inner in lst:
        me = o.data; cs = set(c); remap = {}
        uvd = me.uv_layers.active.data if me.uv_layers else None
        for i in c: remap[i] = bm.verts.new(me.vertices[i].co); inn.append(int(inner))
        for p in me.polygons:
            if p.vertices[0] not in cs: continue
            mn = me.materials[p.material_index].name if me.materials else "uniform"
            if mn not in mats: mats.append(mn)
            try: f = bm.faces.new([remap[v] for v in p.vertices])
            except ValueError: continue
            f.material_index = mats.index(mn); f.smooth = True
            if uvd:
                for l, li in zip(f.loops, p.loop_indices): l[uvl].uv = uvd[li].uv
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    at = m.attributes.new("inner", "INT", "POINT"); at.data.foreach_set("value", inn)
    for mn in mats: m.materials.append(bpy.data.materials[mn])
    ob = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(ob); return ob
shirt = build("JKShirt", pieces["shirt"]); skirt = build("JKSkirt", pieces["skirt"])
bow = build("JKBow", pieces["bow"]); btn = build("JKButton", pieces["button"])
for o in new: bpy.data.objects.remove(o) if o.name in bpy.data.objects else None
print("조각: 셔츠 %d 점, 치마 %d, 리본 %d, 단추 %d" % tuple(len(o.data.vertices) for o in (shirt, skirt, bow, btn)))

def verts_np(m):
    a = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def set_verts(m, a): m.vertices.foreach_set("co", a.reshape(-1)); m.update()
def neighbors(m):
    nb = [[] for _ in m.vertices]
    for e in m.edges:
        a, b = e.vertices; nb[a].append(b); nb[b].append(a)
    return nb
def inner_of(m):
    a = np.zeros(len(m.vertices), np.int32); m.attributes["inner"].data.foreach_get("value", a); return a.astype(bool)

# ── 2b. 앞판(인물 오른쪽) 세로 장식선 3 줄 펴기: 멜빵처럼 보여서(사용자 "멜빵은 안 해도") ──
if os.environ.get("FLAT_TUCK", "1") == "1":
    m = shirt.data; P = verts_np(m); nb = neighbors(m)
    bnd = np.zeros(len(P), bool); ec = {}
    for p_ in m.polygons:
        for k in p_.edge_keys: ec[k] = ec.get(k, 0) + 1
    for (a_, b_), c in ec.items():
        if c == 1: bnd[a_] = bnd[b_] = True
    def sm_(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
    w = sm_(-0.135, -0.118, P[:, 0]) * (1 - sm_(-0.058, -0.045, P[:, 0])) * (1 - sm_(-0.035, -0.015, P[:, 1])) * sm_(0.92, 0.95, P[:, 2]) * (1 - sm_(1.42, 1.45, P[:, 2]))
    w = np.where(bnd, 0.0, w)
    for _ in range(60):
        L = np.array([P[n].mean(0) if n else P[i] for i, n in enumerate(nb)])
        P = P + (0.5 * w)[:, None] * (L - P)
    set_verts(m, P); print("앞판 장식선 폄", int((w > 0.5).sum()), "점")

# ── 3. 옮기기(크기·자리) ──
for o in (shirt, skirt, bow, btn):
    P = verts_np(o.data); z0 = 1.107
    P[:, 0] *= SXY; P[:, 1] = (P[:, 1] + 0.015) * SXY - 0.015 + DY; P[:, 2] = z0 + (P[:, 2] - z0) * SZ + DZ
    if o is skirt:                                                  # 시오리는 엉덩이가 마네킹보다 뒤로 나와 치마 뒤가 5 cm 밀렸음(4.2 cm 옮기면 앞뒤 고르게 1 cm 안쪽) → 허리띠 아래를 뒤로 옮김
        t = np.clip((0.97 - P[:, 2]) / (0.97 - 0.84), 0, 1); P[:, 1] += float(os.environ.get("SK_BACK", "0.042")) * t * t * (3 - 2 * t)
    set_verts(o.data, P)

# 셔츠 아랫단: 치마 허리띠 위 끝(옮긴 뒤 ≈ 1.00 m)에서 4 cm 아래로는 잘라냄(치마 속이라 안 보이고, 엉덩이로 비어져 나왔음)
Z_BAND = 1.130 + DZ
bm = bmesh.new(); bm.from_mesh(shirt.data)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.co.z < Z_BAND - 0.04 for v in f.verts)], context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(shirt.data); bm.free()

# ── 4. 몸에서 밀어내기(겉 겹만 계산, 안 겹은 가장 가까운 겉 점을 따라감) ──
def push_out(o, bvh, ease, iters=12, ease_fn=None):
    m = o.data; P = verts_np(m); nb = neighbors(m); D = np.zeros_like(P); IN = inner_of(m)
    E = ease_fn(P) if ease_fn else np.full(len(P), ease)
    for it in range(3):
        Q = P + D; need = np.zeros(len(P), bool); push = np.zeros_like(P)
        for i, q in enumerate(Q):
            if IN[i]: continue
            ease = E[i]
            loc, nor, _, dist = bvh.find_nearest(Vector(q), 0.08)
            if loc is None: continue
            d = Vector(q) - loc; s = d.dot(nor)
            if s < ease: push[i] = np.array(nor) * (ease - s); need[i] = True
        D += push
        for _ in range(iters):                                      # 밀린 양을 이웃과 고르게(혹 안 생기게), 덜 밀리지는 않게
            Dn = np.array([D[n].mean(0) if n else D[i] for i, n in enumerate(nb)])
            mag = np.linalg.norm(D, axis=1); magn = np.linalg.norm(Dn, axis=1)
            D = np.where((magn >= mag)[:, None] | ~need[:, None], Dn, D)
        print("  %s 밀어냄 %d 점(%d 회)" % (o.name, need.sum(), it + 1))
    if IN.any() and (~IN).any():
        kd = KDTree(int((~IN).sum())); idx = np.where(~IN)[0]
        for j, i in enumerate(idx): kd.insert(P[i], j)
        kd.balance()
        for i in np.where(IN)[0]: D[i] = D[idx[kd.find(P[i])[1]]]
    set_verts(m, P + D)
# 셔츠: 허리띠 아래(치마 속)는 몸에 바짝(2.5 mm), 위는 EASE
push_out(shirt, skin_bvh, EASE, ease_fn=lambda P: np.where(P[:, 2] < Z_BAND + 0.005, 0.0025, EASE))
m = shirt.data; P = verts_np(m)                                     # 치마 속 셔츠는 몸 쪽으로 당김(밀어내기는 바깥으로만 하니까)
for i, q in enumerate(P):
    if q[2] >= Z_BAND + 0.005: continue
    loc, nor, _, _ = skin_bvh.find_nearest(Vector(q), 0.1)
    if loc is None: continue
    tgt = np.array(loc + nor * 0.0025); k = float(np.clip((Z_BAND + 0.005 - q[2]) / 0.02, 0, 1))
    P[i] = q + (tgt - q) * k * (1.0 if inner_of(m)[i] == 0 else 1.0)
set_verts(m, P)
# 치마: 점마다 밀면 주름이 구겨지므로, (각도, 높이) 칸마다 필요한 양을 구해 아래로 이어 내림(천은 걸쳐 늘어지니까)
def drape(o, bvh, ease, rounds=3):
    m = o.data; P0 = verts_np(m); IN = inner_of(m); P = P0.copy()
    NA, z0, dz = 96, P0[:, 2].min() - 0.01, 0.01; NZ = int((P0[:, 2].max() - z0) / dz) + 2
    def cell(Q):
        th = np.arctan2(Q[:, 0], -Q[:, 1]); a = ((th + np.pi) / (2 * np.pi) * NA) % NA
        return a, (Q[:, 2] - z0) / dz
    tot = np.zeros((NA, NZ))
    for r in range(rounds):
        G = np.zeros((NA, NZ)); a, zz = cell(P)
        for i, q in enumerate(P):
            if IN[i]: continue
            loc, nor, _, _ = bvh.find_nearest(Vector(q), 0.08)
            if loc is None: continue
            need = ease - (Vector(q) - loc).dot(nor)
            if need > 0:
                ai, zi = int(a[i]) % NA, int(zz[i]); G[ai, zi] = max(G[ai, zi], need)
        for k in range(NZ - 2, -1, -1): G[:, k] = np.maximum(G[:, k], G[:, k + 1] * 0.985)   # 위에서 아래로 이어 내림
        for _ in range(4):                                                                     # 각도·높이로 고르게
            G = np.maximum(G, 0.25 * np.roll(G, 1, 0) + 0.5 * G + 0.25 * np.roll(G, -1, 0) - 0.0)
            G = 0.25 * np.roll(G, 1, 0) + 0.5 * G + 0.25 * np.roll(G, -1, 0)
        tot = np.maximum(tot, tot + G * 0.7) if r else G
        a, zz = cell(P0); ai = np.floor(a).astype(int); fa = a - ai; zi = np.clip(zz, 0, NZ - 1.001); zk = np.floor(zi).astype(int); fz = zi - zk
        T = lambda A, Z: tot[A % NA, Z]
        off = ((1 - fa) * (1 - fz) * T(ai, zk) + fa * (1 - fz) * T(ai + 1, zk) + (1 - fa) * fz * T(ai, zk + 1) + fa * fz * T(ai + 1, zk + 1))
        rad = P0[:, :2] / np.maximum(np.linalg.norm(P0[:, :2], axis=1, keepdims=True), 1e-4)
        P = P0.copy(); P[:, :2] += rad * off[:, None]
        print("  %s 걸쳐 밈 %d 회, 최대 %.1f mm" % (o.name, r + 1, off.max() * 1000))
        if os.environ.get("DRAPE_DBG"):
            for zk_ in range(0, NZ, 3): print("   z %.2f" % (z0 + zk_ * dz), " ".join("%2d" % int(tot[ai_, zk_] * 1000) for ai_ in range(0, NA, 6)))
    set_verts(m, P)
# 치마 부딪힘은 몸통·다리만(내린 팔·손은 빼야 치마가 손에 걸려 튀어나오지 않음)
ARMISH = ("Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little", "Shoulder")
bmk = bmesh.new(); bmk.from_mesh(bm_all); bmk.verts.ensure_lookup_table()
skinidx = {i for i, n in enumerate(MAT) if "Tops" not in n and "Bottoms" not in n}
def dom(v):
    gs = body.data.vertices[v].groups
    return body.vertex_groups[max(gs, key=lambda g: g.weight).group].name if len(gs) else ""
kill = [f for f in bmk.faces if f.material_index not in skinidx or any(k in dom(f.verts[0].index) for k in ARMISH)]
bmesh.ops.delete(bmk, geom=kill, context="FACES"); bmk.normal_update(); legs_bvh = BVHTree.FromBMesh(bmk); bmk.free()
drape(skirt, legs_bvh, EASE_SK)
shirt_bvh = BVHTree.FromObject(shirt, bpy.context.evaluated_depsgraph_get())
push_out(bow, shirt_bvh, 0.003, iters=4)

# ── 5. 뼈 무게 옮기기(가장 가까운 원본 점 3 개, 거리 가중) ──
def give(o, P0, W0, k=3, rigid=False):
    kd = KDTree(len(P0))
    for i, p in enumerate(P0): kd.insert(p, i)
    kd.balance(); m = o.data; P = verts_np(m)
    if rigid: P = P.mean(0, keepdims=True).repeat(len(P), 0)
    for vi, p in enumerate(P):
        acc = {}
        hits = kd.find_n(p, k); ws = [1 / (d + 1e-4) for _, _, d in hits]; tot = sum(ws)
        for (_, j, _), w in zip(hits, ws):
            for g, x in W0[j]: acc[g] = acc.get(g, 0) + x * w / tot
        for g, x in sorted(acc.items(), key=lambda t: -t[1])[:4]:
            gg = o.vertex_groups.get(g) or o.vertex_groups.new(name=g); gg.add([vi], x, "REPLACE")
    o.parent = arm; mm = o.modifiers.new("Armature", "ARMATURE"); mm.object = arm
give(shirt, TOPS_P, TOPS_W); give(skirt, BOT_P, BOT_W)
# 가까운 점 3 개에서 받은 무게는 이웃끼리 들쭉날쭉 → 자세가 맞춘 각도와 다르면 천이 구겨짐. 반지름 안 이웃(다른 조각 포함)과 고르게
def smooth_weights(o, rad=float(os.environ.get("W_RAD", "0.02")), iters=int(os.environ.get("W_IT", "25"))):
    m = o.data; P = verts_np(m); G = [g.name for g in o.vertex_groups]; W = np.zeros((len(P), len(G)))
    for v in m.vertices:
        for g in v.groups: W[v.index, g.group] = g.weight
    kd = KDTree(len(P))
    for i, p in enumerate(P): kd.insert(p, i)
    kd.balance()
    nb = [np.array([j for _, j, _ in kd.find_range(p, rad)]) for p in P]
    for _ in range(iters):
        W = 0.5 * W + 0.5 * np.array([W[n].mean(0) for n in nb])
    for v in m.vertices:
        row = W[v.index]; top = np.argsort(-row)[:4]; tot = row[top].sum()
        for gi in range(len(G)): o.vertex_groups[gi].remove([v.index])
        for gi in top:
            if row[gi] > 1e-4: o.vertex_groups[gi].add([v.index], row[gi] / tot, "REPLACE")
    print("  %s 무게 고르게(반지름 %.0f mm, %d 회)" % (o.name, rad * 1000, iters))
smooth_weights(shirt); smooth_weights(skirt, rad=0.03)
give(bow, TOPS_P, TOPS_W, k=8, rigid=True); give(btn, TOPS_P, TOPS_W, k=3)

# ── 6. 팔 자세를 거꾸로 풀어 T 자세 옷으로 ──
def unpose(o):
    m = o.data; P = verts_np(m); out = np.zeros_like(P)
    D = {pb.name: np.array(arm.matrix_world @ pb.matrix @ pb.bone.matrix_local.inverted() @ arm.matrix_world.inverted()) for pb in arm.pose.bones}
    gname = {g.index: g.name for g in o.vertex_groups}
    for i, v in enumerate(m.vertices):
        M = np.zeros((4, 4)); tot = 0
        for g in v.groups:
            n = gname[g.group]
            if n in D: M += g.weight * D[n]; tot += g.weight
        if tot < 1e-6: out[i] = P[i]; continue
        M /= tot; out[i] = (np.linalg.inv(M) @ np.append(P[i], 1))[:3]
    set_verts(m, out)
for o in (shirt, skirt, bow, btn): unpose(o)
# 안 겹(안감)은 겉 겹과 1 mm 안팎으로 겹쳐 게임에서 회색 얼룩(깊이 싸움)이 생김 → 빼고, 게임 재질을 양면으로(vrm_post_import.gd)
# 면 방향: 겉 겹은 바깥, 안 겹(안감)은 안쪽을 보게 조각마다 맞춤(원본은 군데군데 뒤집혀 있어 게임에서 회색 얼룩).
# 안 겹은 남김(소매·깃·단 끝에 천 두께가 보이게). KEEP_INNER=0 이면 뺌
KEEP = os.environ.get("KEEP_INNER", "1") == "1"
for o in (shirt, skirt, bow):
    IN = inner_of(o.data); bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    if not KEEP: bmesh.ops.delete(bm, geom=[v for v in bm.verts if IN[v.index]], context="VERTS")
    bm.faces.ensure_lookup_table(); nflip = 0
    for want_in in ((False, True) if KEEP else (False,)):
        fs = [f for f in bm.faces if (IN[f.verts[0].index] if KEEP else False) == want_in]
        if not fs: continue
        bmesh.ops.recalc_face_normals(bm, faces=fs); bm.normal_update()
        fset = set(fs); seen = set()
        for f0 in fs:
            if f0 in seen: continue
            isl = []; st = [f0]; seen.add(f0)
            while st:
                f = st.pop(); isl.append(f)
                for e in f.edges:
                    for g in e.link_faces:
                        if g in fset and g not in seen: seen.add(g); st.append(g)
            sc_ = 0.0
            for f in isl:
                c = f.calc_center_median(); r = Vector((c.x, c.y, 0))
                sc_ += f.normal.dot(r.normalized() if r.length > 1e-6 else r) * f.calc_area()
            if (sc_ < 0) != want_in:
                bmesh.ops.reverse_faces(bm, faces=isl); nflip += 1
    print("  %s 면 방향 맞춤(뒤집은 조각 %d, 안 겹 %s)" % (o.name, nflip, "남김" if KEEP else "뺌"))
    bm.to_mesh(o.data); bm.free()
# 단추는 점이 너무 많음(12 개에 1.7 만 점): 줄임
dm = btn.modifiers.new("dec", "DECIMATE"); dm.ratio = float(os.environ.get("BTN_RATIO", "0.12"))
bpy.context.view_layer.objects.active = btn
with bpy.context.temp_override(object=btn): bpy.ops.object.modifier_move_to_index(modifier="dec", index=0); bpy.ops.object.modifier_apply(modifier="dec")

# ── 7. 사진(팔 내린 자세로 확인) ──
if SHOT:
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 700; sc.render.resolution_y = 1000
    body.hide_render = True
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.0
    for ang in (0, 45, 90, 180):
        a = math.radians(ang); cam.location = (-3 * math.sin(a), -3 * math.cos(a), 1.05); cam.rotation_euler = (math.radians(90), 0, -a)
        sc.render.filepath = SHOT + "_%d.png" % ang; bpy.ops.render.render(write_still=True)

# ── 8. 내보내기(T 자세로 되돌려서) ──
for pb in arm.pose.bones: pb.rotation_quaternion = Quaternion()
bpy.context.view_layer.update()
def export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs + [arm]: o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_skins=True, export_animations=False,
                              export_morph=False, export_apply=False, export_yup=True)
    print("→", path)
body.hide_set(True)
export([shirt, bow, btn], OUT_SHIRT); export([skirt], OUT_SKIRT)
