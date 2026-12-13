"""마감 구역(finish zone): 블록아웃 길·옹벽·측구를 '가까이서 봐도 되는' 조각으로 바꿔 끼움.

    python3 tools/finish/make_finish.py                 # 모든 구역(ZONES) → game10/data/finish/
    python3 tools/finish/make_finish.py --no-cut        # 블록아웃은 안 자름(원본으로 되돌리기만)

만드는 것(game10/data/finish/, git 제외 — sync.py 가 마지막에 부름):
  SM_Finish_<구역>.glb   모서리 깎은 돌·블록·관(정점 색 = 돌마다 색 흔들림 + 땅 가까이 어둡게)
  finish_<구역>.json     Godot Finish10 이 읽는 표: decals(이끼 띠·물때·흙때), weeds(풀 포기), cut(지운 블록아웃 범위)
그리고 game10/data/mesh/SM_Paths.glb·SM_Walls.glb 에서 구역 안 블록아웃 삼각형을 지움(겹쳐서 번쩍이지 않게).

규칙(수치는 AGENTS.md 9절과 같음):
  - 모든 조각 모서리 깎기 1~3 cm(돌 2~3, 블록 0.8~1.2, 덮개 1)
  - 땅·길에 박기: 돌·연석 25 cm, 계단 앞돌 25 cm, 옹벽 돌은 바닥 밑 30 cm 부터 쌓음
  - 이음매(재질 바뀜)는 그냥 맞대지 않음: 見切り 돌띠·연석·줄눈 바닥(어두운 흙)이 반드시 사이에
  - 바닥과 벽이 만나는 선 = 정점 색 접지 어둡게(18 cm) + 이끼·흙 데칼 + 풀 포기
결정적: 같은 world_v10.json → 같은 결과(요소 id 로 씨앗).
"""
import argparse, hashlib, json, math, os, shutil, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit
from kit import FMesh, Line, bbox, hull, frame, rubble, fieldstone, tube, strip, bevel_pts

WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")
DATA = os.path.join(ROOT, "game10/data")

# ------------------------------------------------------------------ 구역(시범: +26 골목 x104~123 + 참배 돌계단 아래 10 m)
ZONES = {
    "L26_sando": dict(
        note="+26 골목(上の段) 아스팔트→石畳→아스팔트, 참배 돌계단(参道 石段) 21단 전부(二の鳥居 앞까지), 텃밭 계단 입구",
        poly=[(103.0, 165.0), (123.6, 165.0), (123.6, 172.6), (117.9, 172.6), (117.9, 178.0), (115.7, 178.0),
              (115.7, 188.0), (110.3, 188.0), (110.3, 178.0), (107.0, 178.0), (107.0, 172.6), (103.0, 173.4)],
        paths={"L26": (6.4, 29.6), "SANDO": (0.0, 19.7)},      # 길 id → 호 길이 범위(m)
        stair_lo={"SANDO": "L26"},                             # 계단 아래 끝이 붙는 골목(길 a·b 가 없을 때)
    ),
    "L22_S6": dict(
        note="+22 골목(中の段) x100~126 아스팔트·가운데 덮개 배수로, 빈집 현관·방공호 맨홀 출구 앞, 이끼 돌계단 S6(+22→+26)",
        poly=[(99.6, 164.6), (103.0, 164.6), (103.0, 165.0), (109.8, 165.0), (109.8, 157.6), (126.4, 156.6),
              (126.4, 151.8), (112.6, 151.8), (107.8, 152.6), (99.6, 158.2)],
        paths={"L22": (0.4, 27.4), "S6": (0.0, 99.0)},          # S6 은 끝까지(위 끝 = +26 골목 가장자리)
        style={"S6": "noishi"},                                # 이끼 돌계단 = 막돌(野面石) 계단
        moss={"L22": 0.75},                                    # 中の段 서쪽(빈집·방공호 쪽)은 이끼 많게
    ),
    "L17": dict(
        note="+17 골목(下の段) x104~140 아스팔트 + 북쪽 U자 측구(콘크리트 뚜껑), 방공호 굴 입구(U3a)·ROJI 입구 앞, S1 계단(+17→+12)",
        poly="auto", auto_r=3.2,
        paths={"L17": (0.3, 42.0), "S1": (0.0, 99.0)},
    ),
    "L17_east": dict(
        note="+17 골목 x141~198(동선: T2 로 내려와 서쪽으로) 아스팔트 + U자 측구, S4 계단(+17→+22), SC 오르막·M2 지붕길·ROJI 입구 앞",
        poly="auto", auto_r=3.2,                                  # 길 선을 3.2 m 넓힌 띠(앞 구역과 겹치는 곳은 뺌)
        paths={"L17": (42.0, 111.0), "S4": (0.0, 99.0)},
    ),
    "KEI": dict(
        note="신사 경내 下の段: 二の鳥居 뒤 돌계단 8단 + 참도(가운데 화강석 판·양옆 玉砂利), 裏参道 쪽문 길, 자갈 마당 가장자리 돌띠",
        poly=[(90.5, 188.0), (135.5, 188.0), (135.5, 212.6), (90.5, 212.6)],
        paths={"SK": (0.0, 99.0), "UK": (0.0, 99.0)},
        surf={"SK": "shiki"},                                  # 길 재질 덮어쓰기(finish.surfaces 대신)
        sharp=("SK",),                                         # 꺾은선 그대로(계단 모서리 둥글리지 않음)
        yard=True,                                             # 자갈 마당 가장자리 돌띠·이끼, SM_Shrine 참도 판(S_pave) 지움
    ),
    "K_TAKE": dict(
        note="하굣길(2장): 竹林の石段(TAKE, 꺾인 이끼 돌계단 3토막 + 꺾이는 곳 층계참) + 旧街道 K x146~200(아스팔트·U자 측구)",
        poly="auto", auto_r=3.2,
        paths={"TAKE": (0.0, 99.0), "K": (30.0, 88.0)},
        style={"TAKE": "sando"},                               # 계단 모양 덮어쓰기(stair → 화강석 앞돌 + 이끼 敷石)
    ),
    "PLAZA_L5": dict(
        note="하굣길(2장): 暗渠の広場(PLAZA) + 상점길 아래 끝(SP·SHOP x220~228) + 横丁 L5 + 등고선 골목 L12 x198~213",
        poly="auto", auto_r=3.2,
        paths={"PLAZA": (0.0, 99.0), "SP": (0.0, 99.0), "SHOP": (0.0, 8.7), "L5S": (0.0, 99.0), "L5": (0.0, 99.0), "L12": (93.0, 110.0), "LP": (0.0, 99.0)},
    ),
    "SA": dict(
        note="2장 c2_08 목욕탕(朝霧湯) 뒷계단: 동쪽 벽 따라 바깥 콘크리트 계단(꺾이는 곳 층계참) + 개울길 LC x134~150 + 擁壁 위 +6 골목 L6 입구",
        poly="auto", auto_r=2.6,
        paths={"SA_ura": (0.0, 99.0), "LC": (22.0, 38.5), "L6": (0.0, 13.0)},
    ),
    # ---- 나머지 동선 전부(2026-12-09 밤: 길 정리 → 건물 → 실내 순서). 이어진 덩어리마다 구역 하나(auto 는 가장 큰 덩어리만 씀)
    "MID_E": dict(
        note="+22 골목 x126~214 + +26 골목 x123~198 + S7 빨간 난간 계단(+22→+26)",
        poly="auto", auto_r=3.2,
        paths={"L22": (27.4, 999.0), "S7": (0.0, 99.0), "L26": (29.6, 999.0)},
    ),
    "URA": dict(
        note="裏参道(서쪽 흙길 돌계단) + +26 골목 서쪽 끝 x97~104",
        poly="auto", auto_r=3.0,
        paths={"URA": (0.0, 99.0), "L26": (0.0, 6.4)},
        stair_lo={"URA": "L26"},
        style={"URA": "noishi"},                               # 裏参道 = 이끼 낀 막돌(野面石) 돌계단
    ),
    "L17_S23": dict(
        note="+17 골목 동쪽 끝 x198~236 + +12 골목 x213~240 + 고양이 계단 S2·틈새 계단 S3(+12→+17)",
        poly="auto", auto_r=3.2,
        paths={"L17": (111.0, 999.0), "S2": (0.0, 99.0), "S3": (0.0, 99.0), "L12": (110.0, 999.0)},
    ),
    "L12_W": dict(
        note="+12 골목(線路上の道) x108~198",
        poly="auto", auto_r=3.2,
        paths={"L12": (0.0, 93.0)},
    ),
    "LC_E": dict(
        note="개울길 x150~198 + 광장 입구 LCP + S8(개울 → 擁壁 위) + +6 뒷골목 x155~175",
        poly="auto", auto_r=3.2,
        paths={"LC": (38.5, 999.0), "LCP": (0.0, 99.0), "S8": (0.0, 99.0), "L6": (13.0, 999.0)},
    ),
    "LC_W": dict(
        note="개울길 서쪽 x112~134",
        poly="auto", auto_r=3.2,
        paths={"LC": (0.0, 22.0)},
    ),
    "SOUTH": dict(
        note="남쪽 비탈: +6 골목 S6L 전부 + 学校坂(GAKKO·GK·GS) + 写真館 옆 돌계단 SD + 旧街道 K x200~256 + 광장 남쪽 계단 PK",
        poly="auto", auto_r=3.2,
        paths={"S6L": (0.0, 999.0), "GAKKO": (0.0, 99.0), "GK": (0.0, 99.0), "GS": (0.0, 99.0), "SD_stair": (0.0, 99.0),
               "K": (88.0, 999.0), "PK": (0.0, 99.0)},
        stair_lo={"GAKKO": "K"},
    ),
    "K_W": dict(
        note="旧街道 서쪽 x114~146",
        poly="auto", auto_r=3.4,
        paths={"K": (0.0, 30.0)},
    ),
    "SQ": dict(
        note="駅前広場 + 상점길 위 끝",
        poly="auto", auto_r=2.0,
        paths={"SQ": (0.0, 99.0), "SSQ": (0.0, 99.0)},
    ),
}

SINK = 0.25            # 돌·연석 박는 깊이
WALL_SINK = 0.30       # 옹벽 돌 바닥 밑 시작


def in_poly(p, P):
    x, y = p; ins = False
    for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]):
        if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay): ins = not ins
    return ins


class Ground:
    """조성 땅 높이(sync 가 data/height.npy 로 복사한 grade 격자) 쌍선형."""

    def __init__(s):
        s.H = np.load(os.path.join(DATA, "height.npy"))
        j = json.load(open(os.path.join(DATA, "height.json")))
        s.x0, s.y0, s.st = j["x0"], j["y0"], j["step"]

    def __call__(s, x, y):
        fx = (x - s.x0) / s.st; fy = (y - s.y0) / s.st
        i = int(np.clip(math.floor(fy), 0, s.H.shape[0] - 2)); j = int(np.clip(math.floor(fx), 0, s.H.shape[1] - 2))
        u = fx - j; v = fy - i
        h = s.H
        return float((h[i, j] * (1 - u) + h[i, j + 1] * u) * (1 - v) + (h[i + 1, j] * (1 - u) + h[i + 1, j + 1] * u) * v)


# 골목별 이끼 정도(0 = 깨끗 ~ 1 = 이끼·담쟁이 투성이). 사용자 2026-12-09: "이끼나 덩굴이 많은 돌담·옹벽도 있고,
# 이끼 많은 계단 라인도 있고, 깨끗한 골목도 있는" 식으로 골목마다 다르게. 표에 없는 길은 0.35.
# 정도가 돌 색(초록 기운)·벽면 이끼 얼룩·담쟁이 커튼·디딤 이끼·풀 수를 함께 정함. 구역 spec 의 moss 가 덮어씀.
MOSS = {
    # 이끼 많음: 신사 쪽 위 골목·돌계단, 대숲, 裏参道
    "L26": 0.85, "SANDO": 0.85, "SK": 0.8, "UK": 0.85, "S7": 0.7,
    # 이끼 투성이(1 넘음, 사용자 2026-12-10 "몇몇은 이끼 찐하게 퀵셀 계단처럼"): 디딤마다 두툼한 이끼 방석 + 코를 덮어 늘어짐,
    # 챌판·벽면 이끼 얼룩, 돌은 초록. 裏参道·S6(野面石)·竹林の石段, 그 옆 벽
    "URA": 1.3, "S6": 1.3,
    # 竹林の石段: 사용자(2026-12-10) "여긴 크게 습하지도 않으니 이끼 제거" → 깨끗
    "TAKE": 0.0, "TK": 0.0,
    # 중간: 아랫마을 골목·개울길(습함)
    "L22": 0.5, "L17": 0.45, "S1": 0.55, "S4": 0.5, "SA_ura": 0.4, "LC": 0.6, "LCP": 0.4, "S8": 0.65, "L6": 0.5,
    "S6L": 0.45, "SD_stair": 0.6,
    # 깨끗함: 광장·상점길·학교길·큰길(사람 많이 다니고 손질됨)
    "PLAZA": 0.05, "SHOP": 0.0, "SP": 0.05, "LP": 0.05, "K": 0.15, "L12": 0.15, "L5": 0.1, "L5S": 0.1,
    "GAKKO": 0.1, "GK": 0.1, "GS": 0.15, "S2": 0.2, "S3": 0.3, "SQ": 0.05, "SSQ": 0.05, "PK": 0.15,
}
NO_MOSS = True
PATCHES = False                                          # 아스팔트 네모 땜질 조각             # 사용자 2026-12-10 "이끼 한 것들 싹 다 없애" → 이끼 덩이·얼룩·포기·돌 초록 물 전부 끔(담쟁이·벽 밑 흙때는 남김).
                           # 강가 진짜 이끼는 맥에서 퀵셀로(docs/design/v10/QUIXEL_MOSS_v10.md)
MOSS_NOW = [0.35]


def _door_drop(s, ap, B):
    """진입로 끝(B, 문 쪽)이 집 문턱보다 얼마나 높은지(m). 문턱은 make_houses 와 같게: 1층 바닥(z0 + 0.45), 문이 그보다 0.5 m 넘게 낮게 설계됐으면 그 높이."""
    if math.dist(B[:2], ap["door"][:2]) > 0.4: return 0.0
    b = next((x for x in s.W["buildings"] if x["id"] == ap.get("bld")), None)
    if not b or b.get("src") != "LOT": return 0.0
    zf = float(b["z0"]) + 0.45; dz = float(ap["door"][2])
    zd = zf if dz > zf - 0.5 else max(float(b["z0"]), dz)
    return float(B[2]) - zd
          # 지금 만드는 길·벽의 이끼 정도(tint·풀이 읽음)


def tint(rng, base, var=0.06, green=0.0):
    """돌 한 개 색(0.5 = 계획 색 그대로). green > 0 이면 이끼 낀 쪽으로. 이끼 많은 골목(MOSS_NOW)일수록 더 초록, 몇 개는 통째로 이끼."""
    k = rng.normal(0, var)
    r, g, b = 0.5 + k, 0.5 + k, 0.5 + k
    r += rng.normal(0, var * 0.25); b += rng.normal(0, var * 0.25)
    M = MOSS_NOW[0]
    if NO_MOSS: green = 0.0
    green = green * (0.45 + 1.3 * M)
    if M > 0.55 and rng.random() < (M - 0.4): green += rng.uniform(0.4, 1.4) * (M - 0.3)
    if M > 1.05: green += rng.uniform(0.8, 1.6)                       # 이끼 투성이: 돌마다 초록
    green = min(green, 2.2)
    if green:                                            # 이끼 색(밝기 비슷한 누런 초록) 쪽으로 섞음 — 어둡게만 하면 검은 판처럼 보임
        f = min(green * 0.25, 0.6)
        r = r * (1 - f) + 0.40 * f; g = g * (1 - f) + 0.50 * f; b = b * (1 - f) + 0.30 * f
    return (r * base, g * base, b * base, 1.0)


# ------------------------------------------------------------------ 구역 하나
class Weeds(list):
    """풀 목록: 깨끗한 골목(MOSS_NOW 낮음)은 풀·이끼를 솎고, 이끼 많은 골목은 이끼 포기를 곁에 하나 더."""
    def __init__(s, seed):
        super().__init__(); s.rg = np.random.default_rng(seed)

    def append(s, d):
        M = MOSS_NOW[0]; k = d.get("k")
        if k == "ivy": return super().append(d)
        if M < 0.3 and s.rg.random() < (0.3 - M) * 2.2: return     # 깨끗한 골목: 최대 65% 솎음
        super().append(d)
        if M > 0.6 and s.rg.random() < (M - 0.55) * 1.6:
            a = d["at"]; t = s.rg.uniform(0, 2 * np.pi); r = s.rg.uniform(0.08, 0.25)
            super().append(dict(at=[a[0] + r * np.cos(t), a[1] + r * np.sin(t), a[2]], k="moss", s=float(s.rg.uniform(0.6, 1.1))))


