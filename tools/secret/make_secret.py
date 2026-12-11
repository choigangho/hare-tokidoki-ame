"""숨은 지하 비밀 공간 블록아웃(fig5 안) → game10/data/secret/SM_Secret.glb + secret.json

    python3 tools/secret/make_secret.py [--out game10/data/secret] [--plan /tmp/secret_plan.png]

땅 위 생성기(make_meshes·make_houses·tools/finish·world)는 건드리지 않음. 땅 높이(height.npy)만 읽어 덮개 두께를 검사.
입구 셋(② 무너진 物置·① 우물 옆 철문·④ 末社 돌뚜껑)이 땅 위와 닿는 마감은 땅 위 스레드 몫 — secret.json "entrances" 에 자리.

구성(고증은 docs/design/v10/SECRET_v10.md):
  1) 바위 쪽(채석장·슬롯·本殿 밑 방·진흙 관·縦坑): 부호 거리장(SDF)을 0.3 m 격자에 찍고 surface nets 로 겉면.
     방 = 다각형 기둥(바닥·천장 평평, 벽은 수직 + 平場掘り 단(1.2 m 마다 안쪽으로 물림)), 굴 = 점마다 바닥 높이·폭·높이가 바뀌는 띠,
     관 = 둥근 단면, 縦坑 = 세로 상자, 남긴 기둥·물 위 돌 발판 = 빼기.
  2) 벽돌 배수지 쪽(물칸 A·B, 管廊, 밸브실): 반듯한 상자를 손으로(구멍·문틀·바깥 틀). 바위 겉면 중 이 상자 바깥 경계 안의 것은 지움.
  3) 계단(기울기 20° 넘는 굴): 단 상자를 위에 얹음. 쇠 계단·난간·창살·표지·떡밥 자리 상자.
좌표: 설계 m (x 동, y 북, z 위) — glb.py 가 Godot (x, z, −y) 로.
"""
import os, sys, json, math, argparse
import numpy as np
from matplotlib.path import Path as MPath
from scipy.ndimage import map_coordinates

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
sys.path.insert(0, os.path.join(ROOT, "tools/ue"))
from glb import Mesh, write_glb, hexc   # noqa: E402

rng = np.random.default_rng(11)
H = 0.3                                   # 바위 격자(m)
BOX = (52.0, 160.0, 176.0, 234.0, 10.0, 33.0)

# ------------------------------------------------------------------ 재질(mat_plan.json 에 같은 이름 칸)
COLS = {"Q_tuff": "#9c9a86", "Q_tuff_floor": "#837f6f", "Q_tuff_ceil": "#77766a", "Q_tuff_cut": "#a8a690",
        "Q_mud": "#4f4536", "Q_water": "#1f2b2b", "Q_brick": "#874a37", "Q_brick_floor": "#6f6b62", "Q_conc": "#8b8a84",
        "Q_iron": "#4d3a30", "Q_wood": "#5a4a38", "Q_egg": "#e2b234", "Q_bait": "#d4683a", "Q_guide": "#3fa2c4"}


def rough(pts, n=4, amp=0.45):
    out = []; P = list(pts) + [pts[0]]
    for a, b in zip(P, P[1:]):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append((a[0] + (b[0] - a[0]) * t + rng.normal(0, amp), a[1] + (b[1] - a[1]) * t + rng.normal(0, amp)))
    return out


