"""v11 이야기 건물 8곳: 실제 건물 윤곽(국토지리원) 위에 새로 지어 역할만 입힘(사용자 2026-12-12, 옛 v10 건물은 안 씀).
고증 먼저: 쓰임 → 인원·규모 → 층·방 → 문·마당. 숫자 근거는 docs/design/v11/STORY_BLD_v11.md.
이 파일 = 표(SITES) + 블록아웃 덩어리 만들기. make_world11.py 가 불러 SM_Story.glb 를 쓰고, 여기 건물 id 는 일반 집에서 뺌.
방 목록(rooms)은 실내 스레드가 이어 받을 설계(층마다 방·넓이 m²) — 지금은 덩어리·창 띠·문·지붕·바깥 시설만 지음.
python3 story_bld.py [data 폴더] OUT.glb   (혼자 돌려 보기)
"""
import os, sys, json, math
import numpy as np
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union
from shapely import affinity

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "mesh"))
from glb import Mesh  # noqa: E402

# ─────────────────────────────── 표 ───────────────────────────────
# part: bld = 실제 건물 id(pads.json, 층 나눈 건 "B…​.n"), use, floors, fh(층 높이), roof(flat/gable/hip/irimoya/kanban/gable_low),
#       wall·roofm(재질 칸), win(창 띠: "class" 학교 큰 창 / "house" / "high" 체육관 높은 창 / None), front(정면이 바라볼 점),
#       sub = 윤곽 안에 들어가는 작은 채(윤곽 전체를 안 덮는 건물: 신사 拝殿·本殿) [앞에서 깊이 d0~d1, 폭 w, 가운데서 비낌 o]
SITES = [
    dict(id="GAKKO", name="학교(현립 고등학교, 이름 없음)", parts=[
        dict(bld="B2000", use="교사 ㄱ자(북쪽 동 = 보통 교실, 동쪽 동 = 특별 교실)", floors=4, fh=3.6, roof="flat", wall="B_school", win="class", base=0.3,
             rooms={1: "昇降口(下足箱 400칸)·職員室 32석·校長室·事務室·保健室·放送室·印刷室·進路指導室·WC", 2: "1학년 교실 3·図書室·会議室·WC",
                    3: "2학년 교실 3·物理室·化学室(+準備室)·WC", 4: "3학년 교실 3·生物室·地学室(+準備室 = 사진부 암실)·音楽室·美術室·WC"}),
        dict(bld="B2481", use="체육관(작은 체육관, 무대 없음)", floors=1, fh=8.0, roof="gable_low", wall="B_school", roofm="H_roof_metal_blue", win="high", base=0.3,
             rooms={1: "코트(배구 1면·농구 1면)·器具庫·更衣室 둘(남·여)·WC"})],
        extra=[dict(kind="canopy", at="door:B2000", w=6.0, d=3.0, h=3.0, mat="B_canopy"),
               dict(kind="stair", name="체육관 가는 지붕 계단(교사 동쪽 찻길 끝 → 교사와 체육관 사이 비탈 → 아래 찻길, 체육관 문은 그 찻길에서)", pts=[(243.0, 187.0), (242.75, 180.0)],
                    z=(22.9, 20.77), w=1.8, roof="H_roof_tin", landing=False)]),                # 양 끝 = 찻길 면 높이(놓기 담당 이어짐). 옛 안은 체육관 문 계단·찻길을 뚫어 거절됨
    dict(id="JINJA", name="신사(마을 수호신, 옛 절 자리)", parts=[
        dict(bld="B2086", use="경내 윗단: 拝殿·幣殿·本殿 + 玉垣(윤곽 나머지는 자갈 마당)", front=(290.0, 190.0),
             sub=[dict(name="拝殿", d0=4.0, d1=13.0, w=15.0, o=0.0, floors=1, fh=4.2, roof="irimoya", wall="S_wood", roofm="S_kawara", base=0.75),
                  dict(name="幣殿", d0=13.0, d1=16.0, w=4.0, o=0.0, floors=1, fh=3.6, roof="gable", wall="S_wood", roofm="S_kawara", base=0.9),
                  dict(name="本殿", d0=16.0, d1=22.0, w=6.0, o=0.0, floors=1, fh=3.4, roof="gable", wall="S_wood", roofm="S_copper", base=1.4)],
             fence=dict(name="玉垣", d0=14.5, d1=24.0, w=11.0, o=0.0, h=0.9, mat="X_ishi_saku"),
             rooms={1: "拝殿(15×9 m, 축제 때 문 열림)·幣殿·本殿(流造, 안 들어감)"}),
        dict(bld="B2085", use="社務所 + 氏子 집회소", floors=1, fh=3.2, roof="irimoya", wall="H_wall_wood_a", roofm="S_kawara", win="house", base=0.45,
             rooms={1: "授与所 창구·事務·집회 다다미 방(24畳)·부엌·WC"}),
        dict(bld="B2088", use="神輿庫·창고", floors=1, fh=3.0, roof="gable", wall="W_itabei", roofm="S_kawara", base=0.45)],
        extra=[dict(kind="torii", at=(290.0, 190.0), face=(290.0, 236.0), name="二の鳥居(돌계단 꼭대기)", w=4.2, h=4.6),
               dict(kind="torii", at="front:B2086:1.5", name="拝殿 앞 鳥居", w=3.6, h=4.0)]),
    dict(id="PHOTO", name="사진관(쇼와 동네 사진관, 2022 닫힘)", parts=[
        dict(bld="B2373", use="1F 가게·촬영실·암실 / 2F 살림", floors=2, fh=3.3, roof="kanban", wall="H_wall_tile", roofm="H_roof_metal_brown", win="house", base=0.15,
             front=(168.0, 55.0),
             rooms={1: "쇼윈도(액자)·접수대·대기 의자·撮影室(4.5×6 m, 천장 3.3)·暗室(2×2.5 m)", 2: "살림(6畳 둘·부엌)"})],
        extra=[]),                                                              # 가게 앞면(진열창·유리문·차양·간판)은 finish11_more.photo_front
    dict(id="CHAYA", name="참배길 찻집(純喫茶)", parts=[
        dict(bld="B2503", use="1F 찻집 12석 / 2F 살림", floors=2, fh=2.9, roof="gable", wall="H_wall_wood_b", roofm="H_roof_kawara_a", win="house", base=0.3,
             rooms={1: "카운터 5석·탁자 둘(4+3)·부엌 6 m²·WC, 돌계단 쪽 유리문", 2: "살림(6畳·4.5畳)"})],
        extra=[dict(kind="showwin", at="door:B2503", w=1.8, h=2.0, z=0.0, name="유리문")]),
    dict(id="YU", name="목욕탕(동네 銭湯, 학교 가는 길) + 뒷계단", parts=[
        dict(bld="B2381", use="銭湯: 앞(북, 학교 길) 玄関·番台, 男·女 탈의실·욕실, 뒤(남) 釜場·굴뚝 / 뒷문 → 벽 따라 내려가는 뒷계단 → 아래 골목",
             floors=1, fh=4.5, roof="irimoya", wall="H_wall_mortar_b", roofm="H_roof_kawara_b", win="high", base=0.3,
             rooms={1: "玄関(下足箱 40칸)·番台·脱衣所 男·女(각 30 m², 사물함 각 30)·浴室 男·女(각 40 m², カラン 각 8·湯船 하나씩)·釜場(25 m², 잠김)·뒷문"})],
        extra=[dict(kind="chimney", at="far:B2381", h=18.0, w=1.2, mat="B_chimney"),
               dict(kind="stair", name="목욕탕 뒷계단(釜場 옆 뒷문 → 두 집 사이 2 m 틈 → 아래 골목)", pts=[(178.3, 100.4), (179.9, 93.3)], z=(16.2, 10.4), w=1.0, landing=True)]),
    dict(id="RYOKAN", name="옛 여관(2019 문 닫음, 비탈에 다섯 채)", parts=[
        dict(bld="B2352", use="玄関棟 3층: 1층 玄関·帳場(아래 골목), 3층이 本館 1층 높이 → 渡り廊下", floors=3, fh=2.9, roof="irimoya", wall="H_wall_wood_a", roofm="BG_roof_red", win="house", base=0.45,
             rooms={1: "玄関(土間·下足 선반)·帳場·ロビー·계단", 2: "주인 가족 방", 3: "복도·객실 하나 → 渡り廊下(本館)"}),
        dict(bld="B2348", use="부엌·종업원 방", floors=2, fh=2.9, roof="gable", wall="H_wall_wood_c", roofm="BG_roof_red", win="house", base=0.45,
             rooms={1: "부엌(板場)·食品庫", 2: "종업원 방 둘"}),
        dict(bld="B2347", use="本館: 大広間 + 2F 객실 넷", floors=2, fh=3.0, roof="irimoya", wall="H_wall_wood_a", roofm="BG_roof_red", win="house", base=0.45,
             rooms={1: "大広間(30畳)·大浴場 하나(가족탕 크기)", 2: "객실 넷(각 8畳 + 床の間·広縁)"}),
        dict(bld="B2283", use="別館: 객실 셋", floors=2, fh=2.9, roof="gable", wall="H_wall_wood_b", roofm="BG_roof_red", win="house", base=0.45,
             rooms={1: "객실 둘(6畳)·리넨실", 2: "객실 하나(10畳)"}),
        dict(bld="B2282", use="離れ: 위 골목 쪽 평屋 두 칸 + 縁側", floors=1, fh=3.0, roof="hip", wall="H_wall_wood_a", roofm="BG_roof_red", win="house", base=0.6,
             rooms={1: "離れ 객실 둘(10畳 + 次の間)·縁側·裏木戸(위 골목)"})],
        extra=[dict(kind="corridor", a="door:B2352", b="near:B2347", w=1.8, name="渡り廊下 1(玄関棟 3층 → 本館 1층, 같은 높이)"),
               dict(kind="corridor", a="near:B2347", b="near:B2282", w=1.6, name="渡り廊下 2(本館 → 離れ)")]),
    dict(id="APART", name="비탈 아파트(階段室型 4층) + 옆 목조 아파트", parts=[
        dict(bld="B2509", use="철근 4층 階段室型, 층마다 2세대(2DK 45 m²), 共用階段이 1F 아래 길 ↔ 3~4층 계단참 문 → 위 골목(건너는 판)", floors=4, fh=2.9, roof="flat", wall="B_rc", win="house", base=0.3,
             rooms={1: "共用玄関·우편함·세대 둘", 2: "세대 둘", 3: "세대 둘", 4: "세대 둘 (3~4층 사이 계단참에 위 골목 문)"}),
        dict(bld="B2508", use="목조 2층 外廊下 アパート(4세대 6畳 원룸)", floors=2, fh=2.7, roof="gable", wall="H_wall_siding_b", roofm="H_roof_tin", win="house", base=0.45,
             rooms={1: "세대 둘", 2: "세대 둘(바깥 철골 계단)"})]),
    dict(id="KIRIYA", name="霧屋(중고 카메라 + 커피, 덮인 물길 옆)", parts=[
        dict(bld="B2492", use="1F 가게(카운터 4석·카메라 선반) / 2F 창고 겸 살림", floors=2, fh=2.7, roof="gable", wall="H_wall_wood_c", roofm="H_roof_tin", win="house", base=0.2,
             rooms={1: "카운터 4석·중고 카메라 유리장·필름 냉장고·반지하 뒷문(물길 쪽)", 2: "창고·작은 방"}),
        dict(bld="B2491", use="창고(물길 점검구 옆)", floors=1, fh=2.4, roof="gable", wall="W_itabei", roofm="H_roof_tin", base=0.2)]),
]
SITE_OF = {p["bld"]: s["id"] for s in SITES for p in s["parts"]}


