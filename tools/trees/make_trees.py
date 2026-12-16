"""가벼운 큰 나무(결정적, 파이썬만 — 블렌더 없이): 일본 동네 수종별 변형 여럿을 glb 로.

    python3 tools/trees/make_trees.py [출력 폴더(기본 game/assets/map/trees)] [--only kusu,sakura]

만드는 것:
  TR_<종>.glb   종마다 한 파일. 노드 v<번호>_lod0(가까이)·v<번호>_lod1(멀리, 삼각형 약 1/3). 줄기 = 껍질 재질, 잎 = 잔가지 카드(알파 자름).
  trees.json    종·변형마다 원래 키(m)·수관 반지름·밑동 반지름·삼각형 수, 마을 나무 종류(scenery kind) → 종 대응.

나무 짜임: 줄기(밑동 퍼짐·판뿌리) → 큰 가지(수관 껍데기 안 목표점으로 휘어 감) → 작은 가지(껍데기까지 광선 행진) → 잔가지 + 잎 카드.
잎 카드 법선은 수관 가운데에서 바깥으로(덩어리 음영이 부드럽게), 정점 색 = (r 그늘, g 바람 세기, b 흔들림 위상, a 잎 = 1).
좌표는 glTF(y 위, m), 나무 밑동 = 원점. 마을 배치는 Godot Trees10 이 scenery.json·features.json 을 읽어 키에 맞게 늘림.
"""
import json, math, os, struct, sys, time, zlib
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tex

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UP = np.array([0.0, 1.0, 0.0])


def nz(v):
    v = np.asarray(v, float); n = np.linalg.norm(v); return v / n if n > 1e-9 else np.array([0, 1.0, 0])


