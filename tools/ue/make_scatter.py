"""world_v10.json → 풀·잡초·고사리·관목·이끼 바위 흩뿌릴 자리(scatter.json). 결정적(같은 입력 → 같은 출력).

    python3 tools/ue/make_scatter.py [world.json] [출력 폴더]
    → ue/Asagiri/Import/scatter.json  →  python3 tools/ue/uemcp.py py tools/ue/live/scatter.py

자리 규칙(플레이 범위 boundary 안만 — 범위 밖은 배경 그림으로 대신):
  길가    : 바깥 길(골목·비공식·지름길·참도·계단) 양옆 가장자리 → 길가 잡초·풀 덤불
  집 둘레 : 지은 집(play) 벽 밑 0.25~0.5 m → 잡초·풀, 뒤쪽은 고사리·담쟁이
  담 밑   : 석축·블록담·판담 양쪽 → 고사리·담쟁이·잡초, 가끔 이끼 바위
  마당    : yard 칸 → 관목(빌베리)·풀·고사리, 드물게 마른 관목·바위
  둑·비탈 : riverbank·rail_slope·sando_green → 풀 무더기, 고사리, 바위
  살림살이: 지은 집 앞(access 길 쪽 벽)에 우편함·화분·수국/회양목, 뒤쪽에 의자·물통·화분
  돌담 발치: 옹벽(retaining) 아래쪽 발치 → 이끼 바위·고사리·담쟁이, 위쪽 가장자리 → 풀
  정원수  : 넓은 마당(yard 6 m²↑)에 庭木 1그루(소나무·나한송(槙)·감·동백, 없으면 딱총나무·회양목으로 대신)
  생울타리: 길에 붙은 마당 변 → 회양목 줄(生垣)
  화분 무리: 집 앞 처마 밑에 화분 2~4개 + 작은 화분대(鉢植え)
  법면    : 땅 기울기 25° 넘는 비탈 → 억새·풀·칡 대용(담쟁이)·호장근(イタドリ)·고사리
  빈 땅   : 위 규칙이 하나도 안 닿은 2.5 m 넘는 빈 땅(신사 뒷산 등) → 숲 바닥(고사리·빌베리·그루터기·잔가지), 넓으면 편백(檜)
길 위·건물 안에는 안 놓음(종류마다 반지름 r 만큼 띄움, tools/ue/fab_kits.json).

땅 검사(2026-12-09 검수 7번): 출력 폴더에 굽힌 glb(SM_Terrain·Paths·Walls·Houses·Buildings)가 있으면 scatter_ground.py 로
점마다 위아래를 보고 — 지붕·처마·굴 밑(식물만; 화분·우편함 같은 살림살이는 2.2 m 넘게 높으면 처마 밑 OK),
난간(X_*) 밑·위, 담·옹벽 몸통, 반지름 안 땅 높이 차 0.3 m 넘는 곳(옹벽 끝)은 빼거나 0.15~1.2 m 옆으로 밀어 봄.
z_hint 는 실제 땅 높이가 되고, scatter.json 의 "ground": true 를 보고 scatter.py 가 z_hint 둘레만(+0.5~-1 m) 선을 쏨
→ 위에 지붕·난간이 있어도 땅에 놓임. glb 가 없으면 예전처럼(경고) 에디터 선 쏘기에 맡김.
종류 쏠림(검수 11번): 흔한 풀 4종 비중을 줄이고 새 종류는 fab_kits.json 의 fallback(아직 안 받았으면 대신 쓸 종류)으로 미리 자리만 잡아 둠.
"""
import sys, os, json, math, zlib, random
import numpy as np

H = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(H))
WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
D = json.load(open(WJ))
KITS = json.load(open(os.path.join(H, "fab_kits.json")))["kits"]
KR = {k: float(v.get("r", 0.1)) for k, v in KITS.items()}
rng = random.Random(1209)
sys.path.insert(0, H)
try:
    import scatter_ground
    COL = scatter_ground.Column(OUT)