# ─────────────────────────────── 도우미 ───────────────────────────────
def axes_of(g, front=None):
    """윤곽의 최소 사각형 축. front 를 주면 u = 그 점 쪽(정면) 방향, v = 옆. (가운데, u, v, 길이 u, 길이 v)"""
    R = np.asarray(g.minimum_rotated_rectangle.exterior.coords)[:4]; c = R.mean(0)
    e0, e1 = R[1] - R[0], R[2] - R[1]; L0, L1 = np.linalg.norm(e0), np.linalg.norm(e1); a0, a1 = e0 / L0, e1 / L1
    if front is None:
        u, v, Lu, Lv = (a0, a1, L0, L1) if L0 >= L1 else (a1, a0, L1, L0)
    else:
        f = np.asarray(front, float) - c; f /= max(np.linalg.norm(f), 1e-9)
        u, Lu, v, Lv = (a0, L0, a1, L1) if abs(a0 @ f) >= abs(a1 @ f) else (a1, L1, a0, L0)
        if u @ f < 0: u = -u
    return c, u, v, Lu, Lv


def ccw(q):
    q = [tuple(map(float, p)) for p in q]
    return q if Polygon(q).exterior.is_ccw else q[::-1]


def prism(M, mat, poly, z0, z1):
    for p in getattr(poly, "geoms", [poly]):
        ring = ccw(np.asarray(p.exterior.coords)[:-1])
        for a, b in zip(ring, ring[1:] + ring[:1]):
            M.quad(mat, (a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1))