# ------------------------------------------------------------------ 수종(고증: docs/design/v10/TREES_v10.md)
B = dict(type="broad")
SPECIES = {
    # 楠(クスノキ): 신사·학교의 큰 상록수. 짧고 굵은 줄기가 낮게 갈라져 넓고 둥근 수관, 광택 있는 잎, 세로로 잘게 갈라진 껍질.
    "kusu": dict(pts=900, H=[14.0, 16.5, 18.5], r0=0.42, trunk_top=0.24, limbs=(4, 6), limb_up=(38, 62), crown="dome", R=0.46, base=0.2,
                 bark="kusu", l2=(1.3, 40), twig=0.9, card=1.05, spacing=0.34,
                 leaf=dict(B, col="#4c6a2a", gloss=0.5, young=0.12, young_col="#9aa64a", size=0.2, aspect=0.44, n=10)),
    "kusu_giant": dict(pts=1400, H=[26.0, 21.0], r0=1.05, trunk_top=0.21, limbs=(6, 7), limb_up=(42, 66), crown="dome", R=0.5, base=0.17,
                       bark="kusu", l2=(1.1, 40), twig=1.0, card=1.25, spacing=0.36, buttress=0.35,
                       leaf=dict(B, col="#456226", gloss=0.5, young=0.1, young_col="#9aa64a", size=0.2, aspect=0.44, n=10)),
    # 欅(ケヤキ): 부채꼴(箒) 수형 — 낮은 곳에서 여러 가지가 비스듬히 위로 퍼짐. 작은 톱니 잎, 회색 껍질에 벗겨진 얼룩.
    "keyaki": dict(pts=1000, tro=0.35, H=[13.0, 16.0, 19.0], r0=0.36, trunk_top=0.2, limbs=(5, 8), limb_up=(18, 34), crown="vase", R=0.44, base=0.22,
                   bark="keyaki", l2=(1.6, 34), twig=0.8, card=0.85, spacing=0.3,
                   leaf=dict(B, col="#5a7a2c", size=0.13, aspect=0.36, serr=0.35, teeth=14, prof="lance", n=14, side=3)),
    # 銀杏(イチョウ): 곧은 원줄기 + 짧은 가지, 원뿔~기둥꼴. 부채꼴 잎이 짧은 가지에 모여 남.
    "ichou": dict(pts=1500, cpn=4, leafd=4, tro=0.22, D=0.03, H=[14.0, 18.0], r0=0.38, trunk_top=0.18, leader=True, limbs=(9, 13), limb_up=(48, 62), crown="column", R=0.28, base=0.14,
                  bark="ichou", l2=(1.6, 42), twig=0.7, card=0.95, spacing=0.28,
                  leaf=dict(type="fan", col="#6a8a30", size=0.13)),
    # 榎(エノキ)·椋: 길가·塚의 넓게 퍼지는 낙엽 큰 나무(잡목 큰 것).
    "enoki": dict(pts=700, H=[11.0, 14.0], r0=0.3, trunk_top=0.26, limbs=(4, 6), limb_up=(45, 70), crown="spread", R=0.6, base=0.26, tro=-0.03,
                  bark="broad", l2=(1.4, 42), twig=0.8, card=0.85, spacing=0.32,
                  leaf=dict(B, col="#56722e", size=0.16, aspect=0.5, serr=0.2, n=11)),
    # 椎(スダジイ)·樫: 鎮守の森·뒷산의 짙은 상록 잡목. 빽빽한 둥근 수관.
    "shii": dict(pts=600, H=[8.0, 10.0, 12.0], r0=0.22, trunk_top=0.28, limbs=(3, 5), limb_up=(30, 55), crown="dome", R=0.4, base=0.26,
                 bark="broad", l2=(1.5, 40), twig=0.7, card=0.8, spacing=0.3,
                 leaf=dict(B, col="#34491e", gloss=0.35, size=0.19, aspect=0.36, n=11)),
    # 桜(ソメイヨシノ): 낮게 갈라져 옆으로 넓게, 가지가 수평에 가까움. 어두운 자갈색 껍질에 가로 숨구멍 줄. (장마철 = 잎 벚나무)
    "sakura": dict(pts=480, H=[6.0, 7.5, 9.0], r0=0.22, trunk_top=0.28, limbs=(3, 5), limb_up=(50, 72), crown="spread", R=0.78, base=0.36, tro=-0.1, shell=0.3,
                   bark="sakura", l2=(1.5, 42), twig=0.7, card=0.8, spacing=0.3, droop=0.25,
                   leaf=dict(B, col="#4c6a28", size=0.21, aspect=0.48, serr=0.2, teeth=20, n=9)),
    # 柿: 뜰 나무. 굽은 가지, 넓은 광택 잎, 거북등 껍질.
    "kaki": dict(pts=300, H=[4.5, 6.0], r0=0.14, trunk_top=0.3, limbs=(3, 4), limb_up=(35, 65), crown="dome", R=0.46, base=0.3,
                 bark="kaki", l2=(1.6, 45), twig=0.6, card=0.7, spacing=0.28, curl=0.25,
                 leaf=dict(B, col="#48662a", gloss=0.4, size=0.25, aspect=0.6, n=7, prof="obovate")),
    # 梅: 작고 비틀린 가지, 작은 톱니 잎.
    "ume": dict(pts=260, H=[3.2, 4.2], r0=0.11, trunk_top=0.3, limbs=(3, 4), limb_up=(35, 65), crown="spread", R=0.52, base=0.3,
                bark="ume", l2=(1.8, 45), twig=0.5, card=0.6, spacing=0.26, curl=0.35, lean=8,
                leaf=dict(B, col="#4c6a2a", size=0.15, aspect=0.55, serr=0.15, n=12)),
    # 紅葉(イロハモミジ): 층진 가지, 손바닥 잎(장마철 = 푸른 단풍).
    "momiji": dict(pts=340, H=[4.0, 5.5, 7.0], r0=0.12, trunk_top=0.25, limbs=(3, 5), limb_up=(40, 68), crown="spread", R=0.52, base=0.26,
                   bark="momiji", l2=(1.7, 44), twig=0.6, card=0.65, spacing=0.25, curl=0.15,
                   leaf=dict(B, col="#5a7e2a", size=0.17, n=9, palm=7, side=2)),
    # 黒松: 뜰·신사의 손질한 소나무. 기운 줄기, 수평 가지 끝마다 납작한 잎 구름.
    "matsu": dict(pts=300, H=[4.0, 6.0, 8.0], r0=0.16, trunk_top=0.4, limbs=(4, 6), limb_up=(70, 92), crown="spread", R=0.5, base=0.35,
                  bark="matsu", l2=(1.2, 40), twig=0.5, card=0.75, spacing=0.3, lean=14, curl=0.18, pads=True,
                  leaf=dict(type="matsu", col="#2e4824")),
    # 杉: 곧은 원줄기, 좁은 원뿔(신사 노목은 아래 가지 없음). 송곳 잎 다발.
    "sugi": dict(H=[16.0, 20.0, 25.0], r0=0.34, trunk_top=0.3, leader=True, conifer=True, crown="cone", R=0.15, base=0.32,
                 bark="sugi", twig=0.6, card=1.2, spacing=0.16,
                 leaf=dict(type="sugi", col="#2e4a24")),
    # 檜: 조금 넓은 원뿔, 납작한 비늘잎 가지.
    "hinoki": dict(H=[13.0, 18.0], r0=0.28, trunk_top=0.28, leader=True, conifer=True, crown="cone", R=0.19, base=0.28,
                   bark="hinoki", twig=0.6, card=1.0, spacing=0.16,
                   leaf=dict(type="hinoki", col="#3c5a26")),
    # 柳: 개울가 수양버들 — 실가지가 늘어짐.
    "yanagi": dict(pts=420, H=[6.5, 8.5], r0=0.2, trunk_top=0.3, limbs=(4, 6), limb_up=(28, 50), crown="dome", R=0.46, base=0.3,
                   bark="ume", l2=(1.2, 35), twig=0.5, card=1.0, spacing=0.4, weep=True, lean=6,
                   leaf=dict(type="weep", col="#5e7e34", size=0.05, aspect=0.5)),
    # 竹(孟宗竹): 한 무더기 대 줄기 + 윗부분 곁가지·잎.
    "bamboo": dict(H=[8.0, 10.0, 12.0], bamboo=True, bark="bamboo", card=0.9, spacing=0.14,
                   leaf=dict(type="bamboo", col="#66883a", size=0.3, aspect=0.13)),
    # 생울타리·뜰 관목: 동백(광택)·철쭉(잔잎)·아오키(큰 잎).
    "shrub": dict(H=[1.8, 1.4, 2.4], shrub=True, bark="broad", card=0.55, spacing=0.0,
                  leaf=dict(B, col="#2e4a1e", gloss=0.6, size=0.2, aspect=0.45, n=10),
                  leaf_by_v=[None, dict(B, col="#4a6628", size=0.1, aspect=0.38, n=16, side=4),
                             dict(B, col="#3a5a20", size=0.27, aspect=0.4, serr=0.12, gloss=0.5, n=8)]),
}
# 마을 나무 종류(make_scenery TREE_KINDS·features type) → 종 후보(나무 id 해시로 고름)
KIND_MAP = {"sugi": ["sugi"], "hinoki": ["hinoki"], "kusu": ["kusu"], "keyaki": ["keyaki"], "zouki": ["shii", "shii", "enoki"],
            "sakura": ["sakura"], "kaki": ["kaki"], "ume": ["ume"], "momiji": ["momiji"], "matsu": ["matsu"], "bamboo": ["bamboo"],
            "yanagi": ["yanagi"], "shrub": ["shrub"], "goshinboku": ["kusu_giant:0"], "old_kusu": ["kusu_giant:1"], "big_tree": ["kusu", "enoki", "ichou"],
            "chinju_kusu": ["kusu", "kusu", "ichou", "shii"], "ichou": ["ichou"], "enoki": ["enoki"], "shii": ["shii"]}


