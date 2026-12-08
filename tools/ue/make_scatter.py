"""world_v10.json → 풀·잡초·고사리·관목·이끼 바위 흩뿌릴 자리(scatter.json). 결정적(같은 입력 → 같은 출력).

    python3 tools/ue/make_scatter.py [world.json] [출력 폴더]
    → ue/Asagiri/Import/scatter.json  →  python3 tools/ue/uemcp.py py tools/ue/live/scatter.py

자리 규칙(플레이 범위 boundary 안만 — 범위 밖은 배경 그림으로 대신):
  길가    : 바깥 길(골목·비공식·지름길·참도·계단) 양옆 가장자리 → 길가 잡초·풀 덤불
  집 둘레 : 지은 집(play) 벽 밑 0.25~0.5 m → 잡초·풀, 뒤쪽은 고사리·담쟁이
  담 밑   : 석축·블록담·판담 양쪽 → 고사리·담쟁이·잡초, 가끔 이끼 바위
  마당    : yard 칸 → 관목(빌베리)·풀·고사리, 드물게 마른 관목·바위
  둑·비탈 : riverbank·rail_slope·sando_green → 풀 무더기, 고사리, 바위
길 위(반폭 + 0.1 m 안)·건물 안에는 안 놓음. 높이는 에디터에서 땅으로 선을 쏴서 정함(scatter.py).
"""
import sys, os, json, math, zlib, random
import numpy as np

H = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(H))
WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
D = json.load(open(WJ))
rng = random.Random(1209)

OUTDOOR = {"lane", "informal", "shortcut", "sando", "stair", "plaza", "through"}
BND = np.asarray(D["boundary"], float)