def cap(M, mat, poly, z):
    from shapely import constrained_delaunay_triangles
    for p in getattr(poly, "geoms", [poly]):
        for t in getattr(constrained_delaunay_triangles(p), "geoms", []):
            c = np.asarray(t.exterior.coords)[:3]
            if (c[1][0] - c[0][0]) * (c[2][1] - c[0][1]) - (c[1][1] - c[0][1]) * (c[2][0] - c[0][0]) < 0: c = c[[0, 2, 1]]
            M.tri(mat, (c[0][0], c[0][1], z), (c[1][0], c[1][1], z), (c[2][0], c[2][1], z))


def win_bands(M, poly, z0, floors, fh, kind, shop_u=None):
    """창(블록아웃): class = 교실 큰 창 띠(0.8~2.7), high = 높은 창 띠, house = 낱창(2026-12-13: 긴 유리 띠가 판처럼 보여서) —
    벽마다 引き違い 창(1.65 m, 가끔 작은 창 0.8 m) + 알루미늄 틀·가운데 새시·창턱. shop_u = 앞면 방향(看板建築) → 그 면 1층은 가게 앞면이라 비움."""
    if not kind: return
    lo, hi = {"class": (0.8, 2.7), "house": (0.9, 2.1), "high": (fh - 2.2, fh - 0.6)}[kind]
    for p in getattr(poly, "geoms", [poly]):
        ring = ccw(np.asarray(p.exterior.coords)[:-1])
        for a, b in zip(ring, ring[1:] + ring[:1]):
            a, b = np.asarray(a), np.asarray(b); L = np.linalg.norm(b - a)
            if L < 2.2: continue
            t = (b - a) / L; nn = np.array([t[1], -t[0]]); n = nn * 0.03; m = 0.6
            for f in range(floors):
                za = z0 + f * fh + lo; zb = z0 + f * fh + hi
                if kind != "house":
                    A, B = a + t * m + n, b - t * m + n
                    M.quad("B_glass", (A[0], A[1], za), (B[0], B[1], za), (B[0], B[1], zb), (A[0], A[1], zb))
                    continue
                if shop_u is not None and f == 0 and float(nn @ shop_u) > 0.7: continue
                k = max(1, int((L - 0.8) / 2.7))
                for j in range(k):
                    cu = L * (j + 0.5) / k
                    small = (hash((round(a[0], 1), round(a[1], 1), f, j)) % 4 == 0)
                    w = 0.8 if small else 1.65; zt = zb; zl = (zb - 0.7) if small else za
                    def Q(mat, u0, u1, z_0, z_1, o):
                        A = a + t * u0 + nn * o; B = a + t * u1 + nn * o
                        M.quad(mat, (A[0], A[1], z_0), (B[0], B[1], z_0), (B[0], B[1], z_1), (A[0], A[1], z_1))
                    u0, u1 = cu - w / 2, cu + w / 2
                    Q("H_glass_frost" if small else "B_glass", u0, u1, zl, zt, 0.02)
                    fw = 0.05
                    Q("H_frame", u0 - fw, u0, zl - fw, zt + fw, 0.045); Q("H_frame", u1, u1 + fw, zl - fw, zt + fw, 0.045)
                    Q("H_frame", u0, u1, zt, zt + fw, 0.045); Q("H_frame", u0, u1, zl - fw, zl, 0.045)
                    if not small: Q("H_sash", cu - 0.025, cu + 0.025, zl, zt, 0.05)
                    # 창턱 물끊기(밑에서 6 cm 나온 판, 윗면)
                    A0 = a + t * (u0 - 0.08) + nn * 0.02; B0 = a + t * (u1 + 0.08) + nn * 0.02
                    A1 = A0 + nn * 0.07; B1 = B0 + nn * 0.07; zs = zl - fw - 0.005
                    M.quad("H_sill", (A0[0], A0[1], zs), (B0[0], B0[1], zs), (B1[0], B1[1], zs - 0.02), (A1[0], A1[1], zs - 0.02))
                    M.quad("H_sill", (A1[0], A1[1], zs - 0.02), (B1[0], B1[1], zs - 0.02), (B1[0], B1[1], zs - 0.06), (A1[0], A1[1], zs - 0.06))