# ------------------------------------------------------------------ 수관 껍데기
class Crown:
    def __init__(s, sp, H, rng):
        s.H = H; s.R = sp["R"] * H; s.y0 = sp["base"] * H; s.form = sp["crown"]
        s.harm = [(int(k), rng.uniform(0, 2 * math.pi), rng.uniform(0.04, 0.12)) for k in rng.integers(2, 6, 3)]

    def env(s, u):
        u = np.clip(u, 0, 1)
        f = s.form
        if f == "dome":   r = np.sqrt(np.clip(1 - np.abs(2 * u - 1) ** 2.2, 0, 1))
        elif f == "spread": r = np.sqrt(np.clip(1 - np.abs(2 * u ** 0.8 - 1) ** 2.4, 0, 1))
        elif f == "vase": r = (0.3 + 0.7 * np.sin(np.pi / 2 * np.minimum(1, u / 0.72))) * np.sqrt(np.clip(1 - np.clip((u - 0.72) / 0.28, 0, 1) ** 2, 0, 1))
        elif f == "column": r = (1 - u ** 2.2) ** 0.6 * (0.5 + 0.5 * np.minimum(1, u * 3))
        elif f == "cone": r = (1 - u) ** 0.95 * np.minimum(1, 0.35 + u * 5)
        else: r = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))
        return r

    def lump(s, az):
        return 1 + sum(a * math.cos(k * az + p) for k, p, a in s.harm)

    def inside(s, p, slack=1.0):
        u = (p[1] - s.y0) / (s.H - s.y0)
        if u < -0.05 or u > 1.0: return False
        return math.hypot(p[0], p[2]) <= s.env(u) * s.R * s.lump(math.atan2(p[2], p[0])) * slack

    def march(s, p, d, maxL, step=None):
        step = step or max(0.1, s.H / 60)
        L = 0.0
        while L < maxL:
            if not s.inside(p + d * (L + step)): break
            L += step
        return L

    def center(s):
        return np.array([0.0, (s.y0 + s.H) / 2, 0.0])

    def outward(s, p):
        c = s.center(); ry = max(0.5, (s.H - s.y0) / 2)
        q = np.array([(p[0] - c[0]) / s.R, (p[1] - c[1]) / ry, (p[2] - c[2]) / s.R])
        return q


# ------------------------------------------------------------------ 메시 모음
class Part:
    def __init__(s): s.P, s.N, s.UV, s.C, s.I = [], [], [], [], []; s.n = 0

    def add(s, P, N, UV, C, I):
        s.I.append(np.asarray(I, np.int64) + s.n); s.P.append(P); s.N.append(N); s.UV.append(UV); s.C.append(C); s.n += len(P)

    def arrays(s):
        if not s.P: return None
        return (np.vstack(s.P).astype(np.float32), np.vstack(s.N).astype(np.float32), np.vstack(s.UV).astype(np.float32),
                np.vstack(s.C).astype(np.float32), np.concatenate(s.I).astype(np.uint32))

    def tris(s): return sum(len(i) for i in s.I) // 3


class Branch:
    def __init__(s, pts, radii, depth, phase):
        s.pts = np.asarray(pts, float); s.radii = np.asarray(radii, float); s.depth = depth; s.phase = phase
        seg = np.linalg.norm(np.diff(s.pts, axis=0), axis=1); s.cum = np.concatenate([[0], np.cumsum(seg)]); s.L = s.cum[-1]

    def at(s, t):
        """길이 비율 t 의 (점, 방향, 반지름)."""
        d = t * s.L; i = int(np.clip(np.searchsorted(s.cum, d) - 1, 0, len(s.pts) - 2))
        f = (d - s.cum[i]) / max(s.cum[i + 1] - s.cum[i], 1e-9)
        p = s.pts[i] + (s.pts[i + 1] - s.pts[i]) * f
        return p, nz(s.pts[i + 1] - s.pts[i]), s.radii[i] + (s.radii[i + 1] - s.radii[i]) * f