# ------------------------------------------------------------------ 배치(fig5 를 땅 높이에 맞춰 4~6 m 내림: 경내 땅 +31, 아랫길 +29)
# 방: (이름, 다각형, 바닥, 천장, 재질 종류, 平場 단 물림)
ROOMS = [
    ("石出し口 앞방", rough([(76.8, 185.2), (82.5, 184.8), (83.5, 191.0), (77.4, 191.8)]), 25.0, 27.3, "tuff", 0.0),
    ("앞 큰 방", rough([(61, 186.5), (70, 184.8), (78.5, 186.5), (79.5, 191.5), (75, 194.5), (66, 195.5), (60.5, 192)], 4, 0.25), 19.0, 24.2, "tuff", 0.16),
    ("기둥 숲 방", rough([(78.5, 193.8), (86.5, 192.4), (91.0, 198.5), (90.0, 205.5), (81.0, 206.0), (77.6, 200.5)], 4, 0.2), 18.5, 23.0, "tuff", 0.14),
    ("높은 방", rough([(62.0, 197.5), (73.5, 196.8), (75.5, 203.5), (72.5, 210.0), (63.5, 210.5), (60.5, 204.0)], 4, 0.25), 18.0, 28.3, "tuff", 0.0),
    ("석공 방", rough([(58.4, 211.2), (61.8, 210.6), (62.2, 216.0), (58.6, 216.5)], 3, 0.3), 20.0, 23.0, "tuff", 0.1),
    ("윗 굴방", rough([(80.5, 198.5), (87.5, 197.8), (88.0, 203.0), (81.0, 203.6)], 3, 0.25), 24.0, 26.3, "tuff", 0.0),
    ("물에 잠긴 아랫방", rough([(64, 198), (76, 196.5), (84, 200), (86.5, 210), (78, 216.5), (66, 214.5), (61.5, 206)], 4, 0.4), 13.0, 17.0, "tuff", 0.12),
    ("깊은 슬롯 끝", rough([(58.6, 185.8), (61.0, 185.6), (61.2, 188.2), (58.8, 188.4)], 2, 0.1), 13.5, 17.5, "tuff", 0.0),
    ("本殿 밑 방 ①", rough([(106.5, 216.2), (113.0, 215.8), (113.4, 223.2), (107.4, 223.8)], 3, 0.2), 19.0, 22.8, "tuff", 0.1),
    ("本殿 밑 방 ②", rough([(114.4, 215.6), (120.0, 215.6), (121.2, 222.2), (114.8, 223.0)], 3, 0.2), 19.4, 23.0, "tuff", 0.1),
    ("本殿 바로 밑 석실", rough([(110.8, 218.9), (115.5, 218.7), (115.8, 222.4), (111.0, 222.6)], 3, 0.2), 24.5, 26.8, "cut", 0.0),
]
# 굴: (이름, [(x, y, 바닥 z, 폭, 높이)...], 단면 "box"|"slot"|"pipe", 재질, 계단?)
def T(pts, w, h): return [(p[0], p[1], p[2], w, h) for p in pts]
TUBES = [
    # 입구 ② 무너진 物置 밑 돌계단 → 앞방
    ("입구② 계단", T([(86.6, 187.4, 29.2), (87.3, 190.2, 27.0), (85.6, 191.9, 25.6), (82.6, 190.4, 25.0)], 1.1, 2.3), "box", "tuff", True),
    # a 앞방 → 앞 큰 방(깎은 돌계단, 방 남쪽 벽 따라)
    ("a 깎은 돌계단", T([(78.6, 186.4, 25.0), (73.0, 185.6, 22.0), (68.5, 186.6, 19.0)], 1.3, 2.4), "box", "tuff", True),
    # 옛 바닥 턱길(높은 방·앞 큰 방을 내려다봄): 앞방 → 서쪽 → j → 북쪽 → 윗 굴방 → b
    # 옛 바닥 턱길(앞 큰 방·높은 방 사이 바위 등성이 위 → 높은 방 서·북·동 가장자리): 띠 안쪽 0.35 m 가 방 쪽으로 열려 내려다봄
    ("옛 바닥 턱길", T([(77.8, 191.9, 25.0), (75.2, 194.8, 24.4), (70.0, 195.9, 23.8), (66.0, 195.8, 23.6), (60.2, 192.3, 23.4), (59.9, 187.4, 23.4)], 1.3, 2.4),
     "box", "tuff", False),
    ("턱길 북쪽", T([(59.9, 187.6, 23.4), (59.6, 193.0, 23.4), (61.5, 197.2, 23.6), (60.1, 204.0, 23.8), (63.2, 210.85, 24.0), (72.7, 210.35, 24.0),
                  (75.9, 203.6, 24.0), (80.0, 206.4, 24.0), (84.0, 205.4, 24.0)], 1.3, 2.3), "box", "tuff", False),
    ("윗 굴방 이음", T([(84.0, 205.4, 24.0), (84.2, 203.2, 24.0)], 1.2, 2.2), "box", "tuff", False),
    # b 턱길 끝 비탈 → 기둥 숲 방
    ("b 비탈", T([(84.0, 205.4, 24.0), (88.6, 207.4, 22.6), (91.6, 205.6, 20.6), (90.2, 202.4, 18.5)], 1.2, 2.4), "box", "tuff", True),
    # 방 사이 벽 틈(문)
    ("틈 앞→높은", T([(62.0, 195.2, 19.0), (63.0, 198.2, 18.0)], 1.6, 2.6), "box", "tuff", False),
    ("틈 앞→기둥", T([(77.6, 193.0, 19.0), (79.6, 195.4, 18.5)], 1.6, 2.6), "box", "tuff", False),
    ("틈 높은→기둥", T([(74.6, 201.0, 18.0), (78.6, 200.6, 18.5)], 1.5, 2.4), "box", "tuff", False),
    ("틈 높은→석공", T([(62.2, 209.4, 18.0), (60.6, 211.6, 20.0)], 1.2, 2.3), "box", "tuff", True),
    # 창(보기만 — 사람은 못 지나감, 0.55 × 0.45)
    ("창 앞→기둥", T([(76.6, 191.2, 21.6), (78.4, 193.6, 21.6)], 0.55, 0.45), "box", "tuff", False),
    ("창 높은→앞", T([(69.0, 195.4, 21.2), (69.0, 197.6, 21.2)], 0.55, 0.45), "box", "tuff", False),
    # 막다른 시험굴(채석장)
    ("시험굴1", T([(68.0, 186.0, 19.0), (70.2, 183.4, 19.0)], 1.3, 2.0), "box", "tuff", False),
    ("시험굴2", T([(90.0, 197.4, 18.5), (93.4, 196.0, 18.5)], 1.3, 2.0), "box", "tuff", False),
    ("시험굴3", T([(64.0, 210.0, 18.0), (66.4, 213.4, 18.0)], 1.2, 2.0), "box", "tuff", False),
    ("시험굴4", T([(72.6, 209.4, 18.0), (75.2, 212.6, 18.0)], 1.2, 2.0), "box", "tuff", False),
    # d 턱 높은 창(기어 넘음) → 물에 잠긴 방 동쪽 → 슬롯 밑동
    ("d 무너진 비탈", T([(84.6, 205.0, 18.5), (85.4, 207.6, 16.2), (86.4, 209.0, 14.2)], 1.3, 2.0), "box", "tuff", False),
    # 깊은 슬롯(막다른, 물에 잠긴 방 서쪽 → j 밑)
    ("깊은 슬롯", [(64.0, 199.5, 13.0, 1.2, 4.5), (61.0, 196.0, 13.2, 1.1, 5.0), (60.0, 191.5, 13.4, 1.1, 4.5), (59.8, 187.2, 13.5, 1.2, 4.0)], "slot", "tuff", False),
    # 슬롯 ① (돌결 따라 오름): 물 잠긴 방 → 本殿 밑 방 ①
    ("슬롯 ①", [(85.6, 208.0, 14.2, 1.3, 3.0), (91.0, 210.8, 14.6, 1.2, 5.5), (97.0, 213.6, 16.6, 1.2, 6.0), (103.0, 217.0, 18.2, 1.2, 6.0),
               (107.4, 218.6, 19.0, 1.3, 3.2)], "slot", "tuff", False),
    # 슬롯 ② : 本殿 밑 방 ② → e(물칸 B 북벽 금)
    ("슬롯 ②", [(120.6, 218.4, 19.4, 1.3, 3.2), (126.0, 216.2, 20.2, 1.2, 5.5), (131.0, 212.2, 21.2, 1.2, 6.0), (139.0, 208.8, 22.4, 1.2, 5.0),
               (144.6, 206.6, 23.3, 1.1, 3.0), (146.8, 205.4, 23.5, 1.0, 1.9), (146.8, 204.2, 23.5, 1.0, 1.7)], "slot", "tuff", False),
    # 슬롯 곁 시험굴
    ("시험굴5", T([(99.0, 215.0, 17.2), (100.5, 220.0, 17.2)], 1.0, 2.2), "box", "tuff", False),
    ("시험굴6", T([(104.6, 217.2, 18.4), (103.9, 212.2, 18.4)], 1.0, 2.2), "box", "tuff", False),
    ("시험굴7", T([(127.6, 215.6, 20.4), (130.0, 220.0, 20.4)], 1.0, 2.2), "box", "tuff", False),
    ("시험굴8", T([(134.6, 211.0, 21.6), (133.2, 206.6, 21.6)], 1.0, 2.2), "box", "tuff", False),
    # 本殿 밑 두 방 사이 틈·남쪽 시험굴
    ("틈 ①→②", T([(112.6, 219.6, 19.0), (115.0, 219.4, 19.4)], 1.2, 2.4), "box", "tuff", False),
    ("本殿 밑 시험굴", T([(117.0, 222.6, 19.4), (118.4, 229.0, 19.4)], 1.1, 2.2), "box", "tuff", False),
    # f 좁은 돌계단: 방 ① 북쪽 → 석실
    ("f 좁은 돌계단", T([(108.4, 223.0, 19.0), (108.6, 225.0, 19.8), (113.0, 225.0, 23.2), (113.4, 222.6, 24.5)], 1.0, 2.3), "box", "cut", True),
    # 석실 → 기는 틈 → ④ 縦坑
    ("기는 틈", T([(111.2, 220.2, 24.5), (104.0, 216.6, 24.5), (98.2, 213.0, 24.5), (96.6, 211.8, 24.5)], 0.85, 0.95), "box", "tuff", False),
    # 입구 ① 우물 옆 철문 → 밸브실(콘크리트 굴, 계단)
    ("입구① 굴", T([(130.0, 189.7, 29.4), (130.4, 192.6, 28.2), (130.6, 198.0, 25.6), (130.8, 205.0, 24.0), (131.9, 205.0, 24.0)], 1.3, 2.25), "box", "conc", True),
    # 넘침 수로(물칸 B 남벽 → ③ 쪽, 쇠창살 두 개, 사람은 못 지나감)
    ("넘침 수로", T([(149.6, 189.9, 21.0), (148.6, 185.2, 20.3), (146.6, 181.2, 19.6)], 0.75, 0.75), "box", "brick", False),
]
# 진흙 빼는 관(지름 0.9, 기어감): 管廊 진흙 구덩이 → 물에 잠긴 방 동벽(물 위 0.1 m)
DRAIN = [(133.8, 191.2, 20.1), (129.0, 193.5, 19.6), (119.0, 198.5, 18.4), (108.0, 204.2, 17.2), (98.0, 207.0, 16.0), (90.0, 205.2, 14.9), (85.6, 203.6, 14.4), (83.6, 203.2, 14.4)]
DRAIN_R = 0.45
# 진흙 관 가운데 맨홀방(人孔, 벽돌 네모 2.2 m, 높이 2.1): 기어가다 한 번 일어설 곳. 위 縦坑은 콘크리트 마개로 막힘(경내 밑 +28.6)
MANHOLE = (113.6, 201.35, 17.25, 2.2, 2.1)          # x, y, 바닥 z, 한 변, 높이
# 縦坑·바닥 구멍: (이름, x, y, 아래 z, 위 z, 반폭)
SHAFTS = [("j 縦坑", 59.9, 187.2, 13.5, 25.8, 0.75), ("k 바닥 구멍", 84.2, 200.6, 18.5, 24.4, 0.6), ("c 바닥 구멍", 70.0, 203.0, 13.0, 18.4, 0.7),
          ("④ 縦坑", 96.5, 211.8, 16.6, 30.9, 0.6), ("슬롯 ① 밑동 이음", 96.6, 212.6, 16.4, 18.0, 0.6),
          ("맨홀 縦坑(막힘)", 113.6, 201.35, 19.0, 28.6, 0.45)]
