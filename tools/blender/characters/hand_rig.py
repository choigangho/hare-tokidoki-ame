"""뼈대 있는 손·아래팔(1인칭 공용) — 편 손으로 만들고, 손가락 자세는 뼈로.

블렌더 5.3 에서 돌림(블렌더 안 numpy 로 make_hands.py 의 거리장 손을 씀 → 같은 손톱·마디·피부색).
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/blender/characters/hand_rig.py
  (블렌더 MCP 창에서 돌려도 됨: HARE_ROOT 에 저장소 경로, HARE_NO_EXPORT=1 이면 장면만 만듦)

손 공간(블렌더, m): 손목 가운데 = 원점, 손가락 = +y, 손등 = +z, 오른손 엄지 = -x. glb 로는 +Y 위(Godot: 손가락 -Z, 손등 +Y).
뼈 이름은 Godot SkeletonProfileHumanoid 그대로(RightLowerArm·RightHand·RightIndexProximal …) → VRoid 몸·UAL 애니와 같은 이름.
자세(애니 하나 = 한 자세, 두 프레임 같은 값): open(쫙 편 손)·relaxed(힘 뺀 손)·grip(우산 손잡이)·fist·point.
모델링한 쉬는 모양은 손가락이 아주 조금 굽은 편 손(관절 둘레 살이 잘 접히게).

나옴: game/assets/characters/hands/SM_HandRig_R.glb · SM_HandRig_L.glb (왼손 = 오른손 거울)
"""
import bpy, os, sys, math
import numpy as np
from mathutils import Vector, Quaternion

try:
    ROOT = os.environ.get("HARE_ROOT") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
except NameError:
    ROOT = os.environ["HARE_ROOT"]
sys.path.insert(0, os.path.join(ROOT, "tools", "ui", "camera"))
import importlib
import make_hands as mh
importlib.reload(mh)

OUT = os.path.join(ROOT, "game", "assets", "characters", "hands")
H = 0.0014                      # 거리장 격자(m)
TARGET_TRIS = 26000             # 줄인 뒤 삼각형(한쪽 손 + 아래팔)

# 열여섯 살 여자 손(손 길이 약 17 cm). 마디 길이 = 뿌리(MCP) → 가운데 → 끝 마디 → 손끝
FL = dict(index=(0.042, 0.025, 0.020), middle=(0.046, 0.029, 0.021), ring=(0.043, 0.027, 0.020), little=(0.035, 0.020, 0.018))
FR = mh.FR
TL = (0.040, 0.031, 0.025)      # 엄지: 손허리뼈(CMC→MCP) · 첫마디 · 끝마디
TR = (0.0104, 0.0084, 0.0070, 0.0062)
NAMES = dict(index="Index", middle="Middle", ring="Ring", little="Little")
SEG = ("Proximal", "Intermediate", "Distal")
TSEG = ("Metacarpal", "Proximal", "Distal")

WRIST = np.array([0.0, 0.0, 0.0])
ELBOW = np.array([0.004, -0.255, 0.010])
MCP = dict(index=np.array([-0.025, 0.086, 0.003]), middle=np.array([-0.006, 0.090, 0.006]),
           ring=np.array([0.012, 0.086, 0.004]), little=np.array([0.028, 0.077, -0.001]))
SPREAD = dict(index=6.0, middle=1.0, ring=-4.0, little=-10.0)      # 도, +면 엄지 쪽
REST_CURL = dict(index=(4, 7, 4), middle=(4, 8, 5), ring=(5, 9, 5), little=(6, 10, 6))
CMC = np.array([-0.019, 0.019, -0.010])
THUMB_DIR = np.array([-0.58, 0.78, -0.16])
THUMB_UP = np.array([-0.70, 0.05, 0.71])         # 엄지 손톱 쪽

# 자세: 손가락마다 (뿌리, 가운데, 끝) 굽힘(도, 쉬는 모양 기준 더함), 엄지는 (손허리 굽힘, 손허리 안쪽 돌림, 첫마디, 끝마디)
POSES = {
    "open":    dict(index=(-4, -7, -4), middle=(-4, -8, -5), ring=(-5, -9, -5), little=(-6, -10, -6), spread=1.0, thumb=(-8, -6, -4, -2)),
    "relaxed": dict(index=(10, 16, 8), middle=(13, 20, 10), ring=(16, 24, 12), little=(19, 28, 14), spread=-0.3, thumb=(6, 8, 10, 12)),
    "grip":    dict(index=(58, 72, 34), middle=(62, 76, 36), ring=(64, 78, 38), little=(66, 80, 40), spread=-0.6, thumb=(22, 26, 28, 22)),
    "fist":    dict(index=(84, 98, 62), middle=(86, 100, 64), ring=(88, 100, 64), little=(88, 98, 62), spread=-0.8, thumb=(30, 34, 36, 30)),
    "point":   dict(index=(0, 0, 0), middle=(84, 98, 62), ring=(88, 100, 64), little=(88, 98, 62), spread=-0.5, thumb=(26, 30, 30, 24)),
}