def tube(part, br, sides, H, R, uv_w=0.7, uv_h=1.2, buttress=0.0, rng=None, wind=None):
    P, N, UV, C, I = [], [], [], [], []
    pts, rad = br.pts, br.radii
    n = len(pts)
    # 평행 이동 틀
    t0 = nz(pts[1] - pts[0])
    a = nz(np.cross(t0, [0.3, 0.1, 1.0] if abs(t0[2]) < 0.9 else [1.0, 0, 0]))
    frames = []
    for i in range(n):
        t = nz(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        a = nz(a - t * np.dot(a, t)); b = np.cross(t, a)
        frames.append((t, a, b))
    circ = 2 * math.pi * max(rad[0], 0.02)
    urep = max(1, round(circ / uv_w))
    for i in range(n):
        t, a, b = frames[i]
        for k in range(sides + 1):
            th = 2 * math.pi * k / sides
            rr = rad[i]
            if buttress and br.depth == 0:
                y = pts[i][1]
                fl = math.exp(-max(y, 0) / (1.2 + rad[0]))
                rr = rr * (1 + 0.55 * fl) * (1 + buttress * fl * (0.5 + 0.5 * math.cos(5 * th + 0.7)) ** 3)
            nrm = math.cos(th) * a + math.sin(th) * b
            p = pts[i] + nrm * rr
            P.append(p); N.append(nrm); UV.append((k / sides * urep, br.cum[i] / uv_h))
            ao = 0.55 + 0.45 * min(1.0, max(p[1], 0) / max(2.0, 0.25 * H))
            if br.depth > 0: ao *= 0.72 + 0.28 * min(1.0, br.cum[i] / max(0.6, 6 * rad[0]))   # 갈라지는 자리 어둡게(부모와 이어 보이게)
            w = wind(p) if wind else 0.0
            C.append((ao, w, br.phase, 0.0))
    for i in range(n - 1):
        for k in range(sides):
            a0 = i * (sides + 1) + k; b0 = a0 + sides + 1
            I += [a0, a0 + 1, b0, a0 + 1, b0 + 1, b0]          # 바깥에서 볼 때 반시계(glTF 앞면) — 거꾸로면 겉이 컬링돼 속이 비쳐 보임
    part.add(np.array(P), np.array(N), np.array(UV), np.array(C), np.array(I))


def card(part, anchor, upv, right, w, h, cell, flip, crown, phase, wind, hang=False):
    """잎 카드 한 장(아틀라스 칸 cell). 아래 가장자리 가운데 = anchor."""
    upv = nz(upv); right = nz(right)
    if hang: upv = -upv
    q = [anchor - right * w / 2 - upv * h * 0.04, anchor + right * w / 2 - upv * h * 0.04,
         anchor + right * w / 2 + upv * h, anchor - right * w / 2 + upv * h]
    u0, v0 = (cell % 2) * 0.5, (cell // 2) * 0.5
    us = [u0 + 0.002, u0 + 0.498]
    if flip: us = us[::-1]
    vb, vt = v0 + 0.498, v0 + 0.002
    if hang: vb, vt = vb, vt                 # 매단 카드: 붙는 점(칸 아래)이 위로 — upv 를 뒤집었으니 같은 UV
    UV = [(us[0], vb), (us[1], vb), (us[1], vt), (us[0], vt)]
    fn = nz(np.cross(right, upv))
    P = np.array(q)
    N = []
    C = []
    for p in P:
        o = crown.outward(p); on = np.linalg.norm(o)
        ov = nz(o + np.array([0, 0.35, 0]))
        f = fn if np.dot(fn, ov) >= 0 else -fn
        N.append(nz(0.3 * f + 0.7 * ov))
        ao = float(np.clip(0.35 + 0.65 * min(on, 1.1) ** 1.3, 0.3, 1.0)) * (0.75 + 0.25 * min(1, p[1] / crown.H * 1.4))
        C.append((ao, wind(p), phase, 1.0))
    part.add(P, np.array(N), np.array(UV), np.array(C), np.array([0, 1, 2, 0, 2, 3]))


# ------------------------------------------------------------------ 나무 짜기
def bend_path(p0, p1, lift, n, rng, curl=0.08):
    """p0 → p1 휘어 가는 길(가운데를 lift 만큼 들어 올림 / 음수면 처짐)."""
    m = (p0 + p1) / 2 + UP * lift
    pts = []
    for i in range(n + 1):
        t = i / n
        p = (1 - t) ** 2 * p0 + 2 * (1 - t) * t * m + t ** 2 * p1
        if 0 < i < n: p = p + rng.normal(0, curl * np.linalg.norm(p1 - p0) / n, 3)
        pts.append(p)
    return pts


def perp(d, rng):
    a = nz(np.cross(d, nz(rng.normal(size=3))))
    return a


def grow_broad(sp, H, rng):
    """활엽수: 공간 식민화(space colonization) — 수관 껍데기 안에 끌개 점을 뿌리고 가지가 그쪽으로 자람.
    가지 굵기는 파이프 모형(r^2.4 합), 줄기 밑동 굵기 r0 에 맞춤."""
    cr = Crown(sp, H, rng)
    R = cr.R
    D = max(0.3, H * sp.get("D", 0.036))
    di, dk = D * 7.0, D * 1.7
    # 끌개 점: 껍데기 안, 바깥쪽에 더 많이
    na = int(sp.get("pts", 900) * (H / np.mean(sp["H"])) ** 0.6)
    A = []
    while len(A) < na:
        u = rng.uniform(0, 1); az = rng.uniform(0, 2 * math.pi)
        rf = rng.uniform() ** sp.get("shell", 0.45)
        y = cr.y0 + u * (H - cr.y0)
        r = cr.env(u) * R * cr.lump(az) * rf
        if cr.env(u) < 0.02: continue
        A.append((math.cos(az) * r, y, math.sin(az) * r))
    A = np.array(A)
    # 줄기
    r0 = sp["r0"] * (H / np.mean(sp["H"]))
    lean = math.radians(sp.get("lean", 3)) * rng.uniform(0.5, 1.0); la = rng.uniform(0, 2 * math.pi)
    d = nz([math.sin(lean) * math.cos(la), math.cos(lean), math.sin(lean) * math.sin(la)])
    ty = (0.92 if sp.get("leader") else sp["trunk_top"]) * H
    nodes = [np.array([0.0, -0.4, 0.0])]; parent = [-1]
    while nodes[-1][1] < ty:
        d = nz(d + rng.normal(0, sp.get("curl", 0.06) * 0.4, 3) + UP * 0.03)
        nodes.append(nodes[-1] + d * D); parent.append(len(nodes) - 2)
    ntrunk = len(nodes)
    grow_from = ty * (0.0 if sp.get("leader") else 0.6)
    can = [i for i in range(ntrunk) if nodes[i][1] >= grow_from and nodes[i][1] >= cr.y0 * 0.8] or [ntrunk - 1]
    tro = sp.get("tro", 0.05)
    P = np.array(nodes)
    alive = np.ones(len(A), bool)
    # 끌개마다 가장 가까운 (자랄 수 있는) 마디
    allowed = np.zeros(len(P), bool); allowed[can] = True
    dd = np.linalg.norm(A[:, None, :] - P[None, allowed, :], axis=2)
    idx_allowed = np.nonzero(allowed)[0]
    near = idx_allowed[dd.argmin(1)]; nd = dd.min(1)
    for it in range(400):
        m = alive & (nd < di)
        if not m.any(): break
        dirs = {}
        for ai in np.nonzero(m)[0]:
            j = near[ai]; v = A[ai] - P[j]; dirs.setdefault(j, []).append(v / max(np.linalg.norm(v), 1e-6))
        new = []
        for j, vs in dirs.items():
            v = np.sum(vs, 0)
            if np.linalg.norm(v) < 0.15 * len(vs) ** 0.5: v = vs[0]
            v = nz(nz(v) + UP * tro + rng.normal(0, sp.get("curl", 0.06) * 0.5, 3))
            q = P[j] + v * D
            new.append((q, j))
        if not new: break
        Q0 = np.array([q for q, _ in new])
        dmin = np.linalg.norm(Q0[:, None, :] - P[None, :, :], axis=2).min(1)
        new = [nw for nw, dm in zip(new, dmin) if dm > D * 0.6]          # 이미 마디가 있는 곳엔 안 자람(공 뭉치 막기)
        if not new:
            alive &= ~(nd < di * 0.5); continue
        base = len(P)
        Q = np.array([q for q, _ in new])
        P = np.vstack([P, Q]); parent += [j for _, j in new]
        dq = np.linalg.norm(A[:, None, :] - Q[None, :, :], axis=2)
        bq = dq.min(1); bi = dq.argmin(1) + base
        upd = bq < nd
        near[upd] = bi[upd]; nd[upd] = bq[upd]
        alive &= ~(bq < dk)
        if len(P) > 6000: break
    parent = np.array(parent)
    n = len(P)
    kids = [[] for _ in range(n)]
    for i in range(1, n): kids[parent[i]].append(i)
    e = 2.4
    nt = sum(1 for k in kids if not k)
    rmin = min(0.02, max(0.006, r0 / max(nt, 1) ** (1 / e)))
    area = np.zeros(n)
    for i in range(n - 1, -1, -1):
        area[i] = rmin ** e if not kids[i] else sum(area[k] for k in kids[i])
    rad = area ** (1 / e)
    # 파이프 모형 굵기는 줄기 밑동(r0)보다 훨씬 가늘어서, 줄기를 r0 로 억지로 굵히면 수관 밑에서 원뿔처럼 뚝 끊기고
    # 가는 가지가 굵은 줄기 겉에 V자로 붙어 보임 → 수관이 시작하는 줄기 마디 굵기를 기준으로 굵은 가지일수록 더 키움
    # (끝 가지 rmin 은 그대로, 기준 굵기는 ×k, 사이는 로그로 이어 감)
    ref = can[0]; forced = r0 * (1 - 0.35 * ref / ntrunk)
    k = max(1.0, forced / max(rad[ref], 1e-6))
    if k > 1.0:
        t_ = np.clip(np.log(np.maximum(rad, rmin) / rmin) / max(math.log(rad[ref] / rmin), 1e-6), 0, 1)
        rad = rad * k ** t_
    for i in range(ref + 1): rad[i] = max(rad[i], r0 * (1 - 0.35 * i / ntrunk))   # 수관 위로는 굵힌 파이프 굵기 그대로(뚝 끊김 없게)
    tipd = np.zeros(n, int)                       # 끝에서 몇 마디
    for i in range(n - 1, -1, -1):
        tipd[i] = 0 if not kids[i] else min(tipd[k] for k in kids[i]) + 1
    # 사슬로 묶기(가장 굵은 아이로 이어 감)
    brs = []
    phase = np.zeros(n)
    def chain(start, depth, ph):
        stack = [(start, depth, ph)]
        while stack:
            s0, dep, ph0 = stack.pop()
            seq = [s0] if parent[s0] < 0 else [parent[s0], s0]
            cur = s0
            while kids[cur]:
                ks = sorted(kids[cur], key=lambda k: -area[k])
                for k in ks[1:]:
                    rk = rad[k]
                    stack.append((k, 1 if rk > 0.25 * r0 else (2 if rk > 0.035 else 3), ph0 + rng.uniform(0.05, 0.3) if dep == 0 else ph0 + rng.uniform(-0.08, 0.08)))
                cur = ks[0]; seq.append(cur)
            for q in seq: phase[q] = ph0
            if len(seq) >= 2:
                rr = rad[seq].copy()
                if parent[s0] >= 0: rr[0] = rad[s0]                     # 갈라지는 자리는 아이 굵기로(혹 안 생기게)
                rr[-1] *= 0.3                                            # 끝은 뾰족하게(잘린 원기둥 안 보이게)
                pts = P[seq].copy()
                if parent[s0] >= 0:
                    # 갈라지는 자리: 부모 축 위 점에서 가늘게 시작해 다음 마디에서 제 굵기 → 시작 고리가 부모 속에 숨어
                    # 뚫린 끝·납작한 면·V자 금이 겉으로 안 나옴
                    pp = parent[s0]; rp = rad[pp]
                    v_ = P[s0] - P[pp]; lv = max(np.linalg.norm(v_), 1e-6)
                    u_ = v_ / lv
                    pts[0] = P[pp] + u_ * min(rp * 0.3, lv * 0.3)
                    rr[0] = min(rr[1] if len(rr) > 1 else rr[0], rp * 0.6) * 0.75
                    if rp < lv * 0.85 and rr[1] > 0.02:
                        # 부모 겉을 뚫는 자리에 가지 밑 볼록(branch collar) 고리 하나 → 꽂힌 막대가 아니라 자라 나온 듯
                        pts = np.vstack([pts[:1], [P[pp] + u_ * rp * 1.02], pts[1:]])
                        rr = np.concatenate([rr[:1], [min(rr[1] * 1.45, rp * 0.95)], rr[1:]])
                brs.append(Branch(pts, rr, dep, ph0 % 1.0))
    chain(0, 0, rng.uniform())
    twigs = [(P[i], nz(P[i] - P[parent[i]]), phase[i] % 1.0, tipd[i]) for i in range(ntrunk, n) if tipd[i] <= sp.get("leafd", 3)]
    return cr, brs, twigs


def grow_conifer(sp, H, rng):
    cr = Crown(sp, H, rng)
    R = cr.R; brs = []; twigs = []
    r0 = sp["r0"] * (H / np.mean(sp["H"]))
    nseg = int(H / 0.6)
    tp = [np.array([0, -0.4, 0])]; d = UP.copy()
    for i in range(nseg):
        d = nz(d + rng.normal(0, 0.012, 3)); tp.append(tp[-1] + d * (H + 0.4) / nseg)
    trunk = Branch(tp, [r0 * (1 - 0.94 * (i / nseg) ** 0.85) for i in range(nseg + 1)], 0, rng.uniform())
    brs.append(trunk)
    y = cr.y0; k = 0
    dead = sp is SPECIES.get("sugi") and False
    while y < H * 0.97:
        for w in range(int(rng.integers(2, 4))):
            k += 1
            phi = k * 2.39996 + rng.normal(0, 0.3)
            u = (y - cr.y0) / (H - cr.y0)
            p0, _, rr = trunk.at(min(0.999, (y + 0.4) / (H + 0.4)))
            droop = (-0.35 + 0.7 * u) if sp["bark"] == "sugi" else (-0.2 + 0.5 * u)
            d = nz([math.cos(phi), droop * 0.6 + 0.15, math.sin(phi)])
            L = max(0.4, cr.env(u) * R * cr.lump(phi) * rng.uniform(0.85, 1.08))
            n = max(2, int(L / 0.5))
            pts = bend_path(p0, p0 + d * L, (-0.12 + 0.2 * u) * L, n, rng, 0.06)
            b = Branch(pts, [max(0.012, rr * 0.35) * (1 - 0.8 * i / n) for i in range(n + 1)], 1, rng.uniform())
            brs.append(b); twigs.append(b)
            for j in range(max(1, int(L / 0.45))):
                t = 0.3 + 0.65 * (j + rng.uniform()) / max(1, int(L / 0.45))
                p, dd, r2 = b.at(min(t, 0.97))
                s = nz(np.cross(dd, UP)) * (1 if j % 2 else -1)
                d2 = nz(dd * 0.6 + s * 0.8 + UP * rng.uniform(-0.2, 0.15))
                L2 = sp["twig"] * rng.uniform(0.6, 1.1) * (1 - 0.5 * t)
                tw = Branch([p, p + d2 * L2], [max(0.008, r2 * 0.6), 0.004], 3, b.phase)
                brs.append(tw); twigs.append(tw)
        y += rng.uniform(0.32, 0.5) * (H / 20) ** 0.5
    return cr, brs, twigs


def grow_bamboo(sp, H, rng):
    sp2 = dict(sp, R=0.18, base=0.45, crown="dome")
    cr = Crown(sp2, H, rng); brs = []; twigs = []
    nc = int(rng.integers(9, 15))
    for k in range(nc):
        a = rng.uniform(0, 2 * math.pi); rr = math.sqrt(rng.uniform()) * 1.4
        base = np.array([math.cos(a) * rr, -0.2, math.sin(a) * rr])
        h = H * rng.uniform(0.65, 1.0)
        lean = nz([math.cos(a) * (0.05 + rr * 0.06), 1, math.sin(a) * (0.05 + rr * 0.06)])
        tip = base + lean * h + np.array([math.cos(a), 0, math.sin(a)]) * h * rng.uniform(0.06, 0.16)
        n = 10
        pts = bend_path(base, tip, -0.02 * h, n, rng, 0.004)
        r = rng.uniform(0.035, 0.06) * (H / 10)
        c = Branch(pts, [r * (1 - 0.6 * (i / n) ** 2) for i in range(n + 1)], 1, rng.uniform())
        brs.append(c)
        for j in range(int(h * 0.55 / 0.25)):
            t = 0.42 + 0.56 * j / max(1, int(h * 0.55 / 0.25))
            p, d, _ = c.at(t)
            s = perp(d, rng)
            d2 = nz(s + UP * 0.2 + np.array([math.cos(a), 0, math.sin(a)]) * 0.4)
            L2 = rng.uniform(0.5, 1.2) * (1.1 - 0.6 * t)
            tw = Branch(bend_path(p, p + d2 * L2, -0.15 * L2, 2, rng, 0.02), [0.008, 0.006, 0.003], 3, c.phase)
            brs.append(tw); twigs.append(tw)
    return cr, brs, twigs


def grow_shrub(sp, H, rng):
    sp2 = dict(sp, R=0.62, base=0.0, crown="dome")
    cr = Crown(sp2, H, rng); brs = []; twigs = []
    for k in range(5):
        a = rng.uniform(0, 2 * math.pi)
        p0 = np.array([math.cos(a) * 0.1, -0.1, math.sin(a) * 0.1])
        p1 = np.array([math.cos(a) * cr.R * 0.6, H * rng.uniform(0.5, 0.8), math.sin(a) * cr.R * 0.6])
        brs.append(Branch(bend_path(p0, p1, 0.1 * H, 3, rng, 0.05), [0.03, 0.025, 0.015, 0.008], 1, rng.uniform()))
    return cr, brs, twigs


def leaves(sp, cr, twigs, rng, part, wind, H):
    """잎 카드 목록(LOD1 이 솎아 씀)."""
    cards = []
    cs = sp["card"] * 1.3 * (H / np.mean(sp["H"])) ** 0.35
    if sp.get("shrub"):
        n = int(70 * (H / 1.8) ** 1.6)
        for i in range(n):
            u = rng.uniform(0.12, 1.0)
            az = rng.uniform(0, 2 * math.pi)
            y = cr.y0 + u * (cr.H - cr.y0)
            r = cr.env(u) * cr.R * cr.lump(az) * rng.uniform(0.55, 0.95)
            anchor = np.array([math.cos(az) * r * 0.7, y * 0.92, math.sin(az) * r * 0.7])
            o = nz(np.array([math.cos(az), 0.6 + u, math.sin(az)]))
            upv = nz(o + rng.normal(0, 0.35, 3))
            right = nz(np.cross(upv, rng.normal(size=3)))
            cards.append((anchor, upv, right, cs * rng.uniform(0.8, 1.15), int(rng.integers(4)), rng.uniform() < 0.5, rng.uniform()))
        return cards
    if twigs and isinstance(twigs[0], tuple):          # 활엽수(공간 식민화): 끝 마디마다
        cpn = sp.get("cpn", 3)
        for p, d, ph, td in twigs:
            o = nz(cr.outward(p))
            k = cpn if td == 0 else max(1, cpn - 1)
            for j in range(k):
                a = p + rng.normal(0, 0.12, 3)
                if sp.get("weep"):
                    if p[1] < H * 0.5: continue                       # 실가지는 위쪽 가지에서만 늘어짐
                    upv = nz(UP + o * 0.3 + rng.normal(0, 0.12, 3))
                    right = nz(np.cross(upv, nz(rng.normal(size=3))))
                    cards.append((a, upv, right, cs * rng.uniform(0.85, 1.15), int(rng.integers(4)), rng.uniform() < 0.5, ph, True))
                    continue
                if sp.get("pads"):
                    hz = nz(np.array([o[0], 0, o[2]]) + rng.normal(0, 0.6, 3) * np.array([1, 0, 1]))
                    upv = nz(hz + UP * rng.uniform(0.1, 0.4))
                    right = nz(np.cross(upv, UP))
                    a = a - upv * cs * 0.3
                else:
                    upv = nz(d * 0.5 + o * 0.6 + UP * 0.2 + rng.normal(0, 0.4, 3))
                    right = nz(np.cross(upv, o) + rng.normal(0, 0.6, 3))
                cards.append((a - upv * cs * 0.12, upv, right, cs * rng.uniform(0.8, 1.2), int(rng.integers(4)), rng.uniform() < 0.5, ph))
        return cards
    for tw in twigs:
        n = max(1, int(round(tw.L / sp["spacing"])))
        for j in range(n):
            t = 0.12 + 0.88 * (j + rng.uniform(0.2, 0.8)) / n
            p, d, _ = tw.at(min(t, 0.99))
            o = nz(cr.outward(p))
            if sp.get("conifer"):
                upv = nz(d * 0.8 + o * 0.3 + rng.normal(0, 0.2, 3))
                right = nz(np.cross(upv, UP) + rng.normal(0, 0.35, 3))
            else:
                upv = nz(d * 0.55 + o * 0.4 + UP * 0.1 + rng.normal(0, 0.35, 3))
                right = nz(np.cross(upv, o) + rng.normal(0, 0.5, 3))
            cards.append((p - upv * 0.08, upv, right, cs * rng.uniform(0.8, 1.2), int(rng.integers(4)), rng.uniform() < 0.5, tw.phase))
    return cards


def build(name, sp, vi, H, seed):
    rng = np.random.default_rng(seed)
    if sp.get("bamboo"): cr, brs, twigs = grow_bamboo(sp, H, rng)
    elif sp.get("shrub"): cr, brs, twigs = grow_shrub(sp, H, rng)
    elif sp.get("conifer"): cr, brs, twigs = grow_conifer(sp, H, rng)
    else: cr, brs, twigs = grow_broad(sp, H, rng)
    R = cr.R

    def wind(p):
        rx = math.hypot(p[0], p[2]) / max(R, 0.5)
        return float(np.clip(0.12 * (max(p[1], 0) / H) ** 2 + 0.88 * rx ** 1.4, 0, 1)) if not sp.get("bamboo") else float(np.clip(max(p[1], 0) / H, 0, 1) ** 1.6)

    cards = leaves(sp, cr, twigs, rng, None, wind, H)
    out = {}
    for lod in (0, 1, 2):
        bark, leaf = Part(), Part()
        for b in brs:
            if lod == 0:
                if b.radii[0] < 0.016 and b.depth >= 2: continue          # 잎 카드에 그려진 잔가지
                sides = {0: 14 if sp.get("buttress") else 10, 1: 7, 2: 4, 3: 3}[b.depth]
                if b.depth >= 2 and len(b.pts) > 3:
                    keep = list(range(0, len(b.pts), 2)) + ([len(b.pts) - 1] if (len(b.pts) - 1) % 2 else [])
                    b = Branch(b.pts[keep], b.radii[keep], b.depth, b.phase)
                if sp.get("bamboo"): sides = 6
            else:
                if b.depth >= 3 or (b.depth == 2 and b.radii[0] < 0.035): continue
                if lod == 2 and (b.depth >= 2 or b.radii[0] < 0.06): continue      # 배경용: 줄기·큰 가지만
                sides = {0: 7, 1: 4, 2: 3}[b.depth] if lod == 1 else {0: 5, 1: 3}[b.depth]
                if sp.get("bamboo"): sides = 4
                if len(b.pts) > 4:   # 마디 솎기
                    keep = list(range(0, len(b.pts), 2)) + ([len(b.pts) - 1] if (len(b.pts) - 1) % 2 else [])
                    b = Branch(b.pts[keep], b.radii[keep], b.depth, b.phase)
            uvh = 0.45 if sp.get("bamboo") else 1.2
            tube(bark, b, sides, H, R, uv_h=uvh, buttress=sp.get("buttress", 0.12 if b.depth == 0 and b.radii[0] > 0.3 else 0.0), rng=rng, wind=wind)
        step = (1, 4, 9)[lod]
        grow_s = (1.0, 1.7, 2.5)[lod]
        for i, c in enumerate(cards):
            if i % step: continue
            anchor, upv, right, s, cell, flip, ph = c[:7]
            hang = len(c) > 7 and c[7]
            w, h = (s * 0.5, min(s * 2.2, max(0.8, anchor[1] - 1.6) / grow_s)) if hang else (s, s)
            card(leaf, anchor, upv, right, w * grow_s, h * grow_s, cell, flip, cr, ph, wind, hang=hang)
        out[lod] = (bark, leaf)
    tr = out[0][0].pts if False else None
    meta = dict(name="v%d" % vi, H=round(H, 2), R=round(R, 2), trunk_r=round(float(brs[0].at(min(1.0, 1.3 / max(brs[0].L, 1.3)))[2]) if not sp.get("shrub") else 0.0, 3),
                tris=[out[k][0].tris() + out[k][1].tris() for k in (0, 1, 2)], bark_tris=out[0][0].tris(), cards=len(cards))
    if sp.get("bamboo"): meta["trunk_r"] = 0.6       # 대 무더기: 하나로 막음
    return out, meta


# ------------------------------------------------------------------ glb
def write_glb(path, nodes, images, mats):
    """nodes: [(이름, [(재질 번호, (P,N,UV,C,I)), ...])], images: [png bytes], mats: glTF material dict 목록."""
    bufs, views, accs, meshes, gnodes = [], [], [], [], []
    off = 0
    def view(data, target=None):
        nonlocal off
        pad = (-len(data)) % 4
        bufs.append(data + b"\0" * pad)
        v = dict(buffer=0, byteOffset=off, byteLength=len(data))
        if target: v["target"] = target
        views.append(v); off += len(data) + pad
        return len(views) - 1
    for name, prims in nodes:
        gp = []
        for mi, (P, N, UV, C, I) in prims:
            a = len(accs)
            accs.append(dict(bufferView=view(P.tobytes(), 34962), componentType=5126, count=len(P), type="VEC3", min=P.min(0).tolist(), max=P.max(0).tolist()))
            accs.append(dict(bufferView=view(N.tobytes(), 34962), componentType=5126, count=len(P), type="VEC3"))
            accs.append(dict(bufferView=view(UV.tobytes(), 34962), componentType=5126, count=len(P), type="VEC2"))
            accs.append(dict(bufferView=view(C.tobytes(), 34962), componentType=5126, count=len(P), type="VEC4"))
            accs.append(dict(bufferView=view(I.tobytes(), 34963), componentType=5125, count=len(I), type="SCALAR"))
            gp.append(dict(attributes=dict(POSITION=a, NORMAL=a + 1, TEXCOORD_0=a + 2, COLOR_0=a + 3), indices=a + 4, material=mi))
        meshes.append(dict(name=name, primitives=gp))
        gnodes.append(dict(name=name, mesh=len(meshes) - 1))
    gimgs = [dict(bufferView=view(png), mimeType="image/png", name=nm) for nm, png in images]
    gltf = dict(asset=dict(version="2.0", generator="hare-tokidoki-ame tools/trees/make_trees.py"), scene=0,
                scenes=[dict(nodes=list(range(len(gnodes))))], nodes=gnodes, meshes=meshes, materials=mats,
                textures=[dict(source=i, sampler=0) for i in range(len(gimgs))], images=gimgs,
                samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)],
                accessors=accs, bufferViews=views, buffers=[dict(byteLength=off)])
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * ((-len(js)) % 4)
    bin_ = b"".join(bufs)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(bin_), 0x004E4942)); f.write(bin_)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    out = args[0] if args else os.path.join(ROOT, "game/assets/map/trees")
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--only="): only = a.split("=", 1)[1].split(",")
    os.makedirs(out, exist_ok=True)
    man = dict(_="tools/trees/make_trees.py 결과. glTF 좌표(y 위, m), 밑동 = 원점. 노드 v<번호>_lod0/lod1.", kinds=KIND_MAP, species={})
    mp = os.path.join(out, "trees.json")
    if only and os.path.exists(mp): man["species"] = json.load(open(mp, encoding="utf-8")).get("species", {})
    for name, sp in SPECIES.items():
        if only and name not in only: continue
        t0 = time.time()
        seed = zlib.crc32(name.encode())
        bk = tex.bark(sp["bark"], seed % 1000)
        lmats = []; images = [("bark_" + name, tex.png_bytes(bk[0])), ("bark_n_" + name, tex.png_bytes(bk[1]))]
        leaf_sets = [sp["leaf"]] + [l for l in sp.get("leaf_by_v", [])[1:] if l]
        for li, lf in enumerate(leaf_sets):
            images.append(("leaf_%s_%d" % (name, li), tex.png_bytes(tex.leaf_atlas(dict(sp, leaf=lf), seed % 1000 + li * 31))))
        mats = [dict(name="TRbark_" + name, pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0.0, roughnessFactor=0.92),
                     normalTexture=dict(index=1))]
        for li in range(len(leaf_sets)):
            mats.append(dict(name="TRleaf_%s_%d" % (name, li), pbrMetallicRoughness=dict(baseColorTexture=dict(index=2 + li), metallicFactor=0.0,
                             roughnessFactor=0.55 if sp["leaf"].get("gloss") else 0.75), alphaMode="MASK", alphaCutoff=0.4, doubleSided=True))
        nodes = []; metas = []
        for vi, H in enumerate(sp["H"]):
            res, meta = build(name, sp, vi, H, seed + vi * 7919)
            li = 0
            if sp.get("leaf_by_v") and vi < len(sp["leaf_by_v"]) and sp["leaf_by_v"][vi]: li = vi if vi < len(leaf_sets) else 0
            for lod in (0, 1, 2):
                bark, leaf = res[lod]
                prims = []
                if bark.arrays() is not None: prims.append((0, bark.arrays()))
                if leaf.arrays() is not None: prims.append((1 + li, leaf.arrays()))
                nodes.append(("v%d_lod%d" % (vi, lod), prims))
            metas.append(meta)
        path = os.path.join(out, "TR_%s.glb" % name)
        write_glb(path, nodes, images, mats)
        man["species"][name] = dict(file="TR_%s.glb" % name, variants=metas, shadow=name not in ("shrub",))
        print("[trees] %-10s %s  %.1f s  %d KB" % (name, " ".join("%gm:%d(%d)/%d/%d" % (m["H"], m["tris"][0], m["tris"][0] - m["bark_tris"], m["tris"][1], m["tris"][2]) for m in metas),
                                                    time.time() - t0, os.path.getsize(path) // 1024), flush=True)
    ej = os.path.join(os.path.dirname(os.path.abspath(__file__)), "extra.json")
    if os.path.exists(ej): man["extra"] = json.load(open(ej, encoding="utf-8"))["trees"]
    json.dump(man, open(mp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
