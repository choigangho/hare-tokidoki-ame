"""여름 교복 바지를 제대로: VRoid 몸에 붙은 바지(SlacksCloth)를 떼어 앞 주름선·허리띠·허리띠 고리·지퍼 단·옆 주머니·뒷주머니·
밑단 주름·무릎 뒤 주름·밑위 주름·안쪽 접단을 만든 뒤 바지만 glb 로 내보냄(뼈 무게 그대로). tools/chars/put_shirt.py(SHIRT_MAT=SlacksCloth)가 끼움.

    BAKE=<색.png> BAKE_N=<법선.png> TEXSRC=<옛 바지 그림.png> \
    Blender -b --python tools/chars/blender/pants_hq.py -- <몸.vrm> <바지.glb>

게임 옷 흔한 방식: 게임용(잘게 2 단계)과 고해상도(4 단계, 잔 모양까지)를 따로 만들어 고해상도 모양을 법선 그림으로 구움.
큰 주름(밑단 꺾임·무릎 뒤·밑위)은 게임용에도 모양으로, 주름선·솔기·지퍼 단·주머니 입구는 법선 그림으로, 바느질은 색 그림으로.
블렌더 좌표: z 위, 앞 = -y, 인물 왼쪽 = +x. 길이 m. 사용자 요청 2026-12-12 "바지 디테일을 높여줄래?".
"""
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
BAKE = os.environ.get("BAKE", ""); BAKE_N = os.environ.get("BAKE_N", ""); TEXSRC = os.environ.get("TEXSRC", "")
HI = int(os.environ.get("HI", "4"))                                # 고해상도 나누기 단계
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

def bone(name): return np.array(arm.matrix_world @ arm.data.bones[name].head_local)
HIP = bone("J_Bip_C_Hips"); LEG = {s: [bone("J_Bip_%s_%s" % (n, b)) for b in ("Foot", "LowerLeg", "UpperLeg")] for s, n in ((1, "L"), (-1, "R"))}
if LEG[1][2][0] < 0: LEG = {1: LEG[-1], -1: LEG[1]}
YC = HIP[1]

# ── 1. 바지 떼기 ──
bpy.context.view_layer.objects.active = body; body.select_set(True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="DESELECT")
for i, m in enumerate(body.data.materials):
    if m and "SlacksCloth" in m.name:
        body.active_material_index = i; bpy.ops.object.material_slot_select()
bpy.ops.mesh.separate(type="SELECTED"); bpy.ops.object.mode_set(mode="OBJECT")
low = next(o for o in bpy.data.objects if o.type == "MESH" and o is not body); low.name = "Pants"
bpy.ops.object.select_all(action="DESELECT")
me = low.data
mats = [m for m in me.materials if m and "SlacksCloth" in m.name]; me.materials.clear(); me.materials.append(mats[0])
OLDUV = me.uv_layers.active.name

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def g(t, w): return np.exp(-(t / w) ** 2)
def verts_np(m):
    a = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get("co", a); return a.reshape(-1, 3)
def set_verts(m, a): m.vertices.foreach_set("co", a.reshape(-1)); m.update()
def normals_np(m):
    a = np.zeros(len(m.vertices) * 3); m.vertices.foreach_get("normal", a); return a.reshape(-1, 3)

# 이음매(UV 로 갈라진 같은 자리 점) 붙이기 → 나눌 때 틈이 안 생김
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bm.verts.ensure_lookup_table(); bm.normal_update()
# VRoid 옷은 면이 안쪽을 볼 때가 있음 → 겉(몸 바깥)을 보게 뒤집음(주름이 골로 뒤집히지 않게, 접단이 안으로 가게)
_c = np.array([v.co for v in bm.verts]); _n = np.array([v.normal for v in bm.verts])
_rad = _c.copy(); _rad[:, 2] = 0; _rad[:, 1] -= HIP[1]; _rad[:, 0] -= np.sign(_c[:, 0]) * np.where(_c[:, 2] < HIP[2] - 0.08, abs(LEG[1][1][0]), 0)
if (np.sum(_n * _rad, 1) < 0).mean() > 0.5:
    bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.normal_update(); print("면 방향 뒤집음(겉으로)")
