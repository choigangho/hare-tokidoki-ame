"""v10 플레이 구역(사용자가 그린 고리 모양) 손설계: 길·계단·건너기·관통·지하·중첩 스팟·필지·경계.

좌표: x 동(+), y 북(+), z 높이(m). geo.py 의 지형을 씀. 결정적(무작위 없음, 고정 수열).
요소 id 규칙
  LN  : 길(등고선 골목 L12·L17·L22·L26·L6·LC, 旧街道 K, 광장·상점길 등)
  CN  : 길과 길을 잇는 것(계단 S*, 관통 T*, 굴 X*/U*, 다리 B*, 지붕 ROOF, 이음 *)
  XP  : 중첩 스팟용 손으로 찍은 3D 길(indoor 건물 안 / ustair 지하 계단 / tunnel / stair / shortcut 비공식 지름길)
  BLD : 특별 건물(관통 건물·스팟 건물). 일반 집은 LOTS.
  노드 이름: '길@x'(x 반올림), 'SANDO@y..', 학교 노드 이름, 가상 노드 'M1:kiri_back' 같은 것.
이 파일은 설계 데이터 + 배치. 내보내기·3D 검사·빈 땅 채우기는 world.py.
"""
import math, json, heapq
from geo import (W, H, yc, ground, y_at, y_at_s, RAIL_Y, shift, TORII, STAIRS_END, SDIR, EYE,
                 obb, sat, in_poly, seg_dist)
# 참도는 경내 정면으로 곧게(남→북 직선). 도리이를 경내 축(x 113)에 두고, 학교 시선은 옥상 기준(world.py EYE3).
TORII = (113.0, 187.0); SDIR = (0.0, -1.0)

# ------------------------------------------------------------ 0. 사용자가 그린 경계
P = [(95, 232), (75.5, 230), (74.6, 199), (80.6, 187), (91.7, 180), (96, 175.6), (102.8, 153), (108, 131),
     (113, 97), (120, 85), (131, 69.7), (142, 51), (151.4, 28.7), (172.8, 18.4), (201.8, 14.2), (230.8, 16.7),
     (251.3, 12.5), (275, 12.5), (295.7, 14.2), (299, 28.7), (288.9, 37), (283.8, 51), (282, 69.7), (261.6, 73),
     (254.7, 86.8), (256.4, 105.5), (251.3, 132.9), (236, 138.9), (220.6, 151.7), (207, 167), (198.4, 174.7),
     (172.8, 175.6), (147, 180.7), (133.5, 185.8), (128.4, 196), (130, 216.6), (136, 226.8), (135, 232)]
def inside(p): return in_poly(p, P)

# ------------------------------------------------------------ 1. 길(lane)
LN = {}      # id -> dict(name, kind, w, pts[(x,y,z)], play=(a,b) 플레이 구간 x)
def wob(x, z): return 0.9 * math.sin(x / 9.0 + z) + 0.5 * math.sin(x / 3.7 + 2 * z)
def contour(i, name, z, play, full=(0, W), w=2.2, north=True):
    xs = [full[0] + k * 3 for k in range(int((full[1] - full[0]) / 3) + 1)]
    f = y_at if north else y_at_s
    LN[i] = dict(name=name, kind="lane", w=w, z=z, north=north, play=play,
                 pts=[(x, f(x, z), z) for x in xs])   # 등고선 그대로(휨의 이유 = 땅의 능선·골짜기·잔주름). 예전 wob(손 흔들림 ±1.4 m)은 이유 없는 꿈틀거림이라 뺌(2026-12-09)
def poly_lane(i, name, kind, w, pts, play=None):
    LN[i] = dict(name=name, kind=kind, w=w, pts=pts, play=play or (min(p[0] for p in pts), max(p[0] for p in pts)))

contour("L26", "등고선 골목 +26 (上の段)", 26, (97, 198), w=1.6)   # 위로 갈수록 옛 길 = 좁음(감천마을 느낌)
contour("L22", "등고선 골목 +22 (中の段)", 22, (100, 214), w=1.8)
contour("L17", "등고선 골목 +17 (下の段)", 17, (104, 236), w=2.0)
contour("L12", "등고선 골목 +12 (線路上の道)", 12, (108, 240), w=2.6)
contour("L6", "線路下の段 +6 (擁壁 위 뒷골목)", 6.0, (147, 175), full=(144, 178), w=1.6)
contour("LC", "川沿いの道 (북쪽 둑)", 1.5, (112, 198), w=2.6)
contour("K", "旧街道", 2.0, (114, 256), w=4.0, north=False)
contour("S6L", "南斜面の路地 +6", 6.0, (140, 205), w=2.0, north=False)

def _interp(pts, x):
    for a, b in zip(pts, pts[1:]):
        lo, hi = min(a[0], b[0]), max(a[0], b[0])
        if lo <= x <= hi and hi > lo:
            t = (x - a[0]) / (b[0] - a[0]); return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))
    return min(pts, key=lambda p: abs(p[0] - x))
def lane_y(i, x): return _interp(LN[i]["pts"], x)[1]
def lane_pt(i, x):
    l = LN[i]
    if "z" in l: return (x, lane_y(i, x), l["z"])
    return _interp(l["pts"], x)
Y = lane_y

# 참배 돌계단(신사 축 = 학교 창 시선 통로). 골목과 만나는 곳은 계단참(골목 높이).
SANDO_TOP = (TORII[0], TORII[1], ground(*TORII))
SANDO_BOT = (STAIRS_END[0], STAIRS_END[1], 2.4)
def sando_at_y(y):
    s = (TORII[1] - y) / -SDIR[1]; return (TORII[0] + SDIR[0] * s, y)
def sando_x_on(lane):
    best = None
    for k in range(400):
        y = TORII[1] - k * 0.25; x, _ = sando_at_y(y)
        if y < STAIRS_END[1]: break
        d = abs(lane_y(lane, x) - y)
        if best is None or d < best[0]: best = (d, x)
    return best[1] if best and best[0] < 1.0 else None
# 돌계단은 +26 골목 → 도리이 마지막 오르막 하나뿐. 아래쪽 옛 참도 자리는 집·골목으로 메움(시선은 지붕 높이 제한으로 지킴).
SANDO_LANDINGS = [SANDO_TOP, (sando_x_on("L26"), lane_y("L26", sando_x_on("L26")), LN["L26"]["z"])]
SANDO_L26 = SANDO_LANDINGS[1]
poly_lane("SANDO", "参道 石段 (+26 골목 → 도리이, 마지막 오르막)", "sando", 3.6, SANDO_LANDINGS)
def sando_pt(y):
    """돌계단 위 y 지점의 (x, y, z)."""
    pts = LN["SANDO"]["pts"]
    for a, b in zip(pts, pts[1:]):
        if b[1] <= y <= a[1]:
            t = (a[1] - y) / (a[1] - b[1]); return (a[0] + (b[0] - a[0]) * t, y, a[2] + (b[2] - a[2]) * t)
    return pts[-1]

# 걸을 수 있는 돌계단은 두 토막뿐(나머지는 보이기만 함 → 한 계단으로 위아래를 꿰뚫는 지름길 금지)
#   위: +26 계단참 → 도리이 (메인 동선 마지막)
#   중간: 茶屋 2F 옆문·석축 틈(y≈147) → +22 계단참   (밑에서는 茶屋를 지나야만 올라탐)
#   아래(개울 → +17 → y147): 崩れた旧参道 立入禁止 / +22 → +26: 石段修理中 비계·시트
SANDO_WALK = [(round(SANDO_L26[1], 1), TORII[1])]
def sando_walkable(y0, y1):
    lo, hi = min(y0, y1), max(y0, y1)
    return any(a - 0.05 <= lo and hi <= b + 0.05 for a, b in SANDO_WALK)

# 아래쪽(개울·역)
PLZ_Y = lambda x: yc(x) + 1.0
poly_lane("PLAZA", "暗渠の広場 (개울을 덮은 광장)", "plaza", 9.0, [(198, PLZ_Y(198), 1.8), (218, PLZ_Y(218), 1.8), (238, PLZ_Y(238), 1.8)], play=(199, 238))
poly_lane("SHOP", "坂の商店街 (지붕 없는 비탈 상점길)", "shop", 5.0, [(220, PLZ_Y(220) + 5, 1.8), (228, 94.5, 3.2), (236, 98.0, 4.6), (244, 101.0, 6.0)])
poly_lane("SQ", "駅前広場", "plaza", 7.0, [(242, 101.5, 6.0), (256, 102.5, 6.0)], play=(243, 256))
poly_lane("L5", "横丁 (상점길→철도 밑 굴)", "lane", 2.0, [(229, 95.5, 3.5), (216, 98.8, 4.6), (203, 100.4, 5.0), (198, 100.0, 5.0)], play=(199, 229))
poly_lane("GAKKO", "学校坂 (돌계단 섞인 비탈길)", "stair", 4.0, [(205, y_at_s(205, 2) - 2.0, 2.0), (209.5, 69.5, 4.8), (214, 65, 7.6)])
poly_lane("TAKE", "竹林の石段", "stair", 1.8, [(146, y_at_s(146, 2), 2.0), (149, y_at_s(149, 6), 6.0), (157, 58, 9.0), (165, 49, 12.0)])
poly_lane("URA", "裏参道 (서쪽 흙길)", "stair", 1.6, [(97, y_at(97, 26), 26.0), (94.5, 182 + shift(94.5, 28.5), 28.5), (93, 192, 31.0)], play=(93, 97))  # x 가 한쪽으로만 줄어야 URA@93 = 꼭대기

# ------------------------------------------------------------ 2. 학교 노드·가상 노드
SCHOOL = {  # 노드 -> (x, y, z)
    "正門": (214, 64.5, 8.0), "特1F": (200, 56, 9.0), "特2F": (200, 56, 12.4), "特3F 地学室": (210, 58, 15.8), "特屋上": (200, 56, 19.2),
    "本1F": (200, 29, 12.0), "本2F": (200, 29, 15.6), "本3F": (200, 29, 19.2), "本4F": (200, 29, 22.8),
    "部室棟": (168, 41, 12.0), "体育館": (262, 27, 12.0), "管理棟": (265, 56, 9.0), "ボイラー室": (196, 60, 5.6), "KEI": (113, 205, 31.0)}
VNODE = {}   # 가상 노드(스팟 안 갈림점) -> (x, y, z)