def nrm(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def rot(v, k, deg):
    a = math.radians(deg)
    k = nrm(k)
    return v * math.cos(a) + np.cross(k, v) * math.sin(a) + k * (k @ v) * (1 - math.cos(a))


def fk(base, d, up, lens, curls):
    """뿌리에서 마디마다 손바닥 쪽(-up)으로 굽혀 나감 → 마디 점 넷."""
    pts = [np.asarray(base, float)]
    d = nrm(d); up = nrm(up - (up @ d) * d)
    for L, c in zip(lens, curls):
        k = np.cross(up, d)
        d, up = rot(d, k, c), rot(up, k, c)
        pts.append(pts[-1] + d * L)
    return pts


def build_hand():
    """오른손 거리장 + 뼈 자리. 돌려줌: Hand, 뼈 {이름: (머리, 꼬리, 손등 방향, 부모)}."""
    hd = mh.Hand()
    bones = {"RightLowerArm": (ELBOW, WRIST, np.array([0, 0, 1.0]), None),
             "RightHand": (WRIST, MCP["middle"], np.array([0, 0, 1.0]), "RightLowerArm")}
    back = np.array([0, 0, 1.0])
    for f, m in MCP.items():
        d = rot(np.array([0, 1.0, -0.06]), back, SPREAD[f])
        tip = fk(m, d, back, FL[f], REST_CURL[f])[3]
        pts = hd.finger(m, tip, back, FL[f], FR[f])
        par = "RightHand"
        for i in range(3):
            n = "Right%s%s" % (NAMES[f], SEG[i])
            bones[n] = (pts[i], pts[i + 1], back, par)
            par = n
    # 손가락 사이 물갈퀴(뿌리 마디 1/3 까지 손바닥 쪽 살이 이어짐) — 손가락이 손바닥에서 길게 갈라져 보이지 않게
    prox = {f: (bones["Right%sProximal" % NAMES[f]][0], bones["Right%sProximal" % NAMES[f]][1]) for f in MCP}
    order = ("index", "middle", "ring", "little")
    for a, b in zip(order, order[1:]):
        pa = prox[a][0] + (prox[a][1] - prox[a][0]) * 0.34 - back * 0.0025
        pb = prox[b][0] + (prox[b][1] - prox[b][0]) * 0.34 - back * 0.0025
        hd.cap(pa, pb, 0.0050, 0.0050, k=0.006)
        hd.cap((prox[a][0] + prox[b][0]) / 2 - back * 0.002, (pa + pb) / 2, 0.0075, 0.0055, k=0.008)
    tip = fk(CMC, THUMB_DIR, THUMB_UP, TL, (6, 10, 8))[3]
    pts = hd.finger(CMC, tip, THUMB_UP, TL, TR, k=0.003)
    par = "RightHand"
    for i in range(3):
        n = "RightThumb" + TSEG[i]
        bones[n] = (pts[i], pts[i + 1], THUMB_UP, par)
        par = n
    # 엄지와 검지 사이 살(물갈퀴): 엄지 첫마디 뿌리 쪽 → 검지 뿌리
    t1 = bones["RightThumbProximal"]
    hd.cap(t1[0] + (t1[1] - t1[0]) * 0.15, MCP["index"] + [-0.004, -0.010, -0.003], 0.0085, 0.0085, k=0.010)
    hd.cap(CMC + (t1[0] - CMC) * 0.5 - back * 0.002, MCP["index"] + [0.000, -0.022, -0.005], 0.0085, 0.0085, k=0.012)
    # 손바닥: 손목 → 손가락 뿌리마다 손허리뼈 + 손목 덩어리 + 엄지 두덩(손바닥 쪽으로 낮게 — 손등에서 혹처럼 안 보이게)
    side = np.array([-1.0, 0, 0])
    for i, f in enumerate(("index", "middle", "ring", "little")):
        a = WRIST + side * ((i - 1.5) / 1.5) * 0.024 * 0.55 + back * 0.002
        hd.cap(a, MCP[f], 0.0108, 0.0098, k=0.011)
    hd.cap(WRIST - side * 0.008, WRIST + side * 0.010, 0.017, 0.016, k=0.010)
    th = WRIST + ((MCP["index"] + MCP["middle"]) / 2 - WRIST) * 0.33 + side * 0.017 - back * 0.009
    hd.cap(CMC - back * 0.003, th, 0.0110, 0.0115, k=0.012)
    # 손바닥 살: 새끼 두덩(손목 바깥 → 새끼 뿌리), 손가락 뿌리 밑 굳은살 띠, 손바닥 가운데 살짝
    hd.cap([0.017, 0.012, -0.006], [0.026, 0.066, -0.007], 0.0105, 0.0092, k=0.010)
    hd.cap(MCP["index"] + [0.002, -0.006, -0.007], MCP["little"] + [-0.002, -0.006, -0.006], 0.0082, 0.0078, k=0.010)
    hd.cap([-0.004, 0.030, -0.006], [0.004, 0.060, -0.006], 0.0110, 0.0100, k=0.012)
    # 손목(옆으로 넓은 타원) → 아래팔(팔꿈치 쪽 굵게). 캡슐 둘을 끝까지 이어(겹친 이음매 혹 없이) 옆으로 납작하게
    for sg in (-1.0, 1.0):
        hd.cap(WRIST + [sg * 0.0085, 0.006, 0.0], ELBOW + [sg * 0.012, 0.0, 0.002], 0.0150, 0.0235, k=0.006)
    hd.cap(WRIST + [0, -0.12, -0.003], ELBOW + [0, 0.03, -0.002], 0.0150, 0.0230, k=0.02)    # 팔 안쪽 살(팔꿈치 쪽 불룩)
    return hd, bones


def mesh_from(hd):
    lo, hi = mh.bounds(hd, pad=0.032)
    m = mh.build(hd, lo, hi, H)
    P, T, N = m["P"].astype(np.float64), m["T"].astype(np.int64), m["N"]
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (fn * N[T[:, 0]]).sum() < 0:                       # 겉면이 바깥을 보게(표면 그물 감김 방향)
        T = T[:, ::-1].copy()
    return P, T, m["C"]


def skin_weights(P, bones):
    """뼈 선분까지 거리로 무게. 가장 가까운 뼈와 그 부모·자식만 섞음(옆 손가락으로 안 샘).
    손바닥은 손목→손가락 뿌리 넷을 모두 RightHand 선분으로 봄(손가락 굽힐 때 손바닥이 안 끌려감)."""
    names = list(bones)
    segs = {n: [(bones[n][0], bones[n][1])] for n in names}
    hand = next(n for n in names if n.endswith("Hand"))
    side = -1.0 if hand.startswith("Right") else 1.0
    segs[hand] = [(WRIST * [side * -1, 1, 1], m * [side * -1, 1, 1]) for m in MCP.values()]
    segs[hand] = [(bones[hand][0], bones[n][0]) for n in names if n.endswith("Proximal") and "Thumb" not in n]
    D = np.zeros((len(P), len(names)))
    for j, n in enumerate(names):
        dd = []
        for a, b in segs[n]:
            ab = b - a
            t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
            dd.append(np.linalg.norm(P - (a + t[:, None] * ab), axis=1))
        D[:, j] = np.min(dd, 0)
    near = np.argmin(D, 1)
    fam = np.zeros((len(names), len(names)), bool)
    for j, n in enumerate(names):
        fam[j, j] = True
        p = bones[n][3]
        if p:
            k = names.index(p); fam[j, k] = fam[k, j] = True
    W = 1.0 / (D + 0.0025) ** 6 * fam[near]
    W /= W.sum(1, keepdims=True)
    W[W < 0.02] = 0
    W /= W.sum(1, keepdims=True)
    return names, W


def make_object(name, P, T, C, bones, left=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in P], [], [tuple(t) for t in T])
    me.update()
    ca = me.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
    ca.data.foreach_set("color", np.c_[C, np.ones(len(C))].astype(np.float32).ravel())
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.get("M_HandSkin") or bpy.data.materials.new("M_HandSkin")
    mat.use_nodes = True
    nt = mat.node_tree; bs = nt.nodes["Principled BSDF"]
    if not any(n.type == 'ATTRIBUTE' for n in nt.nodes):
        at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "Color"
        nt.links.new(at.outputs["Color"], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.5
    mat.use_backface_culling = True
    me.materials.append(mat)
    # 줄이기(정점 색 유지) — 무게는 줄인 뒤 다시 잼
    if len(T) > TARGET_TRIS:
        md = ob.modifiers.new("dec", 'DECIMATE'); md.ratio = TARGET_TRIS / len(T)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier="dec")
    # 뼈대
    ad = bpy.data.armatures.new(name + "_Skel")
    arm = bpy.data.objects.new(name.replace("SM_", "SK_"), ad)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for n, (h, t, up, par) in bones.items():
        eb = ad.edit_bones.new(n)
        eb.head, eb.tail = Vector(h), Vector(t)
        eb.align_roll(Vector(up))
    for n, (h, t, up, par) in bones.items():
        if par:
            eb = ad.edit_bones[n]; eb.parent = ad.edit_bones[par]
            eb.use_connect = bool(np.allclose(ad.edit_bones[par].tail, eb.head, atol=1e-6))
    bpy.ops.object.mode_set(mode='OBJECT')
    ob.parent = arm
    Pm = np.array([v.co[:] for v in ob.data.vertices])
    names, W = skin_weights(Pm, bones)
    for j, n in enumerate(names):
        vg = ob.vertex_groups.new(name=n)
        idx = np.nonzero(W[:, j])[0]
        for i in idx:
            vg.add([int(i)], float(W[i, j]), 'REPLACE')
    md = ob.modifiers.new("Armature", 'ARMATURE'); md.object = arm
    return arm, ob