def roof_rect(M, mat, c, u, v, Lu, Lv, z, kind, pitch=None, over=0.6):
    """사각 지붕: gable(용마루 = 긴 축) / hip / irimoya(아래 우진각 + 위 박공) / gable_low / flat."""
    if Lu < Lv: u, v, Lu, Lv = v, u, Lv, Lu
    hu, hv = Lu / 2 + over, Lv / 2 + over
    pitch = pitch or {"gable": 24, "hip": 26, "irimoya": 30, "gable_low": 10}.get(kind, 24)
    h = (Lv / 2 + over) * math.tan(math.radians(pitch))
    P = lambda a, b, zz: (*(c + u * a + v * b), zz)
    if kind in ("gable", "gable_low"):
        M.quad(mat, P(-hu, -hv, z), P(hu, -hv, z), P(hu, 0, z + h), P(-hu, 0, z + h)); M.quad(mat, P(hu, hv, z), P(-hu, hv, z), P(-hu, 0, z + h), P(hu, 0, z + h))
        for s in (-1, 1):
            e = Lu / 2
            M.tri("H_wall_mortar_a", P(s * e, -Lv / 2, z), P(s * e, Lv / 2, z), P(s * e, 0, z + (Lv / 2) * math.tan(math.radians(pitch))))
            M.tri("H_wall_mortar_a", P(s * e, Lv / 2, z), P(s * e, -Lv / 2, z), P(s * e, 0, z + (Lv / 2) * math.tan(math.radians(pitch))))
        return
    r = hu - hv if kind == "hip" else (hu - hv * 0.55)                       # 용마루 반길이
    zr = z + h
    M.quad(mat, P(-hu, -hv, z), P(hu, -hv, z), P(r, 0, zr), P(-r, 0, zr)); M.quad(mat, P(hu, hv, z), P(-hu, hv, z), P(-r, 0, zr), P(r, 0, zr))
    if kind == "hip":
        M.tri(mat, P(hu, -hv, z), P(hu, hv, z), P(r, 0, zr)); M.tri(mat, P(-hu, hv, z), P(-hu, -hv, z), P(-r, 0, zr)); return
    # 入母屋: 끝 우진각 면은 중간 높이까지, 그 위는 박공 삼각 벽(妻)
    k = 0.55; zk = z + h * k; bk = hv * (1 - k)
    M.quad(mat, P(hu, -hv, z), P(hu, hv, z), P(r + (hu - r) * (1 - k), bk, zk), P(r + (hu - r) * (1 - k), -bk, zk))
    M.quad(mat, P(-hu, hv, z), P(-hu, -hv, z), P(-r - (hu - r) * (1 - k), -bk, zk), P(-r - (hu - r) * (1 - k), bk, zk))
    for s in (-1, 1):
        x = s * (r + (hu - r) * (1 - k))
        M.tri("S_wood", P(x, -bk, zk), P(x, bk, zk), P(s * r, 0, zr)); M.tri("S_wood", P(x, bk, zk), P(x, -bk, zk), P(s * r, 0, zr))