def ept(e):
    """끝점 표기 -> (노드 이름, (x,y,z)).  ('L12', x) / ('@이름', 0) / ('SANDOY', y) / ('SANDO', 999|0) / (학교 노드, 0)"""
    k, v = e
    if k == "SANDO": p = SANDO_TOP if v == 999 else SANDO_BOT; return (f"SANDO@y{round(p[1])}", p)
    if k == "SANDOY": p = sando_pt(v); return (f"SANDO@y{round(v)}", p)
    if k.startswith("@"): return (k[1:], VNODE[k[1:]])
    if k in SCHOOL: return (k, SCHOOL[k])
    return (f"{k}@{round(v)}", lane_pt(k, v))

# ------------------------------------------------------------ 3. 잇는 것(connector)
# kind: stair 계단골목 / through 관통 건물 / tunnel 굴·지하 / bridge 다리·육교 / station 역 / roof 지붕 타기 / lane 이음
CN = []
def con(i, kind, a, b, name, w=1.4, mid=None, note="", oneway=False, lay=None):
    """lay = 집·路地 배치용 옛 선(길 모양을 바꿔도 둘레 집이 밀리지 않게, SURF_KEEP 와 같은 까닭). (끝 a, 끝 b, 가운데 점들)"""
    CN.append(dict(id=i, kind=kind, a=a, b=b, name=name, w=w, mid=mid or [], note=note, oneway=oneway, lay=lay))
def _lay(c):
    """배치용 선(2D): lay 가 있으면 그것, 없으면 실제 길."""
    if c.get("lay"):
        a, b, mid = c["lay"][:3]; return [ept(a)[1][:2]] + [m[:2] for m in mid] + [ept(b)[1][:2]]
    return [ept(c["a"])[1][:2]] + [m[:2] for m in c["mid"]] + [ept(c["b"])[1][:2]]
con("S1", "stair", ("L12", 130), ("L17", 126), "階段路地 S1 (빨래 줄·화분) — X1 육교와 엇갈리게 동쪽으로", 1.4)
con("S2", "stair", ("L12", 206), ("L17", 210), "階段路地 S2 (고양이 계단)", 1.6)
con("S3", "stair", ("L12", 231), ("L17", 227), "階段路地 S3 (폭 1.2 m 틈새 계단)", 1.2)
con("T2", "through", ("L12", 198), ("L17", 198), "T2 坂の上アパート 共用階段 (1F→3F 뒷문)", 2.0)
con("S4", "stair", ("L17", 167), ("L22", 171), "階段路地 S4 (석축 사이)", 1.4)
con("T3", "through", ("L17", 195), ("L22", 195), "T3 旧旅館 はなれ廊下 (T2 바로 위, 복도 따라 오름)", 2.0)
con("S6", "stair", ("L22", 108), ("L26", 104), "階段路地 S6 (이끼 돌계단)", 1.2)
con("T4", "through", ("L22", 160), ("L26", 160), "T4 古書と珈琲 二階 (1F 책방 → 2F 찻집 → 윗길)", 2.0)
con("S7", "stair", ("L22", 186), ("L26", 190), "階段路地 S7 (빨간 난간)", 1.5)
con("S8", "stair", ("LC", 160), ("L6", 163), "階段路地 S8 (개울 → 擁壁 위)", 1.4)
# 철도 건너기
# X1 跨線橋(2026-12-11 기차 스레드 PR 46: 레일 +9.0, 디젤 기동차 → 상판 밑 13.4 이상): 개울길에서 H109·H110 사이 6.6 m 틈에
# 접이 철계단 두 단(1.5 → 7.7 → 13.9, 단 0.19·디딤 0.31, 층계참 1.2 m) → 13.9 상판이 선로 위로 북쪽 → 차량 한계(중심 + 1.4) 밖에서 곧게 내려 +12 골목.
# 시골 역 근처 跨線橋 꼴: 녹슨 철골 기둥·디딤판, 선로 위 구간은 키 높은 가림판(투석·감전 방지 판).
con("X1", "bridge", ("LC", 113), ("L12", 111), "X1 跨線橋 (녹슨 철계단 육교: 접이 계단 → 선로 위 상판 → +12)", 1.2,
    mid=[(113.0, 102.6, 1.5), (113.0, 103.2, 1.5), (113.0, 113.5, 7.7), (113.0, 114.7, 7.7), (111.6, 114.7, 7.7), (111.6, 113.5, 7.7),
         (111.6, 103.2, 13.9), (111.6, 102.2, 13.9), (110.2, 102.2, 13.9), (110.2, 121.6, 13.9), (110.6, 124.8, 12.0)],
    lay=(("LC", 113), ("L12", 111), [], 1.6))
# X2(2026-12-11 기차 스레드: 레일 +9.0·노반 8.45 → 선로 띠(중심 ±3) 밑에선 굴이 평평해야 함 — 전엔 선로 밑에서 오르기 시작해 천장이 노반을 뚫음):
# 선로 띠 북쪽(y 119.6)까지 +6.2 로 평평 → 동쪽으로 꺾어 둑 속 계단(P020 집 앞까지) → 북쪽으로 꺾어 +12 골목(x 162.4).
con("X2", "tunnel", ("L6", 154), ("L12", 162), "X2 ガード下 (높이 1.9 m 굴 → 선로 둑 속 꺾인 계단)", 2.0,
    mid=[(154, 110.0, 6.0), (154, 119.6, 6.2), (154.6, 120.6, 6.2), (162.0, 120.6, 10.3), (162.4, 121.2, 10.3), (162.4, 123.2, 11.6)],
    lay=(("L6", 154), ("L12", 154), [(154, 110.0, 6.0), (154, 116.0, 6.2), (156.5, 116.3, 7.6), (156.5, 122.2 + shift(156.5, 12), 11.0)], 2.0))
con("X4", "tunnel", ("L5", 203), ("L12", 213), "X4 ねずみ穴 (높이 1.5 m 굴 → 선로 둑 속 꺾인 계단)", 1.4,
    mid=[(203, 107.0, 5.0), (203, 113.5, 5.3), (205, 115.0, 6.4), (211, 115.6 + shift(211, 12), 10.4)])
con("X5", "station", ("SQ", 246), ("L12", 240), "X5 朝霧駅 자유통로 (南口 → 선로 위 → 北口)", 3.0)
# 개울 건너기·광장
con("B1", "bridge", ("LC", 130), ("K", 130), "B1 石橋", 2.4)
con("B2", "bridge", ("LC", 159), ("K", 159), "B2 沈下橋 (난간 없는 판 다리)", 1.6)
con("PK", "stair", ("PLAZA", 222), ("K", 222), "광장 남쪽 계단 (旧街道로)", 6.0)
VNODE["M1:kiri_back"] = (227.5, yc(227.5) + 1.0, -0.8)
con("U1", "tunnel", ("K", 200), ("@M1:kiri_back", 0), "U1 暗渠 (개울 덮개 밑 선반길) → 霧屋 뒷문", 1.4,
    mid=[(200, 78.2, 2.0), (200, yc(200) - 1.5, -0.8), (226, yc(226) + 1.0, -0.8)])   # 78.2 = K 남쪽 가장자리 + 1.1(입구가 K 길·측구 위에 걸치지 않게, 2026-12-09 사용자)
con("LP", "stair", ("L5", 199), ("PLAZA", 202), "横丁 끝 → 광장 계단", 1.6)
con("LCP", "lane", ("LC", 198), ("PLAZA", 199), "川沿いの道 → 광장", 2.6)
con("SP", "lane", ("SHOP", 220), ("PLAZA", 220), "상점길 아래 끝 = 광장", 5.0)
con("L5S", "lane", ("L5", 229), ("SHOP", 228), "横丁 → 상점길", 2.0)
con("SSQ", "lane", ("SHOP", 244), ("SQ", 243), "상점길 위 끝 = 역 앞", 5.0)
# 남쪽
con("TK", "lane", ("TAKE", 146), ("K", 146), "竹林の石段 아래 끝", 1.8)
con("TS", "lane", ("TAKE", 149), ("S6L", 149), "竹林の石段 ↔ 南斜面の路地", 1.8)
con("GK", "lane", ("GAKKO", 205), ("K", 205), "学校坂 ↔ 旧街道", 4.0)
con("GS", "lane", ("GAKKO", 209.5), ("S6L", 205), "学校坂 ↔ 南斜面の路地", 2.0)
# 신사
con("SK", "lane", ("SANDO", 999), ("KEI", 0), "도리이 → 경내", 3.6, mid=[(113, 188.2, 29.39), (113, 190.6, 31.0)])   # 二の鳥居 밑 평지 1.2 m → 돌계단 8단(1.6 m) → 下の段 마당 높이로 평평(전엔 18 m 내내 비탈)
con("UK", "lane", ("URA", 93), ("KEI", 0), "裏参道 쪽문 (경내 안에서만 빗장을 열 수 있음 → 갈 때는 막힘, 돌아올 때 지름길)", 1.6, mid=[(96, 204, 31.0), (104, 205.5, 31.0)], oneway=True)
con("UL", "lane", ("URA", 97), ("L26", 97), "裏参道 ↔ +26 골목 서쪽 끝", 1.6)

# ------------------------------------------------------------ 4. 중첩 스팟 (손으로 찍은 3D 길)
# 한 스팟 안에 ①그냥 길 ②오르막(계단·비탈) ③지하(굴·지하 계단) ④건물 관통(안 계단 → 위 출입구) ⑤비공식 지름길
# 이 다섯이 겹치게. kind: indoor / ustair / tunnel / stair / shortcut(how=어떻게)
XP = []
def xp(i, kind, name, pts, a, b, spot, w=1.2, host=None, how=None, clear=None, oneway=False):
    XP.append(dict(id=i, kind=kind, name=name, pts=[tuple(round(v, 2) for v in p) for p in pts], a=a, b=b, spot=spot,
                   w=w, host=host, how=how, clear=clear or {"indoor": 2.4, "ustair": 2.2, "tunnel": 2.0}.get(kind), oneway=oneway))
BLD = []     # 특별 건물: id, name, poly, z0, top, floors, role
def bld(i, name, c, w, d, z0, floors, role="through", ang=0.0, top=None, fh=2.9):
    u = (math.cos(ang), math.sin(ang))
    BLD.append(dict(id=i, name=name, poly=obb(c, u, w, d), c=c, z0=z0, floors=floors, top=top if top is not None else z0 + floors * fh + 0.6, role=role))
