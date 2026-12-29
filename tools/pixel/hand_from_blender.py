"""블렌더 재단이 내놓은 사람 몸(Human Base Meshes v1.4.1, CC0)의 여자 왼손을 떼어 statue_hand.npz 로 남긴다. 한 번만 돌리면 된다.
받는 곳: https://download.blender.org/demo/asset-bundles/human-base-meshes/  돌리는 법: (bpy 4.5 가 든 파이썬) hand_from_blender.py 묶음.blend
손가락 마디는 원본에 칠해진 면 묶음(face set)으로 나누고, 뼈 자리는 묶음 사이 둘레의 한가운데로 잡는다."""
import sys
from pathlib import Path
import bpy
import numpy as np

SETS = {"Index": (76, 77, 78, 79), "Middle": (72, 73, 74, 75), "Ring": (68, 69, 70, 71), "Little": (64, 65, 66, 67), "Thumb": (80, 81, 82, 83)}      # 뿌리, 가운데, 끝, 손톱 끝
A = lambda *v: np.array(v, dtype=float); unit = lambda v: v / np.linalg.norm(v)

bpy.ops.wm.open_mainfile(filepath=sys.argv[-1]); o = bpy.data.objects["GEO-body_female_realistic"]; bpy.context.scene.collection.objects.link(o) if o.name not in bpy.context.view_layer.objects else None
o.hide_viewport = False; o.hide_set(False)
for m in o.modifiers: m.show_viewport = m.type == "MULTIRES"; m.levels = 2
d = o.data; base = A(*[v.co[:] for v in d.vertices]); mark = np.array([q.value for q in d.attributes[".sculpt_face_set"].data]); polys = [list(p.vertices) for p in d.polygons]; spot = A(*[base[p].mean(0) for p in polys])
at = {s: {v for p, k in zip(polys, mark) if k == s for v in p} for s in {k for c in SETS.values() for k in c} | {9, 12}}; ring = lambda a, b: base[list(at[a] & at[b])].mean(0)
e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.empty(len(e.vertices) * 3); e.vertices.foreach_get("co", P); P = P.reshape(-1, 3); e.calc_loop_triangles(); F = np.empty(len(e.loop_triangles) * 3, int); e.loop_triangles.foreach_get("vertices", F); F = F.reshape(-1, 3)
print("손목 둘레", len(at[9] & at[12]))
# 모형 자리: 손목이 원점, 손가락이 -Z, 손등이 +Y, 엄지가 +X
wrist = ring(9, 12); go = unit(ring(72, 9) - wrist); across = ring(76, 9) - ring(64, 9); across = unit(across - go * (across @ go)); up = np.cross(-go, across); T = np.stack([across, up, -go], 1)
print("돌림", np.linalg.det(T)); local = lambda q: (np.asarray(q) - wrist) @ T
bone = {"Hand": A(0, 0, 0), "LowerArm": A(0, 0, .22)}; long = {"Index": .041, "Middle": .045, "Ring": .041, "Little": .033}; tip = {}
keep = (P[:, 0] > .2) & (local(P)[:, 2] < .20); keep = keep[F].all(1); F = F[keep]; use = np.unique(F); new = np.zeros(len(P), int); new[use] = np.arange(len(use)); F = new[F]; Q = local(P[use])
near = np.concatenate([np.argmin(((q[:, None] - spot[None]) ** 2).sum(2), 1) for q in np.array_split(P[use], 40)]); owner = mark[near]
for f, (a, b, c, n) in SETS.items():
    p1, p2 = local(ring(a, b)), local(ring(b, c)); root = local(ring(a, 9)); mine = Q[np.isin(owner, (c, n))]; ahead = unit(p2 - p1); far = mine[np.argsort((mine - p2) @ ahead)[-12:]].mean(0); tip[f] = far
    if f == "Thumb": bone["ThumbMetacarpal"] = p1 + unit(A(.012, -.004, -.016) - p1) * .043; bone["ThumbProximal"], bone["ThumbDistal"] = p1, p2
    else:
        k = p1 + unit(root - p1) * long[f]; s = Q[(np.abs(Q[:, 0] - k[0]) < .005) & (np.abs(Q[:, 2] - k[2]) < .004)]; k[1] = (s[:, 1].min() + s[:, 1].max() * 2) / 3; bone[f + "Proximal"], bone[f + "Intermediate"], bone[f + "Distal"] = k, p1, p2
# 무게: 마디 안에서는 하나, 마디가 만나는 데서만 섞는다
step = lambda v, a, b: (lambda u: u * u * (3 - 2 * u))(np.clip((v - a) / (b - a), 0, 1)); W = {k: np.zeros(len(Q)) for k in bone}
W["LowerArm"] = step(Q[:, 2], -.02, .04); rest = 1 - W["LowerArm"]
for f, s in SETS.items():
    c = ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"] if f == "Thumb" else [f + e for e in ("Proximal", "Intermediate", "Distal")]; q = [bone[k] for k in c] + [tip[f]]; mine = np.isin(owner, s)
    along = lambda j: (Q - q[j]) @ unit(unit(q[j + 1] - q[j]) + (unit(q[j] - q[j - 1]) if j else 0))
    if f == "Thumb": u = np.clip(((Q - q[0]) @ (q[1] - q[0])) / ((q[1] - q[0]) @ (q[1] - q[0])), 0, 1); off = np.linalg.norm(Q - q[0] - u[:, None] * (q[1] - q[0]), axis=1); on = np.where(mine, 1., step(along(0), -.004, .022) * (1 - step(off, .013, .026)) * (owner == 9))
    else: off = np.linalg.norm(np.cross(Q - q[0], unit(q[1] - q[0])), axis=1); on = np.where(mine, 1., step(along(0), -.008, .016) * (1 - step(off, .009, .015)) * (owner == 9))
    on = np.minimum(on, rest); b1 = step(along(1), -.006, .006); b2 = step(along(2), -.0045, .0045); W[c[0]] = on * (1 - b1); W[c[1]] = on * b1 * (1 - b2); W[c[2]] = on * b1 * b2; rest = rest - on
W["Hand"] = rest; names = list(bone); w = np.stack([W[k] for k in names], 1); assert abs(w.sum(1) - 1).max() < 1e-9
print(len(Q), "점", len(F), "면", {k: v.round(3).tolist() for k, v in bone.items()})
np.savez_compressed(Path(__file__).with_name("statue_hand.npz"), at=Q.astype(np.float32), faces=F.astype(np.uint16), names=names, weight=np.round(w * 255).astype(np.uint8), bone=np.stack([bone[k] for k in names]), tip=np.stack([tip[f] for f in SETS]))