# 허리 위 뚜껑(VRoid 바지는 허리 위를 수평 면으로 막아 둠) 지우기: 나누면 허리 위가 안으로 둥글게 말려 들어가 셔츠 넣은 자리가 보였음
_zt = max(v.co.z for v in bm.verts)
cap = [f for f in bm.faces if all(v.co.z > _zt - 0.038 + 0.004 for v in f.verts)]   # 허리띠 자리(위 3.4 cm)의 둥근 지붕째: 허리띠는 4b 에서 곧게 새로 만듦
bmesh.ops.delete(bm, geom=cap, context="FACES_ONLY")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.verts.ensure_lookup_table(); bm.normal_update(); print("허리 뚜껑 면 지움", len(cap))
P0 = np.array([v.co for v in bm.verts]) @ np.array(low.matrix_world)[:3, :3].T + np.array(low.matrix_world)[:3, 3]
Z_TOP, Z_HEM = _zt, P0[:, 2].min()
cr = P0[(np.abs(P0[:, 0]) < 0.012) & (P0[:, 2] < HIP[2]) & (P0[:, 2] > LEG[1][1][2])]
Z_CR = cr[:, 2].min() if len(cr) else HIP[2] - 0.09               # 밑위(가랑이) 높이: 가운데 줄의 가장 낮은 점
H = 0.038                                                            # 허리띠 폭
Z_KNEE = LEG[1][1][2]
print("바지 위 %.3f 밑단 %.3f 밑위 %.3f 무릎 %.3f" % (Z_TOP, Z_HEM, Z_CR, Z_KNEE))

# ── 1b. 여유(EASE 배수, 기본 1): VRoid 바지는 다리에 딱 붙음 → 허벅지 1.1 cm, 무릎~밑단 1.6~1.8 cm 넓혀 일자로 떨어지게.
#        다리 안쪽(가랑이 쪽)은 반만(두 다리가 맞닿지 않게), 엉덩이 위는 조금, 허리띠 자리는 그대로. 사용자 2026-12-12 "너무 꽉끼는데"
EASE = float(os.environ.get("EASE", "1"))
for v in bm.verts:
    x, y, z = v.co; sg = 1 if x >= 0 else -1; L = LEG[sg]; zs = [L[0][2], L[1][2], L[2][2]]
    cx = float(np.interp(z, zs, [L[0][0], L[1][0], L[2][0]])); cy = float(np.interp(z, zs, [L[0][1], L[1][1], L[2][1]]))
    dx, dy = x - cx, y - cy; r = math.hypot(dx, dy)
    if r < 1e-5: continue
    e = float(np.interp(z, [Z_HEM, Z_KNEE - 0.15, Z_KNEE, Z_CR - 0.06, Z_CR, HIP[2], Z_TOP - 0.06], [0.017, 0.018, 0.017, 0.019, 0.015, 0.008, 0.0]))   # 허벅지 위·사타구니 더(사용자 "허벅지 사타구니 쪽")
    th = math.atan2(dx * sg, -dy)
    if z < Z_CR + 0.03: e *= 1 - 0.3 * max(0.0, -math.sin(th))                # 안쪽은 조금 덜
    e *= EASE
    if abs(x) < 0.02 and z > Z_CR - 0.03: v.co.y += math.copysign(e, dy)       # 가운데 솔기는 앞뒤로만(좌우로 찢어지지 않게)
    else: v.co.x += dx / r * e; v.co.y += dy / r * e
# 밑위 내리기: 가랑이 솔기를 1.5 cm 내려 사타구니에 천이 남게(정장 바지는 몸 가랑이보다 낮음)
DROP = 0.015 * EASE
for v in bm.verts:
    x, z = v.co.x, v.co.z
    wx = math.exp(-(x / 0.045) ** 2)
    wz = float(np.interp(z, [Z_CR - 0.14, Z_CR, Z_CR + 0.10], [0.0, 1.0, 0.0]))
    v.co.z -= DROP * wx * wz