def edge_line(l, x0, x1, pad, up=True):
    """골목 l 을 따라 [x0,x1] 구간의 곧은 벽선(앞면). 골목이 그 선을 넘지 않게 pad 만큼 띄움. up=True 면 골목 북쪽(위)에 붙는 면."""
    y0, y1 = Y(l, x0), Y(l, x1); dev = 0.0
    for k in range(1, 8):
        x = x0 + (x1 - x0) * k / 8; yl = y0 + (y1 - y0) * k / 8; d = Y(l, x) - yl
        dev = max(dev, d if up else -d)
    o = (dev + pad) * (1 if up else -1)
    return (x0, y0 + o), (x1, y1 + o)
def bld_between(i, name, x0, x1, la, lb, pa, pb, z0, floors, role="through", top=None, fh=2.9, depth=None, rect=None):
    """아래 골목 la 와 위 골목 lb 사이에 끼운 건물(pa·pb = 골목 중심선에서 벽까지).
    앞·뒷면이 각 골목과 나란한 사각형 → 능선·골짜기로 휜 골목에 맞춰 앉음. depth 가 있으면 앞면에서 그만큼만."""
    (ax, ay), (bx, by) = edge_line(la, x0, x1, pa, up=True)
    if lb is not None:
        (cx0, cy0), (cx1, cy1) = edge_line(lb, x0, x1, pb, up=False)
    else:
        cy0, cy1 = ay + depth, by + depth
    if depth: cy0, cy1 = min(cy0, ay + depth), min(cy1, by + depth)
    poly = [(x0, ay), (x1, by), (x1, cy1), (x0, cy0)]
    lot = None
    if rect is not None:   # 직사각형(사용자 2026-12-10: 평행사변형 アパート 부자연) — 비스듬한 땅의 세모는 앞·뒤 마당. rect = 뒤 마당 여유(m)
        lot = [tuple(round(v, 2) for v in q) for q in poly]          # 땅(필지)은 그대로: 작은 집·틈길 배치가 안 바뀌게(world.occ_mask)
        y0_, y1_ = max(ay, by), min(cy0, cy1) - rect
        poly = [(x0, y0_), (x1, y0_), (x1, y1_), (x0, y1_)]
    c = (sum(q[0] for q in poly) / 4, sum(q[1] for q in poly) / 4)
    BLD.append(dict(id=i, name=name, poly=[tuple(round(v, 2) for v in q) for q in poly], c=c, z0=z0, floors=floors,
                    top=top if top is not None else z0 + floors * fh + 0.6, role=role, **({"lot": lot} if lot else {})))
def rect(x0, y0, x1, y1): return ((x0 + x1) / 2, (y0 + y1) / 2), x1 - x0, y1 - y0
# 굽은 골목 사이에 끼운 건물: 구간 [x0,x1] 에서 아래 골목의 가장 북쪽 / 위 골목의 가장 남쪽을 씀(능선·골짜기로 골목이 휘어도 안 겹침)
def ymax(l, x0, x1): return max(Y(l, x0 + (x1 - x0) * k / 8) for k in range(9))
def ymin(l, x0, x1): return min(Y(l, x0 + (x1 - x0) * k / 8) for k in range(9))
# 손으로 찍은 스팟 안 좌표는 스팟 하나를 통째로(굳은 채) 등고선 밀림만큼 옮김
def SBp(x, y, z): return (x, y + SB_D, z)
def SCp(x, y, z): return (x, y + SC_D, z)
SB_D, SC_D = shift(114.0, 18.0), shift(145.0, 18.5)
def R2(p): return tuple(round(v, 2) for v in p)

# --- M1 霧屋辻 (메인): 暗渠(지하) · 광장 밑 반지하 가게 · 광장 · 비탈 상점길 · 横丁 · 喫茶 뒷계단 · 남의 마당 지름길
c, w_, d_ = rect(226.5, yc(230) + 1.8, 235.5, yc(230) + 5.3)
bld("T7", "霧屋 (광장 데크 밑 반지하 중고카메라·커피)", c, w_, d_, -1.2, 1, role="under", top=1.5)
yk = yc
xp("M1_kiri", "indoor", "霧屋 안: 暗渠 뒷문 → 가게 → 계단 → 광장 귀퉁이 구멍 출구",
   [VNODE["M1:kiri_back"], (228.5, yk(228.5) + 3.0, -1.0), (230.0, yk(230) + 4.3, -1.0), (234.4, yk(234.4) + 4.3, 1.8), (234.8, yk(234.8) + 5.6, 1.8)],
   ("@M1:kiri_back", 0), ("PLAZA", 235), "M1", host="T7")
L5Y = lambda x: _interp(LN["L5"]["pts"], x)
c, w_, d_ = rect(210.8, PLZ_Y(214) + 4.9, 217.4, L5Y(214)[1] - 1.1)
bld("T8", "喫茶 夕凪 (광장 1F → 안 계단 → 横丁 2F 뒷문)", c, w_, d_, 1.8, 2)
xp("M1_cafe", "indoor", "喫茶 夕凪: 광장 문 → 카운터 옆 계단 → 2F 뒷문 → 横丁",
   [(214.0, PLZ_Y(214) + 4.6, 1.8), (214.0, PLZ_Y(214) + 6.0, 1.8), (216.3, PLZ_Y(214) + 6.0, 1.8), (216.3, L5Y(216)[1] - 2.0, L5Y(216)[2]), (215.0, L5Y(215)[1] - 1.0, L5Y(215)[2])],
   ("PLAZA", 214), ("L5", 215), "M1", host="T8")
xp("M1_yard", "shortcut", "남의 마당 지름길: 横丁 → 勝手口 옆 → 화분 사이 → 낮은 담 넘어 광장",
   [(L5Y(208)[0], L5Y(208)[1] - 1.0, L5Y(208)[2]), (208.5, 95.5, 3.6), (209.0, PLZ_Y(209) + 4.4, 1.8)], ("L5", 208), ("PLAZA", 209), "M1", w=0.9, how="private_yard")

# --- M2 ねずみ穴 (메인): ねずみ穴(굴+지하 계단) · L12 · T2 아파트 관통(위로 T3 旧旅館이 겹침) · S2 계단 · 지붕 건너 사다리
y12, y17 = Y("L12", 189), Y("L17", 189)
bld_between("H_M2", "物干し台の家 (지붕 = +17 골목 높이, 구경 자리)", 186.2, 191.8, "L12", "L17", 1.7, 1.5, 12.0, 2, role="roofwalk")
# 지붕 사다리 지름길 M2_roof 는 뺌(사용자 2026-12-10 사다리 금지, 겹친 길 덩어리 계획): +12 ↔ +17 은 바로 옆 T2 アパート 階段室로

# --- SB 防空壕の家 (메인): 防空壕(굴·지하 계단·막다른 창고) · 空き家 관통(지하 뚜껑문 → 防空壕) · 무너진 석축 기어오르기
# 옛 방공호 자리 표시(장면표 c1_09·c3_12·c6_08 가 아직 가리킴 — 스토리 스레드가 옮길 때까지 점만 남김, 길·메시 없음)
SB_OLD = {"SB:hall": SBp(114.0, 147.5, 17.4), "SB:kura": SBp(109.5, 148.6, 17.4)}
y22b = Y("L22", 113); y26b = Y("L26", 116)
VNODE["SB:t9_1f"] = R2((113.5, y22b + 5.0, 22.0))
VNODE["SB:t9_2f"] = R2((116.0, y22b + 10.65, 24.9))
# 방공호(U3a·U3b·SB_kura·SB_cellar)는 뺌(사용자 2026-12-11: 고증상 개연성 없음). 그 자리는 새 집 둘·큰 楠·텃밭으로 메우고(LOTS 끝, world.py features)
# +17 → +22 동선은 H034 서쪽 벽 옆 돌계단 S9 가 맡음(그림 /mnt/project-files/secret_space/fig1_sb.png). 깊은 지하 비밀 공간은 따로(비밀 공간 스레드).
xp("S9", "stair", "H034 옆 돌계단: +17 → 텃밭 옆 층계참 → +22 (빈집 T9 현관 앞)",
   [(114.3, Y("L17", 114.3) + 0.2, 17.0), (114.3, 147.0, 19.6), (114.3, Y("L22", 114.3) - 0.2, 22.0)], ("L17", 114), ("L22", 114), "SB", w=1.2)
bld_between("T9", "空き家 (빈 2층집: 지하 뚜껑문이 防空壕로)", 109.4, 118.6, "L22", "L26", 1.3, 1.5, 22.0, 2, depth=9.15, rect=0.0)
xp("SB_t9a", "indoor", "空き家: +22 현관 → 1F 복도", [(113, y22b + 1.2, 22.0), VNODE["SB:t9_1f"]], ("L22", 113), ("@SB:t9_1f", 0), "SB", host="T9")
xp("SB_t9b", "indoor", "空き家: 1F 복도 → 계단 → 2F 뒷문", [VNODE["SB:t9_1f"], (116.0, y22b + 5.0, 22.0), (116.0, y22b + 9.6, 24.9), VNODE["SB:t9_2f"]], ("@SB:t9_1f", 0), ("@SB:t9_2f", 0), "SB", host="T9")
xp("SB_terrace", "stair", "空き家 2F 뒷문 → 뒤뜰 텃밭 돌계단 → +26 골목", [VNODE["SB:t9_2f"], (116.0, y22b + 11.6, 24.9), (116.0, y26b - 1.2, 26.0)],
   ("@SB:t9_2f", 0), ("L26", 116), "SB", w=1.0)
xp("SB_scramble", "shortcut", "무너진 석축 기어오르기: +17 막다른 끝(工事中 옆) → +22",
   [(105, Y("L17", 105) + 1.2, 17.0), (105.8, (Y("L17", 105) + Y("L22", 106.5)) / 2, 20.0), (106.5, Y("L22", 106.5) - 1.2, 22.0)], ("L17", 105), ("L22", 106.5), "SB",
   w=0.9, how="climb_wall")

# --- SA 銭湯裏 (옆길): 개울길 · 銭湯 관통(番台 → 보일러실 → 뒷계단 → 擁壁 위 골목) · ガード下 굴+흙 속 계단 · S8 · 비상 사다리
yLC = Y("LC", 140)
c, w_, d_ = rect(134.0, max(Y("LC", x) for x in range(134, 147)) + 1.5, 146.0, 109.6)
bld("T1", "朝霧湯 銭湯 (16 m 굴뚝)", c, w_, d_, 1.5, 2, fh=3.4)
# 뒷계단은 건물 밖(동쪽 벽 따라 비 맞는 바깥 계단): 2장 c2_08 시오리가 계단에서 사진 찍다 돌아봄(2026-12-09 코디네이터 결정)
VNODE["SA:door"] = (146.6, 101.6, 1.5)          # 벽(x 146)에 붙여 문과 계단 사이 法面 틈 없앰
xp("SA_yu", "indoor", "朝霧湯: 개울길 포렴 → 番台 → 보일러실 옆문(동쪽)",
   [(140, yLC + 1.4, 1.5), (140, 101.6, 1.5), (146.0, 101.6, 1.5), VNODE["SA:door"]],
   ("LC", 140), ("@SA:door", 0), "SA", host="T1")
