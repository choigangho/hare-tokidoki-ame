"""마을 전체 3D 덩어리 모델 + 통학로 갈래 걷기 (three.js HTML).

입력: plan_<ver>.json, terrain_<ver>.npz, routes_<ver>.json (commute_routes.py)
출력: docs/design/plan/town_<ver>_3d.html
사용: python3 tools/plan/town_3d.py docs/design/plan v9e
"""
import json, sys, math
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
VER = sys.argv[2] if len(sys.argv) > 2 else "v9e"
D = json.load(open(f"{OUT}/plan_{VER}.json"))
T = np.load(f"{OUT}/terrain_{VER}.npz")
RT = json.load(open(f"{OUT}/routes_{VER}.json"))
import os
if os.path.exists(f"{OUT}/routes_{VER}_home.json"):   # v9g~: 주인공 집 출발 갈래
    RT += [dict(r, key="집: " + r["key"]) for r in json.load(open(f"{OUT}/routes_{VER}_home.json"))]
H, X0, Z0, RES = T["H"], float(T["X0"]), float(T["Z0"]), float(T["RES"])
NZ, NX = H.shape
def hat(x, z):
    i = int(np.clip((x - X0) / RES, 0, NX - 1)); j = int(np.clip((z - Z0) / RES, 0, NZ - 1)); return float(H[j, i])

ST = 2.0; k = int(ST / RES)
Hs = H[::k, ::k].copy()
STR = D.get("streams", [])
for st in STR:   # 개천 칸이 든 2 m 칸은 가장 낮은 값으로(가는 물길이 격자에서 사라지지 않게)
    for (x, z), hw in zip(st["pts"], st["hw"]):
        for dx in np.arange(-hw, hw + 0.01, 1.0):
            for dz in np.arange(-hw, hw + 0.01, 1.0):
                i = int(round((x + dx - X0) / ST)); j = int(round((z + dz - Z0) / ST))
                if 0 <= i < Hs.shape[1] and 0 <= j < Hs.shape[0]: Hs[j, i] = min(Hs[j, i], hat(x + dx, z + dz))
TER = dict(x0=X0, z0=Z0, st=ST, nx=Hs.shape[1], nz=Hs.shape[0], h=np.round(Hs, 1).ravel().tolist())

FH = {"gym": 4.5, "school_a": 3.8, "school_main": 3.8, "school_admin": 3.8, "school_hall": 3.8, "school_b": 3.8, "school_canteen": 4.0, "corridor": 3.8,
      "station": 6.0, "hondo": 7.0, "sanmon": 6.0, "warehouse": 4.5, "sawmill": 4.5, "kura": 3.5}
BL = []
for b in D["buildings"]:
    p = np.array(b["poly"]); base = b.get("base")
    if base is None: base = min(hat(x, z) for x, z in p)
    f = max(1, int(b.get("floors", 2))); h = FH.get(b["kind"], 3.0) * f
    BL.append(dict(p=np.round(p, 2).tolist(), y=round(float(base), 2), h=round(h, 1), k=b["kind"], e=b["era"]))

# 길 리본: 2 m 간격, 높이는 h 프로필 또는 지형
RD_COL = {"kaido": "#b8a888", "shotengai": "#c9a46a", "street": "#cfcac0", "lane": "#d8d3c8", "roji": "#ddd6c6", "alley": "#ddd6c6",
          "cul": "#d3cfc6", "stairs": "#9c8f7a", "sando": "#c2b48f", "levee": "#bdb7a8", "bridge": "#8f8a80", "underpass": "#77736b"}
RIB = {}
for rd in D["roads"]:
    if rd["kind"] == "fence": continue
    if rd["kind"] == "stairs" and rd.get("h") and os.environ.get("TOWN_NO_STAIR_RIB"): continue   # 게임: 디딤돌이 따로 있어 리본이 단을 덮음
    pts = np.array(rd["pts"], float)
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); cs = np.r_[0, np.cumsum(seg)]
    if cs[-1] < 0.5: continue
    n = max(2, int(cs[-1] / 2.0) + 1); s = np.linspace(0, cs[-1], n)
    xs = np.interp(s, cs, pts[:, 0]); zs = np.interp(s, cs, pts[:, 1])
    ys = np.interp(s, cs, rd["h"]) if rd.get("h") else np.array([hat(x, z) for x, z in zip(xs, zs)])
    d = np.gradient(np.c_[xs, zs], axis=0); d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9); nv = np.c_[-d[:, 1], d[:, 0]] * rd["w"] / 2
    lift = 0.25 if rd["kind"] != "bridge" else 0.0
    arr = RIB.setdefault(RD_COL.get(rd["kind"], "#d8d3c8"), [])
    L = np.c_[xs + nv[:, 0], ys + lift, zs + nv[:, 1]]; Rr = np.c_[xs - nv[:, 0], ys + lift, zs - nv[:, 1]]
    for a in range(n - 1):
        for tri in ((L[a], Rr[a], L[a + 1]), (Rr[a], Rr[a + 1], L[a + 1])):
            for v in tri: arr += [round(float(c), 2) for c in v]

