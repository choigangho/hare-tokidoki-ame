"""여름 교복 셔츠를 제대로: VRoid 몸에 붙은 얇은 셔츠(ShirtCloth)를 떼어 여유·두께·주름·덧단·가슴 주머니·단추를 만든 뒤
셔츠만 glb 로 내보냄(뼈 무게 그대로). tools/chars/put_shirt.py 가 VRM 의 옛 셔츠 자리에 끼움.

    Blender -b --python tools/chars/blender/shirt_hq.py -- <교복 입힌.vrm(make_uniform_m.py NOVEST=1 결과)> <셔츠.glb> [사진 앞이름]

블렌더 좌표: z 위, 앞 = -y, 인물 왼쪽 = +x. 길이 m. 몸 높이는 목 뼈 높이로 맞춰 다른 몸에도 씀.
사용자 요청 2026-12-12: "상의를 진짜 퀄리티 좋게". 얼굴이 애니풍이라 주름은 과하지 않게(FOLD 배수).
"""
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
SHOT = argv[2] if len(argv) > 2 else ""
FOLD = float(os.environ.get("FOLD", "1.0"))                       # 천 흉내(SIM) 위에 얹는 잔주름 배수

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

def bone_z(name):
    b = arm.data.bones.get(name)
    return (arm.matrix_world @ b.head_local).z if b else None
Z_NECK = bone_z("J_Bip_C_Neck"); Z_CHEST = bone_z("J_Bip_C_UpperChest"); Z_HIP = bone_z("J_Bip_C_Hips")
SHIRT_MAT = os.environ.get("SHIRT_MAT", "ShirtCloth"); BELT_MAT = os.environ.get("BELT_MAT", "SlacksCloth")   # 시오리: Tops / Bottoms(치마)
_sl = [i for i, m in enumerate(body.data.materials) if m and BELT_MAT in m.name]
_sv = {v for poly in body.data.polygons if poly.material_index in _sl for v in poly.vertices}
Z_BELT = max((body.matrix_world @ body.data.vertices[v].co).z for v in _sv) if _sv else Z_HIP + 0.04
TUCK = float(os.environ.get("TUCK", "1"))                         # 1 = 바지 안에 넣음(일본 교칙 シャツイン, 사용자 2026-12-12)
X_ARM = abs((arm.matrix_world @ arm.data.bones["J_Bip_L_UpperArm"].head_local).x)
print("뼈 높이 목 %.3f 가슴 %.3f 엉덩이 %.3f, 어깨 %.3f, 바지 허리 %.3f" % (Z_NECK, Z_CHEST, Z_HIP, X_ARM, Z_BELT))