bm.normal_update()

# ── 2. 안쪽 접단: 밑단은 안으로 3 cm 접어 올리고, 허리 위 끝은 안으로 1.5 cm(두께가 보이게) ──
dl = bm.verts.layers.deform.verify()
bnd = [e for e in bm.edges if e.is_boundary]
print("열린 가장자리", len(bnd), "높이", sorted({round(v.co.z, 2) for e in bnd for v in e.verts})[:6], "…", sorted({round(v.co.z, 2) for e in bnd for v in e.verts})[-6:])
for zsel, up in ((lambda z: z < Z_HEM + 0.1, 0.030), (lambda z: z > Z_TOP - 0.05, -0.015)):
    es = [e for e in bnd if all(zsel(v.co.z) for v in e.verts)]
    if not es: continue
    nrm = {v: v.normal.copy() for e in es for v in e.verts}
    res = bmesh.ops.extrude_edge_only(bm, edges=es)
    for v in [x for x in res["geom"] if isinstance(x, bmesh.types.BMVert)]:
        src_ = min(nrm, key=lambda q: (q.co - v.co).length)
        v.co = v.co + Vector((0, 0, up)) - nrm[src_] * 0.0028
bm.verts.index_update()
sv = {v.index for v in bm.verts if v.index >= len(P0)}
bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = True
gs = low.vertex_groups.new(name="_strip"); gs.add(sorted(sv), 1.0, "REPLACE")
print("안쪽 접단 점", len(sv))

# ── 3. 모양 함수 ──
def leg_frame(P):
    """다리 가운데를 기준으로 한 각(0 = 앞, + = 바깥, - = 안쪽, ±π = 뒤)과 가운데까지 거리."""
    s = np.where(P[:, 0] >= 0, 1, -1); th = np.zeros(len(P)); rho = np.zeros(len(P))
    for sg in (1, -1):
        m = s == sg; L = LEG[sg]; zs = [L[0][2], L[1][2], L[2][2]]
        cx = np.interp(P[m, 2], zs, [L[0][0], L[1][0], L[2][0]]); cy = np.interp(P[m, 2], zs, [L[0][1], L[1][1], L[2][1]])
        dx, dy = (P[m, 0] - cx) * sg, P[m, 1] - cy
        th[m] = np.arctan2(dx, -dy); rho[m] = np.hypot(dx, dy)
    return th, rho

def coarse(P):
    """게임용에도 넣는 큰 주름(폭 1 cm 넘음)."""
    z = P[:, 2]; th, rho = leg_frame(P); d = np.zeros(len(P))
    front = np.clip(np.cos(th), 0, 1) ** 1.5; back = np.clip(-np.cos(th), 0, 1) ** 2
    legs = 1 - smooth(Z_CR - 0.04, Z_CR, z)
    # 밑단 꺾임: 구두 등에 닿아 앞이 한 번 접힘(하프 브레이크)
    d += (0.0034 * g(z - (Z_HEM + 0.052), 0.014) - 0.0012 * g(z - (Z_HEM + 0.080), 0.009)) * front
    d += 0.0010 * g(z - (Z_HEM + 0.10), 0.012) * np.clip(np.sin(th), 0, 1)                 # 바깥 옆 잔물결
    # 무릎 뒤: 가로 주름 3 줄
    for k, a in ((0, 0.0015), (1, 0.0012), (2, 0.0008)):
        d += a * g(z - (Z_KNEE - 0.025 + 0.03 * k), 0.008) * back * (1 + 0.3 * np.sin(th * 3 + k))
    # 밑위: 가랑이에서 앞 안쪽으로 비스듬히 퍼지는 주름
    win = smooth(Z_CR - 0.14, Z_CR - 0.07, z) * (1 - smooth(Z_CR - 0.025, Z_CR + 0.005, z)) * g(th + 0.9, 0.55)
    t = (Z_CR - z) * 1.0 - th * rho * 0.75
    d += 0.0014 * np.clip(np.sin(2 * math.pi * t / 0.036), 0, 1) ** 2 * win
    # 엉덩이 아래 뒤 가로로 당기는 잔주름
    d += 0.0008 * g(z - (Z_CR + 0.005), 0.010) * back * g(th + 0.3, 1.2)
    return d * legs + d * (1 - legs) * 0.0