class Zone:
    def __init__(s, name, spec, W, gnd):
        s.name, s.spec, s.W, s.g = name, spec, W, gnd
        s.m = FMesh()
        s.decals, s.cuts = [], []
        s.weeds = Weeds(int(hashlib.md5(name.encode()).hexdigest()[:8], 16))
        s.paths = {P["id"]: P for P in W["paths"]}
        if spec["poly"] == "auto": spec["poly"] = s._auto_poly(spec)
        s.poly = [tuple(p) for p in spec["poly"]]
        s.ztop = {}           # 길 id → 함수(s) → 마감 윗면
        s.stairs = {}
        s.wrails = {}         # 꺾인 계단 벽 손잡이 끝(바탕 id → {(쪽, 토막 k): (아래 끝, 위 끝)})

    def _auto_poly(s, spec):
        """길 범위를 auto_r 만큼 넓힌 띠의 합 − 앞 구역 다각형(겹쳐 두 번 만들지 않게). 가장 큰 덩어리 윤곽, 0.2 m 단순화."""
        from shapely.geometry import LineString, Polygon
        from shapely.ops import unary_union
        parts = []
        for pid, (s0, s1) in spec["paths"].items():
            P = s.paths[pid]; pts = np.asarray(P["pts"], float)
            Ln = Line(kit.smooth(pts, 2) if P["kind"] not in ("stair", "sando") else pts)
            xs = np.linspace(max(0, s0), min(Ln.L, s1), max(2, int((min(Ln.L, s1) - max(0, s0)) / 0.5)))
            parts.append(LineString([tuple(Ln.at(x)[:2]) for x in xs]).buffer(spec.get("auto_r", 3.0), cap_style=2))
        g = unary_union(parts)
        for nm, sp in ZONES.items():
            if nm == s.name: break
            if isinstance(sp["poly"], list): g = g.difference(Polygon(sp["poly"]).buffer(0.05))
        if g.geom_type != "Polygon": g = max(g.geoms, key=lambda q: q.area)
        return [[round(x, 2), round(y, 2)] for x, y in list(g.simplify(0.2).exterior.coords)[:-1]]

    def moss(s, pid):
        """길 id(토막 #k 떼고) → 이끼 정도. 구역 spec 의 moss 가 먼저."""
        if NO_MOSS: return 0.0
        b = (pid or "").split("#")[0].split("@")[0]
        return float(s.spec.get("moss", {}).get(b, MOSS.get(b, 0.35)))

    def moss_near(s, q, r=9.0):
        """점 q 에서 가장 가까운 걷는 길(지름길·숨은 길 빼고)의 이끼 정도."""
        if NO_MOSS: return 0.0
        best, bd = None, r
        for P in s.W["paths"]:
            if P["kind"] in ("shortcut", "tunnel", "ustair", "indoor", "station"): continue
            A = np.asarray(P["pts"], float)[:, :2]
            if len(A) < 2: continue
            d = np.min(np.linalg.norm(A - q[:2], axis=1))
            if d < bd + 6:
                # 선분까지 정확히
                for a, b in zip(A[:-1], A[1:]):
                    ab = b - a; t = np.clip(np.dot(q[:2] - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1)
                    dd = np.linalg.norm(a + ab * t - q[:2])
                    if dd < bd: bd, best = dd, P["id"]
        return s.moss(best) if best else 0.35

    def rng(s, *key):
        h = hashlib.md5("|".join(map(str, (s.name,) + key)).encode()).digest()
        return np.random.default_rng(int.from_bytes(h[:4], "little"))

    # ---------------------------------------------------------- 길 바닥
    def lane(s, pid, s0, s1):
        P = s.paths[pid]; w = P["w"]; hw = w / 2
        MOSS_NOW[0] = s.moss(pid)
        Ln = Line(P["pts"] if pid in s.spec.get("sharp", ()) else kit.smooth(P["pts"], 2))
        s1 = min(s1, Ln.L)
        surf = [e for e in s.W["finish"]["surfaces"] if e["path"] == pid]
        if pid in s.spec.get("surf", {}): surf = [dict(path=pid, mat=s.spec["surf"][pid], s0=0.0, s1=Ln.L)]
        elif P.get("src") == "CN" and Ln.L < 8.0 and all(e["mat"] == "conc_plain" for e in surf):
            surf = [dict(path=pid, mat="asphalt_patch", s0=0.0, s1=Ln.L)]     # 짧은 이음 토막은 붙는 길과 같은 아스팔트(밝은 콘크리트 네모가 튐, 사용자 2026-12-10 학교 앞)
        # 가파른 토막(기울기 12 % 넘음) → 돌계단(단 높이 약 0.2 m)
        steep = []
        for k in range(len(Ln.P) - 1):
            run = Ln.S[k + 1] - Ln.S[k]; dz = Ln.P[k + 1, 2] - Ln.P[k, 2]
            if run > 0.3 and abs(dz) / run > 0.12: steep.append((float(Ln.S[k]), float(Ln.S[k + 1]), float(Ln.P[k, 2]), float(Ln.P[k + 1, 2])))
        drains = [d for d in s.W["drains"] if d["path"] == pid and d["type"] == "center_lid"]
        lid_w = drains[0]["w"] + 0.02 if drains else 0.0
        # 가장자리 U자 측구(u_ditch): 길 폭 안 한쪽 → 그만큼 포장을 줄이고 측구를 따로 만듦
        uds = [d for d in s.W["drains"] if d["path"] == pid and d["type"] == "u_ditch"]
        lim = (-hw, hw); uds_ = []
        for d in uds:
            offs = [Ln.project(np.asarray(q[:2], float))[1] for q in d["pts"][::4]]
            oc = float(np.median(offs)); sd_ = 1 if oc > 0 else -1
            inner = oc - sd_ * (d["w"] / 2 + 0.06)                 # 측구 안쪽 벽 바깥면
            lim = (inner + 0.006, lim[1]) if sd_ < 0 else (lim[0], inner - 0.006)
            uds_.append((oc, d["w"], sd_, d.get("lid", "concrete")))

        def mat_at(x):
            for e in surf:
                if e["s0"] - 0.01 <= x <= e["s1"] + 0.01: return e["mat"]
            return None
        # 재질 경계(이음점·중간 바뀜) → 見切り 돌띠 자리
        cuts = sorted({round(e[k], 2) for e in surf for k in ("s0", "s1")})
        bands = []
        for e0, e1 in zip(surf, surf[1:]):
            if e0["mat"] != e1["mat"]:
                c = (e0["s1"] + e1["s0"]) / 2
                if s0 < c < s1: bands.append(c)
        def top(x):
            for (sa, sb, za, zb) in steep:
                if sa <= x <= sb:                               # 계단: 그 단 윗면
                    n = max(1, int(round(abs(zb - za) / 0.2))); f = (x - sa) / (sb - sa)
                    k_ = min(n - 1, int(f * n)) if zb > za else min(n - 1, int(f * n))
                    return (za + (zb - za) * (k_ + 1) / n if zb > za else za + (zb - za) * k_ / n) + 0.03
            return float(Ln.at(x)[2]) + 0.03
        s.ztop[pid] = top
        rg = s.rng("lane", pid)
        # 줄눈 바닥(어두운 흙·모르타르): 길 전체 밑에 깔아 돌 틈이 '구멍'이 아니라 '흙'으로 보이게
        def flat_runs(a, b):
            """[a, b] 에서 계단 토막을 뺀 구간들(측구·덮개·줄눈·연석은 계단 위로 올라가지 않음)."""
            cur = [(a, b)]
            for (sa, sb, _, _) in steep:
                nxt = []
                for (u0, u1) in cur:
                    if u1 <= sa or u0 >= sb: nxt.append((u0, u1)); continue
                    if u0 < sa: nxt.append((u0, sa - 0.005))
                    if u1 > sb: nxt.append((sb + 0.005, u1))
                cur = nxt
            return [q for q in cur if q[1] - q[0] > 0.05]
        for fa, fb in flat_runs(s0, s1):
            xs = np.arange(fa, fb + 0.01, 0.25)
            Lp = [Ln.uv(x, hw + 0.02, top(x) - 0.018) for x in xs]; Rp = [Ln.uv(x, -hw - 0.02, top(x) - 0.018) for x in xs]
            strip(s.m, "F_joint~v", Lp, Rp, (0.5, 0.5, 0.5, 1.0))
        xs = np.arange(s0, s1 + 0.01, 0.25)
        # 가운데 덮개 배수로(センター側溝): 덮개 0.5 m, 손가락 홈 둘, 덮개 사이 8 mm
        if drains:
            x = s0
            while x < s1 - 0.1:
                L_ = min(0.5, s1 - x)
                if any(sa - 0.3 <= x + L_ / 2 <= sb + 0.3 for (sa, sb, _, _) in steep): x += L_; continue
                c = Ln.uv(x + L_ / 2, 0, top(x + L_ / 2) - 0.045)
                ax = frame(Ln.tan(x + L_ / 2))
                bbox(s.m, "W_ditch_lid~v", c, ax, (L_ / 2 - 0.004, lid_w / 2 - 0.004, 0.045), 0.006, tint(rg, 0.9, 0.03), s.g)
                for f in (-0.13, 0.13):          # 손가락 홈(어두운 납작 사각 한 장)
                    s._flat(Ln, x + L_ / 2 + f * L_ / 0.5, 0, top(x + L_ / 2) + 0.0015, 0.035, 0.012, "F_hole~v")
                x += L_
            # 덮개 밑 어두운 물길(틈으로 보임)
            for fa, fb in flat_runs(s0, s1):
                xs_ = np.arange(fa, fb + 0.01, 0.25)
                Lp = [Ln.uv(x, lid_w / 2, top(x) - 0.13) for x in xs_]; Rp = [Ln.uv(x, -lid_w / 2, top(x) - 0.13) for x in xs_]
                strip(s.m, "F_hole~v", Lp, Rp, (0.25, 0.25, 0.25, 1))
        # 토막마다
        x = s0
        edges = [s0] + [b - 0.13 for b in bands] + [s1]
        segs = []
        for b in bands: segs += [b - 0.13, b + 0.13]
        bounds = [s0] + segs + [s1]
        pieces = []
        for a, b in zip(bounds[::2], bounds[1::2]):            # 계단 토막은 빼고 포장
            cur = [(a, b)]
            for (sa, sb, _, _) in steep:
                nxt = []
                for (u0, u1) in cur:
                    if u1 <= sa or u0 >= sb: nxt.append((u0, u1)); continue
                    if u0 < sa: nxt.append((u0, sa - 0.005))
                    if u1 > sb: nxt.append((sb + 0.005, u1))
                cur = nxt
            pieces += [q for q in cur if q[1] - q[0] > 0.05]
        for a, b in pieces:
            mt = mat_at((a + b) / 2) or "asphalt_patch"
            if mt == "ishidatami": s._ishidatami(Ln, a, b, hw, lid_w, top, rg)
            elif mt == "shiki": s._shiki(Ln, a, b, hw, top, rg)
            else: s._asphalt(Ln, a, b, hw, lid_w, top, rg, mt, lim)
        for (sa, sb, za, zb) in steep:
            junc = None
            if sa < 0.05:                                        # 길 첫머리부터 계단 + 다른 길 끝이 비스듬히 붙음 → 첫 단을 그 길 끝선까지 채움(부채꼴, 삐죽한 바닥 삼각형 없앰)
                p0 = np.asarray(P["pts"][0], float)
                for Q in s.W["paths"]:
                    if Q["id"] == pid or Q["kind"] not in ("lane", "plaza") or len(Q["pts"]) < 2: continue
                    for e_, e2 in ((Q["pts"][-1], Q["pts"][-2]), (Q["pts"][0], Q["pts"][1])):
                        e_ = np.asarray(e_, float); e2 = np.asarray(e2, float)
                        if np.linalg.norm(e_[:2] - p0[:2]) < 0.5 and abs(e_[2] - p0[2]) < 0.3:
                            dq = e_[:2] - e2[:2]; dq /= max(np.linalg.norm(dq), 1e-6)
                            if abs(dq @ Ln.tan(0.1)[:2]) < 0.97: junc = (p0[:2], dq)
            s._lane_steps(Ln, sa, sb, za, zb, hw, rg, junc)
        for (oc, dw, sd_, lid) in uds_:
            for fa, fb in flat_runs(s0, s1): s._u_ditch(Ln, fa, fb, oc, dw, sd_, lid, top, rg)
        for c in bands: s._mikiri(Ln, c, hw, lid_w, top, rg)
        # 길 가장자리 연석(finish.edges 의 curb)
        for e in s.W["finish"]["edges"]:
            if e["path"] != pid or e["cls"] != "curb" or len(e["pts"]) < 2: continue
            sd = 1 if e["side"] == "L" else -1
            ss = [Ln.project(np.asarray(q[:2]))[0] for q in e["pts"]]
            a, b = max(min(ss), s0), min(max(ss), s1)
            for fa, fb in flat_runs(a, b):
                if fb - fa >= 0.3: s._kerb(Ln, fa, fb, sd * (hw + 0.06), top, rg)
        # 블록아웃 자를 띠(길 폭 + 0.4)
        s.cuts.append(dict(kind="lane", pid=pid, s0=s0, s1=s1, line=Ln, hw=hw))

    def _shiki(s, Ln, a, b, hw, top, rg, cw=0.8):
        """参道 敷石: 가운데 폭 2·cw 화강석 판(길이 0.7~1.0, 두 쪽으로 엇갈려 나눔, 길보다 4 cm 높게) + 見切り 돌띠 + 양옆 玉砂利(흰 자갈)."""
        x = a + 0.006; j = 0
        while x < b - 0.1:
            L_ = min(rg.uniform(0.7, 1.0), b - 0.006 - x)
            if L_ < 0.2: break
            sp = -cw + 2 * cw * (0.42 if j % 2 else 0.58)
            for p0, p1 in ((-cw, sp), (sp, cw)):
                xm = x + L_ / 2
                c = Ln.uv(xm, (p0 + p1) / 2, top(xm) + 0.04 - 0.07 + rg.normal(0, 0.002))
                bbox(s.m, "F_granite~v", c, frame(Ln.tan(xm)), (L_ / 2 - 0.006, (p1 - p0) / 2 - 0.006, 0.07), 0.015,
                     tint(rg, 1.0, 0.05, green=rg.random() * 0.25), s.g, rg, 0.002, 0.004)
            x += L_ + 0.012; j += 1
        xs = np.arange(a, b + 1e-6, 0.25)
        for sd in (-1, 1):
            o_in, o_out = sd * (cw + 0.07), sd * (hw - 0.02)
            s._kerb_line(Ln, a, b, sd * (cw + 0.035), top, rg, h=0.035)          # 판과 자갈 사이 돌띠(폭 7 cm)
            Lp = [Ln.uv(x_, o_out if sd > 0 else o_in, top(x_) + 0.012) for x_ in xs]
            Rp = [Ln.uv(x_, o_in if sd > 0 else o_out, top(x_) + 0.012) for x_ in xs]
            strip(s.m, "S_gravel~v", Lp, Rp, (0.9, 0.9, 0.88, 1.0))
            for _ in range(int((b - a) * (hw - cw) * 10)):                       # 자갈 알(겉에 몇 알)
                xx = rg.uniform(a, b); oo = sd * rg.uniform(cw + 0.1, hw - 0.05)
                q = Ln.uv(xx, oo, top(xx) + 0.012); r = rg.uniform(0.012, 0.024)
                hull(s.m, "F_pebble~v", kit.pebble((q[0], q[1], q[2]), r, rg), tint(rg, 1.35, 0.06), None)

    def _kerb_line(s, Ln, a, b, off, top, rg, h=0.02, wid=0.07):
        """가는 화강석 見切り 띠(길이 0.6, 윗면 = 길 + h)."""
        x = a
        while x < b - 0.08:
            L_ = min(0.6, b - x); xm = x + L_ / 2; zt = top(xm) + h
            c = Ln.uv(xm, off, (zt + zt - 0.2) / 2)
            bbox(s.m, "F_kerb~v", c, frame(Ln.tan(xm)), (L_ / 2 - 0.003, wid / 2, 0.1), 0.008, tint(rg, 1.05, 0.03), s.g)
            x += L_ + 0.004

    def _lane_steps(s, Ln, sa, sb, za, zb, hw, rg, junc=None):
        """길 안 가파른 토막 → 화강석 돌계단(단마다 한 덩이, 코 2 cm 깎음, 몸통 땅 밑까지) + 양옆 경사 袖石.
        junc = (점, 방향): 첫머리에 비스듬히 붙는 길 끝선 → 첫 단 앞을 그 선까지 채운 부채꼴 단."""
        n = max(1, int(round(abs(zb - za) / 0.2)))
        run = (sb - sa) / n; up = zb > za
        if junc is not None and up:
            c0, dq = junc; t2 = np.asarray(Ln.tan(sa + 0.01)[:2], float); t2 /= np.linalg.norm(t2)
            zt = za + (zb - za) / n + 0.03; gz = min(s.g(*Ln.at(sa)[:2]), za) - SINK
            pts = []
            for o_ in (-hw, hw):
                q = np.asarray(Ln.uv(sa, o_, 0)[:2], float)              # 길 끝 옆 가장자리 → 붙는 길 끝선(dq 에 수직인 선)까지 길 방향으로 되돌아감
                den = float(t2 @ dq)
                back = float((q - c0) @ dq) / den if abs(den) > 1e-3 else 0.0
                qb = q - t2 * max(0.0, back)
                qf = np.asarray(Ln.uv(sa + run, o_, 0)[:2], float)
                for qq in (qb, qf):
                    pts += [(qq[0], qq[1], zt), (qq[0], qq[1], gz)]
            hull(s.m, "F_granite~v", np.array(pts), tint(rg, 1.0, 0.05), s.g)
        for k in range(n):
            x0 = sa + run * k; x1 = x0 + run
            zt = (za + (zb - za) * (k + 1) / n if up else za + (zb - za) * k / n) + 0.03
            xm = (x0 + x1) / 2
            gz = min(s.g(*Ln.at(xm)[:2]), za, zb) - SINK
            ext = 0.12 if (up and k < n - 1) or (not up and k > 0) else 0.0     # 다음 단 밑으로 겹침(틈 없게)
            c = Ln.uv(xm + (ext / 2 if up else -ext / 2), 0, (zt + gz) / 2)
            bbox(s.m, "F_granite~v", c, frame(Ln.tan(xm)), (run / 2 + ext / 2 + 0.005, hw - 0.02, (zt - gz) / 2), 0.02,
                 tint(rg, 1.0, 0.05, green=rg.random() * 0.3), s.g, rg, 0.002, 0.004)
            if rg.random() < 0.3:
                q = Ln.uv(x1 if up else x0, rg.choice([-1, 1]) * (hw - 0.15), zt)
                s.weeds.append(dict(at=list(q), k="moss", s=0.5))
        for sd in (-1, 1):                                                       # 袖石: 코 선 + 12 cm, 기울어진 한 덩이
            A = Ln.uv(sa, sd * (hw + 0.12), za + 0.15); B = Ln.uv(sb, sd * (hw + 0.12), zb + 0.15)
            pts = []
            hi_a = za > zb                                                        # 위 끝은 마당·길 높이에 맞춤(18 cm 튀어나온 돌덩이가 안 되게)
            for P_, zt in ((A, za + (0.04 if hi_a else 0.18)), (B, zb + (0.18 if hi_a else 0.04))):
                gz = min(s.g(P_[0], P_[1]), za, zb) - SINK
                for oo in (-0.12, 0.12):
                    q = P_[:2] + Ln.nor((sa + sb) / 2) * oo
                    pts += [(q[0], q[1], zt), (q[0], q[1], gz)]
            hull(s.m, "F_granite~v", np.array(pts), tint(rg, 0.95, 0.04), s.g)

    def _ishidatami(s, Ln, a, b, hw, lid_w, top, rg):
        """石畳: 화강석 판(길이 0.35~0.6, 두께 10 cm, 모서리 1.2 cm, 줄눈 1.2 cm). 덮개 양옆에 한 줄씩(가끔 둘로 쪼갬)."""
        sides = [(lid_w / 2 + 0.008, hw)] if lid_w else [(-hw, hw)]
        if lid_w: sides.append((-hw, -lid_w / 2 - 0.008))
        for (o0, o1) in sides:
            x = a + 0.006
            while x < b - 0.05:
                L_ = min(rg.uniform(0.34, 0.6), b - 0.006 - x)
                if L_ < 0.12: break
                splits = [o0, o1] if rg.random() < 0.55 else [o0, o0 + (o1 - o0) * rg.uniform(0.38, 0.62), o1]
                for p0, p1 in zip(splits, splits[1:]):
                    xm = x + L_ / 2; om = (p0 + p1) / 2
                    c = Ln.uv(xm, om, top(xm) - 0.05 + rg.normal(0, 0.0025))
                    ax = frame(Ln.tan(xm))
                    bbox(s.m, "R_ishidatami~v", c, ax, (L_ / 2 - 0.006, (p1 - p0) / 2 - 0.006, 0.05), 0.012,
                         tint(rg, 1.0, 0.07, green=rg.random() * 0.4), s.g, rg, 0.002, 0.006)
                    if rg.random() < 0.10:                    # 줄눈 이끼 포기
                        s.weeds.append(dict(at=list(Ln.uv(x, om, top(x) - 0.02)), k="moss", s=0.5))
                x += L_ + 0.012

    def _asphalt(s, Ln, a, b, hw, lid_w, top, rg, mt, lim=None):
        """아스팔트: 두께 4 cm 판 + 가장자리 둥글게 내려앉음(굴린 끝) + 실금 메움 줄 + 덧씌운 땜질 조각."""
        xs = np.arange(a, b + 1e-6, 0.25)
        if xs[-1] < b - 1e-3: xs = np.append(xs, b)
        lo_, hi_ = lim or (-hw, hw)
        for o0, o1 in ([(lid_w / 2 + 0.004, hi_), (lo_, -lid_w / 2 - 0.004)] if lid_w else [(lo_, hi_)]):
            prof = [o0, o0 + 0.03, o1 - 0.03, o1]
            dz = [-0.012, 0.0, 0.0, -0.012]
            for (pa, za), (pb, zb) in zip(zip(prof, dz), list(zip(prof, dz))[1:]):
                Lp = [Ln.uv(x, pb, top(x) + zb) for x in xs]; Rp = [Ln.uv(x, pa, top(x) + za) for x in xs]
                strip(s.m, "R_%s~v" % mt, Lp, Rp, (0.62, 0.62, 0.62, 1.0))
            for o in (o0, o1):                                  # 끝 마구리(밑으로 SINK)
                Lp = [Ln.uv(x, o, top(x) - 0.012) for x in xs]; Rp = [Ln.uv(x, o, top(x) - SINK) for x in xs]
                strip(s.m, "R_%s~v" % mt, Lp, Rp, (0.42, 0.42, 0.42, 0.7))
        # 땜질 조각(조금 더 검고 5 mm 높음, 모서리 깎음)
        for _ in range(int((b - a) / 3.5) + 1 if PATCHES else 0):   # 꺼 둠: 네모 땜질 조각이 튀어 보임(사용자 2026-12-10 "네모")
            if rg.random() < 0.35: continue
            xm = rg.uniform(a + 0.6, max(a + 0.7, b - 0.6)); L_ = rg.uniform(0.5, 1.4)
            side = rg.choice([-1, 1]); o = side * (lid_w / 2 + 0.04 + rg.uniform(0.08, 0.2))
            room = (hi_ if side > 0 else -lo_) - abs(o) - 0.06
            if room < 0.25: continue
            wdt = rg.uniform(0.25, room)
            c = Ln.uv(xm, o + side * wdt / 2, top(xm) - 0.017)
            bbox(s.m, "R_%s~v" % mt, c, frame(Ln.tan(xm)), (L_ / 2, wdt / 2, 0.022), 0.008, (0.5, 0.5, 0.51, 1.0))
        # 실금 메움(검은 실런트 줄, 2 mm 위)
        for _ in range(int((b - a) / 2.5)):                        # 실금 메움: 가늘고(5 mm) 연하게, 드문드문(굵고 까마면 크레파스 같음)
            xm = rg.uniform(a + 0.2, b - 0.2); o = rg.uniform(lo_ + 0.1, hi_ - 0.1)
            if lid_w and abs(o) < lid_w / 2 + 0.03: continue
            pts = [Ln.uv(xm, o, top(xm) + 0.002)]
            ang = rg.uniform(0, 2 * np.pi)
            for k in range(rg.integers(3, 7)):
                ang += rg.normal(0, 0.45); q = pts[-1][:2] + 0.08 * np.array([math.cos(ang), math.sin(ang)])
                sx, so = Ln.project(q)
                if not (lo_ + 0.05 < so < hi_ - 0.05) or (lid_w and abs(so) < lid_w / 2 + 0.02) or not (a < sx < b): break
                pts.append(np.array([q[0], q[1], top(sx) + 0.002]))
            for p, q in zip(pts, pts[1:]):
                d = (q - p)[:2]; n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) or 1) * 0.0025
                P4 = np.array([[*(p[:2] + n), p[2]], [*(q[:2] + n), q[2]], [*(q[:2] - n), q[2]], [*(p[:2] - n), p[2]]])
                s.m.add("F_crack~v", P4, [[0, 2, 1], [0, 3, 2]], (0.36, 0.36, 0.36, 1))

    def _flat(s, Ln, x, o, z, hx, hy, mat, col=(0.2, 0.2, 0.2, 1)):
        """길 선 기준 (x, o) 에 누운 사각 한 장(삼각형 2개) — 홈·얼룩 같은 아주 얕은 것."""
        Q = np.array([Ln.uv(x - hx, o - hy, z), Ln.uv(x + hx, o - hy, z), Ln.uv(x + hx, o + hy, z), Ln.uv(x - hx, o + hy, z)])
        T = [[0, 1, 2], [0, 2, 3]] if np.cross(Q[1] - Q[0], Q[2] - Q[0])[2] > 0 else [[0, 2, 1], [0, 3, 2]]
        s.m.add(mat, Q, T, col)

    def _u_ditch(s, Ln, a, b, oc, w, sd, lid, top, rg):
        """U자 측구(U字溝 + 콘크리트 뚜껑): 벽 6 cm 두 줄(윗면 길보다 5 mm 높음) + 바닥(뚜껑 밑 30 cm, 어두운 물) +
        뚜껑 0.6 m(모서리 6 mm, 손가락 홈 둘, 틈 8 mm), 10장마다 그레이팅(어두운 살 9개). 뚜껑 사이·벽 밑에 이끼."""
        xs = np.arange(a, b + 1e-6, 0.25)
        if xs[-1] < b - 1e-3: xs = np.append(xs, b)
        for o_w in (oc - w / 2 - 0.03, oc + w / 2 + 0.03):                      # 벽(위 6 cm 폭 띠 + 안쪽 면)
            xw = np.linspace(a, b, max(2, int((b - a) / 1.0) + 1))               # 1 m 토막(U字溝 한 개 길이 2 m 의 반)
            for x0, x1 in zip(xw[:-1], xw[1:]):
                xm = (x0 + x1) / 2; ax = frame(Ln.tan(xm))
                c = Ln.uv(xm, o_w, top(xm) + 0.005 - 0.2)
                bbox(s.m, "W_ditch_lid~v", c, ax, ((x1 - x0) / 2 + 0.001, 0.03, 0.2), 0.004, tint(rg, 0.95, 0.02, green=0.3), None)
        Lp = [Ln.uv(x, oc + w / 2, top(x) - 0.3) for x in xs]; Rp = [Ln.uv(x, oc - w / 2, top(x) - 0.3) for x in xs]
        strip(s.m, "F_hole~v", Lp, Rp, (0.3, 0.32, 0.3, 1))                    # 바닥(물때)
        x = a + 0.004; k = int(rg.integers(0, 10))
        while x < b - 0.1:
            L_ = min(0.6, b - x); xm = x + L_ / 2; ax = frame(Ln.tan(xm))
            if (k % 10 == 9 or lid == "grating") and L_ > 0.3:
                c = Ln.uv(xm, oc, top(xm) - 0.012)
                for j in range(9):                                            # 그레이팅 살
                    cc = Ln.uv(x + (j + 0.5) * L_ / 9, oc, top(xm) - 0.012)
                    bbox(s.m, "X_handrail~v", cc, ax, (0.006, w / 2 + 0.004, 0.012), 0.0, (0.3, 0.3, 0.3, 1))
                for e in (-1, 1):
                    bbox(s.m, "X_handrail~v", Ln.uv(xm, oc + e * (w / 2 + 0.002), top(xm) - 0.012), ax, (L_ / 2 - 0.004, 0.004, 0.012), 0.0, (0.3, 0.3, 0.3, 1))
            else:
                c = Ln.uv(xm, oc, top(xm) + 0.003 - 0.04)
                bbox(s.m, "W_ditch_lid~v", c, ax, (L_ / 2 - 0.004, w / 2 + 0.025, 0.04), 0.006, tint(rg, 0.92, 0.035, green=rg.random() * 0.4), None)
                for f in (-0.3, 0.3):                                         # 손가락 홈(어두운 납작 사각 한 장)
                    s._flat(Ln, xm + f * L_ / 2 * 0.8, oc, top(xm) + 0.0035, 0.012, 0.04, "F_hole~v")
                if rg.random() < 0.3:
                    s.weeds.append(dict(at=list(Ln.uv(x - 0.002, oc + rg.uniform(-w / 2, w / 2), top(x) + 0.002)), k="moss", s=0.45))
            x += L_ + 0.008; k += 1
        # 바깥 벽 밖(담·집 쪽) 흙때·풀
        s._edge_decal(Ln, a, b, oc + sd * (w / 2 + 0.15), top)

    def _mikiri(s, Ln, c, hw, lid_w, top, rg):
        """見切り: 재질 바뀌는 곳에 화강석 띠(폭 0.24, 덮개 양옆 두 조각)."""
        ax = frame(Ln.tan(c))
        for (o0, o1) in ([(lid_w / 2 + 0.006, hw), (-hw, -lid_w / 2 - 0.006)] if lid_w else [(-hw, hw)]):
            cc = Ln.uv(c, (o0 + o1) / 2, top(c) - 0.06)
            bbox(s.m, "F_granite~v", cc, ax, (0.12, (o1 - o0) / 2 - 0.004, 0.06 + 0.003), 0.014, tint(rg, 1.0, 0.04), s.g)

    def _kerb(s, Ln, a, b, off, top, rg):
        """地先境界ブロック: 0.12 × 0.60, 길보다 2 cm 높게, SINK 박음, 모서리 1 cm."""
        x = a
        while x < b - 0.1:
            L_ = min(0.6, b - x); xm = x + L_ / 2
            zt = top(xm) + 0.02
            c = Ln.uv(xm, off, (zt + zt - SINK - 0.15) / 2)
            bbox(s.m, "F_kerb~v", c, frame(Ln.tan(xm)), (L_ / 2 - 0.003, 0.06, (SINK + 0.15) / 2), 0.01, tint(rg, 1.0, 0.03), s.g)
            # 연석과 풀 땅 사이: 흙때 데칼 + 풀 포기
            q = Ln.uv(xm, off + np.sign(off) * 0.1, zt)
            if rg.random() < 0.6: s.weeds.append(dict(at=[q[0], q[1], s.g(q[0], q[1])], k="grass", s=rg.uniform(0.6, 1.1)))
            x += L_ + 0.004
        p0 = Ln.uv(a, off, 0); p1 = Ln.uv(b, off, 0)
        s._edge_decal(Ln, a, b, off + np.sign(off) * 0.18, top)

    def _edge_decal(s, Ln, a, b, off, top, kind="dirt_edge"):
        x = a
        while x < b - 0.2:
            L_ = min(2.0, b - x); xm = x + L_ / 2
            c = Ln.uv(xm, off, top(xm))
            t = Ln.tan(xm)
            s.decals.append(dict(k=kind, at=[c[0], c[1], c[2]], up=[0, 0, 1], along=[t[0], t[1], 0], size=[L_ + 0.3, 0.6, 0.5]))
            x += L_

    # ---------------------------------------------------------- 계단 길(参道 石段·階段路地)
    def _lane_of(s, node):
        """'L22@108' → 'L22'(그 골목이 있을 때)."""
        if not node: return None
        k = str(node).split("@")[0]
        return k if k in s.paths and s.paths[k]["kind"] == "lane" else None

    def join_wall_rails(s, bid):
        """꺾인 계단의 벽 손잡이를 층계참 건너 한 줄로(사용자 2026-12-10 SA_ura "난간 이어 두는 게 좋을 듯").
        토막 k 위 끝 → 층계참 위 꺾임 점(벽 쪽, 층계참 + 0.85 m) → 토막 k+1 아래 끝. 맨 아래·맨 위 끝만 꺾어 내림."""
        R = s.wrails.get(bid) or {}
        col = (0.5, 0.5, 0.5, 1)
        for side_ in sorted({k[0] for k in R}):
            ks = sorted(k for (sd, k) in R if sd == side_)
            for k0, k1 in zip(ks, ks[1:]):
                B0 = R[(side_, k0)][1]; A1 = R[(side_, k1)][0]
                if k1 != k0 + 1 or np.linalg.norm(B0[:2] - A1[:2]) > 3.5: 
                    tube(s.m, "X_handrail~v", B0, B0 - np.array([0, 0, 0.25]), 0.024, 10, col)
                    tube(s.m, "X_handrail~v", A1 + np.array([0, 0, 0.012]), A1 - np.array([0, 0, 0.25]), 0.024, 10, col)
                    continue
                zc = max(B0[2], A1[2]) if abs(B0[2] - A1[2]) < 0.15 else None
                if zc is None:
                    tube(s.m, "X_handrail~v", B0, A1, 0.024, 10, col)
                else:
                    # 두 끝을 잇는 꺾인 선: 각 끝에서 자기 방향으로 늘린 두 직선의 만나는 점(벽 모서리 안쪽)
                    d0 = B0[:2] - R[(side_, k0)][0][:2]; d0 /= max(np.linalg.norm(d0), 1e-6)
                    d1 = R[(side_, k1)][1][:2] - A1[:2]; d1 /= max(np.linalg.norm(d1), 1e-6)
                    M_ = np.array([[d0[0], -d1[0]], [d0[1], -d1[1]]])
                    if abs(np.linalg.det(M_)) > 1e-3:
                        tt = np.linalg.solve(M_, A1[:2] - B0[:2])
                        C = np.r_[B0[:2] + d0 * tt[0], zc] if 0 <= tt[0] < 3 and 0 <= tt[1] < 3 else None
                    else:
                        C = None
                    if C is None: tube(s.m, "X_handrail~v", B0, A1, 0.024, 10, col)
                    else:
                        tube(s.m, "X_handrail~v", B0, C, 0.024, 10, col); tube(s.m, "X_handrail~v", C, A1, 0.024, 10, col)
            if ks:
                A = R[(side_, ks[0])][0]; B = R[(side_, ks[-1])][1]
                tube(s.m, "X_handrail~v", A + np.array([0, 0, 0.012]), A - np.array([0, 0, 0.25]), 0.024, 10, col)

    def _push_off_lanes(s, snap, near_l, a2, za):
        """계단을 다 쌓은 뒤, 아래쪽 길 띠(폭/2 + 측구 0.45) 안에 들어온 정점을 길 가장자리선으로 밀어냄 →
        비스듬히 만나는 넓은 계단의 첫 단·옆벽 끝이 길과 나란히 비스듬히 잘린 모양(斜め切り)이 됨(사용자 2026-12-10 "아직 침범, 구조를 바꾸면")."""
        for mat, lst in s.m.parts.items():
            for i_ in range(snap.get(mat, 0), len(lst[0])):
                V = lst[0][i_]; ch = False
                for L_, h_ in near_l:
                    lim = h_ + 0.45
                    sg = 1.0 if L_.project(np.asarray(a2, float))[1] >= 0 else -1.0
                    for j_ in range(len(V)):
                        if V[j_, 2] > za + 3.0: continue
                        sx_, off_ = L_.project(V[j_, :2])
                        if 0.0 < sx_ < L_.L and off_ * sg < lim:
                            V[j_, :2] = np.asarray(L_.at(sx_)[:2], float) + np.asarray(L_.nor(sx_)[:2], float) * sg * lim; ch = True
                if ch:
                    W = V.reshape(-1, 3, 3); N = np.cross(W[:, 1] - W[:, 0], W[:, 2] - W[:, 0])
                    Ln_ = np.linalg.norm(N, axis=1, keepdims=True); N = np.where(Ln_ > 1e-12, N / np.maximum(Ln_, 1e-12), 0)
                    lst[1][i_] = np.repeat(N, 3, 0)

    def split_stair(s, pid):
        """꺾인 계단 길(점 3개 넘음) → 곧은 토막 #k 로 나눔(가운데 끝은 붙는 골목 없음) + 꺾이는 곳 층계참(화강석 판, 땅 밑까지)."""
        P = s.paths[pid]
        pts = [q for i, q in enumerate(P["pts"]) if i == 0 or np.hypot(q[0] - P["pts"][i - 1][0], q[1] - P["pts"][i - 1][1]) > 1e-3]
        if len(pts) <= 2: return [pid]
        out = []
        flat = []
        def lane_at(q):
            """꺾이는 점이 골목 위면 그 골목 'id@x'(계단은 골목 가장자리에서 끝나고 층계참 판은 안 놓음 — 竹林 돌계단 겹친 판)."""
            for L_ in s.paths.values():
                if L_["kind"] != "lane" or "#" in L_["id"] or len(L_["pts"]) < 2: continue
                Lq = Line(kit.smooth(L_["pts"], 2)); sx, off = Lq.project(np.asarray(q[:2], float))
                if abs(off) < L_["w"] / 2 + 0.1 and 0 < sx < Lq.L and abs(float(Lq.at(sx)[2]) - q[2]) < 0.4:
                    return "%s@%.1f" % (L_["id"], q[0])
            return None
        corner_lane = [lane_at(q) for q in pts]
        # 층계참 깊이: 많이 꺾이면 길 폭 정사각, 조금 꺾이면 1.2 m 남짓(踊り場) — 토막은 층계참 가장자리에서 끝냄
        #   (정사각 판이 양 토막 끝 2 m 를 덮어 계단이 판 속에 묻혔음, 학교 앞 GAKKO 걷기 검사·사용자 "튀어나온거")
        half_d = {}
        for i_q in range(1, len(pts) - 1):
            if corner_lane[i_q]: continue
            d1 = np.asarray(pts[i_q][:2], float) - np.asarray(pts[i_q - 1][:2], float); d2 = np.asarray(pts[i_q + 1][:2], float) - np.asarray(pts[i_q][:2], float)
            c_ = float(np.clip(d1 @ d2 / max(np.linalg.norm(d1) * np.linalg.norm(d2), 1e-9), -1, 1)); th = math.acos(c_)
            # 꺾이는 점에서 다른 길이 갈라지면(학교 앞 GAKKO ↔ GS 골목) 그 길 폭만큼 층계참(갈림 마당)
            qb = np.asarray(pts[i_q][:2], float); br = 0.0
            for Q_ in s.paths.values():
                if Q_["id"].split("#")[0] == pid or len(Q_["pts"]) < 2: continue
                for qe in (Q_["pts"][0], Q_["pts"][-1]):
                    if np.hypot(qe[0] - qb[0], qe[1] - qb[1]) < 0.8 and abs(qe[2] - pts[i_q][2]) < 0.4: br = max(br, Q_["w"] / 2 + 0.15)
            if br > 0: half_d[i_q] = min(P["w"] / 2 + 0.05, max(0.6, br)); continue
            if th < math.radians(25): half_d[i_q] = 0.0; continue   # 살짝 꺾임(학교 앞 GAKKO 9°): 층계참 없이 두 토막이 꺾이는 점에서 바로 이어짐
            half_d[i_q] = min(P["w"] / 2 + 0.05, 0.6 + (P["w"] / 2 + 0.05) * math.sin(th))
        def _trim(q, toward, i_q):
            if not half_d.get(i_q): return q
            q = list(q); v = np.asarray(toward[:2], float) - np.asarray(q[:2], float); Lv = float(np.linalg.norm(v))
            if Lv < 1e-6: return q
            cut = min(half_d[i_q], Lv * 0.4)
            return [q[0] + v[0] / Lv * cut, q[1] + v[1] / Lv * cut] + q[2:]
        s._landing_half = getattr(s, "_landing_half", {}); s._landing_half[pid] = half_d
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            if abs(b[2] - a[2]) < 0.05:                         # 평평한 토막 = 긴 층계참(판 하나, 계단 안 만듦)
                flat.append((a, b)); continue
            sid = "%s#%d" % (pid, k)
            a, b = _trim(a, b, k), _trim(b, a, k + 1)
            s.paths[sid] = dict(P, id=sid, pts=[a, b], a=P.get("a") if k == 0 else corner_lane[k], b=P.get("b") if k == len(pts) - 2 else corner_lane[k + 1])
            out.append(sid)
        rg = s.rng("landing", pid)
        Lfull = Line(np.asarray([list(q[:3]) for q in pts], float))   # 블록아웃 계단은 원래 길 전체를 지움(토막을 물린 틈에 옛 돌계단이 드러났음)
        s.cuts.append(dict(kind="lane", pid=pid, s0=0.0, s1=Lfull.L, line=Lfull, hw=P["w"] / 2))
        for i_q, q in enumerate(pts[1:-1], 1):                  # 층계참: 길 폭 정사각(두 토막 방향의 가운데로 돌림), 윗면 = 꺾이는 점 높이 + 3 cm
            if corner_lane[i_q] or half_d.get(i_q) == 0.0: continue
            d1 = np.asarray(pts[i_q][:2], float) - np.asarray(pts[i_q - 1][:2], float); d2 = np.asarray(pts[i_q + 1][:2], float) - np.asarray(pts[i_q][:2], float)
            dd = d1 / max(np.linalg.norm(d1), 1e-6) + d2 / max(np.linalg.norm(d2), 1e-6)
            if np.linalg.norm(dd) < 1e-6: dd = d2
            q = np.asarray(q, float); z = q[2] + 0.03
            ax_ = frame(dd); hh_ = P["w"] / 2 + 0.05; hd_ = half_d.get(i_q, hh_)
            gz = min([s.g(*(q[:2] + ax_[:2, 0] * i_ * hd_ + ax_[:2, 1] * j_ * hh_)) for i_ in (-1, 1) for j_ in (-1, 1)] + [q[2]]) - 0.3   # 몸통은 가장 낮은 모서리 땅까지(옆이 낮으면 판이 튀어나와 보였음)
            if (s.spec.get("style", {}).get(pid)) == "noishi":
                s._noishi_pad(q, frame(dd), hd_, hh_, z, gz, rg)   # 막돌 계단 층계참 = 같은 막돌을 깖(사용자: 판 하나는 어색)
                continue
            bbox(s.m, "F_granite~v", np.array([q[0], q[1], (z + gz) / 2]), frame(dd), (hd_, hh_, (z - gz) / 2),
                 0.02, tint(rg, 0.97, 0.05, green=0.4), s.g)
            s.weeds.append(dict(at=[q[0] + P["w"] / 2, q[1], z], k="moss", s=0.7))
            # 층계참 옆이 1 m 넘게 낮으면 그 면에 間知石 옹벽(맨 콘크리트 덩어리 면이 비어 보였음, 사용자 2026-12-11 학교 앞)
            for j_ in (-1, 1):
                ends = [q[:2] + ax_[:2, 1] * j_ * (hh_ + 0.03) + ax_[:2, 0] * i_ * (hd_ - 0.02) for i_ in (-1, 1)]
                xs_ = np.linspace(0, 1, 6)
                pts_ = [list(ends[0] + (ends[1] - ends[0]) * t_) for t_ in xs_]
                gb = [min(float(s.g(*(np.asarray(p_) + ax_[:2, 1] * j_ * 0.3))), float(s.g(*p_))) for p_ in pts_]
                if z - min(gb) < 1.0: continue
                gb = [min(g_, z - 0.3) for g_ in gb]
                push = 0.08 * (z - min(gb)) + 0.06                       # 法勾配만큼 앞으로(안 그러면 돌이 판 속에 묻힘)
                pts_ = [list(np.asarray(p_) + ax_[:2, 1] * j_ * push) for p_ in pts_]
                from shapely.geometry import LineString as _LSw
                wl_ = _LSw([p_[:2] for p_ in pts_]).buffer(0.25)
                if any(_LSw([q_[:2] for q_ in Q_["pts"]]).buffer(Q_["w"] / 2).intersects(wl_) for Q_ in s.paths.values()
                       if Q_["id"].split("#")[0] != pid and len(Q_["pts"]) >= 2 and abs(float(np.mean([q_[2] for q_ in Q_["pts"]])) - z) < 6):
                    continue                                             # 옆 길(샛길·숨은 길 포함)을 막으면 안 쌓음
                if os.environ.get("FIN_DEBUG"): print("[landing wall]", pid, i_q, j_, [round(v, 1) for v in pts_[0]], round(z - min(gb), 2))
                s._wall(int(hashlib.md5(("land%s_%d_%d" % (pid, i_q, j_)).encode()).hexdigest()[:6], 16) + 7000000, dict(pts=[p_ + [z] for p_ in pts_], top=[z - 0.02] * len(pts_), bot=gb,
                                                           hi=-j_, kind="kenchi", cap="none", drain_holes=0, path=None))
        for a, b in flat:
            a = np.asarray(a, float); b = np.asarray(b, float); d = b[:2] - a[:2]; L = float(np.linalg.norm(d))
            c = (a + b) / 2; z = max(a[2], b[2]) + 0.03
            fx_ = frame(d); hw_ = P["w"] / 2 + 0.05
            gz = min([s.g(*(c[:2] + fx_[:2, 0] * i_ * L / 2 + fx_[:2, 1] * j_ * hw_)) for i_ in (-1, 1) for j_ in (-1, 1)] + [z]) - 0.3
            bbox(s.m, "F_granite~v", np.array([c[0], c[1], (z + gz) / 2]), frame(d), (L / 2 + 0.05, P["w"] / 2 + 0.05, (z - gz) / 2),
                 0.02, tint(rg, 0.97, 0.05, green=0.4), s.g)
        return out

    def _noishi_pad(s, c, ax, hx, hy, z, gz, rg):
        """野面石 층계참: 흙 바닥 위에 윗면 평평한 막돌 2×2~3 개(계단 돌과 같은 재질·색), 몸통은 땅 밑까지."""
        bbox(s.m, "W_kiso~v", np.array([c[0], c[1], (z - 0.08 + gz) / 2]), ax, (hx, hy, (z - 0.08 - gz) / 2), 0.0, (0.4, 0.4, 0.38, 0.6))
        bbox(s.m, "dirt_steps~v", np.array([c[0], c[1], z - 0.05]), ax, (hx + 0.01, hy + 0.01, 0.02), 0.0, (0.42, 0.4, 0.36, 0.8))
        nx = 2 if hx < 0.8 else 3; ny = 2 if hy < 0.8 else 3
        xs = np.linspace(-hx, hx, nx + 1); ys = np.linspace(-hy, hy, ny + 1)
        xs[1:-1] += rg.uniform(-0.08, 0.08, nx - 1); ys[1:-1] += rg.uniform(-0.08, 0.08, ny - 1)
        up3 = np.array([0, 0, 1.0]); t3 = ax[:, 0].copy(); t3[2] = 0; sd = ax[:, 1].copy(); sd[2] = 0
        for i in range(nx):
            for j in range(ny):
                cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
                th = 0.12; zt = z + rg.uniform(-0.008, 0.01)
                cc = np.asarray(c, float)[:3] * 0 + np.array([c[0], c[1], 0]) + t3 * cx + sd * cy + np.array([0, 0, zt - th])
                P = fieldstone(cc, np.stack([t3, -up3, sd], 1), ((xs[i + 1] - xs[i]) / 2 - 0.015, th, (ys[j + 1] - ys[j]) / 2 - 0.015), rg, n=int(rg.integers(8, 11)), bev=0.025)
                hull(s.m, "W_ishizumi~v", P, tint(rg, 1.0, 0.07, green=0.3 + rg.random() * 0.6), s.g)

    def _moss_pad(s, Ln, ya, yb, oa, ob, z, rg, h=0.025):
        """이끼 방석(苔のマット): 칸 안에 작은 덩이(반지름 5~14 cm, 높이 1.5~4 cm) 여러 개를 겹쳐 울퉁불퉁하게.
        한 덩이짜리 원판은 연잎처럼 보였음 → 겹친 덩이 + 진한 초록·누런 초록 섞기."""
        if yb < ya: ya, yb = yb, ya
        if ob < oa: oa, ob = ob, oa
        ry, ro = (yb - ya) / 2, (ob - oa) / 2
        if ry < 0.03 or ro < 0.03: return
        nl = int(np.clip(ry * ro / 0.0035, 4, 14))
        nl = max(3, int(nl * rg.uniform(0.6, 1.0)))                     # 덜 촘촘하게 → 네모 윤곽이 안 보이게
        for _ in range(nl):
            r1 = rg.uniform(0.05, 0.14); r2 = r1 * rg.uniform(0.6, 1.3)
            U_ = lambda lo, hi: (lo + hi) / 2 if hi <= lo else rg.uniform(lo, hi)
            cy = U_(ya + min(r1, ry), yb - min(r1, ry)); co = U_(oa + min(r2, ro), ob - min(r2, ro))
            hh = h * rg.uniform(0.55, 1.4); P = []
            a0 = rg.uniform(0, 2 * np.pi)
            for k in range(9):
                a = a0 + 2 * np.pi * k / 9; r = rg.uniform(0.75, 1.0)
                P.append(Ln.uv(cy + r1 * r * np.cos(a), co + r2 * r * np.sin(a), z + 0.002))
                P.append(Ln.uv(cy + r1 * r * 0.6 * np.cos(a), co + r2 * r * 0.6 * np.sin(a), z + hh * rg.uniform(0.7, 1.0)))
            dry = rg.random() < 0.25                                     # 마른 누런 이끼 가끔
            col = (rg.uniform(0.36, 0.42), rg.uniform(0.42, 0.47), rg.uniform(0.18, 0.22), 1.0) if dry else \
                  (rg.uniform(0.27, 0.33), rg.uniform(0.38, 0.45), rg.uniform(0.15, 0.2), 1.0)
            hull(s.m, "F_moss~v", np.array(P), col, None)

    def _moss_deep_step(s, Ln, ya, yb, o_in, o_out, T, rise, rg):
        """이끼 투성이 계단 한 단: 디딤 위 이끼 얼룩 데칼(양옆 + 가끔 가운데) + 챌판 이끼 얼룩.
        예전 덩이(F_moss hull)는 얼핏 똥처럼 보였음(사용자 2026-12-10) → 납작한 얼룩만. 진짜 이끼 덩이는 맥에서 퀵셀로."""
        W_ = o_out - o_in; run = yb - ya
        pads = [(o_in, o_in + W_ * rg.uniform(0.3, 0.5)), (o_out - W_ * rg.uniform(0.3, 0.5), o_out)]
        if rg.random() < 0.55:
            c = rg.uniform(o_in + W_ * 0.35, o_out - W_ * 0.35); pads.append((c - W_ * 0.2, c + W_ * 0.2))
        tt = Ln.tan(1.0)[:2]
        for oa, ob in pads:
            c = Ln.uv(ya + run * rg.uniform(0.35, 0.55), (oa + ob) / 2, T)
            s.decals.append(dict(k="moss_wall", at=list(c), up=[0, 0, 1], along=[float(tt[0]), float(tt[1]), 0],
                                 size=[run * rg.uniform(0.8, 1.15), 0.12, (ob - oa) * rg.uniform(0.9, 1.2)]))
        t2 = list(Ln.tan(1.0)[:2]) + [0]                                # 챌판 이끼 얼룩(앞을 보고 찍음)
        c = Ln.uv(ya - 0.01, (o_in + o_out) / 2, T - rise / 2)
        s.decals.append(dict(k="moss_wall", at=list(c), up=[-t2[0], -t2[1], 0], along=[-t2[1], t2[0], 0], size=[W_ * rg.uniform(0.7, 1.0), 0.25, rise + 0.06]))
        for _ in range(2):
            q = Ln.uv(ya + rg.uniform(0.05, max(run - 0.05, 0.06)), rg.uniform(o_in + 0.1, o_out - 0.1), T + 0.02)
            s.weeds.append(dict(at=list(q), k="moss", s=rg.uniform(0.7, 1.1)))

    def sando(s, pid, s0, s1):
        """계단 길 하나.
        sando(参道): 앞돌(蹴上石, 화강석 0.30 깊이, 2~3 조각) + 뒤 敷石 판 + 양옆 袖石.
        stair(階段路地): 단마다 콘크리트 한 덩이(모서리 1 cm) + 코 쪽 미끄럼 방지 홈 3줄 + 양옆 콘크리트 경계석.
        둘 다: 물길(drains 의 stair_channel 쪽), 단 몸통은 땅 밑까지, 단 끝 이끼·풀.
        아래 끝은 붙는 골목 가장자리에서 시작. 위 끝은 위 골목이 있으면 그 가장자리, 없으면 블록아웃 계단 격자 높이로 이어짐."""
        P = s.paths[pid]; w = P["w"]; hw = w / 2
        bid = pid.split("#")[0]                                    # 꺾인 계단은 토막(#k)으로 나눠 부름
        MOSS_NOW[0] = M = s.moss(bid)
        style = s.spec.get("style", {}).get(bid) or ("sando" if P["kind"] == "sando" else "stair")
        pts = [np.asarray(q, float) for q in P["pts"]]
        lo_node, hi_node = P.get("a"), P.get("b")
        if pts[0][2] > pts[-1][2]: pts = pts[::-1]; lo_node, hi_node = hi_node, lo_node
        A, B = pts[0], pts[-1]                                       # 아래 → 위(곧은 계단)
        Ln = Line([A, B])
        lo_lane = s.spec.get("stair_lo", {}).get(pid) or s._lane_of(lo_node)
        hi_lane = s._lane_of(hi_node)
        n_c = max(1, int(round(abs(B[2] - A[2]) / 0.165)))
        run_c = Ln.L / n_c; rise_c = (B[2] - A[2]) / n_c
        def _gap(lane, q, outward):                                  # 계단 끝점이 붙는 골목 가운데선 앞(계단 쪽)에 이미 떨어져 있는 거리(+), 넘어가 있으면(−)
            Q_ = np.asarray([p_[:3] for p_ in s.paths[lane]["pts"]], float)
            if len(Q_) < 2: return 0.0
            L_ = Line(Q_); c_ = np.asarray(L_.at(L_.project(np.asarray(q[:2], float))[0])[:2], float)
            return -float((np.asarray(q[:2], float) - c_) @ outward)
        t_ab = (B[:2] - A[:2]) / max(np.hypot(*(B[:2] - A[:2])), 1e-9)
        if hi_lane and s1 >= Ln.L - 0.05:                            # 위 골목 가장자리까지(그 골목 마감 윗면 = 중심 + 3 cm)
            y_end = Ln.L - max(0.0, s.paths[hi_lane]["w"] / 2 + 0.14 - _gap(hi_lane, B, t_ab)); z_end = B[2] + 0.03
        else:
            k_end = min(n_c, int(round(s1 / run_c)))                 # 블록아웃 계단과 만나는 경계(단 번호)
            y_end = k_end * run_c; z_end = A[2] + k_end * rise_c + 0.02
        y0 = max(0.0, s.paths[lo_lane]["w"] / 2 + 0.14 - _gap(lo_lane, A, -t_ab)) if lo_lane else 0.0  # 아래 골목 가장자리
        # 비스듬히 붙는 넓은 계단: 가운데선만 길 가장자리에 맞추면 한쪽 옆벽 모서리가 차도 안에 남음(학교 앞 GAKKO, 사용자 2026-12-10
        #   "차가 못 다님, 침범 아예 안 하게") → 양 옆 모서리(옆벽 바깥까지)가 근처 모든 길 띠 밖에 나올 때까지 아래 끝을 올림
        near_l = []
        for q_id, Pq in s.paths.items():
            if Pq.get("kind") not in ("lane", "road", "shop", "plaza") or q_id == pid: continue
            Q_ = np.asarray([p_[:2] for p_ in Pq["pts"]], float)
            if len(Q_) < 2 or np.min(np.hypot(*(Q_ - A[:2]).T)) > 25: continue
            L_ = Line(np.c_[Q_, np.zeros(len(Q_))])
            if abs(L_.project(A[:2])[1]) < Pq["w"] / 2 + hw + 1.0: near_l.append((L_, Pq["w"] / 2))
        def _inside(y_):
            for o_ in (-hw - 0.12, hw + 0.12):
                q_ = Ln.uv(y_, o_, 0)[:2]
                for L_, h_ in near_l:
                    sx_, off_ = L_.project(q_)
                    if 0.0 < sx_ < L_.L and abs(off_) < h_ + 0.45: return True   # 길 띠 + 옆 측구(U字溝 0.3 + 턱)까지 비움(사용자 "배수로 침범")
            return False
        while near_l and y0 < Ln.L * 0.4 and _inside(y0): y0 += 0.05
        _snap = {k_: len(v_[0]) for k_, v_ in s.m.parts.items()}     # 아래 끝 길 띠 밀어내기(맨 끝 _push_off_lanes)
        if y0 > 0.3 and near_l:
            # 물린 아래 끝 ~ 길(측구) 가장자리 사이 = 맨땅(진흙처럼 보였음, 사용자 2026-12-10) → 콘크리트 앞마당(土間コン) 판, 길 띠는 비움
            from shapely.geometry import Polygon as _Pg, LineString as _LS2
            from shapely.ops import triangulate as _tri
            ow = hw + 0.12
            rect = _Pg([tuple(Ln.uv(0.0, -ow, 0)[:2]), tuple(Ln.uv(0.0, ow, 0)[:2]), tuple(Ln.uv(y0, ow, 0)[:2]), tuple(Ln.uv(y0, -ow, 0)[:2])])
            for L_, h_ in near_l:
                rect = rect.difference(_LS2([tuple(L_.at(x_)[:2]) for x_ in np.linspace(0, L_.L, max(2, int(L_.L / 0.5) + 1))]).buffer(h_ + 0.45, cap_style=2))
            za = A[2] + 0.02
            for g_ in getattr(rect, "geoms", [rect]):
                if g_.area < 0.05: continue
                for t_ in _tri(g_):
                    if not g_.buffer(1e-6).contains(t_.centroid): continue
                    P3 = np.array([[x_, y_, za] for x_, y_ in list(t_.exterior.coords)[:3]])
                    T_ = [[0, 1, 2]] if np.cross(P3[1] - P3[0], P3[2] - P3[0])[2] > 0 else [[0, 2, 1]]
                    s.m.add("W_steps~v", P3, T_, (0.55, 0.55, 0.53, 1))
                ex = np.asarray(g_.exterior.coords)
                for a_, b_ in zip(ex[:-1], ex[1:]):                     # 가장자리 옆면(땅 밑 0.2 까지)
                    Q4 = np.array([[a_[0], a_[1], za], [b_[0], b_[1], za], [b_[0], b_[1], za - 0.2], [a_[0], a_[1], za - 0.2]])
                    s.m.add("W_steps~v", Q4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], (0.5, 0.5, 0.48, 1))
        z0 = A[2] + 0.03
        n = max(1, int(round((z_end - z0) / 0.165)))
        rise = (z_end - z0) / n; run = (y_end - y0) / n
        rg = s.rng("sando", pid)
        ax = frame(Ln.tan(1.0))
        chan_w = 0.22
        # 물길 쪽: drains 의 stair_channel 가운데 점이 Line 의 어느 쪽(off 부호)인가. 없으면 물길 없음
        ch = [d for d in s.W["drains"] if d["path"] == bid and d["type"] == "stair_channel"]
        if ch:
            q = np.asarray(ch[0]["pts"][len(ch[0]["pts"]) // 2], float)
            csd = 1 if Ln.project(q[:2])[1] > 0 else -1
            o_ch = csd * (hw - chan_w / 2 - 0.04)
            o_in, o_out = (-hw, hw - chan_w - 0.08) if csd > 0 else (-hw + chan_w + 0.08, hw)
        else:
            csd = 0; o_in, o_out = -hw, hw
        side_o = (-hw - 0.1, hw + 0.1)                               # 袖石·경계석(양옆 바깥)
        for k in range(n):
            ya = y0 + k * run; yb = ya + run; T = z0 + (k + 1) * rise
            gmin = min(s.g(*Ln.uv(y_, o_, 0)[:2]) for y_ in (ya, yb) for o_ in (o_in, o_out))
            zb_ = min(T - rise, gmin) - 0.3
            if style == "sando":
                # 앞돌: 폭을 2~3 조각
                cuts = [o_in, o_out]
                for _ in range(rg.integers(1, 3)): cuts.append(rg.uniform(o_in + 0.6, o_out - 0.6))
                cuts = sorted(cuts)
                for p0, p1 in zip(cuts, cuts[1:]):
                    c = Ln.uv(ya + 0.15, (p0 + p1) / 2, (T + T - rise - SINK) / 2)
                    bbox(s.m, "F_granite~v", c, ax, (0.15 - 0.004, (p1 - p0) / 2 - 0.004, (rise + SINK) / 2), 0.022,
                         tint(rg, 1.0, 0.05, green=rg.random() * 0.3), s.g, rg, 0.003, 0.004)
                # 디딤 敷石: 앞돌 뒤 ~ 다음 앞돌까지, 판 2~4 장
                d0, d1 = ya + 0.30 + 0.008, yb - 0.004
                if d1 - d0 > 0.02:
                    xs = [o_in]
                    while xs[-1] < o_out - 0.5: xs.append(min(o_out, xs[-1] + rg.uniform(0.6, 1.1)))
                    xs[-1] = o_out
                    for p0, p1 in zip(xs, xs[1:]):
                        c = Ln.uv((d0 + d1) / 2, (p0 + p1) / 2, T - 0.008 - 0.05)
                        bbox(s.m, "R_ishidan~v", c, ax, ((d1 - d0) / 2 - 0.004, (p1 - p0) / 2 - 0.005, 0.05), 0.014,
                             tint(rg, 0.97, 0.06, green=0.3 + rg.random() * 0.5), s.g, rg, 0.002, 0.004)
                    c = Ln.uv((d0 + d1) / 2, (o_in + o_out) / 2, T - 0.03)
                    bbox(s.m, "F_joint~v", c, ax, ((d1 - d0) / 2 + 0.01, (o_out - o_in) / 2, 0.02), 0.0, (0.5, 0.5, 0.5, 1))
                # 단 몸통(디딤 밑 채움, 땅 밑까지) — 옆에서 봐도 얇은 판이 뜨지 않게
                c = Ln.uv((ya + yb) / 2, (o_in + o_out) / 2, (T - 0.06 + zb_) / 2)
                bbox(s.m, "W_kiso~v", c, ax, (run / 2, (o_out - o_in) / 2, (T - 0.06 - zb_) / 2), 0.0, (0.45, 0.45, 0.44, 0.7))
            elif style == "noishi":
                # 野面石 돌계단(네 번째 계단, 사용자 2026-12-09 "계단 하나 더"): 단마다 윗면 평평한 막돌 2~4 개(윤곽 들쭉날쭉),
                # 앞 끝이 곧 단 코(높이 = 돌 두께), 돌 사이는 흙·이끼 줄눈. 단 높이·위치는 고르게(걷기), 돌 윗면만 ±1 cm
                cuts = [o_in - 0.06, o_out + 0.06]
                for _ in range(rg.integers(1, 4)): cuts.append(rg.uniform(o_in + 0.35, o_out - 0.35))
                cuts = sorted(cuts)
                up3 = np.array([0, 0, 1.0]); t3_ = np.array([ax[0, 0], ax[1, 0], 0.0]); sd3 = np.array([ax[0, 1], ax[1, 1], 0.0])
                for p0, p1 in zip(cuts, cuts[1:]):
                    if p1 - p0 < 0.2: continue
                    th = (rise + 0.18) / 2
                    ztop = T + rg.uniform(-0.008, 0.012)
                    c = Ln.uv(ya + run / 2 + rg.uniform(-0.015, 0.02), (p0 + p1) / 2, ztop - th)
                    P = fieldstone(c, np.stack([t3_, -up3, sd3], 1), (run / 2 + 0.035, th, (p1 - p0) / 2 + 0.02), rg, n=int(rg.integers(8, 11)), bev=0.025)
                    hull(s.m, "W_ishizumi~v", P, tint(rg, 1.0, 0.07, green=0.3 + rg.random() * 0.6), s.g)
                # 줄눈 흙(돌 사이로 보이는 바닥) + 몸통(땅 밑까지)
                c = Ln.uv((ya + yb) / 2, (o_in + o_out) / 2, T - 0.05)
                bbox(s.m, "dirt_steps~v", c, ax, (run / 2 + 0.01, (o_out - o_in) / 2 + 0.06, 0.02), 0.0, (0.42, 0.4, 0.36, 0.8))
                c = Ln.uv((ya + yb) / 2, (o_in + o_out) / 2, (T - 0.08 + zb_) / 2)
                bbox(s.m, "W_kiso~v", c, ax, (run / 2, (o_out - o_in) / 2, (T - 0.08 - zb_) / 2), 0.0, (0.4, 0.4, 0.38, 0.6))
                if rg.random() < 0.7:                                # 돌 틈 이끼·풀
                    q = Ln.uv(ya + rg.uniform(0.05, run - 0.05), rg.choice(cuts[1:-1] or [o_in + 0.1]), T - 0.03)
                    s.weeds.append(dict(at=list(q), k="moss" if rg.random() < 0.6 else "grass", s=rg.uniform(0.5, 0.8)))
            else:
                # 콘크리트 한 단(디딤 + 몸통 한 덩이, 땅 밑까지). 단 사이 6 mm 줄눈, 오래돼 색이 단마다 조금씩 다름
                c = Ln.uv((ya + yb) / 2, (o_in + o_out) / 2, (T + zb_) / 2)
                bbox(s.m, "W_steps~v", c, ax, (run / 2 - 0.003, (o_out - o_in) / 2 - 0.003, (T - zb_) / 2), 0.012,
                     tint(rg, 0.98, 0.045, green=0.25 + rg.random() * 0.45), s.g, rg, 0.002, 0.004)
                for j in range(3):                                   # 미끄럼 방지 홈(코에서 4·8·12 cm, 폭 1 cm)
                    yy = ya + 0.04 + 0.04 * j
                    Q = np.array([Ln.uv(yy - 0.005, o_in + 0.06, T + 0.0015), Ln.uv(yy + 0.005, o_in + 0.06, T + 0.0015),
                                  Ln.uv(yy + 0.005, o_out - 0.06, T + 0.0015), Ln.uv(yy - 0.005, o_out - 0.06, T + 0.0015)])
                    s.m.add("F_crack~v", Q, [[0, 2, 1], [0, 3, 2]] if np.cross(Q[1] - Q[0], Q[2] - Q[0])[2] < 0 else [[0, 1, 2], [0, 2, 3]], (0.22, 0.22, 0.21, 1))
                if rg.random() < 0.25:                               # 코 이 빠짐(欠け): 어두운 작은 조각
                    o_ = rg.uniform(o_in + 0.15, o_out - 0.15)
                    bbox(s.m, "F_hole~v", Ln.uv(ya + 0.012, o_, T - 0.012), ax, (0.014, rg.uniform(0.03, 0.07), 0.012), 0.004, (0.3, 0.3, 0.3, 1))
            # 袖石·경계석(양옆): 단마다 한 개, 단 윗면보다 6 cm 높고 땅에 박힘
            for o_c in side_o:
                ge = min(s.g(*Ln.uv(ya, o_c, 0)[:2]), s.g(*Ln.uv(yb, o_c, 0)[:2]))
                zb2 = min(T - rise, ge) - SINK
                c = Ln.uv((ya + yb) / 2, o_c, (T + 0.06 + zb2) / 2)
                if True:
                    # 袖壁·袖石(2026-12-09 사용자: 단마다 따로 놓은 袖石은 깨지고 떠 보임 → 참도도 기울기 따라 한 줄로): 계단 기울기 따라 비스듬한 콘크리트 벽(윗면 = 코 선 + 12 cm), 밑은 땅·단 밑까지 → 옆에서 톱니(단 옆모양)가 안 보임
                    nl = lambda y_: z0 + (y_ - y0) / (y_end - y0) * (z_end - z0) + rise * 0.5
                    pa = Ln.uv(ya, o_c, (z0 + rise + 0.02) if k == 0 else nl(ya) + 0.12)      # 양 끝은 붙는 골목 높이로 내려 끝이 튀어나오지 않게(사용자 2차 지적)
                    pb = Ln.uv(yb, o_c, (z_end + 0.04) if k == n - 1 else nl(yb) + 0.12)
                    t3 = pb - pa; Lt = np.linalg.norm(t3); t3 /= Lt
                    side = np.array([ax[0, 1], ax[1, 1], 0.0]); up = np.cross(t3, side); up /= np.linalg.norm(up)
                    if up[2] < 0: up = -up
                    depth = max(nl(ya) + 0.12 - zb2, nl(yb) + 0.12 - zb2, 0.4)
                    cc = (pa + pb) / 2 - up * depth / 2
                    if style in ("sando", "stair"):
                        # 옆 벽 = 윗변만 기울고 양 끝은 수직, 밑은 땅 밑(zb2)까지 수평(기운 상자는 밑 모서리가 깊이 × sinθ 만큼
                        #   계단 앞 길로 튀어나와 비스듬한 쐐기가 됐음 — 학교 앞 넓은 계단, 사용자 2026-12-10 9번)
                        hwk, bv = (0.1, 0.02) if style == "sando" else (0.07, 0.01)
                        sd2 = side[:2]; pts = []
                        for P_ in (pa, pb):
                            for o2 in (-1, 1):
                                xy = P_[:2] + sd2 * o2 * hwk; xyi = P_[:2] + sd2 * o2 * (hwk - bv)
                                pts += [[xyi[0], xyi[1], P_[2]], [xy[0], xy[1], P_[2] - bv], [xy[0], xy[1], zb2]]
                        kit.hull(s.m, "F_granite~v" if style == "sando" else "F_kerb~v", np.array(pts),
                                 tint(rg, 0.95, 0.04, green=0.4 if style == "sando" else 0.5), s.g)
                    elif style == "noishi":                          # 막돌 계단 옆: 낮은 막돌 줄(코 선 + 5 cm), 모서리 둥글게
                        bbox(s.m, "W_ishizumi~v", cc - up * 0.07, np.stack([t3, side, up], 1), (Lt / 2 + 0.01, 0.12, depth / 2), 0.04, tint(rg, 0.9, 0.06, green=0.6), s.g, rg, 0.006, 0.01)
                    else:
                        bbox(s.m, "F_kerb~v", cc, np.stack([t3, side, up], 1), (Lt / 2 + 0.006, 0.07, depth / 2), 0.01, tint(rg, 0.95, 0.04, green=0.5), s.g)
            # 단 끝 이끼·풀(계단 골목은 더 많이 — '이끼 돌계단')
            for sdd in (-hw - 0.26, hw + 0.26):
                if rg.random() < (0.7 if style == "sando" else 0.85):
                    q = Ln.uv(ya + rg.uniform(0.1, max(run - 0.1, 0.11)), sdd, T)
                    s.weeds.append(dict(at=[q[0], q[1], max(s.g(q[0], q[1]), T - rise)], k="grass" if rg.random() < 0.6 else "fern", s=rg.uniform(0.6, 1.2)))
            for _ in range(1 if style == "sando" else 2):
                if rg.random() < 0.55:                               # 단 안쪽 모서리 이끼
                    q = Ln.uv(ya + 0.02, rg.choice([o_in + rg.uniform(0.03, 0.15), o_out - rg.uniform(0.03, 0.15), rg.uniform(o_in + 0.2, o_out - 0.2)]), T - rise)
                    s.weeds.append(dict(at=list(q), k="moss", s=0.7))
            if M > 1.05:                                             # 이끼 투성이 계단(퀵셀 이끼 돌계단 느낌)
                s._moss_deep_step(Ln, ya, yb, o_in, o_out, T, rise, rg)
            # 이끼 많은 계단 라인: 디딤 가장자리·뒤 모서리에 이끼 얼룩(발이 덜 닿는 양옆 위주, 위에서 내려 찍음)
            if M > 0.45:
                for sg in (-1, 1):
                    if rg.random() < (M - 0.3) * 1.1:
                        wd = rg.uniform(0.3, 0.55) + (M - 0.45) * 0.6
                        o_ = sg * (hw - wd / 2 + rg.uniform(-0.05, 0.12))
                        c = Ln.uv(ya + run * rg.uniform(0.45, 0.7), o_, T)
                        s.decals.append(dict(k="moss_wall", at=list(c), up=[0, 0, 1], along=list(Ln.tan(1.0)[:2]) + [0],
                                             size=[run * rg.uniform(0.7, 1.05), 0.3, wd]))
                if M > 0.75 and rg.random() < 0.35:                  # 가운데도 가끔(덜 밟힌 계단)
                    c = Ln.uv(ya + run * 0.75, rg.uniform(-hw * 0.4, hw * 0.4), T)
                    s.decals.append(dict(k="moss_wall", at=list(c), up=[0, 0, 1], along=list(Ln.tan(1.0)[:2]) + [0],
                                         size=[run * 0.5, 0.3, rg.uniform(0.3, 0.6)]))
        # 물길: 바닥(경사) + 바깥 벽(콘크리트 8 cm). 안쪽 벽 = 앞돌·敷石 옆면
        if csd:
            ys = np.linspace(y0 - 0.1, y_end, max(8, int((y_end - y0) / 0.5)))
            zl = lambda y: z0 + (y - y0) / (y_end - y0) * (z_end - z0) - 0.10
            Lp = [Ln.uv(y, o_ch + chan_w / 2, zl(y)) for y in ys]; Rp = [Ln.uv(y, o_ch - chan_w / 2, zl(y)) for y in ys]
            strip(s.m, "W_ditch_lid~v", Lp, Rp, (0.33, 0.35, 0.31, 0.6))
            k = 0
            while k < len(ys) - 1:
                ya, yb = ys[k], ys[-1]                                  # 물길 바깥 벽은 한 덩이(3단마다 끊으면 조각 줄로 보임 — 사용자 2차 지적)
                ym = (ya + yb) / 2
                wo = o_ch + csd * (chan_w / 2 + 0.02)
                c = Ln.uv(ym, wo, (zl(ym) + 0.16 + zl(ym) - 0.25) / 2)
                hh = (0.41) / 2
                t3 = (Ln.uv(yb, wo, zl(yb)) - Ln.uv(ya, wo, zl(ya))); t3 /= np.linalg.norm(t3)
                side = np.array([ax[0, 1], ax[1, 1], 0.0]); up = np.cross(t3, side); up /= np.linalg.norm(up)
                if up[2] < 0: up = -up
                bbox(s.m, "W_ditch_lid~v", c, np.stack([t3, side, up], 1), ((yb - ya) / 2 + 0.002, 0.04, hh), 0.01, (0.47, 0.47, 0.46, 1), s.g)
                k = len(ys)
            # 물길 바닥 이끼(젖은 쪽)
            for y in np.arange(y0 + 0.3, y_end, 0.9):
                if rg.random() < 0.5: s.weeds.append(dict(at=list(Ln.uv(y, o_ch, zl(y) + 0.005)), k="moss", s=0.6))
        # 손잡이(finish.edges 의 rail): 袖石 위 기둥 1.5 m 마다 + 계단 코 선 위 0.85 m 관 하나, 아래 끝은 꺾어 내림
        rails = [e["side"] for e in s.W["finish"]["edges"] if e["path"] == bid and e["cls"] == "rail"]
        if rails and (style == "sando" or w >= 1.8):              # 넓은 계단·참도는 양쪽 다(사용자: 같은 조건인데 한쪽만은 이상함)
            rails = ["L", "R"]
        rtype = {e["side"]: e.get("type") for e in s.W["finish"]["edges"] if e["path"] == bid and e["cls"] == "rail"}
        for side_ in sorted(set(rails)):
            sd = 1 if side_ == "L" else -1
            if P["pts"][0][2] < P["pts"][-1][2]: sd = -sd     # edges L·R 은 길 pts 순서 기준(아래→위면 Ln 과 같은 방향)
            on_wall = rtype.get(side_) == "wall_handrail"
            o_r = -sd * ((hw - 0.07) if on_wall else (hw + 0.1))   # 벽 손잡이는 벽 앞 7 cm 안쪽(벽을 뚫지 않게 — 사용자 2차 지적)
            ya_, yb_ = y0 + 0.25, y_end - 0.05
            lo3 = np.asarray(Ln.uv(y0, 0.0, z0), float)      # 아래 끝에 옆에서 붙는 길(옆문 등)이 있으면 손잡이를 그 폭만큼 늦게 시작
            t_lo = np.asarray(Ln.uv(y0 + 0.5, 0.0, z0), float)[:2] - lo3[:2]; t_lo /= max(np.linalg.norm(t_lo), 1e-6)
            for Q in s.W["paths"]:
                if Q["id"].split("#")[0] == bid: continue
                for qe, qn in ((Q["pts"][0], Q["pts"][1]), (Q["pts"][-1], Q["pts"][-2])):
                    qe = np.asarray(qe, float); dq = qe[:2] - np.asarray(qn, float)[:2]
                    if np.linalg.norm(qe[:2] - lo3[:2]) < 1.0 and abs(qe[2] - z0) < 0.6 and np.linalg.norm(dq) > 1e-6 \
                            and abs(dq @ t_lo) / np.linalg.norm(dq) < 0.5:
                        ya_ = max(ya_, y0 + float(Q["w"]) / 2 + 0.35)
            if ya_ - y0 > 1.0 and len(set(rails)) > 1:
                continue        # 옆길 때문에 1 m 넘게 늦게 시작하는 쪽 난간은 뺌(계단 중간에 혼자 덩그러니, 사용자 2026-12-10 竹林)
            nose = lambda y: z0 + (y - y0) / (y_end - y0) * (z_end - z0) + rise * 0.5
            ys_ = np.linspace(ya_, yb_, max(2, int(math.ceil((yb_ - ya_) / 1.2)) + 1))   # 기둥 1.2 m 안(사용자 "난간 중간중간 다리 없음")
            for y in ys_:
                k_ = min(n - 1, max(0, int((y - y0) / run)))
                if on_wall:                                     # 벽 받침쇠(브래킷): 손잡이 → 벽면
                    tube(s.m, "X_handrail~v", Ln.uv(y, o_r, nose(y) + 0.82), Ln.uv(y, -sd * (hw + 0.12), nose(y) + 0.82), 0.012, 6, (0.5, 0.5, 0.5, 1))
                    continue
                base = Ln.uv(y, o_r, z0 + (k_ + 1) * rise + 0.06)
                tube(s.m, "X_handrail~v", base - np.array([0, 0, 0.05]), Ln.uv(y, o_r, nose(y) + 0.85), 0.021, 8, (0.5, 0.5, 0.5, 1))
            ext_hi = 0.1 if (hi_lane or on_wall) else 0.4
            A_ = Ln.uv(ya_ - 0.15, o_r, nose(ya_) + 0.85); B_ = Ln.uv(yb_ + ext_hi, o_r, nose(yb_ + ext_hi) + 0.85)
            tube(s.m, "X_handrail~v", A_, B_, 0.024, 10, (0.5, 0.5, 0.5, 1))
            if on_wall and "#" in pid:                         # 꺾인 계단 벽 손잡이: 층계참 건너 이을 끝 기록(join_wall_rails)
                s.wrails.setdefault(bid, {})[(side_, int(pid.split("#")[1]))] = (np.asarray(A_, float), np.asarray(B_, float))
            else:
                tube(s.m, "X_handrail~v", A_ + np.array([0, 0, 0.012]), A_ - np.array([0, 0, 0.25]), 0.024, 10, (0.5, 0.5, 0.5, 1))
        push_l = []                                                   # 밀어내기는 계단 아래 끝과 같은 높이의 길만(위·아래 다른 단 골목 말고)
        for L_, h_ in near_l:
            sx_, off_ = L_.project(np.asarray(A[:2], float))
            if sx_ < 1.0 or sx_ > L_.L - 1.0: continue                 # 계단 끝에 붙는 연결 토막(GK)은 밀지 않음
            if abs(off_) < h_ + hw + 0.6: push_l.append((L_, h_))
        push_l = [(L_, h_) for (L_, h_) in push_l if any(abs(q_[2] - A[2]) < 0.6 and np.hypot(q_[0] - A[0], q_[1] - A[1]) < 15
                                                          for P_ in s.paths.values() if len(P_["pts"]) > 1 and P_["w"] / 2 == h_
                                                          for q_ in P_["pts"] if abs(L_.project(np.asarray(q_[:2], float))[1]) < 0.05)]
        if push_l and y0 > 0.3 and _inside(y0):                     # 물려도 모서리가 길 띠에 남는(물림 한도에 걸린) 계단만
            s._push_off_lanes(_snap, push_l, A[:2], A[2])
        s.ztop[pid] = lambda y: z0 + max(0, min(n, math.ceil((y - y0) / run))) * rise if y > y0 else z0
        s.cuts.append(dict(kind="lane", pid=pid, s0=0.0, s1=(Ln.L if hi_lane and s1 >= Ln.L - 0.05 else y_end), line=Ln, hw=hw))
        s.stairs[pid] = dict(y0=y0, run=run, rise=rise, n=n)

    # ---------------------------------------------------------- 옹벽
    def walls(s, claimed):
        """구역 다각형 안에 반 이상 든 옹벽을 다시 쌓음. claimed = 앞 구역이 이미 가져간 옹벽(두 번 쌓지 않게)."""
        R = s.W["retaining"]
        out = []
        sys.path.insert(0, os.path.join(ROOT, "tools/plan10"))
        import shrine
        gone = shrine.walls_inside(s.W)                  # 신사 단 안에서 녹은 옹벽(make_meshes 도 안 만듦, grade.dissolved)
        import grade as _grd
        gone = set(gone) | _grd.stub_walls(s.W)          # 외톨이 짧은 벽(비탈로 풂, make_meshes 와 같게)
        for i, w in enumerate(R):
            P = np.asarray(w["pts"], float)
            if len(P) < 2 or i in claimed or i in gone: continue
            inside = np.mean([in_poly(p, s.poly) for p in P[:, :2]])
            if inside < 0.5: continue
            if s.paths.get(w.get("path"), {}).get("kind") == "shortcut": continue   # 사다리 지름길이 붙는 벽은 블록아웃 그대로(돌이 불룩하면 사다리를 막음)
            claimed.add(i)
            out.append(i)
            for w_ in s._clip_stairs(w): s._wall(i, w_)
        return out

    def _clip_stairs(s, w):
        """계단(stair·sando) 몸통 + 옆벽 자리(폭/2 + 0.25)에 들어온 옹벽 토막은 잘라 냄 — 옹벽이 계단 옆벽을 뚫고 겹쳐 보였음
        (학교 앞 GAKKO, 사용자 2026-12-10 "겹쳐짐"). 잘린 조각마다 top·bot 을 보간해 따로 쌓음."""
        from shapely.geometry import LineString as _LS, Point as _Pt
        if not hasattr(s, "_stair_polys"):
            s._stair_polys = []
            for P_ in s.paths.values():
                if P_.get("kind") not in ("stair", "sando") or len(P_["pts"]) < 2: continue
                s._stair_polys.append(_LS([q[:2] for q in P_["pts"]]).buffer(P_["w"] / 2 + 0.25, cap_style=2))
        P = np.asarray(w["pts"], float)
        if len(P) < 2 or not s._stair_polys: return [w]
        L0 = _LS(P[:, :2])
        hit = [sp for sp in s._stair_polys if sp.intersects(L0)]
        if not hit: return [w]
        S = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]
        us = np.linspace(0, S[-1], max(3, int(S[-1] / 0.1) + 1))
        xy = np.c_[np.interp(us, S, P[:, 0]), np.interp(us, S, P[:, 1])]
        keep = np.array([not any(sp.contains(_Pt(*q)) for sp in hit) for q in xy])
        top = np.interp(us, S, np.asarray(w["top"], float)); bot = np.interp(us, S, np.asarray(w["bot"], float))
        out = []; k = 0
        while k < len(us):
            if not keep[k]: k += 1; continue
            j = k
            while j + 1 < len(us) and keep[j + 1]: j += 1
            if us[j] - us[k] > 0.6:
                idx = np.unique(np.r_[np.arange(k, j + 1, 5), j])
                w2 = dict(w); w2["pts"] = [[float(xy[m, 0]), float(xy[m, 1])] + list(P[0, 2:3]) for m in idx]
                w2["top"] = [float(top[m]) for m in idx]; w2["bot"] = [float(bot[m]) for m in idx]
                out.append(w2)
            k = j + 1
        return out

    def _wall(s, i, w):
        rg = s.rng("wall", i)
        P = np.asarray(w["pts"], float)[:, :2]; top = np.asarray(w["top"], float); bot = np.asarray(w["bot"], float) - WALL_SINK
        if w.get("curved") and len(P) > 3:
            sm = kit.smooth(np.column_stack([P, top, bot]), 2); P, top, bot = sm[:, :2], sm[:, 2], sm[:, 3]
        Ln = Line(np.column_stack([P, top]))
        L = Ln.L
        if L < 0.3: return
        topf = lambda x: float(np.interp(x, Ln.S, top[:len(Ln.S)] if len(top) >= len(Ln.S) else np.interp(Ln.S, np.linspace(0, L, len(top)), top)))
        botf = lambda x: float(np.interp(x, Ln.S, bot[:len(Ln.S)] if len(bot) >= len(Ln.S) else np.interp(Ln.S, np.linspace(0, L, len(bot)), bot)))
        hi = w["hi"]
        face = lambda x: -hi * Ln.nor(x)                # 벽면이 보는 쪽(낮은 쪽)
        kind = w["kind"]
        batter = 0.08 if kind == "kenchi" else (0.02 if kind == "rc" else 0.12)     # 높이 1 m 당 뒤로 눕는 양(法勾配), RC 옹벽은 거의 수직
        # 이끼 정도: 붙은 길(없으면 가장 가까운 길) + 벽마다 조금씩. 중간 골목 벽 몇 개는 이끼 벽으로
        M = s.moss(w["path"]) if w.get("path") else s.moss_near(Ln.at(L / 2))
        M = float(np.clip(M + rg.uniform(-0.12, 0.12) + (0.35 if 0.3 < M < 0.65 and rg.random() < 0.22 else 0.0), 0, 1.35))
        MOSS_NOW[0] = M
        # 大谷石 담(세 번째 돌담, 사용자 2026-12-09 "돌담 하나 더"): 2.4 m 이하 막돌 벽 셋 중 하나쯤, 동네 집 앞 낮은 옹벽
        oya = (kind == "ishizumi" and float(np.max(top - bot)) <= 2.4 + WALL_SINK
               and int(hashlib.md5(("oya%d" % i).encode()).hexdigest()[:4], 16) % 100 < 35)
        if oya: batter = 0.02                           # 大谷石은 거의 수직으로 쌓음

        def fp(x, z, out=0.0):
            """벽면 위 점: 호 x, 높이 z, 앞으로 out."""
            zb = botf(x)
            base = Ln.at(x)[:2] - face(x) * batter * max(0.0, min(z, topf(x)) - zb - WALL_SINK)
            q = base + face(x) * out
            return np.array([q[0], q[1], z])
        # 뒤판(어두운 흙·모르타르): 돌 틈으로 보이는 면, 돌 앞면보다 4 cm 뒤
        xs = np.linspace(0, L, max(2, int(L / 0.25) + 1))
        Lp = [fp(x, botf(x), -0.04) for x in xs]; Up = [fp(x, topf(x), -0.04) for x in xs]
        for k in range(len(xs) - 1):
            Q = np.array([Lp[k], Lp[k + 1], Up[k + 1], Up[k]])
            n_ = np.cross(Q[1] - Q[0], Q[2] - Q[0])
            T = [[0, 1, 2], [0, 2, 3]] if np.dot(n_[:2], face(xs[k])) > 0 else [[0, 2, 1], [0, 3, 2]]
            s.m.add("F_joint~v", Q, T, (0.45, 0.47, 0.42, 1), np.array([0.5, 0.5, 0.8, 0.8]))
        # 윗면(갓): 면에서 몸통 쪽 0.6 m
        cap_t = 0.6
        # 갓 판 끝: 다른 벽과 안 만나는 끝(외톨이 끝)은 돌보다 비죽 나오지 않게 0.2 m 물림(사용자 2026-12-10 H083 "비죽 튀어나옴")
        from shapely.geometry import LineString as _LS, Point as _Pt
        if not hasattr(s, "_wall_lines"):
            s._wall_lines = [_LS([q[:2] for q in r["pts"]]) for r in s.W["retaining"] if len(r["pts"]) >= 2]
        def _free(pt):
            return sum(1 for g in s._wall_lines if g.distance(_Pt(*pt)) < 0.5) <= 1
        ca = 0.2 if _free(P[0]) else 0.0; cb = L - (0.2 if _free(P[-1]) else 0.0)
        xs_c = xs[(xs > ca) & (xs < cb)]; xs_c = np.r_[ca, xs_c, cb] if cb - ca > 0.1 else np.array([])
        for k in range(len(xs_c) - 1):
            a, b = xs_c[k], xs_c[k + 1]
            Q = np.array([fp(a, topf(a), -0.02), fp(b, topf(b), -0.02), fp(b, topf(b), -cap_t), fp(a, topf(a), -cap_t)])
            T = [[0, 1, 2], [0, 2, 3]] if np.cross(Q[1] - Q[0], Q[2] - Q[0])[2] > 0 else [[0, 2, 1], [0, 3, 2]]
            s.m.add("T_terrace~v", Q, T, (0.5, 0.5, 0.5, 1))
        green = lambda z, x: float(np.clip(1.0 - (z - botf(x) - WALL_SINK) / 0.9, 0, 1))
        if kind == "kenchi":
            s._kenchi(fp, L, topf, botf, rg, green, face)
        elif kind == "rc":
            s._rc(fp, L, topf, botf, rg, face)
        elif oya:
            s._oya(fp, L, topf, botf, rg, green, face, Ln)
        else:
            s._ishizumi(fp, L, topf, botf, rg, green, face, Ln)
        # 갓·윗단
        cap = w.get("cap")
        if cap == "block" and L >= 1.5:                  # 1.5 m 안 되는 블록담 토막은 정체불명 조각처럼 보임 → 갓만
            s._blocks(Ln, fp, L, topf, rg, face)
        elif cap == "block":
            s._coping(Ln, fp, L, topf, rg, face, narrow=s.paths.get(w.get("path"), {}).get("w", 9) < 2.2)
        else:                                            # 間知石·野面積み 모두 天端 콘크리트(비탈 따라 한 줄; 계단식은 블록담만) — 2026-12-09 사용자 질문·조사
            s._coping(Ln, fp, L, topf, rg, face, narrow=s.paths.get(w.get("path"), {}).get("w", 9) < 2.2)
        if cap == "fence" and w.get("rail"):
            s._rail(w["rail"], Ln, fp, L, topf, rg, face, narrow=s.paths.get(w.get("path"), {}).get("w", 9) < 2.2)
        # 물빼기 구멍(水抜き穴): 염화비닐 관 + 물때 데칼
        nh = min(int(w.get("drain_holes") or 0), int(L / 2.0))          # 2 m 에 하나 이상 촘촘히 박지 않음(줄지어 박힌 조각처럼 보였음)
        for j in range(nh):
            x = L * (j + 0.5) / nh
            zb = botf(x) + WALL_SINK; zt = topf(x)
            if zt - zb < 1.0: continue                                   # 낮은 벽엔 물빼기 관 없음
            zh = min(zb + 0.45, zt - 0.3)
            if zh < zb + 0.3: continue
            A_ = fp(x, zh, -0.05); B_ = fp(x, zh - 0.02, 0.05)
            tube(s.m, "X_pvc~v", A_, B_, 0.045, 10, (0.55, 0.55, 0.53, 1), caps=False)
            tube(s.m, "F_hole~v", fp(x, zh, -0.02), fp(x, zh - 0.004, 0.02), 0.036, 10, (0.2, 0.2, 0.2, 1))
            c = fp(x, (zh + zb) / 2 - 0.05, 0.0); f = face(x)
            s.decals.append(dict(k="stain", at=list(c), up=[f[0], f[1], 0], along=list(Ln.tan(x)) + [0], size=[0.32, 0.4, zh - zb + 0.35]))
        # 벽 밑 이끼 띠 + 풀 포기 + 자갈 (깨끗한 골목은 띠를 듬성듬성, 이끼 골목은 더 높게)
        x = 0.0
        while x < L - 0.2:
            L_ = min(2.2, L - x); xm = x + L_ / 2; f = face(xm)
            if M >= 0.2 or rg.random() < 0.45:
                hb = 0.9 + max(0.0, M - 0.5) * 1.6
                c = fp(xm, botf(xm) + WALL_SINK + 0.25 + (hb - 0.9) * 0.3, 0.02)
                s.decals.append(dict(k="moss_band", at=list(c), up=[f[0], f[1], 0], along=list(Ln.tan(xm)) + [0], size=[L_ + 0.2, 0.5, hb]))
            x += L_
        # 이끼 얼룩(벽면): 이끼 골목일수록 많고 크게. 물이 흐르는 갓 밑·벽 아래쪽 위주
        if M > 0.4:
            x = rg.uniform(0.2, 1.2)
            while x < L - 0.3:
                zb = botf(x) + WALL_SINK; zt = topf(x); H_ = zt - zb
                if H_ > 0.6 and rg.random() < (M - 0.25) * 1.2:
                    wd = rg.uniform(0.9, 1.8) * (0.7 + M * 0.5); ht = min(H_ * rg.uniform(0.35, 0.8), 1.8)
                    if M > 1.05: ht = min(H_ * rg.uniform(0.7, 1.0), 2.4)       # 이끼 투성이 벽: 벽면 거의 다
                    zc = zb + ht / 2 + rg.uniform(0, max(0.0, H_ - ht)) * (0.4 if rg.random() < 0.6 else 1.0)
                    if rg.random() < 0.35: zc = zt - 0.12 - ht / 2     # 갓 밑에서 흘러내린 자국
                    f = face(x); c = fp(x, zc, 0.02)
                    s.decals.append(dict(k="moss_wall", at=list(c), up=[f[0], f[1], 0], along=list(Ln.tan(x)) + [0], size=[wd, 0.5, ht]))
                x += rg.uniform(1.0, 2.4) / (0.5 + M)
        # 담쟁이(蔦): 이끼 많은 골목의 높은 벽 몇 개, 갓 위에서 늘어짐. 판은 벽 기울기(法勾配) 따라 눕힘
        global NO_MOSS
        _nm, NO_MOSS = NO_MOSS, False                    # 담쟁이는 이끼 끔과 상관없이 원래 이끼 정도로(사용자: 이끼만 없앰)
        M = s.moss(w["path"]) if w.get("path") else s.moss_near(Ln.at(L / 2))
        NO_MOSS = _nm
        if M > 0.55 and rg.random() < (M - 0.35) * 1.1:
            x = rg.uniform(0.3, 1.5)
            while x < L - 0.4:
                zb = botf(x) + WALL_SINK; zt = topf(x); H_ = zt - zb
                if H_ > 1.0 and rg.random() < 0.55 + (M - 0.6):
                    wd = rg.uniform(0.9, 2.0); hh = min(H_ - 0.25, rg.uniform(0.7, 2.2) * (0.6 + M * 0.5))
                    if hh > 0.5:
                        f = face(x); q = fp(x, zt + 0.03, 0.04)
                        uvec = np.array([-f[0] * batter, -f[1] * batter, 1.0])        # 아래로 갈수록 벽 앞으로(눕은 벽면 따라)
                        s.weeds.append(dict(at=list(q), k="ivy", s=1.0, n=[f[0], f[1], 0.0], w=float(wd), h=float(hh), u=list(uvec)))
                        if rg.random() < 0.5:                                      # 겹쳐서 두툼하게
                            q2 = fp(x + rg.uniform(-0.4, 0.4), zt + 0.02, 0.06)
                            s.weeds.append(dict(at=list(q2), k="ivy", s=1.0, n=[f[0], f[1], 0.0], w=float(wd * 0.7), h=float(hh * rg.uniform(0.5, 0.8)), u=list(uvec)))
                x += rg.uniform(1.4, 3.5)
        x = rg.uniform(0.1, 0.5)
        while x < L - 0.1:
            f = face(x); q = fp(x, 0, 0.0)[:2] + f * rg.uniform(0.04, 0.16)
            g = s.g(q[0], q[1])
            if abs(g - (botf(x) + WALL_SINK)) < 0.35:
                s.weeds.append(dict(at=[q[0], q[1], g], k=rg.choice(["grass", "grass", "fern", "moss"]), s=rg.uniform(0.6, 1.3)))
            x += rg.uniform(0.25, 1.1)
        xs_ = np.linspace(0, L, max(2, int(L / 0.4) + 1))
        s.cuts.append(dict(kind="wall", pts=[list(Ln.at(x)[:2]) for x in xs_],
                           z0=float(min(bot)) - 0.5, z1=float(max(top)) + 1.6,
                           face=[list(face(x)) for x in xs_], zb=[botf(x) + WALL_SINK for x in xs_], zt=[topf(x) for x in xs_]))

    def _ishizumi(s, fp, L, topf, botf, rg, green, face, Ln):
        """막돌 쌓기(野面積み 풍 布積み): 켜 높이 0.22~0.34, 돌 길이 0.25~0.5, 앞으로 0~3 cm 들쭉날쭉."""
        zb_min = min(botf(x) for x in np.linspace(0, L, 12))
        z = zb_min
        row = 0
        while True:
            zt_max = max(topf(x) for x in np.linspace(0, L, 12))
            if z > zt_max - 0.06: break
            hc = rg.uniform(0.22, 0.34)
            x = rg.uniform(-0.15, 0.0) if row % 2 else rg.uniform(-0.3, -0.12)
            while x < L:
                ls = rg.uniform(0.25, 0.5)
                x0, x1 = max(0.0, x), min(L, x + ls)
                if x1 - x0 < 0.06: x += ls; continue
                xm = (x0 + x1) / 2
                zt = topf(xm); zbb = botf(xm)
                z0_, z1_ = max(z, zbb - 0.02), min(z + hc, zt - 0.13)          # 맨 윗켜는 天端 갓 밑까지(돌이 갓 위로 튀지 않게)
                if z1_ - z0_ > 0.05:
                    out = rg.uniform(0.0, 0.012)
                    c = fp(xm, (z0_ + z1_) / 2, out - 0.06)
                    f = face(xm); t = Ln.tan(xm)
                    ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                    gr = green((z0_ + z1_) / 2, xm)
                    P = fieldstone(c, ax, ((x1 - x0) / 2 + 0.01, 0.08, (z1_ - z0_) / 2 + 0.01), rg, n=int(rg.integers(7, 10)))
                    hull(s.m, "W_ishizumi~v", P, tint(rg, 1.05, 0.07, green=gr * 0.5 + rg.random() * 0.15), s.g)
                x += ls + 0.008
            z += hc + 0.008
            row += 1

    def _oya(s, fp, L, topf, botf, rg, green, face, Ln):
        """大谷石 布積み: 길이 0.9 × 높이 0.3 돌, 켜마다 반 장 엇갈림, 줄눈 1 cm(얕은 모르타르).
        무른 돌이라 모서리가 둥글게 닳음(2.2 cm), 돌마다 색·앞으로 나온 정도가 조금씩 다르고, 아래 켜일수록 검게 젖은 때.
        맨 윗켜는 天端 갓 밑까지 잘라 맞춤(갓이 비탈을 따라감)."""
        hc, lc = 0.30, 0.90
        zb_min = min(botf(x) for x in np.linspace(0, L, 12)); zt_max = max(topf(x) for x in np.linspace(0, L, 12))
        z = zb_min; row = 0
        while z < zt_max - 0.06:
            x = -lc / 2 if row % 2 else 0.0
            while x < L:
                x0, x1 = max(0.0, x), min(L, x + lc)
                xm = (x0 + x1) / 2
                zt = topf(xm) - 0.13; zbb = botf(xm)
                z0_, z1_ = max(z, zbb - 0.02), min(z + hc, zt)
                if x1 - x0 > 0.08 and z1_ - z0_ > 0.05:
                    f = face(xm); t = Ln.tan(xm)
                    ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                    out = rg.uniform(-0.006, 0.01)
                    c = fp(xm, (z0_ + z1_) / 2, out - 0.1)
                    gr = green((z0_ + z1_) / 2, xm)
                    col = tint(rg, 1.0, 0.07, green=gr * 0.7 + rg.random() * 0.2)
                    dk = 0.55 + 0.45 * min(1.0, (z0_ - zb_min) / 0.9)      # 아래 켜 젖은 때
                    col = (col[0] * dk ** 0.5, col[1] * dk ** 0.5, col[2] * dk ** 0.5, 1.0)
                    bbox(s.m, "W_oya~v", c, ax, ((x1 - x0) / 2 - 0.005, 0.1, (z1_ - z0_) / 2 - 0.005), 0.022, col, s.g, rg, 0.003, 0.0)
                    if rg.random() < 0.05:                                  # 닳아 파인 자리(ミソ가 빠진 구멍) — 드물게, 얕고 흐리게
                        q = fp(xm + rg.uniform(-0.3, 0.3) * (x1 - x0), rg.uniform(z0_ + 0.08, max(z0_ + 0.09, z1_ - 0.08)), out + 0.002)
                        bbox(s.m, "F_hole~v", q, ax, (rg.uniform(0.015, 0.035), 0.004, rg.uniform(0.012, 0.025)), 0.006, (0.42, 0.39, 0.33, 1))
                x += lc + 0.01
            z += hc + 0.01; row += 1

    def _rc(s, fp, L, topf, botf, rg, face):
        """철근 콘크리트 옹벽(RC 擁壁, v11 C1 사용자 2026-12-13 "마름모 돌 재질 정신없음"): 거푸집 판(폭 1.8 m) 마다 한 면 + 판 사이 줄눈 1 cm,
        세퍼레이터 구멍(セパ穴) 0.6×0.45 m 격자, 판마다 색 살짝 다름(물때는 데칼)."""
        nP = max(1, int(round(L / 1.8)))
        for p_ in range(nP):
            a, b = L * p_ / nP + 0.005, L * (p_ + 1) / nP - 0.005
            col = tint(rg, 0.64, 0.03)
            xs = np.linspace(a, b, max(2, int((b - a) / 0.3) + 1))
            for k in range(len(xs) - 1):
                x0, x1 = xs[k], xs[k + 1]
                Q = np.array([fp(x0, botf(x0)), fp(x1, botf(x1)), fp(x1, topf(x1)), fp(x0, topf(x0))])
                n_ = np.cross(Q[1] - Q[0], Q[2] - Q[0])
                T = [[0, 1, 2], [0, 2, 3]] if np.dot(n_[:2], face((x0 + x1) / 2)) > 0 else [[0, 2, 1], [0, 3, 2]]
                C = np.array([col, col, tint(rg, 0.68, 0.02), tint(rg, 0.68, 0.02)])
                s.m.add("W_kiso~v", Q, T, C)
            for x in np.arange(a + 0.3, b - 0.15, 0.6):                  # セパ穴
                zb = botf(x) + WALL_SINK; zt = topf(x)
                for z in np.arange(zb + 0.3, zt - 0.15, 0.45):
                    tube(s.m, "F_hole~v", fp(x, z, -0.01), fp(x, z, 0.004), 0.012, 6, (0.35, 0.35, 0.34, 1))

    def _kenchi(s, fp, L, topf, botf, rg, green, face):
        """間知石 谷積: 마름모(45°) 돌 한 변 0.33, 앞면은 평평(가운데를 볼록하게 하면 낮은 해에 피라미드처럼 보임), 줄눈 깊이 12 cm."""
        a = 0.33; d = a * math.sqrt(2)
        zb_min = min(botf(x) for x in np.linspace(0, L, 12)); zt_max = max(topf(x) for x in np.linspace(0, L, 12))
        r = 0
        z = zb_min
        while z < zt_max + d / 2:
            x = (d / 2 if r % 2 else 0.0)
            while x < L + d / 2:
                xm = min(max(x, 0.0), L)
                zt = topf(xm) - 0.12; zbb = botf(xm)
                if zbb - d / 2 < z < zt:
                    # 마름모를 벽 안 범위로 잘라 4~6각 점 모음
                    pts2 = []
                    for (du, dz) in ((0, d / 2), (d / 2, 0), (0, -d / 2), (-d / 2, 0)):
                        pts2.append((x + du * 0.94, z + dz * 0.94))
                    pts2 = [(min(max(u, 0.0), L), min(max(v, zbb), zt)) for (u, v) in pts2]
                    P = []
                    for (u, v) in pts2:
                        for o in (-0.12, 0.0):
                            P.append(fp(u, v, o + (0.012 if o == 0 else 0)))
                    P = np.asarray(P)
                    if np.ptp(P[:, 2]) > 0.04 and np.ptp(P[:, :2], axis=0).max() > 0.04:
                        gr = green(z, xm)
                        hull(s.m, "W_kenchi~v", P, tint(rg, 1.0, 0.05, green=gr * 0.8), s.g)
                x += d
            z += d / 2
            r += 1

    def _coping(s, Ln, fp, L, topf, rg, face, narrow=False):
        """天端 콘크리트 갓(폭 0.3, 두께 0.12, 1.5 m 마다 줄눈). 좁은 골목(2.2 m 안) 옆 벽은 폭 0.2·벽 선 쪽으로(길을 덜 먹게, 사용자 2026-12-10 L26)."""
        off, hy = (-0.08, 0.1) if narrow else (-0.13, 0.17)
        x = 0.0
        while x < L - 0.05:
            L_ = min(1.5, L - x); xm = x + L_ / 2; f = face(xm)
            pa = fp(x, topf(x) - 0.04, off); pb = fp(x + L_, topf(x + L_) - 0.04, off)   # 비탈 따라 기운 갓(층층이 끊지 않음)
            t3 = pb - pa; Lt = float(np.linalg.norm(t3))
            if Lt < 1e-3: x += L_; continue
            t3 = t3 / Lt
            side = np.array([-f[0], -f[1], 0.0]); side -= t3 * (side @ t3); side /= max(np.linalg.norm(side), 1e-9)
            up = np.cross(t3, side); up = up if up[2] > 0 else -up
            c = (pa + pb) / 2
            bbox(s.m, "W_kiso~v", c, np.stack([t3, side, up], 1), (Lt / 2 - 0.004, hy, 0.07), 0.012, tint(rg, 1.0, 0.03), None)
            x += L_

    def _blocks(s, Ln, fp, L, topf, rg, face):
        """コンクリートブロック 2 켜(390×190×150, 줄눈 1 cm) + 笠木."""
        for crs in range(2):
            x = -0.2 if crs % 2 else 0.0
            while x < L - 0.02:
                x0, x1 = max(0.0, x), min(L, x + 0.39)
                if x1 - x0 > 0.05:
                    xm = (x0 + x1) / 2; f = face(xm); t = Ln.tan(xm)
                    zt = topf(xm)
                    c = fp(xm, zt + 0.1 + crs * 0.2, -0.18)
                    ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                    bbox(s.m, "W_block_wall~v", c, ax, ((x1 - x0) / 2 - 0.005, 0.075, 0.095), 0.008, tint(rg, 1.0, 0.035, green=0.3 if crs == 0 else 0), s.g)
                x += 0.40
        x = 0.0
        while x < L - 0.02:
            L_ = min(0.6, L - x); xm = x + L_ / 2; f = face(xm); t = Ln.tan(xm)
            c = fp(xm, topf(xm) + 0.42, -0.18)
            ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
            bbox(s.m, "W_block_wall~v", c, ax, (L_ / 2 - 0.003, 0.095, 0.025), 0.01, tint(rg, 1.08, 0.02), None)
            x += L_
        # 바닥에서 블록담 밑(갓 위)은 흙 → 풀
        for x in np.arange(0.3, L, 0.9):
            q = fp(x, topf(x), -0.35)
            if rg.random() < 0.5: s.weeds.append(dict(at=list(q), k="grass", s=rg.uniform(0.5, 1.0)))

    def _rail(s, typ, Ln, fp, L, topf, rg, face, narrow=False):
        if typ == "ishi_saku":
            gap = 1.2; nposts = max(2, int(round(L / gap)) + 1)
            xs = np.linspace(0.12, L - 0.12, nposts)
            for x in xs:
                f = face(x); t = Ln.tan(x)
                base = fp(x, topf(x), -0.11)
                ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                P = bevel_pts(base + np.array([0, 0, 0.35]), ax, (0.085, 0.085, 0.65), 0.012)
                P[P[:, 2] > base[2] + 0.9] += np.array([0, 0, 0])
                top_pt = base + np.array([0, 0, 1.06])
                hull(s.m, "X_ishi_saku~v", np.vstack([P, [top_pt]]), tint(rg, 1.0, 0.05, green=0.3), s.g)
            for zz in (0.4, 0.78):
                for a, b in zip(xs, xs[1:]):
                    A_ = fp(a, topf(a), -0.11) + np.array([0, 0, zz]); B_ = fp(b, topf(b), -0.11) + np.array([0, 0, zz])
                    t3 = B_ - A_; Lb = np.linalg.norm(t3); t3 /= Lb
                    f = face((a + b) / 2); side = np.array([-f[0], -f[1], 0.0]); up = np.cross(t3, side)
                    if up[2] < 0: up = -up
                    bbox(s.m, "X_ishi_saku~v", (A_ + B_) / 2, np.stack([t3, side, up], 1), (Lb / 2 - 0.08, 0.045, 0.05), 0.01, tint(rg, 1.0, 0.04, green=0.2))
        else:      # 鋼管 손잡이·파이프 난간
            h = 0.85 if typ == "handrail" else 1.1
            gap = 1.5 if typ == "handrail" else 2.0
            xs = np.linspace(0.1, L - 0.1, max(2, int(round(L / gap)) + 1))
            col = (0.5, 0.52, 0.5, 1) if typ != "pipe_green" else (0.5, 0.5, 0.5, 1)
            mat = "X_%s~v" % typ
            def _base(x):     # 난간 밑동 = 벽 갓과 높은 쪽 걷는 면 중 높은 것(벽 갓이 길보다 낮으면 난간 선이 땅 선과 어긋나 보였음, 사용자 2026-12-10)
                q = fp(x, topf(x), -0.45); zh = s.g(q[0], q[1]) + 0.06
                return fp(x, min(max(topf(x), zh), topf(x) + 0.6), -0.05)   # 갓 바깥 끝 쪽(15 cm 안쪽이면 길을 침범해 보였음, 사용자 2026-12-10 L26)
            if narrow and typ != "handrail":
                # 좁은 골목(2.2 m 안): 横付け — 기둥을 벽 앞면(낮은 쪽)에 받침쇠로 붙여 길 위에는 난간 선만(사용자 2026-12-10 L26 "인도 침범 안 하게")
                tops = [fp(x, topf(x), 0.07) for x in xs]
                for x, p in zip(xs, tops):
                    tube(s.m, mat, p - np.array([0, 0, 0.32]), p + np.array([0, 0, h]), 0.024, 8, col)
                    for zb_ in (-0.25, -0.08):                                                   # 벽에 박은 받침쇠 둘
                        tube(s.m, mat, fp(x, topf(x) + zb_, -0.02), p + np.array([0, 0, zb_]), 0.012, 6, col)
            else:
                tops = [_base(x) for x in xs]
            for p in ([] if (narrow and typ != "handrail") else tops):
                tube(s.m, mat, p - np.array([0, 0, 0.15]), p + np.array([0, 0, h]), 0.024, 8, col)
                bbox(s.m, mat, p + np.array([0, 0, 0.004]), np.eye(3), (0.06, 0.06, 0.006), 0.003, col)       # 받침판
            for zz in ([h] if typ == "handrail" else [h, h * 0.5]):
                for a, b in zip(tops, tops[1:]):
                    tube(s.m, mat, a + np.array([0, 0, zz]), b + np.array([0, 0, zz]), 0.024, 8, col)

    # ---------------------------------------------------------- 현관 접근(approaches): 계단·층계참·土間コン·포치
    def approaches(s, claimed):
        n = 0
        for i, ap in enumerate(s.W.get("approaches", [])):
            a0 = ap.get("a")
            if not a0 or i in claimed or not in_poly(a0[:2], s.poly): continue
            claimed.add(i)
            rg = s.rng("ap", i)
            pts = []
            for sg in ap.get("segs") or [dict(kind="stairs", a=ap["a"], b=ap["b"], w=ap["w"], steps=ap["steps"])]:
                A = np.asarray(sg["a"], float); B = np.asarray(sg["b"], float); w = sg["w"]
                d = B[:2] - A[:2]; L = float(np.linalg.norm(d))
                if L < 1e-3: continue
                ax = frame(d)
                pts += [list(A[:2]), list(B[:2])]
                if sg["kind"] == "stairs" and sg["steps"] > 0:
                    k = sg["steps"]
                    for j in range(k):
                        p0 = A + (B - A) * (j / k); p1 = A + (B - A) * ((j + 1) / k)
                        top = A[2] + (B[2] - A[2]) * ((j + 1) / k) if B[2] > A[2] else A[2] + (B[2] - A[2]) * (j / k)
                        gz = min(s.g(*p0[:2]), s.g(*p1[:2]), min(A[2], B[2])) - SINK
                        lo_end = p0 if B[2] > A[2] else p1                     # 앞(낮은 쪽) 끝에 2 cm 코(段鼻)
                        c = (p0 + p1) / 2
                        c[:2] += (c[:2] - lo_end[:2]) / max(np.linalg.norm(c[:2] - lo_end[:2]), 1e-6) * 0.0
                        half_run = L / k / 2 + 0.015
                        bbox(s.m, "W_steps~v", np.array([c[0], c[1], (top + gz) / 2]), ax, (half_run, w / 2, (top - gz) / 2), 0.012,
                             tint(rg, 1.0, 0.025), s.g)
                    if ap.get("handrail"):
                        nn = np.array([-d[1], d[0]]) / L * (w / 2 + 0.06)
                        for sd in (1,):
                            P0 = np.array([A[0] + nn[0], A[1] + nn[1], A[2]]); P1 = np.array([B[0] + nn[0], B[1] + nn[1], B[2]])
                            for q in (P0, P1, (P0 + P1) / 2):
                                tube(s.m, "X_handrail~v", q - np.array([0, 0, 0.1]), q + np.array([0, 0, 0.85]), 0.022, 8, (0.5, 0.5, 0.5, 1))
                            tube(s.m, "X_handrail~v", P0 + np.array([0, 0, 0.85]), P1 + np.array([0, 0, 0.85]), 0.024, 8, (0.5, 0.5, 0.5, 1))
                elif sg["kind"] == "walk" and _door_drop(s, ap, B) > 0.25:
                    # 현관 문(make_houses: 문턱 = 1층 바닥)이 진입로보다 낮음 → 판 대신 문 쪽으로 내려가는 계단 + 문 앞 층계참
                    # (P012: 길 2.0 → 문 1.05 인데 2.0 판이 덩어리로 떠 있었음, 사용자 2026-12-10 "아래로 내려가는 계단으로")
                    zd = B[2] - _door_drop(s, ap, B); land = min(0.7, L * 0.35)
                    k = max(2, int(math.ceil((A[2] - zd) / 0.19))); run_L = L - land
                    for j in range(k):
                        p0 = A + (B - A) * (run_L / L * j / k); p1 = A + (B - A) * (run_L / L * (j + 1) / k)
                        top = A[2] - (A[2] - zd) * (j / k)
                        if j == 0: p0 = A - (B - A) / L * 0.05
                        gz = min(s.g(*p0[:2]), s.g(*p1[:2]), zd) - SINK
                        c = (p0 + p1) / 2
                        bbox(s.m, "W_steps~v", np.array([c[0], c[1], (top + gz) / 2]), ax, (float(np.linalg.norm(p1[:2] - p0[:2])) / 2 + 0.015, w / 2, (top - gz) / 2), 0.012,
                             tint(rg, 1.0, 0.025), s.g)
                    c = B - (B - A) / L * (land / 2); gz = min(s.g(*c[:2]), zd) - SINK
                    bbox(s.m, "W_doma~v", np.array([c[0], c[1], (zd + 0.02 + gz) / 2]), ax, (land / 2 + 0.02, w / 2, (zd + 0.02 - gz) / 2), 0.012, tint(rg, 1.0, 0.03), s.g)
                    nn = np.array([-d[1], d[0]]) / L * (w / 2 + 0.06)                 # 손잡이 한쪽
                    P0 = np.array([A[0] + nn[0], A[1] + nn[1], A[2]]); P1 = np.array([B[0] + nn[0], B[1] + nn[1], zd]) - np.r_[(B[:2] - A[:2]) / L * land, 0]
                    for q in (P0, P1):
                        tube(s.m, "X_handrail~v", q - np.array([0, 0, 0.1]), q + np.array([0, 0, 0.85]), 0.022, 8, (0.5, 0.5, 0.5, 1))
                    tube(s.m, "X_handrail~v", P0 + np.array([0, 0, 0.85]), P1 + np.array([0, 0, 0.85]), 0.024, 8, (0.5, 0.5, 0.5, 1))
                elif sg["kind"] in ("landing", "walk"):
                    z = max(A[2], B[2])
                    gz = min(s.g(*A[:2]), s.g(*B[:2]), z) - SINK
                    c = (A + B) / 2
                    bbox(s.m, "W_doma~v", np.array([c[0], c[1], (z + 0.02 + gz) / 2]), ax, (L / 2 + 0.02, w / 2, (z + 0.02 - gz) / 2), 0.012, tint(rg, 1.0, 0.03), s.g)
            po = ap.get("porch")
            if po:
                c = np.asarray(po["c"], float); dv = np.asarray(po["dir"], float)
                gz = min(s.g(*c), po["z"]) - 0.3
                bbox(s.m, "W_porch~v", np.array([c[0], c[1], (po["z"] + gz) / 2]), frame(dv), (po["d"] / 2, po["w"] / 2, (po["z"] - gz) / 2), 0.015, tint(rg, 1.0, 0.03), s.g)
                pts.append(list(c))
            if pts:
                s.cuts.append(dict(kind="wall", pts=pts, z0=min(p_[2] for p_ in [ap["a"]]) - 1.0, z1=ap["door"][2] + 1.2 if ap.get("door") else 30, r=0.6))
            n += 1
        return n

    # ---------------------------------------------------------- 골목에 붙은 작은 길(비공식 흙계단·지붕 지름길 쇠 발판)
    MINOR = ("R_dirt_steps", "R_steel_ladder")

    def minor(s):
        """SM_Paths 블록아웃의 흙계단(R_dirt_steps)·쇠 발판(R_steel_ladder) 덩어리 중 구역 안 것을 마감으로 바꿔 끼움.
        흙계단 = 단마다 다진 흙 + 통나무 앞막이(丸太土留め) + 양끝 말뚝, 쇠 발판 = 녹슨 철골 계단(옆판 2장 + 줄무늬 디딤판 + 손잡이 하나).
        블록아웃은 덩어리째 지움(s.minor_keys → cut_blockout)."""
        p = os.path.join(DATA, "mesh", "SM_Paths.glb")
        s.minor_keys = {}
        if not os.path.exists(p): return 0
        got = []

        def grab(V, T, mname):
            if mname in Zone.MINOR:
                C = V[T].mean(1)
                keep = np.array([in_poly(c[:2], s.poly) for c in C])        # 구역 안 삼각형만(길게 이어진 덩어리는 구역 경계에서 끊음)
                if mname == "R_steel_ladder":                                  # 쇠 발판은 기울어진 판만(평평한 지붕 데크는 그대로)
                    nn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
                    nz = np.abs(nn[:, 2]) / np.maximum(np.linalg.norm(nn, axis=1), 1e-9)
                    keep &= (nz > 0.2) & (nz < 0.97)
                if keep.any(): got.append((mname, V, T[keep]))
            return np.zeros(len(T), bool)
        kit.cut_glb(p, grab, tri=True, dry=True)
        n = 0
        for mname, V, T in got:
            # 덩어리 나누기: 평면에서 같은 자리(2 cm) 정점끼리 묶고 삼각형으로 이음(단 상자끼리 맞닿은 모서리로 한 계단이 됨)
            key = np.round(V[:, :2] * 50).astype(np.int64)
            _, vid = np.unique(key, axis=0, return_inverse=True); vid = vid.ravel()
            par = list(range(vid.max() + 1))

            def f(i):
                while par[i] != i: par[i] = par[par[i]]; i = par[i]
                return i
            for t in T:
                a, b, c = f(vid[t[0]]), f(vid[t[1]]), f(vid[t[2]])
                par[b] = a; par[f(c)] = a
            lab = np.array([f(vid[t[0]]) for t in T])
            for L_ in np.unique(lab):
                TT = T[lab == L_]; C = V[TT].mean(1)
                s.minor_keys.setdefault(mname, []).append(C)
                cm = C.mean(0)
                if any(c_["kind"] == "lane" and "line" in c_ and c_["pid"] in s.stairs and (lambda pr: abs(pr[1]) < c_["hw"] + 0.3 and -0.3 <= pr[0] <= c_["line"].L + 0.3)(c_["line"].project(cm[:2]))
                       for c_ in s.cuts):
                    continue                                   # 이미 마감한 계단·길 위의 블록아웃 흙계단(裏参道 등): 지우기만, 겹쳐 만들지 않음
                n += s._steel(V, TT, n) if mname == "R_steel_ladder" else s._dirt_steps(V, TT, n)
        return n

    def _axis(s, Q):
        c = Q[:, :2].mean(0); X = Q[:, :2] - c
        w, v = np.linalg.eigh(X.T @ X); t = v[:, -1]
        return c, t / np.linalg.norm(t)

    def _dirt_steps(s, V, TT, k):
        rg = s.rng("dirt", k)
        A, B, C = V[TT[:, 0]], V[TT[:, 1]], V[TT[:, 2]]
        nz = np.cross(B - A, C - A); nz = nz / np.maximum(np.linalg.norm(nz, axis=1, keepdims=True), 1e-9)
        top = nz[:, 2] > 0.9
        Q = V[TT].reshape(-1, 3)
        c0, t = s._axis(Q)
        n_ = np.array([-t[1], t[0]])
        levels = {}
        for tri in np.where(top)[0]:
            P3 = V[TT[tri]]; z = round(float(P3[:, 2].mean()), 2)
            levels.setdefault(z, []).append(P3)
        steps = []
        for z, L in levels.items():
            P = np.concatenate(L); u = (P[:, :2] - c0) @ t; v = (P[:, :2] - c0) @ n_
            steps.append((z - 0.02, u.min(), u.max(), v.min(), v.max()))
        if len(steps) < 1: return 0
        steps.sort()
        up = 1.0 if (np.mean([st[1] + st[2] for st in steps[-1:]]) > np.mean([st[1] + st[2] for st in steps[:1]])) else -1.0
        for j, (z, u0, u1, v0, v1) in enumerate(steps):
            w = v1 - v0; vc = (v0 + v1) / 2; um = (u0 + u1) / 2
            ctr = c0 + t * um + n_ * vc
            gz = min(s.g(*ctr), z) - 0.3
            ax = frame(t)
            # 다진 흙 단(가장자리가 살짝 무너진 느낌: 윗면 흔들림)
            bbox(s.m, "T_ground~v", np.array([ctr[0], ctr[1], (z + gz) / 2]), ax, ((u1 - u0) / 2 + 0.02, w / 2 - 0.02, (z - gz) / 2),
                 0.03, tint(rg, 0.62, 0.05), s.g, rng=rg, jit=0.01, top_jit=0.015)
            # 통나무 앞막이: 낮은 쪽 끝(코), 반쯤 묻힘
            ue = (u0 if up > 0 else u1)
            q = c0 + t * ue
            r = rg.uniform(0.055, 0.07)
            zl = z - r * 0.35
            a = q + n_ * (v0 - 0.05); b = q + n_ * (v1 + 0.05)
            tube(s.m, "X_wood_rail~v", [a[0], a[1], zl], [b[0], b[1], zl], r, 8, tint(rg, 0.42, 0.05))
            for vv in (v0 - 0.02, v1 + 0.02):                    # 말뚝(杭) 둘
                pp = q + n_ * vv - t * up * 0.07
                tube(s.m, "X_wood_rail~v", [pp[0], pp[1], zl - 0.35], [pp[0], pp[1], zl + r + 0.04], 0.03, 6, tint(rg, 0.38, 0.05))
            if rg.random() < 0.6:
                s.weeds.append(dict(k="tuft", at=[*(q + n_ * (v1 + 0.08)), z], s=rg.uniform(0.6, 1.0)))
        return 1

    def _steel(s, V, TT, k):
        """경사진 쇠 발판 블록아웃(지붕 지름길 입구 등) → 철골 계단."""
        rg = s.rng("steel", k)
        Q = V[TT].reshape(-1, 3)
        c0, t = s._axis(Q); n_ = np.array([-t[1], t[0]])
        u = (Q[:, :2] - c0) @ t; v = (Q[:, :2] - c0) @ n_
        lo_end = Q[u < u.min() + 0.15, 2].max(); hi_end = Q[u > u.max() - 0.15, 2].max()
        if lo_end > hi_end: t, n_ = -t, -n_; u, v = -u, -v; lo_end, hi_end = hi_end, lo_end
        u0, u1 = u.min(), u.max(); v0, v1 = v.min(), v.max()
        q_hi = c0 + t * (u1 + 0.3)                                 # 올라선 곳이 집 지붕(roofwalk)이면 그 윗면까지
        for b in s.W.get("buildings", []):
            if b.get("top") and in_poly(q_hi, b["poly"]) and abs(b["top"] - hi_end) < 1.0: hi_end = max(hi_end, float(b["top"]))
        H = hi_end - lo_end; kst = max(2, int(math.ceil(H / 0.2)))
        rust = (0.30, 0.22, 0.17, 1); dark = (0.20, 0.20, 0.21, 1)
        P0 = c0 + t * u0; P1 = c0 + t * u1
        for vv in (v0 + 0.03, v1 - 0.03):                          # 옆판(ささら): 기울어진 납작 상자
            a = np.r_[P0 + n_ * vv, lo_end - 0.12]; b = np.r_[P1 + n_ * vv, hi_end - 0.02]
            d = b - a; L = np.linalg.norm(d); f = d / L
            side = np.r_[n_, 0.0]; upv = np.cross(side, f); upv /= np.linalg.norm(upv)
            for z_ in (0.0,):
                corners = []
                for su in (-1, 1):
                    for sv in (-1, 1):
                        for sw in (-1, 1):
                            m_ = (a + b) / 2 + f * su * L / 2 + upv * sv * 0.09 + side * sw * 0.012
                            corners.append(m_)
                hull(s.m, "X_handrail~v", np.array(corners), rust, None)
        for j in range(kst):                                       # 디딤판(縞鋼板): 단마다
            fr = (j + 1) / (kst + 0.0)
            z = lo_end + H * (j + 1) / kst
            uc = u0 + (u1 - u0) * (j + 0.5) / kst
            ctr = c0 + t * uc
            bbox(s.m, "X_handrail~v", np.array([ctr[0], ctr[1], z - 0.015]), frame(t), ((u1 - u0) / kst / 2 + 0.03, (v1 - v0) / 2 - 0.02, 0.012),
                 0.003, dark)
        hr = c0 + n_ * (v1 + 0.02)                                 # 손잡이 하나(높은 쪽 끝까지)
        a = np.r_[hr + t * u0, lo_end + 0.85]; b = np.r_[hr + t * u1, hi_end + 0.85]
        tube(s.m, "X_handrail~v", a, b, 0.02, 8, rust)
        for q in (a, b):
            tube(s.m, "X_handrail~v", q - np.array([0, 0, 0.95]), q, 0.018, 8, rust)
        return 1

    # ---------------------------------------------------------- 신사 마당(下の段) 가장자리
    def yard(s):
        """玉砂利 마당(SM_Shrine S_gravel 판) 가장자리에 화강석 見切り 띠 + 바깥쪽 흙때·이끼·풀. 참도·쪽문 길이 지나는 곳은 비움."""
        sys.path.insert(0, os.path.join(ROOT, "tools/plan10"))
        import shrine
        rg = s.rng("yard")
        n = 0
        for name, x0, x1, y0, y1, h in shrine.TERR:
            gx0, gx1, gy0, gy1 = x0 + 1.5, x1 - 1.5, y0 + 0.8, y1 - 0.6
            ring = [(gx0, gy0), (gx1, gy0), (gx1, gy1), (gx0, gy1), (gx0, gy0)]
            for (ax_, ay_), (bx_, by_) in zip(ring, ring[1:]):
                Ln = Line([(ax_, ay_, h), (bx_, by_, h)])
                top = lambda x: h + 0.03
                x = 0.0
                while x < Ln.L - 0.05:
                    L_ = min(0.6, Ln.L - x); q = Ln.at(x + L_ / 2)
                    if not in_poly(q[:2], s.poly): x += L_; continue
                    busy = False
                    for pid in ("SK", "UK"):
                        P = s.paths.get(pid)
                        if P is None: continue
                        PL = Line(P["pts"]); sx, off = PL.project(q[:2])
                        if abs(off) < P["w"] / 2 + 0.25 and 0 <= sx <= PL.L: busy = True
                    if not busy:
                        s._kerb_line(Ln, x, x + L_, 0.0, top, rg, h=0.02, wid=0.12)
                        o = Ln.uv(x + L_ / 2, -0.25, h)                       # 바깥(ring 이 시계 반대 → 오른쪽이 바깥)
                        t = Ln.tan(x + L_ / 2)
                        if rg.random() < 0.5:
                            s.decals.append(dict(k="dirt_edge", at=[o[0], o[1], s.g(o[0], o[1])], up=[0, 0, 1], along=[t[0], t[1], 0], size=[0.9, 0.6, 0.5]))
                        if rg.random() < 0.55:
                            s.weeds.append(dict(at=[o[0], o[1], s.g(o[0], o[1])], k=rg.choice(["grass", "grass", "moss"]), s=rg.uniform(0.6, 1.1)))
                        n += 1
                    x += L_
        return n

    # ---------------------------------------------------------- 자갈(벽 밑·연석 밖)
    def pebbles(s):
        rg = s.rng("pebbles")
        k = 0
        for wd in list(s.weeds):
            if wd["k"] == "moss": continue
            for _ in range(rg.integers(1, 4)):
                q = np.asarray(wd["at"][:2]) + rg.normal(0, 0.12, 2)
                z = s.g(q[0], q[1]) if abs(s.g(q[0], q[1]) - wd["at"][2]) < 0.2 else wd["at"][2]
                r = rg.uniform(0.012, 0.032)
                hull(s.m, "F_pebble~v", kit.pebble((q[0], q[1], z + r * 0.1), r, rg), tint(rg, 1.15, 0.12), None)
                k += 1
        return k

    # ---------------------------------------------------------- 블록아웃 자르기
    def cut_blockout(s):
        mesh_dir = os.path.join(DATA, "mesh")
        lanes = [c for c in s.cuts if c["kind"] == "lane"]
        walls = [c for c in s.cuts if c["kind"] == "wall"]

        def seg_d(Q, A, B):
            ab = B - A; t = np.clip(((Q - A) @ ab) / max(ab @ ab, 1e-12), 0, 1)
            return np.hypot(*(Q - (A + t[:, None] * ab)).T)

        def in_lane(D, extra, zband):
            hit = np.zeros(len(D), bool)
            for c in lanes:
                Ln = c["line"]
                d = np.full(len(D), 1e9); sx = np.zeros(len(D))
                for k in range(len(Ln.P) - 1):
                    A, B = Ln.P[k, :2], Ln.P[k + 1, :2]; ab = B - A; L2 = ab @ ab
                    t = np.clip(((D[:, :2] - A) @ ab) / max(L2, 1e-12), 0, 1)
                    dd = np.hypot(*(D[:, :2] - (A + t[:, None] * ab)).T)
                    better = dd < d; d = np.where(better, dd, d); sx = np.where(better, Ln.S[k] + t * np.sqrt(L2), sx)
                zc = np.array([Ln.at(v)[2] for v in sx]) if len(D) < 4000 else np.interp(sx, Ln.S, Ln.P[:, 2])
                ok = (d < c["hw"] + extra) & (sx >= c["s0"] - 0.05) & (sx <= c["s1"] + 0.05) & (D[:, 2] > zc - zband[0]) & (D[:, 2] < zc + zband[1])
                hit |= ok
            return hit

        def in_wall(D):
            hit = np.zeros(len(D), bool)
            for c in walls:
                P = np.asarray(c["pts"], float)
                d = np.full(len(D), 1e9)
                for k in range(len(P) - 1): d = np.minimum(d, seg_d(D[:, :2], P[k], P[k + 1]))
                hit |= (d < c.get("r", 0.75)) & (D[:, 2] > c["z0"]) & (D[:, 2] < c["z1"])
            return hit

        box = np.asarray(s.poly)
        bx0, by0 = box.min(0) - 1; bx1, by1 = box.max(0) + 1

        def near(D): return (D[:, 0] > bx0) & (D[:, 0] < bx1) & (D[:, 1] > by0) & (D[:, 1] < by1)

        def drop_paths(D, mname=""):
            m = near(D); out = np.zeros(len(D), bool)
            if mname in Zone.MINOR and getattr(s, "minor_keys", {}).get(mname):
                from scipy.spatial import cKDTree
                d, _ = cKDTree(np.concatenate(s.minor_keys[mname])).query(D, distance_upper_bound=0.002)
                return np.isfinite(d)
            if m.any(): out[m] = in_lane(D[m], 0.45, (0.6, 2.2))
            return out

        def drop_walls(D, mname=""):
            m = near(D); out = np.zeros(len(D), bool)
            if not m.any(): return out
            if mname.startswith("X_"):                 # 난간은 구역 안이면 전부 지우고 마감 쪽에서 다시(벽·계단 따라)
                out[m] = np.array([in_poly(p[:2], s.poly) for p in D[m]])
            else:
                out[m] = in_lane(D[m], 0.10, (0.6, 0.35)) | in_wall(D[m])
                if mname in ("W_kenchi", "W_ishizumi", "W_rc", "W_block_wall", "W_steps", "W_stain", "W_weep") and getattr(s, "_stair_polys", None):   # 계단 자리에 들어온 블록아웃 옹벽(_clip_stairs 와 같은 자리). 문기둥·우편함 같은 작은 것은 반쯤 잘리면 쐐기가 됨 → 빼고
                    from shapely.geometry import Point as _Pt
                    idx = np.where(m & ~out)[0]
                    for sp in s._stair_polys:
                        x0_, y0_, x1_, y1_ = sp.bounds
                        for i_ in idx[(D[idx, 0] > x0_) & (D[idx, 0] < x1_) & (D[idx, 1] > y0_) & (D[idx, 1] < y1_)]:
                            if sp.contains(_Pt(D[i_, 0], D[i_, 1])): out[i_] = True
            return out

        def press(D):
            """땅 격자 정점을 길·계단 마감 밑으로(길 폭 + 0.15 안): 윗면 − 6 cm(계단은 아랫단 윗면 기준)."""
            z = np.full(len(D), np.nan)
            m = near(D)
            for c in lanes:
                Ln = c["line"]; f = s.ztop.get(c["pid"])
                for i in np.where(m)[0]:
                    sx, off = Ln.project(D[i, :2])
                    if abs(off) > c["hw"] + 0.8 or not (c["s0"] - 0.3 <= sx <= c["s1"] + 0.05): continue
                    lim = (f(sx) if f else Ln.at(sx)[2]) - 0.06
                    if c["pid"] in s.stairs: lim -= s.stairs[c["pid"]]["rise"]
                    if abs(off) > c["hw"] + 0.15:
                        # 길 가장자리 0.65 m 어깨: 길보다 조금(0.45 m 안) 높은 땅 혹은 길 쪽으로 기운 비탈로 눌러 길을 덮지 않게(H083 앞, 사용자 2026-12-10)
                        if c["pid"] in s.stairs or not (lim < D[i, 2] < lim + 0.45): continue
                        lim += (abs(off) - c["hw"] - 0.15) * 0.7
                    z[i] = lim if np.isnan(z[i]) else min(z[i], lim)
            # 집 밑동: 구역 안 집 바닥 윤곽 0.8 m 안 땅이 집 바닥(z0)보다 높으면 z0 − 4 cm 로(집 밑에 땅 이빨이 서지 않게)
            from matplotlib.path import Path as _MP
            for b_ in s.W["buildings"]:
                if b_.get("z0") is None or not b_.get("poly"): continue
                Pb = np.asarray(b_["poly"], float)
                if not any(in_poly(p_, s.poly) for p_ in Pb) and not in_poly(tuple(Pb.mean(0)), s.poly): continue
                mp = _MP(Pb)
                idx = np.where(m)[0]
                if not len(idx): continue
                inside = mp.contains_points(D[idx, :2], radius=0.0)
                near_ = np.zeros(len(idx), bool)
                for a_, c_ in zip(Pb, np.roll(Pb, -1, 0)):
                    ab = c_ - a_; t_ = np.clip(((D[idx, :2] - a_) @ ab) / max(ab @ ab, 1e-9), 0, 1)
                    near_ |= np.hypot(*(D[idx, :2] - (a_ + t_[:, None] * ab)).T) < 0.8
                lane_near = np.zeros(len(idx), bool)                 # 길 쪽만(집 뒤 산에 묻힌 쪽은 그대로)
                for c in lanes:
                    Q = c["line"].P[:, :2]
                    for k in range(len(Q) - 1):
                        ab = Q[k + 1] - Q[k]; t_ = np.clip(((D[idx, :2] - Q[k]) @ ab) / max(ab @ ab, 1e-9), 0, 1)
                        lane_near |= np.hypot(*(D[idx, :2] - (Q[k] + t_[:, None] * ab)).T) < c["hw"] + 1.6
                sel = idx[(inside | near_) & lane_near & np.array([in_poly(tuple(q), s.poly) for q in D[idx, :2]])]
                lim = float(b_["z0"]) - 0.04
                for i in sel:      # 1 m 넘게 높은 땅 = 집이 묻힌 쪽(흙막이 몫) → 안 누름(T11 뒤 4 m 도랑이 SD_cellar 굴을 막던 것)
                    if lim < D[i, 2] <= lim + 1.0: z[i] = lim if np.isnan(z[i]) else min(z[i], lim)
            # 옹벽 앞 비탈 조각: 벽 선 앞(낮은 쪽) 0.9 m 안 땅 정점이 벽 밑보다 높으면 벽 밑으로(다시 쌓은 벽 앞에 땅 뾰족이가 서지 않게)
            for c in s.cuts:
                if c["kind"] != "wall" or "face" not in c: continue
                Pw = np.asarray(c["pts"], float); F = np.asarray(c["face"], float); ZB = np.asarray(c["zb"], float)
                for i in np.where(m)[0]:
                    d = np.hypot(*(Pw - D[i, :2]).T); k = int(np.argmin(d))
                    if d[k] > 0.9: continue
                    if np.dot(D[i, :2] - Pw[k], F[k]) < 0.02: continue          # 벽 뒤(높은 쪽)는 그대로
                    lim = ZB[k] - 0.04
                    if D[i, 2] > lim: z[i] = lim if np.isnan(z[i]) else min(z[i], lim)
            return z

        st = {}
        p = os.path.join(mesh_dir, "SM_Terrain.glb")
        done = []
        if os.path.exists(p): st["SM_Terrain(눌림)"] = kit.clamp_glb(p, press)
        def drop_shrine(D, mname=""):                     # 신사 참도 판(S_pave)은 구역 안이면 지움(마감 敷石로 바뀜)
            if not s.spec.get("yard") or mname != "S_pave": return np.zeros(len(D), bool)
            return np.array([in_poly(p[:2], s.poly) or (abs(p[0] - 113) < 2 and 186.5 < p[1] < 188.5) for p in D])
        for nm, fn in (("SM_Paths", drop_paths), ("SM_Walls", drop_walls), ("SM_Shrine", drop_shrine)):
            p = os.path.join(mesh_dir, nm + ".glb")
            if os.path.exists(p): st[nm] = kit.cut_glb(p, fn)
        return st

    def table(s):
        cuts = []
        for c in s.cuts:
            if c["kind"] == "lane": cuts.append(dict(kind="lane", pid=c["pid"], s0=c["s0"], s1=c["s1"], hw=c["hw"]))
            else: cuts.append(dict(kind="wall", pts=c["pts"], z0=c["z0"], z1=c["z1"], r=c.get("r", 0.75)))
        r = lambda v: [round(float(x), 3) for x in v]
        return dict(zone=s.name, note=s.spec["note"], poly=s.spec["poly"],
                    decals=[dict(d, at=r(d["at"]), up=r(d["up"]), along=r(d["along"]), size=r(d["size"])) for d in s.decals
                            if not (NO_MOSS and d["k"] == "moss_wall")],
                    weeds=[dict(w, at=r(w["at"]), s=round(float(w["s"]), 2)) for w in s.weeds if not (NO_MOSS and w["k"] == "moss")], cuts=cuts)


def fresh(p):
    """블록아웃 원본 지키기: 처음 보는 파일이면 _orig/ 에 복사, 이미 우리가 자른 파일이면 원본으로 되돌림(여러 번 돌려도 같은 결과)."""
    if not os.path.exists(p): return
    od = os.path.join(DATA, "finish", "_orig"); os.makedirs(od, exist_ok=True)
    gi = os.path.join(od, ".gdignore")                    # Godot 가 원본 사본을 또 가져오지 않게
    if not os.path.exists(gi): open(gi, "w").close()
    o = os.path.join(od, os.path.basename(p)); mk = o + ".mark"
    if os.path.exists(mk) and open(mk).read() == _sig(p) and os.path.exists(o): shutil.copy2(o, p)
    else: shutil.copy2(p, o)


def _sig(p):
    return hashlib.md5(open(p, "rb").read()).hexdigest()


def mark(p):
    o = os.path.join(DATA, "finish", "_orig", os.path.basename(p))
    if os.path.exists(o): open(o + ".mark", "w").write(_sig(p))


def main():
    """모든 구역을 차례로. 블록아웃 자르기는 원본에서 한 번 되돌린 뒤 구역마다 누적(구역 하나만 따로 돌리면 다른 구역 자른 게 풀리므로 늘 전부)."""
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-cut", action="store_true")
    ap.add_argument("--no-aids", action="store_true", help="샛길 사다리·디딤돌(trail_aids, 걷기 검사 2분) 건너뜀")
    ap.add_argument("--ladders", action="store_true", help="사다리(ladders·trail_aids) 켜기 — 기본은 끔(사용자 2026-12-10: 주거지·공공 시설에 떡하니 선 사다리는 부자연, 공사·토목 자리만 예외)")
    ap.add_argument("--no-clear", action="store_true", help="길 걸림 치우기(clear_paths) 건너뜀 — 전후 비교용")
    a = ap.parse_args()
    W = json.load(open(WJ, encoding="utf-8"))
    sys.path.insert(0, os.path.join(ROOT, "tools/plan10")); import grade as _gr
    print("[finish] 옹벽 빈틈 이음 %d" % _gr.bridge_walls(W))       # make_meshes 와 같은 이음 벽(돌담이 뚝 끊기지 않게)
    gnd = Ground()
    out = os.path.join(DATA, "finish"); os.makedirs(out, exist_ok=True)
    meshes = [os.path.join(DATA, "mesh", nm + ".glb") for nm in ("SM_Terrain", "SM_Paths", "SM_Walls", "SM_Shrine")]
    for p in meshes: fresh(p)
    walls_done, aps_done = set(), set()
    for name, spec in ZONES.items():
        z = Zone(name, spec, W, gnd)
        for pid, (s0, s1) in spec["paths"].items():
            if z.paths[pid]["kind"] in ("sando", "stair"):
                for sub in z.split_stair(pid): z.sando(sub, s0, s1)
                z.join_wall_rails(pid)
            else: z.lane(pid, s0, s1)
        wl = z.walls(walls_done)
        nap = z.approaches(aps_done)
        nmi = z.minor()
        if spec.get("yard"): nmi += z.yard()
        npb = z.pebbles()
        kit.write_glb(os.path.join(out, "SM_Finish_%s.glb" % name), z.m)
        json.dump(z.table(), open(os.path.join(out, "finish_%s.json" % name), "w"), ensure_ascii=False, indent=0)
        st = {} if a.no_cut else z.cut_blockout()
        print("[finish] %s: 삼각형 %d, 재질 %d, 옹벽 %d(%s), 현관 %d, 작은 길 %d, 데칼 %d, 풀 %d, 자갈 %d, 블록아웃 지움 %s" % (
            name, z.m.tris(), len(z.m.parts), len(wl), wl, nap, nmi, len(z.decals), len(z.weeds), npb, st))
    # 바깥 철골 계단(집 벽에 붙임, 걷는 길 밖) — steel_stairs.py
    import steel_stairs
    steel_stairs.OBST_GLB = [os.path.join(DATA, "mesh", f_) for f_ in ("SM_Houses.glb", "SM_Buildings.glb")]   # 머리 위 검사(차양·처마)
    sm, placed = steel_stairs.build(W, gnd, in_poly)
    # 지름길 흙길이 땅(테라스 비탈 法面) 밑으로 묻힌 곳: 길 폭 + 15 cm 안 땅을 길 − 6 cm 로, 그 밖 0.6 m 는 50° 비탈로 이어 붙임
    #   (1.2 m 넘게 묻힌 곳은 손대지 않음 — 그건 설계가 틀린 것)
    def press_trails(D):
        z = np.full(len(D), np.nan)
        for P in W["paths"]:
            if P["kind"] != "shortcut": continue
            Q = np.asarray([q[:3] for q in P["pts"]], float)
            if len(Q) < 2: continue
            Ln = kit.Line(Q); hw = P["w"] / 2
            lo, hi = Q[:, :2].min(0) - 2, Q[:, :2].max(0) + 2
            idx = np.where((D[:, 0] > lo[0]) & (D[:, 0] < hi[0]) & (D[:, 1] > lo[1]) & (D[:, 1] < hi[1]))[0]
            for i in idx:
                sx, off = Ln.project(D[i, :2])
                if not (0.0 < sx < Ln.L) or abs(off) > hw + 0.75: continue
                zp = Ln.at(sx)[2]
                if D[i, 2] - zp > 1.2 or D[i, 2] < zp - 0.06: continue
                lim = zp - 0.06 + max(0.0, abs(off) - hw - 0.15) * 1.2
                if D[i, 2] > lim: z[i] = lim if np.isnan(z[i]) else min(z[i], lim)
        return z
    print("[finish] 지름길 밑 땅 누름 %d" % kit.clamp_glb(os.path.join(DATA, "mesh", "SM_Terrain.glb"), press_trails))
    def lift_trails(D):    # 지름길·샛길 흙 띠 밑 땅이 꺼진 곳(띠가 10~20 cm 떠 보임, 사용자 2026-12-10 M1_yard) → 띠 밑 − 3 cm 까지 올리고 바깥 0.6 m 에 걸쳐 내림
        z = np.full(len(D), np.nan)
        for P in W["paths"]:
            if P["kind"] not in ("shortcut", "informal"): continue
            Q = np.asarray([q[:3] for q in P["pts"]], float)
            if len(Q) < 2: continue
            Ln = kit.Line(Q); hw = P["w"] / 2
            lo, hi = Q[:, :2].min(0) - 2, Q[:, :2].max(0) + 2
            idx = np.where((D[:, 0] > lo[0]) & (D[:, 0] < hi[0]) & (D[:, 1] > lo[1]) & (D[:, 1] < hi[1]))[0]
            for i in idx:
                sx, off = Ln.project(D[i, :2])
                if not (0.0 < sx < Ln.L) or abs(off) > hw + 0.6: continue
                zp = Ln.at(sx)[2]
                if D[i, 2] < zp - 0.7 or D[i, 2] > zp - 0.03: continue
                tgt = zp - 0.03 - max(0.0, abs(off) - hw - 0.05) * 1.2
                if tgt > D[i, 2]: z[i] = tgt if np.isnan(z[i]) else max(z[i], tgt)
        return z
    print("[finish] 지름길 밑 땅 올림 %d" % kit.lift_glb(os.path.join(DATA, "mesh", "SM_Terrain.glb"), lift_trails))
    import ladders                                       # 지름길 지붕 끝 녹슨 사다리 + 게임 오르내리기 자리표
    ladders.doors(os.path.join(DATA, "mesh"))
    lad = ladders.build(W, sm) if a.ladders else []         # 기본 끔: 사다리 없음(지름길은 계단·담 틈 등으로 다시 잇거나 뺌)
    json.dump(lad, open(os.path.join(out, "ladders.json"), "w"), ensure_ascii=False, indent=0)
    kit.write_glb(os.path.join(out, "SM_Finish_STEEL.glb"), sm)
    json.dump(dict(zone="STEEL", note="바깥 철골 계단 %d곳" % len(placed), poly=[], decals=[], weeds=[], cuts=[],
                   placed=[dict(kind=p[0], bid=p[1], at=p[2], z=p[3]) for p in placed]),
              open(os.path.join(out, "finish_STEEL.json"), "w"), ensure_ascii=False, indent=0)
    print("[finish] STEEL: 삼각형 %d, %d곳" % (sm.tris(), len(placed)))
    if not a.no_cut and not a.no_clear:
        import clear_paths                                  # 마을 전체: 길 통로에 들어온 것 치우기(AGENTS.md 9절)
        clear_paths.main()
    if not a.ladders:
        _old = os.path.join(out, "SM_Finish_AIDS.glb")
        if os.path.exists(_old): os.remove(_old)
    if not a.no_cut and not a.no_aids and a.ladders:
        import trail_aids                                   # 걷기 검사로 샛길·지름길 높은 턱·낙차 찾아 사다리·디딤돌(2분)
        trail_aids.build(W, os.path.join(DATA, "mesh"), out)
    for p in meshes: mark(p)


if __name__ == "__main__":
    main()