xp("SA_ura", "stair", "朝霧湯 뒷계단(바깥, 동쪽 벽 따라) → 擁壁 위 +6 골목",
   [VNODE["SA:door"], (146.6, 104.0, 3.3), (146.6, 105.1, 3.3), (147, Y("L6", 147), 6.0)], ("@SA:door", 0), ("L6", 147), "SA", w=1.0)
# 비상 사다리 → 擁壁 옆 관리용 좁은 콘크리트 계단(폭 0.8 m, 한쪽 손잡이). 사다리 금지(사용자 2026-12-10)
xp("SA_kanri", "stair", "擁壁 옆 관리 계단: +6 골목 끝 → 개울길", [(176.3, Y("L6", 176.3) - LN["L6"]["w"] / 2, 6.0), (177, Y("LC", 177) + 1.4, 1.5)],
   ("L6", 176.3), ("LC", 177), "SA", w=0.8)

# --- SC 参道下の隧道 (옆길): 참배 돌계단 · 茶屋 관통(+17 → 계단 → 돌계단 중간으로 나감) · 돌계단 밑 隧道 + 지하 계단 · 석축 틈 기어오르기
VNODE["SC:mid"] = SCp(141.0, 148.0, 18.0)
VNODE["SC:2f"] = SCp(145.3, 150.8, 19.9)
VNODE["SC:east"] = SCp(152.0, 152.2, 17.0)
y17c = Y("L17", 140)
bld_between("T10", "参道茶屋 甘味処 (돌계단에 붙은 2층 찻집)", 135.5, 145.6, "L17", None, 1.2, 0, 17.0, 2, depth=152.3 + SC_D - Y("L17", 140.5) - 1.2)
xp("SC_tea1", "indoor", "茶屋 1F: +17 골목 문 → 가게 → 계단참(隧道 갈림)", [(140, y17c + 1.2, 17.0), SCp(140, 145.5, 17.0), VNODE["SC:mid"]], ("L17", 140), ("@SC:mid", 0), "SC", host="T10")
xp("SC_tea2", "indoor", "茶屋 계단 → 2F 다다미방(발코니 쪽)", [VNODE["SC:mid"], SCp(141, 150.8, 19.9), VNODE["SC:2f"]], ("@SC:mid", 0), ("@SC:2f", 0), "SC", host="T10")
xp("SC_tea3", "indoor", "茶屋 2F 복도 → 뒷문 → +22 골목", [VNODE["SC:2f"], SCp(143.0, 151.8, 19.9), (143.0, Y("L22", 143) - 2.5, 22.0), (143.0, Y("L22", 143) - 1.2, 22.0)],
   ("@SC:2f", 0), ("L22", 143), "SC", host="T10")
xp("SC_tunnel", "ustair", "参道下の隧道: 茶屋 계단참 → 계단 내려가 → 돌계단 밑 아치 굴", [VNODE["SC:mid"], SCp(142.3, 149.6, 17.0), SCp(144.0, 151.6, 17.0), VNODE["SC:east"]],
   ("@SC:mid", 0), ("@SC:east", 0), "SC", w=1.4, host="T10")
xp("SC_ust", "ustair", "隧道 동쪽 → 흙 속 계단 → +22 골목", [VNODE["SC:east"], SCp(158, 153.6, 20.0), (161, Y("L22", 161) - 1.2, 22.0)], ("@SC:east", 0), ("L22", 161), "SC", w=1.3)
# 홈통 기어오르기 SC_climb 는 뺌(겹친 길 덩어리 계획): SC 는 茶屋 관통 + 隧道로 충분

# --- SD 写真館裏の下宿 (옆길): 旧街道 · 돌계단 · 下宿屋 관통 · 지하 뚜껑문 → 학교 보일러실 굴 · 펜스 틈 → 보일러실 반지하 창
ykd, ysd = Y("K", 190), Y("S6L", 190)
VNODE["SD:hall"] = R2((188.0, ykd - 4.4, 2.0))
c, w_, d_ = rect(185.5, ysd + 1.0, 194.5, ykd - 2.1)
bld("T11", "下宿屋 あさぎり荘 (旧街道 1F → 2F 뒷문 = +6 골목)", c, w_, d_, 2.0, 2, fh=3.4)
xp("SD_g1", "indoor", "下宿屋 현관(旧街道) → 1F 복도", [(189, ykd - 2.1, 2.0), (187, ykd - 3.3, 2.0), VNODE["SD:hall"]], ("K", 189), ("@SD:hall", 0), "SD", host="T11")
xp("SD_g2", "indoor", "1F 복도 → 계단 → 2F 복도 → 뒷문(+6 골목)", [VNODE["SD:hall"], (193, ykd - 4.4, 5.4), (193, ysd + 2.6, 5.4), (190.5, ysd + 1.6, 6.0), (190.5, ysd + 0.9, 6.0)],
   ("@SD:hall", 0), ("S6L", 190.5), "SD", host="T11")
xp("SD_cellar", "ustair", "1F 창고 뚜껑문 → 지하 → +6 골목 밑 → 학교 보일러실", [VNODE["SD:hall"], (186.5, ysd + 2.0, 2.0), (187.5, ysd + 0.6, 1.6), (189, 62.5, 1.6), (193, 62.0, 1.8), (198.5, 60.8, 5.6)],
   ("@SD:hall", 0), ("ボイラー室", 0), "SD", w=0.9, host="T11")
xp("SD_stair", "stair", "写真館 옆 돌계단: 旧街道 → +6 골목", [(183, Y("K", 183) - 2.1, 2.0), (181, Y("S6L", 181) + 1.1, 6.0)], ("K", 183), ("S6L", 181), "SD", w=1.2)
# 特別棟 북쪽은 반지하(B1 바닥 5.6, 뒤뜰 땅 6.0) → 1F 창은 3 m 넘게 높아 못 넘음. 보일러실 반지하 띠창(창턱 6.35, 한 걸음 높이)으로 넘어 들어가 작업대 밟고 내려감 → 中央階段
VNODE["SD:win"] = (200.7, 63.4, 6.0)    # 창 밖(뒤뜰): 特別棟 반지하 띠창 한 칸(세로살 사이, 창턱 6.35)
xp("SD_window", "shortcut", "펜스 틈 → 뒤뜰 → 보일러실 반지하 창 앞", [(200, Y("S6L", 200) - 1.0, 6.0), VNODE["SD:win"]],
   ("S6L", 200), ("@SD:win", 0), "SD", w=0.8, how="fence_gap_window")
xp("SD_window_in", "indoor", "반지하 창 넘어 → 작업대 → 보일러실(中央階段)", [VNODE["SD:win"], (200.7, 62.2, 5.6), (198.5, 60.8, 5.6)],
   ("@SD:win", 0), ("ボイラー室", 0), "SD", w=0.8, host="SCH_TOKU")

# 관통 CN 건물(일반)
def _tb(cid, name, x, la, lb, w=9.0, floors=None, rect=None):
    za = LN[la]["z"]
    bld_between(cid, name, x - w / 2, x + w / 2, la, lb, LN[la]["w"] / 2 + 0.3, LN[lb]["w"] / 2 + 0.3, za, floors or max(2, round((LN[lb]["z"] - za) / 2.9) + 1), rect=rect)
_tb("T2", "坂の上アパート (3층 RC 階段室型: 앞 1F 계단실 → 3F 홀 뒷문)", 198, "L12", "L17", 9.0, 3, rect=0.0)
_tb("T3", "木造アパート 朝霧荘 (옛 旅館 中廊下: 共同玄関 → 접이 계단 → 2F 中廊下 → 裏口 → 뒷마당 계단 → +22)", 195, "L17", "L22", 10.0, 2, rect=0.5)
_tb("T4", "コーポ 坂上 (1F 옛 古書と珈琲 가게: 共用玄関 → 접이 계단 → 2F 복도 → 뒷문 → +26)", 160, "L22", "L26", 8.5, 2, rect=0.0)
# 마당 단(grade 가 땅을 이 높이로 고름): 앞마당 = 1F 바닥 높이로 판 세모(切土, 옆은 옹벽), T3 뒷마당 = 2F 뒷문 높이 띠 + 계단 자리
for _b in BLD:
    if _b["id"] == "T3":
        _b["yards"] = [([(190.0, 140.46), (200.0, 132.14), (200.0, 140.46)], 17.0),
                       ([(190.0, 147.43), (198.6, 147.43), (198.6, 149.4), (193.9, 151.7), (190.0, 151.7)], 19.9)]
    if _b["id"] == "T4":
        _b["yards"] = [([(155.75, 159.93), (164.25, 165.87), (155.75, 165.87)], 22.0),
                       ([(158.4, 173.3), (164.25, 173.3), (164.25, 174.9), (158.4, 174.9)], 26.0)]   # 2026-12-11 2F 뒷문 앞(윗길 높이) — 2F 사람 현관 마당(벽 안쪽 0.2 까지 잡아야 0.5 m 격자 줄 173.5 가 들어감)
    if _b["id"] == "T2":   # 2026-12-10 직사각형: 앞 세모 = 1F, 뒤 세모 = 윗길(+17) 높이
        _b["yards"] = [([(193.5, 121.05), (202.5, 119.09), (202.5, 121.05)], 12.0),
                       ([(193.5, 127.58), (202.5, 127.58), (193.5, 132.41)], 17.0)]
    if _b["id"] == "T9":
        _b["yards"] = [([(118.6, 155.4), (118.6, 156.78), (109.4, 156.78)], 22.0),
                       ([(109.4, 164.55), (118.6, 164.55), (109.4, 165.29)], 24.9)]