def fine(P):
    """고해상도에만 넣는 잔 모양(법선 그림으로 감)."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; ax = np.abs(x); th, rho = leg_frame(P); d = np.zeros(len(P))
    fr = y < YC; bk = ~fr
    below = 1 - smooth(Z_TOP - H - 0.004, Z_TOP - H, z)                                      # 허리띠 아래
    # 앞·뒤 주름선(다림질 선): 폭 2.5 mm 도드라짐. 앞은 허리띠 아래 12 cm 부터, 뒤는 엉덩이 아래부터
    arc = th * rho
    d += 0.0013 * g(arc, 0.0026) * (1 - smooth(Z_TOP - H - 0.14, Z_TOP - H - 0.06, z)) * below
    arcb = (np.abs(th) - math.pi) * rho
    d += 0.0008 * g(arcb, 0.0024) * (1 - smooth(Z_CR - 0.14, Z_CR - 0.08, z))
    # 옆 솔기·안쪽 솔기: 얕은 골
    d -= 0.0005 * g((th - math.pi / 2) * rho, 0.0012) * below
    d -= 0.0005 * g((th + math.pi / 2) * rho, 0.0012) * (1 - smooth(Z_CR - 0.03, Z_CR, z))
    # 허리띠: 1.1 mm 도드라지고 아래 끝에 골
    band = smooth(Z_TOP - H - 0.0015, Z_TOP - H + 0.0015, z)
    d += 0.0011 * band - 0.0006 * g(z - (Z_TOP - H), 0.0012)
    # 지퍼 단(인물 왼쪽 덮개, J 모양): 0.7 mm 도드라짐, 여밈선은 골
    Z_FB = Z_CR + 0.045; Zc = Z_FB + 0.032
    sdf = np.where(z >= Zc, np.maximum(-x, x - 0.032), np.maximum(-x, np.hypot(x, z - Zc) - 0.032))
    fz = fr & (ax < 0.06) & (z < Z_TOP - H) & (z > Z_FB - 0.01)
    d += 0.0007 * (1 - smooth(-0.001, 0.001, sdf)) * fz
    d -= 0.0009 * g(x - 0.0004, 0.0008) * fz * (z > Z_FB)
    # 옆 주머니(비스듬한 입구): 골 + 몸판 쪽 살짝 도드라짐
    A = np.array([0.078, Z_TOP - H]); B = np.array([0.140, Z_TOP - H - 0.165]); AB = B - A; L2 = AB @ AB
    q = np.stack([ax, z], 1) - A; t = np.clip(q @ AB / L2, 0, 1); dist = np.linalg.norm(q - t[:, None] * AB, axis=1)
    inner = (q[:, 0] * AB[1] - q[:, 1] * AB[0]) > 0                                         # 가운데 쪽
    pk = fr & (z < Z_TOP - H + 0.002) & (q @ AB / L2 > -0.02) & (q @ AB / L2 < 1.02)
    d += (-0.0010 * g(dist, 0.0009) + 0.0006 * (1 - smooth(0.007, 0.013, dist)) * inner) * pk
    # 뒷주머니(가로 입구, 위아래 입술 5 mm)
    xw, hw, zw = 0.072, 0.062, Z_TOP - H - 0.055
    ex = 1 - smooth(hw - 0.004, hw, np.abs(ax - xw))
    d += (0.0008 * (1 - smooth(0.0045, 0.0065, np.abs(z - zw))) - 0.0013 * g(z - zw, 0.0008)) * ex * bk
    # 뒤 가운데 솔기
    d -= 0.0005 * g(x, 0.0012) * bk * (z > Z_CR) * below
    return d

def displace(obj, f):
    m = obj.data; P = verts_np(m); N = normals_np(m)
    gi = obj.vertex_groups["_strip"].index
    w = np.array([next((gg.weight for gg in v.groups if gg.group == gi), 0.0) for v in m.vertices])
    N[w > 0.5] *= -1                                                 # 안쪽 접단은 겉과 같이 움직이게
    set_verts(m, P + N * f(P)[:, None])

def subdiv(obj, lv):
    mod = obj.modifiers.new("sub", "SUBSURF"); mod.levels = lv; mod.render_levels = lv; mod.quality = 3
    mod.uv_smooth = "PRESERVE_BOUNDARIES"
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = obj; obj.select_set(True)
    for m_ in list(obj.modifiers):
        if m_.type == "ARMATURE": bpy.ops.object.modifier_move_to_index(modifier=m_.name, index=len(obj.modifiers) - 1)
    bpy.ops.object.modifier_apply(modifier="sub")

# ── 4. 게임용(2 단계)과 고해상도(HI 단계) ──
bvh_base = BVHTree.FromObject(low, bpy.context.evaluated_depsgraph_get())   # 나누기 전 바지 겉(옛 바지가 셔츠를 덮던 자리): 허리띠를 여기에 붙임
high = low.copy(); high.data = low.data.copy(); high.name = "PantsHigh"; bpy.context.scene.collection.objects.link(high)
for m_ in list(high.modifiers): high.modifiers.remove(m_)
subdiv(low, 2); displace(low, coarse)
subdiv(high, HI); displace(high, lambda P: coarse(P) + fine(P))
print("게임용 %d 점, 고해상도 %d 점" % (len(low.data.vertices), len(high.data.vertices)))

# ── 4b. 허리띠: 따로 만든 고리 모양 띠(폭 3.8 cm, 1.2 mm 도드라짐, 위는 안으로 말림). VRoid 바지 위 끝이 들쭉날쭉해서
#        나누면 셔츠 넣은 자리(그늘진 부분)가 보이던 것을 덮음
from mathutils.kdtree import KDTree
me = low.data
bvh0 = BVHTree.FromObject(low, bpy.context.evaluated_depsgraph_get())
_uvd = me.uv_layers[OLDUV].data
def suv(fi):
    li = me.polygons[fi].loop_indices
    return tuple(sum((_uvd[k].uv for k in li), Vector((0, 0))) / len(li))
LP = verts_np(me); kd = KDTree(len(LP))
for i, p in enumerate(LP): kd.insert(p, i)
kd.balance()
def wts(loc):
    _, vi, _ = kd.find(loc)
    return [(low.vertex_groups[gg.group].name, gg.weight) for gg in me.vertices[vi].groups if low.vertex_groups[gg.group].name != "_strip"]
PROF = [(Z_TOP - H - 0.003, -0.0002), (Z_TOP - H - 0.0006, 0.0010), (Z_TOP - H + 0.0012, 0.0012), (Z_TOP - 0.003, 0.0012),
        (Z_TOP + 0.0006, 0.0009), (Z_TOP + 0.0018, -0.0010), (Z_TOP + 0.0006, -0.0034), (Z_TOP - 0.012, -0.0040)]
NA = 160
bb = bmesh.new(); buv = bb.loops.layers.uv.new(OLDUV); grid = []; bw = []; buvs = []
for k in range(NA):
    ph = 2 * math.pi * k / NA; dr = Vector((math.sin(ph), -math.cos(ph), 0)); col_ = []
    for zz, off in PROF:
        zq = min(zz, Z_TOP - H + 0.002)                              # 허리띠는 곧게(아래 끝 높이의 둘레 그대로 위로)
        loc, nor, _, _ = bvh_base.ray_cast(Vector((0, YC, zq)) + dr * 0.5, -dr)
        if loc is None: loc, nor, _, _ = bvh_base.ray_cast(Vector((0, YC, Z_TOP - 0.015)) + dr * 0.5, -dr)
        _, _, fi, _ = bvh0.ray_cast(Vector((0, YC, Z_TOP - H - 0.004)) + dr * 0.5, -dr)
        n = Vector((nor.x, nor.y, 0)).normalized()
        if n.dot(dr) < 0: n = -n
        v = bb.verts.new(Vector((loc.x, loc.y, zz)) + n * off); col_.append(v); bw.append(wts(loc))
        if len(buvs) <= k: buvs.append(suv(fi))
    grid.append(col_)
for k in range(NA):
    a_, b_ = grid[k], grid[(k + 1) % NA]
    for r in range(len(PROF) - 1):
        F = bb.faces.new((a_[r], b_[r], b_[r + 1], a_[r + 1]))
        for l in F.loops: l[buv].uv = buvs[k]
bm_ = bpy.data.meshes.new("Band"); bb.normal_update(); bb.to_mesh(bm_); bb.free()
bo_ = bpy.data.objects.new("Band", bm_); bpy.context.scene.collection.objects.link(bo_); bm_.materials.append(me.materials[0])
for p in bm_.polygons: p.use_smooth = True
for vi_, ws in enumerate(bw):
    for gname, w in ws:
        gg = bo_.vertex_groups.get(gname) or bo_.vertex_groups.new(name=gname); gg.add([vi_], w, "REPLACE")
bo2 = bo_.copy(); bo2.data = bm_.copy(); bpy.context.scene.collection.objects.link(bo2)
for a_, b_ in ((bo_, low), (bo2, high)):
    bpy.ops.object.select_all(action="DESELECT"); a_.select_set(True); b_.select_set(True); bpy.context.view_layer.objects.active = b_
    bpy.ops.object.join()
print("허리띠 띠 붙임")

# ── 5. 허리띠 고리 7 개(앞 2, 옆 2, 뒤 2, 뒤 가운데 1): 폭 1 cm, 두께 2 mm ──
me = low.data
bvh = BVHTree.FromObject(low, bpy.context.evaluated_depsgraph_get())
_uvd = me.uv_layers[OLDUV].data
def suv(fi):
    li = me.polygons[fi].loop_indices
    return tuple(sum((_uvd[k].uv for k in li), Vector((0, 0))) / len(li))
lb = bmesh.new(); luv = lb.loops.layers.uv.new(OLDUV); lw = []
from mathutils.kdtree import KDTree
LP = verts_np(me); kd = KDTree(len(LP))
for i, p in enumerate(LP): kd.insert(p, i)
kd.balance()
zm = Z_TOP - H / 2
for ph in (0.62, -0.62, 1.62, -1.62, 2.50, -2.50, math.pi):
    dr = Vector((math.sin(ph), -math.cos(ph), 0))
    loc, nor, fi, _ = bvh.ray_cast(Vector((0, YC, zm)) + dr * 0.5, -dr)
    if loc is None: continue
    n = Vector((nor.x, nor.y, 0)).normalized()
    if n.dot(dr) < 0: n = -n
    t = Vector((0, 0, 1)).cross(n).normalized()
    z0, z1 = Z_TOP - H - 0.007, Z_TOP + 0.0026
    vs = []
    for zz, sink in ((z0, 1), (z0 + 0.004, 0), (z1 - 0.003, 0), (z1, 1)):
        for a in (-0.0052, 0.0052):
            for o_ in (0.0011, 0.0033):
                o2 = o_ - 0.0012 * sink if o_ < 0.002 else o_ - 0.0009 * sink
                vs.append(lb.verts.new(Vector((loc.x, loc.y, zz)) + t * a + n * o2))
    # 꼭짓점 번호: [높이 4][좌우 2][안팎 2]
    def V(h, a, o): return vs[h * 4 + a * 2 + o]
    fs = []
    for h in range(3):
        fs += [(V(h, 0, 1), V(h, 1, 1), V(h + 1, 1, 1), V(h + 1, 0, 1)),     # 겉
               (V(h, 1, 0), V(h, 0, 0), V(h + 1, 0, 0), V(h + 1, 1, 0)),     # 안
               (V(h, 0, 0), V(h, 0, 1), V(h + 1, 0, 1), V(h + 1, 0, 0)),     # 옆
               (V(h, 1, 1), V(h, 1, 0), V(h + 1, 1, 0), V(h + 1, 1, 1))]
    fs += [(V(3, 0, 0), V(3, 0, 1), V(3, 1, 1), V(3, 1, 0)), (V(0, 1, 0), V(0, 1, 1), V(0, 0, 1), V(0, 0, 0))]
    uv_ = suv(fi)
    for f_ in fs:
        F = lb.faces.new(f_)
        for l in F.loops: l[luv].uv = uv_
    _, vi, _ = kd.find(loc)
    ws = [(low.vertex_groups[gg.group].name, gg.weight) for gg in me.vertices[vi].groups if low.vertex_groups[gg.group].name != "_strip"]
    lw += [ws] * len(vs)
lm = bpy.data.meshes.new("Loops"); lb.normal_update(); lb.to_mesh(lm); lb.free()
lo = bpy.data.objects.new("Loops", lm); bpy.context.scene.collection.objects.link(lo); lm.materials.append(me.materials[0])
for vi_, ws in enumerate(lw):
    for gname, w in ws:
        gg = lo.vertex_groups.get(gname) or lo.vertex_groups.new(name=gname); gg.add([vi_], w, "REPLACE")
lo2 = lo.copy(); lo2.data = lm.copy(); bpy.context.scene.collection.objects.link(lo2)
for a_, b_ in ((lo, low), (lo2, high)):
    bpy.ops.object.select_all(action="DESELECT"); a_.select_set(True); b_.select_set(True); bpy.context.view_layer.objects.active = b_
    bpy.ops.object.join()
print("허리띠 고리 붙임")

# ── 6. 굽기: 새 UV → 색(옛 그림) · 그늘(AO) · 법선(고해상도 → 게임용) · 자리(바느질 선) ──
me = low.data
if BAKE:
    sc = bpy.context.scene
    nu = me.uv_layers.new(name="Bake"); me.uv_layers.active = nu
    bpy.ops.object.select_all(action="DESELECT"); low.select_set(True); bpy.context.view_layer.objects.active = low
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    R = int(os.environ.get("BAKE_RES", "2048"))
    ia = bpy.data.images.new("bake_col", R, R); ib = bpy.data.images.new("bake_ao", R, R); ib.colorspace_settings.name = "Non-Color"
    inr = bpy.data.images.new("bake_nrm", R, R); inr.colorspace_settings.name = "Non-Color"
    ic = bpy.data.images.new("bake_pos", R, R, float_buffer=True); ic.colorspace_settings.name = "Non-Color"
    mat = bpy.data.materials.new("BakeMat"); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
    uvn = nt.nodes.new("ShaderNodeUVMap"); uvn.uv_map = OLDUV
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(TEXSRC)
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(uvn.outputs[0], tx.inputs[0]); nt.links.new(tx.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
    tg = nt.nodes.new("ShaderNodeTexImage"); nt.nodes.active = tg
    me.materials.clear(); me.materials.append(mat)
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = int(os.environ.get("BAKE_SPP", "48"))
    sc.world = sc.world or bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.05
    high.hide_render = True
    tg.image = ia; bpy.ops.object.bake(type="EMIT", uv_layer="Bake", margin=8)
    tg.image = ib; bpy.ops.object.bake(type="AO", uv_layer="Bake", margin=8)
    gp = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(gp.outputs["Position"], em.inputs[0])
    tg.image = ic; bpy.ops.object.bake(type="EMIT", uv_layer="Bake", margin=4)
    if BAKE_N:
        high.hide_render = False; body.hide_render = True
        bpy.ops.object.select_all(action="DESELECT"); high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
        sc.render.bake.use_selected_to_active = True; sc.render.bake.cage_extrusion = 0.002; sc.render.bake.max_ray_distance = 0.004
        sc.render.bake.normal_space = "TANGENT"; sc.cycles.samples = 4
        tg.image = inr; bpy.ops.object.bake(type="NORMAL", uv_layer="Bake", margin=8, use_selected_to_active=True,
                                            cage_extrusion=0.002, max_ray_distance=0.004, normal_space="TANGENT")
        inr.filepath_raw = BAKE_N; inr.file_format = "PNG"; inr.save(); print("법선 구움 →", BAKE_N)
    A = np.array(ia.pixels[:]).reshape(R, R, 4)[..., :3]; Bo = np.array(ib.pixels[:]).reshape(R, R, 4)[..., 0]
    Q = np.array(ic.pixels[:]).reshape(R, R, 4)[..., :3]; qx, qy, qz = Q[..., 0], Q[..., 1], Q[..., 2]; ax = np.abs(qx)
    col = A * (0.62 + 0.38 * np.clip(Bo, 0, 1) ** 0.9)[..., None]
    W = 0.0008
    def line(dd): return np.exp(-(dd / W) ** 2)
    fr = qy < YC; bk = ~fr; st = np.zeros((R, R))
    st = np.maximum(st, line(qz - (Z_TOP - 0.004)) + line(qz - (Z_TOP - H + 0.003)))       # 허리띠 위아래
    Z_FB = Z_CR + 0.045; Zc = Z_FB + 0.032                                                  # 지퍼 단 J 바느질(반지름 2.8 cm)
    jd = np.where(qz >= Zc, np.abs(qx - 0.028), np.abs(np.hypot(qx, qz - Zc) - 0.028))
    st = np.maximum(st, line(jd) * fr * (qx > -0.001) * (qx < 0.05) * (qz < Z_TOP - H) * (qz > Z_FB - 0.002))
    Aa = np.array([0.078, Z_TOP - H]); Bb = np.array([0.140, Z_TOP - H - 0.165]); AB = Bb - Aa; L2 = AB @ AB
    qq = np.stack([ax, qz], -1) - Aa; t = qq @ AB / L2; dist = np.linalg.norm(qq - np.clip(t, 0, 1)[..., None] * AB, axis=-1)
    inner = (qq[..., 0] * AB[1] - qq[..., 1] * AB[0]) > 0
    st = np.maximum(st, line(dist - 0.007) * inner * fr * (t > 0) * (t < 1) * (qz < Z_TOP - H))   # 옆 주머니 입구 7 mm 안
    xw, hw, zw = 0.072, 0.062, Z_TOP - H - 0.055
    inx = np.abs(ax - xw) < hw
    st = np.maximum(st, (line(qz - zw - 0.0058) + line(qz - zw + 0.0058)) * inx * bk)          # 뒷주머니 입술
    st = np.maximum(st, line(np.abs(ax - xw) - hw) * (np.abs(qz - zw) < 0.006) * bk)         # 양 끝 박음
    st = np.clip(st, 0, 1)
    col = col * (1 - 0.22 * st)[..., None]
    outi = bpy.data.images.new("pants_hq", R, R); outi.pixels[:] = np.dstack([col, np.ones((R, R))]).ravel().tolist()
    outi.filepath_raw = BAKE; outi.file_format = "PNG"; outi.save()
    me.uv_layers.remove(me.uv_layers[OLDUV])
    print("그림 구움 →", BAKE)

# ── 7. 내보내기: 게임용 바지·뼈만 ──
low.vertex_groups.remove(low.vertex_groups["_strip"])
bpy.data.objects.remove(high); bpy.data.objects.remove(body)
bpy.ops.object.select_all(action="DESELECT")
for o in (low, arm): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_skins=True, export_animations=False,
                          export_morph=False, export_apply=False, export_yup=True)
print("→", OUT)
