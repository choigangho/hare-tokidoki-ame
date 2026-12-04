# 마을(town9) 겉모습 층: 설계도 원자료(detail_<ver>.json, height_<ver>.npy)를 읽어
# 집·석축·계단·다리·굴·방·소품·식물을 자세한 모양으로 만들어 glb 하나로 내보냄.
#   python3 tools/plan/export_godot.py docs/design/plan v9z            (원자료 갱신)
#   blender -b -P tools/style/build_town9_detail.py -- <절대경로 data 폴더> v9z <절대경로 out.glb>
# 걷기 충돌은 그대로 덩어리(Town9.gd)가 맡고, 이 층은 보이기만 함. 재질 이름(kind)은 화풍 C 표와 같음.
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vlib import *
import numpy as np

A = sys.argv[sys.argv.index("--") + 1:]
DIR, VER, OUT = A[0], A[1], A[2]
D = json.load(open(os.path.join(DIR, f"detail_{VER}.json")))
H = np.load(os.path.join(DIR, f"height_{VER}.npy"))
X0, Z0 = D["x0"], D["z0"]
HAND = D.get("hand") or {}
FOCUS = HAND.get("box", [44, 84, 70, 114])      # 손 배치 장면: 가장 자세히
R.seed(7)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hero_shops.py")).read())
hero_trim(D["B"])                                 # 손으로 짓는 집 땅에 겹쳐 들어온 옆집을 잘라냄
gap_trim(D["B"])                                  # 벽 맞댄 집 사이사이 틈새(hero_city.py)


def hg(x, z):   # 1 m 격자 높이(쌍선형)
    fx = min(max(x - X0, 0.0), H.shape[1] - 1.001); fz = min(max(z - Z0, 0.0), H.shape[0] - 1.001)
    i, j = int(fx), int(fz); tx, tz = fx - i, fz - j
    return float((H[j, i] * (1 - tx) + H[j, i + 1] * tx) * (1 - tz) + (H[j + 1, i] * (1 - tx) + H[j + 1, i + 1] * tx) * tz)


def near_focus(x, z, pad=25.0):
    return FOCUS[0] - pad <= x <= FOCUS[1] + pad and FOCUS[2] - pad <= z <= FOCUS[3] + pad


def yaw_of(tx, tz):        # 로컬 +x 를 (tx, tz) 로
    return math.atan2(-tz, tx)


def yaw_out(nx, nz):       # 로컬 +z(바깥) 를 (nx, nz) 로
    return math.atan2(nx, nz)