# 남긴 기둥(채석장, 2.0 m 네모)·물 위 돌 발판(지름 1.3)
PILLARS = [(66.0, 190.5), (73.5, 189.6), (66.5, 203.5)] + [(x, y) for x in (81.0, 84.2, 87.4) for y in (196.2, 199.4, 202.6) if (x, y) != (84.2, 199.4)]
STONES = [(70.0, 202.0), (72.8, 204.6), (75.8, 206.8), (79.0, 204.8), (82.2, 206.6), (84.4, 204.4)]
WATER = ("물에 잠긴 아랫방", 14.3)

# 배수지(大正 煉瓦): 물칸 A·B, 管廊, 밸브실 — 바닥 높이
RF, RC, LEDGE = 21.0, 25.8, 23.6          # 물칸 바닥·천장(아치 밑)·둘레 점검 턱길 윗면
CH = [("A", 135.6, 142.6), ("B", 143.4, 150.4)]
CY0, CY1 = 189.6, 204.4
WT = 0.6                                   # 벽 두께(바깥 틀·문틀)


# ------------------------------------------------------------------ 부호 거리장
def seg_dist(P, A, B):
    """P (n,2), 선분 A→B: 거리, 매개 t(0~1)"""
    d = B - A; L2 = max(float(d @ d), 1e-12)
    t = np.clip(((P - A) @ d) / L2, 0, 1)
    Q = A + t[:, None] * d
    return np.linalg.norm(P - Q, axis=1), t


def poly_sd(P, poly):
    poly = np.asarray(poly, float); n = len(poly)
    dmin = np.full(len(P), 1e9)
    for i in range(n):
        dd, _ = seg_dist(P, poly[i], poly[(i + 1) % n]); dmin = np.minimum(dmin, dd)
    inside = MPath(poly).contains_points(P)
    return np.where(inside, -dmin, dmin)


class Grid:
    def __init__(s):
        x0, x1, y0, y1, z0, z1 = BOX
        s.xs = np.arange(x0, x1 + 1e-6, H); s.ys = np.arange(y0, y1 + 1e-6, H); s.zs = np.arange(z0, z1 + 1e-6, H)
        s.F = np.full((len(s.xs), len(s.ys), len(s.zs)), 9.0, np.float32)
        # 바위 결 잡음(벽만 흔듦 — 바닥은 평평): 1.5 m 칸 값 잡음을 매끈하게 늘림
        s.noise_c = rng.normal(0, 1, (int((x1 - x0) / 1.5) + 3, int((y1 - y0) / 1.5) + 3, int((z1 - z0) / 1.5) + 3)).astype(np.float32)

    def noise(s, X, Y, Z, amp):
        x0, _, y0, _, z0, _ = BOX
        c = np.stack([(X - x0) / 1.5, (Y - y0) / 1.5, (Z - z0) / 1.5])
        return amp * map_coordinates(s.noise_c, c.reshape(3, -1), order=1, mode="nearest").reshape(X.shape)

    def sub(s, bb):
        xa, xb, ya, yb, za, zb = bb
        ix = np.where((s.xs >= xa) & (s.xs <= xb))[0]; iy = np.where((s.ys >= ya) & (s.ys <= yb))[0]; iz = np.where((s.zs >= za) & (s.zs <= zb))[0]
        return slice(ix[0], ix[-1] + 1), slice(iy[0], iy[-1] + 1), slice(iz[0], iz[-1] + 1)

    def carve(s, bb, fn):
        sx, sy, sz = s.sub(bb)
        X, Y, Z = np.meshgrid(s.xs[sx], s.ys[sy], s.zs[sz], indexing="ij")
        d = fn(X, Y, Z)
        s.F[sx, sy, sz] = np.minimum(s.F[sx, sy, sz], d)

    def fill(s, bb, fn):                    # 공기에서 빼기(기둥·돌 발판)
        sx, sy, sz = s.sub(bb)
        X, Y, Z = np.meshgrid(s.xs[sx], s.ys[sy], s.zs[sz], indexing="ij")
        s.F[sx, sy, sz] = np.maximum(s.F[sx, sy, sz], -fn(X, Y, Z))


def room_fn(g, poly, z0, z1, step):
    def fn(X, Y, Z):
        P = np.stack([X[:, :, 0].ravel(), Y[:, :, 0].ravel()], 1)
        d2 = poly_sd(P, poly).reshape(X.shape[:2])[:, :, None]
        # 平場掘り: 위에서부터 한 켜씩 파 내려가며 벽이 조금씩 안으로 물림 → 0.3 m 격자로는 단이 톱니가 되므로 곧은 기울기(step / 1.2 m)로
        lift = np.clip(z1 - Z, 0, None) / 1.2
        w = d2 + step * lift + g.noise(X, Y, Z, 0.06)
        return np.maximum(w, np.maximum(z0 - Z, Z - z1))                    # 천장 = 처음 켜의 윗면(평평)
    return fn


def tube_fn(g, pts, kind):
    A = np.asarray(pts, float)
    def fn(X, Y, Z):
        P = np.stack([X[:, :, 0].ravel(), Y[:, :, 0].ravel()], 1)
        best = np.full(len(P), 1e9); zf = np.zeros(len(P)); w = np.zeros(len(P)); h = np.zeros(len(P))
        for i in range(len(A) - 1):
            dd, t = seg_dist(P, A[i, :2], A[i + 1, :2])
            m = dd < best
            best = np.where(m, dd, best)
            zf = np.where(m, A[i, 2] + t * (A[i + 1, 2] - A[i, 2]), zf)
            w = np.where(m, A[i, 3] + t * (A[i + 1, 3] - A[i, 3]), w)
            h = np.where(m, A[i, 4] + t * (A[i + 1, 4] - A[i, 4]), h)
        sh = X.shape[:2]
        lat = best.reshape(sh)[:, :, None]; zf = zf.reshape(sh)[:, :, None]; w = w.reshape(sh)[:, :, None]; h = h.reshape(sh)[:, :, None]
        if kind == "slot":                                               # 좁고 높은 슬롯: 위로 갈수록 좁아짐(돌결 쫓아 판 틈)
            rel = np.clip((Z - zf) / np.maximum(h, 0.1), 0, 1)
            half = w / 2 * (1.0 - 0.45 * rel)
        else:
            half = w / 2
        dw = lat - half + g.noise(X, Y, Z, 0.07 if kind == "slot" else 0.05)
        return np.maximum(dw, np.maximum(zf - Z, Z - zf - h))
    return fn


def pipe_fn(pts, r):
    A = np.asarray(pts, float)
    def fn(X, Y, Z):
        Q = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1)
        best = np.full(len(Q), 1e9)
        for i in range(len(A) - 1):
            a = A[i] + np.array([0, 0, r]); b = A[i + 1] + np.array([0, 0, r])
            d = b - a; t = np.clip(((Q - a) @ d) / (d @ d), 0, 1)
            best = np.minimum(best, np.linalg.norm(Q - (a + t[:, None] * d), axis=1))
        return (best - r).reshape(X.shape)
    return fn


def bbox_of(pts2, pad, z0, z1):
    a = np.asarray(pts2, float)
    return (a[:, 0].min() - pad, a[:, 0].max() + pad, a[:, 1].min() - pad, a[:, 1].max() + pad, z0, z1)


