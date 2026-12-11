"""1-A 검사: 고정점·등고선 골목 자리·물 빠짐·접힘·비탈 분포. python3 check.py [그림폴더]"""
import sys, os, json, math, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "plan10"))
import geo, grade, natural
from matplotlib.path import Path
ROOT = os.path.join(HERE, "..", "..")
D = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
B = np.asarray(D["boundary"], float)
t = time.time()
L = natural.build(grade._bbox(D["boundary"]))
H0 = geo.ground_np(L.GX, L.GY)
ins = Path(B).contains_points(np.stack([L.GX.ravel(), L.GY.ravel()], 1)).reshape(L.H.shape)
res = {"sec": round(time.time() - t, 1)}

def bil(H, x, y):
    fx = (x - L.x0) / natural.S; fy = (y - L.y0) / natural.S; i = int(fx); j = int(fy); u = fx - i; v = fy - j
    return float(H[j, i] * (1 - u) * (1 - v) + H[j, i + 1] * u * (1 - v) + H[j + 1, i] * (1 - u) * v + H[j + 1, i + 1] * u * v)

# 1. 고정점
anch = {"도리이": geo.TORII, "신사 경내": geo.SHRINE_C, "학교 창 아래": geo.EYE, "역": (240, 110), "굴 입구": geo.TUNNEL,
        "선로 x150": (150, geo.RAIL_Y(150)), "선로 x250": (250, geo.RAIL_Y(250)), "광장": (220, 95)}
res["anchors"] = {k: round(bil(L.H, *p) - bil(H0, *p), 2) for k, p in anch.items()}
# 2. 등고선 골목: 플레이 구간에서 새 땅의 같은 높이 등고선이 옛 자리에서 몇 m 밀렸나
import zone as Z
lanes = {}
for lid in ("L26", "L22", "L17", "L12", "L6", "LC", "K", "S6L"):
    l = Z.LN[lid]; z = l["z"]; a, b = l["play"]; north = l["north"]; sh = []
    for x in np.arange(a, b, 2.0):
        y0 = Z.lane_y(lid, x)
        ys = y0 + np.arange(-8, 8.01, 0.25)
        zz = np.array([bil(L.H, x, y) for y in ys])
        k = np.where(np.diff(np.sign(zz - z)) != 0)[0]
        dy = min((abs(ys[i] - y0) for i in k), default=8.0)
        if min(float(np.min(np.hypot(r["pts"][:, 0] - x, r["pts"][:, 1] - y0))) for r in L.rills) < 4.0: continue   # 물길 건너는 자리(다리·暗渠)는 빼고
        sh.append(dy)
    sh = np.array(sh); lanes[lid] = dict(p95=round(float(np.percentile(sh, 95)), 2), max=round(float(sh.max()), 2), over2m=f"{(sh > 2).mean() * 100:.0f}%")
res["lane_shift_m"] = lanes
# 3. 물: 메운 양(고인 곳)
res["pit_fill_max_m"] = round(float(L.filled[ins].max()), 2)
res["pit_fill_cells_over_5cm"] = int(((L.filled > 0.05) & ins).sum())
# 4. 접힘: 곡률(라플라시안) 99.5% (물길 띠 밖)
def lap(H):
    return (np.roll(H, 1, 0) + np.roll(H, -1, 0) + np.roll(H, 1, 1) + np.roll(H, -1, 1) - 4 * H) / natural.S ** 2
def slope(H):
    gy, gx = np.gradient(H, natural.S); return np.degrees(np.arctan(np.hypot(gx, gy)))
H1s = natural.ground_smooth(L.GX, L.GY)
inn = ins.copy(); inn[[0, -1], :] = False; inn[:, [0, -1]] = False
res["crease_p995_old"] = round(float(np.percentile(np.abs(lap(H0))[inn], 99.5)), 3)
res["crease_p995_new"] = round(float(np.percentile(np.abs(lap(H1s))[inn], 99.5)), 3)
s0, s1 = slope(H0), slope(L.H)
res["slope_old"] = {f"<{a}": round(float((s0[ins] < a).mean() * 100), 1) for a in (5, 15, 30, 45)}
res["slope_new"] = {f"<{a}": round(float((s1[ins] < a).mean() * 100), 1) for a in (5, 15, 30, 45)}
res["slope_new_max"] = round(float(s1[ins].max()), 1)
res["rills"] = [(r["name"], round(float(r["L"][-1]))) for r in L.rills]
print(json.dumps(res, ensure_ascii=False, indent=1))
np.savez_compressed("/tmp/land_new.npz", H=L.H, H0=H0, ins=ins, x0=L.x0, y0=L.y0)
json.dump(res, open("/tmp/land_check.json", "w"), ensure_ascii=False)