def make_poses(arm):
    """자세마다 액션 하나(1·2 프레임 같은 값). 굽힘 = 뼈 X 축(-), 벌림 = 뼈 Z 축."""
    pre = "Right" if any(b.name.startswith("Right") for b in arm.pose.bones) else "Left"
    sg = 1.0 if pre == "Right" else -1.0
    arm.animation_data_create()
    acts = []
    for pn, p in POSES.items():
        act = bpy.data.actions.new(pn)
        act.use_fake_user = True
        arm.animation_data.action = act
        for pb in arm.pose.bones:
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = (1, 0, 0, 0)
        for f in ("index", "middle", "ring", "little"):
            for i in range(3):
                pb = arm.pose.bones["%s%s%s" % (pre, NAMES[f], SEG[i])]
                q = Quaternion((1, 0, 0), math.radians(-p[f][i]))
                if i == 0:
                    sp = SPREAD[f] * p.get("spread", 0.0) * sg
                    q = Quaternion((0, 0, 1), math.radians(sp)) @ q
                pb.rotation_quaternion = q
        tm, tr, tp, td = p["thumb"]
        arm.pose.bones[pre + "ThumbMetacarpal"].rotation_quaternion = Quaternion((0, 1, 0), math.radians(-tr * sg)) @ Quaternion((1, 0, 0), math.radians(-tm))
        arm.pose.bones[pre + "ThumbProximal"].rotation_quaternion = Quaternion((1, 0, 0), math.radians(-tp))
        arm.pose.bones[pre + "ThumbDistal"].rotation_quaternion = Quaternion((1, 0, 0), math.radians(-td))
        for fr in (1, 2):
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=fr)
        trk = arm.animation_data.nla_tracks.new(); trk.name = pn
        trk.strips.new(pn, 1, act)
        acts.append(act)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
    return acts