bld("H_PHOTO", "柳瀬写真館", (195, y_at_s(195, 2) + 6.0), 7.0, 7.0, 2.0, 2, role="landmark")
bld("STATION", "朝霧駅 駅舎(橋上)", (247, 111.75), 16.0, 12.5, 6.0, 2, role="landmark", top=17.0)
# 학교 건물(내부 평면은 school_v10.png). (id, 이름, x0, y0, 폭, 깊이, 바닥, 층, 층높이)
for _i, _n, _x, _y, _w, _d, _z, _f in [("SCH_TOKU", "特別教室棟 (1962, 3F)", 178, 50, 62, 13, 9.0, 3), ("SCH_HON", "本館 普通教室棟 (1988, 4F)", 180, 24.4, 44, 11.6, 12.0, 4),
                                       ("SCH_GYM", "体育館", 240, 18, 44, 18, 12.0, 2), ("SCH_KAN", "管理棟", 248, 50, 34, 12, 9.0, 3), ("SCH_BU", "部室棟", 160, 36, 16, 10, 12.0, 2)]:
    _c, _ww, _dd = rect(_x, _y, _x + _w, _y + _d); bld(_i, _n, _c, _ww, _dd, _z - 3.4 if _i == "SCH_TOKU" else _z, _f + (1 if _i == "SCH_TOKU" else 0), role="school", fh=3.4)
# 옛 지붕 타기(창고 평지붕 + 사다리) 자리 → 작은 ハイツ(2층, 8 세대) + 옆 階段路地(겹친 길 덩어리 계획, 사용자 승인 2026-12-10)
# 옛 창고 자리(212.5~219.5) 안에서만: 건물 212.5~217.7 + 계단 218.0~219.2 → 옆 집·틈길 배치는 그대로
bld_between("H_HEIGHTS", "ハイツ 朝霧 (80년대 2층 ハイツ, 1F +17 앞 · 2F 옆 階段路地 쪽 · 뒤는 +22 비탈에 묻힘)", 212.5, 217.7, "L17", "L22", 1.5, 1.6, 17.0, 2, role="apart", fh=2.8, top=17.0 + 2 * 2.8 + 1.7)   # 박공: 벽 꼭대기 = top − 1.6(make_meshes) → 2층 벽이 다 서게
xp("R_stair", "stair", "ハイツ 옆 階段路地: +17 → +22 (옛 지붕 사다리 자리)",
   [(218.6, Y("L17", 218.6) + 1.2, 17.0), (218.6, 144.5, 19.8), (218.6, 146.0, 19.8), (218.6, Y("L22", 218.6) - 1.2, 22.0)], ("L17", 218.6), ("L22", 218.6), None, w=1.2)
# ↑ 가운데 층계참(19.8) = ハイツ 2F 共用 현관(동쪽 벽 y 145.25). 1F 세대 문 둘은 +17 앞면(make_meshes APART_DOOR_TABLE)

SPOTS = {  # id -> 이름, 중심, 반지름, 메인 동선 여부(선언; 검사로 확인), 구성 요소
    "M1": dict(name="霧屋辻 (광장 밑 가게 교차점)", c=(222, 92), r=16, main=True,
               members=["PLAZA", "SHOP", "L5", "U1", "M1_kiri", "M1_cafe", "M1_yard", "LP"]),
    "M2": dict(name="ねずみ穴 (선로 밑 굴 · 아파트 · 지붕)", c=(199, 121), r=16, main=True,
               members=["L12", "L17", "X4", "T2", "T3", "S2"]),
    "SB": dict(name="空き家の坂 (돌계단 · 빈집 관통 · 무너진 석축)", c=(113, 153), r=20, main=True,
               members=["L17", "L22", "L26", "S9", "SB_t9a", "SB_t9b", "SB_terrace", "SB_scramble", "S6"]),
    "SA": dict(name="銭湯裏 (銭湯 관통 · ガード下 · 擁壁 골목)", c=(156, 104), r=22, main=False,
               members=["LC", "L6", "SA_yu", "SA_ura", "X2", "S8", "SA_kanri"]),
    "SC": dict(name="旧参道の隧道 (茶屋 · 묻힌 옛 참도 밑 굴)", c=(147, 150), r=16, main=False,
               members=["L17", "L22", "SC_tea1", "SC_tea2", "SC_tea3", "SC_tunnel", "SC_ust", "T4", "S4"]),
    "SD": dict(name="写真館裏の下宿 (하숙집 · 학교 보일러실 굴 · 보일러실 창)", c=(192, 66), r=16, main=False,
               members=["K", "S6L", "SD_g1", "SD_g2", "SD_cellar", "SD_stair", "SD_window", "SD_window_in", "GAKKO"]),
}
# 메인 동선(버티컬 슬라이스): 이 경유점을 차례로 최단 경로로 이음
MAIN_WAY = ["特3F 地学室", "本2F", "本1F", "部室棟", "K@146", "K@200", "M1:kiri_back", "PLAZA@235", "L5@229", "L5@203", "L12@213",
            "L12@198", "L17@198", "L17@114", "L22@114", "L22@113", "SB:t9_2f", "L26@116", f"SANDO@y{round(TORII[1])}", "KEI"]

# 학교 안(층 어긋남·구름다리 3단·部室棟 渡り)
SCH_E = [("正門", "特1F", "school", "昇降口"), ("特1F", "特2F", "school", "特別棟 계단"), ("特2F", "特3F 地学室", "school", "특별동 계단"),
         ("特3F 地学室", "特屋上", "school", "탑옥 계단"), ("本1F", "本2F", "school", "본관 계단"), ("本2F", "本3F", "school", "본관 계단"),
         ("本3F", "本4F", "school", "본관 계단"),
         ("特2F", "本1F", "bridge", "구름다리① 지붕 덮인 渡り廊下"), ("特3F 地学室", "本2F", "bridge", "구름다리② 실내"),
         ("特屋上", "本3F", "bridge", "구름다리③ 옥상 철망"), ("本1F", "部室棟", "bridge", "部室棟 渡り (竹林の石段 위를 건넘)"),
         ("本1F", "体育館", "school", "체육관 渡り"), ("特2F", "管理棟", "school", "관리동 연결"),
         ("特1F", "ボイラー室", "school", "지하 계단")]
EXT = [("部室棟", ("TAKE", 165)), ("正門", ("GAKKO", 214)), ("ボイラー室", ("S6L", 196))]

# ------------------------------------------------------------ 4b. 路地奥の山道 — 일부러 둔 집 사이 틈 → 꺾인 숨은 산길
#   입구: 아래 골목 위쪽 집 줄 사이 1.6 m 틈. 곧게 5 m 들어가면 정면은 윗집 벽(막다른 길처럼 보임).
#   꺾임: 틈 옆 집(얕게 지어짐) 뒤로 옆걸음 → 흙 계단·枕木 지그재그 → 윗골목 아래쪽 집 줄의 '엇갈린' 틈으로 나옴.
#   윗골목에서 보면 그 틈도 막다른 내리막 틈처럼 보임(양쪽 다 숨음). 집은 이 선을 피해 앉음(SURF).
ROJI = []
def _end_near(lane, x, r):
    for c in CN:
        for e in ((c["lay"][0], c["lay"][1]) if c.get("lay") else (c["a"], c["b"])):
            if e[0] == lane and abs(e[1] - x) < r: return True
    for q in XP:
        for e in (q["a"], q["b"]):
            if e[0] == lane and abs(e[1] - x) < r: return True
    return False
def _roji_geom(lo, hi, x, sgn, off=7.0):
    wl, wh = LN[lo]["w"] / 2, LN[hi]["w"] / 2; zl, zh = LN[lo]["z"], LN[hi]["z"]
    xh = x + sgn * off
    yl = lane_y(lo, x) + wl; yh = lane_y(hi, xh) - wh
    gap = yh - yl
    if gap < 7.5: return None
    k = 1.0 if gap >= 10.5 else 0.7          # 골목 사이가 좁은 비탈(능선·골짜기로 휜 곳)은 꺾기 전 직선을 짧게
    M = (x, yl + 0.1); A = (x, yl + 5.0 * k); B = (x + sgn * 3.8, yl + 5.4 * k); D = (xh, yh - 3.2 * k); E = (xh, yh - 0.1)
    if D[1] - B[1] < 1.0: return None
    C = (xh - sgn * 2.2, (B[1] + D[1]) / 2)
    pts2 = [M, A, B, C, D, E]
    L = [0.0]
    for p, q in zip(pts2, pts2[1:]): L.append(L[-1] + math.dist(p, q))
    za, zd = zl + 0.4, zh - 0.7
    out = []
    for k, p in enumerate(pts2):
        if k == 0: z = zl
        elif k == len(pts2) - 1: z = zh
        else: z = za + (zd - za) * (L[k] - L[1]) / (L[4] - L[1])
        out.append((round(p[0], 2), round(p[1], 2), round(z, 2)))
    return out, xh
def plan_roji():
    other = [(c["id"], _lay(c)) for c in CN] + [(q["id"], [p[:2] for p in q["pts"]]) for q in XP]
    for lo, hi in (("L12", "L17"), ("L17", "L22"), ("L22", "L26")):
        a = max(LN[lo]["play"][0], LN[hi]["play"][0]) + 5; b = min(LN[lo]["play"][1], LN[hi]["play"][1]) - 5
        x = a; placed = 0
        while x <= b:
            pref = 1 if len(ROJI) % 2 == 0 else -1   # 꺾는 방향을 번갈아(같은 쪽만 꺾이면 패턴이 읽힘)
            ok = False
            for sgn, off in ((pref, 7.0), (pref, 9.0), (-pref, 7.0), (-pref, 9.0), (pref, 5.5), (-pref, 5.5)):
                g = _roji_geom(lo, hi, x, sgn, off)
                if g is None: continue
                pts, xh = g
                ok = (a - 4 <= xh <= b + 4 and all(inside(p[:2]) for p in pts) and not _end_near(lo, x, 3.0) and not _end_near(hi, xh, 3.0)
                      and all(min(seg_dist(p[:2], u, v) for u, v in zip(o, o[1:])) > 3.0 for _, o in other for p in pts[1:-1])
                      and not any(in_poly(p[:2], B_["poly"]) for B_ in BLD for p in pts)
                      and all(math.dist(p[:2], s_["c"]) > s_["r"] for s_ in SPOTS.values() for p in pts)
                      and all(min(seg_dist(p[:2], u[:2], v[:2]) for u, v in zip(r_["pts"], r_["pts"][1:])) > 4.0 for r_ in ROJI for p in pts)
                      and seg_dist(pts[-1][:2], TORII, SANDO_L26[:2]) > 8)
                if ok: break
            if ok:
                rid = f"ROJI{len(ROJI):02d}"
                ROJI.append(dict(id=rid, lo=lo, hi=hi, x_lo=round(x, 1), x_hi=round(xh, 1), turn=sgn, pts=pts,
                                 name=f"路地奥の山道 {lo}→{hi}", how="路地奥の山道·石垣·枕木の土段"))
                x += 26; placed += 1
            else: x += 3
plan_roji()