def in_poly(p, P):
    x, y = p; c = False; n = len(P)
    for i in range(n):
        x1, y1 = P[i]; x2, y2 = P[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1: c = not c
    return c


def seg_dist(p, a, b):
    ab = b - a; t = np.clip(np.dot(p - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1)
    return float(np.hypot(*(p - (a + t * ab))))


def bnd_dist(p):
    return min(seg_dist(p, BND[i], BND[(i + 1) % len(BND)]) for i in range(len(BND)))


# 길 선분(걷는 곳은 비움) — 격자로 찾기 빠르게
SEGS = []
for pa in D["paths"]:
    P = np.asarray(pa["pts"], float)[:, :2]; hw = float(pa.get("w") or 1.5) / 2
    for i in range(len(P) - 1): SEGS.append((P[i], P[i + 1], hw))
CELL = 8.0
GRID = {}
for k, (a, b, hw) in enumerate(SEGS):
    lo = np.minimum(a, b) - hw - 1; hi = np.maximum(a, b) + hw + 1
    for gx in range(int(lo[0] // CELL), int(hi[0] // CELL) + 1):
        for gy in range(int(lo[1] // CELL), int(hi[1] // CELL) + 1):
            GRID.setdefault((gx, gy), []).append(k)

BLD = [np.asarray(b["poly"], float) for b in D["buildings"]]
BGRID = {}
for k, P in enumerate(BLD):
    lo, hi = P.min(0) - 1, P.max(0) + 1
    for gx in range(int(lo[0] // CELL), int(hi[0] // CELL) + 1):
        for gy in range(int(lo[1] // CELL), int(hi[1] // CELL) + 1):
            BGRID.setdefault((gx, gy), []).append(k)


def on_path(p, pad=0.1):
    for k in GRID.get((int(p[0] // CELL), int(p[1] // CELL)), ()):
        a, b, hw = SEGS[k]
        if seg_dist(p, a, b) < hw + pad: return True
    return False


def in_bld(p, pad=0.15):
    for k in BGRID.get((int(p[0] // CELL), int(p[1] // CELL)), ()):
        P = BLD[k]
        if in_poly(p, P): return True
        if min(seg_dist(p, P[i], P[(i + 1) % len(P)]) for i in range(len(P))) < pad: return True
    return False


def inside(p):
    return in_poly(p, BND)


OUTL = []
def put(kit, p, z, why, scale=(0.8, 1.25)):
    p = np.asarray(p, float)
    if not inside(p) or on_path(p) or in_bld(p): return
    OUTL.append([kit, round(float(p[0]), 2), round(float(p[1]), 2), round(float(z), 2),
                 round(rng.uniform(0, 360), 1), round(rng.uniform(*scale), 2), rng.randrange(1000), why])


def pick(table):
    r = rng.random() * sum(w for _, w in table)
    for k, w in table:
        r -= w
        if r <= 0: return k
    return table[-1][0]


def along(P, step):
    """폴리선 위 일정 간격 점과 진행 방향."""
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]; L = float(np.hypot(*(b - a)))
        if L < 1e-6: continue
        u = (b - a) / L; n = int(L // step) + 1
        for j in range(n):
            yield a + u * (j + rng.uniform(0.0, 0.9)) * step * min(1.0, L / step), u


# 1. 길가
EDGE = [("weeds_curb", 5), ("weeds", 3), ("grass_clump", 3), ("grass_tundra", 1)]
for pa in D["paths"]:
    if pa["kind"] not in OUTDOOR: continue
    P = np.asarray(pa["pts"], float); hw = float(pa.get("w") or 1.5) / 2
    for q, u in along(P[:, :2], 1.1):
        z = float(P[np.argmin(np.hypot(*(P[:, :2] - q).T)), 2])
        nrm = np.array([-u[1], u[0]])
        for s in (-1, 1):
            if rng.random() < 0.5: put(pick(EDGE), q + s * nrm * (hw + rng.uniform(0.12, 0.45)), z, "edge", (0.7, 1.15))

# 2. 집 둘레
for b in D["buildings"]:
    if not b["play"]: continue
    P = np.asarray(b["poly"], float); c = P.mean(0); z = float(b["z0"])
    for i in range(len(P)):
        a, e = P[i], P[(i + 1) % len(P)]
        L = float(np.hypot(*(e - a)))
        if L < 0.5: continue
        u = (e - a) / L; nrm = np.array([-u[1], u[0]])
        if np.dot(nrm, (a + e) / 2 - c) < 0: nrm = -nrm
        for k in range(int(L // 0.9)):
            if rng.random() < 0.45:
                q = a + u * (k + rng.uniform(0.2, 0.8)) * 0.9 + nrm * rng.uniform(0.22, 0.5)
                put(pick([("weeds", 4), ("weeds_curb", 3), ("grass_clump", 2), ("fern", 2), ("ivy", 1)]), q, z, "house", (0.7, 1.1))

# 3. 담 밑
for w in D["walls"]:
    P = np.asarray(w["pts"], float); z = float(P[:, 2].mean())
    tbl = [("fern", 4), ("ivy", 3), ("weeds", 2), ("grass_clump", 1)] if w["kind"] == "ishigaki" else \
          [("weeds_curb", 3), ("weeds", 2), ("fern", 2), ("ivy", 2)]
    for q, u in along(P[:, :2], 0.9):
        nrm = np.array([-u[1], u[0]])
        for s in (-1, 1):
            if rng.random() < 0.55: put(pick(tbl), q + s * nrm * rng.uniform(0.3, 0.6), z, "wall")
        if rng.random() < 0.04: put("boulder", q + rng.choice((-1, 1)) * nrm * 0.9, z, "wall", (0.5, 0.9))

# 4. 채움 땅
FILL = {
    "yard": ([("bilberry", 4), ("grass_clump", 3), ("fern", 2), ("weeds", 2), ("shrub_dead", 0.6), ("boulder", 0.25)], 0.55),
    "riverbank": ([("grass_tundra", 4), ("grass_clump", 3), ("weeds", 2), ("boulder", 0.4)], 0.8),
    "rail_slope": ([("grass_tundra", 4), ("grass_clump", 3), ("weeds_curb", 2), ("shrub_dead", 0.5)], 0.7),
    "sando_green": ([("fern", 4), ("bilberry", 3), ("ivy", 2), ("boulder", 0.6)], 0.9),
    "terrace": ([("weeds", 3), ("grass_clump", 2), ("fern", 1)], 0.25),
}
for f in D["fills"]:
    if f["kind"] not in FILL: continue
    tbl, dens = FILL[f["kind"]]
    x0, y0, x1, y1 = f["rect"]; area = (x1 - x0) * (y1 - y0)
    n = int(area * dens / 1.6) + (1 if rng.random() < (area * dens / 1.6) % 1 else 0)
    for _ in range(n):
        k = pick(tbl)
        put(k, (rng.uniform(x0, x1), rng.uniform(y0, y1)), f["z"], f["kind"], (0.5, 0.9) if k == "boulder" else (0.8, 1.3))

OUTL.sort(key=lambda r: (r[0], r[1], r[2]))
os.makedirs(OUT, exist_ok=True)
json.dump({"rows": "kit, x, y, z_hint, yaw, scale, var, why", "items": OUTL}, open(os.path.join(OUT, "scatter.json"), "w"))
from collections import Counter
print("scatter", len(OUTL), dict(Counter(r[0] for r in OUTL)), dict(Counter(r[7] for r in OUTL)))