def build_sdf():
    g = Grid()
    labels = []                                        # (fn, bbox, 재질 종류) — 면 재질 고르기
    for (nm, poly, z0, z1, kind, step) in ROOMS:
        fn = room_fn(g, poly, z0, z1, step); bb = bbox_of(poly, 1.2, z0 - 1, z1 + 1)
        g.carve(bb, fn); labels.append((fn, bb, kind))
    for (nm, pts, sec, kind, stair) in TUBES:
        fn = tube_fn(g, pts, sec); zs = [p[2] for p in pts]; hs = [p[4] for p in pts]
        bb = bbox_of([p[:2] for p in pts], 1.5, min(zs) - 1, max(zs) + max(hs) + 1)
        g.carve(bb, fn); labels.append((fn, bb, kind))
    fn = pipe_fn(DRAIN, DRAIN_R); bb = bbox_of([p[:2] for p in DRAIN], 1.2, min(p[2] for p in DRAIN) - 1, max(p[2] for p in DRAIN) + 2)
    g.carve(bb, fn); labels.append((fn, bb, "brick"))
    for (nm, x, y, za, zb, r) in SHAFTS:
        def sf(X, Y, Z, x=x, y=y, za=za, zb=zb, r=r):
            return np.maximum(np.maximum(np.abs(X - x), np.abs(Y - y)) - r + g.noise(X, Y, Z, 0.05), np.maximum(za - Z, Z - zb))
        bb = (x - r - 1, x + r + 1, y - r - 1, y + r + 1, za - 1, zb + 1)
        g.carve(bb, sf); labels.append((sf, bb, "brick" if nm.startswith("맨홀") else "tuff"))
    mx, my, mz, ms, mh = MANHOLE
    def mh_f(X, Y, Z):
        return np.maximum(np.maximum(np.abs(X - mx), np.abs(Y - my)) - ms / 2, np.maximum(mz - Z, Z - mz - mh))
    bb = (mx - ms, mx + ms, my - ms, my + ms, mz - 1, mz + mh + 1)
    g.carve(bb, mh_f); labels.append((mh_f, bb, "brick"))
    # 진흙 구덩이(管廊 바닥 밑)
    def pit(X, Y, Z):
        return np.maximum(np.maximum(np.abs(X - 133.8), np.abs(Y - 191.2)) - 0.6, np.maximum(19.9 - Z, Z - 21.6))
    g.carve((132, 136, 189, 193, 18.5, 22.5), pit); labels.append((pit, (132, 136, 189, 193, 18.5, 22.5), "brick"))
    # 남긴 기둥·돌 발판(빼기)
    for i, (px, py) in enumerate(PILLARS):
        a = math.radians(rng.uniform(-8, 8)); ca, sa = math.cos(a), math.sin(a)
        def pf(X, Y, Z, px=px, py=py, ca=ca, sa=sa):
            u = (X - px) * ca + (Y - py) * sa; v = -(X - px) * sa + (Y - py) * ca
            return np.maximum(np.abs(u), np.abs(v)) - 1.0 + g.noise(X, Y, Z, 0.06)
        g.fill((px - 2, px + 2, py - 2, py + 2, BOX[4], BOX[5]), pf)
    for (sx_, sy_) in STONES:
        def stf(X, Y, Z, sx_=sx_, sy_=sy_):
            return np.maximum(np.hypot(X - sx_, Y - sy_) - 0.65, Z - (WATER[1] + 0.18))
        g.fill((sx_ - 1.2, sx_ + 1.2, sy_ - 1.2, sy_ + 1.2, BOX[4], WATER[1] + 1), stf)
    return g, labels


