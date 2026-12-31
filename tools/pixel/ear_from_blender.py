"""블렌더 재단이 내놓은 사람 몸(Human Base Meshes v1.4.1, CC0)의 여자 왼쪽 귀를 떼어 statue_ear.npz 로 남긴다. 한 번만 돌리면 된다.
받는 곳과 돌리는 법은 hand_from_blender.py 와 같다. 자리는 귀 한가운데가 원점, 앞이 +X, 위가 +Y, 바깥이 -Z(왼쪽)다."""
import sys
from pathlib import Path
import bpy
import numpy as np

EAR = 4      # 원본에 칠해진 면 묶음(face set)
bpy.ops.wm.open_mainfile(filepath=sys.argv[-1]); o = bpy.data.objects["GEO-body_female_realistic"]; bpy.context.scene.collection.objects.link(o) if o.name not in bpy.context.view_layer.objects else None
o.hide_viewport = False; o.hide_set(False)
for m in o.modifiers: m.show_viewport = m.type == "MULTIRES"; m.levels = 2
d = o.data; base = np.array([v.co[:] for v in d.vertices]); mark = np.array([q.value for q in d.attributes[".sculpt_face_set"].data]); spot = np.array([base[list(p.vertices)].mean(0) for p in d.polygons]); ear = spot[mark == EAR]
e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.empty(len(e.vertices) * 3); e.vertices.foreach_get("co", P); P = P.reshape(-1, 3); e.calc_loop_triangles(); F = np.empty(len(e.loop_triangles) * 3, int); e.loop_triangles.foreach_get("vertices", F); F = F.reshape(-1, 3)
box = ((P > ear.min(0) - .015) & (P < ear.max(0) + .015)).all(1); near = np.full(len(P), -1); near[box] = mark[np.argmin(((P[box][:, None] - spot[None]) ** 2).sum(2), 1)]
F = F[(near == EAR)[F].all(1)]; use = np.unique(F); new = np.zeros(len(P), int); new[use] = np.arange(len(use)); q = P[use] - (ear.min(0) + ear.max(0)) / 2
at = np.stack([-q[:, 1], q[:, 2], -q[:, 0]], 1); print(len(at), "점", len(F), "면", at.min(0).round(4), at.max(0).round(4))
np.savez_compressed(Path(__file__).with_name("statue_ear.npz"), at=at.astype(np.float32), faces=new[F].astype(np.uint16))