def roof_poly(M, mat, g, z, kind, over=0.6):
    if kind == "flat" or g.area / max(g.minimum_rotated_rectangle.area, 1e-6) < 0.72:
        cap(M, mat if kind != "flat" else "B_roof", g.buffer(0.15, join_style=2), z + 0.3); prism(M, "H_parapet", g.buffer(0.15, join_style=2), z, z + 0.6); return
    c, u, v, Lu, Lv = axes_of(g)
    roof_rect(M, mat, c, u, v, Lu, Lv, z, kind, over=over)


def rect_poly(c, u, v, a0, a1, b0, b1):
    return Polygon([c + u * a0 + v * b0, c + u * a1 + v * b0, c + u * a1 + v * b1, c + u * a0 + v * b1])


def torii(M, at, face, w, h):
    at = np.asarray(at, float); z = at[2] if len(at) > 2 else 0.0; at = at[:2]
    f = np.asarray(face, float)[:2] - at; f /= max(np.linalg.norm(f), 1e-9); s = np.array([-f[1], f[0]])
    for k in (-1, 1):
        p = at + s * k * w / 2
        prism(M, "S_shu", Point(p).buffer(0.2, 8), z - 0.3, z + h)
    for (zz, ext, th, mat) in ((h - 0.05, 0.9, 0.35, "S_black"), (h - 0.75, 0.35, 0.25, "S_shu")):   # 笠木(검은 덮개)·貫
        q = rect_poly(at, s, f, -w / 2 - ext, w / 2 + ext, -0.18, 0.18)
        prism(M, mat, q, z + zz - th, z + zz); cap(M, mat, q, z + zz); cap(M, mat, q, z + zz - th)


CUTS = []                                                                    # (단 네모, 높이): make_world11 이 땅을 그 밑으로 누름


def stair_blocks(M, a, b, za, zb, w, mat="R_conc_stair", roof=None, rail=None, riser=0.2):
    """a → b 곧은 계단(za → zb). 단마다 윗면 + 땅 밑까지 덩어리. roof = 지붕 재질(지붕 있는 계단 복도), rail = 양옆 낮은 벽 재질.
    돌려줌: (단 수, 디딤 m)."""
    a = np.asarray(a, float); b = np.asarray(b, float); v = b - a; L = float(np.linalg.norm(v))
    if L < 0.3: return 0, 0.0
    v /= L; sd = np.array([-v[1], v[0]]) * w / 2; n = max(1, int(math.ceil(abs(zb - za) / riser)), int(round(L / 0.32))); tr = L / n; dz = (zb - za) / n; zlow = min(za, zb) - 0.5
    for k in range(n):
        p0, p1 = a + v * tr * k, a + v * tr * (k + 1); zt = za + dz * (k + 1) if dz > 0 else za + dz * k
        q = ccw([p0 - sd, p1 - sd, p1 + sd, p0 + sd])
        M.quad(mat, *[(x, y, zt) for x, y in q]); CUTS.append((Polygon(q), zt))
        for (x1, y1), (x2, y2) in zip(q, q[1:] + q[:1]): M.quad(mat, (x1, y1, zlow), (x2, y2, zlow), (x2, y2, zt), (x1, y1, zt))
        if rail:
            for k2 in (-1, 1):
                e0, e1 = p0 + sd * k2 * 1.05, p1 + sd * k2 * 1.05
                M.quad(rail, (*e0, zt), (*e1, zt), (*e1, zt + 0.9), (*e0, zt + 0.9)); M.quad(rail, (*e1, zt), (*e0, zt), (*e0, zt + 0.9), (*e1, zt + 0.9))
        if roof:
            zr = max(za, zb) + 2.6 if False else zt + 2.6
            r0, r1 = p0 - sd * 1.35, p1 - sd * 1.35; r2, r3 = p1 + sd * 1.35, p0 + sd * 1.35
            M.quad(roof, (*r0, zr), (*r3, zr), (*r2, zr), (*r1, zr)); M.quad(roof, (*r0, zr), (*r1, zr), (*r2, zr), (*r3, zr))
    return n, round(tr, 3)