# ── 1. 셔츠 떼기 ──
bpy.context.view_layer.objects.active = body; body.select_set(True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT")
for i, m in enumerate(body.data.materials):
    if m and SHIRT_MAT in m.name:
        body.active_material_index = i; bpy.ops.object.material_slot_select()
bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
shirt = next(o for o in bpy.data.objects if o.type == "MESH" and o is not body)
shirt.name = "Shirt"
# 몸(살)은 셔츠가 뚫고 나오는지 볼 때만 씀
bpy.ops.object.select_all(action="DESELECT")
me = shirt.data
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = True
# 쓰지 않는 재질 칸 정리: ShirtCloth 하나만
mats = [m for m in me.materials if m and SHIRT_MAT in m.name]
me.materials.clear(); me.materials.append(mats[0])
for p in me.polygons: p.material_index = 0

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def verts_np(m):
    a = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def set_verts(m, a): m.vertices.foreach_set("co", a.reshape(-1)); m.update()
def normals_np(m):
    a = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get("normal", a); return a.reshape(-1, 3)

# ── 2. 여유: 몸에서 띄움(가슴 아래로 갈수록 헐렁, 밑단은 퍼짐) ──
P = verts_np(me); N = normals_np(me)
x, y, z = P[:, 0], P[:, 1], P[:, 2]
sleeve = smooth(X_ARM * 0.95, X_ARM * 1.25, np.abs(x))           # 0 몸통 → 1 소매
neck = smooth(Z_NECK - 0.05, Z_NECK - 0.01, z) * (1 - sleeve)
ease = 0.004 + 0.016 * smooth(Z_CHEST, Z_HIP - 0.02, z)          # 가슴 4 mm → 밑단 2 cm
ease = ease * (1 - sleeve) + sleeve * (0.006 + 0.010 * smooth(X_ARM * 1.3, X_ARM * 1.9, np.abs(x)))   # 소매 끝으로 넓게
ease *= (1 - 0.8 * neck)                                           # 깃은 목에 붙은 그대로
if TUCK > 0:   # 넣은 셔츠는 허리띠 쪽으로 갈수록 천이 당겨져 여유가 줄어듦(남는 천이 둥근 테로 말리지 않게)
    ease *= 1 - 0.65 * smooth(Z_BELT + 0.07, Z_BELT + 0.01, z) * (1 - sleeve)
Nf = N.copy(); Nf[:, 2] *= 0.35                                    # 아래·위로 밀지 않고 옆으로
Nf /= np.linalg.norm(Nf, axis=1, keepdims=True) + 1e-9
P2 = P + Nf * ease[:, None]
# 밑단: 아래로 갈수록 엉덩이 바깥으로 조금 더 퍼짐(바지 위로 내려온 여름 셔츠)
hem = smooth(Z_HIP + 0.06, Z_HIP - 0.06, z) * (1 - sleeve) * (1 - TUCK)
r = np.sqrt(x ** 2 + (y - y[(1 - sleeve) > 0.5].mean()) ** 2) + 1e-9
P2[:, 0] += x / r * 0.010 * hem; P2[:, 1] += (y - y[(1 - sleeve) > 0.5].mean()) / r * 0.010 * hem
# 바지 안에 넣기: 허리띠 아래는 몸에 붙여 바지 속으로, 허리띠 위 5~6 cm 는 부풀어 살짝 처짐(블라우징)
if TUCK > 0:
    inside = smooth(Z_BELT + 0.006, Z_BELT - 0.004, z) * (1 - sleeve)
    blouse = np.exp(-((z - (Z_BELT + 0.028)) / 0.022) ** 2) * (1 - sleeve) * (1 - inside)
    # 실제 넣은 셔츠: 앞은 거의 납작, 옆구리·등은 더 부풂(앉고 숙일 때 여유분이 뒤로 몰림). 둘레를 따라 고르지 않게
    _cy = y[(1 - sleeve) > 0.5].mean(); _th = np.arctan2(x, -(y - _cy))
    amt = 0.25 + 0.55 * np.abs(np.sin(_th)) + 0.45 * smooth(1.6, 3.0, np.abs(_th))
    amt *= 1.0 + 0.35 * np.sin(_th * 3 + 0.8) * np.sin(_th * 5 + 2.1)
    blouse *= amt
    Pin = P - Nf * float(os.environ.get("TUCK_IN", "0.010"))      # VRoid 셔츠는 바지 밖 층이라 1 cm 안으로(바지가 덮음). 치마는 살에 붙어 있어 조금만(살 밑으로 들어가 살이 보이던 것)
    P2 = P2 * (1 - TUCK * inside[:, None]) + Pin * (TUCK * inside[:, None])
    P2 += Nf * (0.0045 * TUCK * blouse)[:, None]
    P2[:, 2] -= 0.002 * TUCK * blouse
    # 허리띠 위 끝(넣는 자리)은 바지 허리선에 맞춰 조여 줌
    band = np.exp(-((z - Z_BELT) / 0.005) ** 2) * (1 - sleeve)
    P2 = P2 * (1 - band[:, None]) + Pin * band[:, None]
set_verts(me, P2)
if TUCK > 0:                                                         # 바지 속 2 cm 아래는 지움(걸을 때 뚫고 나오지 않게)
    bm = bmesh.new(); bm.from_mesh(me)
    cut = [v for v in bm.verts if v.co.z < Z_BELT - float(os.environ.get("TUCK_CUT", "0.025"))]   # 치마는 게임에서 허리선이 더 내려와 보여 길게(시오리 0.09)
    bmesh.ops.delete(bm, geom=cut, context="VERTS"); bm.to_mesh(me); bm.free()

# ── 3. 잘게 나누기(부드럽게 2 단계). 뼈 무게·UV 는 같이 나뉨 ──
mod = shirt.modifiers.new("sub", "SUBSURF"); mod.levels = 2; mod.render_levels = 2; mod.quality = 3
mod.uv_smooth = "PRESERVE_BOUNDARIES"
bpy.context.view_layer.objects.active = shirt; shirt.select_set(True)
# 뼈 변형(Armature 수정자)이 먼저 있으면 위로 올림
for m_ in list(shirt.modifiers):
    if m_.type == "ARMATURE": bpy.ops.object.modifier_move_to_index(modifier=m_.name, index=len(shirt.modifiers) - 1)
bpy.ops.object.modifier_apply(modifier="sub")
me = shirt.data
print("셔츠 잘게 나눔:", len(me.vertices), "점")

# ── 3b. 천 흉내(SIM=1, 기본): 블렌더 천 시뮬레이션으로 중력에 처지게. 깃·허리 넣는 띠는 고정, 몸은 부딪힘 ──
# 게임 옷 만드는 흔한 방식(천 시뮬레이션으로 큰 주름 → 잔주름·바느질은 그림)을 블렌더 안에서 흉내 냄
SIM = int(os.environ.get("SIM", "1"))
if SIM:
    P = verts_np(me); x, y, z = P[:, 0], P[:, 1], P[:, 2]
    sl = smooth(X_ARM * 0.95, X_ARM * 1.25, np.abs(x))
    pin = np.maximum.reduce([smooth(Z_NECK - 0.07, Z_NECK - 0.04, z) * (1 - sl),     # 깃·목둘레
                     smooth(Z_BELT + 0.012, Z_BELT + 0.002, z) * (1 - sl),           # 바지에 넣은 띠
                     smooth(X_ARM * 0.9, X_ARM * 1.15, np.abs(x))])                  # 소매(T 자세라 매달면 무너짐: 게임에선 팔을 내림)
    BUST = float(os.environ.get("BUST", "0"))                       # 여자 몸: 가슴 위는 살짝 고정(천이 가슴 끝에 걸려 매듭처럼 뭉치던 것)
    if BUST > 0:
        _cy0 = y[(1 - sl) > 0.5].mean()
        pin = np.maximum(pin, BUST * smooth(Z_CHEST - 0.07, Z_CHEST - 0.02, z) * (1 - sl))
    # 몸에 남은 옛 단추(ShirtButton)가 천을 걸어 당기지 않게 지움(몸은 그늘 굽기·부딪힘에만 씀)
    bpy.context.view_layer.objects.active = body; bpy.ops.object.select_all(action="DESELECT"); body.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT")
    for i, m in enumerate(body.data.materials):
        if m and ("ShirtButton" in m.name or "HAIR" in m.name.upper()): body.active_material_index = i; bpy.ops.object.material_slot_select()   # 뒷머리도(천이 걸림)
    bpy.ops.mesh.delete(type="FACE"); bpy.ops.object.mode_set(mode="OBJECT"); body.select_set(False)
    g = shirt.vertex_groups.new(name="pin")
    for i, w in enumerate(pin):
        if w > 0.001: g.add([i], float(w), "REPLACE")
    col = body.modifiers.new("col", "COLLISION"); body.collision.thickness_outer = 0.003; body.collision.cloth_friction = 8
    cl = shirt.modifiers.new("cloth", "CLOTH"); cs = cl.settings
    cs.quality = 8; cs.mass = 0.12; cs.air_damping = 2.0
    cs.tension_stiffness = 12; cs.compression_stiffness = 12; cs.shear_stiffness = 6; cs.bending_stiffness = float(os.environ.get("BEND", "0.25"))
    cs.vertex_group_mass = "pin"; cs.pin_stiffness = 2.0
    cs.shrink_min = float(os.environ.get("SHRINK", "0.0"))
    cl.collision_settings.use_self_collision = False; cl.collision_settings.distance_min = 0.003
    NF = int(os.environ.get("SIMF", "40"))
    sc_ = bpy.context.scene; sc_.frame_start = 1; sc_.frame_end = NF
    cl.point_cache.frame_start = 1; cl.point_cache.frame_end = NF
    for f in range(1, NF + 1): sc_.frame_set(f)
    bpy.context.view_layer.objects.active = shirt
    bpy.ops.object.modifier_apply(modifier="cloth")
    body.modifiers.remove(col)
    sc_.frame_set(1)
    me = shirt.data
    print("천 흉내 끝:", NF, "장")

# ── 3c. 넣은 자리 뼈 무게: 허리띠 아래위 4 cm 는 바지·치마처럼 엉덩이 뼈를 따라가게(허리를 펴거나 숙여도 셔츠가 들려 살이 보이지 않게)
if TUCK > 0:
    hg = shirt.vertex_groups.get("J_Bip_C_Hips") or shirt.vertex_groups.new(name="J_Bip_C_Hips")
    gname = {g.index: g.name for g in shirt.vertex_groups}
    for v in me.vertices:
        t = float(smooth(Z_BELT + 0.045, Z_BELT - 0.005, v.co.z))
        if t <= 0: continue
        for g in list(v.groups):
            if g.group != hg.index: shirt.vertex_groups[gname[g.group]].add([v.index], g.weight * (1 - t), "REPLACE")
        cur = next((g.weight for g in v.groups if g.group == hg.index), 0.0)
        hg.add([v.index], cur * (1 - t) + t, "REPLACE")

# ── 4. 주름: 모양으로(몸통 아래 늘어진 세로 주름, 옆구리 가로 주름, 소매 밑 주름, 등 요크 솔기) ──
P = verts_np(me); me.update(); N = normals_np(me)
x, y, z = P[:, 0], P[:, 1], P[:, 2]
sleeve = smooth(X_ARM * 0.95, X_ARM * 1.25, np.abs(x)); torso = 1 - sleeve
cy = y[torso > 0.5].mean()
th = np.arctan2(x, -(y - cy))                                      # 앞 가운데 0, 옆 ±π/2, 등 π
rng = np.random.default_rng(7)
def noise1(t, k, seed):
    r_ = np.random.default_rng(seed).normal(0, 1, k)
    return sum(r_[i] * np.sin(t * (i + 1) + r_[(i + 3) % k]) for i in range(k)) / k
d = np.zeros(len(P))
# (가) 가슴 아래부터 밑단까지 세로로 늘어지는 주름: 둘레 8~11 줄, 아래로 깊어짐
drape = smooth(Z_CHEST - 0.02, Z_HIP - 0.04, z) * torso
if TUCK > 0: drape = smooth(Z_CHEST - 0.02, Z_BELT + 0.03, z) * smooth(Z_BELT - 0.002, Z_BELT + 0.015, z) * torso * 1.15   # 넣은 셔츠: 허리띠 위로 모이는 세로 주름
d += 0.0042 * drape * (np.sin(th * 9 + 1.3 * noise1(th, 5, 1) + (z * 8)) * 0.6 + np.sin(th * 5.0 + 0.7) * 0.4)
# (가') 바지에 넣은 자리: 허리띠가 천을 조여 생기는 짧은 세로 잔주름(둘레 ~26 줄, 깊이·간격 제각각, 위로 4 cm 안에 사라짐)
#      + 앞 옆에서 가운데 아래로 비스듬히 당겨지는 큰 주름 2~3 줄(바지를 올려 입으면 생김)
if TUCK > 0:
    up = z - Z_BELT
    pinch = smooth(-0.004, 0.002, up) * np.exp(-np.clip(up, 0, None) / 0.018) * torso
    ph = th * 26 + 2.2 * noise1(th * 2, 6, 11)
    depth = 0.6 + 0.4 * np.sin(th * 7 + 1.0) * np.sin(th * 3 + 0.3)
    d += 0.0034 * pinch * depth * np.sign(np.sin(ph)) * np.abs(np.sin(ph)) ** 0.6
    for c_, sg_ in ((0.55, 1), (-0.55, -1), (1.05, 1), (-1.05, -1)):   # 앞 양옆에서 배꼽 쪽 아래로
        u_ = (th - c_) - sg_ * (up / 0.12) * 0.35
        diag = np.exp(-(u_ / 0.07) ** 2) * smooth(0.0, 0.015, up) * smooth(0.13, 0.05, up) * torso
        d -= 0.0028 * diag
# (나) 옆구리·허리 가로 주름(팔 내린 자세에서 접히는 자리)
side = np.exp(-((np.abs(th) - math.pi / 2) / 0.45) ** 2) * torso * smooth(Z_CHEST + 0.02, Z_CHEST - 0.08, z) * smooth(Z_HIP - 0.08, Z_HIP + 0.02, z)
d += 0.0030 * side * np.sin(z * 95 + 2 * noise1(th * 3, 4, 2))
# (다) 소매: 겨드랑이 쪽(아래쪽) 비스듬한 주름, 소매 끝 가까이는 둥근 둘레 주름
sx = np.abs(x)
under = smooth(0.0, -0.6, (z - (Z_CHEST + 0.06)) / 0.08) * sleeve
d += 0.0035 * under * np.sin((sx * 70) + (y - cy) * 50 + 1.5 * noise1(sx * 40, 4, 3))
cuff = smooth(X_ARM * 1.55, X_ARM * 1.85, sx) * sleeve
d += 0.0015 * cuff * np.sin(np.arctan2(z - Z_CHEST, y - cy) * 7)
# (라) 등 요크 솔기(어깨뼈 위 가로선): 살짝 들어감
back = smooth(0.4, 0.8, (y - cy) / (np.abs(x) + 0.05 + np.abs(y - cy)))
d -= 0.0012 * back * torso * np.exp(-((z - (Z_NECK - 0.10)) / 0.004) ** 2)
# (마) 앞 덧단: 가운데 앞 세로띠 1.5 mm 도드라짐, 양 끝 접힘선
front = smooth(-0.2, -0.6, (y - cy)) * torso
plk = np.exp(-(np.abs(x) / 0.016) ** 8) * front * smooth(Z_NECK - 0.03, Z_NECK - 0.07, z)
d += 0.0015 * plk
d *= FOLD
P2 = P + N * d[:, None]
set_verts(me, P2)

# 튀어나간 점 바로잡기(법선이 0 에 가까운 꼭짓점이 멀리 밀리던 것): 이웃 평균에서 1.2 cm 넘게 떨어지면 평균으로
bm = bmesh.new(); bm.from_mesh(me)
for _ in range(3):
    fix = 0
    for v in bm.verts:
        if not v.link_edges: continue
        avg = sum((e.other_vert(v).co for e in v.link_edges), Vector()) / len(v.link_edges)
        if (v.co - avg).length > 0.012: v.co = avg; fix += 1
print("튀어나간 점 고침", fix)
bm.to_mesh(me); bm.free()

# ── 5. 두께: 천 두께 2 mm(밑단·소매 끝 단면이 보이게) ──
sol = shirt.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 0.0022; sol.offset = -1.0; sol.use_rim = True; sol.use_even_offset = False   # 고른 두께(even)는 뾰족한 점에서 가시가 튀어나와 끔
bpy.ops.object.modifier_apply(modifier="thick")
me = shirt.data

# ── 6. 가슴 주머니(인물 왼쪽 가슴, 앞) + 단추 ──
bvh = BVHTree.FromObject(shirt, bpy.context.evaluated_depsgraph_get())
def hit(px, pz):
    loc, nor, idx, dist = bvh.ray_cast(Vector((px, cy - 0.5, pz)), Vector((0, 1, 0)))
    if nor is not None and nor.y > 0: nor = -nor                    # 바깥(앞) 쪽으로
    return loc, nor, idx

def weights_at(face_idx):
    """맞은 면의 첫 꼭짓점 뼈 무게를 그대로."""
    v = me.vertices[me.polygons[face_idx].vertices[0]]
    return [(shirt.vertex_groups[g.group].name, g.weight) for g in v.groups]

extra = bpy.data.meshes.new("ShirtExtra"); eo = bpy.data.objects.new("ShirtExtra", extra)
bpy.context.scene.collection.objects.link(eo)
_uvd = me.uv_layers.active.data
def suv(fi):
    li = me.polygons[fi].loop_indices
    return tuple(sum((_uvd[k].uv for k in li), Vector((0, 0))) / len(li))
ebm = bmesh.new(); uvl = ebm.loops.layers.uv.new(me.uv_layers.active.name if me.uv_layers else "UVMap")   # 셔츠와 같은 이름이어야 합칠 때 이어짐
ew = []                                                             # 꼭짓점마다 무게
# 주머니: 8 x 9.5 cm(세키네 기준), 아래 모서리는 조금 깎음. 천 위 1.2 mm, 두께 1.5 mm
K = (Z_NECK - Z_HIP) / 0.44                                       # 몸 크기(세키네 = 1)
pw, ph = 0.098 * K, 0.118 * K                                   # 보통 셔츠 주머니(가로 10 · 세로 12 cm 쯤, 세로가 김)
pcx = 0.074 * K; ptop = Z_CHEST + 0.065 * K
grid = []
NU, NV = 24, 28
for j in range(NV + 1):
    row = []
    for i in range(NU + 1):
        u, v = i / NU, j / NV
        cb = max(0.0, (v - 0.84) / 0.16)                           # 아래 16 %: 양 모서리를 비스듬히 깎음
        uu = 0.5 + (u - 0.5) * (1 - 0.30 * cb)
        px = pcx - pw / 2 + uu * pw; pz = ptop - v * ph
        cut = 0.015 * max(0.0, (v - 0.85) / 0.15) * (1 if u < 0.15 or u > 0.85 else 0)
        loc, nor, idx = hit(px, pz)
        if loc is None: row.append(None); continue
        vv = ebm.verts.new(loc + nor * 0.0015); row.append((vv, u, v, idx, loc.copy())); ew.append(weights_at(idx))
    grid.append(row)
for j in range(NV):
    for i in range(NU):
        q = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
        if any(c is None for c in q): continue
        f = ebm.faces.new([c[0] for c in q])
        for l, c in zip(f.loops, q): l[uvl].uv = suv(c[3])   # 바로 밑 셔츠 천과 같은 그림 자리(색이 이어지게)
# 옆벽 없음: 천에 바짝 붙인 한 겹(사용자 2026-12-12 "테두리 없애고 붙여")
ebm.normal_update()
POCKET = int(os.environ.get("POCKET", "0"))                         # 주머니: 사용자 2026-12-12 "그냥 주머니 빼" → 기본 없음
if not POCKET:
    bmesh.ops.delete(ebm, geom=list(ebm.verts), context="VERTS"); ew.clear()
for f in ebm.faces:                                                  # 주머니 면은 바깥(앞, -y)을 보게(안쪽을 보면 그늘 굽기에서 까맣게 됨)
    if f.normal.y > 0: f.normal_flip()
ebm.normal_update()
# 단추: 덧단 위 5 개 + 주머니 없음. 지름 1 cm, 두께 2 mm, 가운데 오목
buttons = []
for k in range(5):
    bz = Z_NECK - 0.075 * K - k * (Z_NECK - 0.075 * K - (Z_HIP + 0.075 * K)) / 4.0
    loc, nor, idx = hit(0.0, bz)
    if loc is None: continue
    buttons.append((loc, nor, idx))
bmb = bmesh.new()
bw_ = []
for loc, nor, idx in buttons:
    res = bmesh.ops.create_cone(bmb, cap_ends=True, segments=16, radius1=0.0052, radius2=0.0048, depth=0.0018)
    q = nor.to_track_quat("Z", "Y")
    for vtx in res["verts"]:
        vtx.co = q @ vtx.co + loc + nor * 0.0016
        bw_.append(weights_at(idx))
bm_out = bpy.data.meshes.new("ShirtButtonHQ"); bmb.to_mesh(bm_out); bmb.free()
bo = bpy.data.objects.new("ShirtButtonHQ", bm_out); bpy.context.scene.collection.objects.link(bo)
print("주머니 면", len(ebm.faces), "점", len(ebm.verts)); ebm.to_mesh(extra); ebm.free()
# 주머니는 셔츠 재질, 단추는 원래 ShirtButton 재질
extra.materials.append(me.materials[0])
btn_mat = next((m for m in bpy.data.materials if m.name == "ShirtButton"), None) or bpy.data.materials.new("ShirtButton")
bm_out.materials.append(btn_mat)
for p in extra.polygons: p.use_smooth = True
for p in bm_out.polygons: p.use_smooth = True

def give_weights(obj, wl):
    for vi, ws in enumerate(wl):
        for gname, w in ws:
            g = obj.vertex_groups.get(gname) or obj.vertex_groups.new(name=gname)
            g.add([vi], w, "REPLACE")
    obj.parent = arm
    mm = obj.modifiers.new("Armature", "ARMATURE"); mm.object = arm
give_weights(eo, ew)
give_weights(bo, bw_)

# 셔츠 + 주머니 합치기
bpy.ops.object.select_all(action="DESELECT")
eo.select_set(True); shirt.select_set(True); bpy.context.view_layer.objects.active = shirt
bpy.ops.object.join()
print("셔츠 %d 점, 단추 %d 개" % (len(shirt.data.vertices), len(buttons)))

# ── 6b. 그림 굽기(BAKE=<png>): 셔츠만의 새 UV 를 펴고, 원래 셔츠 그림 + 주름 그늘(AO, 몸이 가리는 곳 포함)을 한 장으로 ──
# 게임은 빛 받는 재질이라 모양 주름은 보이지만, 흰 천은 밝은 데서 그늘이 날아감 → 접힌 골·겨드랑이·허리 안쪽을 그림에도 새김
BAKE = os.environ.get("BAKE", ""); TEXSRC = os.environ.get("TEXSRC", "")
if BAKE:
    sc = bpy.context.scene; me = shirt.data
    old = me.uv_layers.active.name
    if not TEXSRC:                                                   # 셔츠 재질 그림을 그대로 씀(VRoid 기본 셔츠)
        _im = next((nd.image for m in me.materials if m and m.use_nodes for nd in m.node_tree.nodes if nd.type == "TEX_IMAGE" and nd.image), None)
        TEXSRC = BAKE + ".src.png"; _im.filepath_raw = TEXSRC; _im.file_format = "PNG"; _im.save()
    nu = me.uv_layers.new(name="Bake"); me.uv_layers.active = nu
    bpy.ops.object.select_all(action="DESELECT"); shirt.select_set(True); bpy.context.view_layer.objects.active = shirt
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    R = int(os.environ.get("BAKE_RES", "2048"))
    ia = bpy.data.images.new("bake_col", R, R); ib = bpy.data.images.new("bake_ao", R, R); ib.colorspace_settings.name = "Non-Color"
    mat = bpy.data.materials.new("BakeMat"); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
    uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = old
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(TEXSRC)
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(uvn.outputs[0], tx.inputs[0]); nt.links.new(tx.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
    tg = nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active = tg
    me.materials.clear(); me.materials.append(mat)
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = int(os.environ.get("BAKE_SPP", "48"))
    sc.world = sc.world or bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.06
    sc.render.bake.margin = 8
    tg.image = ia; bpy.ops.object.bake(type="EMIT", uv_layer="Bake", margin=8)
    tg.image = ib; bpy.ops.object.bake(type="AO", uv_layer="Bake", margin=8)
    # 자리(3D 좌표)도 구워서 바느질 선을 그림에 그림: 덧단 양 끝, 주머니 둘레·입구, 등 요크, 소매 접단, 소매 달림선, 옆 솔기
    ic = bpy.data.images.new("bake_pos", R, R, float_buffer=True); ic.colorspace_settings.name = "Non-Color"
    for nd in list(nt.nodes):
        if nd.type in ("EMISSION",): em2 = nd
    gp = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(gp.outputs["Position"], em2.inputs[0])
    tg.image = ic; bpy.ops.object.bake(type="EMIT", uv_layer="Bake", margin=4)
    A = np.array(ia.pixels[:]).reshape(R, R, 4); B = np.array(ib.pixels[:]).reshape(R, R, 4)[..., 0]
    Q = np.array(ic.pixels[:]).reshape(R, R, 4)[..., :3]
    ao = np.clip(B, 0, 1) ** 0.9
    qx, qy, qz = Q[..., 0], Q[..., 1], Q[..., 2]
    # 주머니 둘레(5 mm 안팎)는 그늘을 약하게: 얇은 천 한 겹이라 진한 테두리가 생기지 않음(사용자 2026-12-12)
    near = POCKET & (np.abs(qx - pcx) < pw / 2 + 0.006) & (qz < ptop + 0.006) & (qz > ptop - ph - 0.006) & (qy < cy)
    k_ = np.where(near, 0.18, 0.50)
    col = A[..., :3] * ((1 - k_) + k_ * ao)[..., None]                # 그늘을 너무 진하게 하면 게임 빛과 겹쳐 더러워 보임
    W = 0.0007                                                         # 선 반폭 0.7 mm
    def line(dist): return np.exp(-(dist / W) ** 2)
    fr = qy < cy; bk = qy > cy
    sh = {s_: (arm.matrix_world @ arm.data.bones["J_Bip_%s_UpperArm" % s_].head_local) for s_ in "LR"}
    el = {s_: (arm.matrix_world @ arm.data.bones["J_Bip_%s_LowerArm" % s_].head_local) for s_ in "LR"}
    st = np.zeros((R, R))
    body_z = (qz < Z_NECK - 0.045) & (qz > Z_BELT - 0.03)
    tors = np.abs(qx) < X_ARM * 0.95
    for xx in (0.0155, -0.0155, 0.0125, -0.0125):                     # 덧단 바느질 두 줄씩
        st = np.maximum(st, line(qx - xx) * (fr & body_z & tors))
    ins = 0.004                                                         # 주머니: 옆·아래 3~4 mm 안쪽, 입구는 1.6 cm 아래 가로
    inx = np.abs(qx - pcx) < pw / 2; inz = (qz < ptop) & (qz > ptop - ph)
    st = np.maximum(st, line(qz - (Z_NECK - 0.10)) * bk * tors)          # 등 요크
    for s_, sg in (("L", 1), ("R", -1)):
        a0 = np.array(sh[s_]); d_ = np.array(el[s_]) - a0; ln = np.linalg.norm(d_); d_ /= ln
        t = (Q - a0) @ d_
        side = (np.sign(qx) == sg) & (np.abs(qx) > X_ARM * 0.95) & (qz > Z_CHEST - 0.06)
        sv = np.array([v.co for v in me.vertices]); sv = sv[np.sign(sv[:, 0]) == sg]
        tend = ((sv - a0) @ d_).max()
        st = np.maximum(st, line(t - (tend - 0.022)) * side)            # 소매 접단(끝에서 2.2 cm)
        st = np.maximum(st, line(t - 0.012) * side * (t > -0.05))       # 소매 달림선(어깨 끝)
    th_ = np.arctan2(qx, -(qy - cy))
    st = np.maximum(st, line((np.abs(th_) - math.pi / 2) * 0.13) * body_z * tors * (qz < Z_CHEST - 0.05))   # 옆 솔기(겨드랑이 아래)
    col = col * (1 - 0.16 * st)[..., None]
    print("바느질 선 그림")
    outi = bpy.data.images.new("shirt_hq", R, R); outi.pixels[:] = np.dstack([col, np.ones((R, R))]).ravel().tolist()
    outi.filepath_raw = BAKE; outi.file_format = "PNG"; outi.save()
    me.uv_layers.remove(me.uv_layers[old])
    print("그림 구움 →", BAKE)

# ── 7. 사진(형태 확인용, 창 없음) ──
if SHOT:
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"   # (굽기 뒤에도 형태만 봄)
    sc.display.shading.light = "STUDIO"; sc.display.shading.show_cavity = True; sc.display.shading.cavity_type = "BOTH"
    sc.render.resolution_x = 900; sc.render.resolution_y = 900
    body.hide_render = False
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 0.62
    zc = (Z_NECK + Z_HIP) / 2
    for ang in (0, 35, 180):
        a = math.radians(ang); cam.location = (-2.5 * math.sin(a), -2.5 * math.cos(a), zc)
        cam.rotation_euler = (math.radians(90), 0, -a)
        sc.render.filepath = SHOT + "_%d.png" % ang; bpy.ops.render.render(write_still=True)

# ── 8. 내보내기: 셔츠·단추·뼈만 ──
bpy.ops.object.select_all(action="DESELECT")
for o in (shirt, bo, arm): o.select_set(True)
bpy.data.objects.remove(body)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_skins=True, export_animations=False,
                          export_morph=False, export_apply=False, export_yup=True)
print("→", OUT)