# ------------------------------------------------------------------ surface nets(공기 쪽을 보는 겉면)
def surface_nets(g):
    F = g.F; nx, ny, nz = F.shape
    S = F < 0
    # 칸(셀)마다 꼭짓점: 부호가 바뀌는 모서리 교점 평균
    c000 = F[:-1, :-1, :-1]
    corners = [F[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    offs = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cs = np.stack([c < 0 for c in corners])
    active = cs.any(0) & ~cs.all(0)
    acc = np.zeros(active.shape + (3,), np.float32); cnt = np.zeros(active.shape, np.float32)
    edges = [(a, b) for a in range(8) for b in range(a + 1, 8) if sum(abs(np.subtract(offs[a], offs[b]))) == 1]
    for a, b in edges:
        fa, fb = corners[a], corners[b]
        m = (fa < 0) != (fb < 0)
        t = np.where(m, fa / np.where(m, fa - fb, 1.0), 0.0)
        pa = np.array(offs[a], np.float32); pb = np.array(offs[b], np.float32)
        for ax in range(3):
            acc[..., ax] += np.where(m, pa[ax] + t * (pb[ax] - pa[ax]), 0.0)
        cnt += m
    vid = -np.ones(active.shape, np.int64)
    idx = np.nonzero(active)
    vid[idx] = np.arange(len(idx[0]))
    V = (np.stack(idx, 1) + acc[idx] / cnt[idx][:, None]) * H + np.array([g.xs[0], g.ys[0], g.zs[0]])
    quads = []
    # x 모서리 (i,j,k)-(i+1,j,k): 셀 (i, j-1..j, k-1..k)
    e = S[:-1, 1:-1, 1:-1] != S[1:, 1:-1, 1:-1]
    i, j, k = np.nonzero(e); j += 1; k += 1
    q = np.stack([vid[i, j - 1, k - 1], vid[i, j, k - 1], vid[i, j, k], vid[i, j - 1, k]], 1)
    flip = S[i, j, k]                                 # 공기가 낮은 x 쪽 → 법선 −x
    q[flip] = q[flip][:, ::-1]; quads.append(q)
    e = S[1:-1, :-1, 1:-1] != S[1:-1, 1:, 1:-1]
    i, j, k = np.nonzero(e); i += 1; k += 1
    q = np.stack([vid[i - 1, j, k - 1], vid[i - 1, j, k], vid[i, j, k], vid[i, j, k - 1]], 1)
    flip = S[i, j, k]
    q[flip] = q[flip][:, ::-1]; quads.append(q)
    e = S[1:-1, 1:-1, :-1] != S[1:-1, 1:-1, 1:]
    i, j, k = np.nonzero(e); i += 1; j += 1
    q = np.stack([vid[i - 1, j - 1, k], vid[i, j - 1, k], vid[i, j, k], vid[i - 1, j, k]], 1)
    flip = S[i, j, k]
    q[flip] = q[flip][:, ::-1]; quads.append(q)
    Q = np.concatenate(quads)
    # 법선이 공기 쪽을 보게: 위 정리는 "공기가 높은 쪽이면 +축" — 꼭짓점 순서가 그 반대면 뒤집음(아래에서 검사)
    return V, Q


# ------------------------------------------------------------------ 손으로 짓는 상자(배수지)
def face(M, mat, o, U, Vv, holes=()):
    """o + u·Û + v·V̂ 평면 사각형(구멍 빼고). 법선 = U × V. holes: (u0, u1, v0, v1) m."""
    o = np.asarray(o, float); U = np.asarray(U, float); Vv = np.asarray(Vv, float)
    lu, lv = np.linalg.norm(U), np.linalg.norm(Vv); eu, ev = U / lu, Vv / lv
    us = sorted({0.0, lu, *[min(max(h[0], 0), lu) for h in holes], *[min(max(h[1], 0), lu) for h in holes]})
    vs = sorted({0.0, lv, *[min(max(h[2], 0), lv) for h in holes], *[min(max(h[3], 0), lv) for h in holes]})
    for a, b in zip(us, us[1:]):
        for c, d in zip(vs, vs[1:]):
            mu, mv = (a + b) / 2, (c + d) / 2
            if any(h[0] < mu < h[1] and h[2] < mv < h[3] for h in holes): continue
            P = lambda u, v: tuple(o + eu * u + ev * v)
            M.quad(mat, P(a, c), P(b, c), P(b, d), P(a, d))


def box_out(M, mat, x0, x1, y0, y1, z0, z1, skip=()):
    """바깥을 보는 상자(기둥·턱·계단 단)."""
    if "bottom" not in skip: face(M, mat, (x0, y0, z0), (0, y1 - y0, 0), (x1 - x0, 0, 0))
    if "top" not in skip: face(M, mat, (x0, y0, z1), (x1 - x0, 0, 0), (0, y1 - y0, 0))
    face(M, mat, (x0, y0, z0), (x1 - x0, 0, 0), (0, 0, z1 - z0))
    face(M, mat, (x1, y1, z0), (x0 - x1, 0, 0), (0, 0, z1 - z0))
    face(M, mat, (x1, y0, z0), (0, y1 - y0, 0), (0, 0, z1 - z0))
    face(M, mat, (x0, y1, z0), (0, y0 - y1, 0), (0, 0, z1 - z0))


class Room:
    """안을 보는 반듯한 방(벽 두께 WT). holes[면] = [(u0,u1,v0,v1)], 면: s n w e (벽: u = 가로 m, v = 높이 m), floor·ceil (u = x, v = y)"""
    def __init__(s, nm, x0, x1, y0, y1, z0, z1, wall, floor, ceil):
        s.nm, s.b = nm, (x0, x1, y0, y1, z0, z1); s.mats = (wall, floor, ceil)
        s.holes = {k: [] for k in ("s", "n", "w", "e", "floor", "ceil")}; s.outer = []

    def hole(s, side, u0, u1, v0, v1, frame=False):
        """frame=True: 바위와 닿는 구멍 → 문틀 + 바깥 틀(1 m)."""
        s.holes[side].append((u0, u1, v0, v1)); s.outer.append((side, u0, u1, v0, v1, frame))

    def build(s, M):
        x0, x1, y0, y1, z0, z1 = s.b; w, f, c = s.mats
        face(M, f, (x0, y0, z0), (x1 - x0, 0, 0), (0, y1 - y0, 0), s.holes["floor"])
        face(M, c, (x0, y1, z1), (x1 - x0, 0, 0), (0, y0 - y1, 0), [(h[0], h[1], (y1 - y0) - h[3], (y1 - y0) - h[2]) for h in s.holes["ceil"]])
        # 벽(안쪽 법선, 법선 = U × V): s 벽은 U = −x 로 놓아야 +y
        face(M, w, (x1, y0, z0), (x0 - x1, 0, 0), (0, 0, z1 - z0), [(x1 - x0 - h[1], x1 - x0 - h[0], h[2], h[3]) for h in s.holes["s"]])
        face(M, w, (x0, y1, z0), (x1 - x0, 0, 0), (0, 0, z1 - z0), s.holes["n"])
        face(M, w, (x0, y0, z0), (0, y1 - y0, 0), (0, 0, z1 - z0), s.holes["w"])
        face(M, w, (x1, y1, z0), (0, y0 - y1, 0), (0, 0, z1 - z0), [(y1 - y0 - h[1], y1 - y0 - h[0], h[2], h[3]) for h in s.holes["e"]])
        for (side, u0, u1, v0, v1, frame) in s.outer:
            s._jamb(M, side, u0, u1, v0, v1, frame)

    def _jamb(s, M, side, u0, u1, v0, v1, frame):
        x0, x1, y0, y1, z0, z1 = s.b; w = s.mats[0]; t = WT
        if side in ("s", "n"):
            yi = y0 if side == "s" else y1; yo = yi - t if side == "s" else yi + t
            xa, xb, za, zb = x0 + u0, x0 + u1, z0 + v0, z0 + v1
            box_in(M, w, xa, xb, min(yi, yo), max(yi, yo), za, zb, skip=("s", "n"))
            if frame:
                hole = [(1, 1 + xb - xa, 1, 1 + zb - za)]
                if side == "s": face(M, w, (xa - 1, yo, za - 1), (xb - xa + 2, 0, 0), (0, 0, zb - za + 2), hole)
                else: face(M, w, (xb + 1, yo, za - 1), (-(xb - xa + 2), 0, 0), (0, 0, zb - za + 2), hole)
        elif side in ("w", "e"):
            xi = x0 if side == "w" else x1; xo = xi - t if side == "w" else xi + t
            ya, yb, za, zb = y0 + u0, y0 + u1, z0 + v0, z0 + v1
            box_in(M, w, min(xi, xo), max(xi, xo), ya, yb, za, zb, skip=("w", "e"))
            if frame:
                hole = [(1, 1 + yb - ya, 1, 1 + zb - za)]
                if side == "e": face(M, w, (xo, ya - 1, za - 1), (0, yb - ya + 2, 0), (0, 0, zb - za + 2), hole)
                else: face(M, w, (xo, yb + 1, za - 1), (0, -(yb - ya + 2), 0), (0, 0, zb - za + 2), hole)
        elif side == "floor":
            xa, xb, ya, yb = x0 + u0, x0 + u1, y0 + v0, y0 + v1; za, zb = z0 - t, z0
            box_in(M, w, xa, xb, ya, yb, za, zb, skip=("floor", "ceil"))
            if frame: face(M, w, (xa - 1, yb + 1, za), (xb - xa + 2, 0, 0), (0, -(yb - ya + 2), 0), [(1, 1 + xb - xa, 1, 1 + yb - ya)])


def box_in(M, mat, x0, x1, y0, y1, z0, z1, skip=()):
    """안을 보는 상자 면(문틀·통로). skip: s n w e floor ceil"""
    if "floor" not in skip: face(M, mat, (x0, y0, z0), (x1 - x0, 0, 0), (0, y1 - y0, 0))
    if "ceil" not in skip: face(M, mat, (x0, y1, z1), (x1 - x0, 0, 0), (0, y0 - y1, 0))
    if "s" not in skip: face(M, mat, (x1, y0, z0), (x0 - x1, 0, 0), (0, 0, z1 - z0))
    if "n" not in skip: face(M, mat, (x0, y1, z0), (x1 - x0, 0, 0), (0, 0, z1 - z0))
    if "w" not in skip: face(M, mat, (x0, y0, z0), (0, y1 - y0, 0), (0, 0, z1 - z0))
    if "e" not in skip: face(M, mat, (x1, y1, z0), (0, y0 - y1, 0), (0, 0, z1 - z0))


def reservoir(M, extra):
    """물칸 A·B + 管廊 + 밸브실. extra = 표(떡밥·표지·쇠 계단 자리 등)에 보탤 dict."""
    rooms = []
    for (nm, x0, x1) in CH:
        r = Room("물칸 " + nm, x0, x1, CY0, CY1, RF, RC, "Q_brick", "Q_brick_floor", "Q_brick"); rooms.append(r)
    A, B = rooms
    # 가운데 벽 연통구(바닥 높이 1.2 × 1.2, 두 곳) — A 의 e 벽·B 의 w 벽
    for yy in (191.4, 202.6):
        A.hole("e", yy - 0.6 - CY0, yy + 0.6 - CY0, 0, 1.2); B.hole("w", yy - 0.6 - CY0, yy + 0.6 - CY0, 0, 1.2)
    A.outer = [o for o in A.outer if o[0] != "e"]                       # 문틀은 B 쪽에서 한 번만(벽 두께 0.8 은 아래 따로)
    B.outer = [o for o in B.outer if o[0] != "w"]
    for yy in (191.4, 202.6):
        box_in(M, "Q_brick", 142.6, 143.4, yy - 0.6, yy + 0.6, RF, RF + 1.2, skip=("w", "e"))
    # e: 물칸 B 북벽 금(슬롯 ② 끝, 바닥 위 2.5 m)
    B.hole("n", 146.3 - 143.4, 147.3 - 143.4, 2.45, 4.15, frame=True)
    # 넘침 수로 구멍(B 남벽, 바닥 높이 0.75)
    B.hole("s", 149.2 - 143.4, 149.95 - 143.4, 0.0, 0.75, frame=True)
    # 管廊 ↔ 물칸 A: 아래 문(남쪽) + 위 문(턱길 북쪽 끝)
    G = Room("管廊", 132.4, 134.8, 190.2, 203.4, RF, 26.6, "Q_conc", "Q_conc", "Q_conc"); rooms.append(G)
    G.hole("e", 191.0 - 190.2, 192.2 - 190.2, 0, 2.0); A.hole("w", 191.0 - CY0, 192.2 - CY0, 0, 2.0)
    G.hole("e", 202.5 - 190.2, 203.3 - 190.2, LEDGE - RF, LEDGE - RF + 2.0); A.hole("w", 202.5 - CY0, 203.3 - CY0, LEDGE - RF, LEDGE - RF + 2.0)
    box_in(M, "Q_conc", 134.8, 135.6, 191.0, 192.2, RF, RF + 2.0, skip=("w", "e"))           # 管廊–물칸 사이 0.8 m 벽 문틀
    box_in(M, "Q_conc", 134.8, 135.6, 202.5, 203.3, LEDGE, LEDGE + 2.0, skip=("w", "e"))
    G.hole("floor", 133.2 - 132.4, 134.4 - 132.4, 190.6 - 190.2, 191.8 - 190.2, frame=True)   # 진흙 구덩이
    # 밸브실(위, 바닥 24.0) ↔ 管廊 북쪽 끝 계단 위 층계참
    V = Room("밸브실", 131.2, 135.6, 203.4 + 0.6, 207.4, LEDGE, 26.6, "Q_conc", "Q_conc", "Q_conc"); rooms.append(V)
    V.hole("s", 132.4 - 131.2, 134.8 - 131.2, 0, 2.3); G.hole("n", 0, 134.8 - 132.4, LEDGE - RF, LEDGE - RF + 2.3)
    box_in(M, "Q_conc", 132.4, 134.8, 203.4, 204.0, LEDGE, LEDGE + 2.3, skip=("s", "n"))
    V.hole("w", 204.4 - 204.0, 205.6 - 204.0, 0, 2.2, frame=True)        # 입구 ① 굴
    for r in rooms: r.build(M)
    # 管廊 북쪽: 층계참(24.0) + 콘크리트 계단(m) 21.0 → 24.0
    box_out(M, "Q_conc", 132.4, 134.8, 202.4, 203.4, RF, LEDGE, skip=("bottom",))
    n = int(round((LEDGE - RF) / 0.2)); run = 0.27
    for k in range(n):
        ya = 202.4 - (k + 1) * run; top = LEDGE - k * 0.2
        box_out(M, "Q_conc", 132.5, 134.7, ya, ya + run, RF, top, skip=("bottom",))
    # 큰 쇠관(管廊 서벽 따라, 지름 0.6 → 네모 자리)
    box_out(M, "Q_iron", 132.45, 133.05, 192.2, 198.0, RF + 0.2, RF + 0.8)
    # 물칸 안: 導流壁 3 겹(높이 3.0, 두께 0.3, 번갈아 한쪽 트임) + 벽돌 기둥 숲(0.5) + 둘레 점검 턱길(+24.0, 폭 0.7) + 쇠 난간
    for ci, (nm, x0, x1) in enumerate(CH):
        for k, yy in enumerate((193.2, 196.8, 200.4)):
            gap_left = (k + ci) % 2 == 0
            xa, xb = (x0 + 1.8, x1) if gap_left else (x0, x1 - 1.8)
            box_out(M, "Q_brick", xa, xb, yy - 0.15, yy + 0.15, RF, RF + 3.0, skip=("bottom",))
        for xx in np.arange(x0 + 1.2, x1 - 0.5, 1.9):
            for yy in np.arange(191.0, 204.0, 1.8):
                if any(abs(yy - b) < 0.5 for b in (193.2, 196.8, 200.4)): continue
                box_out(M, "Q_brick", xx - 0.25, xx + 0.25, yy - 0.25, yy + 0.25, RF, RC, skip=("bottom", "top"))
        # 천장 아치 띠(기둥 줄 위 보 — 아치 받침 자리)
        for xx in np.arange(x0 + 1.2, x1 - 0.5, 1.9):
            box_out(M, "Q_brick", xx - 0.25, xx + 0.25, CY0, CY1, RC - 0.45, RC, skip=("top",))
        segs = [("s", x0, x1, CY0, CY0 + 0.7), ("n", x0, x1, CY1 - 0.7, CY1), ("w", x0, x0 + 0.7, CY0 + 0.7, CY1 - 0.7), ("e", x1 - 0.7, x1, CY0 + 0.7, CY1 - 0.7)]
        for (side, xa, xb, ya, yb) in segs:
            cuts = []
            if nm == "B" and side == "n": cuts = [(145.4, 148.6)]          # e 아래 턱길은 무너짐(한쪽만: 다시 못 올라감)
            if nm == "B" and side == "s": cuts = [(148.95, 149.65)]     # g 계단 머리
            if nm == "A" and side == "n": cuts_r = [(137.7, 138.3)]

            if not (nm == "A" and side == "n"): cuts_r = []
            if nm == "B" and side == "s": cuts_r, cuts = cuts, []
            def cut(spans, cs):
                for (c0, c1) in cs:
                    spans = [(a, min(b, c0)) for a, b in spans if a < c0] + [(max(a, c1), b) for a, b in spans if b > c1]
                return spans
            full = [(xa, xb)] if side in ("s", "n") else [(ya, yb)]
            for (a, b) in cut(full, cuts):
                if side in ("s", "n"): box_out(M, "Q_conc", a, b, ya, yb, LEDGE - 0.2, LEDGE)
                else: box_out(M, "Q_conc", xa, xb, a, b, LEDGE - 0.2, LEDGE)
            for (a, b) in cut(cut(full, cuts), cuts_r):
                if side in ("s", "n"): yr = yb if side == "s" else ya; _rail(M, (a, yr), (b, yr))
                else: xr = xb if side == "w" else xa; _rail(M, (xr, a), (xr, b))
        # 무너진 턱길 잔해(바닥에)
        if nm == "B":
            for (dx, dy, s_) in ((145.9, 203.0, 0.7), (147.4, 202.6, 0.9), (146.6, 201.9, 0.5)):
                box_out(M, "Q_conc", dx - s_, dx + s_, dy - 0.35, dy + 0.35, RF, RF + 0.25)
    # g·h 쇠 발판 계단(턱길 → 바닥): g = B 남동, h = A 북서
    _steel_stair(M, 149.3, 190.3, (0, 1), extra, "g")       # B 남쪽 턱길 동쪽 → 북쪽으로(導流壁 동쪽 트임 안)
    _steel_stair(M, 138.0, 203.4, (1, 0), extra, "h")       # A 북쪽 턱길 → 동쪽으로(기둥 줄 사이)
    # 넘침 수로 쇠창살 둘(B 남벽 바로 바깥·수로 중간) — 사이에 떡밥
    for (gx, gy) in ((149.575, 189.3), (148.6, 185.2)):
        for k in range(5):
            xx = gx - 0.3 + k * 0.15
            box_out(M, "Q_iron", xx - 0.015, xx + 0.015, gy - 0.015, gy + 0.015, RF - 0.8 if gy < 186 else RF, RF + 0.75)
    return rooms


def _rail(M, a, b):
    a = np.asarray(a, float); b = np.asarray(b, float); L = np.linalg.norm(b - a)
    if L < 0.3: return
    n = max(int(L / 1.5), 1)
    for k in range(n + 1):
        p = a + (b - a) * k / n
        box_out(M, "Q_iron", p[0] - 0.025, p[0] + 0.025, p[1] - 0.025, p[1] + 0.025, LEDGE, LEDGE + 1.0, skip=("bottom",))
    lo = np.minimum(a, b); hi = np.maximum(a, b)
    box_out(M, "Q_iron", lo[0] - 0.02, hi[0] + 0.02, lo[1] - 0.02, hi[1] + 0.02, LEDGE + 0.96, LEDGE + 1.02)
    box_out(M, "Q_iron", lo[0] - 0.015, hi[0] + 0.015, lo[1] - 0.015, hi[1] + 0.015, LEDGE + 0.5, LEDGE + 0.54)


def _steel_stair(M, x, y, d, extra, key):
    """턱길(LEDGE) 끝 (x, y) 에서 수평 방향 d 로 바닥(RF)까지 내려가는 쇠 발판 계단(폭 0.6)."""
    n = int(round((LEDGE - RF) / 0.2)); run = 0.25; w = 0.6
    d = np.asarray(d, float); nrm = np.array([-d[1], d[0]])
    p0 = np.array([x, y])
    for k in range(n):
        top = LEDGE - k * 0.2
        a = p0 + d * k * run; b = p0 + d * (k + 1) * run
        _prism(M, "Q_iron", [a + nrm * w / 2, b + nrm * w / 2, b - nrm * w / 2, a - nrm * w / 2], top - 0.05, top)
    end = p0 + d * n * run
    for sgn in (1, -1):                                                      # 옆판 둘(기운 판 대신 낮은 상자)
        o = nrm * sgn * (w / 2 + 0.03)
        _prism(M, "Q_iron", [p0 + o - nrm * 0.02, end + o - nrm * 0.02, end + o + nrm * 0.02, p0 + o + nrm * 0.02], RF, RF + 0.15)
    extra.setdefault("stairs", []).append({"id": key, "top": [x, y, LEDGE], "foot": [round(end[0], 2), round(end[1], 2), RF]})


def stair_steps(M, pts, mat):
    """기울기 20° 넘는 굴 토막에 단 상자를 얹음(충돌·보기)."""
    A = np.asarray(pts, float)
    for i in range(len(A) - 1):
        p, q = A[i], A[i + 1]
        L = math.hypot(*(q[:2] - p[:2])); dz = q[2] - p[2]
        if L < 0.1 or abs(dz) / L < math.tan(math.radians(20)): continue
        n = max(int(round(abs(dz) / 0.2)), 1); w = min(p[3], q[3]) * 0.92
        d = (q[:2] - p[:2]) / L; nrm = np.array([-d[1], d[0]])
        lo_end = p if dz < 0 else q
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n
            # 단 윗면 높이 = 그 단의 높은 쪽 끝 바닥
            za = p[2] + dz * t0; zb = p[2] + dz * t1; top = max(za, zb)
            c0 = p[:2] + (q[:2] - p[:2]) * t0; c1 = p[:2] + (q[:2] - p[:2]) * t1
            quad = [c0 + nrm * w / 2, c1 + nrm * w / 2, c1 - nrm * w / 2, c0 - nrm * w / 2]
            base = min(float(A[:, 2].min()), za, zb) - 0.25           # 방 안으로 내려오는 곳도 단 밑이 차 있게(뜬 톱니 금지)
            _prism(M, mat, quad, base, top)


def _prism(M, mat, quad, z0, z1):
    q = [np.asarray(v, float) for v in quad]
    # 반시계 맞춤
    area = sum(q[i][0] * q[(i + 1) % 4][1] - q[(i + 1) % 4][0] * q[i][1] for i in range(4))
    if area < 0: q = q[::-1]
    P = lambda v, z: (v[0], v[1], z)
    M.quad(mat, P(q[0], z1), P(q[1], z1), P(q[2], z1), P(q[3], z1))
    for i in range(4):
        a, b = q[i], q[(i + 1) % 4]
        M.quad(mat, P(a, z0), P(b, z0), P(b, z1), P(a, z1))


# ------------------------------------------------------------------ 땅 높이
def ground_fn():
    for d in (os.path.join(ROOT, "game10/data"), os.path.join(ROOT, "ue/Asagiri/Import")):
        hj, hn = os.path.join(d, "height.json"), os.path.join(d, "height.npy")
        if os.path.exists(hj) and os.path.exists(hn):
            meta = json.load(open(hj)); Hh = np.load(hn)
            def g(x, y):
                i = np.clip(np.round((np.asarray(x) - meta["x0"]) / meta["step"]).astype(int), 0, meta["nx"] - 1)
                j = np.clip(np.round((np.asarray(y) - meta["y0"]) / meta["step"]).astype(int), 0, meta["ny"] - 1)
                return Hh[j, i]
            return g
    return None


# ------------------------------------------------------------------ 표(떡밥·이스터에그·길잡이·오르내림·입구)
MARKS = [
    # (종류, id, x, y, z, 설명)
    ("bait", "B1_box", 113.2, 220.6, 24.5, "本殿 바로 밑 석실의 상자 — 후속작 떡밥(열쇠 구멍, 안 열림)"),
    ("bait", "B2_grate", 149.1, 187.2, 20.6, "넘침 수로 두 쇠창살 사이 물건 — 손 안 닿음(③ 개울 돌방 쪽에서 보임)"),
    ("bait", "B3_underwater", 77.4, 211.0, 13.0, "물에 잠긴 방 바닥에 가라앉은 것 — 물 밖에서 비치기만"),
    ("egg", "E1_mason", 60.2, 214.0, 20.0, "석공 방: 석공 도구·작업 장부(大正 날짜) — 보상"),
    ("egg", "E2_names", 84.2, 202.6, 18.5, "기둥 숲 방 기둥: 옛 석공들이 새긴 이름·키 재기 금"),
    ("egg", "E3_offering", 119.6, 221.4, 19.4, "本殿 밑 방 ②: 누가 몰래 둔 공양물(최근 것) — 누가 드나든다"),
    ("egg", "E4_view", 84.2, 201.8, 24.0, "윗 굴방 바닥 구멍가: 기둥 숲을 내려다보는 자리(사진 찍기 좋은 곳)"),
    ("guide", "G1_mark", 78.0, 187.2, 25.0, "옛 석공 표시(山 자 각인) — 앞방 계단 머리, 채석장 쪽 길잡이"),
    ("guide", "G2_mark", 90.4, 210.6, 14.6, "석공 표시 — 슬롯 ① 들머리"),
    ("guide", "G3_plateA", 136.0, 196.0, 22.2, "물칸 번호판 「第一號池」(벽돌 벽)"),
    ("guide", "G4_plateB", 150.0, 197.0, 22.2, "물칸 번호판 「第二號池」"),
    ("guide", "G6_manhole", 113.6, 202.2, 17.25, "맨홀방 벽 「排泥管 第三人孔」 판 — 관이 어디로 가는지 알려 줌"),
    ("guide", "G5_valve", 133.4, 206.8, 24.0, "밸브실 제수 밸브 핸들(돌려지지 않음)·大正 銘板"),
]
CLIMBS = [  # (id, 아래 발 자리, 위 올라선 자리, 벽 점, 한쪽만?)
    ("j", (59.9, 187.2, 13.5), (60.4, 189.4, 23.4), (59.9, 187.95), False),
    ("k", (84.2, 200.6, 18.5), (84.2, 202.4, 24.0), (84.2, 201.2), False),
    ("c", (70.0, 203.0, 13.0), (70.0, 204.8, 18.0), (70.0, 203.7), False),
    ("④", (96.5, 211.8, 16.6), (96.5, 211.8, 30.9), (96.5, 212.4), False),
]
ENTRANCES = [
    {"id": "②", "what": "무너진 物置 바닥 밑 돌계단(石出し口)", "at": [86.6, 187.4], "floor": 29.2, "dir_in": [0.24, 0.97],
     "need": "物置 마루 꺼짐 + 계단 머리 1.1 m 폭 땅 구멍(이 자리 땅 칸 지우기). 밖에서 안 보이게 物置 벽·짐으로 가림."},
    {"id": "①", "what": "HID00 옛 우물 옆 法面 덤불 속 철문(대정 배수지 점검구)", "at": [130.0, 189.7], "floor": 29.4, "dir_in": [0.14, 0.99],
     "need": "철문 + 콘크리트 문틀(폭 1.3, 높이 2.25) 法面에 박기, 앞은 덤불. 굴은 북쪽으로 계단 내려감."},
    {"id": "④", "what": "末社 뒤 돌뚜껑(縦坑 위, 안에서만 열림)", "at": [96.5, 211.8], "floor": 30.9, "dir_in": [0, 0],
     "need": "末社 뒤 1.2 m 네모 돌뚜껑(땅 칸 구멍 1.2 m). 밖에서는 안 열림 = 평범한 돌판."},
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, "game10/data/secret"))
    ap.add_argument("--plan", default="")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    g, labels = build_sdf()
    V, Q = surface_nets(g)
    M = Mesh(uv="aligned")
    extra = {}
    rooms = reservoir(M, extra)
    # 배수지 상자 바깥 경계 안의 바위 면은 지움
    cen = V[Q].mean(1)
    keep = np.ones(len(Q), bool)
    for r in rooms:
        x0, x1, y0, y1, z0, z1 = r.b
        keep &= ~((cen[:, 0] > x0 - WT) & (cen[:, 0] < x1 + WT) & (cen[:, 1] > y0 - WT) & (cen[:, 1] < y1 + WT) & (cen[:, 2] > z0 - WT) & (cen[:, 2] < z1 + WT))
    Q = Q[keep]; cen = cen[keep]
    # 면 법선(공기 쪽) 검사: 법선 방향으로 조금 간 곳이 공기여야 함
    n = np.cross(V[Q[:, 1]] - V[Q[:, 0]], V[Q[:, 2]] - V[Q[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    probe = cen + n * H * 0.8
    pi = np.clip(np.round((probe - np.array([g.xs[0], g.ys[0], g.zs[0]])) / H).astype(int), 0, np.array(g.F.shape) - 1)
    air = g.F[pi[:, 0], pi[:, 1], pi[:, 2]] < 0
    if air.mean() < 0.5:
        Q = Q[:, ::-1]; n = -n; air = ~air
    print(f"[secret] 바위 면 {len(Q)} 사각형, 법선 공기 쪽 {air.mean() * 100:.1f}%")
    # 재질: 가장 가까운(SDF 가장 작은) 덩이의 종류 + 바닥/벽/천장
    best = np.full(len(Q), 1e9); kind = np.array(["tuff"] * len(Q), object)
    for (fn, bb, kd) in labels:
        m = (cen[:, 0] >= bb[0]) & (cen[:, 0] <= bb[1]) & (cen[:, 1] >= bb[2]) & (cen[:, 1] <= bb[3]) & (cen[:, 2] >= bb[4]) & (cen[:, 2] <= bb[5])
        if not m.any(): continue
        c = cen[m]
        X = c[:, 0][:, None, None]; Y = c[:, 1][:, None, None]; Z = c[:, 2][:, None, None]
        try:
            d = np.abs(np.asarray(fn(np.broadcast_to(X, (len(c), 1, 1)).copy(), np.broadcast_to(Y, (len(c), 1, 1)).copy(), Z.copy())).reshape(-1))
        except Exception:
            continue
        idx = np.nonzero(m)[0]; better = d < best[idx]
        best[idx[better]] = d[better]; kind[idx[better]] = kd
    up = n[:, 2]
    water_poly = MPath(np.asarray([r for r in ROOMS if r[0] == WATER[0]][0][1]))
    mats = np.empty(len(Q), object)
    for qi in range(len(Q)):
        kd = kind[qi]
        if kd == "brick": mat = "Q_brick"
        elif kd == "conc": mat = "Q_conc"
        elif kd == "cut": mat = "Q_tuff_cut" if up[qi] < 0.7 else "Q_tuff_floor"
        else: mat = "Q_tuff_floor" if up[qi] > 0.7 else ("Q_tuff_ceil" if up[qi] < -0.7 else "Q_tuff")
        if up[qi] > 0.7 and cen[qi, 2] < WATER[1] - 0.1 and water_poly.contains_point(cen[qi, :2]): mat = "Q_mud"
        mats[qi] = mat
    for mat in sorted(set(mats)):                    # 재질마다 정점 공유(매끈한 바위 음영, 파일 작게)
        q = Q[mats == mat]
        u, inv = np.unique(q.ravel(), return_inverse=True)
        qq = inv.reshape(-1, 4)
        I = np.concatenate([qq[:, [0, 1, 2]], qq[:, [0, 2, 3]]], 1).reshape(-1, 3)
        M.grid(mat, V[u], I)
    # 물 낯(물에 잠긴 방): 다각형 부채꼴(충돌 없음 — Secret10 이 뺌)
    wp = np.asarray([r for r in ROOMS if r[0] == WATER[0]][0][1]); c0 = wp.mean(0)
    for i in range(len(wp)):
        p, q = wp[i], wp[(i + 1) % len(wp)]
        M.tri("Q_water", (c0[0], c0[1], WATER[1]), (p[0], p[1], WATER[1]), (q[0], q[1], WATER[1]))
    # 바위 쪽 계단 단
    for (nm, pts, sec, kd, stair) in TUBES:
        if stair: stair_steps(M, pts, {"conc": "Q_conc", "cut": "Q_tuff_cut"}.get(kd, "Q_tuff_cut"))
    # 표지 상자(떡밥 = 주황, 보상 = 노랑, 길잡이 = 파랑): 0.4 m
    for (kd, mid, x, y, z, s) in MARKS:
        mat = {"bait": "Q_bait", "egg": "Q_egg", "guide": "Q_guide"}[kd]
        box_out(M, mat, x - 0.2, x + 0.2, y - 0.2, y + 0.2, z, z + 0.4)
    # 덮개 검사
    gf = ground_fn(); cover = {}
    if gf is not None:
        air_idx = np.nonzero(g.F < 0)
        P = np.stack([g.xs[air_idx[0]], g.ys[air_idx[1]], g.zs[air_idx[2]]], 1)
        gz = gf(P[:, 0], P[:, 1]); c = gz - P[:, 2]
        bad = c < 1.2
        ent = np.array([e["at"] for e in ENTRANCES] + [[MANHOLE[0], MANHOLE[1]]])
        near = np.min(np.hypot(P[:, None, 0] - ent[None, :, 0], P[:, None, 1] - ent[None, :, 1]), 1) < 7.0
        bad &= ~near
        cover = {"min_cover_m": round(float(c[~near].min()), 2), "thin_points": int(bad.sum())}
        if bad.any():
            print("[secret] 덮개 1.2 m 안 되는 곳(입구 7 m 밖):", np.unique(np.round(P[bad][:, :2] / 2) * 2, axis=0)[:12].tolist())
        for r in rooms:
            x0, x1, y0, y1, z0, z1 = r.b
            gmin = float(np.min(gf(np.linspace(x0, x1, 9)[:, None].repeat(9, 1).ravel(), np.linspace(y0, y1, 9)[None, :].repeat(9, 0).ravel())))
            print(f"[secret] {r.nm}: 천장 {z1:.1f} 땅 최저 {gmin:.1f} → 덮개 {gmin - z1 - WT:.1f} m")
        print("[secret] 덮개", cover)
    write_glb(os.path.join(a.out, "SM_Secret.glb"), M, {k: hexc(v) for k, v in COLS.items()})
    tab = {"doc": "숨은 지하 비밀 공간(tools/secret/make_secret.py). 좌표 설계 m (x 동, y 북, z 위).",
           "bounds": list(BOX), "water": {"room": WATER[0], "z": WATER[1], "poly": [list(map(float, p)) for p in [r for r in ROOMS if r[0] == WATER[0]][0][1]]},
           "manhole": {"at": list(MANHOLE[:3]), "note": "진흙 관 가운데 맨홀방, 위 縦坑은 마개로 막힘"},
           "marks": [{"kind": k, "id": i, "at": [x, y, z], "note": s} for (k, i, x, y, z, s) in MARKS],
           "climbs": [{"id": i, "foot": list(f), "land": list(l), "at": list(w), "oneway": o} for (i, f, l, w, o) in CLIMBS],
           "oneway_drops": [{"id": "e", "from": [146.8, 204.0, 23.5], "to": [146.8, 202.8, RF], "note": "물칸 B 북벽 금 → 2.5 m 뛰어내림(무너진 턱길 자리)"}],
           "entrances": ENTRANCES, "rooms": [{"name": r[0], "floor": r[2], "ceil": r[3]} for r in ROOMS] +
           [{"name": r.nm, "box": list(r.b)} for r in rooms], "cover": cover, **extra}
    json.dump(tab, open(os.path.join(a.out, "secret.json"), "w"), ensure_ascii=False, indent=1)
    if a.plan: draw_plan(g, a.plan)


def draw_plan(g, path):
    import matplotlib; matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    plt.rcParams['font.family'] = ['WenQuanYi Zen Hei']
    lv = [("위 +23~27", 23.0, 27.0), ("가운데 +18~22", 18.0, 22.5), ("아래 +13~17", 13.0, 17.5)]
    fig, axs = plt.subplots(3, 1, figsize=(16, 22))
    for ax, (t, za, zb) in zip(axs, lv):
        k0, k1 = np.searchsorted(g.zs, za), np.searchsorted(g.zs, zb)
        air = (g.F[:, :, k0:k1] < 0).any(2)
        ax.imshow(air.T, origin="lower", extent=(g.xs[0], g.xs[-1], g.ys[0], g.ys[-1]), cmap="Greys", alpha=0.8)
        for (nm, poly, z0, z1, kd, st) in ROOMS:
            if z0 <= zb and z1 >= za:
                c = np.mean(poly, 0); ax.text(c[0], c[1], nm, fontsize=9, ha="center", color="#a03000")
        for (nm, x0, x1) in CH: ax.add_patch(plt.Rectangle((x0, CY0), x1 - x0, CY1 - CY0, fc="none", ec="#b0563a", lw=2))
        ax.set_title(t); ax.set_aspect("equal"); ax.grid(alpha=0.3)
    fig.tight_layout(); fig.savefig(path, dpi=80)


if __name__ == "__main__":
    main()