except (FileNotFoundError, OSError):
    COL = None
    print("[경고] %s 에 굽힌 glb 가 없어 땅 검사를 건너뜀(make_meshes·make_houses 먼저 돌릴 것)" % OUT)
HJ = os.path.join(OUT, "height.json")
HGT = (json.load(open(HJ)), np.load(os.path.join(OUT, "height.npy"))) if os.path.exists(HJ) else None
DIRS = [np.array([math.cos(a), math.sin(a)]) for a in np.arange(8) * math.pi / 4]
NUDGE = (0.15, 0.3, 0.45, 0.6, 0.8, 1.0, 1.2)
REJ = {}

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


def on_path(p, pad=0.1, eat=0.0):
    """eat: 폭 2.4 m 넘는 길에선 가장자리를 eat 만큼 먹어도 됨(路地 화분 줄처럼 벽에 붙여 길가에 내놓는 것)."""
    for k in GRID.get((int(p[0] // CELL), int(p[1] // CELL)), ()):
        a, b, hw = SEGS[k]
        if seg_dist(p, a, b) < hw + pad - (eat if hw >= 1.2 else 0.0): return True
    return False


def in_bld(p, pad=0.15):
    for k in BGRID.get((int(p[0] // CELL), int(p[1] // CELL)), ()):
        P = BLD[k]
        if in_poly(p, P): return True
        if min(seg_dist(p, P[i], P[(i + 1) % len(P)]) for i in range(len(P))) < pad: return True
    return False


def inside(p):
    return in_poly(p, BND)


# 측구(drains) 자리: 뚜껑·그레이팅 위엔 아무것도 안 둠(drain_geo 의 본체 폭 = w + 0.22)
DR_A, DR_B, DR_W = [], [], []
for _d in D.get("drains", []):
    _P = np.asarray(_d["pts"], float)[:, :2]
    for _a, _b in zip(_P, _P[1:]): DR_A.append(_a); DR_B.append(_b); DR_W.append(_d["w"] / 2 + 0.11)
DR_A, DR_B, DR_W = np.asarray(DR_A), np.asarray(DR_B), np.asarray(DR_W)


def on_drain(q, r):
    if not len(DR_A): return False
    d = DR_B - DR_A; t = np.clip(((q - DR_A) * d).sum(1) / np.maximum((d * d).sum(1), 1e-9), 0, 1)
    return bool((np.hypot(*(q - (DR_A + d * t[:, None])).T) < DR_W + r * 0.5).any())


OUTL = []
POT_SCALE = {"pot": (0.4, 0.55), "pot_clay": (1.4, 2.2), "pot_metal": (0.8, 1.0)}   # Clay_Pot 스캔은 10 cm → 15~22 cm 화분으로
def put(kit, p, z, why, scale=(0.8, 1.25), yaw=None, prefer=None, reach=0.8, eat=0.0, step=0.3):
    """자리 p 에 kit 하나. 땅 검사에 걸리면 prefer(밀 방향) 먼저, 그다음 8방향으로 reach 까지 옆으로 밀어 봄."""
    p = np.asarray(p, float); r = KR.get(kit, 0.1)
    typ = KITS.get(kit, {}).get("type", "plant")
    rc = min(max(r * 0.6, 0.12), 0.6)                       # 검사 반지름: 잎이 벽에 조금 닿는 건 괜찮게
    roof_ok = 2.2 if typ == "prop" else None                # 살림살이는 처마 밑 OK(머리 위 2.2 m 넘게 비면)

    def ok(q):
        if not inside(q) or on_path(q, r, eat) or in_bld(q, max(0.15, r * 0.6)): return None, "path"
        if on_drain(q, r): return None, "drain"
        if COL is None: return z, None
        return COL.check(q[0], q[1], rc, step=step, roof_ok=roof_ok)
    zz, bad = ok(p)
    if bad and COL is not None and bad != "path":
        dirs = ([prefer / (np.linalg.norm(prefer) or 1)] if prefer is not None else []) + DIRS
        for d_ in NUDGE:
            if d_ > reach: break
            for u in dirs:
                q = p + u * d_; zq, bq = ok(q)
                if bq is None: p, zz, bad = q, zq, None; break
            if bad is None: break
    if bad:
        REJ[(why, bad)] = REJ.get((why, bad), 0) + 1; return False
    yaw = rng.uniform(0, 360) if yaw is None else yaw
    OUTL.append([kit, round(float(p[0]), 2), round(float(p[1]), 2), round(float(zz), 2),
                 round(yaw % 360, 1), round(rng.uniform(*scale), 2), rng.randrange(1000), why])
    return True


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


# 종류 표(검수 11번: 흔한 풀 4종 weeds·weeds_curb·plantain·grass_clump 이 65% → 40% 안팎으로).
# 새 종류(nettle·sorrel·fern_common·bracken·knotweed·pebbles·debris…)는 아직 안 받았으면 fab_kits.json 의 fallback 으로 깔림.
WEEDY = [("weeds_curb", 2.5), ("weeds", 1.5), ("plantain", 1.5), ("grass_clump", 1), ("grass_wild", 1.5), ("grass_wild2", 1),
         ("grass_tundra", 0.8), ("nettle", 1), ("sorrel", 1), ("pebbles", 0.6)]

# 1. 길가
EDGE = WEEDY
for pa in D["paths"]:
    if pa["kind"] not in OUTDOOR: continue
    P = np.asarray(pa["pts"], float); hw = float(pa.get("w") or 1.5) / 2
    for q, u in along(P[:, :2], 1.1):
        z = float(P[np.argmin(np.hypot(*(P[:, :2] - q).T)), 2])
        nrm = np.array([-u[1], u[0]])
        for s in (-1, 1):
            if rng.random() < 0.5: put(pick(EDGE), q + s * nrm * (hw + rng.uniform(0.12, 0.45)), z, "edge", (0.7, 1.15), prefer=s * nrm, reach=0.6)

# 2. 집 둘레: 처마 밑(비 안 맞는 마른 띠)은 비우고 처마 끝 밖(벽에서 0.7 m~)으로 밀어 냄
HOUSE = [("weeds", 2), ("weeds_curb", 1.5), ("plantain", 1), ("grass_clump", 1), ("sorrel", 1.5), ("fern_lady", 1), ("fern_beech", 1),
         ("fern", 1), ("fern_common", 1), ("ivy", 1), ("nettle", 0.7), ("pebbles", 0.5)]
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
                q = a + u * (k + rng.uniform(0.2, 0.8)) * 0.9 + nrm * rng.uniform(0.25, 0.5)
                put(pick(HOUSE), q, z, "house", (0.7, 1.1), prefer=nrm, reach=1.2)

# 3. 담 밑(블록담·판담)
for w in D["walls"]:
    P = np.asarray(w["pts"], float); z = float(P[:, 2].mean())
    tbl = [("weeds_curb", 2), ("weeds", 1.5), ("plantain", 1), ("sorrel", 1), ("fern_beech", 1), ("fern", 1), ("fern_common", 1), ("ivy", 2), ("nettle", 1)]
    for q, u in along(P[:, :2], 0.9):
        nrm = np.array([-u[1], u[0]])
        for s in (-1, 1):
            if rng.random() < 0.55: put(pick(tbl), q + s * nrm * rng.uniform(0.3, 0.6), z, "wall", prefer=s * nrm, reach=0.6)
        if rng.random() < 0.04: put(pick([("boulder", 2), ("rock_cluster", 1), ("rock_moss", 1), ("rubble_s", 1)]), q + rng.choice((-1, 1)) * nrm * 1.0, z, "wall", (0.5, 0.9))

# 3b. 돌담(옹벽) 발치·윗가장자리: 발치 = 이끼 바위·고사리·담쟁이(축축한 그늘), 위 = 풀이 가장자리로 늘어짐
FOOT = [("fern_beech", 2), ("fern_lady", 2), ("fern_common", 2), ("fern", 1), ("ivy", 3), ("moss_rock", 1.5), ("sorrel", 1.5), ("pebbles", 1)]
TOPE = [("grass_wild", 2), ("grass_wild2", 2), ("grass_tundra", 1.5), ("weeds", 1), ("ivy", 1.5), ("bracken", 0.6)]
for w in D["retaining"]:
    P = np.asarray(w["pts"], float)
    if len(P) < 2 or w["h"] < 0.6: continue
    zt = float(np.mean(w["top"])); zb = float(np.mean(w["bot"])); hi = w["hi"]
    for q, u in along(P[:, :2], 1.0):
        nl = np.array([-u[1], u[0]])
        low, high = -hi * nl, hi * nl
        if rng.random() < 0.5: put(pick(FOOT), q + low * rng.uniform(0.35, 0.6), zb, "foot", (0.7, 1.1), prefer=low, reach=0.6)
        if rng.random() < 0.3: put(pick(TOPE), q + high * rng.uniform(0.35, 0.7), zt, "walltop", (0.7, 1.1), prefer=high, reach=0.6)

# 4. 채움 땅
ROCKY = {"boulder", "rock_moss", "moss_mound", "rock_cluster", "stump", "pine_stump", "moss_rock", "rubble_s", "granite"}
FILL = {
    "yard": ([("bilberry", 2), ("grass_clump", 1.5), ("grass_wild", 1.5), ("grass_wild2", 1), ("fern_lady", 1), ("fern_common", 1), ("weeds", 1),
              ("sorrel", 1.5), ("plantain", 0.7), ("nettle", 0.7), ("pebbles", 0.6),
              ("elder", 0.4), ("boxwood", 0.6), ("hydrangea", 0.5), ("shrub_dead", 0.4), ("boulder", 0.2), ("rock_cluster", 0.15), ("stump", 0.1)], 0.55),
    "riverbank": ([("grass_tundra", 2), ("grass_wild", 2), ("grass_wild2", 2), ("nettle", 1.5), ("knotweed", 1), ("weeds", 1), ("plantain", 0.6),
                   ("elder", 0.3), ("pebbles", 1.5), ("boulder", 0.3), ("rock_moss", 0.3), ("granite", 0.3), ("moss_mound", 0.3)], 0.8),
    "rail_slope": ([("grass_tundra", 2), ("grass_wild", 2), ("grass_wild2", 2), ("knotweed", 1.2), ("nettle", 1), ("weeds_curb", 1), ("elder", 0.3),
                    ("shrub_dead", 0.5), ("rubble_s", 0.3)], 0.7),
    "sando_green": ([("fern_lady", 2), ("fern_beech", 2), ("fern_common", 2), ("bracken", 1), ("bilberry", 2), ("ivy", 2), ("hydrangea", 0.5),
                     ("sorrel", 1), ("debris", 1), ("boulder", 0.4), ("rock_moss", 0.4), ("moss_mound", 0.5), ("pine_stump", 0.3), ("stump", 0.2)], 0.9),
    "terrace": ([("weeds", 1.5), ("grass_clump", 1), ("sorrel", 1), ("plantain", 0.7), ("fern", 0.5), ("pebbles", 0.7)], 0.25),
}
for f in D["fills"]:
    if f["kind"] not in FILL: continue
    tbl, dens = FILL[f["kind"]]
    x0, y0, x1, y1 = f["rect"]; area = (x1 - x0) * (y1 - y0)
    n = int(area * dens / 1.6) + (1 if rng.random() < (area * dens / 1.6) % 1 else 0)
    for _ in range(n):
        k = pick(tbl)
        put(k, (rng.uniform(x0, x1), rng.uniform(y0, y1)), f["z"], f["kind"], (0.5, 0.9) if k in ROCKY else (0.8, 1.3), reach=0.45)

# 4b. 정원수(庭木): 넓은 마당에 한 그루. 생울타리(生垣): 길에 붙은 마당 변을 따라 회양목 줄
NIWAKI = [("niwaki_pine", 2), ("niwaki_maki", 2), ("kaki", 1.5), ("tsubaki", 1.5)]
for f in D["fills"]:
    if f["kind"] != "yard": continue
    x0, y0, x1, y1 = f["rect"]; area = (x1 - x0) * (y1 - y0)
    if area >= 6 and min(x1 - x0, y1 - y0) >= 1.8 and rng.random() < 0.7:
        put(pick(NIWAKI), ((x0 + x1) / 2 + rng.uniform(-0.3, 0.3) * (x1 - x0), (y0 + y1) / 2 + rng.uniform(-0.3, 0.3) * (y1 - y0)), f["z"], "niwaki", (0.8, 1.15), reach=0.8)
    if area < 3 or rng.random() > 0.6: continue
    for (a, e) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        a = np.array(a); e = np.array(e); m = (a + e) / 2; L = float(np.hypot(*(e - a)))
        if L < 2.0: continue
        u = (e - a) / L; nin = np.array([u[1], -u[0]])          # 사각형 안쪽(반시계 돌림 기준)
        if not on_path(m - nin * 0.9, 0.0): continue             # 변 바로 바깥이 길일 때만
        for t in np.arange(0.4, L - 0.3, 0.7):
            put("hedge", a + u * t + nin * 0.45, f["z"], "hedge", (0.85, 1.0), yaw=math.degrees(math.atan2(-u[1], u[0])), reach=0.3)

# 5. 살림살이(지은 집만): 앞 = access 길에 가장 가까운 벽, 뒤 = 그 반대쪽 벽
PSEG = {}
for pa in D["paths"]:
    P = np.asarray(pa["pts"], float)[:, :2]
    PSEG.setdefault(pa.get("id"), []).extend((P[i], P[i + 1]) for i in range(len(P) - 1))


def yaw_of(v):
    """설계 방향 v(x 동, y 북) → UE yaw(도). UE 는 Y = -y."""
    return math.degrees(math.atan2(-v[1], v[0]))


for b in D["buildings"]:
    if not b["play"] or b["role"] in ("school", "landmark", "under", "roofwalk"): continue
    P = np.asarray(b["poly"], float); c = P.mean(0); z = float(b["z0"])
    segs = PSEG.get(b.get("access")) or []
    E = []
    for i in range(len(P)):
        a, e = P[i], P[(i + 1) % len(P)]; L = float(np.hypot(*(e - a)))
        if L < 1.2: continue
        u = (e - a) / L; nrm = np.array([-u[1], u[0]])
        if np.dot(nrm, (a + e) / 2 - c) < 0: nrm = -nrm
        m = (a + e) / 2
        d = min((seg_dist(m, s0, s1) for s0, s1 in segs), default=1e9)
        E.append((d, a, u, L, nrm))
    if not E: continue
    E.sort(key=lambda t: t[0])
    d, a, u, L, nrm = E[0]
    if d < 8:                                            # 앞: 길이 가까이 있을 때만
        if rng.random() < 0.55:
            put("mailbox", a + u * min(L - 0.4, rng.uniform(0.4, 1.0)) + nrm * 0.25, z, "front", (0.9, 1.0), yaw_of(nrm))
        if rng.random() < 0.45 and L > 1.6:              # 鉢植え 무리: 현관 옆 처마 밑에 화분 2~4개 + 작은 화분대·화초
            t0 = rng.uniform(0.5, L - 1.1)
            for j in range(rng.choice((2, 3, 3, 4))):
                q = a + u * (t0 + j * rng.uniform(0.3, 0.42)) + nrm * rng.uniform(0.3, 0.55)
                k = pick([("pot", 3), ("planter_s", 2), ("pot_plant", 2), ("pot_clay", 2), ("pot_metal", 1)])
                put(k, q, z, "pots", POT_SCALE.get(k, (0.8, 1.2)), prefer=nrm, reach=0.45, eat=0.6)
        if rng.random() < 0.3:
            put(pick([("hydrangea", 2), ("boxwood", 2)]), a + u * rng.uniform(0.6, L - 0.6) + nrm * 0.7, z, "front", (0.7, 1.0))
    back = E[-1]
    if len(E) > 1 and rng.random() < 0.5:
        _, a, u, L, nrm = back
        k = pick([("stool", 2), ("tank", 1), ("pot", 2), ("firewood", 1), ("crate_metal", 0.7), ("pot_metal", 0.7)])   # firewood = 장작 '더미'(낱개 아님, fab_kits 참고)
        put(k, a + u * rng.uniform(0.4, L - 0.4) + nrm * 0.35, z, "back", POT_SCALE.get(k, (0.9, 1.05)), prefer=nrm, reach=0.45)

# 6. 의자: 광장·참도 옆 몇 개
for pa in D["paths"]:
    if pa["kind"] not in ("plaza", "sando"): continue
    P = np.asarray(pa["pts"], float); hw = float(pa.get("w") or 1.5) / 2
    for q, u in along(P[:, :2], 9.0):
        if rng.random() < 0.5:
            nrm = np.array([-u[1], u[0]]) * rng.choice((-1, 1))
            z = float(P[np.argmin(np.hypot(*(P[:, :2] - q).T)), 2])
            put("bench", q + nrm * (hw + 0.6), z, "bench", (1.0, 1.0), yaw_of(u))

SCHOOL = (148, 6, 296, 66)                                  # 학교 터(건물·中庭): 숲 대신 손질된 화단·잔디
SCHOOL_T = [("grass_clump", 2), ("plantain", 1), ("sorrel", 1), ("weeds", 0.6), ("boxwood", 0.5), ("hydrangea", 0.25), ("pebbles", 0.4)]
def in_school(q): return SCHOOL[0] <= q[0] <= SCHOOL[2] and SCHOOL[1] <= q[1] <= SCHOOL[3]
def far(q, d=3.0): return not on_path(q, d) and not in_bld(q, d)
# 숲 바닥 표(7 의 먼 비탈·8 의 빈 땅에서 씀. 예: 신사 뒷산 1,100 m²)
FOREST = [("fern_lady", 2), ("fern_beech", 1.5), ("fern_common", 2), ("bracken", 2), ("bilberry", 2), ("sorrel", 1.5), ("ivy", 1),
          ("debris", 2), ("pine_stump", 0.4), ("stump", 0.3), ("rock_moss", 0.4), ("granite", 0.3), ("elder", 0.3)]

# 7. 법면(땅 기울기 25°↑, 높이 격자 height.npy): 억새·풀·호장근(イタドリ)·칡 대용 담쟁이·고사리
SLOPE = [("grass_tundra", 2), ("grass_wild", 2), ("grass_wild2", 2), ("knotweed", 1.2), ("ivy", 1.5), ("bracken", 1), ("fern_common", 0.6), ("shrub_dead", 0.3)]
NEAR = {}                                                   # 이미 놓인 자리(2 m 칸) → 빈 땅 찾기용
def _mark():
    for r_ in OUTL: NEAR[(int(r_[1] // 2), int(r_[2] // 2))] = 1
def _empty(q, rad=1):
    gx, gy = int(q[0] // 2), int(q[1] // 2)
    return not any((gx + i, gy + j) in NEAR for i in range(-rad, rad + 1) for j in range(-rad, rad + 1))
if HGT is not None:
    hj, Hg = HGT; st = hj["step"]
    gy_, gx_ = np.gradient(Hg, st)
    SLP = np.degrees(np.arctan(np.hypot(gx_, gy_)))
    bx0, by0 = BND.min(0); bx1, by1 = BND.max(0)
    for y in np.arange(by0, by1, 1.6):
        for x in np.arange(bx0, bx1, 1.6):
            q = np.array([x + rng.uniform(0, 1.6), y + rng.uniform(0, 1.6)])
            i = int(round((q[1] - hj["y0"]) / st)); j = int(round((q[0] - hj["x0"]) / st))
            if not (0 <= i < Hg.shape[0] and 0 <= j < Hg.shape[1]) or SLP[i, j] < 25 or rng.random() > 0.7: continue
            if far(q, 4.0) and not in_school(q):         # 길·집에서 4 m 넘게 떨어진 비탈 = 산자락 숲(신사 뒷산 등)
                put(pick(FOREST), q, float(Hg[i, j]), "forest", (0.8, 1.3), reach=0.45)
            else:
                put(pick(SLOPE), q, float(Hg[i, j]), "slope", (0.8, 1.3), reach=0.45)

# 7b. 산자락 숲 나무: 길·집에서 4 m 넘게 떨어진 땅에 4.5 m 간격(흔들어서)으로 편백(檜) — 신사 뒷산 社叢
# 선로 둑(전선 때문에 나무를 베어 둠)·마당·개울 둑 칸 둘레 3 m 안은 뺌
NOTREE = [f["rect"] for f in D["fills"] if f["kind"] in ("rail_slope", "yard", "riverbank", "terrace")]
def no_tree(q): return any(r_[0] - 3 <= q[0] <= r_[2] + 3 and r_[1] - 3 <= q[1] <= r_[3] + 3 for r_ in NOTREE)
if COL is not None:
    bx0, by0 = BND.min(0); bx1, by1 = BND.max(0)
    for y in np.arange(by0, by1, 4.5):
        for x in np.arange(bx0, bx1, 4.5):
            q = np.array([x + rng.uniform(0.5, 4.0), y + rng.uniform(0.5, 4.0)])
            if in_school(q) or not inside(q) or not far(q, 4.0) or no_tree(q) or rng.random() > 0.75: continue
            if HGT is not None:                                 # 산비탈(둘레 3 m 평균 12°↑)만 — 동네 한가운데 빈터엔 안 심음
                i = int(round((q[1] - hj["y0"]) / st)); j = int(round((q[0] - hj["x0"]) / st))
                if SLP[max(i - 6, 0):i + 7, max(j - 6, 0):j + 7].mean() < 12: continue
            zg = COL.ground(*q)
            if zg is not None: put("hinoki", q, zg, "wild_tree", (0.75, 1.15), reach=0.8, step=1.2)

# 8. 빈 땅(위 규칙이 하나도 안 닿은 곳): 숲 바닥 + 넓으면 편백(檜). 학교 터 안은 손질된 화단
_mark()
if COL is not None:
    bx0, by0 = BND.min(0); bx1, by1 = BND.max(0)
    for y in np.arange(by0, by1, 2.0):
        for x in np.arange(bx0, bx1, 2.0):
            q = np.array([x + 1.0, y + 1.0])
            if not inside(q) or not _empty(q, 1) or on_path(q, 1.5) or in_bld(q, 1.5): continue
            zg = COL.ground(*q)
            if zg is None: continue
            if in_school(q):
                put(pick(SCHOOL_T), q + np.array([rng.uniform(-1, 1), rng.uniform(-1, 1)]), zg, "school", (0.8, 1.1), reach=0.45)
                continue
            for _ in range(3):
                put(pick(FOREST), q + np.array([rng.uniform(-1, 1), rng.uniform(-1, 1)]), zg, "wild", (0.8, 1.3), reach=0.45)


OUTL.sort(key=lambda r: (r[0], r[1], r[2]))
os.makedirs(OUT, exist_ok=True)
json.dump({"rows": "kit, x, y, z_hint, yaw, scale, var, why", "ground": COL is not None, "items": OUTL}, open(os.path.join(OUT, "scatter.json"), "w"))
from collections import Counter
print("scatter", len(OUTL), dict(Counter(r[0] for r in OUTL)), dict(Counter(r[7] for r in OUTL)))
print("땅 검사로 뺀 것", REJ)