# ------------------------------------------------------------------ 길 점(집 앞쪽 찾기·전봇대)
ROADPTS = {}   # 8 m 칸 → [(x, z, 반폭)]
def _addroad(x, z, r):
    ROADPTS.setdefault((int(x // 8), int(z // 8)), []).append((x, z, r))
for rd in D["roads"]:
    if rd["kind"] in ("fence", "underpass") or len(rd["pts"]) < 2: continue
    P = np.array(rd["pts"], float)
    for a, b in zip(P[:-1], P[1:]):
        L = float(np.linalg.norm(b - a))
        for t in np.arange(0, L, 1.0):
            q = a + (b - a) * t / max(L, 1e-6); _addroad(float(q[0]), float(q[1]), rd["w"] / 2)


def road_dist(x, z):   # 가장 가까운 길 가장자리까지 거리(길 안이면 음수)
    best = 1e9
    gx, gz = int(x // 8), int(z // 8)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            for (px, pz, r) in ROADPTS.get((gx + i, gz + j), ()):
                best = min(best, math.hypot(px - x, pz - z) - r)
    return best


# 집 자리(전봇대·나무가 집 안에 서지 않게)
BLDG = {}
def _inpoly(x, z, P):
    c = False; n = len(P)
    for i in range(n):
        (xa, za), (xb, zb) = P[i], P[(i + 1) % n]
        if (za > z) != (zb > z) and x < (xb - xa) * (z - za) / (zb - za + 1e-12) + xa: c = not c
    return c
for b in D["B"]:
    xs = [p[0] for p in b["p"]]; zs = [p[1] for p in b["p"]]
    for gx in range(int(min(xs) // 8), int(max(xs) // 8) + 1):
        for gz in range(int(min(zs) // 8), int(max(zs) // 8) + 1):
            BLDG.setdefault((gx, gz), []).append(b["p"])
def in_bldg(x, z, pad=0.0):
    for P in BLDG.get((int(x // 8), int(z // 8)), ()):
        if _inpoly(x, z, P): return True
        if pad > 0:
            for (dx, dz) in ((pad, 0), (-pad, 0), (0, pad), (0, -pad)):
                if _inpoly(x + dx, z + dz, P): return True
    return False


# ------------------------------------------------------------------ 집
FH = 2.8   # 층 높이
CLOTH = [(0.85, 0.85, 0.82), (0.55, 0.62, 0.78), (0.82, 0.55, 0.50), (0.90, 0.86, 0.62), (0.45, 0.55, 0.45), (0.95, 0.95, 0.95)]
SIGN = [(0.75, 0.22, 0.18), (0.20, 0.32, 0.55), (0.90, 0.85, 0.70), (0.25, 0.45, 0.30), (0.85, 0.65, 0.20), (0.15, 0.15, 0.15)]
OLD = ("edo", "meiji", "taisho")
# 타일·벽돌 벽(bake_tiles.py): 한 벽 = 한 색. 시대·용도별로 쌓는 법·크기·두께·줄눈·표면이 다름
TW_APT = ["kouguchi_akacha", "kouguchi_kogecha", "nichou_kogecha", "nichou_beige", "nichou_kahen", "sanchou_grey", "m50_beige",
          "m50_kogecha", "m25_kahen", "border_brown", "kouguchi_yellow", "yonchou_odo"]          # 쇼와 아파트·작은 빌딩
TW_NEW = ["border_grey", "border_white", "n45_greywhite", "rustic_split", "nemuri_black", "thin_strip_grey", "nichou_beige"]  # 헤이세이
TW_SHOP_OLD = ["scratch_brown", "scratch_yellow", "scratch_brown", "tate_akacha", "tate_azuki", "tate_salmon", "shihan_white",
               "shihan_kon", "fukurin_cream", "m25_ao", "m25_moss", "yahazu_akacha", "ajiro_beige"]   # 다이쇼~쇼와 초 상가
TW_SHOP = ["tate_salmon", "m25_kahen", "border_brown", "nichou_kahen", "shihan_white", "m50_beige", "tate_akacha", "kouguchi_yellow"]
TW_BRICK = ["brick_english", "brick_flemish", "brick_stretcher", "brick_header"]               # 메이지·다이쇼 벽돌
TW_APT += ['kouguchi_beige', 'kouguchi_ivory', 'kouguchi_chairo', 'kouguchi_sumi', 'kouguchi_ochre', 'kouguchi_salmon', 'kouguchi_white', 'nichou_ivory', 'nichou_grey', 'nichou_akacha', 'nichou_chairo', 'nichou_yellowb', 'nichou_salmon', 'm50_grey', 'm50_akacha', 'm50_ochre', 'm50_chairo', 'n45_beige', 'n45_kogecha', 'n45_akacha', 'n45_ivory', 'n45_chairo']
TW_NEW += ['border_beige', 'border_kogecha', 'border_black', 'border_chairo', 'border_ivory', 'border_akacha', 'nichou_white', 'nichou_grey', 'nichou_sumi', 'n45_ivory', 'kouguchi_white']
TW_SHOP += ['m50_white', 'm50_salmon', 'n45_ao', 'kouguchi_salmon', 'nichou_salmon', 'm50_akacha', 'border_akacha']
# 길이 쌓기(반장·1/3 엇갈림이 규칙적인 벽돌 줄)는 전부 뺌 — 소유자 판단: 게임 블록 벽돌처럼 보임
RUNNING = {"kouguchi_akacha", "nichou_kogecha", "nichou_beige", "nichou_kahen", "sanchou_grey", "border_brown", "border_white",
           "n45_greywhite", "scratch_brown", "scratch_yellow", "fukurin_cream", "brick_stretcher", "nemuri_black", "kouguchi_yellow", "rustic_split"}
def _norun(pool): return [x for x in pool if x not in RUNNING and not x.startswith(("kouguchi_", "nichou_", "border_", "n45_"))
                          or x in ("kouguchi_kogecha", "border_grey")]
TW_APT, TW_NEW, TW_SHOP_OLD, TW_SHOP, TW_BRICK = map(_norun, (TW_APT, TW_NEW, TW_SHOP_OLD, TW_SHOP, TW_BRICK))
TW_NEW += ["m50_white", "m50_grey"]
def tw(pool): return "tw_" + R.choice(pool)
# 사이딩·금속·나무판(bake_siding.py). 흰·베이지·회색이 대부분, 짙은 갈색·검정 조금
def sd():
    pat = R.choices(["hline", "vline", "plain", "stucco", "stone", "wood"], [4, 2, 3, 2, 3, 2])[0]   # 타일조(길이 쌓기 무늬)는 뺌
    if pat == "wood": return "sd_wood_" + R.choice(["oak", "walnut", "greywash", "white"])
    return "sd_%s_%s" % (pat, R.choices(["white", "beige", "grey", "dbrown", "black"], [4, 4, 3, 1, 1])[0])
def metal_new(): return R.choice(["spandrel_silver", "spandrel_white", "spandrel_dark", "spandrel_black", "spandrel_brown", "kakunami_dark", "kakunami_black", "kakunami_brown"])
def tin_peel(): return "tin_peel_" + R.choice(["red", "blue", "green", "cream", "brown", "red", "blue"])
def lap(): return "lap_" + R.choice(["white", "mint", "blue", "cream", "green"])
NOHUE = ("brick", "shop_tile", "apt", "tile_", "siding_wood", "tw_", "sd_", "spandrel", "kakunami", "tin_peel", "tin_rust", "meita", "wood_fade", "lap_")
BIG = ("school_a", "school_admin", "school_main", "school_hall", "gym", "corridor", "station", "kominkan", "post", "sento", "warehouse", "sawmill")
TEMPLE = ("hondo", "sanmon", "gate", "honjin", "ryokan")


class Face:
    def __init__(s, c, t, n, L):
        s.c, s.t, s.n, s.L = c, t, n, L      # 가운데(x,z), 접선, 바깥 법선, 길이
        s.yaw = yaw_out(n[0], n[1])
        s.r = rot(s.yaw)
    def P(s, u, y, o=0.0):                    # 면 위 점: 접선 u, 높이 y, 바깥 o
        return (s.c[0] + s.t[0] * u + s.n[0] * o, y, s.c[1] + s.t[1] * u + s.n[1] * o)


def faces_of(c, U, V, hu, hv):
    """네 벽면. 로컬 접선은 rot(face.yaw)의 +x 와 같게(상자 회전과 맞춤)."""
    out = []
    for n, h_, L in ((U, hu, 2 * hv), ((-U[0], -U[1]), hu, 2 * hv), (V, hv, 2 * hu), ((-V[0], -V[1]), hv, 2 * hu)):
        yw = yaw_out(n[0], n[1]); t = (math.cos(yw), -math.sin(yw))
        out.append(Face((c[0] + n[0] * h_, c[1] + n[1] * h_), t, n, L))
    return out


def clap(f, u0, u1, y0, y1, m="wood", batten=True):
    """비늘판벽: 0.2 m 판을 살짝 기울여 겹침 + 세로 누름대."""
    y = y0
    while y < y1 - 0.05:
        hh = min(0.21, y1 - y)
        box(m, f.P((u0 + u1) / 2, y + hh / 2, 0.018), (u1 - u0, hh + 0.02, 0.022), f.r @ Matrix.Rotation(0.1, 3, 'X'), tint(0.06, 0.02))
        y += 0.19
    if batten:
        u = u0 + 0.05
        while u < u1:
            box("wood_dark", f.P(u, (y0 + y1) / 2, 0.04), (0.035, y1 - y0, 0.03), f.r)
            u += 0.91


def door(f, u, y0, w=1.6, kind="wood_dark", glass=True):
    box("interior", f.P(u, y0 + 1.0, -0.02), (w, 2.0, 0.06), f.r)
    for du in (-w / 2, 0, w / 2):
        box(kind, f.P(u + du, y0 + 1.0, 0.03), (0.06, 2.0, 0.06), f.r)
    for yy in (y0 + 0.03, y0 + 2.0):
        box(kind, f.P(u, yy, 0.03), (w + 0.06, 0.07, 0.06), f.r)
    if glass:
        box("glass", f.P(u, y0 + 1.25, 0.0), (w - 0.06, 1.45, 0.01), f.r)


def mailbox(p, yawv):
    r = rot(yawv)
    if R.random() < 0.4: box("mail_red", (p[0], p[1] + 1.05, p[2]), (0.34, 0.3, 0.14), r, tint(0.08))
    else: box("metal_dark", (p[0], p[1] + 1.05, p[2]), (0.34, 0.3, 0.14), r, (0.6 + R.random() * 0.4, 0.55, 0.5))
    box("metal_dark", (p[0], p[1] + 0.45, p[2]), (0.04, 0.9, 0.04), r)


def potplants(f, u, y0, n):
    for i in range(n):
        p = f.P(u + i * 0.42, y0, 0.35)
        cyl("pot", p, (0, 1, 0), 0.22, 0.1, 0.13, n=10, col=tint(0.08))
        blob("leaf", (p[0], y0 + 0.36, p[2]), (0.17, 0.21, 0.17), sub=1, rough=0.35, seed=p[0] + p[2], colfn=leafcol((0.8, 1.0, 0.75), 0.3))


def laundry(a, b, y):
    a = Vector(a); b = Vector(b)
    cyl("metal_light", a + Vector((0, y, 0)), b - a, (b - a).length, 0.016, n=6)
    L = (b - a).length; d = (b - a).normalized(); nn = Vector((-d.z, 0, d.x))
    s = 0.15
    while s < L - 0.3:
        w = R.uniform(0.3, 0.6); hh = R.uniform(0.4, 0.75)
        c = a + d * (s + w / 2) + Vector((0, y - hh / 2 - 0.02, 0))
        box("cloth", c, (w, hh, 0.01), rot(yaw_of(d.x, d.z)) @ Matrix.Rotation(R.uniform(-0.05, 0.05), 3, 'X'), R.choice(CLOTH))
        s += w + R.uniform(0.05, 0.25)


def bike(p, yawv):
    r = rot(yawv); P = Vector(p)
    def W_(x, y): return P + r @ Vector((x, y, 0))
    for x in (-0.52, 0.52):   # 바퀴: 타이어 고리(14토막) + 은색 테 + 살 8개 + 바퀴통 — 잔부품이라 가볍게
        C = W_(x, 0.33); K = 14
        for i in range(K):
            a0, a1 = 2 * math.pi * i / K, 2 * math.pi * (i + 1) / K
            for (rad, th, col_, m_, nn) in ((0.315, 0.022, (0.12, 0.12, 0.12), "metal_fine_dark", 4), (0.285, 0.009, (0.85, 0.85, 0.85), "metal_fine", 3)):
                A_ = C + r @ Vector((math.cos(a0) * rad, math.sin(a0) * rad, 0)); B_ = C + r @ Vector((math.cos(a1) * rad, math.sin(a1) * rad, 0))
                cyl(m_, A_, B_ - A_, (B_ - A_).length + 0.004, th, n=nn, col=col_, caps=False)
        for i in range(8):
            a0 = 2 * math.pi * i / 8; B_ = C + r @ Vector((math.cos(a0) * 0.28, math.sin(a0) * 0.28, 0))
            cyl("metal_fine", C, B_ - C, 0.28, 0.0025, n=3, col=(0.8, 0.8, 0.8), caps=False)
        cyl("metal_fine", C - r @ Vector((0, 0, 0.04)), r @ Vector((0, 0, 1)), 0.08, 0.025, n=6)
    for (a, b) in (((-0.52, 0.33), (0.0, 0.33)), ((0.0, 0.33), (0.45, 0.85)), ((-0.15, 0.85), (0.45, 0.85)), ((-0.52, 0.33), (-0.15, 0.85)),
                   ((0.0, 0.33), (-0.18, 0.92)), ((0.52, 0.33), (0.42, 0.95))):
        A_, B_ = W_(*a), W_(*b); cyl("metal_fine", A_, B_ - A_, (B_ - A_).length, 0.018, n=5, col=R.choice(SIGN))
    box("metal_fine_dark", W_(-0.2, 0.95), (0.25, 0.05, 0.1), r)
    cyl("metal_fine_dark", W_(0.42, 0.97) - r @ Vector((0, 0, 0.25)), r @ Vector((0, 0, 1)), 0.5, 0.015, n=5)
    box("metal_fine", W_(0.62, 0.85), (0.3, 0.2, 0.28), r)   # 앞 바구니


# 집마다 칠 색(재질은 같고 꼭짓점 색 곱만 다름). 밝기 1 근처 = 텍스처 본래 색.
PAL_PLASTER = [   # 쇼와~헤이세이 모르타르·리신·뿜칠 칠 색: 흰·크림이 대부분, 바랜 노랑·연분홍·연두·하늘·회색·밤색 조금
    (1.0, 0.98, 0.93), (1.0, 0.98, 0.93), (0.97, 0.97, 0.95), (0.97, 0.97, 0.95), (1.0, 0.95, 0.86), (1.0, 0.95, 0.86),
    (1.0, 0.97, 0.90), (0.96, 0.92, 0.82), (1.0, 0.93, 0.76), (1.0, 0.90, 0.70),          # 크림·바랜 노랑
    (1.0, 0.89, 0.82), (0.98, 0.84, 0.76),                                                # 연분홍 베이지·연한 살구
    (0.90, 0.96, 0.88), (0.86, 0.93, 0.84),                                               # 연두(쇼와 40년대)
    (0.88, 0.93, 0.99), (0.84, 0.89, 0.95),                                               # 하늘빛 회색
    (0.84, 0.84, 0.82), (0.74, 0.74, 0.72),                                               # 회색
    (0.90, 0.81, 0.68), (0.80, 0.70, 0.58), (0.66, 0.58, 0.50),                           # 밤색 베이지·코코아(헤이세이 사이딩)
    (0.94, 0.93, 0.80)]                                                                   # 연한 올리브
PAL_GREY = [(1.0, 1.0, 1.0), (1.05, 1.02, 0.96), (0.95, 0.98, 1.03), (1.08, 1.06, 1.0), (0.9, 0.9, 0.88), (1.04, 1.0, 0.94)]
PAL_WOOD = [(1.0, 1.0, 1.0), (0.8, 0.78, 0.76), (1.15, 1.05, 0.95), (0.7, 0.66, 0.62), (0.95, 0.9, 0.82)]
PAL_TIN = [(1.0, 1.0, 1.0), (0.55, 0.85, 1.6), (0.7, 1.25, 0.95), (1.1, 0.95, 0.8), (0.75, 0.75, 0.85), (1.2, 0.72, 0.55),
           (0.55, 0.62, 0.85), (1.0, 0.85, 0.55)]
PAL_TILE = [(1.0, 1.0, 1.0), (0.85, 0.87, 0.92), (1.08, 1.06, 1.04), (0.78, 0.82, 0.95), (1.25, 0.95, 0.80), (0.92, 0.92, 0.9)]
PAL_SASH = [(1.0, 1.0, 1.0), (0.75, 0.68, 0.6), (0.55, 0.55, 0.55), (1.0, 0.95, 0.85)]


def paint():
    j = lambda c, a=0.04: tuple(x * (1 + R.uniform(-a, a)) for x in c)
    return {"plaster": j(R.choice(PAL_PLASTER)), "plaster_grey": j(R.choice(PAL_GREY)), "wood": j(R.choice(PAL_WOOD)),
            "wood_dark": j(R.choice(PAL_WOOD[:2] + PAL_WOOD[3:4])), "tin": j(R.choice(PAL_TIN), 0.08), "roof_tile": j(R.choice(PAL_TILE)),
            "metal_light": j(R.choice(PAL_SASH), 0.02), "concrete": j((1, 1, 1), 0.08)}


def paint_():   # 창살(잔부품)도 그 집 창틀 색
    d = paint(); d["metal_fine"] = d["metal_light"]; return d


# 사진 재질 변형(StyleC.PBR 에 같은 이름). 집마다 하나씩 골라 같은 이름 재질을 바꿔 씀.
VAR = {"plaster": ["plaster"] * 3 + ["plaster_2"] * 2 + ["plaster_3"] * 2 + ["plaster_4", "plaster_5"],
       "plaster_old": ["plaster_old", "plaster_old2", "plaster_old3", "plaster_old4"],
       "plaster_grey": ["plaster_grey"] * 2 + ["plaster_grey2", "plaster_grey3", "plaster_grey4"] * 1,
       "wood": ["wood", "wood_2", "wood_3", "wood_4"], "wood_dark": ["wood_dark", "wood_dark2", "wood_dark3"],
       "roof_tile": ["roof_tile", "roof_tile2", "roof_tile3", "roof_tile4"],
       "tin": ["tin", "tin_2", "tin_3", "tin_4", "tin_5", "tin_6", "kakunami", "kakunami"]}


def house(b):
    fn = _hero_find(b)                            # 손으로 짓는 집(hero_shops.py)
    if fn:
        HUE.clear(); ALIAS.clear()
        try: fn(b)
        finally: HUE.clear(); ALIAS.clear()
        return
    HUE.clear(); HUE.update(paint_()); ALIAS.clear()
    for k, vs in VAR.items():
        ALIAS[k] = R.choice(vs)
    e = b["e"]                                    # 연대별 일본 바깥벽(리신·뿜칠타일·회벽·흙벽·시타미…)
    def pick(*o): return R.choices([x for x, _ in o], [w for _, w in o])[0]
    if e in OLD:
        ALIAS["plaster"] = pick(("shikkui", 4), ("juraku", 3), ("plaster_old", 1), ("plaster_old3", 1))
        ALIAS["wood"] = pick(("shitami", 6), ("wood_dark2", 3), ("wood_3", 1), ("meita", 2), ("wood_fade", 1))
    elif e in ("s30", "s35", "s40"):
        ALIAS["plaster"] = pick(("lithin", 4), ("lithin_grey", 2), ("plaster", 1), ("plaster_old", 1), ("juraku", 1), ("plaster_2", 1), ("kakiotoshi", 1))
        ALIAS["wood"] = pick(("shitami", 5), ("wood_dark2", 2), ("wood", 1), ("wood_3", 2), (lap(), 3), ("meita", 2), ("wood_fade", 2), (tin_peel(), 3))
    elif e in ("s45", "s50", "s55"):
        ALIAS["plaster"] = pick(("fukitsuke", 4), ("lithin", 3), ("plaster_3", 1), ("plaster_5", 1), ("plaster_2", 1), ("kushibiki", 1), ("kakiotoshi", 1), (sd(), 2 if e != "s45" else 0))
        ALIAS["wood"] = pick(("wood", 2), ("shitami", 2), ("wood_2", 1), (lap(), 2), ("wood_fade", 1), (tin_peel(), 2))
    else:
        ALIAS["plaster"] = pick((sd(), 9), ("plaster_4", 2), ("fukitsuke", 3), ("plaster_3", 2), (tw(TW_NEW), 1), ("plaster_5", 1), ("siding_wood", 1), ("alc", 1), ("kushibiki", 1), (metal_new(), 2))
    ALIAS["plaster_grey"] = pick(("lithin_grey", 3), ("plaster_grey", 2), ("plaster_grey2", 1), ("plaster_grey4", 1))
    if R.random() < 0.3: ALIAS["tin"] = "kakunami"
    if b["k"] in ("apart",):                     # 아파트: 보더·窯変 모자이크 타일이 쇼와 아파트 얼굴
        ALIAS["plaster"] = ALIAS["plaster_grey"] = pick((tw(TW_NEW if e == "h" else TW_APT), 6), ("alc", 1), ("apt_conc", 1))
    elif b["k"] in BIG and R.random() < 0.6:
        ALIAS["plaster"] = ALIAS["plaster_grey"] = pick(("kakiotoshi", 2), (tw(TW_BRICK if e in OLD else TW_NEW if e == "h" else TW_APT), 3), ("alc", 1), ("apt_conc", 1), (tw(TW_SHOP_OLD), 1 if e in OLD else 0))
    elif b["k"] in ("shop", "store", "kanban") and R.random() < 0.5:   # 상가 정면 타일
        ALIAS["plaster"] = pick((tw(TW_SHOP_OLD if e in OLD + ("s30", "s35") else TW_NEW if e == "h" else TW_SHOP), 6), ("kushibiki", 1))
    if b["k"] in ("warehouse", "kura") and e in OLD and R.random() < 0.3: ALIAS["plaster"] = tw(TW_BRICK)
    if b["k"] in ("shed", "warehouse", "sawmill", "annex") and e not in OLD and R.random() < 0.6:   # 헛간·창고: 금속 벽
        ALIAS["plaster"] = ALIAS["plaster_grey"] = ALIAS["wood"] = pick((tin_peel(), 4), ("tin_rust", 2), (metal_new(), 2 if e in ("s55", "h") else 0), ("kakunami", 2))
    if b["k"] in ("shed", "warehouse", "sawmill") and R.random() < 0.5 or b["e"] in OLD and R.random() < 0.12:
        ALIAS["tin"] = "tin_rust"
    if ALIAS["tin"] != "tin": HUE.pop("tin", None)     # 색이 있는 사진 함석은 칠 색 곱 안 함
    if ALIAS["plaster"].startswith(NOHUE): HUE.pop("plaster", None)
    if ALIAS["plaster_grey"].startswith(NOHUE): HUE.pop("plaster_grey", None)
    if ALIAS["wood"].startswith(NOHUE): HUE.pop("wood", None)
    try:
        _house(b)
    finally:
        HUE.clear(); ALIAS.clear()


def _house(b):
    P = np.array(b["p"], float); c = P.mean(0)
    e0, e1, e2, e3 = P[1] - P[0], P[2] - P[1], P[3] - P[2], P[0] - P[3]
    Lu = (np.linalg.norm(e0) + np.linalg.norm(e2)) / 2; Lv = (np.linalg.norm(e1) + np.linalg.norm(e3)) / 2
    U = (e0 - e2); U = U / (np.linalg.norm(U) + 1e-9); V = np.array([-U[1], U[0]])
    hu, hv = Lu / 2 - 0.02, Lv / 2 - 0.02
    yaw = yaw_of(U[0], U[1]); r = rot(yaw)
    kind, era = b["k"], b["e"]
    y0 = b["y"]; floors = max(1, int(round(b["h"] / 3.0)))
    fine = near_focus(c[0], c[1], 5.0)
    cx, cz = float(c[0]), float(c[1])
    sl = in_slice(cx, cz)
    def W(u, y, v): return (cx + U[0] * u + V[0] * v, y, cz + U[1] * u + V[1] * v)
    F = faces_of((cx, cz), (float(U[0]), float(U[1])), (float(V[0]), float(V[1])), hu, hv)
    dist = [road_dist(f.c[0] + f.n[0] * 2.5, f.c[1] + f.n[1] * 2.5) for f in F]
    fi = int(np.argmin(dist)); front = F[fi]
    back = F[fi ^ 1]; sides = [F[i] for i in range(4) if i not in (fi, fi ^ 1)]
    big = kind in BIG or hu * hv * 4 > 300
    shop = kind in ("shop", "bar", "store", "machiya")
    old = era in OLD or kind in TEMPLE or kind == "machiya"
    apart = kind == "apart"
    small = kind in ("shed", "annex", "mini") and hu * hv * 4 < 20
    # 바탕(기초): 가장 낮은 모서리 땅까지 내림
    gmin = min(hg(*W(su * hu, 0, sv * hv)[::2]) for su in (-1, 1) for sv in (-1, 1))
    base = 0.15 if (shop or big) else 0.4
    box("concrete", W(0, (min(gmin, y0) - 0.3 + y0 + base) / 2, 0), (2 * hu + 0.06, y0 + base - min(gmin, y0) + 0.3, 2 * hv + 0.06), r, tint(0.05))
    fh = 3.6 if big else FH
    hgt = floors * fh
    yb = y0 + base
    if old: wall = "plaster"
    elif big: wall = "plaster"
    elif apart: wall = "plaster_grey"
    else: wall = R.choice(["plaster", "plaster", "plaster_grey", "wood"] if era in ("s30", "s35", "s40") else ["plaster", "plaster_grey", "plaster_grey"])
    lower = None                                  # 아래층만 다른 마감(타일·나무결 사이딩·긁어낸 미장) + 층 띠가 물끊기
    if floors >= 2 and wall != "wood" and not (old or big or apart or shop) and era not in ("s30",) and R.random() < 0.35:
        lower = R.choice(["siding_wood", "kakiotoshi", tw(TW_APT), tw(TW_APT), tw(TW_SHOP)] if era != "h" else [tw(TW_NEW), sd(), sd(), sd(), "alc"])
    if lower:
        box(lower, W(0, yb + fh / 2, 0), (2 * hu, fh, 2 * hv), r)
        box(wall, W(0, yb + fh + (hgt - fh) / 2, 0), (2 * hu, hgt - fh, 2 * hv), r, tint(0.04))
    else:
        box(wall, W(0, yb + hgt / 2, 0), (2 * hu, hgt, 2 * hv), r, tint(0.04))
    globals()["WALL"] = wall; globals()["KIND"] = kind; globals()["LOWER"] = lower
    # 판벽: 옛집은 아래 2 m, 나무집은 전부
    for f in F:
        if old and not big:
            clap(f, -f.L / 2 + 0.05, f.L / 2 - 0.05, yb, yb + min(2.0, hgt - 0.3), "wood_dark", batten=True)
        elif wall == "wood":
            clap(f, -f.L / 2 + 0.05, f.L / 2 - 0.05, yb, yb + hgt - 0.1, "wood", batten=False)
    # 층 띠
    for k in range(1, floors):
        box("wood_dark" if old else "concrete", W(0, yb + k * fh, 0), (2 * hu + 0.08, 0.12, 2 * hv + 0.08), r)
    # 창
    for f in (F if (old and not sl) else []):   # 옛집(격자·장지)만 옛 창; 나머지는 dress_house 가 놓음
        isfront = f is front
        n = max(1, int(f.L / (3.0 if big else 2.4)))
        for k in range(floors):
            if isfront and k == 0 and (shop or apart): continue
            for i in range(n):
                u = -f.L / 2 + f.L * (i + 0.5) / n
                if isfront and k == 0 and abs(u - (-f.L * 0.25)) < 1.2: continue   # 현관 자리
                if in_bldg(*f.P(u, 0, 0.5)[0::2]): continue                         # 옆집이 붙은 벽
                if R.random() < (0.15 if big else 0.3): continue
                ww = 1.8 if big else R.choice([0.8, 1.2, 1.6])
                if ww > f.L - 0.6: ww = max(0.5, f.L - 0.6)
                wk = "wood" if old or (era in ("s30", "s35") and R.random() < 0.6) else "alu"
                lat = (old and k == 0 and R.random() < 0.6) or (kind == "machiya" and k == 0)
                window(f.P(u, yb + k * fh + 1.45, 0.005), f.yaw, ww, 1.2 if big else (1.0 if k else 1.1), kind=wk, lattice=lat,
                       depth_m="shoji" if lat or (wk == "wood" and R.random() < 0.4) else "interior")
    # 앞면: 가게 / 아파트 복도 / 현관
    f = front
    if shop:
        gw = f.L - 0.6
        box("interior", f.P(0, yb + 1.2, -0.05), (gw, 2.3, 0.1), f.r)
        if kind == "machiya":   # 앞 전체 격자
            nn = int(gw / 0.07)
            for i in range(nn + 1):
                box("wood", f.P(-gw / 2 + gw * i / nn, yb + 1.15, 0.05), (0.03, 2.3, 0.04), f.r, tint(0.05))
        elif R.random() < 0.35:   # 내린 셔터(닫은 가게)
            box("shutter", f.P(0, yb + 1.2, 0.04), (gw, 2.4, 0.03), f.r, tint(0.06))
            box("metal_light", f.P(0, yb + 2.55, 0.15), (gw + 0.1, 0.35, 0.3), f.r)
            box("metal_dark", f.P(0, y0 + 0.03, 0.06), (gw, 0.06, 0.05), f.r)
        else:                     # 진열창: 밝은 안벽 + 선반 + 물건, 앞에 맑은 유리(깊이 40 cm)
            D_ = 0.42
            box("plaster", f.P(0, yb + 1.2, 0.012), (gw, 2.3, 0.01), f.r, (0.95, 0.93, 0.88))
            for sy in (0.45, 1.0, 1.55):
                box("wood", f.P(0, yb + sy, 0.2), (gw - 0.1, 0.03, 0.34), f.r, tint(0.06))
                u = -gw / 2 + 0.1
                while u < gw / 2 - 0.2:
                    bw_ = R.uniform(0.08, 0.3); bh_ = R.uniform(0.1, 0.4)
                    if R.random() < 0.8:
                        box("plastic", f.P(u + bw_ / 2, yb + sy + 0.015 + bh_ / 2, R.uniform(0.12, 0.28)), (bw_, bh_, R.uniform(0.08, 0.2)), f.r,
                            R.choice([(0.9, 0.3, 0.2), (0.95, 0.85, 0.3), (0.3, 0.5, 0.8), (0.95, 0.95, 0.9), (0.4, 0.7, 0.4), (0.8, 0.6, 0.4)]))
                    u += bw_ + R.uniform(0.01, 0.06)
            for sx in (-1, 1): box("metal_light", f.P(sx * gw / 2, yb + 1.15, D_ / 2), (0.05, 2.3, D_), f.r)
            box("metal_light", f.P(0, yb + 0.12, D_ / 2), (gw, 0.24, D_), f.r, (0.7, 0.7, 0.7))     # 아랫턱
            box("glass_clear", f.P(0, yb + 1.25, D_), (gw - 0.1, 2.0, 0.008), f.r)
            for du in np.arange(-gw / 2, gw / 2 + 0.01, gw / max(1, int(gw / 1.8))):
                box("metal_light", f.P(float(du), yb + 1.15, D_ + 0.02), (0.05, 2.3, 0.05), f.r)
            box("metal_light", f.P(0, yb + 2.45, D_ / 2 + 0.05), (gw + 0.1, 0.35, D_ + 0.1), f.r)            # 셔터 통
        if kind != "machiya":                                                             # 테라초 문턱
            box("terrazzo", f.P(0, y0 + 0.04, 0.45), (gw, 0.1, 0.9), f.r, tint(0.04))
        if R.random() < 0.45:                                                              # 쌓아 둔 골판지 상자
            u = R.choice([-1, 1]) * (gw / 2 - 0.4); yy = y0
            for i in range(R.randint(1, 4)):
                sx, sy, sz = R.uniform(0.35, 0.6), R.uniform(0.25, 0.45), R.uniform(0.3, 0.45)
                box("cardboard", f.P(u + R.uniform(-0.06, 0.06), yy + sy / 2, 0.6), (sx, sy, sz), f.r @ Matrix.Rotation(R.uniform(-0.2, 0.2), 3, 'Z'), tint(0.08))
                yy += sy
        sc = R.choice(SIGN)
        box("sign", f.P(0, yb + 3.0, 0.08), (min(gw, 4.5), 0.55, 0.08), f.r, sc)          # 간판 바탕
        decal("signh", f.P(0, yb + 3.0, 0.122), min(gw, 4.5) - 0.08, 0.47, f.r)             # 지어낸 가게 이름
        if R.random() < 0.55:                                                              # 천 차양
            box("cloth", f.P(0, yb + 2.55, 0.55), (gw, 0.03, 1.1), f.r @ Matrix.Rotation(-0.35, 3, 'X'), R.choice(SIGN))
        if kind == "bar" or R.random() < 0.3:                                              # 내민 세로 간판
            box("sign", f.P(f.L / 2 - 0.2, yb + 3.2, 0.5), (0.08, 1.4, 0.45), f.r, R.choice(SIGN))
            vi = R.randrange(64)
            for sx in (-1, 1):
                decal("signv", f.P(f.L / 2 - 0.2 + sx * 0.042, yb + 3.2, 0.5), 0.4, 1.34, f.r @ Matrix.Rotation(sx * math.pi / 2, 3, 'Y'), vi)
        if R.random() < 0.4:                                                               # 세워 둔 간판
            p = f.P(R.uniform(-gw / 3, gw / 3), y0, 0.9)
            box("sign", (p[0], y0 + 0.45, p[2]), (0.5, 0.9, 0.05), f.r @ Matrix.Rotation(0.15, 3, 'X'), R.choice(SIGN))
    elif apart:
        for k in range(1, floors):
            yy = yb + k * fh
            box("concrete", f.P(0, yy - 0.08, 0.6), (f.L + 0.4, 0.16, 1.2), f.r)
            box("concrete", f.P(0, yy + 0.5, 1.17), (f.L + 0.4, 1.0, 0.08), f.r)
        for k in range(floors):
            for u in np.arange(-f.L / 2 + 1.5, f.L / 2 - 0.5, 3.2):
                door(f, float(u), yb + k * fh, w=0.85, kind="metal_light", glass=False)
        se = f.P(f.L / 2 + 0.7, 0, 0.6)                                                    # 바깥 쇠계단
        for k in range(1, floors):
            for i in range(16):
                y_ = yb + (k - 1) * fh + i * fh / 16
                box("steel_tread", (se[0] + f.n[0] * (-0.2 + i * 0.25) * 0 + f.t[0] * 0, y_, se[2]), (0.9, 0.04, 0.26),
                    f.r @ Matrix.Rotation(0, 3, 'Y'))
    else:
        du = -f.L * 0.25
        door(f, du, yb, w=1.6 if not small else 0.8, kind=R.choice(["wood_dark", "metal_light"]))
        if not small: decal("plate", f.P(du + (0.95 if not small else 0.55), yb + 1.55, 0.035), 0.27, 0.1, f.r)   # 문패
        box("tin" if R.random() < 0.5 else "roof_tile", f.P(du, yb + 2.35, 0.45), (2.1, 0.05, 0.9), f.r @ Matrix.Rotation(-0.25, 3, 'X'))
        box("concrete", f.P(du, (y0 + yb) / 2 - 0.05, 0.35), (1.4, yb - y0 + 0.2, 0.6), f.r)
        if not small:
            mp = f.P(du + 1.25, y0, 0.25); mailbox(mp, f.yaw)
            if R.random() < 0.6: potplants(f, du - 1.6, y0, R.randint(2, 4))
            if R.random() < 0.15: bike(f.P(du + 2.2, y0, 0.7), f.yaw + math.pi / 2)
    # 선홈통 + 실외기
    for f in (front, back):
        cyl("metal_gutter", f.P(f.L / 2 - 0.12, yb, 0.08), (0, 1, 0), hgt, 0.035, n=8)
    if not small and not old and R.random() < 0.7:
        f = R.choice(sides + [back])
        u = R.uniform(-f.L / 2 + 0.6, f.L / 2 - 0.6)
        box("plastic", f.P(u, y0 + 0.31, 0.2), (0.8, 0.58, 0.3), f.r, tint(0.04))
        cyl("interior", f.P(u, y0 + 0.31, 0.355), (f.n[0], 0, f.n[1]), 0.01, 0.2, n=14)
    # 베란다 + 빨래
    if floors >= 2 and not old and not big and not apart and R.random() < 0.45:
        f = back if R.random() < 0.6 else front
        bw = min(f.L * 0.6, 4.5); yy = yb + fh
        box("concrete", f.P(0, yy - 0.08, 0.5), (bw, 0.15, 1.0), f.r)
        for u in np.arange(-bw / 2, bw / 2 + 0.01, 0.15):
            box("metal_light", f.P(float(u), yy + 0.5, 0.97), (0.02, 1.0, 0.02), f.r)
        box("metal_light", f.P(0, yy + 1.0, 0.97), (bw, 0.04, 0.05), f.r)
        a = f.P(-bw / 2 + 0.3, 0, 0.7); bb = f.P(bw / 2 - 0.3, 0, 0.7)
        laundry(a, bb, yy + 1.85)
    if True:
        dress_house(F, front, y0, yb, hgt, floors, fh, -front.L * 0.25 if not (shop or apart) else 99, small, old, lite=not sl, wins=sl or not old)
    # 간판건축(看板建築): 가게 앞에 지붕을 가리는 납작한 벽 + 위 돌림띠
    ye = yb + hgt
    if (kind == "kanban" or (kind in ("shop", "store", "bar") and floors >= 2 and era in OLD + ("s30", "s35", "s40") and R.random() < 0.55)) and not big:
        km = R.choice([tw(TW_SHOP_OLD), tw(TW_SHOP_OLD), "kushibiki", "kakunami", tw(TW_SHOP_OLD), "kakiotoshi", "namako" if era in OLD else "kushibiki"])
        ph = R.uniform(1.3, 2.0)
        box(km, front.P(0, ye + ph / 2 - 0.1, 0.07), (front.L + 0.06, ph + 0.2, 0.14), front.r)
        box("concrete", front.P(0, ye + ph + 0.05, 0.12), (front.L + 0.2, 0.16, 0.26), front.r, tint(0.04))   # 위 돌림띠
        box("concrete", front.P(0, ye - 0.05, 0.12), (front.L + 0.12, 0.1, 0.2), front.r, tint(0.04))         # 처마 띠
        for sx in (-1, 1):                                                                                     # 양 끝 기둥형 띠
            box("concrete", front.P(sx * (front.L / 2 - 0.08), ye + ph / 2, 0.15), (0.16, ph, 0.08), front.r, tint(0.04))
        if R.random() < 0.6:
            decal("signh", front.P(0, ye + ph * 0.55, 0.142), min(front.L - 0.6, 3.6), 0.5, front.r)
    if big or apart:
        box("concrete", W(0, ye + 0.05, 0), (2 * hu + 0.1, 0.1, 2 * hv + 0.1), r)
        for f in F:
            box("concrete", f.P(0, ye + 0.4, 0.0), (f.L + 0.1, 0.7, 0.15), f.r)
        return
    roof = "tile" if old or (R.random() < (0.65 if era in ("s30", "s35", "s40") else 0.35)) else "tin"
    if kind in ("shed", "warehouse") or small: roof = "tin"
    ridge_v = hv >= hu      # 용마루는 긴 쪽
    if kind == "machiya" or shop:   # 마치야·가게: 다닥다닥 붙은 상점가는 평입(平入り) — 용마루가 길과 나란함
        ridge_v = abs(front.n[0] * U[0] + front.n[1] * U[1]) > 0.7
    kk = 0.45 if roof == "tile" else 0.3
    oe = 0.75 if kind in TEMPLE else (0.5 if not small else 0.3)
    ws = 6 if fine else 0
    og = 0.08 if shop else 0.35   # 붙은 가게는 박공 쪽 처마를 거의 안 냄(옆집 앞으로 안 나오게)
    if ridge_v:
        roof_gable(cx, cz, hu, hv, ye, kk, oe, og, yaw, roof, rafters=fine and old, wave_seg=ws, gutter=not small)
    else:
        roof_gable(cx, cz, hv, hu, ye, kk, oe, og, yaw + math.pi / 2 * (1 if True else -1), roof, rafters=fine and old, wave_seg=ws, gutter=not small)
    # 박공 벽(지붕 밑 삼각)
    hu_, hv_ = (hu, hv) if ridge_v else (hv, hu)
    yw_ = yaw if ridge_v else yaw + math.pi / 2
    for sv in (-1, 1):
        tri = [Vector((-hu_, ye, sv * hv_)), Vector((hu_, ye, sv * hv_)), Vector((0, ye + hu_ * kk, sv * hv_))]
        R3 = rot(yw_)
        prim(wall, [Vector((cx, 0, cz)) + R3 @ v for v in tri], [(0, 1, 2)], tint(0.04))


exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dress_slice.py")).read())
t0 = 0
for b in D["B"]:
    _c = np.array(b["p"], float).mean(0)
    R.seed(f"house {_c[0]:.1f} {_c[1]:.1f}")      # 집마다 제 난수 → 한 집을 손봐도 다른 집 모양은 그대로
    try:
        house(b)
    except Exception as ex:
        print("house fail", b["k"], ex)
arcade_build(D["roads"])                          # 역 앞 아케이드(hero_city.py)
kaido_dress(D["roads"])                            # 宿場 길가(hero_studio.py)
transit_build(D["roads"])                          # 버스·택시·주차·자전거(hero_transit.py)
school_build()                                     # 県立朝霧高校 구름다리·교정(hero_school.py)
shrine_build()                                     # 朝霧神社·湧水(hero_shrine.py)
town_build()                                       # 주택가·고가 아래(hero_town.py)
railway_build()                                    # 아사기리선 복선 선로·전차선(hero_station.py)
mountain_build()                                   # 朝霧山(裏山) 정상 전망대·가드레일 찻길·숲 미로(hero_mountain.py)
roads_build(D["roads"])                            # 보행자 중심 신호등·횡단보도·止まれ·절벽 가드레일(hero_roads.py)
alleys_build()                                     # 틈새 비밀 반지하(霧屋)·2층 고서찻집(あさぎり二階)·관통 抜け道(hero_alleys.py)
for _g in GAPS:
    R.seed(_g["seed"]); gap_dress(_g)
print("houses done")


# ------------------------------------------------------------------ 석축(돌쌓기 줄)
def pieces(L, src):
    out = []
    for q in L:
        P = np.array(q["p"], float)
        a = (P[0] + P[3]) / 2; b_ = (P[1] + P[2]) / 2; half = float(np.linalg.norm(P[0] - P[3]) / 2)
        if np.linalg.norm(b_ - a) < 0.05: continue
        out.append(dict(a=a, b=b_, half=half, y0=q["y"], top=q["y"] + q["h"], src=src))
    return out


WALLP = pieces(D["walls"], "seokchuk")
HS = pieces(D["hstone"], "hand")
SLAB = []   # 벽이 아닌 돌(바닥·덮개·디딤돌·보)
for p in HS:
    L = float(np.linalg.norm(p["b"] - p["a"]))
    if p["half"] <= 0.32 and p["top"] - p["y0"] >= 0.45: WALLP.append(p)
    else: SLAB.append(p)


def chains(ps):
    ps = list(ps); used = [False] * len(ps); out = []
    ends = {}
    for i, p in enumerate(ps):
        ends.setdefault((round(p["a"][0] * 2), round(p["a"][1] * 2)), []).append(i)
    for i in range(len(ps)):
        if used[i]: continue
        ch = [i]; used[i] = True; cur = ps[i]
        while True:
            k = (round(cur["b"][0] * 2), round(cur["b"][1] * 2)); nxt = None
            for dk0 in (-1, 0, 1):
                for dk1 in (-1, 0, 1):
                    for j in ends.get((k[0] + dk0, k[1] + dk1), ()):
                        if not used[j] and np.linalg.norm(ps[j]["a"] - cur["b"]) < 0.35 and abs(ps[j]["half"] - cur["half"]) < 0.06 and ps[j]["src"] == cur["src"]:
                            nxt = j; break
                    if nxt is not None: break
                if nxt is not None: break
            if nxt is None: break
            used[nxt] = True; ch.append(nxt); cur = ps[nxt]
        out.append([ps[j] for j in ch])
    return out


def underground(x, z):   # 숨은 방·굴 안(햇빛 없음): 풀·담쟁이·물구멍 안 둠
    for rm in HAND.get("rooms", []):
        x0, x1, z0, z1 = rm["rect"]
        if x0 - 0.6 <= x <= x1 + 0.6 and z0 - 0.6 <= z <= z1 + 0.6: return True
    for tn in HAND.get("tunnels", []) + HAND.get("basements", []):
        P = np.array(tn["p"], float)
        for a, b in zip(P[:-1], P[1:]):
            d = b - a; L = float(np.linalg.norm(d)); t = max(0.0, min(1.0, float(np.dot([x, z] - a, d)) / (L * L + 1e-9)))
            if np.linalg.norm(a + d * t - [x, z]) < tn["w"] / 2 + 0.6: return True
    return False


COURSE = [0.30, 0.26, 0.34]
def masonry_run(run, side, capc=None):
    """한 줄(이어진 토막들)의 한쪽 면에 돌쌓기. 윗선은 토막 높이를 고르게 이은 비탈(계단식 아님)."""
    pts = [run[0]["a"]] + [p["b"] for p in run]
    half = run[0]["half"]
    seg = []; s = 0.0
    for p in run:
        d = p["b"] - p["a"]; L = float(np.linalg.norm(d)); t = d / L; n = np.array([-t[1], t[0]]) * side
        seg.append((s, s + L, p["a"], t, n, p)); s += L
    Ltot = s
    tops = np.array([p["top"] for p in run]); bots = np.array([p["y0"] for p in run])
    k = 2 if len(tops) > 4 else 0
    sm = np.convolve(np.pad(tops, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), mode="valid") if k else tops
    mids = np.array([(a + b) / 2 for a, b, *_ in seg])
    def top(u): return float(np.interp(u, mids, sm))
    def bot(u): return float(np.interp(u, mids, bots))
    def at(u):
        for (a0, a1, pa, t, n, p) in seg:
            if u <= a1 or (a0, a1) == seg[-1][:2]:
                q = pa + t * (u - a0); return q, t, n
    # 노출 판단: 바깥 땅이 윗선보다 0.4 m 넘게 낮은 토막만
    exp_ = []
    for (a0, a1, pa, t, n, p) in seg:
        q = pa + t * ((a1 - a0) / 2) + n * (half + 0.8)
        exp_.append(hg(float(q[0]), float(q[1])) < p["top"] - 0.4)
    if not any(exp_): return 0
    ybase = math.floor(min(bots) / 0.9) * 0.9
    stoneK = "stone"
    nst = 0
    y = ybase; row = 0
    while y < max(sm) - 0.06:
        h = COURSE[row % 3]
        u = -R.uniform(0.1, 0.45) if row % 2 else 0.0
        while u < Ltot:
            Ls = R.uniform(0.45, 0.85); ua, ub = max(u, 0.0), min(u + Ls, Ltot); u += Ls
            if ub - ua < 0.12: continue
            um = (ua + ub) / 2
            si = min(int(np.searchsorted([sg[1] for sg in seg], um)), len(seg) - 1)
            if not exp_[si]: continue
            tp = min(top(ua + 0.03), top(ub - 0.03))
            if y + 0.09 > tp or y + h < bot(um) - 0.05: continue
            hh = min(h, tp - y)
            q, t, n = at(um)
            dep = min(0.4, 2 * half)                       # 얇은 벽은 돌 깊이도 벽 두께 안에서
            c = (float(q[0] + n[0] * (half - dep / 2 + R.uniform(-0.015, 0.015))), y + hh / 2, float(q[1] + n[1] * (half - dep / 2)))
            rr = rot(yaw_of(t[0], t[1])) @ Matrix.Rotation(R.uniform(-0.015, 0.015), 3, 'Z')
            box(stoneK, c, (ub - ua - 0.022, hh * R.uniform(0.9, 1.0) - 0.022, dep), rr, tint(0.1, R.uniform(-0.03, 0.04)))
            nst += 1
        y += h; row += 1
    # 속 채움(줄눈), 갓돌, 물구멍, 틈 풀
    for i, (a0, a1, pa, t, n, p) in enumerate(seg):
        if not exp_[i]: continue
        L = a1 - a0; qm = pa + t * (L / 2); tp = (top(a0) + top(a1)) / 2
        dark = underground(float(qm[0]), float(qm[1]))
        box("mortar", (float(qm[0]), (p["y0"] + tp) / 2, float(qm[1])), (L + 0.02, tp - p["y0"], max(0.05, 2 * half - 0.05)), rot(yaw_of(t[0], t[1])))   # 줄눈 속: 벽 두께 안
        # 갓돌: 윗선 비탈 따라 기움
        ya, yb_ = top(a0), top(a1)
        cw = min(0.5, 2 * half + 0.08)
        cap = (float(qm[0] + n[0] * (half + 0.04 - cw / 2)), (ya + yb_) / 2 + 0.06, float(qm[1] + n[1] * (half + 0.04 - cw / 2)))
        box("stone_cut", cap, (math.hypot(L, yb_ - ya) + 0.01, 0.12, cw), rot(yaw_of(t[0], t[1])) @ Matrix.Rotation(math.atan2(yb_ - ya, L), 3, 'Z'), capc or tint(0.05))
        if not dark and tp - p["y0"] > 1.6 and int(a0) % 3 == 0:
            g = hg(float(qm[0] + n[0] * (half + 0.8)), float(qm[1] + n[1] * (half + 0.8)))
            cyl("pipe", (float(qm[0] + n[0] * (half - 0.3)), g + 0.45, float(qm[1] + n[1] * (half - 0.3))), (float(n[0]), -0.05, float(n[1])), 0.42, 0.05, n=10, caps=False)
        if not dark and R.random() < 0.55:   # 틈 풀
            u = R.uniform(0, L); q = pa + t * u
            yy = R.choice([hg(float(q[0] + n[0] * (half + 0.3)), float(q[1] + n[1] * (half + 0.3))), R.uniform(p["y0"], tp)])
            tuft("grass_blade", (float(q[0] + n[0] * (half + 0.01)), yy, float(q[1] + n[1] * (half + 0.01))), h=R.uniform(0.15, 0.35), n=R.randint(4, 9))
    # 담쟁이: 몇 줄에만, 윗선에서 아래로
    if Ltot > 4 and R.random() < 0.22 and not underground(float(pts[0][0]), float(pts[0][1])):
        u0 = R.uniform(0, Ltot - 3); w = R.uniform(1.5, min(5.0, Ltot - u0))
        for k in range(int(w / 0.6)):
            u = u0 + k * 0.6; q, t, n = at(u); tp = top(u); hang = R.uniform(0.6, min(2.5, tp - bot(u)))
            cc = (float(q[0] + n[0] * (half + 0.06)), tp - hang / 2, float(q[1] + n[1] * (half + 0.06)))
            leafcards("card_leaf", cc, (0.35, hang / 2, 0.08), int(70 * hang), leafcol((0.75, 0.95, 0.62), 0.35), size=0.08, seed=u)
    return nst


nst = 0
CH_ = chains(WALLP)
for run in CH_:
    for side in (1, -1):
        nst += masonry_run(run, side)
print("walls: runs", len(CH_), "stones", nst)
for p in SLAB:   # 바닥·덮개·디딤돌: 다듬은 돌 판
    d = p["b"] - p["a"]; L = float(np.linalg.norm(d)); t = d / L; m_ = (p["a"] + p["b"]) / 2
    box("stone_cut", (float(m_[0]), (p["y0"] + p["top"]) / 2, float(m_[1])), (L, p["top"] - p["y0"], 2 * p["half"]), rot(yaw_of(t[0], t[1])), tint(0.06))


# ------------------------------------------------------------------ 계단: 디딤돌(코 모서리·닳은 자국) + 손잡이
def treads(L):
    for q in L:
        P = np.array(q["p"], float); a = (P[0] + P[3]) / 2; b_ = (P[1] + P[2]) / 2; half = float(np.linalg.norm(P[0] - P[3]) / 2)
        d = b_ - a; Ln = float(np.linalg.norm(d))
        if Ln < 0.02: continue
        t = d / Ln; m_ = (a + b_) / 2; top = q["y"] + q["h"]; rr = rot(yaw_of(t[0], t[1]))
        box("stone_cut", (float(m_[0]), top - 0.09, float(m_[1])), (Ln + 0.03, 0.18, 2 * half), rr, tint(0.06))
        box("stone", (float(m_[0]), (q["y"] + top - 0.18) / 2, float(m_[1])), (Ln, top - 0.18 - q["y"], 2 * half - 0.02), rr, tint(0.08))
        box("worn", (float(m_[0]), top + 0.002, float(m_[1])), (Ln * 0.8, 0.003, half * 0.9), rr)   # 가운데 닳은 자국
treads(D["hstep"])


def handrail(pts3, side_off, posts=1.6, h=0.9):
    pts3 = [Vector(p) for p in pts3]
    for a, b in zip(pts3[:-1], pts3[1:]):
        d = b - a; dh = Vector((d.x, 0, d.z))
        if dh.length < 1e-3: continue
        n = Vector((-dh.z, 0, dh.x)).normalized() * side_off
        A_, B_ = a + n + Vector((0, h, 0)), b + n + Vector((0, h, 0))
        cyl("metal_dark", A_, B_ - A_, (B_ - A_).length, 0.024, n=8)
        k = max(1, int(dh.length / posts))
        for i in range(k + 1):
            p = a.lerp(b, i / k) + n
            cyl("metal_dark", p - Vector((0, 0.1, 0)), (0, 1, 0), h + 0.1, 0.022, n=6)


def stair_polyline(st):
    P = np.array(st["p"], float); y = st["y"]
    return [(float(p[0]), float(yy), float(p[1])) for p, yy in zip(P, y)]
for st in HAND.get("stairs", []) + HAND.get("cuts", []):
    handrail(stair_polyline(st), st["w"] / 2 - 0.12)


def stair_dress(st, tread="stone_cut", riser_m="riser"):
    """손 배치 계단(export 의 HSTEP 덩어리) 위에: 쪼갠 화강석 디딤판(앞 턱 3 cm) + 챌판 + 틈 풀."""
    P = np.array(st["p"], float); Y = np.array(st["y"], float)
    cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = np.arange(0, cs[-1], 0.05); px = np.interp(s, cs, P[:, 0]); pz = np.interp(s, cs, P[:, 1]); py = np.interp(s, cs, Y)
    rise = Y[-1] - Y[0]; nstep = max(1, int(np.ceil(abs(rise) / 0.17)))
    lev = np.round((py - Y[0]) / (rise / nstep)) * (rise / nstep) + Y[0] if rise else py
    w = st["w"]; npc = max(1, int(round(w / 0.85))); pw = w / npc
    k0 = 0; up = 1 if rise >= 0 else -1
    for k in range(1, len(s)):
        if lev[k] == lev[k0] and k != len(s) - 1: continue
        d = np.array([px[k] - px[k0], pz[k] - pz[k0]]); Ln = float(np.linalg.norm(d))
        if Ln > 0.05:
            t = d / Ln; n = np.array([-t[1], t[0]]); rr = rot(yaw_of(t[0], t[1]))
            y = lev[k0] + 0.02
            m_ = np.array([(px[k] + px[k0]) / 2, (pz[k] + pz[k0]) / 2]) - t * up * 0.015     # 아래쪽으로 3 cm 턱
            wear = R.uniform(0, 1)
            for j in range(npc):                                                     # 디딤판 폭을 몇 장으로
                c = m_ + n * ((j + 0.5) * pw - w / 2) + t * R.uniform(-0.008, 0.008)
                box(tread, (float(c[0]), y + 0.025, float(c[1])), (Ln + 0.03, 0.05 + R.uniform(-0.006, 0.006), pw - 0.014), rr,
                    tint(0.07, 0.02 if wear > 0.6 else 0.0))
            if k != len(s) - 1 and abs(lev[k] - lev[k0]) > 0.05:                     # 챌판(다음 단과의 높이차)
                lo, hi = sorted((lev[k0], lev[k])); q = np.array([px[k], pz[k]]) - t * up * 0.012 * (1 if lev[k] > lev[k0] else -1)
                box(riser_m, (float(q[0]), (lo + hi) / 2 + 0.02, float(q[1])), (0.025, hi - lo - 0.04, w - 0.02), rr, tint(0.06))
            for side in (1, -1):                                                     # 단 끝·벽 밑 풀
                if R.random() < 0.45:
                    c = np.array([px[k0], pz[k0]]) + t * Ln * R.uniform(0.2, 0.8) + n * side * (w / 2 - R.uniform(0.04, 0.12))
                    tuft("grass_blade", (float(c[0]), y + 0.05, float(c[1])), h=R.uniform(0.08, 0.22), n=R.randint(4, 9), spread=0.07)
            if R.random() < 0.12:                                                    # 디딤판 앞 이끼 띠
                c = np.array([px[k0], pz[k0]]) + t * Ln * 0.5 + n * R.uniform(-w / 3, w / 3)
                box("grass", (float(c[0]), y + 0.052, float(c[1])), (Ln * 0.5, 0.004, R.uniform(0.2, 0.6)), rr, tint(0.1))
        k0 = k
for st in HAND.get("stairs", []):
    stair_dress(st, "stone_cut" if st.get("w", 2) <= 3.2 else "conc_broom", "riser")
for st in HAND.get("cuts", []):
    stair_dress(st, "stone_cut", "kenchi")

SAMPLE = {"tactile": [], "manhole": []}   # 확인 샷용 위치 몇 개(빌드 끝에 출력)
RLIFT = 0.25   # 길 겉면 = 땅(또는 길 높이 h) + 25 cm (town_3d.py RIB lift)
# 마을 곳곳 계단 길(지형 비탈) → 17 cm 단 디딤돌
nsteps = 0
for rd in D["roads"]:
    if rd["kind"] != "stairs" or len(rd["pts"]) < 2: continue
    P = np.array(rd["pts"], float)
    if sum(np.linalg.norm(np.diff(P, axis=0), axis=1)) > 3:     # 계단 위·아래 끝: 노란 점자 블록 띠(길 겉면 = 땅 + 8 cm 위)
        for (q, tt, ye) in ((P[0], P[0] - P[1], 0), (P[-1], P[-1] - P[-2], -1)):
            tt = tt / (np.linalg.norm(tt) + 1e-9); c = q - tt * 0.35          # 길 끝 안쪽
            if in_bldg(float(c[0]), float(c[1]), 0.1): continue
            yr = hg(float(c[0]), float(c[1])) + 0.03                                 # 지형에 밀착(붕뜸 방지)
            box("tactile", (float(c[0]), yr, float(c[1])), (0.6, 0.05, min(rd["w"], 3.0) * 0.8), rot(yaw_of(tt[0], tt[1])))
            if len(SAMPLE["tactile"]) < 3: SAMPLE["tactile"].append((float(c[0]), float(c[1])))
    P = np.array(rd["pts"], float)
    cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    if cs[-1] < 1.0: continue
    s = np.arange(0, cs[-1], 0.05); xs = np.interp(s, cs, P[:, 0]); zs = np.interp(s, cs, P[:, 1])
    ys_raw = np.array([hg(x, z) for x, z in zip(xs, zs)])
    # 지형 1m 격자에 45~70도 급경사 꺾임(男坂·石橋石段·堤防階段 등)이 있으면 35.8도 이하 매끄러운 보행 프로파일로 보정
    ys = ys_raw.copy()
    max_step = 0.05 * 0.72
    for k in range(1, len(ys)):
        if ys[k] < ys[k - 1] - max_step: ys[k] = ys[k - 1] - max_step
    for k in range(len(ys) - 2, -1, -1):
        if ys[k] < ys[k + 1] - max_step: ys[k] = ys[k + 1] - max_step
    smoothed_stair = float(np.max(ys - ys_raw)) > 0.12
    nm_rd = rd.get("name", "")
    is_levee = "堤防" in nm_rd
    stone = (nm_rd.find("石") >= 0 or rd["w"] <= 2.5) and not is_levee
    total_rise = abs(float(ys[-1] - ys[0]))
    rise = 0.17; lev = np.round(ys / rise) * rise; k0 = 0; w = rd["w"]
    for k in range(1, len(s)):
        if lev[k] != lev[k0] or k == len(s) - 1:
            d = np.array([xs[k] - xs[k0], zs[k] - zs[k0]]); Ln = float(np.linalg.norm(d))
            if Ln > 0.05:
                t = d / Ln; m_ = ((xs[k] + xs[k0]) / 2, (zs[k] + zs[k0]) / 2); top = max(lev[k0], lev[k]) + 0.02
                rr = rot(yaw_of(t[0], t[1]))
                up = 1 if lev[k] >= lev[k0] else -1
                nn = np.array([-t[1], t[0]])
                # 양쪽 바깥 지형 높이까지 바닥 기초를 뻗어 3m 횡경사에서도 계단 밑 붕뜸 완전 차단
                yl = hg(float(m_[0] + nn[0] * (w * 0.55)), float(m_[1] + nn[1] * (w * 0.55)))
                yr = hg(float(m_[0] - nn[0] * (w * 0.55)), float(m_[1] - nn[1] * (w * 0.55)))
                y_bot = min(top - 1.40, min(yl, yr) - 0.65)
                base_h = max(0.80, top - 0.02 - y_bot)
                box("riser" if stone else "concrete", (m_[0], y_bot + base_h * 0.5, m_[1]), (Ln + 0.06, base_h, w), rr, tint(0.05))
                npc = max(1, int(round(w / 0.85))) if stone else 1; pw = w / npc
                mm = np.array(m_) - t * up * 0.02                                            # 디딤판 앞 턱
                for j in range(npc):
                    c = mm + nn * ((j + 0.5) * pw - w / 2)
                    box("stone_cut" if stone else "conc_broom", (float(c[0]), top - 0.005, float(c[1])), (Ln + 0.04, 0.05 + R.uniform(-0.008, 0.008), pw - 0.016), rr, tint(0.08))
                # 측면 연석·측벽(堤防 계단 양쪽 / 비탈 횡경사 노출면)
                for side, y_side in ((1, yl), (-1, yr)):
                    if is_levee or (total_rise > 1.2 and top - y_side > 0.35):
                        cp = np.array(m_) + nn * side * (w * 0.5 + 0.09)
                        if not in_bldg(float(cp[0]), float(cp[1]), 0.15):
                            ch = max(0.55, (top + 0.14) - (y_side - 0.55))
                            box("stone_cut" if stone else "concrete", (float(cp[0]), (y_side - 0.55) + ch * 0.5, float(cp[1])),
                                (Ln + 0.08, ch, 0.20), rr, tint(0.05))
                for side in (1, -1):
                    if R.random() < 0.45:
                        c = np.array([xs[k0], zs[k0]]) + t * Ln * R.uniform(0.15, 0.85) + nn * side * (w / 2 - R.uniform(0.03, 0.12))
                        tuft("grass_blade", (float(c[0]), top + 0.02, float(c[1])), h=R.uniform(0.08, 0.25), n=R.randint(4, 10), spread=0.07)
                nsteps += 1
            k0 = k
    # 급경사 지형 꺾임 보정된 계단은 부드러운 경사 충돌 쐐기(hramp)를 깔아 모든 계단 100% 보행 가능하게!
    if smoothed_stair:
        step_k = 24   # 약 1.2 m 구간마다 쐐기 1개
        idxs = list(range(0, len(s) - 1, step_k))
        if idxs[-1] != len(s) - 1: idxs.append(len(s) - 1)
        for ia, ib in zip(idxs[:-1], idxs[1:]):
            dx, dz = float(xs[ib] - xs[ia]), float(zs[ib] - zs[ia])
            Ld = math.hypot(dx, dz)
            if Ld < 0.15: continue
            F_st = mkface((float(xs[ia]), float(zs[ia])), (dx / Ld, dz / Ld), w)
            ya0, ya1 = float(ys[ia]) + 0.04, float(ys[ib]) + 0.04
            hramp(F_st, -w * 0.5, w * 0.5, -0.05, Ld + 0.05, ya0 - 0.35, ya0, ya1, "stone" if stone else "concrete", y_lo1=ya1 - 0.35)
    # 위·아래 끝 수평 참(踊り場) 마감 — 도로·제방과 계단 사이 턱·틈새 제거(바깥으로 돌출되지 않게 안쪽 밀착)
    if cs[-1] > 2.5:
        for (ep, tvec) in ((P[0], P[1] - P[0]), (P[-1], P[-2] - P[-1])):
            tL = float(np.linalg.norm(tvec))
            if tL < 0.1: continue
            tv = tvec / tL; ap = ep + tv * 0.18
            if in_bldg(float(ap[0]), float(ap[1]), 0.25): continue
            ya = hg(float(ap[0]), float(ap[1]))
            box("stone_cut" if stone else "conc_broom", (float(ap[0]), ya - 0.24, float(ap[1])),
                (0.60, 0.44, w + 0.04), rot(yaw_of(tv[0], tv[1])), tint(0.04))
    if cs[-1] > 3 and w <= 3.2:
        pts_hr = [(float(x), float(y), float(z)) for x, y, z in zip(xs[::16], ys[::16], zs[::16])]
        if len(pts_hr) < 2 or math.hypot(pts_hr[-1][0] - xs[-1], pts_hr[-1][2] - zs[-1]) > 0.3:
            pts_hr.append((float(xs[-1]), float(ys[-1]), float(zs[-1])))
        handrail(pts_hr, w / 2 - 0.10)
        if is_levee or any(k_nm in nm_rd for k_nm in ("男坂", "石橋", "谷口", "心臓破り", "谷頭", "墓地脇")):
            handrail(pts_hr, -(w / 2 - 0.10))
print("town steps", nsteps)


# ------------------------------------------------------------------ 다리: 판석 3장 + 기둥·난간
for br in HAND.get("bridges", []):
    a, b_ = np.array(br["p"][0], float), np.array(br["p"][1], float); y = br["y"]; d = b_ - a; L = float(np.linalg.norm(d)); t = d / L
    n = np.array([-t[1], t[0]]); rr = rot(yaw_of(t[0], t[1]))
    for i, o in enumerate((-1, 0, 1)):
        c = (a + b_) / 2 + n * o * br["w"] / 3
        box("stone_cut", (float(c[0]), y - 0.13, float(c[1])), (L + 0.3, 0.26, br["w"] / 3 - 0.02), rr, tint(0.07))
    for side in (1, -1):
        for u in (0.15, L / 2, L - 0.15):
            p = a + t * u + n * side * (br["w"] / 2 - 0.1)
            box("stone_cut", (float(p[0]), y + 0.35, float(p[1])), (0.2, 0.7, 0.2), rr, tint(0.05))
        p = a + t * (L / 2) + n * side * (br["w"] / 2 - 0.1)
        box("stone_cut", (float(p[0]), y + 0.62, float(p[1])), (L, 0.12, 0.14), rr, tint(0.05))


# ------------------------------------------------------------------ 굴: 둥근 천장 + 개울 쪽 돌 테두리 / 방: 들보·마루판
for tn in HAND.get("tunnels", []):
    P = np.array(tn["p"], float); top = max(tn["y"]) + tn["h"]; hw = tn["w"] / 2
    for i in range(len(P) - 1):
        a, b_ = P[i], P[i + 1]; d = b_ - a; L = float(np.linalg.norm(d)); t = d / L; n = np.array([-t[1], t[0]])
        rr = rot(yaw_of(t[0], t[1]))
        spring = top - 0.45
        for k in range(7):            # 반원 띠(돌 7조각) — 0.5 m 마다
            th0, th1 = math.pi * k / 7, math.pi * (k + 1) / 7; thm = (th0 + th1) / 2
            ox, oy = math.cos(thm) * hw, math.sin(thm) * 0.45
            for u in np.arange(0.25, L, 0.5):
                q = a + t * u + n * ox
                box("stone", (float(q[0]), spring + oy + 0.06, float(q[1])), (0.48, 0.12, hw * math.pi / 7 + 0.02),
                    rr @ Matrix.Rotation(-(thm - math.pi / 2), 3, 'X'), tint(0.1))
    # 끝(개울 쪽) 돌 테두리
    a, b_ = P[-2], P[-1]; d = b_ - a; t = d / np.linalg.norm(d); n = np.array([-t[1], t[0]]); y0 = tn["y"][-1]
    rr = rot(yaw_of(n[0], n[1]))
    ra = hw + 0.17; spring = top - ra; NA = 11          # 반원 테두리: 쐐기돌 11개(가운데 이맛돌 조금 크게)
    for k in range(NA):
        th = math.pi * (k + 0.5) / NA
        q = b_ + t * 0.25 + n * math.cos(th) * ra
        big = 1.25 if k == NA // 2 else 1.0
        box("stone_cut", (float(q[0]), spring + math.sin(th) * ra, float(q[1])), (math.pi * ra / NA - 0.015, 0.34 * big, 0.5), rr @ Matrix.Rotation(th - math.pi / 2, 3, 'Z'), tint(0.06))
    for side in (1, -1):
        q = b_ + t * 0.25 + n * side * ra
        box("stone_cut", (float(q[0]), (y0 + spring) / 2, float(q[1])), (0.34, spring - y0, 0.5), rr, tint(0.06))
for rm in HAND.get("rooms", []):
    x0, x1, z0, z1 = rm["rect"]; y = rm["y"]; top = y + rm["h"]
    xs = np.arange(x0 + 0.4, x1 - 0.2, 0.9)
    for x in xs:
        box("wood_dark", (float(x), top - 0.09, (z0 + z1) / 2), (0.14, 0.18, z1 - z0 + 0.3), None, tint(0.06))
    box("wood_dark", ((x0 + x1) / 2, top - 0.25, (z0 + z1) / 2), (x1 - x0 + 0.3, 0.16, 0.16), None)
    z = z0 + 0.06
    while z < z1:
        box("floor_wood", ((x0 + x1) / 2, y + 0.015, z + 0.09), (x1 - x0 - 0.02, 0.03, 0.175), None, tint(0.1, 0.03))
        z += 0.18
    if x1 - x0 > 2.2 and z1 - z0 > 2.2:                       # 구석에 다다미 두 장(가장자리 천 띠)
        for i in range(2):
            c = (x0 + 0.5 + 0.45 + i * 0.92, y + 0.06, z1 - 0.3 - 0.9)
            box("tatami", c, (0.9, 0.06, 1.8), None, tint(0.05))
            for sx in (-1, 1):
                box("cloth", (c[0] + sx * 0.43, y + 0.065, c[2]), (0.04, 0.062, 1.8), None, (0.25, 0.25, 0.22))


# ------------------------------------------------------------------ 개울 돌 수로 바닥: 매끈한 바닥 + 자갈 + 큰 돌 + 보 턱
HC = D.get("hch", [])
if HC:
    C = np.array(HC, float)
    Dd = np.gradient(C[:, :2], axis=0); Dd /= (np.linalg.norm(Dd, axis=1, keepdims=True) + 1e-9); Nn = np.c_[-Dd[:, 1], Dd[:, 0]]
    w = C[0, 3]
    vs, fs = [], []
    for k in range(len(C)):
        for s_ in (-1, 1):
            q = C[k, :2] + Nn[k] * s_ * (w / 2 + 0.05)
            vs.append((float(q[0]), float(C[k, 2]) + 0.03, float(q[1])))
        if k:
            o = 2 * k; fs.append((o - 2, o - 1, o + 1, o))
    prim("pebble", vs, fs, (0.8, 0.78, 0.72))
    for k in range(len(C) - 1):
        if C[k + 1, 2] != C[k, 2]:   # 보 턱: 다듬은 돌
            q = C[k, :2]; t = Dd[k]
            box("stone_cut", (float(q[0]), max(C[k, 2], C[k + 1, 2]) - 0.1, float(q[1])), (0.35, 0.28, w + 0.1), rot(yaw_of(t[0], t[1])), tint(0.06))
    for i in range(int(len(C) * 6)):
        k = R.randrange(len(C)); q = C[k, :2] + Nn[k] * R.uniform(-w / 2 + 0.1, w / 2 - 0.1) + Dd[k] * R.uniform(-0.25, 0.25)
        s_ = R.uniform(0.04, 0.11)
        blob("pebble", (float(q[0]), C[k, 2] + 0.03 + s_ * 0.3, float(q[1])), (s_ * 1.3, s_ * 0.6, s_), sub=1, rough=0.25, seed=i, col=tint(0.15))
    for i in range(int(len(C) / 2.5)):
        k = R.randrange(len(C)); q = C[k, :2] + Nn[k] * R.choice([-1, 1]) * R.uniform(0.4, w / 2 - 0.1)
        s_ = R.uniform(0.18, 0.35)
        blob("stone", (float(q[0]), C[k, 2] + s_ * 0.35, float(q[1])), (s_ * 1.2, s_ * 0.7, s_), sub=2, rough=0.25, seed=i * 7, col=tint(0.12))
    for k in range(0, len(C), 2):   # 둑 위 풀
        for s_ in (-1, 1):
            q = C[k, :2] + Nn[k] * s_ * (w / 2 + R.uniform(0.6, 1.6))
            tuft("grass_blade", (float(q[0]), hg(float(q[0]), float(q[1])), float(q[1])), h=R.uniform(0.25, 0.55), n=R.randint(6, 12))


# ------------------------------------------------------------------ 전봇대·전선·가로등 / 쓰레기 두는 곳
def pole(x, z, y, h=9.0, lamp=False, lampdir=(1, 0)):
    cyl("concrete_pole", (x, y - 0.3, z), (0, 1, 0), h + 0.3, 0.17, 0.12, n=10)
    box("stripe", (x, y + 1.3, z), (0.36, 1.8, 0.36))
    tops = []
    for yy in (y + h - 0.6, y + h - 1.4):
        box("metal_dark", (x, yy, z), (1.4, 0.08, 0.08), rot(yaw_of(*lampdir)))
        for dx in (-0.55, 0.55):
            tops.append(Vector((x + lampdir[0] * dx, yy + 0.18, z + lampdir[1] * dx)))
    if in_slice(x, z, 10): POLES.extend(tops[:1])
    if lamp:
        a = Vector((x, y + 5.0, z)); d = Vector((lampdir[1], 0.15, -lampdir[0]))
        cyl("metal_dark", a, d, 0.9, 0.025, n=6)
        e = a + d.normalized() * 0.9
        box("metal_light", e, (0.34, 0.07, 0.14), rot(yaw_of(lampdir[1], -lampdir[0])))
        box("lamp", e - Vector((0, 0.04, 0)), (0.28, 0.02, 0.1), rot(yaw_of(lampdir[1], -lampdir[0])))
    return tops


npole = 0; ngarb = 0
for rd in D["roads"]:
    if rd["kind"] not in ("street", "kaido", "lane", "sando", "alley") or len(rd["pts"]) < 2: continue   # 상점가(아케이드·처마 길)엔 전봇대 없음
    P = np.array(rd["pts"], float); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    if cs[-1] < 20: continue
    side = R.choice([-1, 1]); prev = None
    for s in np.arange(R.uniform(3, 15), cs[-1], R.uniform(26, 34)):
        x, z = np.interp(s, cs, P[:, 0]), np.interp(s, cs, P[:, 1])
        x2, z2 = np.interp(min(s + 0.5, cs[-1]), cs, P[:, 0]), np.interp(min(s + 0.5, cs[-1]), cs, P[:, 1])
        t = np.array([x2 - x, z2 - z]); t /= (np.linalg.norm(t) + 1e-9); n = np.array([-t[1], t[0]]) * side
        q = np.array([x, z]) + n * (rd["w"] / 2 + 0.35)
        if in_bldg(float(q[0]), float(q[1]), 0.3): prev = None; continue
        if in_gap(float(q[0]), float(q[1])):                       # 틈새 어귀 앞이면 길 따라 비켜 세움
            for dt in (2.0, -2.0, 3.5, -3.5):
                q2 = q + t * dt
                if not in_gap(float(q2[0]), float(q2[1])) and not in_bldg(float(q2[0]), float(q2[1]), 0.3): q = q2; break
            else: prev = None; continue
        y = hg(float(q[0]), float(q[1]))
        tops = pole(float(q[0]), float(q[1]), y, lamp=(npole % 2 == 0), lampdir=(float(t[0]), float(t[1])))
        if prev is not None and (tops[0] - prev[0]).length < 45:
            for a_, b_ in zip(prev, tops): wire(a_, b_, 0.45, n=10)
        prev = tops; npole += 1
        if rd["kind"] in ("lane", "alley", "street") and R.random() < 0.25:   # 쓰레기 두는 곳: 그물 우리 + 봉투
            g = np.array([x, z]) + n * (rd["w"] / 2 + 1.4) + t * 2.0
            if not in_bldg(float(g[0]), float(g[1]), 0.8) and not in_gap(float(g[0]), float(g[1]), 1.0):
                gy = hg(float(g[0]), float(g[1])); rr = rot(yaw_of(t[0], t[1]))
                box("net", (float(g[0]), gy + 0.5, float(g[1])), (1.6, 1.0, 0.9), rr, (0.3, 0.75, 0.45))
                for cu in (-0.8, 0.8):
                    for cv in (-0.45, 0.45):
                        o = t * cu + n * cv
                        box("metal_light", (float(g[0] + o[0]), gy + 0.5, float(g[1] + o[1])), (0.04, 1.0, 0.04), rr, (0.35, 0.55, 0.4))
                for i in range(R.randint(2, 5)):
                    o = t * R.uniform(-0.6, 0.6) + n * R.uniform(-0.3, 0.3)
                    blob("bag", (float(g[0] + o[0]), gy + 0.2, float(g[1] + o[1])), (0.22, 0.2, 0.2), sub=1, rough=0.2, seed=i, col=R.choice([(1, 1, 1), (0.9, 0.95, 1.0), (0.8, 0.85, 1.0)]))
                ngarb += 1
print("poles", npole, "garbage", ngarb)

# 맨홀: 큰 길 가운데 근처 30~50 m 마다
nman = 0
for rd in D["roads"]:
    if rd["kind"] not in ("street", "kaido", "lane", "shotengai") or len(rd["pts"]) < 2: continue
    P = np.array(rd["pts"], float); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    s = R.uniform(8, 25)
    while s < cs[-1] - 5:
        x, z = float(np.interp(s, cs, P[:, 0])), float(np.interp(s, cs, P[:, 1]))
        k = min(int(np.searchsorted(cs, s)), len(P) - 1); t = P[k] - P[max(k - 1, 0)]; t = t / (np.linalg.norm(t) + 1e-9)
        o = R.uniform(-0.25, 0.25) * rd["w"]; x += -t[1] * o; z += t[0] * o
        if not in_bldg(x, z, 0.5):
            y = (float(np.interp(s, cs, rd["h"])) if rd.get("h") else hg(x, z)) + RLIFT
            cyl("manhole", (x, y - 0.04, z), (0, 1, 0), 0.07, 0.32, n=18, col=tint(0.06))
            cyl("metal_dark", (x, y - 0.045, z), (0, 1, 0), 0.07, 0.36, n=18, col=(0.5, 0.5, 0.5))
            nman += 1
            if len(SAMPLE["manhole"]) < 3 and R.random() < 0.3: SAMPLE["manhole"].append((x, z))
        s += R.uniform(30, 50)
print("manholes", nman)


def leaf_patch(x, z, rad, kind, seed):
    """나무 밑 낙엽: 땅을 따라 깔린 울퉁불퉁한 원판(잎 사진)."""
    rr = random.Random(seed); n = 14
    vs = [(x, hg(x, z) + 0.06, z)]
    for i in range(n):
        a = 2 * math.pi * i / n; r_ = rad * rr.uniform(0.6, 1.1)
        px, pz = x + math.cos(a) * r_, z + math.sin(a) * r_
        vs.append((px, hg(px, pz) + 0.06, pz))
    prim(kind, vs, [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)], tint(0.06))


# ------------------------------------------------------------------ 5종 일본 수종 고도화(벚나무·단풍나무·적송·수양버들·동백나무) + 강변 갈대·골목 수국
def tree_sakura(pos, h=6.5, seed=1):
    """벚나무(桜): 짙은 수피(bark_cherry) 6갈래 2단 가지 + 겹겹 연분홍·연백 벚꽃 구름(14송이) + 땅 위 분홍 꽃잎 카펫."""
    rr = random.Random(int(seed * 97 + 11)); x, y, z = pos
    cyl("bark_cherry", (x, y - 0.20, z), (rr.uniform(-0.06, 0.06), 1.0, rr.uniform(-0.06, 0.06)), h * 0.42, 0.24, 0.14, n=8)
    for bi in range(6):
        a = bi * (2 * math.pi / 6) + rr.uniform(-0.22, 0.22)
        dx, dz = math.cos(a) * 0.72, math.sin(a) * 0.72
        bl = h * rr.uniform(0.42, 0.56)
        cyl("bark_cherry", (x, y + h * 0.36, z), (dx, 0.68, dz), bl, 0.10, 0.04, n=6)
        cx, cy, cz = x + dx * bl * 0.80, y + h * 0.36 + 0.68 * bl * 0.80, z + dz * bl * 0.80
        # 2차 잔가지 + 겹겹 벚꽃 구름(크기·분홍 톤 변주)
        for sub_k in (-0.35, 0.35):
            sa = a + sub_k; sdx, sdz = math.cos(sa) * 0.75, math.sin(sa) * 0.75
            sbl = h * rr.uniform(0.18, 0.26)
            sx, sy, sz = cx + sdx * sbl, cy + sbl * 0.38, cz + sdz * sbl
            col_p = (rr.uniform(0.96, 1.0), rr.uniform(0.82, 0.92), rr.uniform(0.88, 0.96))
            blob("leaf_sakura", (sx, sy, sz), (rr.uniform(0.95, 1.45), rr.uniform(0.55, 0.85), rr.uniform(0.95, 1.45)),
                 sub=1, rough=0.35, seed=int(seed * 31 + bi * 3 + (1 if sub_k > 0 else 0)), col=col_p)
    blob("leaf_sakura", (x, y + h * 0.88, z), (h * 0.30, h * 0.18, h * 0.30), sub=1, rough=0.34, seed=int(seed * 17), col=(1.0, 0.88, 0.92))
    # 나무 밑 분홍 낙화(花びら) 패치
    for pk in range(5):
        pa = pk * 1.25 + rr.uniform(-0.3, 0.3); pr_ = rr.uniform(0.7, 2.2)
        px_, pz_ = x + math.cos(pa) * pr_, z + math.sin(pa) * pr_
        box("leaf_sakura", (px_, hg(px_, pz_) + 0.05, pz_), (rr.uniform(0.5, 1.1), 0.02, rr.uniform(0.5, 1.1)), rot(pa), (1.0, 0.86, 0.90))


def tree_maple(pos, h=5.5, seed=2):
    """단풍나무(イロハモミジ): 우아한 다간(多幹 2줄기) + 수평 층진 선홍·주황·황금 단풍 패드 + 땅 위 붉은 낙엽."""
    rr = random.Random(int(seed * 83 + 7)); x, y, z = pos
    for st_i, (lx, lz) in enumerate(((0.08, 0.05), (-0.12, -0.07))):
        cyl("bark", (x, y - 0.15, z), (lx, 1.0, lz), h * (0.44 if st_i == 0 else 0.36), 0.11, 0.06, n=6)
    for bi in range(6):
        a = bi * (2 * math.pi / 6) + rr.uniform(-0.28, 0.28)
        dx, dz = math.cos(a) * 0.65, math.sin(a) * 0.65
        bl = h * rr.uniform(0.42, 0.60)
        y_st = y + h * rr.uniform(0.30, 0.42)
        cyl("bark", (x, y_st, z), (dx, 0.72, dz), bl, 0.065, 0.026, n=5)
        cx, cy, cz = x + dx * bl * 0.84, y_st + 0.72 * bl * 0.84, z + dz * bl * 0.84
        # 선홍~주홍~주황 그라데이션 평판 수관(수평 층감)
        c_m = (rr.uniform(0.86, 1.0), rr.uniform(0.20, 0.46), rr.uniform(0.10, 0.20))
        blob("leaf_maple", (cx, cy, cz), (rr.uniform(1.15, 1.65), rr.uniform(0.36, 0.56), rr.uniform(1.15, 1.65)),
             sub=1, rough=0.38, seed=int(seed * 41 + bi), col=c_m)
    blob("leaf_maple", (x, y + h * 0.86, z), (h * 0.28, 0.42, h * 0.28), sub=1, rough=0.36, seed=int(seed * 19), col=(0.94, 0.30, 0.16))
    leaf_patch(x, z, h * 0.36, "leaves_brown", int(seed * 13))


def tree_pine(pos, h=8.0, seed=3):
    """적송·흑송(赤松/黒松): S자 곡선 붉은 비늘 수피(bark_pine) + 수평 뻗은 가지 + 6단 납작 구름(雲形) 솔잎."""
    rr = random.Random(int(seed * 71 + 19)); x, y, z = pos
    lean = rr.uniform(-0.18, 0.18); lean_z = rr.uniform(-0.18, 0.18)
    cyl("bark_pine", (x, y - 0.2, z), (lean, 1.0, lean_z), h * 0.48, 0.23, 0.14, n=7)
    mx, my, mz = x + lean * h * 0.46, y + h * 0.46, z + lean_z * h * 0.46
    cyl("bark_pine", (mx, my, mz), (-lean * 0.7, 1.0, lean_z * 0.5), h * 0.46, 0.14, 0.055, n=6)
    for ti in range(6):
        frac = 0.46 + ti * 0.095; a = ti * 2.15 + rr.uniform(-0.25, 0.25)
        rad = h * (0.28 - ti * 0.028)
        bx_ = mx + math.cos(a) * rad * 0.92; by_ = y + h * frac; bz_ = mz + math.sin(a) * rad * 0.92
        cyl("bark_pine", (mx, by_ - 0.14, mz), (bx_ - mx, 0.12, bz_ - mz), math.hypot(bx_ - mx, bz_ - mz), 0.055, 0.025, n=5)
        # 일본 소나무 특유의 넓고 납작한 구름형 솔잎 패드
        blob("leaf_pine", (bx_, by_ + 0.12, bz_), (rad * 0.96, 0.38, rad * 0.96), sub=1, rough=0.30, seed=int(seed * 53 + ti), col=(0.22, 0.40, 0.25))
    blob("leaf_pine", (mx, y + h * 0.96, mz), (h * 0.26, 0.44, h * 0.26), sub=1, rough=0.28, seed=int(seed * 61), col=(0.20, 0.38, 0.23))


def tree_willow(pos, h=6.8, seed=4):
    """강변 수양버들(枝垂れ柳): 굽어진 줄기 + 4갈래 아치 주가지 + 24가닥 가늘고 우아하게 늘어지는 연녹색 버들 커튼."""
    rr = random.Random(int(seed * 67 + 23)); x, y, z = pos
    lx, lz = rr.uniform(-0.14, 0.14), rr.uniform(-0.14, 0.14)
    cyl("bark", (x, y - 0.2, z), (lx, 1.0, lz), h * 0.48, 0.23, 0.13, n=7)
    tx, ty, tz = x + lx * h * 0.46, y + h * 0.46, z + lz * h * 0.46
    for bi in range(4):
        ba = bi * (math.pi / 2) + rr.uniform(-0.3, 0.3)
        dx, dz = math.cos(ba) * 0.85, math.sin(ba) * 0.85
        cyl("bark", (tx, ty, tz), (dx, 0.65, dz), h * 0.28, 0.085, 0.038, n=5)
        bx_, by_, bz_ = tx + dx * h * 0.26, ty + 0.65 * h * 0.26, tz + dz * h * 0.26
        blob("leaf_willow", (bx_, by_ + 0.25, bz_), (1.25, 0.68, 1.25), sub=1, rough=0.34, seed=int(seed * 29 + bi), col=(0.54, 0.72, 0.36))
    top_y = y + h * 0.72
    blob("leaf_willow", (tx, top_y + 0.2, tz), (1.55, 0.75, 1.55), sub=1, rough=0.32, seed=int(seed * 29), col=(0.56, 0.74, 0.38))
    # 24가닥 가늘고 섬세한 수양버들 늘어짐 가지(기존 굵은 기둥 → 0.045m 가는 리본형 가지!)
    for si in range(24):
        a = si * (2 * math.pi / 24) + rr.uniform(-0.12, 0.12)
        r_ = rr.uniform(0.95, 2.25); drop_h = rr.uniform(2.2, 4.1)
        wx, wz = tx + math.cos(a) * r_, tz + math.sin(a) * r_
        col_w = (rr.uniform(0.48, 0.60), rr.uniform(0.68, 0.78), rr.uniform(0.32, 0.42))
        cyl("leaf_willow", (wx, top_y - drop_h, wz), (rr.uniform(-0.04, 0.04), 1.0, rr.uniform(-0.04, 0.04)), drop_h, 0.015, 0.048, n=4, col=col_w)


def tree_camellia(pos, h=3.6, seed=5):
    """동백나무(椿): 다간 상록 관목 3단 수관 + 14송이 붉은 동백꽃 + 땅 위 떨어진 동백 꽃송이."""
    rr = random.Random(int(seed * 59 + 3)); x, y, z = pos
    for st_k in (-0.12, 0.0, 0.12):
        cyl("bark_cherry", (x + st_k, y - 0.1, z), (st_k * 1.4, 1.0, rr.uniform(-0.1, 0.1)), h * 0.42, 0.075, 0.04, n=5)
    for ox_, oy_, oz_, r_ in ((0.0, 0.64, 0.0, 1.05), (-0.52, 0.54, 0.32, 0.75), (0.50, 0.56, -0.35, 0.78)):
        blob("leaf_pine", (x + ox_, y + h * oy_, z + oz_), (r_, r_ * 0.85, r_), sub=1, rough=0.28, seed=int(seed * 19 + ox_ * 10), col=(0.18, 0.40, 0.22))
    for fi in range(14):
        a = fi * 0.48 + rr.uniform(-0.18, 0.18); el = rr.uniform(-0.45, 0.65); rr_f = rr.uniform(0.85, 1.25)
        fx = x + math.cos(a) * rr_f; fy = y + h * 0.60 + el; fz = z + math.sin(a) * rr_f
        blob("mail_red", (fx, fy, fz), (0.095, 0.095, 0.095), sub=1, col=(0.88, 0.14, 0.20))
    for fk in range(4):
        fa = fk * 1.6 + rr.uniform(-0.3, 0.3); fr = rr.uniform(0.5, 1.2)
        blob("mail_red", (x + math.cos(fa) * fr, hg(x + math.cos(fa) * fr, z + math.sin(fa) * fr) + 0.04, z + math.sin(fa) * fr), (0.07, 0.04, 0.07), sub=1, col=(0.84, 0.14, 0.18))


def reed_bed(x, z, rad=1.8, seed=1):
    """강변·개울가 갈대/억새 군락(葦/ススキ): 가는 황록 줄기 + 베이지 갈대 이삭."""
    rr = random.Random(int(seed * 47 + 9))
    for k in range(16):
        a = rr.uniform(0, 2 * math.pi); d = rr.uniform(0.0, rad)
        rx, rz = x + math.cos(a) * d, z + math.sin(a) * d; ry = hg(rx, rz)
        rh = rr.uniform(1.15, 2.05); tx_, tz_ = rr.uniform(-0.22, 0.22), rr.uniform(-0.22, 0.22)
        cyl("leaf_willow", (rx, ry - 0.08, rz), (tx_, 1.0, tz_), rh, 0.022, 0.008, n=4, col=(0.48, 0.58, 0.30))
        if k % 2 == 0:
            cyl("wood", (rx + tx_ * rh * 0.88, ry + rh * 0.86, rz + tz_ * rh * 0.88), (tx_, 1.0, tz_), 0.34, 0.028, 0.012, n=4, col=(0.82, 0.78, 0.64))


def hydrangea_bush(x, z, col=(0.44, 0.60, 0.88), seed=1):
    """마을 골목·신사 모퉁이 수국 덤불(紫陽花): 짙은 잎 무더기 + 7송이 수국 꽃볼."""
    rr = random.Random(int(seed * 53 + 5)); y = hg(x, z)
    blob("leaf_pine", (x, y + 0.42, z), (0.72, 0.52, 0.72), sub=1, rough=0.30, seed=int(seed * 17), col=(0.24, 0.46, 0.26))
    for k in range(7):
        a = k * (2 * math.pi / 7) + rr.uniform(-0.2, 0.2); r_ = rr.uniform(0.20, 0.56)
        blob("cloth", (x + math.cos(a) * r_, y + rr.uniform(0.58, 0.82), z + math.sin(a) * r_), (0.17, 0.15, 0.17), sub=1, col=col)


# ------------------------------------------------------------------ 나무: 장면 안 몇 그루 + 마을 뜰나무 + 수종별 명소 식재
def kaki_col(c):
    n = noise.noise(c * 0.8)
    return (1.0 + 0.2 * n, 0.55 + 0.25 * n, 0.25)
trees = [((61.6, 16.0, 90.0), 5.5, (2.2, 2.0, 2.2), "leaf_autumn", 46, kaki_col),     # 다이쇼 집 옆 감나무
         ((78.5, 21.5, 104.0), 9.0, (3.4, 3.0, 3.4), "leaf", 0, None)]                 # 윗단 느티
for (bp, ht, cr, lf, fr, cf) in trees:
    leaf_patch(bp[0], bp[2], cr[0] * 1.1, "leaves_brown" if lf == "leaf_autumn" else "leaves_ground", bp[0])
    tree(bp, ht, cr, leaf=lf, nblob=10, trunk_r=0.16, fruit=fr, seed=bp[0], colfn=cf or leafcol((0.62, 0.8, 0.45), 0.35), cards=420)

# 수종별 랜드마크 식재: 벚나무 가로수(제방·학교 정문·공원), 수양버들(강변·동쪽 개울가), 단풍나무(신사·절·골목), 적송(절벽·옛 국도), 동백(골목)
sakura_spots = [
    (-35, -138), (-18, -138), (8, -139), (26, -139), (66, -141), (92, -141),            # 강변 제방 벚꽃길(堤防桜並木!)
    (83.5, 127.5), (98.5, 127.5), (74.0, 148.0), (26.5, 49.5), (17.5, 48.0),            # 학교 정문 & 아사기리 공원 벚나무
]
for si, (sx, sz) in enumerate(sakura_spots):
    if not in_bldg(sx, sz, 1.2): tree_sakura((sx, hg(sx, sz), sz), h=6.4 + (si % 3) * 0.6, seed=700 + si)

willow_spots = [
    (-86, -152), (-52, -151), (-28, -151), (12, -152), (48, -152),                      # 朝霧川 강변 수양버들!
    (49.5, -36.0), (49.8, -18.0), (50.2, 4.0), (45.8, 32.0),                            # 동쪽 계곡 개울가 수양버들!
]
for wi, (wx, wz) in enumerate(willow_spots):
    if not in_bldg(wx, wz, 1.0): tree_willow((wx, hg(wx, wz), wz), h=6.6 + (wi % 3) * 0.5, seed=800 + wi)

maple_spots = [
    (-134, 86), (-126, 94), (-142, 114), (-22, -46), (-8, -52), (-68, 160), (-48, 152), # 신사·절·뒷산 단풍나무!
]
for mi, (mx, mz) in enumerate(maple_spots):
    if not in_bldg(mx, mz, 1.0): tree_maple((mx, hg(mx, mz), mz), h=5.6 + (mi % 3) * 0.6, seed=900 + mi)

pine_spots = [
    (-156, 82), (-160, 108), (-34, -64), (16, -54), (-118, 22), (-46, -24), (122, 18),  # 절벽·옛 가도 소나무(赤松)!
]
for pi_, (px, pz) in enumerate(pine_spots):
    if not in_bldg(px, pz, 1.0): tree_pine((px, hg(px, pz), pz), h=7.8 + (pi_ % 3) * 0.8, seed=1000 + pi_)

camellia_spots = [(14, 18), (-18, 28), (28, 38), (-42, 44), (66, 22), (-76, -18)]
for ci_, (cx, cz) in enumerate(camellia_spots):
    if not in_bldg(cx, cz, 0.8): tree_camellia((cx, hg(cx, cz), cz), h=3.4 + (ci_ % 2) * 0.4, seed=1100 + ci_)

# 강변 갈대/억새 군락(葦/ススキ) 16곳 + 골목·신사 수국 덤불(紫陽花) 12곳!
reed_spots = [
    (-94, -155), (-78, -155), (-56, -154), (-34, -155), (-14, -155), (6, -156), (28, -155), (54, -156), (82, -157), (108, -156),
    (50.8, -32.0), (50.2, -10.0), (49.8, 12.0), (47.2, 34.0), (55.5, 52.0), (57.2, 72.0),
]
for ri_, (rx, rz) in enumerate(reed_spots):
    if not in_bldg(rx, rz, 0.6): reed_bed(rx, rz, rad=1.8 if rz < -140 else 1.1, seed=1200 + ri_)

hydrangea_spots = [
    (-130, 84, (0.42, 0.58, 0.88)), (-124, 92, (0.66, 0.50, 0.86)), (-34, -60, (0.44, 0.62, 0.90)),
    (-26, -60, (0.82, 0.52, 0.72)), (22, 46, (0.46, 0.60, 0.88)), (26, 51, (0.62, 0.52, 0.86)),
    (82, 126, (0.42, 0.58, 0.88)), (100, 126, (0.78, 0.52, 0.74)), (48, 18, (0.44, 0.60, 0.88)),
    (-56, 22, (0.64, 0.50, 0.84)), (-10, 74, (0.46, 0.64, 0.90)), (34, 8, (0.80, 0.54, 0.72)),
]
for hi_, (hx, hz, hc) in enumerate(hydrangea_spots):
    if not in_bldg(hx, hz, 0.6): hydrangea_bush(hx, hz, col=hc, seed=1300 + hi_)

ntree = 0
for b in D["B"]:
    if ntree >= 48 or b["k"] not in ("house", "slope_house", "backhouse") or R.random() > 0.22: continue
    P = np.array(b["p"], float); c = P.mean(0)
    for _ in range(6):
        q = c + np.array([R.uniform(-1, 1), R.uniform(-1, 1)]) * 7
        if not in_bldg(float(q[0]), float(q[1]), 1.5) and road_dist(float(q[0]), float(q[1])) > 1.5:
            qx, qz = float(q[0]), float(q[1]); y = hg(qx, qz)
            pick = ntree % 6
            if pick == 0: tree_sakura((qx, y, qz), R.uniform(5.2, 6.8), seed=2000 + ntree)
            elif pick == 1: tree_maple((qx, y, qz), R.uniform(4.6, 6.0), seed=2100 + ntree)
            elif pick == 2: tree_pine((qx, y, qz), R.uniform(6.2, 8.2), seed=2200 + ntree)
            elif pick == 3: tree_camellia((qx, y, qz), R.uniform(3.0, 4.0), seed=2300 + ntree)
            else:
                if R.random() < 0.6: leaf_patch(qx, qz, R.uniform(1.0, 1.8), "leaves_ground", ntree)
                tree((qx, y, qz), R.uniform(4.5, 7.2), (1.6, 1.5, 1.6), leaf="leaf", nblob=7, trunk_r=0.1, seed=ntree * 3.3,
                     colfn=leafcol((0.6, 0.78, 0.45), 0.35), sub=1, cards=220 if near_focus(*q) else 0)
            ntree += 1; break
print("trees", ntree, "+ 5 landmark species (sakura/willow/maple/pine/camellia)")

dress_edges(); dress_floor(); dress_wires()
hero_export(D["B"], os.path.join(DIR, f"hero_{VER}.json"))   # 계단 경사 충돌(hramp) 등 전체 생성 후 내보내기
print("SAMPLE", json.dumps(SAMPLE))
export(OUT, bevel=False, tile=64.0)