# ─────────────────────────────── 짓기 ───────────────────────────────
def build(R, zfloor_low, door_of=None):
    """R = pads.json, zfloor_low(poly) = 윤곽 밑 가장 낮은 땅(밑동 끝). → (Mesh, 요약 목록)"""
    M = Mesh(); H = {h["id"]: h for h in R["houses"]}; out = []; CUTS.clear()
    bath_outline = None
    def G(bid): return Polygon(H[bid]["poly"]).buffer(0)
    def resolve(spec, bid_default=None):
        if isinstance(spec, (tuple, list)): return np.asarray(spec, float)
        kind, bid, *rest = spec.split(":")
        h = H[bid]; g = G(bid)
        if kind == "door" and h["door"]: return np.asarray(h["door"]["at"], float)
        if kind == "near": return np.asarray(g.representative_point().coords[0])
        if kind == "far":                                                         # 문에서 가장 먼 모서리 쪽(굴뚝 = 釜場)
            d = np.asarray(h["door"]["at"]) if h["door"] else np.asarray(g.centroid.coords[0])
            q = np.asarray(g.exterior.coords); i = int(np.argmax(np.hypot(*(q - d).T))); c = np.asarray(g.centroid.coords[0])
            return q[i] + (c - q[i]) / max(np.linalg.norm(c - q[i]), 1e-9) * 2.5
        if kind == "front":
            part = next(p for s in SITES for p in s["parts"] if p["bld"] == bid); c, u, v, Lu, Lv = axes_of(g, part.get("front"))
            off = float(rest[0]) if rest else 0.0
            return c + u * (Lu / 2 + off)
        return np.asarray(g.centroid.coords[0])
    for s in SITES:
        for p in s["parts"]:
            bid = p["bld"]
            if bid not in H: print("[story] 없음", bid); continue
            h = H[bid]; g = G(bid); z = h["z"]; zb = min(zfloor_low(g), z)
            if bid == "B2381":
                # N216 두 외계단만큼 뒷벽을 들인다. 굴뚝은 원래 외곽으로 먼저 계산한다.
                recess = rect_poly(np.array([184., 106.34]), np.array([.95152, .30759]),
                                   np.array([.30759, -.95152]), -7.46, .76, -2.76, .48)
                # 뒤채는 굴뚝 옆에 낮은 기와지붕으로 따로 세워 윗길로 통하는 틈을 낸다.
                lane = rect_poly(np.array([184., 106.34]), np.array([.95152, .30759]),
                                 np.array([.30759, -.95152]), -10., -4., -.32, 5.)
                g = g.difference(recess.union(lane))
                bath_outline = list(g.exterior.coords)
            if p.get("sub"):                                                       # 윤곽 = 경내 바닥(돌), 그 안에 작은 채들
                cap(M, "S_gravel", g, z + 0.05); prism(M, "S_stone", g, zb - 0.2, z + 0.05)
                c, u, v, Lu, Lv = axes_of(g, p.get("front")); fr = c + u * (Lu / 2)
                for sb in p["sub"]:
                    q = rect_poly(fr, -u, v, sb["d0"], sb["d1"], sb["o"] - sb["w"] / 2, sb["o"] + sb["w"] / 2).intersection(g.buffer(-0.3))
                    if q.is_empty: continue
                    z0 = z + sb["base"]; prism(M, "S_stone", q.buffer(0.4, join_style=2), z, z0); cap(M, "S_stone", q.buffer(0.4, join_style=2), z0)
                    prism(M, sb["wall"], q, z0, z0 + sb["fh"]); cc, uu, vv, LU, LV = axes_of(q)
                    roof_rect(M, sb["roofm"], cc, uu, vv, LU, LV, z0 + sb["fh"], sb["roof"], over=1.0)
                fz = p.get("fence")
                if fz:
                    q = rect_poly(fr, -u, v, fz["d0"], fz["d1"], fz["o"] - fz["w"] / 2, fz["o"] + fz["w"] / 2)
                    ring = q.exterior; band = ring.buffer(0.15, cap_style=2, join_style=2).difference(LineString([fr - u * fz["d0"] - v * 1.0, fr - u * fz["d0"] + v * 1.0]).buffer(0.4))
                    prism(M, fz["mat"], band, z, z + fz["h"]); cap(M, fz["mat"], band, z + fz["h"])
                out.append(dict(site=s["id"], bld=bid, use=p["use"], z=z, subs=[sb["name"] for sb in p["sub"]], rooms=p.get("rooms")))
                continue
            base = p.get("base", 0.45); fl, fh = p["floors"], p["fh"]
            d = h["door"]
            if d and d.get("kind") == "위층 현관":                                   # 골목 높이 문이 들어갈 만큼 층
                fl = max(fl, int(math.ceil((d["z"] + 2.4 - (z + base)) / fh)))
            top = z + base + fl * fh
            prism(M, "H_found", g, zb - 0.3, z + base); prism(M, p["wall"], g, z + base, top)
            rk = p["roof"]
            win_bands(M, g, z + base, fl, fh, p.get("win"), shop_u=(axes_of(g, p.get("front"))[1] if rk == "kanban" else None))
            if rk == "kanban":                                                     # 看板建築: 앞면만 판으로 높이 올리고 뒤는 박공
                c, u, v, Lu, Lv = axes_of(g, p.get("front")); fr = c + u * (Lu / 2)
                roof_poly(M, p.get("roofm", "H_roof_tin"), g, top, "gable", over=0.15)           # 처마 짧게(앞 판 뒤로 숨음)
                q = rect_poly(fr, -u, v, -0.2, 0.1, -Lv / 2 - 0.2, Lv / 2 + 0.2)
                prism(M, p["wall"], q, top - 0.2, top + 2.2); cap(M, "H_parapet", q, top + 2.2)
            else:
                roof_poly(M, p.get("roofm", "B_roof"), g, top, rk)
            out.append(dict(site=s["id"], bld=bid, use=p["use"], z=z, floors=fl, fh=fh, top=round(top, 2), rooms=p.get("rooms")))
        for e in s.get("extra", []):
            k = e["kind"]
            if k == "torii":
                at = resolve(e["at"]); face = resolve(e.get("face", (at[0], at[1] + 10))) if "face" in e else None
                if face is None:
                    bid = e["at"].split(":")[1]; part = next(p for p in s["parts"] if p["bld"] == bid); c, u, v, Lu, Lv = axes_of(G(bid), part.get("front")); face = c
                zt = zfloor_low(Point(at).buffer(0.5))
                torii(M, (at[0], at[1], zt), face, e["w"], e["h"])
            elif k == "chimney":
                at = resolve(e["at"]); g0 = Point(at).buffer(e["w"] / 2, 4); zt = zfloor_low(g0)
                prism(M, e["mat"], g0, zt, zt + e["h"]); cap(M, e["mat"], g0, zt + e["h"])
            elif k == "canopy":
                bid = e["at"].split(":")[1]; at = resolve(e["at"]); h = H[bid]; g = G(bid)
                c = np.asarray(g.centroid.coords[0]); o = at - c; o /= max(np.linalg.norm(o), 1e-9); sd = np.array([-o[1], o[0]])
                q = rect_poly(at, o, sd, 0.0, e["d"], -e["w"] / 2, e["w"] / 2).difference(g)
                zc = h["door"]["z"] + e["h"] if h["door"] else h["z"] + e["h"]
                prism(M, e["mat"], q, zc - 0.2, zc); cap(M, e["mat"], q, zc); cap(M, e["mat"], q, zc - 0.2)
            elif k == "showwin":
                bid = e["at"].split(":")[1]; at = resolve(e["at"]); g = G(bid); h = H[bid]
                q = np.asarray(g.exterior.coords); i = int(np.argmin([LineString([q[j], q[j + 1]]).distance(Point(at)) for j in range(len(q) - 1)]))
                a, b = q[i], q[i + 1]; t = (b - a) / max(np.linalg.norm(b - a), 1e-9); n = np.array([t[1], -t[0]]) if Polygon(q).exterior.is_ccw else np.array([-t[1], t[0]])
                pr = LineString([a, b]).project(Point(at)); m = a + t * pr + n * 0.04; z0 = h["z"] + 0.45 + e["z"]
                A, B = m - t * e["w"] / 2, m + t * e["w"] / 2
                M.quad("B_glass", (A[0], A[1], z0), (B[0], B[1], z0), (B[0], B[1], z0 + e["h"]), (A[0], A[1], z0 + e["h"]))
            elif k == "corridor":                                                 # 지붕 있는 계단 복도: 두 채 사이 바깥 토막에 단을 고르게(채 안은 실내)
                a = resolve(e["a"]); b = resolve(e["b"]); ba, bb = e["a"].split(":")[1], e["b"].split(":")[1]
                za, zb_ = H[ba]["z"] + 0.45, H[bb]["z"] + 0.45
                seg = LineString([a, b]).difference(unary_union([G(ba), G(bb)]).buffer(0.05))
                segs = [g_ for g_ in getattr(seg, "geoms", [seg]) if g_.length > 0.5]
                if not segs: continue
                ls = max(segs, key=lambda g_: g_.length); p0, p1 = np.asarray(ls.coords[0]), np.asarray(ls.coords[-1])
                if np.linalg.norm(p0 - a) > np.linalg.norm(p1 - a): p0, p1 = p1, p0
                need = abs(zb_ - za) / 0.18 * 0.25
                if ls.length >= need:
                    n, tr = stair_blocks(M, p0, p1, za, zb_, e["w"], mat="S_wood", roof="H_roof_tin", rail="H_wall_wood_a"); inner = None
                else:                                                             # 틈이 짧음(채가 거의 붙음): 높은 채 바닥 높이로 건너는 다리, 오르내림은 낮은 채 안 계단
                    lo, hi = (ba, bb) if za < zb_ else (bb, ba); zh = max(za, zb_)
                    part = next(p for p in s["parts"] if p["bld"] == lo)
                    fls = [H[lo]["z"] + part.get("base", 0.45) + k * part["fh"] for k in range(part["floors"])]; fl_top = max([f for f in fls if f <= zh + 0.15] or fls[:1])
                    n, tr = stair_blocks(M, p0, p1, zh, zh, e["w"], mat="S_wood", roof="H_roof_tin", rail="H_wall_wood_a")
                    inner = dict(bld=lo, from_z=round(fl_top, 2), to_z=round(zh, 2), steps=int(math.ceil((zh - fl_top) / 0.18)) if zh > fl_top else 0)
                out.append(dict(site=s["id"], corridor=e["name"], a=[round(float(x), 2) for x in p0], b=[round(float(x), 2) for x in p1], dz=round(zb_ - za, 2), steps=n, tread=tr, inner_stair=inner))
            elif k == "stair":                                                    # 바깥 계단(뒷계단·渡り 계단): 점을 이어 곧은 토막마다
                P = [np.asarray(p, float) for p in e["pts"]]; Z = e["z"]; tot = sum(np.linalg.norm(P[i + 1] - P[i]) for i in range(len(P) - 1)); acc = 0.0; info = []
                for i in range(len(P) - 1):
                    Li = np.linalg.norm(P[i + 1] - P[i]); z0 = Z[0] + (Z[1] - Z[0]) * acc / tot; z1 = Z[0] + (Z[1] - Z[0]) * (acc + Li) / tot; acc += Li
                    info.append(stair_blocks(M, P[i], P[i + 1], z0, z1, e["w"], roof=e.get("roof"), rail=e.get("rail", "X_handrail")))
                if e.get("landing"):
                    q = rect_poly(P[0], (P[0] - P[1]) / max(np.linalg.norm(P[0] - P[1]), 1e-9), np.array([0.0, 0.0]) + np.array([-(P[1] - P[0])[1], (P[1] - P[0])[0]]) / max(np.linalg.norm(P[1] - P[0]), 1e-9), 0.0, 1.2, -e["w"] / 2, e["w"] / 2)
                    prism(M, "R_conc_stair", q, Z[0] - 1.0, Z[0]); cap(M, "R_conc_stair", q, Z[0])
                out.append(dict(site=s["id"], stair=e["name"], pts=e["pts"], z=Z, flights=[dict(steps=n, tread=t) for n, t in info]))
    if bath_outline is not None:
        H["B2381"]["poly"] = bath_outline  # 처마와 보행 경계에도 같은 외곽을 전달한다.
    return M, out


if __name__ == "__main__":
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data"); OUTF = sys.argv[-1]
    from dem import Ground
    from glb import write_glb, hexc
    GR = Ground(os.path.join(D, "base.json")); R = json.load(open(os.path.join(D, "pads.json")))
    def zlow(g):
        q = np.asarray(g.exterior.coords) if hasattr(g, "exterior") else np.asarray(g.coords)
        return float(np.min(GR.z(q[:, 0], q[:, 1], smooth=False)))
    M, out = build(R, zlow)
    plan = json.load(open(os.path.join(HERE, "..", "mesh", "mat_plan.json")))["slots"]
    cols = {k: (hexc(plan[k]["col"]) if k in plan and "col" in plan[k] else (0.6, 0.6, 0.6)) for k in M.parts}
    write_glb(OUTF, M, cols)
    for o in out: print(o)