# ------------------------------------------------------------ 5. 막다른 길 보상 / 경계 막는 법
ENDS = {  # (길, 'w'|'e') 또는 ('@', 가상 노드) 또는 ('SCH', 학교 노드) -> (종류, 무엇)
    ("L26", "e"): ("보상", "物干し台 전망: 역·기차·학교 지붕"),
    ("L22", "w"): ("경계", "사유지 철문 + 개 짖는 소리 (너머 지붕만 보임)"),
    ("L17", "w"): ("경계", "工事中 펜스 (공사 중 빈 집터) — 옆 석축으로 기어오를 수 있음(SB_scramble)"),
    ("L17", "e"): ("보상", "텃밭·벤치, 역 지붕 내려다봄"),
    ("L12", "w"): ("보상", "小祠 + 기차가 발밑으로 지나감"),
    ("LC", "w"): ("보상", "洗い場: 개울로 내려가는 돌계단"),
    ("K", "w"): ("경계", "가도 너머 논·용수로, 낮은 대나무 울타리"),
    ("K", "e"): ("경계", "개울 다리 보수공사 通行止め"),
    ("SQ", "e"): ("경계", "駅前通り 도로공사 바리케이드 (차 길은 여기까지만)"),
    ("S6L", "w"): ("보상", "竹林 속 작은 지장보살"),
    ("PLAZA", "e"): ("경계", "暗渠 입구 철책: 개울이 다시 드러나 역 밑 수로로 (물소리만)"),
    ("L6", "w"): ("이어짐", "銭湯 뒷문"),
    ("L6", "e"): ("이어짐", "비상 사다리"),
    ("SCH", "体育館"): ("보상", "체육관 2F 관람석: 창으로 운동장·불꽃 방향"),
    ("SCH", "本4F"): ("보상", "本館 4F 끝 교실 창: 신사 도리이 정면"),
    ("SCH", "管理棟"): ("보상", "放送室: 교내 방송 이벤트"),
    ("SCH", "KEI"): ("보상", "경내(목적지). 서쪽 쪽문 빗장을 안에서 열면 裏参道 지름길이 생김(돌아갈 때만)"),
    ("URA", "w"): ("경계", "裏参道 위 쪽문: 밖에서는 잠김 (경내 안쪽 빗장) — 담 너머 경내 지붕만 보임"),
}
EXTRA_BLOCK = [((100, 222), "신사 뒤 禁足地 금줄 (숲 너머)"), ((290, 20), "운동장 펜스 (너머 스탠드)"),
               ((257, 112), "승강장 끝 울타리 (선로는 동쪽 터널로)"), ((112, 121), "선로 울타리 (서쪽으로 이어진 선로)"),
               ((236, 145), "급경사 잡목 + 낡은 철조망"), ((150, 176), "+26 위 삼나무 숲 (경사 40°)")]

# ------------------------------------------------------------ 6. 필지(집) — 길 정면에 붙여 줄 세움
SEQ_W = [6.4, 7.8, 5.2, 8.6, 6.0, 7.2, 5.6, 9.0, 6.8, 5.4, 7.6, 6.2]
SEQ_GAP = [0, 0.9, 0, 0, 1.2, 0, 0.9, 0, 0, 0.9, 0, 1.4, 0]
SEQ_FL = [2, 2, 3, 2, 1, 2, 2, 3, 2, 2, 1, 2, 3]
RESERVED = {}
def reserve(lane, x0, x1, why): RESERVED.setdefault(lane, []).append((x0, x1, why))
for c in CN:
    for k_, end in enumerate(("a", "b")):
        lane, x = c["lay"][k_] if c.get("lay") else c[end]
        if lane in LN and LN[lane]["kind"] == "lane":
            half = (c["lay"][3] if c.get("lay") and len(c["lay"]) > 3 else c["w"]) / 2 + (4.5 if c["kind"] == "through" else 0.7)
            reserve(lane, x - half, x + half, c["id"])
reserve("L26", SANDO_L26[0] - 3.0, SANDO_L26[0] + 3.0, "SANDO")

BANDS = [  # (길, 쪽 +1=북/위쪽 -1=아래, 깊이 함수, 꼬리표)
    ("L12", +1, lambda x: min(10, y_at(x, 17) - y_at(x, 12) - 4.0), "band12"),
    ("L17", +1, lambda x: min(10, y_at(x, 22) - y_at(x, 17) - 4.0), "band17"),
    ("L22", +1, lambda x: min(9.5, y_at(x, 26) - y_at(x, 22) - 4.0), "band22"),
    ("L26", +1, lambda x: 7.5, "band26"),
    ("LC", +1, lambda x: min(10, RAIL_Y(x) - 6.0 - y_at(x, 1.5) - 1.3), "bandC"),
    ("K", +1, lambda x: max(0, min(8, yc(x) - 3.2 - y_at_s(x, 2) - 2.0)), "bandKN"),
    ("K", -1, lambda x: max(0, min(8.5, y_at_s(x, 2) - y_at_s(x, 6) - 4.0)), "bandKS"),
    ("S6L", -1, lambda x: 6.5, "bandS6"),
    ("L26", -1, lambda x: 7.0, "hang26"), ("L22", -1, lambda x: 7.0, "hang22"),
    ("L17", -1, lambda x: 7.0, "hang17"), ("L12", -1, lambda x: 6.0, "hang12"),
    ("L6", -1, lambda x: 6.0, "hang6"), ("S6L", +1, lambda x: 6.0, "hangS6"),
]
SCHOOL_BOXES = [[(150, 12), (305, 12), (305, 64), (150, 64)]]
SHRINE_BOX = [(86, 188), (140, 188), (142, 232), (84, 232)]
STATION_BOX = [(238, 102.5), (300, 102.5), (300, 118), (238, 118)]
def hit_static(poly):
    cx = sum(p[0] for p in poly) / 4; cy = sum(p[1] for p in poly) / 4
    for p in poly + [(cx, cy)]:
        x, y = p
        if not (0 < x < W and 0 < y < H): return "map"
        if abs(y - yc(x)) < 3.0: return "creek"
        if abs(y - RAIL_Y(x)) < 5.5: return "rail"
        if any(in_poly(p, b) for b in SCHOOL_BOXES) or in_poly(p, SHRINE_BOX) or in_poly(p, STATION_BOX): return "box"
        if seg_dist(p, TORII, SANDO_L26[:2]) < 4.0: return "sando"
    return None

def surface_paths():
    """집이 올라앉으면 안 되는 길 선(2D) 목록: (id, [(x,y)], 반폭)."""
    out = []
    for i, l in LN.items(): out.append((i, [p[:2] for p in l["pts"]], l["w"] / 2))
    for c in CN:
        if c["kind"] == "through": continue
        out.append((c["id"], _lay(c), c["w"] / 2))
    for x in XP:
        if x["kind"] == "indoor" or x["how"] in ("roof_ladder", "roof_walk"): continue
        out.append((x["id"], [p[:2] for p in x["pts"]], x["w"] / 2))
    for r in ROJI: out.append((r["id"], [p[:2] for p in r["pts"]], 0.75))
    for i, (pts, hw) in SURF_KEEP.items(): out = [o for o in out if o[0] != i] + [(i, pts, hw)]
    return out
# 뺀·바꾼 지름길의 옛 자리(2026-12-11 지름길 정리): 집·틈길 배치가 통째로 밀리지 않게(장면 좌표 보호) 옛 선을 그대로 비워 둠.
#   SC_climb 자리 = 茶屋 옆 석축 틈(위에서 아래가 보이는 틈), SA_kanri 는 옛 사다리 폭(0.7)으로 자리 계산
SURF_KEEP = {"SC_climb": ([(148.5, Y("L17", 148.5) + 1.2), SCp(147.2, 147.5, 18.6)[:2], SCp(146.2, 150.8, 19.9)[:2], VNODE["SC:2f"][:2]], 0.4),
             "SA_kanri": ([(175, Y("L6", 175)), (176.3, Y("L6", 175) - 1.2), (177, Y("LC", 177) + 1.4)], 0.35),
             # 뺀 방공호(2026-12-11) 옛 선: 둘레 집 배치가 안 밀리게 비워 둠 → 그 자리는 아래 SB_FILL 집 둘·텃밭·楠이 메움
             "U3a": ([(112, Y("L17", 112) + 1.2), SBp(112.5, 144.0, 17.0)[:2], SB_OLD["SB:hall"][:2]], 0.8),
             "U3b": ([SB_OLD["SB:hall"][:2], SBp(117.5, 151.0, 19.4)[:2], (119.5, Y("L22", 119.5) - 3.0), (120, Y("L22", 120) - 1.2)], 0.7),
             "SB_kura": ([SB_OLD["SB:hall"][:2], SB_OLD["SB:kura"][:2]], 0.7),
             "SB_cellar": ([R2((113.5, Y("L22", 113) + 5.0, 22.0))[:2], (117.0, Y("L22", 113) + 4.5), (113.5, Y("L22", 113) - 1.0), SBp(113.6, 151.0, 18.4)[:2], SB_OLD["SB:hall"][:2]], 0.45)}
SURF = surface_paths()
SURF_BB = [(min(p[0] for p in pts) - hw - 1, max(p[0] for p in pts) + hw + 1, min(p[1] for p in pts) - hw - 1, max(p[1] for p in pts) + hw + 1) for _, pts, hw in SURF]
def _edge_samples(poly):
    out = []
    for a, b in zip(poly, poly[1:] + poly[:1]):
        n = max(1, int(math.dist(a, b) / 0.9) + 1)
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out
def hit_lanes(poly, own=None):
    """집 사각형(변 전체)이 길 폭 안에 들어가거나, 길 선이 집 안을 지나면 걸림."""
    xs = [p[0] for p in poly]; ys = [p[1] for p in poly]; bb = (min(xs), max(xs), min(ys), max(ys))
    samp = None
    for (i, pts, hw), sb in zip(SURF, SURF_BB):
        if sb[1] < bb[0] or bb[1] < sb[0] or sb[3] < bb[2] or bb[3] < sb[2]: continue
        if samp is None: samp = _edge_samples(poly)
        for a, b in zip(pts, pts[1:]):
            for p in samp:
                if seg_dist(p, a, b) < hw + 0.25: return i
        for p in pts:
            if in_poly(p[:2], poly): return i
    return None

LOTS = []
def _free(poly):
    return not (hit_static(poly) or hit_lanes(poly) or any(sat(poly, q["poly"]) for q in LOTS) or any(sat(poly, b["poly"]) for b in BLD))
