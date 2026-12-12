"""1-D 계단밭(段々畑) 만드는 틀. 땅(격자 높이)과 밭 자리(마스크)를 받아 등고선 따라 휜 단을 깎아 돌려줌.
- 단 턱 선 = 부드럽게 한 자연 땅의 등고선 → 휜 모양이 저절로 나옴(직선 단 금지).
- 턱 높이 dz: 밭마다 하나, 평균 기울기로 정함(단 폭이 4 m 쯤 되게), 0.6~1.5 m 로 자름.
- 턱 모양: 풀 비탈(폭 = dz × 0.7) 또는 막돌(폭 0.25 m, 거의 수직). 밭마다 하나, 밭 이름 해시로.
- 밭 끝 3 m 는 자연 땅으로 녹임(칼같은 끝 0).
놓을 자리는 집·길이 다 놓인 뒤 남은 땅(land.py 의 맨 마지막 층). 이 파일은 틀만.
시범: python3 fields.py /tmp/fields  (바탕 = LAND_DUMP_BASE 땅, 남서쪽 비탈 한 곳)"""
import sys, os, json, hashlib
import numpy as np
from scipy import ndimage

def terraces(H, mask, S=0.5, name="F", stone=None, sigma=2.0, edge=3.0):
    """H: 지금 땅(자연), mask: 밭 자리. 돌려줌 (새 H, 칸 이름(0 그대로 1 단 윗면 2 턱), 정보)."""
    Hs = ndimage.gaussian_filter(H, sigma / S)
    gy, gx = np.gradient(Hs, S); g = np.hypot(gx, gy)
    gm = float(np.median(g[mask])) if mask.any() else 0.2
    dz = float(np.clip(round(4.0 * gm / 0.1) * 0.1, 0.6, 1.5))                      # 단 폭 ≈ 4 m
    h = int(hashlib.md5(name.encode()).hexdigest(), 16)
    if stone is None: stone = (h % 3 == 0)                                         # 셋 중 하나는 막돌 턱
    rw = 0.25 if stone else dz * 0.7                                               # 턱 가로 폭 m
    off = (h % 97) / 97 * dz                                                       # 단 높이 기준을 밭마다 조금씩 어긋나게
    f = (Hs - off) / dz; lvl = np.floor(f); fr = f - lvl                           # fr: 단 안에서 0(아래 턱 밑) → 1(위 턱 밑)
    # 턱 띠: 위 턱 바로 아래 가로 rw 만큼(기울기 g 로 fr 폭 환산)
    rf = np.clip(rw * g / dz, 0.04, 0.6)
    t = np.clip((fr - (1 - rf)) / rf, 0, 1); t = t * t * (3 - 2 * t)
    Ht = off + (lvl + t) * dz
    # 밭 끝 녹임: 마스크 안쪽 거리 0 → edge m 사이 섞음
    din = ndimage.distance_transform_edt(mask) * S
    wgt = np.clip(din / edge, 0, 1); wgt = wgt * wgt * (3 - 2 * wgt)
    Hn = H * (1 - wgt) + Ht * wgt
    lab = np.zeros(H.shape, np.int8)
    lab[mask & (wgt > 0.5)] = 1; lab[mask & (wgt > 0.5) & (t > 0.02) & (t < 0.98)] = 2
    # 검사: 턱 선(t=0.5 선) 높이와 자연 등고선(부드럽게 안 한 H) 차, 단 폭, 턱 높이
    rim = mask & (wgt > 0.9) & (np.abs(t - 0.5) < 0.2)
    rim_dev = np.abs(Hs[rim] - H[rim]) if rim.any() else np.zeros(1)
    tread = dz / np.maximum(g[mask & (wgt > 0.9)], 1e-3)
    info = dict(name=name, dz=dz, 턱="막돌" if stone else "풀 비탈", 턱_폭=round(rw, 2),
                단_폭_m={"10%": round(float(np.percentile(tread, 10)), 1), "50%": round(float(np.percentile(tread, 50)), 1), "90%": round(float(np.percentile(tread, 90)), 1)},
                턱선_자연등고선_차_m_90=round(float(np.percentile(rim_dev, 90)), 2),
                단수=int(lvl[mask & (wgt > 0.9)].max() - lvl[mask & (wgt > 0.9)].min() + 1) if (mask & (wgt > 0.9)).any() else 0,
                끝_최대_턱_늘어남_m=round(float((np.abs(np.diff(Hn, axis=0)) - np.abs(np.diff(H, axis=0)))[mask[1:] & ~mask[:-1] | mask[:-1] & ~mask[1:]].max() if mask.any() else 0), 2))
    return Hn, lab, info

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/fields"; os.makedirs(out, exist_ok=True)
    B = np.load("/tmp/shelf_base.npz"); S = float(B["S"]); x0, y0 = float(B["x0"]), float(B["y0"])
    H = B["H"].astype(float); lab0 = B["lab"]
    X, Y = np.meshgrid(x0 + np.arange(H.shape[1]) * S, y0 + np.arange(H.shape[0]) * S)
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plan10"))
    from matplotlib.path import Path
    D = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../docs/design/v10/world_v10.json")))
    inb = Path(D["boundary"]).contains_points(np.stack([X.ravel(), Y.ravel()], 1)).reshape(H.shape)
    # 시범 밭 둘: 남서쪽 비탈을 둥근 모양 둘로(크기 다르게)
    def blob(cx, cy, rx, ry, k):
        a = np.arctan2(Y - cy, X - cx); r = 1 + 0.18 * np.sin(3 * a + k) + 0.1 * np.cos(5 * a - k)
        return ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 < r ** 2
    infos = []; Hn = H.copy(); LAB = np.zeros(H.shape, np.int8)
    for nm, (cx, cy, rx, ry, k) in {"F_v1": (168, 130.5, 11, 5.0, 0.3), "F_v2": (176, 152, 8, 6.0, 1.7)}.items():
        m = blob(cx, cy, rx, ry, k) & inb & (lab0 == 0)
        Hn_, lab_, info = terraces(Hn, m, S, nm); Hn = Hn_; LAB[lab_ > 0] = lab_[lab_ > 0]; infos.append(info)
    print(json.dumps(infos, ensure_ascii=False, indent=1))
    json.dump(infos, open(f"{out}/check.json", "w"), ensure_ascii=False, indent=1)
    # render3d 용(view3d 꼴): 상자 x70~115, y196~236
    bx = (150, 195, 115, 165)
    ix = (X[0] >= bx[0]) & (X[0] <= bx[1]); iy = (Y[:, 0] >= bx[2]) & (Y[:, 0] <= bx[3])
    K = np.zeros(H.shape, np.int8); K[LAB == 1] = 12; K[LAB == 2] = 13; K[(lab0 != 0) & (LAB == 0)] = 3
    np.savez_compressed(f"{out}/view3d.npz", H=Hn[np.ix_(iy, ix)].astype(np.float32), Hn=H[np.ix_(iy, ix)].astype(np.float32), K=K[np.ix_(iy, ix)], x0=X[0][ix][0], y0=Y[:, 0][iy][0], S=S)
    json.dump(dict(solids=[], doors=[]), open(f"{out}/view3d.json", "w"))
    # 위에서 본 지도(등고선 + 턱 선)
    import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
    from matplotlib import font_manager as _fm
    _f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game10/ui/fonts/PretendardJP-Regular.otf")
    if os.path.exists(_f): _fm.fontManager.addfont(_f); plt.rcParams["font.family"] = _fm.FontProperties(fname=_f).get_name()
    fig, ax = plt.subplots(1, 2, figsize=(16, 8))
    for a_, HH, tt in ((ax[0], H, "자연 땅"), (ax[1], Hn, "계단밭 깎은 뒤")):
        sub = HH[np.ix_(iy, ix)]; ext = (bx[0], bx[1], bx[3], bx[2])
        a_.imshow(sub, extent=(X[0][ix][0], X[0][ix][-1], Y[:, 0][iy][-1], Y[:, 0][iy][0]), cmap="terrain")
        a_.contour(X[0][ix], Y[:, 0][iy], sub, levels=np.arange(np.floor(sub.min()), sub.max(), 0.5), colors="k", linewidths=.4)
        if HH is Hn:
            rs = (LAB == 2)[np.ix_(iy, ix)]
            a_.contourf(X[0][ix], Y[:, 0][iy], rs.astype(float), levels=[0.5, 1.5], colors=["#c0392b"], alpha=.55)
        a_.set_title(tt, fontsize=14); a_.set_aspect("equal"); a_.set_ylim(bx[3], bx[2])
    fig.tight_layout(); fig.savefig(f"{out}/map.png", dpi=90); print("ok", out)