def mirror(P, T, bones):
    M = np.array([-1.0, 1, 1])
    P2 = P * M
    T2 = T[:, ::-1].copy()
    b2 = {}
    for n, (h, t, up, par) in bones.items():
        b2[n.replace("Right", "Left", 1)] = (h * M, t * M, up * M, par.replace("Right", "Left", 1) if par else None)
    return P2, T2, b2


def export(arm, ob, path):
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True); ob.select_set(True)
    bpy.context.view_layer.objects.active = arm
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_yup=True,
                              export_animations=True, export_animation_mode='NLA_TRACKS', export_skins=True,
                              export_morph=False, export_apply=False, export_extras=False)
    print("wrote", path)


def main():
    for o in list(bpy.data.objects):
        if o.name.startswith(("SM_HandRig", "SK_HandRig")):
            bpy.data.objects.remove(o, do_unlink=True)
    for a in list(bpy.data.actions):
        if a.name in POSES: bpy.data.actions.remove(a)
    hd, bones = build_hand()
    P, T, C = mesh_from(hd)
    print("hand verts", len(P), "tris", len(T))
    arm_r, ob_r = make_object("SM_HandRig_R", P, T, C, bones)
    make_poses(arm_r)
    P2, T2, b2 = mirror(P, T, bones)
    arm_l, ob_l = make_object("SM_HandRig_L", P2, T2, C, b2)
    make_poses(arm_l)
    arm_l.location.x = -0.12; arm_r.location.x = 0.12
    print("tris R", len(ob_r.data.polygons), "L", len(ob_l.data.polygons))
    if not os.environ.get("HARE_NO_EXPORT"):
        loc = arm_l.location.copy(); arm_l.location = (0, 0, 0)
        loc2 = arm_r.location.copy(); arm_r.location = (0, 0, 0)
        export(arm_r, ob_r, os.path.join(OUT, "SM_HandRig_R.glb"))
        export(arm_l, ob_l, os.path.join(OUT, "SM_HandRig_L.glb"))
        arm_l.location = loc; arm_r.location = loc2


main()
