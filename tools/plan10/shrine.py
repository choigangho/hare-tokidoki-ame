"""朝霧神社 경내(境内) 배치 — 비탈을 깎은 단 2개 + 건물·도리이 자리(결정적).

지금까지 경내는 SHRINE_BOX(집 안 들어오는 상자)만 있고 땅은 그냥 0.55 m/m 비탈이었음(拝殿 자리 y 210 이 +37 m).
일본 산비탈 신사 마감 방식: 참도 끝 마당(下の段)을 깎아 평평하게 → 拝殿, 뒤에 석축 한 단 올려 本殿(上の段),
그 뒤·옆은 法面(1:1 흙 비탈)으로 자연 땅에 잇고 그 위를 鎮守の森(삼나무·녹나무 숲)이 덮음.

- grade.height_grid() 가 carve(G) 를 불러 지형을 깎음(make_meshes.py 의 SM_Terrain 에 반영).
- tools/ue/make_scenery.py 가 BLD·TORII·LANTERN 으로 건물·석축·도리이를 지음(SM_Shrine).
좌표: 설계 m(x 동, y 북, z 위).
"""
import numpy as np

# 단(段): (이름, x0, x1, y0, y1, 높이). 下の段 높이 = 경내 길(SK·UK) 높이 31.0
TERR = [
    ("shita", 91.0, 135.0, 192.5, 212.5, 31.0),     # 下の段: 拝殿·手水舎·社務所·御神木·축제 노점 자리
    ("ue",    102.0, 124.0, 213.6, 223.5, 35.0),    # 上の段: 本殿(玉垣 안), 석축 4 m 위
]
SLOPE = 1.0          # 法面 기울기(높이/거리) — 단 밖으로 이 기울기로 자연 땅까지
ROUND = 3.0          # 단 모서리 둥글게(m)

# 건물 바닥(가운데 x, y, 가로 w, 세로 d, 바닥 높이, 종류). 앞 = 남(-y) 쪽.
BLD = [
    ("haiden",  113.0, 208.4, 10.0, 7.0, 31.0),     # 拝殿 入母屋, 앞 계단이 KEI(113,205) 에 닿음
    ("honden",  113.0, 218.8, 4.6, 4.6, 35.0),      # 本殿 流造, 玉垣 안
    ("chozuya", 102.5, 198.5, 3.2, 2.4, 31.0),      # 手水舎(기둥 4 + 지붕 + 물통 돌)
    ("shamusho", 126.0, 199.0, 7.0, 4.5, 31.0),     # 社務所·授与所
    ("kagura",  125.0, 207.5, 5.0, 4.0, 31.0),      # 神楽殿(작은 무대, 열린 벽)
    ("massha",  96.0, 209.0, 2.0, 1.6, 31.0),       # 末社 작은 사당 둘
    ("massha",  99.0, 210.2, 1.6, 1.4, 31.0),
]
TORII = [  # (x, y, 바닥 높이, 기둥 사이 폭, 높이, 종류)
    (113.0, 187.0, 29.39, 4.2, 5.6, "ni"),          # 二の鳥居(돌계단 꼭대기, 학교 옥상 시선 끝) — 주홍 칠
    (113.0, 168.6, 26.0, 3.4, 4.4, "ichi"),         # 一の鳥居(L26 골목 쪽 돌계단 아래) — 돌
]
LANTERN = [(110.0, 195.0), (116.0, 195.0), (110.0, 201.5), (116.0, 201.5)]   # 石燈籠(참도 양옆)
KOMAINU = [(110.6, 203.6), (115.4, 203.6)]                                    # 狛犬
GOSHINBOKU = (100.5, 204.0)       # 御神木(녹나무, 금줄) — 마을 어디서나 보이는 표지(높이 약 24 m)
STONE_WALL = [(102.0, 124.0, 213.0, 31.0, 35.0)]   # 上の段 앞 석축: x0, x1, 벽면 y, 아래, 위


def _rect_d(px, py, x0, x1, y0, y1, r=ROUND):
    """둥근 사각형까지 거리(안이면 0 이하)."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(px - cx) - hx, np.abs(py - cy) - hy
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def target(px, py):
    """깎은 땅 높이 상한(단 + 法面). 자연 땅이 이보다 높으면 여기까지 깎음."""
    z = np.full(np.shape(px), np.inf)
    for _, x0, x1, y0, y1, h in TERR:
        d = _rect_d(px, py, x0, x1, y0, y1)
        z = np.minimum(z, h + np.maximum(d, 0) * SLOPE)
    for _, x0, x1, y0, y1, h in TERR:              # 단 안은 그 단 높이(아래 단 法面이 위 단을 깎지 않게)
        z = np.where(_rect_d(px, py, x0, x1, y0, y1) <= 0, h, z)
    return z


def carve(G):
    """grade.Grid 를 깎음: 자연 땅이 단보다 높으면 단·法面 높이로 내림. 단 안은 kind 4(평판)."""
    sl = G.win((80.0, 185.0), (146.0, 246.0))
    px, py = G.GX[sl], G.GY[sl]
    zt = target(px, py)
    H = G.H[sl]
    cut = H > zt
    H[cut] = zt[cut]
    flat = np.zeros(px.shape, bool)
    for _, x0, x1, y0, y1, h in TERR:
        flat |= _rect_d(px, py, x0, x1, y0, y1) <= 0
    G.kind[sl][flat & cut] = 4
    G.shrine_cut = int(cut.sum())


def walls_inside(D, tol=0.5):
    """retaining 중 선 전체가 단 안(가장자리 tol m 포함)에 있는 것의 번호 — 깎은 뒤엔 높이 차가 없어 필요 없음."""
    out = set()
    for i, w in enumerate(D.get("retaining", [])):
        P = np.asarray(w["pts"], float)[:, :2]
        d = np.min([_rect_d(P[:, 0], P[:, 1], *t[1:5]) for t in TERR], axis=0)
        if (d <= tol).all(): out.add(i)
    return out