ROJI_GAPS = []   # 일부러 둔 집 사이 틈(路地口): (길, 틈 가운데 x, 쪽, 폭, 깊이) — 들어가면 꺾인 뒤 산길(informal.py)
ROJI_LANES = {}   # (옛 자동 틈. 지금은 4b ROJI 로 손설계)
def lay_band(lane, side, depth_f, tag):
    l = LN[lane]; pts = l["pts"]; x = pts[0][0] + 1.0; k = 0
    last_roji = x - ROJI_LANES.get(tag, 1e9) * 0.45; pending = None
    while x < pts[-1][0] - 3:
        wv = SEQ_W[k % len(SEQ_W)]; gap = SEQ_GAP[(k * 5 + len(tag)) % len(SEQ_GAP)]; fl = SEQ_FL[(k * 7 + len(tag)) % len(SEQ_FL)]
        k += 1
        if tag in ROJI_LANES and x - last_roji >= ROJI_LANES[tag] and inside((x, lane_y(lane, x))) and LOTS and LOTS[-1]["lane"] == lane and LOTS[-1]["side"] == side:
            pending = (lane, x + 0.8, side, 1.6, round(depth_f(x), 1), len(LOTS)); x += 1.6; last_roji = x
        x0, x1 = x, x + wv
        res = [r for r in RESERVED.get(lane, []) if not (x1 < r[0] or x0 > r[1])]
        if res:
            x = max(r[1] for r in res) + 0.3; continue
        d0 = depth_f((x0 + x1) / 2)
        if d0 < 3.5: x = x1 + gap; continue
        ya, yb = lane_y(lane, x0), lane_y(lane, x1)
        ux, uy = x1 - x0, yb - ya; L = math.hypot(ux, uy); ux, uy = ux / L, uy / L
        nx, ny = -uy * side, ux * side
        if side * ny < 0: nx, ny = -nx, -ny
        ok = None; d = d0
        while d >= 3.5:   # 안 들어가면 얕게(뒷집과 등 맞댐)
            off = l["w"] / 2 + 0.35 + d / 2
            c = ((x0 + x1) / 2 + nx * off, (ya + yb) / 2 + ny * off)
            poly = obb(c, (ux, uy), L, d)
            if _free(poly): ok = (c, poly); break
            d -= 1.25
        if not ok:
            x = x0 + 1.5; continue
        c, poly = ok
        LOTS.append(dict(poly=poly, c=c, lane=lane, side=side, z=l.get("z", 2.0), floors=fl, front=((x0 + x1) / 2, (ya + yb) / 2),
                         play=inside(c), tag=tag, w=round(L, 1), d=round(d, 1)))
        if pending:   # 틈 바로 다음 집이 붙어 섰을 때만 진짜 路地口(양옆이 집)
            if len(LOTS) == pending[5] + 1 and x0 - (pending[1] + 0.8) < 0.6 and d >= 5.0: ROJI_GAPS.append(pending[:5])
            pending = None
        x = x1 + gap
for b in BANDS: lay_band(*b)

ROJI_FENCES = []   # 路地 입구 옆 가림 담(板塀)
def roji_screens():
    """路地 입구 옆 '가림 집': 꺾인 뒤가 입구에서 안 보이게. 이미 집이 있으면 그 집이 가림(추가 안 함)."""
    out = []
    for r in ROJI:
        M, A, B, C, D, E = [p[:2] for p in r["pts"]]; s_ = r["turn"]
        xr = lambda x0, x1: [x0 + (x1 - x0) * k / 8 for k in range(9)]
        for end in ("lo", "hi"):
            res = None
            for Wd in (6.8, 5.2, 3.9):   # 옆 계단·길에 걸리면 폭을 줄여 다시(物置 크기까지)
                if end == "lo":
                    y0 = max(lane_y(r["lo"], x) for x in xr(M[0] + s_ * 1.1, M[0] + s_ * Wd)) + LN[r["lo"]]["w"] / 2 + 0.45   # 골목이 휘어도 앞면이 길에 안 걸리게
                    xs = (M[0] + s_ * 1.1, M[0] + s_ * Wd); ys = (y0, A[1] - 1.1); lane, side = r["lo"], +1
                else:
                    y1 = min(lane_y(r["hi"], x) for x in xr(E[0] - s_ * 1.1, E[0] - s_ * Wd)) - LN[r["hi"]]["w"] / 2 - 0.45
                    xs = (E[0] - s_ * 1.1, E[0] - s_ * Wd); ys = (D[1] + 1.0, y1); lane, side = r["hi"], -1
                poly = [(min(xs), min(ys)), (max(xs), min(ys)), (max(xs), max(ys)), (min(xs), max(ys))]
                if ys[1] - ys[0] < 2.5: res = "자리 얕음"; break
                if any(sat(poly, q["poly"]) for q in LOTS): res = "기존 집"; break
                if _free(poly):
                    c = (sum(xs) / 2, sum(ys) / 2)
                    LOTS.append(dict(poly=poly, c=c, lane=lane, side=side, z=LN[lane]["z"], floors=2 if Wd > 4 else 1, front=(c[0], min(ys) if side > 0 else max(ys)),
                                     play=inside(c), tag="roji_screen", w=round(abs(xs[1] - xs[0]), 1), d=round(abs(ys[1] - ys[0]), 1)))
                    res = f"가림 집 추가(폭 {Wd})"; break
                res = "못 놓음:" + str(hit_static(poly) or hit_lanes(poly) or "BLD")
            # 꺾이는 모퉁이를 실제로 가리는지(틈 옆 1.8 m 지점이 집 안인지). 아니면 板塀(1.9 m 판자 담)을 틈 옆에 세움
            P = (M[0] + s_ * 1.8, M[1] + 1.4) if end == "lo" else (E[0] - s_ * 1.8, E[1] - 1.4)
            if not any(in_poly(P, q["poly"]) for q in LOTS):
                if end == "lo": f = [(M[0] + s_ * 1.0, M[1] + 0.3), (M[0] + s_ * 1.0, A[1] - 0.8)]
                else: f = [(E[0] - s_ * 1.0, E[1] - 0.3), (E[0] - s_ * 1.0, D[1] + 0.8)]
                z = LN[r["lo"] if end == "lo" else r["hi"]]["z"]
                ROJI_FENCES.append(dict(roji=r["id"], end=end, pts=[(round(x, 2), round(y, 2), z) for x, y in f], h=1.9, kind="itabei"))
                res += " + 板塀"
            out.append((r["id"], end, res))
        # 路地 양옆 블록 담 + 막다른 정면 담: 입구에서 보면 '담 사이 막다른 골목', 끝까지 가야 옆 트임이 보임
        zl, zh = LN[r["lo"]]["z"], LN[r["hi"]]["z"]
        def F_(pts, z, what): ROJI_FENCES.append(dict(roji=r["id"], end=what, pts=[(round(x, 2), round(y, 2), z) for x, y in pts], h=1.8, kind="block_wall"))
        F_([(M[0] - s_ * 0.85, M[1] + 0.3), (M[0] - s_ * 0.85, A[1] + 0.9), (M[0] + s_ * 1.0, A[1] + 0.9)], zl, "lo_far_side+end")
        if not any(f_["roji"] == r["id"] and f_["end"] == "lo" for f_ in ROJI_FENCES):
            F_([(M[0] + s_ * 0.85, M[1] + 0.3), (M[0] + s_ * 0.85, A[1] - 0.8)], zl, "lo_turn_side")
        F_([(E[0] + s_ * 0.85, E[1] - 0.3), (E[0] + s_ * 0.85, D[1] - 0.9), (E[0] - s_ * 1.0, D[1] - 0.9)], zh, "hi_far_side+end")
        if not any(f_["roji"] == r["id"] and f_["end"] == "hi" for f_ in ROJI_FENCES):
            F_([(E[0] - s_ * 0.85, E[1] - 0.3), (E[0] - s_ * 0.85, D[1] + 0.8)], zh, "hi_turn_side")
    return out
ROJI_SCREENS = roji_screens()

def lay_shop():
    pts = LN["SHOP"]["pts"]
    for side in (+1, -1):
        for (a, b) in zip(pts, pts[1:]):
            L = math.hypot(b[0] - a[0], b[1] - a[1]); ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L; nx, ny = -uy * side, ux * side
            s = 0.5
            while s < L - 4:
                wv = SEQ_W[int(s) % len(SEQ_W)] * 0.85
                if s + wv > L: break
                m = (a[0] + ux * (s + wv / 2), a[1] + uy * (s + wv / 2)); d = 8.0
                c = (m[0] + nx * (2.5 + 0.3 + d / 2), m[1] + ny * (2.5 + 0.3 + d / 2))
                poly = obb(c, (ux, uy), wv, d)
                if _free(poly):
                    z = a[2] + (b[2] - a[2]) * (s / L)
                    LOTS.append(dict(poly=poly, c=c, lane="SHOP", side=side, z=z, floors=2 + (int(s) % 3 == 0), front=m, play=inside(c), tag="shop", w=round(wv, 1), d=d))
                s += wv + 0.2
lay_shop()

def lay_along(pid, pts3, hw):
    """계단 골목·스팟 길 양옆에 작은 집(정면 4~6 m). 계단에 면한 집 = 비탈 마을의 밀도."""
    k = 0
    for a, b in zip(pts3, pts3[1:]):
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        if L < 4.5: continue
        ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        for side in (+1, -1):
            nx, ny = -uy * side, ux * side; s = 1.2
            while s < L - 3.5:
                wv = min(SEQ_W[k % len(SEQ_W)] * 0.7, L - s - 0.5); k += 1
                if wv < 3.8: break
                m = (a[0] + ux * (s + wv / 2), a[1] + uy * (s + wv / 2)); placed = False
                for d in (6.0, 4.8, 3.8):
                    c = (m[0] + nx * (hw + 0.35 + d / 2), m[1] + ny * (hw + 0.35 + d / 2))
                    poly = obb(c, (ux, uy), wv, d)
                    if _free(poly):
                        zf = a[2] + (b[2] - a[2]) * ((s + wv / 2) / L)
                        LOTS.append(dict(poly=poly, c=c, lane=pid, side=side, z=zf, floors=2, front=m, play=inside(c), tag="along", w=round(wv, 1), d=d))
                        placed = True; break
                s += wv + (0.2 if placed else 1.0)
for c in CN:
    if c["kind"] == "stair":
        A, B = ept(c["a"])[1], ept(c["b"])[1]; lay_along(c["id"], [A] + c["mid"] + [B], c["w"] / 2)
for x in XP:
    if x["kind"] == "stair": lay_along(x["id"], x["pts"], x["w"] / 2)