WATER = []; WALL = []
for st in STR:
    q = np.array(st["pts"]); b = np.array(st["bottom"]); hw = np.array(st["hw"])
    d = np.gradient(q, axis=0); d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9); nv = np.c_[-d[:, 1], d[:, 0]]
    for a in range(0, len(q) - 1):
        for side in (-1, 1):
            p0 = q[a] + side * nv[a] * hw[a]; p1 = q[a + 1] + side * nv[a + 1] * hw[a + 1]
            t0 = max(b[a] + 0.4, hat(*(q[a] + side * nv[a] * (hw[a] + 1.2)))); t1 = max(b[a + 1] + 0.4, hat(*(q[a + 1] + side * nv[a + 1] * (hw[a + 1] + 1.2))))
            if t0 - b[a] > 3.5 or t1 - b[a + 1] > 3.5: continue     # 暗渠·제방 구간은 벽 없음
            A, B_, C, E = (p0[0], b[a], p0[1]), (p1[0], b[a + 1], p1[1]), (p1[0], t1, p1[1]), (p0[0], t0, p0[1])
            for tri in ((A, B_, C), (A, C, E)):
                for v in tri: WALL += [round(float(c), 2) for c in v]
        L0, R0 = q[a] + nv[a] * hw[a], q[a] - nv[a] * hw[a]; L1, R1 = q[a + 1] + nv[a + 1] * hw[a + 1], q[a + 1] - nv[a + 1] * hw[a + 1]
        y0, y1 = b[a] + 0.3, b[a + 1] + 0.3
        for tri in (((*L0,), (*R0,), (*L1,)), ((*R0,), (*R1,), (*L1,))):
            pass
        for (px, pz), y in ((L0, y0), (R0, y0), (L1, y1), (R0, y0), (R1, y1), (L1, y1)):
            WATER += [round(float(px), 2), round(float(y), 2), round(float(pz), 2)]
RIV = np.array(D["river"], float); xs = np.arange(RIV[0, 0], RIV[-1, 0] + 0.1, 4.0); zs = np.interp(xs, RIV[:, 0], RIV[:, 1])
for a in range(len(xs) - 1):   # 본류 수면(폭 24 m, 河川敷보다 0.6 m 낮게)
    for (px, pz) in ((xs[a], zs[a] - 12), (xs[a], zs[a] + 12), (xs[a + 1], zs[a + 1] - 12), (xs[a], zs[a] + 12), (xs[a + 1], zs[a + 1] + 12), (xs[a + 1], zs[a + 1] - 12)):
        WATER += [round(float(px), 2), -1.8, round(float(pz), 2)]

# 고속도로 고가: 상판(상자) + 양쪽 방음벽 + 기둥·머리보. 걷는 길이 아니므로 ROADS가 아닌 별도 자료
HWT = []; HWW = []
def _quad(arr, a, b, c, d):
    for v in (a, b, c, a, c, d): arr += [round(float(t), 2) for t in v]
