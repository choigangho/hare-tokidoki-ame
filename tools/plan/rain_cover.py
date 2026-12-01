"""비 피하는 길 재기 (v9y~): 덮개(아케이드·보도 덮개·처마·윗층 돌출·골목 위 방·데크·고가 상판) 아래를 지나는 비율.
사용: python3 rain_cover.py <plan 폴더> <버전>
- 사람은 길 폭 안에서 옆으로 비켜 걸을 수 있다고 보고, 통학로 점에서 반경 R 안에 덮인 칸이 있으면 '덮임'.
- 출력: 통학로별 덮인 비율·가장 긴 맨몸 구간, 길 종류별 덮인 비율 → rain_<ver>.txt
"""
import json, sys, os
import numpy as np
from matplotlib.path import Path

out_dir, ver = sys.argv[1], sys.argv[2]
D = json.load(open(os.path.join(out_dir, f"plan_{ver}.json")))
RT = json.load(open(os.path.join(out_dir, f"routes_{ver}.json")))
X0, Z0, RES = -160.0, -200.0, 0.5
T = np.load(os.path.join(out_dir, f"terrain_{ver}.npz")); NZ, NX = T["H"].shape
GX, GZ = np.meshgrid(X0 + (np.arange(NX) + 0.5) * RES, Z0 + (np.arange(NZ) + 0.5) * RES)
PTS = np.c_[GX.ravel(), GZ.ravel()]
COV = np.zeros(NZ * NX, bool); SRC = {}

def add(poly, tag):
    P = np.asarray(poly, float); lo, hi = P.min(0) - 1, P.max(0) + 1
    sel = np.where((PTS[:, 0] >= lo[0]) & (PTS[:, 0] <= hi[0]) & (PTS[:, 1] >= lo[1]) & (PTS[:, 1] <= hi[1]))[0]
    if len(sel) == 0: return
    m = Path(P).contains_points(PTS[sel]); COV[sel[m]] = True
    SRC[tag] = SRC.get(tag, 0) + int(m.sum())

for c in D.get("covers", []):
    if c["k"] != "post": add(c["p"], c["k"])
for L in D.get("layers", []):
    if L["k"] in ("over", "deck"): add(L["p"], L["k"])
hw = D.get("highway")
if hw:   # 상판 띠(폭 w). 높아서 비스듬한 비는 들이치지만 '거의 젖지 않음'으로 셈
    P = np.array(hw["pts"]); w = hw["w"] / 2
    for a, b in zip(P[:-1], P[1:]):
        t = (b - a) / (np.linalg.norm(b - a) + 1e-9); n = np.array([-t[1], t[0]])
        add([a + n * w, b + n * w, b - n * w, a - n * w], "highway")
COV = COV.reshape(NZ, NX)

def covered_at(x, z, R=1.5):
    i0, i1 = int((x - R - X0) / RES), int((x + R - X0) / RES) + 1
    j0, j1 = int((z - R - Z0) / RES), int((z + R - Z0) / RES) + 1
    if i1 < 0 or j1 < 0 or i0 >= NX or j0 >= NZ: return False
    return bool(COV[max(j0, 0):j1, max(i0, 0):i1].any())

def along(pts, step=1.0):
    P = np.asarray(pts, float)[:, [0, -1]] if np.asarray(pts).shape[1] == 3 else np.asarray(pts, float)
    out = []
    for a, b in zip(P[:-1], P[1:]):
        n = max(1, int(np.linalg.norm(b - a) / step))
        out += [a + (b - a) * k / n for k in range(n)]
    return np.array(out)

lines = [f"비 피하는 길 {ver}", "덮개 면적(m²): " + ", ".join(f"{k} {v * RES * RES:.0f}" for k, v in sorted(SRC.items())), "",
         "통학로 | 길이 | 덮인 비율 | 가장 긴 맨몸 구간"]
for r in RT:
    S = along(r["pts"]); c = np.array([covered_at(x, z) for x, z in S])
    run = best = 0
    for v in c:
        run = 0 if v else run + 1; best = max(best, run)
    lines.append(f"{r['id']}. {r['key']} | {r['len']} m | {c.mean():.0%} | {best} m")
lines += ["", "길 종류 | 길이 | 덮인 비율"]
agg = {}
for rd in D["roads"]:
    if rd["kind"] in ("fence", "levee"): continue
    S = along(rd["pts"]); c = [covered_at(x, z, rd["w"] / 2 + 0.3) for x, z in S]
    a = agg.setdefault(rd["kind"], [0, 0]); a[0] += len(c); a[1] += sum(c)
for k, (n, m) in sorted(agg.items(), key=lambda kv: -kv[1][0]):
    lines.append(f"{k} | {n} m | {m / max(n, 1):.0%}")
open(os.path.join(out_dir, f"rain_{ver}.txt"), "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