for i in ("TAKE", "URA"): lay_along(i, LN[i]["pts"], LN[i]["w"] / 2)

# 뺀 방공호 자리 메우기(2026-12-11, 그림 secret_space/fig1_sb.png): ① 2층 木造(현관 +22 쪽, 비탈에 매달림) ② 헐린 집터의 작은 平屋.
# 텃밭·평상(x106.6~112.6 y143.4~146.8)은 빈 땅으로 남기고(SB_FILL_YARD → make_meshes 흙 판), 큰 楠(117.4, 149.6)은 world.py features.
SB_FILL = [("①", [(106.6, 147.4), (112.8, 147.6), (112.8, 153.0), (106.6, 152.8)], 2),
           ("②", [(119.6, 146.3), (124.3, 146.8), (124.1, 152.6), (119.4, 152.3)], 1)]
SB_FILL_YARD = (106.6, 143.4, 112.6, 146.8)
SB_KUSU = (117.4, 149.6)
for _nm, _poly, _fl in SB_FILL:
    _c = (sum(q[0] for q in _poly) / 4, sum(q[1] for q in _poly) / 4)
    if any(sat(_poly, q["poly"]) for q in LOTS) or any(sat(_poly, b["poly"]) for b in BLD): continue
    _fx = _c[0]
    LOTS.append(dict(poly=[tuple(q) for q in _poly], c=_c, lane="L22", side=-1, z=22.0, floors=_fl, front=(_fx, Y("L22", _fx)), play=inside(_c),
                     tag="hang22", w=round(math.dist(_poly[0], _poly[1]), 1), d=round(math.dist(_poly[1], _poly[2]), 1)))

# ------------------------------------------------------------ 7. 그래프(이어짐 검사)
G = {}
def add_e(a, b, w, kind, name, eid):
    G.setdefault(a, []).append((b, w, kind, name, eid)); G.setdefault(b, []).append((a, w, kind, name, eid))
def node(lane, x): return lane if lane in SCHOOL else f"{lane}@{round(x)}"
def sando_node(y): return f"SANDO@y{round(y)}"
JX = {}
def jx(lane, x): JX.setdefault(lane, set()).add(x)
SANDO_YS = {TORII[1], round(SANDO_L26[1], 1)}
def _reg(e):
    k, v = e
    if k == "SANDOY": SANDO_YS.add(v)
    elif k in LN and k != "SANDO": jx(k, v)
for c in CN: _reg(c["lay"][0] if c.get("lay") else c["a"]); _reg(c["lay"][1] if c.get("lay") else c["b"])
for x in XP: _reg(x["a"]); _reg(x["b"])
for s, e in EXT: _reg(e)
jx("L26", SANDO_L26[0])
for i, l in LN.items():
    a, b = l["play"]; jx(i, a); jx(i, b)
def plen(path): return sum(math.hypot(q[0] - p[0], q[1] - p[1]) + abs(q[2] - p[2]) * 0.6 for p, q in zip(path, path[1:]))
for i, l in LN.items():
    a, b = l["play"]
    if i == "SANDO":
        ys = sorted(SANDO_YS, reverse=True)
        for y0, y1 in zip(ys, ys[1:]):
            if sando_walkable(y0, y1):
                add_e(sando_node(y0), sando_node(y1), plen([sando_pt(y0), sando_pt(y1)]), "sando", "参道 石段", "SANDO")
        add_e(sando_node(round(SANDO_L26[1], 1)), node("L26", SANDO_L26[0]), 0.5, "lane", "계단참", "SANDO")
        continue
    xs = sorted(x for x in JX.get(i, ()) if a - 0.01 <= x <= b + 0.01)
    for x0, x1 in zip(xs, xs[1:]):
        add_e(node(i, x0), node(i, x1), plen([lane_pt(i, x0), lane_pt(i, x1)]) * 1.05, l["kind"], l["name"], i)
for c in CN:
    if c.get("lay"):         # 배치·그래프·샛길 찾기는 옛 선(lay), 실제 길 모양은 real_pts(world 가 샛길 뒤에 바꿔 끼움)
        (A, pa), (B, pb) = ept(c["lay"][0]), ept(c["lay"][1]); path = [pa] + list(c["lay"][2]) + [pb]
        c["real_pts"] = [ept(c["a"])[1]] + c["mid"] + [ept(c["b"])[1]]
    else:
        (A, pa), (B, pb) = ept(c["a"]), ept(c["b"])
        path = [pa] + c["mid"] + [pb]
    c["len"] = plen(path); c["pa"], c["pb"] = pa, pb; c["pts"] = path
    if c["oneway"]: continue   # 한쪽 통행(잠긴 문)은 찾기 그래프에서 뺌 — 데이터에는 남음
    add_e(A, B, max(c["len"], 1.0), c["kind"], c["name"], c["id"])
for x in XP:
    (A, _), (B, _) = ept(x["a"]), ept(x["b"])
    x["len"] = plen(x["pts"])
    add_e(A, B, max(x["len"], 1.0) * (1.3 if x["kind"] == "shortcut" else 1.0), x["kind"], x["name"], x["id"])
for a, b, k, n in SCH_E:
    pa, pb = SCHOOL[a], SCHOOL[b]
    add_e(a, b, math.hypot(pa[0] - pb[0], pa[1] - pb[1]) + abs(pa[2] - pb[2]) * 1.6, k, n, f"SCH:{a}-{b}")
for s, e in EXT:
    add_e(s, ept(e)[0], 2.0, "lane", "학교 출입", f"EXT:{s}")

def dijkstra(s):
    D = {s: 0}; prev = {}; q = [(0, s)]
    while q:
        d, u = heapq.heappop(q)
        if d > D[u]: continue
        for v, w, k, n, e in G.get(u, []):
            if d + w < D.get(v, 1e18): D[v] = d + w; prev[v] = (u, k, n, e); heapq.heappush(q, (d + w, v))
    return D, prev
def path_to(prev, t):
    out = []
    while t in prev: u, k, n, e = prev[t]; out.append((u, t, k, n, e)); t = u
    return out[::-1]
def route(ways):
    out, total = [], 0.0
    for s, t in zip(ways, ways[1:]):
        D, prev = dijkstra(s)
        if t not in D: raise SystemExit(f"경로 끊김: {s} → {t}")
        out += path_to(prev, t); total += D[t]
    return out, total
def components():
    seen = set(); comps = []
    for s in G:
        if s in seen: continue
        st = [s]; comp = set()
        while st:
            u = st.pop()
            if u in comp: continue
            comp.add(u); st.extend(v for v, *_ in G[u])
        seen |= comp; comps.append(comp)
    return comps

# ------------------------------------------------------------ 8. 스팟 검사
CAT_NAMES = ["길", "오르막", "지하", "관통", "지름길"]
def elem(eid):
    if eid in LN: return ("LN", LN[eid])
    for c in CN:
        if c["id"] == eid: return ("CN", c)
    for x in XP:
        if x["id"] == eid: return ("XP", x)
    return (None, None)
def cats(eid, center, r):
    t, e = elem(eid); out = set()
    if t == "LN":
        pts = [p for p in e["pts"] if math.dist(p[:2], center) <= r]
        if e["kind"] in ("lane", "plaza", "road", "shop"): out.add("길")
        if e["kind"] in ("sando", "stair"): out.add("오르막")
        for p, q in zip(pts, pts[1:]):
            if abs(q[2] - p[2]) / max(0.1, math.dist(p[:2], q[:2])) >= 0.08: out.add("오르막")
    elif t == "CN":
        out.add({"stair": "오르막", "tunnel": "지하", "through": "관통", "roof": "지름길", "bridge": "길", "lane": "길", "station": "길"}[e["kind"]])
    elif t == "XP":
        out.add({"stair": "오르막", "tunnel": "지하", "ustair": "지하", "indoor": "관통", "shortcut": "지름길"}[e["kind"]])
    return out
def spot_report():
    main_path, main_len = route(MAIN_WAY)
    used = {e for *_, e in main_path}
    rep = {}
    for sid, s in SPOTS.items():
        have = set()
        for m in s["members"]: have |= cats(m, s["c"], s["r"])
        rep[sid] = dict(name=s["name"], cats=[c for c in CAT_NAMES if c in have], missing=[c for c in CAT_NAMES if c not in have],
                        main_used=[m for m in s["members"] if m in used], main_declared=s["main"])
    return rep, main_path, main_len

def end_key(n):
    if n in SCHOOL: return ("SCH", n)
    if n in VNODE: return ("@", n)
    if n.startswith("SANDO@y"): return ("SANDO", "foot" if float(n[7:]) < 120 else "top")
    lane, x = n.split("@"); x = float(x.lstrip("y")); a, b = LN[lane]["play"]
    return (lane, "w" if abs(x - a) <= abs(x - b) else "e")
def report():
    V = len(G); E = sum(len(v) for v in G.values()) // 2; comps = components()
    deg1 = sorted(n for n, v in G.items() if len(v) == 1)
    sp, mp, ml = spot_report()
    return dict(V=V, E=E, comps=len(comps), loops=E - V + len(comps), dead_ends=deg1,
                uncovered=[n for n in deg1 if end_key(n) not in ENDS],
                lots_play=sum(1 for q in LOTS if q["play"]), lots_back=sum(1 for q in LOTS if not q["play"]),
                spots=sp, main_len=round(ml), main_path=mp)

if __name__ == "__main__":
    r = report()
    for k in ("V", "E", "comps", "loops", "lots_play", "lots_back", "main_len"): print(k, r[k])
    print("UNCOVERED dead ends:", r["uncovered"])
    for sid, s in r["spots"].items():
        print(f"spot {sid} {'메인' if s['main_declared'] else '옆길'} main_used={s['main_used']} cats={s['cats']} missing={s['missing']}")
    print("main:", " → ".join(e for *_, e in r["main_path"]))

def route_share(top=8):
    """길 이음점(골목·광장·학교·경내) 모든 쌍의 최단 경로가 각 요소를 몇 % 지나는지. 한 요소가 너무 크면 = 그 길만 쓰임."""
    from collections import Counter
    targets = [n for n in G if "@" in n or n in SCHOOL or n in VNODE]
    cnt = Counter(); npair = 0
    for s in targets:
        D, prev = dijkstra(s)
        for t in targets:
            if t <= s or t not in D: continue
            npair += 1
            used = set(); u = t
            while u in prev: p, k, n, e = prev[u]; used.add(e); u = p
            cnt.update(used)
    return [(e, round(100 * c / npair, 1)) for e, c in cnt.most_common(top)], npair