def _box(arr, cx, cz, ang, hl, hw_, y0, y1):
    ux, uz, nx_, nz_ = math.cos(ang), math.sin(ang), -math.sin(ang), math.cos(ang)
    cs_ = [(cx + sx * hl * ux + sn * hw_ * nx_, cz + sx * hl * uz + sn * hw_ * nz_) for sx, sn in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        (x0, z0), (x1, z1) = cs_[k], cs_[(k + 1) % 4]
        _quad(arr, (x0, y0, z0), (x1, y0, z1), (x1, y1, z1), (x0, y1, z0))
    _quad(arr, *[(x, y1, z) for x, z in cs_]); _quad(arr, *[(x, y0, z) for x, z in cs_[::-1]])
HWY = D.get("highway")
if HWY:
    q = np.array(HWY["pts"]); ht = np.array(HWY["h"]); hw2 = HWY["w"] / 2; dk = HWY["deck"]
    d = np.gradient(q, axis=0); d /= (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9); nv = np.c_[-d[:, 1], d[:, 0]]
    L, Rr = q + nv * hw2, q - nv * hw2
    for a in range(len(q) - 1):
        t0, t1, b0, b1 = ht[a], ht[a + 1], ht[a] - dk, ht[a + 1] - dk
        _quad(HWT, (*[L[a][0]], t0, L[a][1]), (Rr[a][0], t0, Rr[a][1]), (Rr[a + 1][0], t1, Rr[a + 1][1]), (L[a + 1][0], t1, L[a + 1][1]))
        _quad(HWT, (L[a][0], b0, L[a][1]), (L[a + 1][0], b1, L[a + 1][1]), (Rr[a + 1][0], b1, Rr[a + 1][1]), (Rr[a][0], b0, Rr[a][1]))
        for E in (L, Rr):
            _quad(HWT, (E[a][0], b0, E[a][1]), (E[a + 1][0], b1, E[a + 1][1]), (E[a + 1][0], t1, E[a + 1][1]), (E[a][0], t0, E[a][1]))
            _quad(HWW, (E[a][0], t0, E[a][1]), (E[a + 1][0], t1, E[a + 1][1]), (E[a + 1][0], t1 + 2.2, E[a + 1][1]), (E[a][0], t0 + 2.2, E[a][1]))
    for pr in HWY["piers"]:
        if pr.get("legs"):   # 문 모양 기둥: 길 양쪽 다리 + 가로보
            for lg in pr["legs"]: _box(HWT, lg["x"], lg["z"], pr["ang"], 1.2, 1.2, lg["base"] - 1.0, pr["top"] - 1.7)
            _box(HWT, pr["x"], pr["z"], pr["ang"], 1.4, hw2 + 2.8, pr["top"] - 1.8, pr["top"])
            continue
        _box(HWT, pr["x"], pr["z"], pr["ang"], 1.4, 1.4, pr["base"] - 1.0, pr["top"] - 1.4)
        _box(HWT, pr["x"], pr["z"], pr["ang"], 1.3, hw2 * 0.8, pr["top"] - 1.5, pr["top"])
        if pr.get("on") == "비탈":   # 비탈 기둥: 높은 쪽 지면까지 올라오는 계단식 기초
            for k_ in range(3):
                _box(HWT, pr["x"], pr["z"], pr["ang"], 3.4 - k_ * 0.6, 3.4 - k_ * 0.6, pr["base"] - 1.0, pr["base"] + pr["slope"] * (k_ + 1) / 3)
        elif pr.get("on") == "물":   # 물 속 기둥: 물살 가르는 기초
            _box(HWT, pr["x"], pr["z"], pr["ang"], 2.4, 3.0, pr["base"] - 1.0, max(pr["base"] + 1.5, -1.2))

# 강을 건너는 낮은 차도 다리(北口橋·朝霧橋): 상판 두께 1.2 m + 난간 + 강 속 기둥(약 22 m 간격)
for rd in D["roads"]:
    if rd["name"] not in ("北口橋", "朝霧橋") or "h" not in rd: continue
    q = np.array(rd["pts"]); hv = np.array(rd["h"]); cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    rq = []; ss = np.arange(0, cs[-1] + 0.1, 2.0)
    for s_ in ss: rq.append((np.interp(s_, cs, q[:, 0]), np.interp(s_, cs, q[:, 1]), np.interp(s_, cs, hv)))
    rq = np.array(rq); hw_ = rd["w"] / 2
    for a in range(len(rq) - 1):
        (x0, z0, y0), (x1, z1, y1) = rq[a], rq[a + 1]
        if min(y0 - hat(x0, z0), y1 - hat(x1, z1)) < 1.0: continue   # 땅에 붙은 구간은 생략
        ang = math.atan2(z1 - z0, x1 - x0); ln = math.hypot(x1 - x0, z1 - z0) / 2
        _box(HWT, (x0 + x1) / 2, (z0 + z1) / 2, ang, ln, hw_, (y0 + y1) / 2 - 1.2, (y0 + y1) / 2 - 0.05)
        for sd in (-1, 1):
            _box(HWW, (x0 + x1) / 2 - sd * math.sin(ang) * (hw_ - 0.1), (z0 + z1) / 2 + sd * math.cos(ang) * (hw_ - 0.1), ang, ln, 0.08, (y0 + y1) / 2, (y0 + y1) / 2 + 1.1)
    for s_ in np.arange(cs[-1] * 0 + 30, cs[-1], 22.0):
        x_, z_, y_ = np.interp(s_, cs, q[:, 0]), np.interp(s_, cs, q[:, 1]), np.interp(s_, cs, hv)
        if y_ - hat(x_, z_) < 2.0: continue
        dx, dz = q[-1] - q[0]; ang = math.atan2(dz, dx)
        _box(HWT, x_, z_, ang, 0.8, hw_ * 0.7, hat(x_, z_) - 1.0, y_ - 1.2)

# 빈터 보강(v9w): 바닥 색 판 + 주차장·자갈땅 둘레 철망(1.2 m)
FILL_COL = {"parking": 0x9a9ca3, "garden": 0x8a7448, "grass": 0x9dbb7c, "gravel": 0xbdb8ad}
FL = {}; FENCE = []
for f in D.get("fills", []):
    q = np.array(f["poly"]); arr = FL.setdefault(f["kind"], [])
    ys = [hat(x, z) + 0.08 for x, z in q]
    for a, b, c in ((0, 1, 2), (0, 2, 3)):
        for k in (a, b, c): arr += [round(float(q[k][0]), 2), round(float(ys[k]), 2), round(float(q[k][1]), 2)]
    if f["kind"] in ("parking", "gravel"):
        for k in range(4):
            a_, b_ = q[k], q[(k + 1) % 4]; ya, yb = ys[k] - 0.08, ys[(k + 1) % 4] - 0.08
            _quad(FENCE, (a_[0], ya, a_[1]), (b_[0], yb, b_[1]), (b_[0], yb + 1.2, b_[1]), (a_[0], ya + 1.2, a_[1]))
# 비탈 골목 겹친 구조(v9x): 종류별로 평면 다각형을 y0~y1로 밀어올림
LAYER_COL = {"arcade": 0xc9d3d6, "canopy": 0x8fa3a8, "overhang": 0xcfc8b8, "eave": 0x4d4a46, "cpost": 0x6b7275, "wall": 0x9c968a, "step": 0xb3ada2, "deck": 0x7a5a3c, "post": 0x5e4630, "entry": 0x8f8b84, "rail": 0x55595c, "over": 0xa89e8c, "awning": 0xa8665a, "shelter": 0x7f9aa0, "shelter_wall": 0xb9c4c6}
LY = {}
for L in D.get("layers", []):
    LY.setdefault(L["k"], []).append(dict(p=L["p"], y=L["y0"], h=round(L["y1"] - L["y0"], 2)))
for L in D.get("covers", []):   # v9y 비 피하는 덮개
    LY.setdefault("cpost" if L["k"] == "post" else L["k"], []).append(dict(p=L["p"], y=L["y0"], h=round(L["y1"] - L["y0"], 2)))
_have = {json.dumps(L["p"]) for L in D.get("layers", []) if L["k"] == "wall"}
_npod = 0
for b in D["buildings"]:   # v9x: 지형보다 높이 앉은 집(base) 밑을 돌 축대로 채움 — 예전엔 공중에 떠 보였음
    if b.get("base") is None or json.dumps(b["poly"]) in _have: continue
    lo = min(hat(x, z) for x, z in b["poly"])
    if b["base"] - lo > 0.4 and not b["kind"].startswith(("school", "gym", "corridor", "kakedashi")):
        LY.setdefault("wall", []).append(dict(p=b["poly"], y=round(lo - 0.3, 2), h=round(b["base"] - lo + 0.3, 2))); _npod += 1
print("축대 받침 추가", _npod)
LABELS = [("역", 100, -54), ("상점가(아케이드)", 40, -28), ("옛 가도 숙장", -20, 0), ("동쪽 골짜기", 52, 40), ("골짜기 끝 광장", 60, 106),
          ("학교 언덕 구불길", 142, 92), ("벼랑 아래 길", 0, 64), ("윗단 주택지", -10, 128), ("아사기리 고교", 90, 180), ("정문", 91, 124),
          ("서쪽 골짜기", -80, 20), ("강", 0, -172), ("절", -30, -66),
          ("東の谷川(개천)", 62, 20), ("河川敷·잔디 둑", 0, -150), ("주인공 집(후보)", 72, -108), ("樋門", 64, -139), ("옛 가도 돌다리(메이지)", 49, 13), ("역 앞 로터리", 108, -46), ("역 북쪽 출구 계단", 112, -94), ("완만한 지그재그 언덕길", -46, -68), ("선로와 벼랑 사이 길", 20, -77), ("묘지 옆 벼랑 계단", 15, -68), ("묘지", 14, -54), ("마을 신사 돌계단", -129, 74), ("마을 신사 가는 길", -112, 56), ("역참 뒤 막다른 골목", -27, 12), ("ㄱ자로 꺾인 골목", -23, 43), ("등고선 골목(아래)", -10, 76), ("등고선 골목(위)", -10, 99), ("샘으로 내려가는 돌계단", -54, 76), ("윗단 큰길(벼랑 가장자리)", -58, 112), ("골짜기 머리 돌계단", -66, 94), ("계단식 주택가", -10, 128), ("밭", -110, 135), ("농로", -86, 160), ("고속도로 고가", -60, -110), ("역 앞 아케이드", 60, -40)]
LABELS = [(t, x, hat(x, z) + 8, z) for t, x, z in LABELS]
DATA = dict(T=TER, B=BL, R={c: v for c, v in RIB.items()}, routes=RT, labels=LABELS, W=WATER, WL=WALL, HW=HWT, HWW=HWW, FL=FL, FC={k: v for k, v in FILL_COL.items()}, FN=FENCE, LY=LY, LC=LAYER_COL)

HTML = r"""<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>마을 통학로 3D</title>
<style>:root{--bg:#e9e6df;--fg:#222;--panel:rgba(255,255,255,.9)}
@media (prefers-color-scheme:dark){:root{--bg:#1d1d1b;--fg:#eee;--panel:rgba(30,30,28,.9)}}
html,body{margin:0;height:100%;background:var(--bg);color:var(--fg);font:13px/1.45 -apple-system,"Apple SD Gothic Neo",sans-serif;overflow:hidden}
#ui{position:absolute;left:12px;top:12px;max-width:360px;background:var(--panel);padding:10px 12px;border-radius:8px}
#ui h1{font-size:14px;margin:0 0 6px}button{margin:2px 4px 2px 0;font:inherit;padding:3px 8px}
.rt{display:flex;align-items:center;gap:6px;margin:3px 0;cursor:pointer}.rt i{width:14px;height:6px;border-radius:2px;display:inline-block}
.rt.on{font-weight:700}#hud{position:absolute;right:12px;bottom:12px;background:var(--panel);padding:6px 10px;border-radius:8px;display:none}
small{opacity:.75}</style></head><body>
<div id="ui"><h1>__VER__ 마을 — 오늘은 어느 길로 갈까</h1>
<div id="list"></div>
<div style="margin-top:6px"><button id="walk">▶ 걷기</button><button id="stop">■ 멈춤</button>
 속도 <select id="spd"><option>1</option><option>2</option><option selected>4</option><option>8</option></select>배</div>
<div style="margin-top:4px"><button data-v="bird">조감</button><button data-v="valley">골짜기</button><button data-v="east">동쪽 언덕</button><button data-v="school">학교</button><button data-v="creek">개천</button><button data-v="riverbed">河川敷</button><button data-v="ishibashi">돌다리 밑</button><button data-v="station">역 앞</button><button data-v="levee">둑·아사기리 다리</button><button data-v="cliffA">벼랑 A·절</button><button data-v="westv">서쪽 골짜기·신사</button><button data-v="chudan">가운데 단 골목</button><button data-v="cliffB">벼랑 B</button><button data-v="upper">윗단</button><button data-v="hwunder">고가 밑</button><button data-v="hwriver">강가 두 다리</button><button data-v="hwslope">비탈 위 고가</button><button data-v="hwvalley">골짜기에서 올려다보기</button></div>
<small>길을 누르면 그 길만 강조. 걷기 = 눈높이 1.5 m, 마우스로 고개 돌리기 가능(멈춤 후 회전)</small></div>
<div id="hud"></div>
<script type="importmap">{"imports":{"three":"https://cdn.jsdelivr.net/npm/three@0.160.0/build/three.module.js","three/addons/":"https://cdn.jsdelivr.net/npm/three@0.160.0/examples/jsm/"}}</script>
<script type="module">
import * as THREE from "three"; import {OrbitControls} from "three/addons/controls/OrbitControls.js";
const D = __DATA__;
const R = new THREE.WebGLRenderer({antialias:true}); R.setPixelRatio(Math.min(devicePixelRatio,2)); R.setSize(innerWidth,innerHeight); R.shadowMap.enabled=true; document.body.appendChild(R.domElement);
const scene = new THREE.Scene(); scene.background = new THREE.Color(0xcfdbe6); scene.fog = new THREE.Fog(0xcfdbe6, 220, 700);
const cam = new THREE.PerspectiveCamera(50, innerWidth/innerHeight, 0.3, 3000);
const ctl = new OrbitControls(cam, R.domElement); ctl.enableDamping = true;
scene.add(new THREE.HemisphereLight(0xffffff, 0x8a8370, 0.95));
const sun = new THREE.DirectionalLight(0xfff3dd, 1.5); sun.position.set(-80, 160, 220); sun.target.position.set(0,10,20);
sun.castShadow=true; sun.shadow.bias=-0.0006; sun.shadow.normalBias=0.5; sun.shadow.mapSize.set(4096,4096); Object.assign(sun.shadow.camera,{left:-260,right:260,top:260,bottom:-260,near:10,far:800}); scene.add(sun,sun.target);
// 지형
const T=D.T, g=new THREE.PlaneGeometry((T.nx-1)*T.st,(T.nz-1)*T.st,T.nx-1,T.nz-1); g.rotateX(-Math.PI/2);
const pos=g.attributes.position, col=[];
for(let j=0;j<T.nz;j++)for(let i=0;i<T.nx;i++){const k=j*T.nx+i,h=T.h[k]; pos.setXYZ(k,T.x0+i*T.st,h,T.z0+j*T.st);
  if(h<-2.5) col.push(0.45,0.58,0.66); else if(h<0) col.push(0.50,0.62,0.42); else {const t=Math.min(1,Math.max(0,h/28)); col.push(0.62-0.1*t,0.66-0.04*t,0.52-0.08*t);} }
g.setAttribute("color",new THREE.Float32BufferAttribute(col,3)); g.computeVertexNormals();
const terr=new THREE.Mesh(g,new THREE.MeshLambertMaterial({vertexColors:true})); terr.receiveShadow=true; scene.add(terr);
const hAt=(x,z)=>{const i=Math.max(0,Math.min(T.nx-1,Math.round((x-T.x0)/T.st))), j=Math.max(0,Math.min(T.nz-1,Math.round((z-T.z0)/T.st))); return T.h[j*T.nx+i];};
// 길
for(const [c,arr] of Object.entries(D.R)){ const gg=new THREE.BufferGeometry(); gg.setAttribute("position",new THREE.Float32BufferAttribute(arr,3)); gg.computeVertexNormals();
  const m=new THREE.Mesh(gg,new THREE.MeshLambertMaterial({color:c,side:THREE.DoubleSide})); m.receiveShadow=true; scene.add(m); }
// 물: 개천 수면·호안(콘크리트), 본류 수면
{ const gw=new THREE.BufferGeometry(); gw.setAttribute("position",new THREE.Float32BufferAttribute(D.W,3)); gw.computeVertexNormals();
  scene.add(new THREE.Mesh(gw,new THREE.MeshLambertMaterial({color:0x4f86a8,transparent:true,opacity:0.85,side:THREE.DoubleSide})));
  const gl=new THREE.BufferGeometry(); gl.setAttribute("position",new THREE.Float32BufferAttribute(D.WL,3)); gl.computeVertexNormals();
  const wl=new THREE.Mesh(gl,new THREE.MeshLambertMaterial({color:0xa9a59a,side:THREE.DoubleSide})); wl.receiveShadow=true; scene.add(wl); }
// 건물 (평면 다각형을 base부터 h만큼 밀어올림)
const ERA={edo:0x6e5a45,meiji:0x7d6a52,taisho:0x8c7d6b,s25:0x9a9184,s30:0xa59c8e,s35:0xb0a898,s40:0xbab4a6,s45:0xc4bfb3,s50:0xcdc9be,s55:0xd5d2c8,s60:0xdcdad2,h:0xe4e2dc};
const SCH=/^(school|gym|corridor)/;
for(const b of D.B){ const sh=new THREE.Shape(b.p.map(([x,z])=>new THREE.Vector2(x,-z)));
  const ge=new THREE.ExtrudeGeometry(sh,{depth:b.h,bevelEnabled:false}); ge.rotateX(-Math.PI/2); ge.translate(0,b.y,0);
  const m=new THREE.Mesh(ge,new THREE.MeshLambertMaterial({color:SCH.test(b.k)?0xf1efe8:(ERA[b.e]||0xbbbbbb)})); m.castShadow=m.receiveShadow=true; scene.add(m); }
// 고속도로 고가(상판·기둥은 그림자를 드리움, 방음벽은 반투명)
if(D.HW&&D.HW.length){ const g=new THREE.BufferGeometry(); g.setAttribute("position",new THREE.Float32BufferAttribute(D.HW,3)); g.computeVertexNormals();
  const m=new THREE.Mesh(g,new THREE.MeshLambertMaterial({color:0xb4b2ad,side:THREE.DoubleSide})); m.castShadow=m.receiveShadow=true; scene.add(m);
  const g2=new THREE.BufferGeometry(); g2.setAttribute("position",new THREE.Float32BufferAttribute(D.HWW,3)); g2.computeVertexNormals();
  const w=new THREE.Mesh(g2,new THREE.MeshLambertMaterial({color:0x9fb3b8,side:THREE.DoubleSide,transparent:true,opacity:0.75})); w.castShadow=true; scene.add(w); }
// 빈터 보강: 바닥판 + 철망
for(const [k,arr] of Object.entries(D.FL||{})){ const g=new THREE.BufferGeometry(); g.setAttribute("position",new THREE.Float32BufferAttribute(arr,3)); g.computeVertexNormals();
  const m=new THREE.Mesh(g,new THREE.MeshLambertMaterial({color:D.FC[k],side:THREE.DoubleSide,polygonOffset:true,polygonOffsetFactor:-2})); m.receiveShadow=true; scene.add(m); }
if(D.FN&&D.FN.length){ const g=new THREE.BufferGeometry(); g.setAttribute("position",new THREE.Float32BufferAttribute(D.FN,3)); g.computeVertexNormals();
  scene.add(new THREE.Mesh(g,new THREE.MeshLambertMaterial({color:0x6f7a72,side:THREE.DoubleSide,transparent:true,opacity:0.45}))); }
// 비탈 골목 겹친 구조
for(const [k,arr] of Object.entries(D.LY||{})){ const mat=new THREE.MeshLambertMaterial({color:D.LC[k]||0x999999});
  for(const b of arr){ if(b.h<=0.01) continue; const sh=new THREE.Shape(b.p.map(([x,z])=>new THREE.Vector2(x,-z)));
    const ge=new THREE.ExtrudeGeometry(sh,{depth:b.h,bevelEnabled:false}); ge.rotateX(-Math.PI/2); ge.translate(0,b.y,0);
    const m=new THREE.Mesh(ge,mat); m.castShadow=m.receiveShadow=true; scene.add(m); } }
// 통학로 갈래
const COL=["#d6452b","#2b6fd6","#2a9d4b","#a05bd6","#e09a1a","#1aa3a3","#7a5230","#d63b8f","#5a6b7a"]; const lines=[];
D.routes.forEach((r,i)=>{ const v=r.pts.map(([x,y,z])=>new THREE.Vector3(x,y+0.6+i*0.15,z));
  const tube=new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(v,false,"centripetal",0),Math.max(64,v.length*2),0.45,6,false),new THREE.MeshBasicMaterial({color:COL[i%9]}));
  scene.add(tube); lines.push(tube);
  const el=document.createElement("div"); el.className="rt"; el.innerHTML=`<i style="background:${COL[i%9]}"></i><span><b>${i+1}. ${r.key}</b> · ${r.len} m · ${r.min}분 · 계단 ${r.stairs} m · +${r.up}/−${r.down} m<br><small>${r.desc}</small></span>`;
  el.onclick=()=>pick(i); document.getElementById("list").appendChild(el); });
let cur=0; const pick=i=>{cur=i; lines.forEach((l,k)=>{l.material.transparent=k!==i; l.material.opacity=k===i?1:0.25;}); document.querySelectorAll(".rt").forEach((e,k)=>e.classList.toggle("on",k===i));}; pick(0);
// 라벨
const LBL=[]; for(const [t,x,y,z] of D.labels){ const c=document.createElement("canvas"),s=c.getContext("2d"); c.width=512;c.height=96; s.font="bold 40px Apple SD Gothic Neo, sans-serif";
  const w=s.measureText(t).width; s.fillStyle="rgba(255,255,255,.85)"; s.fillRect(0,0,w+24,60); s.fillStyle="#222"; s.fillText(t,12,44);
  const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:new THREE.CanvasTexture(c),depthTest:false})); sp.scale.set(30,5.6,1); sp.center.set(0.1,0.5); sp.position.set(x,y,z); scene.add(sp); LBL.push(sp); }
// 시점
const V={bird:[[230,190,-150],[40,10,40]], valley:[[50,14,-5],[58,20,110]], east:[[180,40,40],[140,20,95]], school:[[91,30,95],[91,28,180]], creek:[[45,9,-20],[60,8,40]], riverbed:[[40,1,-150],[-20,1,-152]], ishibashi:[[44,8.5,30],[50,11,10]], station:[[150,60,-30],[104,4,-70]], levee:[[-40,14,-118],[-100,3,-165]], cliffA:[[-75,9,-96],[0,4,-72]], westv:[[-80,22,-40],[-100,10,50]], chudan:[[-60,55,40],[-22,12,24]], cliffB:[[70,60,40],[-15,18,90]], upper:[[-20,70,40],[-45,26,125]], hwunder:[[-60,2.3,-95],[-90,10,-80]], hwriver:[[-30,0.8,-156],[-92,9,-184]], hwslope:[[-40,45,-110],[-115,10,-20]], hwvalley:[[-90,5.2,-15],[-92,13,-45]]};
const go=k=>{walking=false; const [p,t]=V[k]; cam.position.set(...p); ctl.target.set(...t); ctl.update();};
// 걷기
let walking=false, s=0, path=null, cum=null; const hud=document.getElementById("hud");
function prep(){ const p=D.routes[cur].pts.map(([x,y,z])=>new THREE.Vector3(x,y,z)); const c=[0]; for(let i=1;i<p.length;i++) c.push(c[i-1]+Math.hypot(p[i].x-p[i-1].x,p[i].z-p[i-1].z)); path=p; cum=c; }
function at(d){ let i=1; while(i<cum.length-1&&cum[i]<d) i++; const t=Math.min(1,Math.max(0,(d-cum[i-1])/Math.max(1e-6,cum[i]-cum[i-1]))); return path[i-1].clone().lerp(path[i],t); }
document.getElementById("walk").onclick=()=>{ prep(); s=0; walking=true; hud.style.display="block"; };
document.getElementById("stop").onclick=()=>{ walking=false; };
document.querySelectorAll("[data-v]").forEach(b=>b.onclick=()=>go(b.dataset.v)); go("bird");
// 사진 모드: #photo=x,y,z,tx,ty,tz[,fov] — 눈높이 사진용. 패널·라벨·경로선 숨김
let photo=false; const ph=()=>{ const m=location.hash.match(/photo=([-\d.,]+)/); if(!m) return; const v=m[1].split(",").map(Number); photo=true; walking=false;
  cam.position.set(v[0],v[1],v[2]); ctl.target.set(v[3],v[4],v[5]); cam.fov=v[6]||62; cam.updateProjectionMatrix(); ctl.update(); document.getElementById("ui").style.display="none"; };
addEventListener("hashchange",ph); ph();
addEventListener("resize",()=>{cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix();R.setSize(innerWidth,innerHeight);});
let last=performance.now();
(function loop(now){ requestAnimationFrame(loop); const dt=Math.min(0.1,(now-last)/1000); last=now;
  if(walking&&path){ const sp=1.3*(+document.getElementById("spd").value); s+=sp*dt; const L=cum[cum.length-1]; if(s>=L){s=L; walking=false;}
    const p=at(s), q=at(Math.min(L,s+7)); const eye=p.clone(); eye.y+=1.5; cam.position.copy(eye); const tg=q.clone(); tg.y+=1.3; ctl.target.copy(tg);
    hud.textContent=`${D.routes[cur].key} · ${Math.round(s)} / ${Math.round(L)} m · 높이 ${p.y.toFixed(1)} m · ${(s/1.3/60).toFixed(1)}분째`; }
  lines.forEach(l=>l.visible=!walking&&!photo);
  ctl.update(); for(const l of LBL) l.visible=!photo&&l.position.distanceTo(cam.position)>30; R.render(scene,cam); })(last);
</script></body></html>"""
html = HTML.replace("__DATA__", json.dumps(DATA, ensure_ascii=False, separators=(",", ":"))).replace("__VER__", VER)
open(f"{OUT}/town_{VER}_3d.html", "w").write(html)
print("saved", f"{OUT}/town_{VER}_3d.html", f"{len(html)/1e6:.1f} MB", "buildings", len(BL))
