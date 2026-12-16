"""장면 소품(장면표 docs/story/scenes_v10.json 에 나오는데 지도에 없는 것) → 저폴리 glb + 배치표.

    python3 tools/mesh/make_props.py            # → game/assets/props/SM_P_*.glb, game/assets/props/props_v10.json
    python3 tools/mesh/make_props.py --sheet /tmp/props_sheet.png   # 스스로 확인용 렌더 시트(소프트웨어 렌더)

- 블렌더 없이 numpy·PIL 로 만듦(props_lib.py). 결정적(같은 코드 → 같은 파일).
- 8 GB 맥 고려: 소품 하나 수십~수천 삼각형, 그림은 256~1024 px 한두 장(glb 안에 박음).
- 이름·간판 글은 전부 지어낸 것(朝霧 = 게임 속 마을 이름). 실존 상표·로고 없음.
- 소품 로컬 좌표: 바닥 가운데 원점, **앞면 = 설계 -y = 언리얼 +Y**. 배치표의 yaw_ue 는 그 앞면이 보는 쪽을 맞춘 값.
- 언리얼로: tools/ue/live/props_import.py(가져오기 + 나니트 끔 + 배치표대로 놓기).
"""
import os, sys, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_lib import Prop, sign, grime, lined_paper, font, hexc

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game/assets/props")
WORLD = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
PROPS = {}          # 이름 → (만드는 함수, 정보)


def prop(name, scenes, fab=None, why="", note=""):
    """fab: Fab(퀵셀)로 바꿔도 되는 경우 검색어. None = 일본 특유·글자·이야기 소품이라 직접 만든 것만 씀."""
    def deco(fn):
        PROPS[name] = (fn, dict(scenes=scenes, fab=fab, why=why, note=note))
        return fn
    return deco


rng = np.random.default_rng(7)

# ===================================================================== 공용 조각
def vinyl_umbrella(p, open_=True, tape=False):
    """일본 편의점 투명 비닐우산(65 cm 살 8개, 흰 J 손잡이·흰 테두리·흰 露先, 상표 없음). 손잡이 끝 z=0, 세움, 길이 약 0.9 m."""
    L = 0.86
    cv = p.mat("P_vinyl", "#e8f0f2", rough=0.12, alpha=0.28, double=True)
    rib = p.mat("P_rib_steel", "#c9cccf", rough=0.35, metal=0.3)
    wh = p.mat("P_handle_white", "#efece4", rough=0.45)
    # 손잡이: 곧은 자루 + 아래 J 고리
    p.seg(wh, (0, 0, 0.06), (0, 0, 0.21), 0.0135, n=10)
    pts = [(-0.042 + 0.042 * math.cos(a), 0, 0.06 - 0.042 * math.sin(a)) for a in np.linspace(0, math.pi, 9)]
    for a, b in zip(pts, pts[1:]): p.seg(wh, a, b, 0.0115, n=8)
    p.cyl(wh, -0.084, 0, 0.055, 0.065, 0.012, n=8)
    if tape: p.cyl(p.mat("P_tape_yellowed", "#d4bf78", rough=0.6), 0, 0, 0.1, 0.16, 0.0148, n=10)
    p.seg(rib, (0, 0, 0.21), (0, 0, L), 0.0055, n=8)
    top = L - 0.02
    if open_:
        prof = [(0.012, 0.0), (0.12, -0.025), (0.24, -0.07), (0.34, -0.125), (0.42, -0.185), (0.48, -0.25)]
        m = len(prof); ang = [math.radians(22.5 + 45 * k) for k in range(9)]
        rim = []
        for k in range(8):                                                     # 살 사이 판: 평평하게 당겨지고 가장자리만 살짝 들림(스캘럽)
            V, UV, F = [], [], []; nu = 6
            for i, (r, z) in enumerate(prof):
                for j in range(nu + 1):
                    u = j / nu; a0_, a1_ = ang[k], ang[k + 1]
                    P0 = np.array([r * math.cos(a0_), r * math.sin(a0_)]); P1 = np.array([r * math.cos(a1_), r * math.sin(a1_)])
                    q = P0 + (P1 - P0) * u; lift = 0.022 * math.sin(math.pi * u) * (i / (m - 1)) ** 2
                    V.append((q[0], q[1], top + z + lift)); UV.append((u, i / (m - 1)))
            for i in range(m - 1):
                for j in range(nu):
                    a_, b_ = i * (nu + 1) + j, i * (nu + 1) + j + 1; c_, d_ = a_ + nu + 1, b_ + nu + 1
                    F += [a_, c_, d_, a_, d_, b_]
            p.add(cv, V, F, UV, smooth=True)
            rim += [V[(m - 1) * (nu + 1) + j] for j in range(nu + 1)]
        for a_, b_ in zip(rim, rim[1:]):
            if np.linalg.norm(np.subtract(a_, b_)) > 1e-6: p.seg(wh, a_, b_, 0.0028, n=4, caps=False)   # 흰 테두리(縁)
        for k in range(8):
            a = ang[k]; R3 = [(r * math.cos(a), r * math.sin(a), top + z) for r, z in prof]
            for a_, b_ in zip(R3, R3[1:]): p.seg(rib, a_, b_, 0.0022, n=4, caps=False)
            e = np.array(R3[-1]); dv = e - np.array(R3[-2]); dv /= np.linalg.norm(dv)
            p.seg(wh, e - dv * 0.005, e + dv * 0.018, 0.004, n=6)                             # 露先(흰 살 끝)
            p.seg(rib, (0, 0, top - 0.3), (0.24 * math.cos(a) * 0.95, 0.24 * math.sin(a) * 0.95, top - 0.072), 0.0018, n=4, caps=False)  # 살 받침
        p.cyl(wh, 0, 0, top - 0.33, top - 0.29, 0.012, n=10)                                   # ろくろ(밀어 올린 자리)
        p.cyl(wh, 0, 0, top - 0.005, top + 0.022, 0.015, n=10)                                 # 위 덮개
        p.cyl(wh, 0, 0, top + 0.022, top + 0.06, 0.0055, n=8)                                  # 石突
    else:
        fold = p.mat("P_vinyl_folded", "#dde6e8", rough=0.18, alpha=0.5, double=True)
        lv = [(0.25, 0.026), (0.29, 0.04), (0.42, 0.043), (0.56, 0.038), (0.68, 0.03), (top - 0.05, 0.016), (top, 0.0065)]

        def star(r_):                                                          # 살 8개 사이로 접힌 주름(16점 별 모양)
            return [((r_ if q % 2 == 0 else r_ * 0.62) * math.cos(math.radians(22.5 * q + 11.25)),
                     (r_ if q % 2 == 0 else r_ * 0.62) * math.sin(math.radians(22.5 * q + 11.25))) for q in range(16)]
        for (z0, r0), (z1, r1) in zip(lv, lv[1:]):
            loft(p, fold, star(r0), star(r1), z0, z1, caps=(False, False), tile=0.1)
        for k in range(8):                                                     # 아래로 모인 露先
            a = math.radians(22.5 + 45 * k)
            p.seg(wh, (0.02 * math.cos(a), 0.02 * math.sin(a), 0.262), (0.018 * math.cos(a), 0.018 * math.sin(a), 0.24), 0.0035, n=5)
        p.cyl(wh, 0, 0, 0.215, 0.245, 0.012, n=10)                                             # ろくろ(내린 자리)
        band = p.mat("P_strap", "#f0f2f2", rough=0.55)
        p.lathe(band, [(0.0445, 0.5), (0.0445, 0.522)], n=16, cap0=False, cap1=False)          # 흰 여밈 띠(벨크로)
        p.box(band, 0.042, 0.05, -0.008, 0.008, 0.49, 0.53)
        p.cyl(wh, 0, 0, top - 0.005, top + 0.022, 0.012, n=10); p.cyl(wh, 0, 0, top + 0.022, top + 0.06, 0.0055, n=8)


def umbrella(p, kind="vinyl", open_=True, tape=False):
    """우산(손잡이 끝 z=0, 세움). vinyl = 투명 비닐(흰 손잡이), black = 검정 장우산."""
    if kind == "vinyl":
        cv = p.mat("P_vinyl", "#e6eef0", rough=0.15, alpha=0.32)
        rib = p.mat("P_rib_steel", "#c9cccf", rough=0.35, metal=0.3)
        hd = p.mat("P_handle_white", "#ece9e0", rough=0.5)
        R, L = 0.45, 0.86
    else:
        cv = p.mat("P_cloth_black", "#141416", rough=0.85, double=True)
        rib = p.mat("P_rib_black", "#2a2a2c", rough=0.5, metal=0.3)
        hd = p.mat("P_handle_black", "#1b1b1c", rough=0.4)
        R, L = 0.52, 0.93
    # 손잡이: 곧은 자루 + 아래 J 고리
    p.seg(hd, (0, 0, 0.06), (0, 0, 0.2), 0.013, n=8)
    pts = [(-0.04 + 0.04 * math.cos(t), 0, 0.06 - 0.04 * math.sin(t)) for t in np.linspace(0, math.pi, 7)]
    for a, b in zip(pts, pts[1:]): p.seg(hd, a, b, 0.011, n=6)
    if tape:
        p.cyl(p.mat("P_tape_yellowed", "#d4bf78", rough=0.6), 0, 0, 0.09, 0.15, 0.0145, n=8)
    p.seg(rib, (0, 0, 0.2), (0, 0, L), 0.006 if kind == "vinyl" else 0.008, n=6)
    if open_:
        top = L - 0.02
        prof = [(0.012, top), (R * 0.55, top - 0.06), (R, top - 0.22)]
        with p.at(yaw=22.5):
            p.lathe(cv, prof, n=8, smooth=False, cap0=False, cap1=False)
        for k in range(8):
            a = math.radians(22.5 + 45 * k)
            e = (R * math.cos(a), R * math.sin(a), top - 0.22)
            m = (R * 0.55 * math.cos(a), R * 0.55 * math.sin(a), top - 0.065)
            p.seg(rib, (0, 0, top), m, 0.0025, n=4, caps=False); p.seg(rib, m, e, 0.0025, n=4, caps=False)
            p.seg(rib, (0, 0, top - 0.33), (m[0] * 0.8, m[1] * 0.8, top - 0.08), 0.002, n=4, caps=False)   # 살 받침
        p.cyl(rib, 0, 0, top, top + 0.05, 0.008, n=6)
    else:
        prof = [(0.012, 0.24), (0.04, 0.34), (0.035, L - 0.12), (0.006, L - 0.02)]
        p.lathe(cv if kind != "vinyl" else p.mat("P_vinyl_folded", "#d9e2e4", rough=0.2, alpha=0.55), prof, n=8, smooth=False)
        p.cyl(rib, 0, 0, L - 0.02, L + 0.04, 0.004, n=6)
        p.cbox(p.mat("P_strap", "#d8dde0" if kind == "vinyl" else "#202022", rough=0.6), 0.03, 0, 0.5, 0.03, 0.012, 0.025)


def paper_sheet(p, tex, w, h, tape=True):
    pap = p.mat("P_paper_%d" % sum(1 for k in p.mats if k.startswith("P_paper_") and k != "P_paper_back"), "#ffffff", rough=0.9, tex=tex)
    back = p.mat("P_paper_back", "#e8e4d8", rough=0.9)
    p.plate(pap, 0, 0, 0, w, h, back_mat=back)
    if tape:
        tp = p.mat("P_tape", "#e9e2c8", rough=0.4, alpha=0.7)
        for cx in (-w / 2 + 0.01, w / 2 - 0.01):
            for cz in (h - 0.02, 0.0):
                p.box(tp, cx - 0.025, cx + 0.025, -0.002, -0.001, cz - 0.005, cz + 0.025)


def plywood_tex(w=512, h=512, seed=0, text=None):
    r = np.random.default_rng(seed)
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(0, 1, w)[None, :]
    g = 0.5 + 0.25 * np.sin((x * 9 + 0.6 * np.sin(y * 7 + seed)) * 6.28) + 0.1 * r.random((h, w))
    base = np.array(hexc("#c8a978")) * 255
    a = base[None, None, :] * (0.82 + 0.18 * g[..., None])
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    im = grime(im, 0.35, seed, tint=(90, 80, 70))
    if text:
        d = ImageDraw.Draw(im)
        f = font(h * 0.2)
        for i, ch in enumerate(text):              # 마커 세로쓰기 느낌
            d.text((w * 0.36 + r.uniform(-6, 6), h * 0.08 + i * h * 0.21), ch, font=f, fill=(25, 25, 28))
    return im


# ===================================================================== 길·바깥
@prop("busstop_sign_kawa", ["c2_09", "c2_10"], why="일본 시골 버스 정류장 표지(둥근 판+시간표). 지어낸 町営バス.")
def _(p): busstop_sign(p, "朝霧川", "あさぎりがわ", 1)


@prop("busstop_sign_eki", ["c1_01"], why="역 앞 시간표 판(c1_01 '한 시간에 한 대').")
def _(p): busstop_sign(p, "朝霧駅前", "あさぎりえきまえ", 2)


def busstop_sign(p, name, kana, seed):
    con = p.mat("P_concrete", "#9a9893", rough=0.95)
    pole = p.mat("P_pole_paint", "#d9d7cf", rough=0.6, metal=0.1)
    p.lathe(con, [(0.24, 0), (0.24, 0.1), (0.18, 0.14)], n=12)
    p.cyl(pole, 0, 0, 0.12, 2.2, 0.03, n=8)
    disc = Image.new("RGB", (512, 512), "#2f6aa8"); d = ImageDraw.Draw(disc)
    d.ellipse([18, 18, 494, 494], fill="#f4f2ea")
    d.rectangle([18, 120, 494, 200], fill="#2f6aa8")
    d.text((256, 160), "朝霧町営バス", font=font(54), fill="#ffffff", anchor="mm")
    d.text((256, 290), name, font=font(110 if len(name) <= 3 else 86), fill="#1d2b3a", anchor="mm")
    d.text((256, 390), kana, font=font(40), fill="#1d2b3a", anchor="mm")
    disc = grime(disc, 0.18, seed)
    m_disc = p.mat("P_bus_disc_" + str(seed), "#ffffff", rough=0.5, tex=disc)
    m_back = p.mat("P_bus_disc_back", "#2f6aa8", rough=0.5)
    with p.at(0, 0, 1.95, pitch=90):
        p.lathe(m_back, [(0.25, -0.01), (0.25, 0.01)], n=24, cap1=True, cap_mat=m_disc)
    # 시간표 상자
    tt = Image.new("RGB", (256, 384), "#f6f4ee"); d = ImageDraw.Draw(tt)
    d.rectangle([0, 0, 256, 46], fill="#2f6aa8"); d.text((128, 23), "時刻表  " + name + " 発", font=font(22), fill="white", anchor="mm")
    hours = [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
    for i, hh in enumerate(hours):
        y = 60 + i * 21
        d.line([(0, y + 19), (256, y + 19)], fill="#c8c8c0")
        d.text((26, y + 9), str(hh), font=font(17), fill="#222", anchor="mm")
        r = np.random.default_rng(seed * 100 + i)
        mins = sorted(r.choice(range(0, 60, 5), size=2 if hh in (7, 8, 17) else 1, replace=False))
        d.text((60, y + 9), "   ".join("%02d" % m for m in mins), font=font(17), fill="#222", anchor="lm")
    tt = grime(tt, 0.22, seed + 5)
    m_tt = p.mat("P_timetable_" + str(seed), "#ffffff", rough=0.4, tex=tt)
    frame = p.mat("P_tt_frame", "#5b6670", rough=0.5, metal=0.2)
    p.box(frame, -0.2, 0.2, -0.06, -0.03, 1.15, 1.7, mats={"-y": m_tt}, fit=("-y",))
    p.box(frame, -0.02, 0.02, -0.03, 0.0, 1.3, 1.6)


@prop("busstop_shelter", ["c2_09", "c2_10"], why="정류장 待合所(골함석 3면 + 나무 의자). 비 장면용.")
def _(p):
    w, dp, h = 2.4, 1.3, 2.25
    stripes = Image.new("RGB", (64, 64), "#9fb0a0"); d = ImageDraw.Draw(stripes)
    for x in range(0, 64, 8): d.line([(x, 0), (x, 64)], fill="#7f8f80", width=3)
    stripes = grime(stripes, 0.3, 3, tint=(110, 80, 50))
    tin = p.mat("P_corrugated", "#ffffff", rough=0.6, metal=0.15, tex=stripes, double=True)
    post = p.mat("P_steel_post", "#6d7468", rough=0.6, metal=0.2)
    roof = p.mat("P_roof_tin", "#7e8678", rough=0.55, metal=0.2, double=True)
    wood = p.mat("P_bench_wood", "#8a6a48", rough=0.8)
    for x in (-w / 2, w / 2):
        for y in (-dp / 2, dp / 2):
            p.cbox(post, x, y, 0, 0.06, 0.06, h - (0.15 if y < 0 else 0.35))
    p.box(tin, -w / 2, w / 2, dp / 2 - 0.02, dp / 2, 0.1, h - 0.35, tile=0.5)             # 뒤
    for x in (-w / 2, w / 2):
        p.box(tin, x - 0.01, x + 0.01, -dp / 2 + 0.25, dp / 2, 0.1, h - 0.4, tile=0.5)   # 옆
    # 비스듬한 지붕(앞이 높음)
    with p.at(0, 0, h - 0.25, pitch=-9):
        p.box(roof, -w / 2 - 0.15, w / 2 + 0.15, -dp / 2 - 0.3, dp / 2 + 0.15, 0.0, 0.03)
    # 의자
    for k in range(3):
        p.box(wood, -w / 2 + 0.15, w / 2 - 0.15, dp / 2 - 0.5 + k * 0.12, dp / 2 - 0.4 + k * 0.12, 0.42, 0.45)
    for x in (-0.9, 0.0, 0.9):
        p.cbox(post, x, dp / 2 - 0.3, 0, 0.04, 0.3, 0.42)
    # 벽에 붙은 바랜 종이(노선도)
    m = p.mat("P_route_map", "#ffffff", rough=0.9, tex=grime(sign(256, 180, "#f2efe6", [("朝霧町営バス 路線図", 0.12, "#2f6aa8", 0.14),
                                                                                    ("駅前 ― 本陣前 ― 朝霧川 ― 東町", 0.1, "#333", 0.55)], border="#2f6aa8"), 0.3, 9))
    p.plate(m, 0.6, dp / 2 - 0.025, 1.2, 0.5, 0.35)


@prop("busstop_bench", ["c2_09"], fab="quixel wooden bench", why="정류장 의자만 따로(待合所 없이 놓을 때).")
def _(p):
    wood = p.mat("P_bench_wood", "#8a6a48", rough=0.8); st = p.mat("P_steel_post", "#6d7468", rough=0.6, metal=0.2)
    for k in range(3): p.box(wood, -0.8, 0.8, -0.18 + k * 0.12, -0.08 + k * 0.12, 0.42, 0.45)
    p.box(wood, -0.8, 0.8, 0.2, 0.23, 0.55, 0.8)
    for x in (-0.65, 0.65):
        p.cbox(st, x, 0, 0, 0.04, 0.4, 0.42); p.cbox(st, x, 0.21, 0.42, 0.04, 0.03, 0.4)


@prop("umbrella_vinyl_open", ["c5_09", "c2_09"], why="투명 비닐우산(펼침, 편의점식 65 cm 살 8개, 흰 테두리·露先). 손잡이 끝 원점. 손에 들 땐 자루(0.13 m)를 쥠.")
def _(p): vinyl_umbrella(p, True)


@prop("umbrella_vinyl_closed", ["c2_09", "c7_02"], why="투명 비닐우산(접힘). 정류장 의자에 두고 간 것, 끝 장 실험대에 기대 세움(손잡이 누런 테이프).")
def _(p): vinyl_umbrella(p, False, tape=True)


@prop("umbrella_vinyl_lean", ["c7_02", "title"], why="접은 투명 비닐우산을 기대 세운 모양(石突 = 원점·바닥, 손잡이가 로컬 -y 쪽으로 20.6° 기울어 높이 0.8 m 모서리에 닿음). 끝 장·엔딩 뒤 시작 화면 지학실 실험대.")
def _(p):
    with p.at(pitch=20.6):
        with p.at(0, 0, 0.92, pitch=180):
            with p.at(yaw=-90): vinyl_umbrella(p, False, tape=True)                # J 고리가 실험대 쪽(-y)으로 걸리게


@prop("umbrella_black_open", ["c6_01", "c6_02", "c6_10"], why="검정 장우산(6장 내내).")
def _(p): umbrella(p, "black", True)


@prop("umbrella_black_closed", ["c6_01"], why="검정 장우산(접힘).")
def _(p): umbrella(p, "black", False)


@prop("postbox_round", ["c1_02", "c5_02", "c7_07"], why="상점길 모퉁이 빨간 둥근 우체통(쇼와 풍 丸ポスト, 로고·마크 없음). 5장에서 시오리가 투입구를 두 번 톡톡, 끝 장 사진에도 나옴.")
def _(p):
    red = p.mat("P_post_red", "#b8231c", rough=0.45, metal=0.05)
    dark = p.mat("P_post_slot", "#1a1a1a", rough=0.8)
    con = p.mat("P_concrete", "#9a9893", rough=0.95)
    p.cbox(con, 0, 0, 0, 0.5, 0.5, 0.08)
    p.lathe(red, [(0.17, 0.08), (0.2, 0.12), (0.2, 1.18), (0.215, 1.2), (0.215, 1.24), (0.17, 1.3), (0.09, 1.35), (0.0, 1.37)], n=20, cap0=False)
    p.lathe(red, [(0.205, 0.5), (0.205, 0.53)], n=20, cap0=False, cap1=False)                   # 띠
    # 투입구 두 개(앞) + 차양
    for x in (-0.075, 0.075):
        p.box(dark, x - 0.06, x + 0.06, -0.205, -0.19, 1.02, 1.045)
        p.box(red, x - 0.07, x + 0.07, -0.235, -0.19, 1.05, 1.065)
    # 앞 흰 안내판(수거 시간표 — 글자는 흐릿한 줄만)
    t = Image.new("RGB", (160, 220), "#f2efe6"); d = ImageDraw.Draw(t)
    d.text((80, 26), "取集時刻", font=font(26), fill="#333", anchor="mm")
    for k in range(4): d.line([(25, 70 + k * 36), (135, 70 + k * 36)], fill="#888", width=4)
    m = p.mat("P_post_plate", "#ffffff", rough=0.5, tex=grime(t, 0.25, 12))
    with p.at(0, -0.2, 0.0):
        p.plate(m, 0, -0.004, 0.72, 0.16, 0.22)
    # 아래 꺼내는 문(옆선만)
    p.box(dark, -0.11, 0.11, -0.203, -0.2, 0.2, 0.205); p.box(dark, -0.11, 0.11, -0.203, -0.2, 0.47, 0.475)


@prop("drain_grate_new", ["c1_03"], why="旧街道 가운데 새 배수구 덮개(グレーチング). 밟는 소리가 달라지는 곳. 윗면이 원점(길 높이에 맞춤).")
def _(p):
    st = p.mat("P_galv_new", "#c4c8ca", rough=0.35, metal=0.3)
    pit = p.mat("P_pit_dark", "#151515", rough=1.0)
    W, L = 0.5, 1.0
    p.box(pit, -W / 2, W / 2, -L / 2, L / 2, -0.35, -0.3)
    p.box(st, -W / 2, -W / 2 + 0.03, -L / 2, L / 2, -0.04, 0.0); p.box(st, W / 2 - 0.03, W / 2, -L / 2, L / 2, -0.04, 0.0)
    p.box(st, -W / 2, W / 2, -L / 2, -L / 2 + 0.03, -0.04, 0.0); p.box(st, -W / 2, W / 2, L / 2 - 0.03, L / 2, -0.04, 0.0)
    for y in np.arange(-L / 2 + 0.06, L / 2 - 0.04, 0.033):
        p.box(st, -W / 2 + 0.03, W / 2 - 0.03, y - 0.0025, y + 0.0025, -0.035, 0.0)
    p.box(st, -0.003, 0.003, -L / 2, L / 2, -0.035, -0.003)


@prop("manhole_hero", ["c2_07", "c6_02"], fab="quixel manhole cover", why="맨홀(필름 2번). 마을 문장(우산·빗방울, 지어냄). 지도에 깔린 맨홀보다 가까이서 찍힘. 윗면 원점.")
def _(p):
    im = Image.new("RGB", (512, 512), "#2c2c2c"); d = ImageDraw.Draw(im)
    lite = "#5d5d5a"
    d.ellipse([8, 8, 504, 504], fill="#3a3a38"); d.ellipse([40, 40, 472, 472], outline=lite, width=8)
    for k in range(36):                                  # 바깥 띠 미끄럼 방지 무늬
        a = 2 * math.pi * k / 36
        d.line([(256 + 205 * math.cos(a), 256 + 205 * math.sin(a)), (256 + 240 * math.cos(a), 256 + 240 * math.sin(a))], fill=lite, width=6)
    d.pieslice([136, 150, 376, 390], 180, 360, fill=lite)          # 우산
    for k in range(5): d.pieslice([136 + k * 48, 254, 184 + k * 48, 290], 180, 360, fill="#3a3a38")
    d.line([(256, 150), (256, 340)], fill=lite, width=9); d.arc([226, 320, 256, 350], 0, 180, fill=lite, width=9)
    for (x, y) in [(170, 120), (330, 110), (380, 200), (130, 220), (300, 370), (200, 380)]:
        d.ellipse([x - 9, y - 14, x + 9, y + 8], fill=lite)
    d.text((256, 420), "あさぎり  おすい", font=font(34), fill=lite, anchor="mm")
    im = im.filter(ImageFilter.GaussianBlur(0.8))
    m = p.mat("P_manhole_hero", "#ffffff", rough=0.55, metal=0.2, tex=im)
    p.lathe(p.mat("P_iron", "#3a3a38", rough=0.6, metal=0.2), [(0.3, -0.03), (0.3, 0.005)], n=24, cap0=False, cap_mat=m)


@prop("water_puddle", ["c2_07", "c6_02", "c1_02", "c5_02"], why="빗물 웅덩이(반투명, 맨홀·길 어디든). 윗면 원점.")
def _(p):
    w = p.mat("P_puddle", "#2a3036", rough=0.02, alpha=0.55)
    ang = np.linspace(0, 2 * math.pi, 25)
    r = 0.55 + 0.12 * np.sin(ang * 3 + 1) + 0.06 * np.sin(ang * 5)
    V = [(0, 0, 0.004)] + [(1.3 * rr * math.cos(a), rr * math.sin(a), 0.004) for rr, a in zip(r, ang)]
    F = []
    for k in range(24): F += [0, k + 1, k + 2]
    p.add(w, V, F, [(0.5, 0.5)] * len(V))


@prop("fence_mesh_kasen", ["c6_06"], why="2036 물길(U1) 입구 철망 + 「危険 立入禁止 朝霧市 河川課」 표지. 폭 1.6 m(U1 1.4 m).")
def _(p):
    pipe = p.mat("P_galv", "#a9adb0", rough=0.45, metal=0.3)
    con = p.mat("P_concrete", "#9a9893", rough=0.95)
    W, H = 1.6, 1.8
    chain = Image.new("RGBA", (128, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(chain)
    for k in range(-2, 3):
        d.line([(k * 64, 0), (k * 64 + 128, 128)], fill=(170, 174, 176, 255), width=5)
        d.line([(k * 64 + 128, 0), (k * 64, 128)], fill=(170, 174, 176, 255), width=5)
    m_chain = p.mat("P_chainlink", "#ffffff", rough=0.45, metal=0.3, tex=chain, mask=True)
    p.face(m_chain, (-W / 2, 0, 0.1), (1, 0, 0), (0, 0, 1), W, H - 0.1, tile=0.12)
    for x in (-W / 2, W / 2): p.seg(pipe, (x, 0, 0.0), (x, 0, H), 0.022, n=8)
    for z in (0.1, H): p.seg(pipe, (-W / 2, 0, z), (W / 2, 0, z), 0.018, n=8)
    for x in (-W / 2, W / 2): p.cbox(con, x, 0, 0, 0.16, 0.5, 0.12)
    sg = sign(360, 260, "#ffffff", [("危険", 0.3, "#c0201c", 0.24), ("立入禁止", 0.2, "#c0201c", 0.55), ("朝霧市 河川課", 0.11, "#222", 0.85)], border="#c0201c")
    m_s = p.mat("P_sign_kasen", "#ffffff", rough=0.4, tex=grime(sg, 0.08, 4))
    p.plate(m_s, 0, -0.03, 0.95, 0.45, 0.32, t=0.01, back_mat=p.mat("P_sign_back", "#b8bcbf", metal=0.2, rough=0.5))
    for x in (-0.2, 0.2): p.seg(p.mat("P_wire", "#888", rough=0.5, metal=0.3), (x, -0.02, 1.26), (x, 0.0, 1.3), 0.003, n=4)


@prop("paper_kyugyo", ["c1_04", "c6_12"], why="사진관 셔터의 「休業中」 종이(A4).")
def _(p):
    t = sign(420, 594, "#faf8f0", [("休業中", 0.14, "#1c1c1c", 0.28), ("都合により", 0.05, "#333", 0.5), ("しばらく休ませて", 0.05, "#333", 0.58),
                                   ("いただきます", 0.05, "#333", 0.66), ("柳瀬写真館", 0.05, "#333", 0.84)])
    paper_sheet(p, grime(t, 0.12, 21), 0.21, 0.297)


@prop("paper_urimono", ["c1_04", "c6_12"], why="사진관 셔터의 「売物件」 종이(A3, 지어낸 부동산).")
def _(p):
    t = sign(420, 594, "#ffffff", [("売物件", 0.17, "#c0201c", 0.2), ("土地・建物", 0.07, "#222", 0.42), ("店舗付住宅", 0.07, "#222", 0.52),
                                   ("お問い合わせ", 0.05, "#222", 0.7), ("朝霧不動産", 0.08, "#1f4f8f", 0.8), ("☎ 0000-00-0000", 0.05, "#222", 0.9)],
             border="#c0201c")
    paper_sheet(p, grime(t, 0.1, 22), 0.297, 0.42)


@prop("paper_tenant", ["c6_04"], why="2036 찻집 빙수 깃발 자리의 「テナント募集」 종이(A3).")
def _(p):
    t = sign(420, 594, "#ffffff", [("テナント", 0.15, "#1f4f8f", 0.2), ("募集", 0.17, "#1f4f8f", 0.38), ("1階 約10坪", 0.06, "#222", 0.58),
                                   ("お問い合わせ", 0.05, "#222", 0.72), ("朝霧不動産", 0.08, "#1f4f8f", 0.82), ("☎ 0000-00-0000", 0.05, "#222", 0.92)],
             border="#1f4f8f")
    paper_sheet(p, grime(t, 0.12, 23), 0.297, 0.42)


@prop("paper_lostfound", ["c6_01"], why="분실물 우산 통 종이 「落とし物です ご自由にお使いください」.")
def _(p):
    t = sign(420, 297, "#fbfaf4", [("落とし物です", 0.16, "#222", 0.33), ("ご自由にお使いください", 0.1, "#222", 0.66), ("事務室", 0.08, "#555", 0.88, 0.8)])
    paper_sheet(p, grime(t, 0.15, 24), 0.21, 0.148)


@prop("sign_darkroom_door", ["c2_02", "c7_03"], why="준비실 문 「暗室 使用中は開けないこと 写真部」(문에 거는 판).")
def _(p):
    t = sign(480, 180, "#f2ede0", [("暗室", 0.36, "#a02020", 0.3), ("使用中は開けないこと", 0.16, "#222", 0.68), ("写真部", 0.12, "#444", 0.88, 0.86)], border="#333")
    m = p.mat("P_sign_darkroom", "#ffffff", rough=0.6, tex=grime(t, 0.3, 25))
    p.plate(m, 0, 0, 0, 0.3, 0.11, t=0.006, back_mat=p.mat("P_board_back", "#a98c62"))
    p.seg(p.mat("P_string", "#d8cfb8"), (-0.12, 0.003, 0.11), (0, 0.003, 0.2), 0.0015, n=4); p.seg(p.mat("P_string", "#d8cfb8"), (0, 0.003, 0.2), (0.12, 0.003, 0.11), 0.0015, n=4)


@prop("wedding_frame_easel", ["c4_07"], why="사진관 쇼윈도 안 빛바랜 결혼사진 액자(받침대 포함). 2036(c6_12)엔 치움.")
def _(p):
    W, H = 512, 640
    y, x = np.mgrid[0:H, 0:W] / np.array([H, W])[:, None, None]
    a = 0.75 - 0.25 * y
    for (cx, cy, rx, ry) in [(0.38, 0.62, 0.13, 0.38), (0.62, 0.6, 0.11, 0.4), (0.38, 0.27, 0.06, 0.06), (0.62, 0.25, 0.055, 0.055)]:
        a = a - 0.35 * np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2) * 2.5)
    a = a + 0.25 * np.exp(-(((x - 0.38) / 0.16) ** 2 + ((y - 0.75) / 0.3) ** 2) * 2.5)     # 흰 드레스
    sep = np.stack([a * 1.0, a * 0.86, a * 0.66], -1) * 255
    ph = grime(Image.fromarray(sep.clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5)), 0.3, 26)
    m_ph = p.mat("P_photo_wedding", "#ffffff", rough=0.3, tex=ph)
    fr = p.mat("P_frame_gold", "#8a6f3a", rough=0.4, metal=0.3)
    with p.at(0, 0, 0.0, pitch=-12):
        p.box(fr, -0.2, 0.2, 0.0, 0.02, 0.05, 0.55, mats={"-y": p.mat("P_mat_board", "#e8e0cc", rough=0.9)})
        p.plate(m_ph, 0, -0.002, 0.11, 0.3, 0.38)
        for (x0, x1, z0, z1) in [(-0.2, 0.2, 0.05, 0.08), (-0.2, 0.2, 0.52, 0.55), (-0.2, -0.17, 0.05, 0.55), (0.17, 0.2, 0.05, 0.55)]:
            p.box(fr, x0, x1, -0.012, 0.0, z0, z1)
    wd = p.mat("P_easel_wood", "#5a4030", rough=0.7)
    p.bar(wd, (0, 0.2, 0.0), (0, 0.04, 0.5), 0.02)
    p.box(wd, -0.22, 0.22, -0.04, 0.0, 0.0, 0.03)


@prop("board_window_inner", ["c6_12"], fab="quixel plywood", why="2036 사진관 쇼윈도 안쪽 판자(1.8×1.9 m, 합판).")
def _(p):
    m = p.mat("P_plywood_a", "#ffffff", rough=0.85, tex=plywood_tex(seed=1))
    p.box(m, -0.9, 0.9, 0, 0.012, 0, 1.9, fit=("-y", "+y"))


@prop("board_kaitai", ["c6_08"], why="2036 坂の上アパート(T2) 창마다 합판, 마커 「解体予定」. 창 하나 크기 0.95×1.25 m.")
def _(p):
    m = p.mat("P_plywood_k", "#ffffff", rough=0.85, tex=plywood_tex(seed=2, text="解体予定"))
    p.box(m, -0.475, 0.475, 0, 0.012, 0, 1.25, fit=("-y",))


@prop("board_plain", ["c6_08"], fab="quixel plywood", why="글 없는 같은 합판(창마다 섞어 씀).")
def _(p):
    m = p.mat("P_plywood_b", "#ffffff", rough=0.85, tex=plywood_tex(seed=3))
    p.box(m, -0.475, 0.475, 0, 0.012, 0, 1.25, fit=("-y",))


@prop("notice_kaitai", ["c6_08"], why="T2 입구 「解体工事のお知らせ」 안내판(말뚝 둘, 지어낸 시공사).")
def _(p):
    t = sign(600, 400, "#ffffff", [("解体工事のお知らせ", 0.1, "#1a1a1a", 0.12), ("建物名  坂の上アパート", 0.07, "#222", 0.34, 0.45),
                                   ("工  期  2036年4月1日 〜 6月30日", 0.07, "#222", 0.48, 0.48), ("施  工  朝霧建設", 0.07, "#222", 0.62, 0.38),
                                   ("ご迷惑をおかけします", 0.07, "#222", 0.84)], border="#1f4f8f")
    m = p.mat("P_notice_kaitai", "#ffffff", rough=0.5, tex=grime(t, 0.06, 27))
    p.plate(m, 0, -0.02, 0.9, 0.9, 0.6, t=0.015, back_mat=p.mat("P_sign_back", "#b8bcbf", metal=0.2, rough=0.5))
    st = p.mat("P_stake", "#8c7a60", rough=0.9)
    for x in (-0.4, 0.4): p.cbox(st, x, 0.01, 0.0, 0.05, 0.05, 1.5)


@prop("umbrella_stand_lost", ["c6_01"], why="체육관 접수대 옆 분실물 우산 통(검정 장우산 셋 + 비닐 하나 + 종이).")
def _(p):
    gal = p.mat("P_galv", "#a9adb0", rough=0.45, metal=0.3)
    s = 0.17
    p.box(gal, -s, s, -s, s, 0, 0.02)
    for (x0, x1, y0, y1) in [(-s, s, -s, -s + 0.01), (-s, s, s - 0.01, s), (-s, -s + 0.01, -s, s), (s - 0.01, s, -s, s)]:
        p.box(gal, x0, x1, y0, y1, 0, 0.5)
    for (x, y, k, tilt) in [(-0.08, -0.06, "black", (8, -6)), (0.08, -0.05, "black", (-7, -9)), (-0.05, 0.08, "black", (5, 9)), (0.08, 0.08, "vinyl", (-9, 6))]:
        with p.at(x, y, 0.02, pitch=tilt[1], roll=tilt[0]):
            umbrella(p, k, False)
    t = sign(420, 297, "#fbfaf4", [("落とし物です", 0.16, "#222", 0.33), ("ご自由にお使いください", 0.1, "#222", 0.66), ("事務室", 0.08, "#555", 0.88, 0.8)])
    with p.at(0, -s - 0.002, 0.25):
        paper_sheet(p, grime(t, 0.15, 24), 0.21, 0.148)


@prop("reception_table", ["c1_05", "c1_06", "c6_01"], fab="quixel folding table", why="체육관 앞 접이식 長机 + 흰 천 + 방명록·펜 + 종이컵 꽃 한 송이.")
def _(p):
    top = p.mat("P_table_top", "#c9b58e", rough=0.6); leg = p.mat("P_steel_leg", "#8c8f92", rough=0.4, metal=0.3)
    cloth = p.mat("P_cloth_white", "#efefea", rough=0.95, double=True)
    p.box(top, -0.9, 0.9, -0.225, 0.225, 0.68, 0.70)
    for x in (-0.82, 0.82):
        p.bar(leg, (x, -0.2, 0.0), (x, -0.2, 0.68), 0.025); p.bar(leg, (x, 0.2, 0.0), (x, 0.2, 0.68), 0.025)
        p.bar(leg, (x, -0.2, 0.05), (x, 0.2, 0.05), 0.02)
    p.box(cloth, -0.92, 0.92, -0.235, 0.235, 0.70, 0.705)
    p.box(cloth, -0.92, 0.92, -0.24, -0.235, 0.35, 0.705)                 # 앞으로 늘어진 천
    # 방명록(펼침, 졸업 연도 칸)
    pg = lined_paper(512, 360, step=0.08, scribble=0.45, seed=31)
    d = ImageDraw.Draw(pg)
    d.text((256, 18), "ご芳名  (卒業年度)", font=font(22), fill="#333", anchor="mm")
    for xx in (180, 300): d.line([(xx, 40), (xx, 360)], fill="#9fb3c8", width=1)
    m_pg = p.mat("P_guestbook", "#ffffff", rough=0.9, tex=pg)
    p.box(p.mat("P_book_cover", "#3d4a5c", rough=0.7), -0.3, 0.06, -0.16, 0.06, 0.705, 0.712)
    with p.at(-0.12, -0.05, 0.712):
        p.face(m_pg, (-0.17, -0.105, 0.0), (1, 0, 0), (0, 1, 0), 0.34, 0.21, fit=True)
    p.bar(p.mat("P_pen", "#2244aa", rough=0.3), (0.1, -0.12, 0.716), (0.24, -0.06, 0.716), 0.008)
    # 종이컵 꽃
    cup = p.mat("P_papercup", "#f6f5f0", rough=0.8)
    with p.at(0.5, 0.0, 0.705):
        p.lathe(cup, [(0.028, 0), (0.038, 0.09)], n=10, cap1=False)
        p.lathe(p.mat("P_water", "#9fb4c0", rough=0.05, alpha=0.6), [(0.035, 0.0), (0.035, 0.07)], n=10, cap0=False)
        stem = p.mat("P_stem", "#4f7a3a", rough=0.8)
        p.seg(stem, (0, 0, 0.01), (0.01, 0.005, 0.24), 0.0025, n=4)
        p.seg(stem, (0.005, 0, 0.12), (0.04, -0.01, 0.15), 0.002, n=4)
        fl = p.mat("P_flower", "#f3e7a0", rough=0.7)
        with p.at(0.01, 0.005, 0.24):
            for k in range(6):
                with p.at(yaw=60 * k):
                    p.box(fl, 0.0, 0.03, -0.008, 0.008, 0.0, 0.004)
            p.cyl(p.mat("P_flower_c", "#d9a030"), 0, 0, 0.0, 0.008, 0.008, n=6)


@prop("banner_school", ["c1_05"], why="교문 현수막 「ありがとう 朝霧高等学校 1951–2036」(6×0.9 m, 끈 구멍).")
def _(p):
    t = sign(1536, 230, "#f7f6f0", [("ありがとう  朝霧高等学校  1951 – 2036", 0.52, "#2a3f80", 0.52)], border="#2a3f80", border_w=0.06)
    m = p.mat("P_banner_school", "#ffffff", rough=0.9, tex=grime(t, 0.05, 28), double=True)
    p.plate(m, 0, 0, 0, 6.0, 0.9)
    gm = p.mat("P_grommet", "#b5b5b0", rough=0.3, metal=0.4)
    for x in (-2.95, -1.5, 0, 1.5, 2.95):
        for z in (0.04, 0.86): p.cbox(gm, x, -0.003, z - 0.012, 0.024, 0.004, 0.024)


@prop("kakigori_flag", ["c4_03"], why="찻집 처마 「氷」 깃발(딸기 그림 반쯤 바램). 처마 밑에 거는 막대 포함, 막대 높이 원점.")
def _(p):
    W, H = 384, 420
    im = Image.new("RGB", (W, H), "#ffffff"); d = ImageDraw.Draw(im)
    for k in range(4):                               # 아래 물결
        y = 330 + k * 18
        d.line([(x, y + 8 * math.sin(x / 22 + k)) for x in range(0, W, 6)], fill="#2a63b8", width=7)
    d.text((W / 2, 140), "氷", font=font(230), fill="#d0201c", anchor="mm")
    d.polygon([(250, 250), (340, 250), (322, 300), (268, 300)], fill="#e8eef2")          # 그릇
    d.ellipse([255, 205, 335, 265], fill="#e04060")                                       # 딸기 시럽
    for (x, y) in [(60, 60), (90, 40)]: d.arc([x, y, x + 30, y + 20], 200, 340, fill="#2a63b8", width=4)   # 물떼새
    im = grime(im, 0.55, 29, tint=(200, 190, 170))
    arr = np.asarray(im).astype(float); arr[:, W // 2:, 0] = arr[:, W // 2:, 0] * 0.6 + 255 * 0.4     # 오른쪽 반 더 바램
    arr[:, W // 2:, 1:] = arr[:, W // 2:, 1:] * 0.75 + 230 * 0.25
    m = p.mat("P_flag_kori", "#ffffff", rough=0.95, tex=Image.fromarray(arr.clip(0, 255).astype(np.uint8)), double=True)
    p.seg(p.mat("P_rod_bamboo", "#b59a62", rough=0.6), (-0.36, 0, 0), (0.36, 0, 0), 0.008, n=6)
    p.plate(m, 0, 0, -0.56, 0.5, 0.55)


@prop("vending_machine", ["c4_03"], why="자판기(직접 모델링 방침, 지어낸 상표 없음). 진열창 빛남.")
def _(p):
    body = p.mat("P_vm_body", "#e9e6df", rough=0.4, metal=0.05); side = p.mat("P_vm_side", "#3d6aa8", rough=0.4)
    dark = p.mat("P_vm_dark", "#202224", rough=0.5)
    W, D, H = 1.0, 0.72, 1.83
    p.box(side, -W / 2, W / 2, -D / 2, D / 2, 0.05, H, mats={"-y": body}, tile=0.5)
    p.box(dark, -W / 2 + 0.02, W / 2 - 0.02, -D / 2 + 0.02, D / 2 - 0.02, 0, 0.05)
    im = Image.new("RGB", (512, 420), "#f4f4f2"); d = ImageDraw.Draw(im)
    cols = ["#c03a2b", "#2c6fb6", "#2f8f4e", "#e0a020", "#6b4a2b", "#d8d8d8", "#8a2c7a", "#e06030"]
    r = np.random.default_rng(5)
    for row in range(3):
        y0 = 20 + row * 135
        d.rectangle([0, y0 + 98, 512, y0 + 132], fill="#1d4f9a" if row < 2 else "#b8302a")
        d.text((256, y0 + 115), "つめた〜い" if row < 2 else "あったか〜い", font=font(22), fill="white", anchor="mm")
        for k in range(8):
            x = 14 + k * 62; c = cols[r.integers(len(cols))]
            if r.random() < 0.5: d.rounded_rectangle([x + 10, y0 + 8, x + 42, y0 + 92], 10, fill=c)
            else: d.rounded_rectangle([x + 6, y0 + 30, x + 46, y0 + 92], 6, fill=c)
            d.text((x + 26, y0 + 98 - 9), "", font=font(14))
    m_disp = p.mat("P_vm_display", "#ffffff", rough=0.15, tex=im, emit="#3a3a38", emit_tex=True)
    p.face(m_disp, (-0.44, -D / 2 - 0.005, 0.98), (1, 0, 0), (0, 0, 1), 0.72, 0.78, fit=True)
    for row in range(3):                      # 버튼 줄
        for k in range(8):
            p.cbox(p.mat("P_vm_btn", "#e0e0e0", emit="#202020"), -0.4 + k * 0.09, -D / 2 - 0.008, 1.0 + row * 0.26 + 0.02, 0.03, 0.01, 0.015)
    p.box(dark, -0.44, 0.28, -D / 2 - 0.01, -D / 2, 0.12, 0.32)               # 꺼내는 곳
    p.box(p.mat("P_vm_flap", "#4a4d50", rough=0.3), -0.42, 0.26, -D / 2 - 0.02, -D / 2 - 0.01, 0.14, 0.3)
    p.box(dark, 0.3, 0.44, -D / 2 - 0.02, -D / 2, 0.8, 1.0)                    # 돈 넣는 곳
    p.box(p.mat("P_vm_coin", "#b0b4b8", metal=0.4, rough=0.3), 0.33, 0.41, -D / 2 - 0.025, -D / 2 - 0.02, 0.9, 0.97)


@prop("padlock_new", ["c6_07"], fab="quixel padlock", why="2036 霧屋 뒷문 새 자물쇠.")
def _(p):
    p.box(p.mat("P_brass", "#c9a54a", rough=0.3, metal=0.5), -0.025, 0.025, -0.012, 0.012, 0, 0.045)
    st = p.mat("P_chrome", "#b9bcbf", rough=0.3, metal=0.4)
    pts = [(0.017 * math.cos(t), 0, 0.045 + 0.022 + 0.022 * math.sin(t)) for t in np.linspace(0, math.pi, 7)]
    p.seg(st, (0.017, 0, 0.045), pts[0], 0.004, n=6)
    for a, b in zip(pts, pts[1:]): p.seg(st, a, b, 0.004, n=6)
    p.seg(st, pts[-1], (-0.017, 0, 0.045), 0.004, n=6)


@prop("door_bell", ["c6_07"], why="霧屋 앞문 위 종(문 열면 울림 — 게임에서 처음 듣는 소리). 원점 = 문틀에 붙는 자리.")
def _(p):
    br = p.mat("P_brass", "#c9a54a", rough=0.3, metal=0.5)
    p.bar(p.mat("P_bracket", "#2f2f2f", rough=0.5, metal=0.3), (0, 0, 0), (0, -0.12, 0), 0.008)
    p.seg(br, (0, -0.12, 0), (0, -0.12, -0.05), 0.0015, n=4)
    with p.at(0, -0.12, -0.11):
        p.lathe(br, [(0.035, 0.0), (0.03, 0.02), (0.018, 0.05), (0.004, 0.06)], n=12, cap0=False)
        p.seg(br, (0, 0, 0.0), (0, 0, -0.015), 0.004, n=4)


@prop("kiriya_counter", ["c3_09", "c5_03", "c6_07"], why="霧屋 카운터(나무 + 유리 진열장 속 중고 카메라 셋). 장부·종은 따로.")
def _(p):
    wd = p.mat("P_counter_wood", "#6a4a30", rough=0.6); top = p.mat("P_counter_top", "#4a3322", rough=0.4)
    gl = p.mat("P_glass", "#cfe0e6", rough=0.05, alpha=0.18)
    p.box(wd, -1.0, 0.2, -0.28, 0.28, 0, 0.92); p.box(top, -1.03, 1.03, -0.3, 0.3, 0.92, 0.96)
    p.box(wd, 0.2, 1.0, -0.28, 0.28, 0, 0.35)
    p.box(gl, 0.2, 1.0, -0.28, -0.27, 0.35, 0.92); p.box(gl, 0.99, 1.0, -0.28, 0.28, 0.35, 0.92)
    p.box(p.mat("P_felt", "#3a2a2a", rough=1.0), 0.22, 0.98, -0.26, 0.26, 0.35, 0.37)
    for k, x in enumerate((0.35, 0.6, 0.85)):
        with p.at(x, 0, 0.37, yaw=(-12, 5, 20)[k], scale=1.0):
            camera(p)


def camera(p):
    blk = p.mat("P_leather", "#1c1c1c", rough=0.8); chrome = p.mat("P_chrome", "#b9bcbf", rough=0.3, metal=0.4)
    p.box(blk, -0.068, 0.068, -0.018, 0.018, 0.0, 0.055); p.box(chrome, -0.068, 0.068, -0.019, 0.019, 0.055, 0.078)
    p.box(chrome, -0.068, 0.068, -0.019, 0.019, -0.004, 0.0)
    with p.at(0.0, -0.018, 0.04, pitch=90):
        p.lathe(blk, [(0.026, 0), (0.026, 0.012), (0.022, 0.012), (0.022, 0.035)], n=14, cap1=True,
                cap_mat=p.mat("P_lens_glass", "#203040", rough=0.05, metal=0.2))
        p.lathe(chrome, [(0.0265, 0.012), (0.0265, 0.016)], n=14, cap0=False, cap1=False)
    p.box(p.mat("P_vf_glass", "#405060", rough=0.05), -0.055, -0.035, -0.0195, -0.019, 0.06, 0.072)
    p.box(p.mat("P_vf_glass", "#405060", rough=0.05), 0.035, 0.05, -0.0195, -0.019, 0.06, 0.072)
    p.cyl(chrome, 0.045, 0.0, 0.078, 0.088, 0.008, n=10); p.cyl(chrome, -0.05, 0.0, 0.078, 0.092, 0.01, n=10)
    p.cyl(chrome, 0.025, 0.0, 0.078, 0.086, 0.005, n=8)


@prop("kiriya_ledger", ["c3_09", "c5_03", "c6_07", "c7_05"], why="霧屋 외상 장부(펼침, 표지 테이프). 맨 위 「시오리」 줄은 화면 글로 — 그림엔 읽히지 않는 연필 줄만.")
def _(p):
    pgL = lined_paper(400, 560, "#efe8d6", "#b3a68e", step=0.045, scribble=0.9, seed=41)
    pgR = lined_paper(400, 560, "#efe8d6", "#b3a68e", step=0.045, scribble=0.3, seed=42)
    for im in (pgL, pgR):
        d = ImageDraw.Draw(im)
        for x in (80, 190, 300): d.line([(x, 40), (x, 560)], fill="#b3a68e")
    cov = p.mat("P_ledger_cover", "#2e4a3a", rough=0.8); tape = p.mat("P_tape_cloth", "#c9bf9c", rough=0.8)
    p.box(cov, -0.22, 0.22, -0.155, 0.155, 0, 0.006)
    p.box(tape, -0.012, 0.012, -0.156, 0.156, 0, 0.007)
    pg = p.mat("P_ledger_edge", "#e6dcc4", rough=0.9)
    for sgn, im, k in ((-1, pgL, "L"), (1, pgR, "R")):
        with p.at(sgn * 0.105, 0, 0.006, roll=sgn * 3):
            p.box(pg, -0.1, 0.1, -0.148, 0.148, 0, 0.012, mats={"+z": p.mat("P_ledger_page" + k, "#ffffff", rough=0.9, tex=im)}, fit=("+z",))


@prop("storage_shed", ["c6_08"], fab=None, why="2036 X4 ねずみ穴 앞을 막는 철제 물치(상표 없음). 2.1×0.9×1.9 m.")
def _(p):
    body = p.mat("P_shed_body", "#d8d3c2", rough=0.5, metal=0.1); door = p.mat("P_shed_door", "#cfc9b6", rough=0.5, metal=0.1)
    roof = p.mat("P_shed_roof", "#5d6a5a", rough=0.5, metal=0.2); base = p.mat("P_shed_base", "#3a3c3d", rough=0.6, metal=0.2)
    p.box(base, -1.05, 1.05, -0.45, 0.45, 0, 0.08)
    p.box(body, -1.05, 1.05, -0.45, 0.45, 0.08, 1.85)
    with p.at(0, 0, 1.85, pitch=-4):
        p.box(roof, -1.1, 1.1, -0.52, 0.5, 0, 0.04)
    for k, x0 in enumerate((-1.0, -0.02)):
        p.box(door, x0, x0 + 1.02, -0.47 - 0.01 * k, -0.45 - 0.01 * k, 0.12, 1.78)
        for z in np.arange(0.25, 1.7, 0.18): p.box(door, x0 + 0.04, x0 + 0.98, -0.475 - 0.01 * k, -0.47 - 0.01 * k, z, z + 0.012)
        p.box(base, x0 + (0.9 if k == 0 else 0.06), x0 + (0.95 if k == 0 else 0.11), -0.49 - 0.01 * k, -0.47 - 0.01 * k, 0.85, 1.05)


@prop("yatai_stall", ["c4_04", "c4_07"], fab=None, why="불꽃 날 계단 아래 노점(SC 쪽). 지어낸 글 「やきそば」.")
def _(p):
    wd = p.mat("P_yatai_wood", "#9a7a52", rough=0.7); cl = p.mat("P_yatai_cloth", "#c8302a", rough=0.9, double=True)
    post = p.mat("P_steel_post", "#6d7468", rough=0.6, metal=0.2)
    p.box(wd, -0.9, 0.9, -0.45, 0.45, 0, 0.9)
    p.box(p.mat("P_yatai_top", "#c0c4c6", metal=0.3, rough=0.4), -0.9, 0.9, -0.45, 0.45, 0.9, 0.93)
    for x in (-0.9, 0.9):
        for y in (-0.45, 0.45): p.cbox(post, x, y, 0.9, 0.04, 0.04, 1.3)
    with p.at(0, 0, 2.2, pitch=-12):
        p.box(cl, -1.0, 1.0, -0.65, 0.55, 0, 0.02)
    t = sign(768, 160, "#f6f3ea", [("やきそば", 0.55, "#c8302a", 0.5)])
    p.plate(p.mat("P_yatai_sign", "#ffffff", tex=t, rough=0.9, double=True), 0, -0.48, 1.88, 1.9, 0.4)
    p.box(p.mat("P_iron_plate", "#2a2a2a", metal=0.3, rough=0.5), -0.6, 0.2, -0.2, 0.3, 0.93, 0.95)
    with p.at(0.55, 0.0, 0.93):
        p.lathe(p.mat("P_lantern_paper", "#f4e3b0", emit="#6a4a20", rough=0.8), [(0.06, 0.0), (0.11, 0.1), (0.11, 0.2), (0.06, 0.3)], n=10)


@prop("amado_fallen", ["c3_13"], fab="quixel wooden panel", why="빈집(T9) 마당에 떨어진 덧문(雨戸). 눕혀 둔 상태.")
def _(p):
    m = p.mat("P_amado", "#ffffff", rough=0.9, tex=grime(plywood_tex(256, 512, seed=6), 0.4, 6, tint=(110, 110, 110)))
    with p.at(0, 0, 0.0, roll=3):
        p.box(m, -0.45, 0.45, -0.88, 0.88, 0.0, 0.03, fit=("+z",))


# ===================================================================== 안(학교·암실·방공호)
@prop("darkroom_bench", ["c7_04", "c2_04"], why="준비실(암실) 작업대 + 스테인리스 싱크 + 수도(녹물 연출은 언리얼 쪽). 2.4×0.7 m.")
def _(p):
    lam = p.mat("P_lam_top", "#8d9196", rough=0.5); cab = p.mat("P_cabinet", "#c8c4b8", rough=0.7)
    ss = p.mat("P_stainless", "#b8bbbe", rough=0.3, metal=0.4)
    p.box(cab, -1.2, 1.2, -0.33, 0.35, 0.0, 0.86)
    p.box(lam, -1.22, 0.45, -0.36, 0.37, 0.86, 0.9); p.box(lam, 1.15, 1.22, -0.36, 0.37, 0.86, 0.9)
    p.box(lam, 0.45, 1.15, 0.27, 0.37, 0.86, 0.9); p.box(lam, 0.45, 1.15, -0.36, -0.3, 0.86, 0.9)
    p.box(ss, 0.47, 1.13, -0.28, 0.25, 0.62, 0.64)
    for (x0, x1, y0, y1) in [(0.47, 1.13, -0.3, -0.28), (0.47, 1.13, 0.25, 0.27), (0.45, 0.47, -0.3, 0.27), (1.13, 1.15, -0.3, 0.27)]:
        p.box(ss, x0, x1, y0, y1, 0.62, 0.9)
    p.box(lam, -1.22, 1.22, 0.35, 0.37, 0.9, 1.2)                          # 등판
    p.seg(ss, (0.8, 0.3, 0.9), (0.8, 0.3, 1.15), 0.012, n=8)
    p.seg(ss, (0.8, 0.3, 1.15), (0.8, 0.12, 1.15), 0.01, n=8); p.seg(ss, (0.8, 0.12, 1.15), (0.8, 0.1, 1.08), 0.009, n=8)
    for x in (0.72, 0.88): p.cyl(p.mat("P_knob_red", "#a83a2a") if x < 0.8 else p.mat("P_knob_blue", "#2a5aa8"), x, 0.3, 1.0, 1.03, 0.018, n=8)
    for x in (-1.15, -0.55, 0.05, 0.65):
        p.box(p.mat("P_cab_door_line", "#9e9a90"), x, x + 0.005, -0.335, -0.33, 0.05, 0.8)
        p.box(p.mat("P_handle", "#555", metal=0.3), x + 0.25, x + 0.33, -0.345, -0.335, 0.72, 0.74)


@prop("safelight", ["c7_04"], why="암실 안전등(붉게 빛남). 원점 = 벽 붙는 뒷면 바닥 가운데.")
def _(p):
    p.box(p.mat("P_safelight_body", "#2a2a2a", rough=0.6, metal=0.2), -0.1, 0.1, -0.1, 0.0, 0.0, 0.15)
    p.box(p.mat("P_safelight_glass", "#ff3018", rough=0.2, emit="#ff2a10"), -0.08, 0.08, -0.102, -0.1, 0.02, 0.13)
    p.seg(p.mat("P_cord", "#111"), (0.0, -0.05, 0.15), (0.0, -0.05, 0.35), 0.003, n=4)


@prop("dev_tank", ["c7_04"], why="현상 탱크(뚜껑 + 깔때기 마개). 뒤집기 입력용.")
def _(p):
    ss = p.mat("P_stainless", "#b8bbbe", rough=0.3, metal=0.4); blk = p.mat("P_tank_cap", "#1d1d1d", rough=0.5)
    p.lathe(ss, [(0.052, 0.0), (0.055, 0.005), (0.055, 0.14), (0.058, 0.15)], n=16)
    p.lathe(blk, [(0.058, 0.15), (0.058, 0.165), (0.03, 0.17), (0.022, 0.185)], n=16)


def bottle(p, label_img, seed):
    gl = p.mat("P_brown_glass", "#4a2a12", rough=0.1, metal=0.0)
    p.lathe(gl, [(0.0, 0.0), (0.045, 0.002), (0.046, 0.15), (0.04, 0.17), (0.016, 0.19), (0.016, 0.215)], n=16)
    p.cyl(p.mat("P_cap_black", "#151515", rough=0.5), 0, 0, 0.21, 0.235, 0.018, n=12)
    m = p.mat("P_label_" + str(seed), "#ffffff", rough=0.8, tex=label_img)
    p.lathe(m, [(0.0465, 0.04), (0.0465, 0.13)], n=8, a0=-140, a1=-40, cap0=False, cap1=False, smooth=True)


for _i, (_nm, _txt) in enumerate([("bottle_developer", "現像液"), ("bottle_stop", "停止液"), ("bottle_fixer", "定着液"), ("bottle_hypo", "水洗促進剤")]):
    def _mk(name=_nm, txt=_txt, i=_i):
        @prop(name, ["c7_04"], fab="quixel glass bottle", why="약품 병 넷(새 라벨, 지어낸 글 「%s 写真部」)." % txt)
        def _(p):
            bottle(p, sign(256, 200, "#fbfaf4", [(txt, 0.24, "#1a1a1a", 0.38), ("写真部 2036", 0.12, "#444", 0.75)], border="#333"), 50 + i)
    _mk()


@prop("bottle_fixer_old", ["c2_04", "c7_04"], why="빈 병, 누렇게 바랜 「定着液 26.6.18」 라벨(2026년 세키네가 붙인 것).")
def _(p):
    t = sign(256, 200, "#f1ead2", [("定着液", 0.28, "#2a2a6a", 0.4), ("26.6.18", 0.13, "#2a2a6a", 0.78, 0.62)])
    bottle(p, grime(t, 0.6, 61), 60)


@prop("print_trays", ["c7_04", "c7_05"], fab=None, why="인화 트레이 셋(흰·회·빨강), 나란히. 인화지 셰이더는 언리얼 쪽.")
def _(p):
    for k, (c, x) in enumerate((("#ececec", -0.42), ("#8a8d90", 0.0), ("#c0392b", 0.42))):
        m = p.mat("P_tray_%d" % k, c, rough=0.5)
        p.box(m, x - 0.18, x + 0.18, -0.145, 0.145, 0.0, 0.006)
        for (x0, x1, y0, y1) in [(-0.18, 0.18, -0.145, -0.137), (-0.18, 0.18, 0.137, 0.145), (-0.18, -0.172, -0.145, 0.145), (0.172, 0.18, -0.145, 0.145)]:
            p.box(m, x + x0, x + x1, y0, y1, 0.0, 0.06)
        p.box(p.mat("P_chem_liquid", "#6a6450", rough=0.02, alpha=0.6), x - 0.172, x + 0.172, -0.137, 0.137, 0.006, 0.03)


@prop("clothesline_pins", ["c7_04", "c7_06", "c7_07"], why="암실 빨래집게 줄 2.2 m + 집게 12개. 원점 = 줄 가운데(걸 높이에 놓음).")
def _(p):
    p.seg(p.mat("P_line_nylon", "#e0ddd0", rough=0.7), (-1.1, 0, 0), (1.1, 0, 0), 0.0015, n=4, caps=False)
    for x in (-1.1, 1.1): p.cbox(p.mat("P_hook", "#777", metal=0.3, rough=0.4), x, 0.01, -0.02, 0.015, 0.02, 0.04)
    wd = p.mat("P_pin_wood", "#d8c39a", rough=0.8); spring = p.mat("P_spring", "#9a9a9a", metal=0.4, rough=0.4)
    for x in np.linspace(-0.95, 0.95, 12):
        for y in (-0.003, 0.003): p.box(wd, x - 0.005, x + 0.005, y - 0.002, y + 0.002, -0.07, 0.0)
        p.cbox(spring, x, 0, -0.035, 0.012, 0.012, 0.006)


@prop("print_paper", ["c7_05", "c7_06", "c7_07"], why="인화지 한 장(12.7×17.8 cm, 흰색). 언리얼에서 번지는 셰이더 재질로 바꿔 끼움. 원점 = 위 가운데(집게에 거는 자리).")
def _(p):
    p.plate(p.mat("P_print_paper", "#f4f4f0", rough=0.6), 0, 0, -0.178, 0.127, 0.178, back_mat=p.mat("P_paper_back", "#e8e4d8"))


@prop("lab_bench", ["c0_01", "c7_02", "c7_08"], fab=None, why="지학실 실험대(검은 상판, 1.8×1.2 m). 끝 장에서 투명 우산을 모서리에 기대 세움.")
def _(p):
    p.box(p.mat("P_lab_top", "#1e2022", rough=0.35), -0.9, 0.9, -0.6, 0.6, 0.76, 0.8)
    body = p.mat("P_lab_body", "#a8a090", rough=0.7)
    p.box(body, -0.85, 0.85, -0.5, 0.5, 0.0, 0.76)
    p.box(p.mat("P_lab_kick", "#3a3a3a"), -0.85, 0.85, -0.5, 0.5, 0.0, 0.08)
    for x in (-0.6, 0.6):
        p.cyl(p.mat("P_gas_valve", "#c8b040", metal=0.4, rough=0.3), x, 0.0, 0.8, 0.86, 0.012, n=6)


@prop("lab_stool", ["c0_01", "c7_01"], fab="quixel wooden stool", why="실험대 둥근 나무 의자.")
def _(p):
    wd = p.mat("P_stool_wood", "#b08a5a", rough=0.6); st = p.mat("P_steel_leg", "#8c8f92", rough=0.4, metal=0.3)
    p.cyl(wd, 0, 0, 0.56, 0.6, 0.15, n=14)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.seg(st, (0.16 * math.cos(a), 0.16 * math.sin(a), 0.0), (0.1 * math.cos(a), 0.1 * math.sin(a), 0.56), 0.011, n=6)
    for k in range(4):
        a0, a1 = math.radians(45 + 90 * k), math.radians(135 + 90 * k)
        p.seg(st, (0.14 * math.cos(a0), 0.14 * math.sin(a0), 0.2), (0.14 * math.cos(a1), 0.14 * math.sin(a1), 0.2), 0.007, n=4)


@prop("school_desk_set", ["c7_01", "c2_12"], fab=None, why="교실 책상+의자(나무 판 + 쇠 다리). 지학실 뒤쪽 책상 두 개.")
def _(p):
    wd = p.mat("P_desk_wood", "#c9a878", rough=0.6); st = p.mat("P_desk_frame", "#6c7a6a", rough=0.5, metal=0.2)
    p.box(wd, -0.325, 0.325, -0.225, 0.225, 0.70, 0.72)
    p.box(st, -0.3, 0.3, -0.2, 0.2, 0.6, 0.62)
    for x in (-0.3, 0.3):
        for y in (-0.19, 0.19): p.bar(st, (x, y, 0.0), (x, y, 0.7), 0.022)
        p.bar(st, (x, -0.19, 0.1), (x, 0.19, 0.1), 0.016)
    with p.at(0, 0.45, 0):
        p.box(wd, -0.2, 0.2, -0.19, 0.19, 0.42, 0.44)
        p.box(wd, -0.2, 0.2, 0.17, 0.19, 0.62, 0.8)
        for x in (-0.18, 0.18):
            for y in (-0.17, 0.17): p.bar(st, (x, y, 0.0), (x, y, 0.42), 0.018)
            p.bar(st, (x, 0.17, 0.42), (x, 0.18, 0.8), 0.016)


@prop("steel_shelf", ["c1_09", "c3_12"], fab="quixel metal shelf", why="방공호 창고 스틸 앵글 선반(1.5×0.45×1.8 m, 4단).")
def _(p):
    st = p.mat("P_shelf_steel", "#8a9488", rough=0.55, metal=0.2)
    for x in (-0.75, 0.75):
        for y in (-0.225, 0.225): p.box(st, x - 0.02, x + 0.02, y - 0.02, y + 0.02, 0, 1.8)
    for z in (0.08, 0.6, 1.12, 1.64):
        p.box(st, -0.75, 0.75, -0.225, 0.225, z, z + 0.012)


@prop("hurricane_lantern", ["c1_09"], fab="quixel lantern", why="방공호 문 옆 못에 걸린 랜턴.")
def _(p):
    tin = p.mat("P_lantern_tin", "#6a1f1a", rough=0.5, metal=0.3)
    p.lathe(tin, [(0.07, 0.0), (0.075, 0.02), (0.07, 0.06), (0.04, 0.075)], n=12)
    p.lathe(p.mat("P_lantern_glass", "#e8e0c8", rough=0.05, alpha=0.35), [(0.04, 0.075), (0.06, 0.13), (0.04, 0.2)], n=12, cap0=False, cap1=False)
    p.lathe(tin, [(0.045, 0.2), (0.05, 0.215), (0.02, 0.25)], n=12)
    for k in range(4):
        a = math.radians(90 * k + 45)
        p.seg(tin, (0.07 * math.cos(a), 0.07 * math.sin(a), 0.07), (0.05 * math.cos(a), 0.05 * math.sin(a), 0.21), 0.003, n=4)
    pts = [(0.075 * math.cos(t), 0, 0.25 + 0.06 * math.sin(t)) for t in np.linspace(0, math.pi, 7)]
    for a, b in zip(pts, pts[1:]): p.seg(p.mat("P_wire", "#888", rough=0.5, metal=0.3), a, b, 0.002, n=4)


@prop("box_shashinbu", ["c1_09"], fab="quixel cardboard box", why="뚜껑에 시오리 글씨 「写真部」 상자(신발 상자 크기).")
def _(p):
    kr = p.mat("P_cardboard", "#b8946a", rough=0.9)
    p.box(kr, -0.165, 0.165, -0.11, 0.11, 0, 0.11)
    t = Image.new("RGB", (330, 220), "#c09c70"); d = ImageDraw.Draw(t)
    d.text((165, 110), "写真部", font=font(80), fill="#1b1b1b", anchor="mm")
    lid = p.mat("P_box_lid", "#ffffff", rough=0.9, tex=grime(t, 0.3, 71))
    p.box(kr, -0.17, 0.17, -0.115, 0.115, 0.095, 0.125, mats={"+z": lid}, fit=("+z",))


@prop("astro_items", ["c1_09"], why="천문부 선반 물건: 별자리 판(돌리는 원판) + 다리 하나 짧은 삼각대 + 천체 사진 액자.")
def _(p):
    im = Image.new("RGB", (512, 512), "#0e1a33"); d = ImageDraw.Draw(im)
    r = np.random.default_rng(81)
    for _ in range(240):
        x, y = r.integers(60, 452, 2); s = r.choice([1, 1, 1, 2, 3]); d.ellipse([x - s, y - s, x + s, y + s], fill="#f4f0d8")
    d.ellipse([20, 20, 492, 492], outline="#d8c070", width=24)
    for k in range(12):
        a = 2 * math.pi * k / 12
        d.text((256 + 232 * math.cos(a), 256 + 232 * math.sin(a)), str(k + 1), font=font(18), fill="#0e1a33", anchor="mm")
    p.box(p.mat("P_card_navy", "#203050", rough=0.8), -0.17, 0.17, -0.17, 0.17, 0, 0.004)
    p.disc(p.mat("P_planisphere", "#ffffff", rough=0.6, tex=im), 0, 0, 0.005, 0.15, n=32)
    # 삼각대(다리 하나 짧음)
    blk = p.mat("P_tripod", "#2a2a2a", rough=0.5, metal=0.3)
    with p.at(0.5, 0.0, 0.0):
        for k, L in enumerate((1.0, 1.0, 0.55)):
            a = math.radians(90 + 120 * k); top = (0, 0, 0.95); foot = (0.28 * math.cos(a), 0.28 * math.sin(a), 0.0)
            q = tuple(t + (f - t) * L for t, f in zip(top, foot)); p.seg(blk, top, q, 0.011, n=6)
        p.cyl(blk, 0, 0, 0.95, 1.02, 0.03, n=8)
    # 천체 사진 액자
    ph = Image.new("RGB", (300, 240), "#05070c"); d = ImageDraw.Draw(ph)
    for _ in range(300):
        x, y = r.integers(0, 300), r.integers(0, 240); d.point((x, y), fill="#e8e8f0")
    ph = Image.blend(ph, Image.fromarray((np.exp(-((np.mgrid[0:240, 0:300][0] - 0.6 * np.mgrid[0:240, 0:300][1] - 30) / 40.0) ** 2)[..., None] * np.array([80, 70, 90])).astype(np.uint8)), 0.5)
    with p.at(-0.5, 0.0, 0.0, pitch=-10):
        p.box(p.mat("P_frame_black", "#1a1a1a", rough=0.5), -0.15, 0.15, 0.0, 0.015, 0, 0.25)
        p.plate(p.mat("P_photo_astro", "#ffffff", rough=0.3, tex=ph), 0, -0.001, 0.02, 0.26, 0.21)


# ===================================================================== 실내 2차(지학실·준비실 암실·방공호) — 방 기준 배치는 ROOMS
def peel_paint(w, h, base="#6f8f7a", under="#b9b2a2", seed=0, amount=0.18):
    """칠 벗겨진 쇠·나무: 바탕색에 군데군데 밑색 얼룩."""
    r = np.random.default_rng(seed)
    n = r.random((max(2, h // 24), max(2, w // 24)))
    n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    m = (n > 1 - amount)[..., None]
    a = np.where(m, np.array(hexc(under)) * 255, np.array(hexc(base)) * 255)
    return grime(Image.fromarray(a.astype(np.uint8)), 0.2, seed)


def school_window(p, open_frac):
    """학교 창 한 칸: 폭 1.8, 창턱 높이 0.8(걸터앉을 만큼 깊이 0.28), 위 2.4. 미닫이 두 장(앞 장이 open_frac 만큼 열림)."""
    fr = p.mat("P_sash_paint", "#ffffff", rough=0.6, metal=0.15, tex=peel_paint(256, 256, seed=11))
    sill = p.mat("P_sill_paint", "#ffffff", rough=0.6, tex=peel_paint(512, 128, "#c9c4b4", "#8a7f6a", seed=12, amount=0.25))
    gl = p.mat("P_window_glass", "#d8e6ec", rough=0.05, alpha=0.15)
    W, z0, z1 = 1.8, 0.8, 2.4
    p.box(sill, -W / 2 - 0.05, W / 2 + 0.05, -0.28, 0.06, z0 - 0.04, z0, fit=("+z",))                  # 창턱(방 쪽으로 깊게)
    p.box(fr, -W / 2, W / 2, -0.02, 0.06, z1, z1 + 0.05); p.box(fr, -W / 2, W / 2, -0.02, 0.06, z0, z0 + 0.04)
    for x in (-W / 2, W / 2 - 0.05): p.box(fr, x, x + 0.05, -0.02, 0.06, z0, z1 + 0.05)
    pw = W / 2 + 0.03
    for k, (y, x0) in enumerate(((0.035, -W / 2), (-0.005, -W / 2 + pw + 0.0))):
        if k == 1: x0 = -W / 2 + pw - pw * open_frac * 0.95 if open_frac else 0.0 - 0.03
        x1 = x0 + pw
        p.box(fr, x0, x1, y - 0.015, y + 0.015, z0 + 0.04, z0 + 0.08); p.box(fr, x0, x1, y - 0.015, y + 0.015, z1 - 0.04, z1)
        p.box(fr, x0, x0 + 0.04, y - 0.015, y + 0.015, z0 + 0.04, z1); p.box(fr, x1 - 0.04, x1, y - 0.015, y + 0.015, z0 + 0.04, z1)
        p.box(fr, x0, x1, y - 0.012, y + 0.012, (z0 + z1) / 2 - 0.015, (z0 + z1) / 2 + 0.015)           # 가운데 살
        p.face(gl, (x0 + 0.04, y, z0 + 0.08), (1, 0, 0), (0, 0, 1), pw - 0.08, z1 - z0 - 0.12)
        p.box(p.mat("P_latch", "#b0b0a8", metal=0.4, rough=0.3), x1 - 0.06, x1 - 0.03, y - 0.03, y - 0.015, 1.45, 1.52)


@prop("school_window_open", ["c0_01", "c2_02", "c2_12", "c7_08"], why="지학실 창(반쯤 열림). 창턱 깊이 0.28 m·높이 0.8 m — 시오리가 걸터앉는 자리, 칠 벗겨짐. 원점 = 창 벽 바닥 가운데, 앞 = 방 안.")
def _(p): school_window(p, 0.5)


@prop("school_window", ["c0_01", "c3_01", "c7_08"], why="같은 창(닫힘). 창마다 섞어 씀.")
def _(p): school_window(p, 0.0)


@prop("blackboard", ["c0_01", "c2_02", "c7_01"], why="지학실 칠판(3.6×1.2 m, 분필받이). 흐린 분필 자국(지층 그림 + 「地層のでき方」).")
def _(p):
    im = Image.new("RGB", (1024, 340), "#2f4a3c"); d = ImageDraw.Draw(im)
    r = np.random.default_rng(13)
    for _ in range(40):                                   # 지운 자국
        x, y = r.integers(0, 1024), r.integers(0, 340); d.ellipse([x - 60, y - 14, x + 60, y + 14], fill="#3a5546")
    d.text((70, 40), "地層のでき方", font=font(38), fill="#c9cfc4")
    for k in range(5):
        y = 120 + k * 34; d.line([(70 + i * 8, y + 6 * math.sin(i / 5 + k)) for i in range(50)], fill="#c9cfc4", width=3)
    d.text((560, 60), "れき → 砂 → 泥", font=font(30), fill="#bfc6bb")
    d.text((900, 300), "日直", font=font(24), fill="#d8ddd2")
    im = im.filter(ImageFilter.GaussianBlur(1.2))
    m = p.mat("P_blackboard", "#ffffff", rough=0.85, tex=im)
    fr = p.mat("P_bb_frame", "#a8a49a", rough=0.5, metal=0.3)
    p.box(fr, -1.85, 1.85, 0.0, 0.03, 0.0, 1.3, mats={"-y": m}, fit=("-y",))
    with p.at(0, 0, 0): p.face(m, (-1.8, -0.001, 0.05), (1, 0, 0), (0, 0, 1), 3.6, 1.2, fit=True)
    p.box(fr, -1.85, 1.85, -0.09, 0.0, 0.0, 0.03)                                           # 분필받이
    for k, c in enumerate(("#f2f2ea", "#f0e070", "#e08080")):
        p.bar(p.mat("P_chalk_%d" % k, c), (0.4 + k * 0.12, -0.05, 0.04), (0.47 + k * 0.12, -0.05, 0.04), 0.01)
    p.box(p.mat("P_eraser", "#3a3a3a"), -0.6, -0.48, -0.08, -0.03, 0.03, 0.065)


@prop("teacher_lectern", ["c2_01", "c7_02"], why="교탁(0.9×0.5×1.0 m). 끝 장 다카노가 열쇠를 놓는 쪽 근처.")
def _(p):
    wd = p.mat("P_lectern", "#9a7650", rough=0.6)
    p.box(wd, -0.45, 0.45, -0.25, 0.25, 0.0, 0.95)
    with p.at(0, 0, 0.95, pitch=6): p.box(p.mat("P_lectern_top", "#b08a5a", rough=0.5), -0.47, 0.47, -0.27, 0.27, 0.0, 0.03)


def rock(p, mat, cx, cy, cz, s, seed):
    r = np.random.default_rng(seed)
    V = []; ang = np.linspace(0, 2 * math.pi, 7)[:-1]
    for zf in (0.0, 0.5, 1.0):
        for a in ang:
            rr = s * (0.5 + 0.35 * r.random()) * (1.0 if zf == 0.5 else 0.75)
            V.append((cx + rr * math.cos(a), cy + rr * math.sin(a), cz + zf * s * (0.7 + 0.3 * r.random())))
    F = []
    for i in range(2):
        for k in range(6):
            a, b = i * 6 + k, i * 6 + (k + 1) % 6
            F += [a, b, b + 6, a, b + 6, a + 6]
    for k in range(1, 5): F += [0, k + 1, k] ; F += [12, 12 + k, 12 + k + 1]
    p.add(mat, V, F, [(0, 0)] * len(V))


ROCK_COLS = ["#8a8780", "#5a5650", "#b8b0a0", "#6e5a48", "#a59a88", "#3f4448", "#c8c0b4", "#7a6e62", "#9aa092", "#5e4a3c", "#d0c8b8", "#4e4e52"]


@prop("specimen_cabinet", ["c0_01", "c7_01"], why="지학실 암석 표본장(나무, 위 유리문 3단에 돌 + 이름표, 아래 막힌 문). 1.2×0.45×1.8 m.")
def _(p):
    wd = p.mat("P_cab_wood", "#7a5a3a", rough=0.6); gl = p.mat("P_glass", "#cfe0e6", rough=0.05, alpha=0.18)
    p.box(wd, -0.6, 0.6, -0.225, 0.225, 0.0, 0.08); p.box(wd, -0.6, 0.6, 0.2, 0.225, 0.08, 1.8)
    p.box(wd, -0.6, -0.57, -0.225, 0.2, 0.08, 1.8); p.box(wd, 0.57, 0.6, -0.225, 0.2, 0.08, 1.8)
    p.box(wd, -0.6, 0.6, -0.225, 0.225, 1.8, 1.84)
    p.box(wd, -0.57, 0.57, -0.225, -0.2, 0.08, 0.8)
    p.box(p.mat("P_cab_line", "#4a3422"), -0.003, 0.003, -0.228, -0.225, 0.1, 0.78)
    for z in (0.8, 1.15, 1.48):
        p.box(wd, -0.57, 0.57, -0.2, 0.2, z, z + 0.02)
    lab = p.mat("P_rock_label", "#f2eee2", rough=0.9)
    for si, z in enumerate((0.82, 1.17, 1.5)):
        for k in range(5):
            x = -0.45 + k * 0.225
            rock(p, p.mat("P_rock_%d" % ((si * 5 + k) % 12), ROCK_COLS[(si * 5 + k) % 12], rough=0.9), x, 0.0, z, 0.06 + 0.02 * ((k + si) % 3), 200 + si * 10 + k)
            p.box(lab, x - 0.04, x + 0.04, -0.12, -0.1, z, z + 0.025)
    for x0 in (-0.57, 0.0):
        p.box(gl, x0, x0 + 0.57, -0.23, -0.225, 0.82, 1.78)
        p.box(wd, x0, x0 + 0.57, -0.235, -0.225, 1.76, 1.78); p.box(wd, x0, x0 + 0.03, -0.235, -0.225, 0.82, 1.78)
        p.box(wd, x0 + 0.54, x0 + 0.57, -0.235, -0.225, 0.82, 1.78)


@prop("rock_specimen_box", ["c0_01", "c2_04"], why="책상 위 암석 표본 상자(나무 칸 12개, 뚜껑 안쪽 이름표 — 지어낸 「朝霧の岩石」).")
def _(p):
    wd = p.mat("P_box_wood", "#b08a5a", rough=0.6)
    p.box(wd, -0.2, 0.2, -0.15, 0.15, 0.0, 0.01)
    for x in np.linspace(-0.2, 0.2, 5): p.box(wd, x - 0.005, x + 0.005, -0.15, 0.15, 0.0, 0.04)
    for y in np.linspace(-0.15, 0.15, 4): p.box(wd, -0.2, 0.2, y - 0.005, y + 0.005, 0.0, 0.04)
    for i in range(4):
        for j in range(3):
            rock(p, p.mat("P_rock_%d" % ((i * 3 + j) % 12), ROCK_COLS[(i * 3 + j) % 12], rough=0.9), -0.15 + i * 0.1, -0.1 + j * 0.1, 0.01, 0.03, 300 + i * 3 + j)
    t = sign(400, 300, "#efe6cc", [("朝霧の岩石", 0.14, "#2a2a2a", 0.2)] + [("%d. %s" % (k + 1, n), 0.07, "#333", 0.36 + k * 0.1, 0.3 + 0.4 * (k % 2)) for k, n in enumerate(["花こう岩", "安山岩", "砂岩", "泥岩", "石灰岩", "チャート"])])
    with p.at(0, 0.16, 0.0, pitch=-12):                                   # 뚜껑을 뒤로 열어 세움(안쪽 이름표가 앞)
        p.plate(p.mat("P_rock_list", "#fff", tex=grime(t, 0.25, 31)), 0, 0, 0.0, 0.4, 0.3, t=0.01, back_mat=wd)


@prop("globe", ["c0_01"], fab="quixel globe", why="지구의(받침 + 반원 고리). 바다·땅은 흐린 두 색(실제 지도 아님).")
def _(p):
    im = Image.new("RGB", (256, 128), "#5e88a8"); d = ImageDraw.Draw(im); r = np.random.default_rng(41)
    for _ in range(14):
        x, y = r.integers(0, 256), r.integers(20, 108); d.ellipse([x - 25, y - 12, x + 25, y + 12], fill="#b8a878")
    m = p.mat("P_globe", "#fff", rough=0.5, tex=im.filter(ImageFilter.GaussianBlur(3)))
    with p.at(0, 0, 0.32, roll=23):
        ang = np.linspace(0, math.pi, 9)
        p.lathe(m, [(0.15 * math.sin(a), -0.15 * math.cos(a)) for a in ang], n=16, cap0=False, cap1=False)
    br = p.mat("P_brass", "#c9a54a", rough=0.3, metal=0.5)
    pts = [(0.165 * math.sin(a) * math.cos(math.radians(23)), 0, 0.32 - 0.165 * math.cos(a)) for a in np.linspace(0.2, math.pi, 8)]
    for a, b in zip(pts, pts[1:]): p.seg(br, a, b, 0.005, n=4)
    p.cyl(p.mat("P_globe_base", "#3a2a1e"), 0, 0, 0.0, 0.03, 0.09, n=12); p.seg(br, (0, 0, 0.03), (0, 0, 0.16), 0.008, n=6)


@prop("wall_clock", ["c0_01", "c2_12"], why="교실 벽시계(4:20, 여는 장면 16:20). 원점 = 벽 붙는 뒷면 가운데.")
def _(p):
    im = Image.new("RGB", (256, 256), "#f4f2ea"); d = ImageDraw.Draw(im)
    for k in range(12):
        a = math.radians(90 - 30 * k); d.text((128 + 96 * math.cos(a), 128 - 96 * math.sin(a)), str(k or 12), font=font(24), fill="#222", anchor="mm")
    for hand, L, wdt in ((4 + 20 / 60, 55, 7), (20 / 5, 90, 4)):
        a = math.radians(90 - 30 * hand); d.line([(128, 128), (128 + L * math.cos(a), 128 - L * math.sin(a))], fill="#111", width=wdt)
    d.ellipse([122, 122, 134, 134], fill="#111")
    with p.at(0, 0, 0, pitch=90):
        p.lathe(p.mat("P_clock_rim", "#e8e6e0", rough=0.4), [(0.16, 0.0), (0.16, 0.05)], n=20, cap1=True, cap_mat=p.mat("P_clock_face", "#fff", tex=grime(im, 0.15, 42)))


@prop("fluorescent_light", ["c0_01", "c2_02", "c7_01"], why="천장 형광등(1.25 m, 관 둘 발광). 원점 = 천장 붙는 윗면 가운데.")
def _(p):
    p.box(p.mat("P_fl_body", "#e8e8e4", rough=0.5, metal=0.1), -0.63, 0.63, -0.09, 0.09, -0.06, 0.0)
    for y in (-0.045, 0.045): p.seg(p.mat("P_fl_tube", "#fffdf4", emit="#fff6e0"), (-0.6, y, -0.08), (0.6, y, -0.08), 0.013, n=8)


@prop("curtain_school", ["c0_01", "c2_02"], fab="quixel curtain", why="교실 창 커튼(묶어 모은 것, 바랜 베이지). 원점 = 커튼레일 높이 가운데.")
def _(p): curtain(p, "#d8ccae", 0.5, 2.3, "P_curtain_beige", gathered=True)


@prop("blackout_curtain", ["c7_04"], why="암실 문 안쪽 암막 커튼(1.2×2.1 m, 주름). 원점 = 레일 높이 가운데.")
def _(p): curtain(p, "#1c1c1e", 1.2, 2.1, "P_curtain_black", gathered=False)


def curtain(p, col, W, H, name, gathered):
    m = p.mat(name, col, rough=0.95, double=True)
    n = 10 if not gathered else 6; V, F, UV = [], [], []
    for i in range(n * 2 + 1):
        x = -W / 2 + W * i / (n * 2); y = (0.05 if i % 2 else -0.05) * (0.5 if gathered else 1.0)
        for z in (0.0, -H):
            xx = x * (1.0 if z == 0 else (1.0 if not gathered else 0.9)); V.append((xx, y, z)); UV.append((i / (n * 2), 0 if z == 0 else 1))
    for i in range(n * 2):
        a = i * 2; F += [a, a + 2, a + 3, a, a + 3, a + 1]
    p.add(m, V, F, UV, smooth=True)
    p.box(p.mat("P_rail", "#9a9a96", metal=0.3, rough=0.4), -W / 2 - 0.05, W / 2 + 0.05, -0.03, 0.03, 0.0, 0.03)
    if gathered: p.box(p.mat(name + "_tie", col), -W / 2, W / 2, -0.07, 0.07, -1.25, -1.2)


@prop("prep_door", ["c2_02", "c7_03", "c7_08"], why="지학실 → 준비실 미닫이 나무 문(0.9×1.9 m, 젖빛 창, 「暗室」 판 거는 고리). 원점 = 문 바닥 가운데, 앞 = 지학실 쪽.")
def _(p):
    wd = p.mat("P_door_wood", "#ffffff", rough=0.6, tex=peel_paint(256, 512, "#9a7a56", "#6a5038", seed=51, amount=0.1))
    fr = p.mat("P_door_frame", "#6a5038", rough=0.6)
    p.box(fr, -0.5, -0.45, -0.05, 0.05, 0, 2.0); p.box(fr, 0.45, 0.5, -0.05, 0.05, 0, 2.0); p.box(fr, -0.5, 0.5, -0.05, 0.05, 1.95, 2.05)
    p.box(wd, -0.45, 0.45, -0.02, 0.02, 0.0, 1.95)
    p.box(p.mat("P_frosted", "#e6eae8", rough=0.3, alpha=0.6), -0.3, 0.3, -0.025, 0.025, 1.2, 1.7)
    p.box(p.mat("P_door_pull", "#3a3a3a", metal=0.3), 0.32, 0.4, -0.03, -0.02, 0.9, 1.0)
    p.cbox(p.mat("P_hook", "#777", metal=0.3, rough=0.4), 0, -0.03, 1.78, 0.01, 0.02, 0.02)


@prop("darkroom_shelf", ["c2_04", "c7_04"], why="준비실 벽 선반(1.2 m, 2단): 인화지 상자(지어낸 「印画紙」)·눈금 실린더·깔때기·라벨 묶음. 원점 = 벽 붙는 뒷면 바닥 가운데(선반 아래가 1.2 m).")
def _(p):
    st = p.mat("P_shelf_board", "#c8c0ac", rough=0.7)
    for z in (1.2, 1.6): p.box(st, -0.6, 0.6, -0.3, 0.0, z, z + 0.02)
    for x in (-0.58, 0.58): p.box(p.mat("P_bracket", "#2f2f2f", metal=0.3, rough=0.5), x - 0.01, x + 0.01, -0.28, 0.0, 1.08, 1.6)
    t = sign(256, 160, "#e8c020", [("印画紙", 0.3, "#1a1a1a", 0.35), ("RC 2L 100枚", 0.14, "#1a1a1a", 0.72)])
    for k, x in enumerate((-0.45, -0.18)):
        p.box(p.mat("P_paper_box_side", "#1a1a1a"), x, x + 0.25, -0.25, -0.05, 1.22, 1.3 + 0.03 * k, mats={"-y": p.mat("P_paper_box", "#fff", tex=grime(t, 0.15, 52 + k))}, fit=("-y",))
    gl = p.mat("P_cyl_glass", "#e0ecef", rough=0.05, alpha=0.35)
    for k, x in enumerate((0.15, 0.3)):
        with p.at(x, -0.15, 1.22): p.lathe(gl, [(0.03, 0.0), (0.025, 0.005), (0.025, 0.22 - 0.06 * k)], n=10, cap1=False)
    with p.at(0.45, -0.15, 1.22): p.lathe(p.mat("P_funnel", "#e8e4d8", rough=0.5), [(0.008, 0.0), (0.008, 0.06), (0.06, 0.12)], n=10, cap0=False, cap1=False)
    for k, x in enumerate((-0.4, -0.2, 0.0, 0.2)):
        with p.at(x, -0.15, 1.62): bottle(p, sign(256, 200, "#fbfaf4", [(("現像液", "停止液", "定着液", "水洗促進剤")[k], 0.24, "#1a1a1a", 0.38), ("写真部 2036", 0.12, "#444", 0.75)], border="#333"), 70 + k)


@prop("bunker_iron_door", ["c1_09", "c3_12", "c6_08"], why="방공호(학교 창고) 석축 철문(0.9×1.8 m, 녹·칠 벗겨짐, 걸쇠 + 랜턴 거는 못). 원점 = 문 바닥 가운데, 앞 = 바깥(골목).")
def _(p):
    rust = p.mat("P_iron_door", "#ffffff", rough=0.7, metal=0.2, tex=peel_paint(256, 512, "#4c5a52", "#7a4a2a", seed=61, amount=0.3))
    fr = p.mat("P_iron_frame", "#3a3a36", rough=0.6, metal=0.3)
    p.box(fr, -0.52, -0.45, -0.06, 0.06, 0, 1.92); p.box(fr, 0.45, 0.52, -0.06, 0.06, 0, 1.92); p.box(fr, -0.52, 0.52, -0.06, 0.06, 1.85, 1.92)
    p.box(rust, -0.45, 0.45, -0.025, 0.025, 0.02, 1.85, fit=("-y", "+y"))
    for z in (0.3, 0.95, 1.6): p.box(fr, -0.45, 0.45, -0.035, -0.025, z, z + 0.05)
    p.box(fr, 0.3, 0.5, -0.05, -0.035, 1.0, 1.04); p.cbox(fr, 0.48, -0.06, 0.96, 0.03, 0.03, 0.12)            # 걸쇠
    for z in (0.25, 1.55): p.cyl(fr, -0.45, -0.03, z, z + 0.12, 0.018, n=8)                                 # 경첩
    p.seg(p.mat("P_nail", "#555", metal=0.4), (0.62, -0.06, 1.55), (0.62, -0.12, 1.57), 0.004, n=4)        # 문 옆 못(랜턴)


@prop("cardboard_stack", ["c1_09", "c3_12"], fab="quixel cardboard box", why="방공호 짐 상자 셋 쌓음(마커 「天文部」「写真部 旧」「備品」).")
def _(p):
    for k, (x, y, z, w, d_, h, yaw, txt) in enumerate([(0, 0, 0, 0.5, 0.4, 0.35, 0, "天文部"), (0.05, 0.02, 0.35, 0.45, 0.35, 0.3, 6, "写真部 旧"),
                                                         (0.6, 0.0, 0, 0.4, 0.35, 0.4, -4, "備品")]):
        t = Image.new("RGB", (256, 192), "#b8946a"); dd = ImageDraw.Draw(t); dd.text((128, 96), txt, font=font(46 if len(txt) < 4 else 36), fill="#1a1a1a", anchor="mm")
        with p.at(x, y, z, yaw=yaw):
            p.box(p.mat("P_cardboard", "#b8946a", rough=0.9), -w / 2, w / 2, -d_ / 2, d_ / 2, 0, h, mats={"-y": p.mat("P_cb_%d" % k, "#fff", rough=0.9, tex=grime(t, 0.3, 80 + k))}, fit=("-y",))
            p.box(p.mat("P_cb_tape", "#c8b080", rough=0.4), -0.03, 0.03, -d_ / 2 - 0.001, d_ / 2 + 0.001, h - 0.001, h + 0.001)


@prop("wooden_crate", ["c1_09", "c3_12"], fab="quixel wooden crate", why="방공호 나무 궤짝(0.6×0.4×0.35 m).")
def _(p):
    wd = p.mat("P_crate", "#8a7050", rough=0.85)
    for z in (0.0, 0.12, 0.24): p.box(wd, -0.3, 0.3, -0.2, 0.2, z + 0.01, z + 0.11, skip=())
    for x in (-0.3, 0.27): p.box(wd, x, x + 0.03, -0.21, 0.21, 0.0, 0.35)


@prop("school_chair", ["c0_02", "c2_12", "c7_01"], fab=None, why="교실 의자 하나(여는 장면에서 플레이어가 밀고 일어남 — 움직일 수 있게 따로).")
def _(p):
    wd = p.mat("P_desk_wood", "#c9a878", rough=0.6); st = p.mat("P_desk_frame", "#6c7a6a", rough=0.5, metal=0.2)
    p.box(wd, -0.2, 0.2, -0.19, 0.19, 0.42, 0.44); p.box(wd, -0.2, 0.2, 0.17, 0.19, 0.62, 0.8)
    for x in (-0.18, 0.18):
        for y in (-0.17, 0.17): p.bar(st, (x, y, 0.0), (x, y, 0.42), 0.018)
        p.bar(st, (x, 0.17, 0.42), (x, 0.18, 0.8), 0.016)


# ===================================================================== 손에 드는 것
@prop("camera_old", ["c0_02", "c2_03", "c3_14"], fab=None, why="시오리의 낡은 필름 카메라(상표 없는 레인지파인더 꼴). 손·책상용.")
def _(p):
    camera(p)
    p.seg(p.mat("P_strap_cam", "#3a2a1e", rough=0.8), (-0.07, 0, 0.06), (0.07, 0, 0.06), 0.003, n=4)


def loft(p, mat, A, B, z0, z1, caps=(True, True), cap_mats=(None, None), tile=0.05):
    """볼록 다각형 A(z0) → B(z1) 로 이은 몸통(점 수 같음, 반시계). 옆면 UV = (둘레, 높이)/tile, 뚜껑은 평면 투영."""
    A = np.asarray(A, float); B = np.asarray(B, float); n = len(A)
    per = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[A, A[:1]], axis=0), axis=1))]
    for i in range(n):
        j = (i + 1) % n
        V = [(*A[i], z0), (*A[j], z0), (*B[j], z1), (*B[i], z1)]
        UV = [(per[i] / tile, 1), (per[i + 1] / tile, 1), (per[i + 1] / tile, 1 - (z1 - z0) / tile), (per[i] / tile, 1 - (z1 - z0) / tile)]
        p.add(mat, V, [0, 1, 2, 0, 2, 3], UV)
    for on, P_, z, up, cm in ((caps[0], A, z0, False, cap_mats[0]), (caps[1], B, z1, True, cap_mats[1])):
        if not on: continue
        V = [(*q, z) for q in P_]; UV = [(q[0] / tile, q[1] / tile) for q in P_]
        F = []
        for k in range(1, n - 1): F += ([0, k, k + 1] if up else [0, k + 1, k])
        p.add(cm or mat, V, F, UV)


def stadium(hw, r, seg=8):
    """가로 ±hw, 앞뒤 ±r 인 둥근 끝 몸통 단면(반시계)."""
    pts = [(hw + r * math.cos(a), r * math.sin(a)) for a in np.linspace(-math.pi / 2, math.pi / 2, seg + 1)]
    pts += [(-hw + r * math.cos(a), r * math.sin(a)) for a in np.linspace(math.pi / 2, 3 * math.pi / 2, seg + 1)]
    return pts


@prop("club_camera", ["c1_09"], why="옛 사진부 필름 카메라(상표 없는 1980년대식 수동 一眼レフ: 펜타프리즘 혹, 50 mm 렌즈, 감기 레버·셔터 다이얼·되감기 크랭크, "
      "목끈에 「写真部 備品 3」 꼬리표). 1장 방공호 상자에서 나옴. 원점 = 바닥 가운데, 렌즈 = 로컬 -y(언리얼 +Y). 1인칭: 찍는 사람 기준 오른손 = 로컬 -x 끝(셔터·레버 쪽), "
      "왼손은 렌즈 밑을 받침. 손 소켓 자리는 note 참고.", note="1인칭 손 소켓(로컬 m): 오른손 그립 (-0.058, 0.0, 0.035), 왼손 렌즈 받침 (0.0, -0.06, 0.02), 눈(접안) (0.0, 0.03, 0.082)")
def _(p):
    lt = Image.new("RGB", (128, 128), "#1b1b1b"); px = lt.load(); rr_ = np.random.default_rng(33)
    for _i in range(2200):
        x, y = rr_.integers(0, 128, 2); v = int(rr_.integers(14, 42)); px[int(x), int(y)] = (v, v, v)
    leather = p.mat("P_cam_leather", "#ffffff", rough=0.85, tex=grime(lt, 0.15, 34))
    chrome = p.mat("P_cam_chrome", "#c3c5c7", rough=0.28, metal=0.5); blk = p.mat("P_cam_black", "#151515", rough=0.45, metal=0.2)
    glass = p.mat("P_lens_glass", "#1c2a38", rough=0.04, metal=0.3)
    # 몸통: 양 끝이 둥근(stadium) 단면 — 아래 검은 판 / 가죽 띠 / 위 크롬 덮개
    loft(p, blk, stadium(0.051, 0.0195), stadium(0.051, 0.0195), 0.0, 0.006)
    loft(p, leather, stadium(0.051, 0.019), stadium(0.051, 0.019), 0.006, 0.062, caps=(False, False), tile=0.06)
    loft(p, chrome, stadium(0.051, 0.0195), stadium(0.051, 0.0195), 0.062, 0.074)
    # 펜타프리즘: 앞이 많이 눕고 뒤는 거의 선 사다리꼴 몸통 + 위 납작 판
    pb = [(-0.023, -0.018), (0.023, -0.018), (0.023, 0.016), (-0.023, 0.016)]
    pt = [(-0.0125, -0.005), (0.0125, -0.005), (0.0125, 0.013), (-0.0125, 0.013)]
    loft(p, chrome, pb, pt, 0.074, 0.095)
    loft(p, blk, [(-0.0125, -0.005), (0.0125, -0.005), (0.0125, 0.013), (-0.0125, 0.013)], [(-0.012, -0.004), (0.012, -0.004), (0.012, 0.012), (-0.012, 0.012)], 0.095, 0.0965)
    p.box(chrome, -0.009, 0.009, -0.002, 0.01, 0.0965, 0.0985)                             # 핫슈
    p.box(blk, -0.007, 0.007, -0.001, 0.009, 0.0985, 0.0995)
    p.box(blk, -0.011, 0.011, 0.014, 0.023, 0.071, 0.088)                                  # 접안부(뒤로 튀어나옴)
    p.box(p.mat("P_vf_glass", "#2a3440", rough=0.05), -0.007, 0.007, 0.023, 0.0235, 0.074, 0.085)
    # 렌즈(50 mm): 마운트 크롬 고리 → 초점 고무 링 → 조리개 링 → 앞 유리
    with p.at(0.0, -0.019, 0.036, pitch=90):
        p.lathe(chrome, [(0.024, 0.0), (0.024, 0.005)], n=20, cap0=False, cap1=False)
        p.lathe(blk, [(0.026, 0.005), (0.026, 0.014)], n=20, cap0=False, cap1=False)
        p.lathe(p.mat("P_focus_ring", "#222", rough=0.9), [(0.028, 0.014), (0.028, 0.03)], n=24, cap0=True, cap1=False)
        p.lathe(blk, [(0.027, 0.03), (0.027, 0.043), (0.0235, 0.044), (0.021, 0.04)], n=20, cap0=False, cap1=True, cap_mat=glass)   # 앞 유리는 안으로 들어감
        p.lathe(chrome, [(0.0272, 0.04), (0.0272, 0.0425)], n=20, cap0=False, cap1=False)
        p.lathe(chrome, [(0.0272, 0.012), (0.0272, 0.013)], n=20, cap0=False, cap1=False)
    # 위 조작부: 찍는 사람 오른쪽 = -x (셔터 다이얼·버튼·감기 레버), 왼쪽 = +x (되감기 크랭크)
    p.cyl(chrome, -0.045, 0.002, 0.074, 0.081, 0.011, n=14)                               # 셔터 속도 다이얼
    p.cyl(blk, -0.045, 0.002, 0.081, 0.0815, 0.009, n=14)
    p.cyl(chrome, -0.03, -0.006, 0.074, 0.082, 0.0045, n=10)                              # 셔터 버튼
    p.cyl(chrome, -0.058, 0.006, 0.074, 0.078, 0.004, n=8)
    p.box(chrome, -0.064, -0.03, 0.006, 0.012, 0.0785, 0.081)                              # 감기 레버(접힘)
    p.box(blk, -0.034, -0.026, 0.004, 0.014, 0.0785, 0.0825)
    p.cyl(chrome, 0.048, 0.0, 0.074, 0.084, 0.009, n=14)                                   # 되감기 노브
    p.box(chrome, 0.044, 0.06, -0.002, 0.002, 0.084, 0.086)                                # 크랭크
    p.box(chrome, -0.047, -0.039, -0.0215, -0.019, 0.04, 0.054)                           # 셀프타이머 레버(앞)
    p.box(p.mat("P_cam_window", "#3a4048", rough=0.1), 0.012, 0.018, -0.0205, -0.019, 0.066, 0.07)  # 노출계 창(장식)
    # 끈 고리 + 목끈: 양 고리에서 뒤(찍는 사람 쪽)로 휘어 나가는 두 끝(목에 걸린 나머지는 화면 밖) + 꼬리표
    strap = p.mat("P_strap_cam", "#2e2a26", rough=0.85)
    for sx in (-1, 1):
        p.seg(chrome, (sx * 0.068, 0.0, 0.061), (sx * 0.0725, 0.0, 0.061), 0.003, n=6)
        ctrl = np.array([(sx * 0.0725, 0.0, 0.061), (sx * 0.082, 0.004, 0.05), (sx * 0.082, 0.03, 0.02), (sx * 0.07, 0.07, 0.0)])
        prev = None
        for u in np.linspace(0, 1, 10):                                                    # 3차 베지어로 부드럽게
            q = ((1 - u) ** 3) * ctrl[0] + 3 * ((1 - u) ** 2) * u * ctrl[1] + 3 * (1 - u) * u * u * ctrl[2] + u ** 3 * ctrl[3]
            if prev is not None: p.seg(strap, prev, q, 0.0035, n=5, caps=False)
            prev = q
    tag = sign(128, 96, "#f2eee2", [("写真部 備品", 0.24, "#1a1a1a", 0.35), ("No.3", 0.3, "#1a1a1a", 0.72)], border="#333")
    with p.at(0.0748, 0.004, 0.0, yaw=90):                                                # 오른쪽(+x) 고리에 매달려 몸통 옆에 붙은 꼬리표
        p.plate(p.mat("P_cam_tag", "#fff", rough=0.7, tex=grime(tag, 0.3, 35)), 0.0, 0.0, 0.026, 0.028, 0.021, t=0.001,
                back_mat=p.mat("P_tag_back", "#e8e2d2", rough=0.8))
    p.seg(p.mat("P_tag_string", "#c8b898", rough=0.9), (0.0725, 0.0, 0.0595), (0.0745, 0.004, 0.047), 0.0008, n=3)


@prop("film_new", ["c1_09"], why="포장 안 뜯은 35 mm 필름 한 통(종이 상자 3.6×3.4×6.2 cm, 지어낸 「KIRIBA 400 · 135-36」, 위 접힘 뚜껑 봉인 그대로).")
def _(p):
    def face_img(w, h, side):
        im = Image.new("RGB", (w, h), "#2f6fb0"); d = ImageDraw.Draw(im)
        d.rectangle([0, int(h * 0.62), w, int(h * 0.8)], fill="#f2c230")
        if side == "front":
            d.text((w / 2, h * 0.2), "KIRIBA", font=font(int(w * 0.2)), fill="#ffffff", anchor="mm")
            d.text((w / 2, h * 0.42), "400", font=font(int(w * 0.34)), fill="#ffffff", anchor="mm")
            d.text((w / 2, h * 0.71), "135-36", font=font(int(w * 0.15)), fill="#1a1a1a", anchor="mm")
            d.text((w / 2, h * 0.9), "COLOR NEGATIVE", font=font(int(w * 0.09)), fill="#ffffff", anchor="mm")
        else:
            d.text((w / 2, h * 0.3), "ISO 400", font=font(int(w * 0.16)), fill="#ffffff", anchor="mm")
            d.text((w / 2, h * 0.71), "36枚撮", font=font(int(w * 0.15)), fill="#1a1a1a", anchor="mm")
            d.text((w / 2, h * 0.9), "DX  135", font=font(int(w * 0.11)), fill="#ffffff", anchor="mm")
        return grime(im, 0.12, 36 if side == "front" else 37)
    fr = p.mat("P_film_box_front", "#fff", rough=0.6, tex=face_img(180, 310, "front"))
    sd = p.mat("P_film_box_side", "#fff", rough=0.6, tex=face_img(170, 310, "side"))
    pl = p.mat("P_film_box", "#2f6fb0", rough=0.6)
    p.box(pl, -0.018, 0.018, -0.017, 0.017, 0.0, 0.062, mats={"-y": fr, "+y": fr, "-x": sd, "+x": sd}, fit=("-y", "+y", "-x", "+x"))
    p.box(p.mat("P_film_seal", "#e8e4d8", rough=0.5), -0.006, 0.006, -0.0172, 0.0172, 0.055, 0.0625)   # 봉인 띠(안 뜯음)


@prop("film_canister", ["c1_09", "c3_09", "c7_01"], why="필름 통(35 mm, 지어낸 라벨 「FILM 36」).")
def _(p):
    t = Image.new("RGB", (256, 128), "#e8b030"); d = ImageDraw.Draw(t)
    d.rectangle([0, 40, 256, 88], fill="#1a1a1a"); d.text((128, 64), "FILM  400  36", font=font(26), fill="#e8b030", anchor="mm")
    m = p.mat("P_film_label", "#ffffff", rough=0.4, tex=t)
    p.lathe(m, [(0.0125, 0.0), (0.0125, 0.048)], n=14, cap0=False, cap1=False)
    p.cyl(p.mat("P_film_cap", "#2a2a2a", metal=0.4, rough=0.3), 0, 0, -0.002, 0.0, 0.0125, n=14)
    p.cyl(p.mat("P_film_cap", "#2a2a2a", metal=0.4, rough=0.3), 0, 0, 0.048, 0.05, 0.0125, n=14)
    p.cyl(p.mat("P_film_cap", "#2a2a2a", metal=0.4, rough=0.3), 0, 0, 0.05, 0.058, 0.004, n=8)
    p.box(p.mat("P_film_leader", "#3a2a1a", rough=0.3), 0.0115, 0.0125, -0.012, 0.012, 0.008, 0.04)


@prop("notebook_shiori", ["c1_09", "c6_10", "c7_01", "c7_03"], why="시오리 노트(A5, 귀퉁이 닳음, 바랜 하늘색). 덮인 상태.")
def _(p):
    cov = Image.new("RGB", (256, 360), "#8fb0c4"); cov = grime(cov, 0.45, 91, tint=(220, 210, 180))
    d = ImageDraw.Draw(cov); d.rectangle([40, 60, 216, 110], fill="#f0ece0")
    m = p.mat("P_note_cover", "#ffffff", rough=0.8, tex=cov)
    p.box(p.mat("P_note_edge", "#ece6d6", rough=0.9), -0.074, 0.074, -0.105, 0.105, 0, 0.008, mats={"+z": m}, fit=("+z",))


@prop("logbook_club", ["c2_03", "c2_04", "c2_12", "c5_01"], why="사진부 일지(B5, 초록 표지 「写真部 日誌」).")
def _(p):
    cov = sign(256, 364, "#3f6a4a", [("写真部", 0.07, "#1a1a1a", 0.18), ("日誌", 0.1, "#1a1a1a", 0.3)])
    d = ImageDraw.Draw(cov); d.rectangle([60, 40, 196, 140], outline="#e8e2d0", width=3)
    m = p.mat("P_log_cover", "#ffffff", rough=0.8, tex=grime(cov, 0.25, 92))
    p.box(p.mat("P_note_edge", "#ece6d6", rough=0.9), -0.091, 0.091, -0.128, 0.128, 0, 0.007, mats={"+z": m}, fit=("+z",))


@prop("key_yellow_tag", ["c1_08", "c1_09", "c7_02"], why="노란 꼬리표 열쇠 「防空壕倉庫(写真・天文)」.")
def _(p):
    st = p.mat("P_key_brass", "#bfa35a", rough=0.35, metal=0.5)
    p.cyl(st, 0, 0, 0, 0.003, 0.012, n=10)
    p.box(st, 0.01, 0.055, -0.003, 0.003, 0.0, 0.003)
    for x in (0.035, 0.045): p.box(st, x, x + 0.005, -0.006, -0.003, 0, 0.003)
    t = sign(256, 128, "#f2d23a", [("防空壕倉庫", 0.3, "#1a1a1a", 0.35), ("(写真・天文)", 0.22, "#1a1a1a", 0.72)])
    m = p.mat("P_key_tag", "#ffffff", rough=0.6, tex=grime(t, 0.2, 93))
    with p.at(-0.06, 0, 0):
        p.box(p.mat("P_tag_edge", "#e0c030"), -0.035, 0.035, -0.0175, 0.0175, 0, 0.002, mats={"+z": m}, fit=("+z",))
    p.seg(p.mat("P_ring", "#999", metal=0.4, rough=0.3), (-0.012, 0, 0.0015), (-0.025, 0, 0.0015), 0.0012, n=4)


@prop("promise_cards", ["c1_09", "c4_05"], why="약속 카드 셋(명함 크기, 부채꼴). 글은 화면 글로.")
def _(p):
    for k in range(3):
        im = lined_paper(182, 110, "#f6f1e2", "#c0b8a8", step=0.2, margin=0.25, scribble=0.7, seed=100 + k)
        m = p.mat("P_card_%d" % k, "#ffffff", rough=0.9, tex=im)
        with p.at(k * 0.012, k * 0.006, k * 0.0006, yaw=-12 + 12 * k):
            p.box(p.mat("P_card_edge", "#efe8d6"), -0.0455, 0.0455, -0.0275, 0.0275, 0, 0.0005, mats={"+z": m}, fit=("+z",))


# ===================================================================== 동네 길 소품 묶음(전봇대·전선·커브미러·소화전·쓰레기 집하장·자전거·멈춤 표지)
# 일본 특유라 직접 만듦(AGENTS.md). 자리는 street_placements() 가 길(lane)을 따라 자동으로 정함 → 배치표 scene "street".
def stripes_tex(w=128, h=256, a="#e8c020", b="#1a1a1a", step=32):
    im = Image.new("RGB", (w, h), a); d = ImageDraw.Draw(im)
    for k in range(-h, w + h, step * 2): d.polygon([(k, h), (k + step, h), (k + step + h, 0), (k + h, 0)], fill=b)
    return grime(im, 0.2, 5)


HV_X = (-0.2, 0.5, 1.2)      # 고압선 세 가닥 자리(로컬 x, +x = 길 가운데 쪽)


def denchu(p, kind):
    con = p.mat("P_pole_concrete", "#a9a79f", rough=0.85)
    p.lathe(con, [(0.19, 0.0), (0.12, 10.0)], n=12)
    p.lathe(p.mat("P_pole_guard", "#fff", rough=0.6, tex=stripes_tex()), [(0.2, 0.15), (0.195, 1.8)], n=12, cap0=False, cap1=False)
    t = sign(128, 256, "#f2f0e8", [("あさぎり", 0.13, "#1a1a1a", 0.2, 0.5, False), ("幹", 0.2, "#1a1a1a", 0.45), ("12", 0.2, "#1a1a1a", 0.72)], border="#333")
    p.box(p.mat("P_pole_plate", "#fff", rough=0.5, tex=t), -0.07, 0.07, -0.205, -0.19, 1.95, 2.25, fit=("-y",))
    st = p.mat("P_pole_steel", "#7d8186", rough=0.5, metal=0.3)
    for k, z in enumerate(np.arange(2.6, 8.6, 0.45)):                                   # 발판 볼트
        r = 0.19 - 0.07 * z / 10; a = math.pi / 2 if k % 2 else -math.pi / 2
        p.seg(st, (r * math.cos(a) * 0.9, r * math.sin(a) * 0.9, z), ((r + 0.18) * math.cos(a), (r + 0.18) * math.sin(a), z), 0.012, n=4)
    # 腕金은 길 쪽(+x)으로만 내민 片腕金(좁은 골목 실제 방식 — 집 쪽으로 안 나감)
    p.box(st, -0.35, 1.35, -0.05, 0.05, 9.3, 9.4)
    p.bar(st, (0.95, 0, 9.3), (0, 0, 8.85), 0.04); p.bar(st, (-0.25, 0, 9.3), (0, 0, 9.05), 0.035)
    ins = p.mat("P_insulator", "#e8e6dc", rough=0.3)
    for x in HV_X:
        with p.at(x, 0, 9.4): p.lathe(ins, [(0.03, 0.0), (0.05, 0.04), (0.035, 0.08), (0.045, 0.11), (0.02, 0.14)], n=8)
    # 높이는 NTT東日本 「電柱の見分け方」: 전력 7 m 이상, CATV 6 m 안팎, 전화·광 5 m 안팎
    blk = p.mat("P_pole_black", "#26282a", rough=0.6)
    p.box(st, -0.05, 0.05, -0.42, 0.42, 7.55, 7.63)                                       # 저압선(低圧) 랙: 腕金 아래, 줄 방향(로컬 y)으로
    for y in (-0.3, 0.3):
        with p.at(0.16, y, 7.63): p.lathe(ins, [(0.025, 0.0), (0.035, 0.03), (0.02, 0.07)], n=6)
    p.box(st, 0.1, 0.3, -0.04, 0.04, 5.95, 6.05)                                          # CATV 걸이(6 m)
    p.box(st, 0.1, 0.3, -0.04, 0.04, 4.95, 5.05)                                          # 통신(전화·광) 걸이(5 m)
    p.box(blk, -0.02, 0.02, -0.21, -0.17, 4.6, 5.0)                                       # 통신 케이블 내림 덮개 조각
    t2 = sign(128, 200, "#f4f4f0", [("あさぎり", 0.15, "#1a1a1a", 0.22, 0.5, False), ("通信", 0.22, "#1a1a1a", 0.52), ("7", 0.2, "#1a1a1a", 0.8)], border="#333")
    p.box(p.mat("P_pole_plate2", "#fff", rough=0.5, tex=t2), -0.06, 0.06, -0.2, -0.186, 2.3, 2.5, fit=("-y",))  # 위 = 통신사 札, 아래 = 소유자(관동식)
    if kind == "trans":
        gray = p.mat("P_transformer", "#8f9598", rough=0.5, metal=0.3)
        p.box(st, -0.05, 0.05, 0.12, 0.75, 7.95, 8.03)                                    # 변압기는 고압 腕金 와 저압선 사이(8 m)
        for x in (-0.25, 0.25):
            with p.at(x, 0.48, 8.03): p.lathe(gray, [(0.2, 0.0), (0.2, 0.7), (0.15, 0.77)], n=12)
            p.seg(p.mat("P_wire_hv", "#2a2a2a", rough=0.6), (x, 0.48, 8.8), (HV_X[0] if x < 0 else HV_X[1], 0.0, 9.4), 0.008, n=4)   # 고압 → 변압기 리드선
            p.seg(p.mat("P_wire_lv", "#1c1c1c", rough=0.7), (x, 0.3, 8.1), (0.16, 0.3 * np.sign(x), 7.66), 0.01, n=4)  # 변압기 → 저압선
    if kind == "lamp":
        p.seg(st, (0.12, 0, 5.2), (1.0, 0, 5.55), 0.025, n=6)
        p.box(p.mat("P_lamp_head", "#d8d8d4", rough=0.4), 0.9, 1.3, -0.08, 0.08, 5.45, 5.58)
        p.box(p.mat("P_lamp_led", "#fff8e8", emit="#fff0d0"), 0.93, 1.27, -0.06, 0.06, 5.44, 5.45)


@prop("denchu", ["street"], why="콘크리트 전봇대(10 m, 腕金·애자·발판 볼트·노랑검정 보호대·지어낸 번호판). 腕金은 로컬 x(길과 직각).")
def _(p): denchu(p, "plain")


@prop("denchu_trans", ["street"], why="전봇대 + 주상 변압기 둘.")
def _(p): denchu(p, "trans")


@prop("denchu_lamp", ["street"], why="전봇대 + 가로등 팔(로컬 +x 쪽으로 1 m, 아래 발광).")
def _(p): denchu(p, "lamp")


def guy(p, D):
    """支線: 전봇대 9.0 m(전력 쪽 支線 = 약 10 m 높이 기준)에서 로컬 -y 로 D m 떨어진 땅에. 玉碍子 2.5 m 이상, 아래 2 m 는 노란 支線ガード."""
    st = p.mat("P_guy_steel", "#5d6166", rough=0.5, metal=0.4)
    A = np.array([0, -0.15, 9.0]); G = np.array([0, -D, 0.0]); u = (A - G) / np.linalg.norm(A - G)
    p.lathe(st, [(0.2, 8.9), (0.2, 9.1)], n=12, cap0=True, cap1=True)                    # 支線バンド
    gi = G + u * (3.2 / u[2])                                                              # 玉碍子 높이 3.2 m
    p.seg(st, A, gi + u * 0.09, 0.008, n=4, caps=False); p.seg(st, gi - u * 0.09, G - u * 0.1, 0.008, n=4, caps=False)
    with p.at(*gi): p.lathe(p.mat("P_guy_insulator", "#d9d5c8", rough=0.3), [(0.0, -0.09), (0.07, -0.05), (0.075, 0.0), (0.07, 0.05), (0.0, 0.09)], n=8)
    p.seg(p.mat("P_guy_guard", "#f0c419", rough=0.55), G + u * 0.05, G + u * (2.0 / u[2]), 0.045, n=8)   # 支線ガード(노랑)
    p.seg(p.mat("P_guy_guard_b", "#1e1e1e", rough=0.6), G + u * (1.75 / u[2]), G + u * (1.9 / u[2]), 0.047, n=8)
    p.seg(st, G - u * 0.6, G + u * 0.12, 0.016, n=6)                                       # 支線棒(땅속까지)
    p.box(p.mat("P_guy_base", "#8d8a82", rough=0.9), -0.15, 0.15, -D - 0.15, -D + 0.15, -0.3, 0.02)


@prop("pole_guy", ["street"], why="支線(전봇대 9 m → 땅 4 m 앞, 玉碍子·노란 支線ガード). 원점 = 전봇대 밑, 로컬 -y = 줄이 당기는 반대쪽. 끝·꺾인 전봇대에만.")
def _(p): guy(p, 4.0)


@prop("pole_guy_short", ["street"], why="좁은 골목용 짧은 支線(땅 2.6 m 앞). 원점 = 전봇대 밑.")
def _(p): guy(p, 2.6)


@prop("pole_strut", ["street"], why="支柱(支線 땅이 없을 때 줄 쪽에서 미는 콘크리트 기둥, 7 m 에 맞댐). 원점 = 전봇대 밑, 로컬 -y = 기둥 발.")
def _(p):
    con = p.mat("P_pole_concrete", "#a9a79f", rough=0.85)
    F = np.array([0, -2.0, -0.4]); A = np.array([0, -0.2, 7.0])
    p.seg(con, F, A, 0.11, n=10)
    p.lathe(p.mat("P_guy_steel", "#5d6166", rough=0.5, metal=0.4), [(0.2, 6.9), (0.2, 7.1)], n=12, cap0=True, cap1=True)
    u = (A - F) / np.linalg.norm(A - F)
    p.seg(p.mat("P_guy_guard", "#f0c419", rough=0.55), F + u * (0.4 / u[2]), F + u * (2.0 / u[2]), 0.125, n=10)


@prop("pole_switch", ["street"], why="柱上開閉器(회색 상자 + 조작 손잡이 줄, 8.2 m). 원점 = 전봇대 밑, 로컬 -y(줄 방향 옆)에 붙음. 줄기 길 몇 개 전봇대에만.")
def _(p):
    with p.at(yaw=90): _switch(p)                                                         # 줄 방향(로컬 -y) 옆에 붙임 — 집 쪽으로 안 나감


def _switch(p):
    g = p.mat("P_switch_gray", "#9ea3a6", rough=0.45, metal=0.3); st = p.mat("P_pole_steel", "#7d8186", rough=0.5, metal=0.3)
    p.box(st, -0.3, -0.12, -0.05, 0.05, 8.45, 8.52)
    p.box(st, -0.3, -0.12, -0.05, 0.05, 8.05, 8.12)
    p.box(g, -0.62, -0.3, -0.24, 0.24, 7.95, 8.5)
    ins = p.mat("P_insulator", "#e8e6dc", rough=0.3)
    for y in (-0.15, 0.0, 0.15):
        with p.at(-0.46, y, 8.5): p.lathe(ins, [(0.03, 0.0), (0.04, 0.05), (0.02, 0.12)], n=6)
    p.box(p.mat("P_switch_red", "#b02a20", rough=0.5), -0.64, -0.62, -0.06, 0.06, 8.1, 8.22)   # 入/切 표시 창
    p.seg(st, (-0.62, 0.18, 8.0), (-0.22, 0.2, 2.6), 0.006, n=4)                         # 조작 줄(아래 고리까지)
    p.box(st, -0.24, -0.19, 0.17, 0.23, 2.5, 2.62)


@prop("pole_telecom", ["street"], why="통신 설비: 端子函(4.3 m, 집으로 가는 통신 인입선이 여기서) + 광 クロージャ(5 m 케이블에 매단 검은 통). 원점 = 전봇대 밑.")
def _(p):
    bx = p.mat("P_term_box", "#c9c6bb", rough=0.6); blk = p.mat("P_closure", "#2b2d2f", rough=0.55)
    st = p.mat("P_pole_steel", "#7d8186", rough=0.5, metal=0.3)
    p.lathe(st, [(0.2, 4.55), (0.2, 4.6)], n=12, cap0=True, cap1=True)
    with p.at(yaw=90):                                                                     # 端子函은 줄 방향(로컬 -y) 옆 — 집 쪽으로 안 나감
        p.box(bx, -0.42, -0.2, -0.14, 0.14, 4.15, 4.55); p.box(st, -0.43, -0.42, -0.1, 0.1, 4.2, 4.5)
        for k in range(4): p.seg(blk, (-0.31 + 0.03 * k, 0.0, 4.15), (-0.31 + 0.03 * k, 0.05 * k - 0.07, 3.95), 0.006, n=4, caps=False)
        p.seg(blk, (-0.22, -0.18, 4.55), (-0.17, -0.19, 4.98), 0.012, n=4)
    with p.at(0.25, 0.65, 4.84, pitch=90):                                                  # 줄 방향(로컬 y)으로 누운 통
        p.lathe(blk, [(0.0, -0.38), (0.09, -0.36), (0.095, -0.3), (0.095, 0.3), (0.09, 0.36), (0.0, 0.38)], n=10)
    p.seg(st, (0.25, 0.4, 4.93), (0.25, 0.4, 5.0), 0.006, n=4); p.seg(st, (0.25, 0.9, 4.93), (0.25, 0.9, 5.0), 0.006, n=4)


@prop("curve_mirror", ["street"], why="커브미러(주황 기둥 2.8 m + 둥근 거울 Ø0.8). 거울 면이 앞(-y).")
def _(p):
    org = p.mat("P_mirror_orange", "#e0661c", rough=0.5)
    p.cyl(org, 0, 0, 0.0, 2.85, 0.038, n=8)
    with p.at(0, -0.06, 2.55, pitch=90 - 6):
        p.lathe(org, [(0.42, -0.04), (0.42, 0.02)], n=20, cap0=True, cap1=False)
        p.disc(p.mat("P_mirror_face", "#dfe4e8", rough=0.04, metal=0.9), 0, 0, 0.021, 0.4, n=20)
    p.box(org, -0.04, 0.04, -0.08, 0.0, 2.5, 2.6)


@prop("hydrant_sign", ["street"], why="「消火栓」 표지(빨간 판 + 기둥 2.8 m).")
def _(p):
    p.cyl(p.mat("P_sign_pole", "#9aa0a4", rough=0.5, metal=0.3), 0, 0.03, 0.0, 2.8, 0.03, n=8)
    t = sign(160, 320, "#c81e1e", [("消火栓", 0.24, "#ffffff", 0.5, 0.5, True)], border="#ffffff", border_w=0.05)
    p.plate(p.mat("P_hydrant_plate", "#fff", rough=0.4, tex=grime(t, 0.1, 7)), 0, 0, 2.0, 0.3, 0.6, t=0.008, back_mat=p.mat("P_sign_back", "#b8bcbf", metal=0.2, rough=0.5))


@prop("hydrant_lid", ["street"], why="길바닥 소화전 뚜껑(노랑 칠, 「消火栓」). 윗면 원점.")
def _(p):
    im = Image.new("RGB", (256, 256), "#3a3a38"); d = ImageDraw.Draw(im)
    d.ellipse([6, 6, 250, 250], fill="#d8b020"); d.ellipse([30, 30, 226, 226], fill="#5a5850")
    d.text((128, 128), "消火栓", font=font(52), fill="#d8b020", anchor="mm")
    p.lathe(p.mat("P_iron", "#3a3a38", rough=0.6, metal=0.2), [(0.3, -0.03), (0.3, 0.004)], n=20, cap0=False,
            cap_mat=p.mat("P_hydrant_lid", "#fff", rough=0.6, tex=grime(im, 0.3, 8)))


@prop("gomi_station", ["street"], why="쓰레기 집하장: 초록 까마귀 그물 + 안내판(지어낸 町内会 요일표). 1.6×1.0 m.")
def _(p):
    net = Image.new("RGBA", (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(net)
    for k in range(0, 64, 8): d.line([(k, 0), (k, 64)], fill=(40, 110, 60, 255), width=2); d.line([(0, k), (64, k)], fill=(40, 110, 60, 255), width=2)
    m = p.mat("P_crow_net", "#fff", rough=0.8, tex=net, mask=True)
    with p.at(0.2, 0.1, 0.0, yaw=8):
        p.face(m, (-0.8, -0.5, 0.02), (1, 0, 0), (0, 1, 0), 1.6, 1.0, tile=0.15)
        p.box(p.mat("P_net_weight", "#2f6a3a"), -0.8, 0.8, -0.52, -0.48, 0.0, 0.03)
    t = sign(300, 400, "#ffffff", [("ごみ集積所", 0.1, "#1f6a30", 0.1), ("燃えるごみ  月・木", 0.07, "#222", 0.32), ("資源ごみ  水", 0.07, "#222", 0.44),
                                   ("不燃ごみ  第2土", 0.07, "#222", 0.56), ("朝8時30分までに", 0.07, "#c02020", 0.72), ("朝霧町内会", 0.07, "#222", 0.88)], border="#1f6a30")
    p.plate(p.mat("P_gomi_sign", "#fff", rough=0.5, tex=grime(t, 0.15, 9)), -0.6, 0.55, 0.7, 0.36, 0.48, t=0.01, back_mat=p.mat("P_sign_back", "#b8bcbf", metal=0.2, rough=0.5))
    p.cbox(p.mat("P_stake", "#8c7a60", rough=0.9), -0.6, 0.57, 0.0, 0.04, 0.04, 1.2)


@prop("bicycle", ["street"], why="동네 자전거(앞 바구니 장보기 자전거, 세워 둠). 길이 방향 = 로컬 x.")
def _(p):
    fr = p.mat("P_bike_frame", "#b8c4c8", rough=0.4, metal=0.3); tire = p.mat("P_tire", "#1c1c1c", rough=0.8)
    st = p.mat("P_chrome", "#b9bcbf", rough=0.3, metal=0.4)
    for cx in (-0.55, 0.55):
        pts = [(cx + 0.33 * math.cos(a), 0, 0.33 + 0.33 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 17)]
        for a, b in zip(pts, pts[1:]): p.seg(tire, a, b, 0.018, n=4, caps=False)
        for a in np.linspace(0, math.pi, 5)[:-1]:
            p.seg(st, (cx + 0.31 * math.cos(a), 0, 0.33 + 0.31 * math.sin(a)), (cx - 0.31 * math.cos(a), 0, 0.33 - 0.31 * math.sin(a)), 0.003, n=3, caps=False)
    bb, seat, head = (-0.08, 0, 0.3), (-0.18, 0, 0.82), (0.4, 0, 0.85)
    for a, b in ((bb, seat), (bb, (0.38, 0, 0.6)), ((-0.55, 0, 0.33), bb), ((-0.55, 0, 0.33), (-0.16, 0, 0.75)), ((0.55, 0, 0.33), head)):
        p.seg(fr, a, b, 0.018, n=6)
    p.box(p.mat("P_saddle", "#2a2220", rough=0.7), -0.3, -0.06, -0.07, 0.07, 0.83, 0.88)
    p.seg(st, head, (0.32, 0, 1.0), 0.015, n=6); p.seg(st, (0.32, -0.28, 1.0), (0.32, 0.28, 1.0), 0.013, n=6)
    for y in (-0.28, 0.28): p.seg(p.mat("P_grip", "#2a2a2a"), (0.32, y, 1.0), (0.26, y * 1.05, 1.0), 0.017, n=6)
    bk = p.mat("P_basket", "#a8acae", rough=0.4, metal=0.4)
    p.box(bk, 0.5, 0.82, -0.17, 0.17, 0.75, 0.77)
    for (x0, x1, y0, y1) in ((0.5, 0.82, -0.17, -0.16), (0.5, 0.82, 0.16, 0.17), (0.81, 0.82, -0.17, 0.17), (0.5, 0.51, -0.17, 0.17)):
        p.box(bk, x0, x1, y0, y1, 0.77, 0.98)
    p.box(p.mat("P_rack", "#3a3a3a", metal=0.3), -0.75, -0.3, -0.1, 0.1, 0.72, 0.74)
    p.box(p.mat("P_fender", "#b8c4c8", metal=0.3), -0.85, -0.35, -0.04, 0.04, 0.66, 0.68)
    p.seg(st, (-0.1, 0.03, 0.3), (-0.25, 0.12, 0.0), 0.008, n=4)                         # 받침대


@prop("sign_tomare", ["street"], why="「止まれ」 표지(빨간 역삼각형 한 변 0.8 m, 기둥 2.2 m).")
def _(p):
    p.cyl(p.mat("P_sign_pole", "#9aa0a4", rough=0.5, metal=0.3), 0, 0.03, 0.0, 2.6, 0.03, n=8)
    im = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(8, 20), (248, 20), (128, 236)], fill="#ffffff"); d.polygon([(26, 30), (230, 30), (128, 214)], fill="#c81e1e")
    d.text((128, 82), "止まれ", font=font(46), fill="#ffffff", anchor="mm")
    p.plate(p.mat("P_tomare", "#fff", rough=0.4, tex=grime(im, 0.08, 10), mask=True), 0, 0, 1.85, 0.8, 0.8)
    p.plate(p.mat("P_tomare_back", "#b8bcbf", metal=0.2, rough=0.5), 0, 0.012, 2.3, 0.2, 0.3)


def _face_of(th):
    """전봇대 th(로컬 +x 가 보는 설계 각) → place() 에 줄 앞면 방향(로컬 -y)."""
    return (math.sin(math.radians(th)), -math.cos(math.radians(th)))


def chord_ok(a, b, pts, w):
    """전봇대 a→b 줄이 길 위(중심선에서 w/2 + 0.3 m 안)를 지나는지. 집 위로 넘기지 않음."""
    for t in np.linspace(0.1, 0.9, 9):
        q2 = a + (b - a) * t
        dmin = min(np.linalg.norm(pts[i, :2] + np.clip(np.dot(q2 - pts[i, :2], pts[i + 1, :2] - pts[i, :2]) / max(np.dot(pts[i + 1, :2] - pts[i, :2], pts[i + 1, :2] - pts[i, :2]), 1e-9), 0, 1)
                                   * (pts[i + 1, :2] - pts[i, :2]) - q2) for i in range(len(pts) - 1))
        if dmin > w / 2 + 0.3: return False
    return True


_GRID = []

# 朝霧神社 경내(PR 11 tools/plan10/shrine.py 와 같은 값 — 합쳐지면 그 모듈을 읽음). 일본 신사는 경내·참도에 전봇대·전선을 두지 않고 바깥 길로 돌림.
try:
    sys.path.insert(0, os.path.join(ROOT, "tools/plan10")); import shrine as _shrine
    SHRINE_TERR = [(a, b, c, d) for _, a, b, c, d, _h in _shrine.TERR]; SHRINE_TORII = [(x, y) for x, y, *_ in _shrine.TORII]
except ImportError:
    SHRINE_TERR = [(91.0, 135.0, 192.5, 212.5), (102.0, 124.0, 213.6, 223.5)]
    SHRINE_TORII = [(113.0, 187.0), (113.0, 168.6)]
SHRINE_SANDO = (110.0, 116.0, 166.0, 192.5)          # 一の鳥居 → 二の鳥居 → 경내 참도 띠


DRAINS = [(np.array(d_["pts"], float)[:, :2], d_.get("w", 0.3) / 2 + 0.11, d_.get("path")) for d_ in WORLD.get("drains", []) if len(d_.get("pts", [])) > 1]


def drain_dist(xy):
    """측구 몸통 가장자리까지 거리(안이면 음수) — PR 13 drain_geo 와 같은 폭(w + 0.22)."""
    xy = np.asarray(xy, float)[:2]; best = 1e9
    for P_, half, _ in DRAINS:
        a_, b_ = P_[:-1], P_[1:]; ab = b_ - a_; L2 = np.maximum((ab ** 2).sum(1), 1e-9)
        tt = np.clip(((xy - a_) * ab).sum(1) / L2, 0, 1); best = min(best, float(np.min(np.linalg.norm(a_ + ab * tt[:, None] - xy, axis=1))) - half)
    return best


def drain_clear(xy, rad):
    return drain_dist(xy) > rad


def in_shrine(xy, m=2.0):
    x, y = float(xy[0]), float(xy[1])
    if any(x0 - m <= x <= x1 + m and y0 - m <= y <= y1 + m for x0, x1, y0, y1 in SHRINE_TERR): return True
    x0, x1, y0, y1 = SHRINE_SANDO
    if x0 - m <= x <= x1 + m and y0 <= y <= y1: return True
    return any(math.hypot(x - tx, y - ty) < 4.0 + m for tx, ty in SHRINE_TORII)


def _ground():
    """조성 땅 높이(tools/plan10/grade.py, make_meshes 와 같은 격자). 한 번만 계산."""
    if not _GRID:
        sys.path.insert(0, os.path.join(ROOT, "tools/plan10")); import grade
        _GRID.append(grade.height_grid(WORLD))
    return _GRID[0]


def street_placements():
    """길(lane) 따라 전봇대·커브미러·소화전·집하장·자전거·멈춤 표지 자리. 결정적."""
    B = np.array(WORLD["boundary"], float)

    def inside_play(xy):
        x, y = xy; ins = False
        for i in range(len(B)):
            a, b = B[i], B[(i + 1) % len(B)]
            if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]: ins = not ins
        return ins

    # ---- 자리 검사(마을 검수 2026-12-09 반영): 다른 길 띠 위 금지, 옹벽·난간·담 선에서 0.35 m 띄움, 그 자리 땅 높이 = 길 높이
    G = _ground()
    all_paths = [(q["id"], np.array(q["pts"], float)[:, :2], q.get("w", 1.0)) for q in WORLD["paths"] if len(q["pts"]) > 1 and q.get("kind") != "indoor"]
    LINES = [np.array(w_["pts"], float)[:, :2] for k_ in ("retaining", "guards", "walls") for w_ in WORLD.get(k_, []) if len(w_["pts"]) > 1]

    def _segd(xy, P_):
        a_, b_ = P_[:-1], P_[1:]; ab = b_ - a_; L2 = np.maximum((ab ** 2).sum(1), 1e-9)
        tt = np.clip(((xy - a_) * ab).sum(1) / L2, 0, 1); return float(np.min(np.linalg.norm(a_ + ab * tt[:, None] - xy, axis=1)))

    def on_road(xy, margin=0.1, skip=None):
        return any(pid != skip and _segd(xy, P_) < w / 2 + margin for pid, P_, w in all_paths)

    def near_line(xy, d=0.35):
        return any(_segd(xy, P_) < d for P_ in LINES)

    def site_ok(xy, z, skip=None, margin=0.1, line=0.35, tol=0.25, rad=0.2):
        """길가 소품 자리: 놀이 범위 안, 집 밖, 다른 길 위 아님, 옹벽·난간 선에서 띄움, 측구(U자·뚜껑) 띠 밖, 땅이 길 높이와 같음(옹벽 끝 아래·위 아님)."""
        if in_shrine(xy): return False                                         # 신사 경내·참도·도리이 옆 금지
        if not drain_clear(xy, rad): return False                              # 측구 위에 세우지 않음(PR 13 U자 측구, 반폭 w/2 + 0.11)
        if skip is not None:                                                    # 제 길 가장자리 안쪽(길 바닥 = 길 높이, 옹벽·담 앞에 붙여 섬)
            return inside_play(xy) and clearance(xy) > 0.2 and not on_road(xy, margin, skip) and not near_line(xy, line)
        return (inside_play(xy) and clearance(xy) > 0.2 and not on_road(xy, margin, skip) and not near_line(xy, line)
                and abs(G.bil(float(xy[0]), float(xy[1])) - z) < tol)

    def edge_spots(p0, n, q, out_off, in_off, in_line):
        """길가 자리 후보: 길 밖(땅이 길 높이일 때) → 길 가장자리 안쪽(옹벽·난간·담 앞에 붙임, 실제 좁은 골목 방식)."""
        c_ = [(p0 + n * (q["w"] / 2 + out_off), None, 0.35), (p0 + n * (q["w"] / 2 - in_off), q["id"], in_line)]
        if q["w"] >= 2.4: c_.append((p0 + n * (q["w"] / 2 - 0.55 - in_off), q["id"], in_line))   # 측구가 있는 쪽: 측구 안쪽(길 쪽) 가장자리에
        return c_

    # 전봇대: 일본 주택가 배전 경간(径間) 약 30 m — 곧은 길은 27~33 m, 굽은 길은 줄이 길 위를 지나도록 앞 전봇대에 가깝게(8 m 까지)
    out, poles, pole_rec = [], [], []
    lanes = [q for q in WORLD["paths"] if q["kind"] in ("lane", "shop")]
    rr = np.random.default_rng(2026)
    for q in lanes:
        pts = np.array(q["pts"], float); seg = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1); L = seg.sum()
        if L < 12: continue
        s, side, last, last_s = 5.0 + rr.uniform(0, 3), 1, None, -99.0
        while s < L - 2:
            placed = False
            # 굽은 길은 경간을 줄임(실제처럼 굽이마다): 목표 자리에서 앞 전봇대 쪽으로 1.5 m 씩 당겨 보고, 그다음 조금 앞으로
            cands = [s] + [x for x in np.arange(s - 1.5, last_s + 9.0, -1.5)] + [s + 2.0, s + 4.0, s + 6.0]
            for need_chord in (True, False):                                   # 어떻게 해도 줄이 길 위로 못 가면 새 줄을 시작(비탈 건너 잇기로 연결)
                for ss in cands:
                    if ss > L - 1 or ss < 0: continue
                    if last is not None and np.linalg.norm(path_at(q["id"], ss / L)[0][:2] - last) < 8: continue
                    p_, d = path_at(q["id"], ss / L)
                    # 길 밖 가장자리(보통) → 안 되면 길 안 가장자리: 넓은 길은 路側帯 안 35 cm, 좁은 골목은 기둥이 옹벽·담에 닿게(중심 0.22 m)
                    offs = [(sg, xy_, sk, ln) for sg in (side, -side) for xy_, sk, ln in
                            edge_spots(p_[:2], np.array([-d[1], d[0]]) * sg, q, 0.22, 0.35 if q["w"] >= 3.0 else 0.22, 0.2)]
                    offs.sort(key=lambda o_: o_[2] is not None)
                    for sg, xy, sk, ln in offs:
                        n = np.array([-d[1], d[0]]) * sg
                        if clearance(xy) > 0.25 and site_ok(xy, p_[2], skip=sk, line=ln) and abs(xy[1] - river_y(xy[0])) > 3.0 \
                                and all(np.linalg.norm(xy - o) > 8 for o in poles) \
                                and (last is None or not need_chord or chord_ok(last, xy, pts, q["w"])):
                            th = math.degrees(math.atan2(-n[1], -n[0]))               # 로컬 +x(가로등 팔) = 길 가운데 쪽
                            kind = ("denchu_trans" if len(poles) % 4 == 2 else "denchu_lamp" if len(poles) % 3 == 0 else "denchu")
                            face = (math.sin(math.radians(th)), -math.cos(math.radians(th)))
                            out.append(place(kind, "street", np.r_[xy, p_[2]], face, "%s 전봇대(전선은 SM_P_street_wires)" % q["id"]))
                            poles.append(xy); pole_rec.append(dict(lane=q["id"], s=ss, xyz=np.r_[xy, p_[2]], th=th, out_i=len(out) - 1, kind=kind))
                            placed = True; s = ss; last = xy; last_s = ss; break
                    if placed: break
                if placed: break
            if placed and rr.random() < 0.25: side = -side
            s += rr.uniform(27, 33)
    # 전선이 집 지붕을 지나는지(지붕 + 1 m 보다 낮으면 안 됨)
    BB = [(b_, np.array(b_["poly"], float)) for b_ in WORLD["buildings"] if b_.get("top") is not None]
    BB = [(b_, P_, P_[:, 0].min(), P_[:, 0].max(), P_[:, 1].min(), P_[:, 1].max()) for b_, P_ in BB]

    def wire_clear(a3, b3, sag=0.4, skip=None, span=True, shrink=0.0):
        """span: 전봇대 사이 줄은 집 바닥 면적 위로 아예 안 지남(벽선 안 0.15 m 까지만 — 가장 낮은 통신선 5 m 가 2층 지붕보다 낮으니).
        인입선(span=False)은 붙는 집(skip) 말고 지붕 + 1 m 아래로 지나지 않음."""
        n_ = max(9, int(np.linalg.norm(b3[:2] - a3[:2]) / 0.5))
        for t in np.linspace(0.03, 0.97, n_):
            q3 = a3 + (b3 - a3) * t; z = q3[2] - sag * 4 * t * (1 - t); x_, y_ = q3[0], q3[1]
            if in_shrine(q3[:2], 0.5): return False                             # 줄도 경내 위로 안 지남
            for bd, P_, x0, x1, y0, y1 in BB:
                if bd["id"] == skip or x_ < x0 - 0.3 or x_ > x1 + 0.3 or y_ < y0 - 0.3 or y_ > y1 + 0.3: continue
                dd = _poly_dist(q3[:2], bd["poly"])
                if span and dd < -shrink: return False                                    # 처마 끝(벽에서 0.15 m 안쪽)까지만 허용
                if not span and dd < 0 and z < bd["top"] + 1.0: return False
        return True
    def link_ok(ra, rb):
        """경간 줄 전부(고압 양끝 가닥·저압·통신)가 집 위를 안 지나는지."""
        def ap_(r_, lx, lz):
            th_ = math.radians(r_["th"]); return r_["xyz"] + np.array([lx * math.cos(th_), lx * math.sin(th_), lz])
        return all(wire_clear(ap_(ra, lx, lz), ap_(rb, lx, lz)) for lx, lz in ((HV_X[0], 9.5), (HV_X[2], 9.5), (0.16, 7.66), (0.25, 5.0)))
    # 전선 잇기: 같은 길 이웃끼리 + 갈림길(골목 끝이 다른 길에 닿는 곳)에서 분기선
    links = []
    by_lane = {}
    for i, r_ in enumerate(pole_rec): by_lane.setdefault(r_["lane"], []).append(i)
    for ids in by_lane.values():
        ids.sort(key=lambda i: pole_rec[i]["s"])
        for i, j in zip(ids, ids[1:]):
            if np.linalg.norm(pole_rec[i]["xyz"][:2] - pole_rec[j]["xyz"][:2]) <= 42 and link_ok(pole_rec[i], pole_rec[j]):
                links.append((i, j, "main"))
    lane_pts = {q["id"]: np.array(q["pts"], float)[:, :2] for q in lanes}
    for q in lanes:
        if q["id"] not in by_lane: continue
        pts = lane_pts[q["id"]]
        for end, first in ((pts[0], by_lane[q["id"]][0]), (pts[-1], by_lane[q["id"]][-1])):
            for o, op in lane_pts.items():
                if o == q["id"] or o not in by_lane or np.min(np.linalg.norm(op - end, axis=1)) > 3.5: continue
                j = min(by_lane[o], key=lambda k: np.linalg.norm(pole_rec[k]["xyz"][:2] - end))
                dd = np.linalg.norm(pole_rec[j]["xyz"][:2] - pole_rec[first]["xyz"][:2])
                if dd <= 42 and link_ok(pole_rec[first], pole_rec[j]) and (first, j, "branch") not in links and (j, first, "branch") not in links: links.append((j, first, "branch"))
    # 비탈 마을: 골목 끝 전봇대가 갈림길에서 못 이어졌으면 다른 단(段) 길의 가장 가까운 전봇대로 비탈을 건너 이음(32 m 안)
    linked = {i for i, j, _ in links if _ == "branch"} | {j for i, j, _ in links if _ == "branch"}
    for lane_id, ids in by_lane.items():
        for e in {ids[0], ids[-1]}:
            if e in linked: continue
            cand = [k for k in range(len(pole_rec)) if pole_rec[k]["lane"] != lane_id]
            if not cand: continue
            j = min(cand, key=lambda k: np.linalg.norm(pole_rec[k]["xyz"][:2] - pole_rec[e]["xyz"][:2]))
            if np.linalg.norm(pole_rec[j]["xyz"][:2] - pole_rec[e]["xyz"][:2]) <= 32 and link_ok(pole_rec[j], pole_rec[e]) and not any({a_, b_} == {e, j} for a_, b_, _ in links):
                links.append((j, e, "branch")); linked |= {e, j}
    # 전선이 하나도 안 닿는 전봇대는 뺌(실제로 그런 전봇대는 없음)
    deg = {}
    for i, j, _ in links: deg[i] = deg.get(i, 0) + 1; deg[j] = deg.get(j, 0) + 1
    keep = [i for i in range(len(pole_rec)) if deg.get(i)]
    drop_out = {pole_rec[i]["out_i"] for i in range(len(pole_rec)) if not deg.get(i)}
    remap = {o: n for n, o in enumerate(keep)}
    pole_rec = [pole_rec[i] for i in keep]; links = [(remap[i], remap[j], k) for i, j, k in links]
    out = [e for k, e in enumerate(out) if k not in drop_out]
    poles = [r_["xyz"][:2] for r_ in pole_rec]
    # 인입선(引込線): 집 현관마다 25 m 안 가장 가까운 전봇대에서 집 벽(현관 위 3 m, 東電 기준 최소 2.5 m) 으로
    drops = []
    B_ZZ = {b_["id"]: b_["z0"] for b_ in WORLD["buildings"]}
    B_PO = {b_["id"]: b_["poly"] for b_ in WORLD["buildings"]}
    for ap in WORLD.get("approaches", []):
        dp = np.array(ap["door"], float)
        if not inside_play(dp[:2]) or not pole_rec: continue
        j = min(range(len(pole_rec)), key=lambda k: np.linalg.norm(pole_rec[k]["xyz"][:2] - dp[:2]))
        bz = B_ZZ.get(ap.get("bld"), dp[2])
        hz_ = max(dp[2] + 3.0, bz + 2.5)                                                 # 차고 위 집은 집 바닥 + 2.5 m(2층 처마 밑 벽)
        for pref in (True, False):                                                       # 현관 쪽 벽 → 안 되면 전봇대를 보는 아무 벽
            tgt = np.r_[_wall_point(B_PO.get(ap.get("bld")), pole_rec[j]["xyz"][:2], dp[:2], pref), hz_]   # 벽 밖 5 cm
            th_ = math.radians(pole_rec[j]["th"]); c_, s_ = math.cos(th_), math.sin(th_)
            s_pw = pole_rec[j]["xyz"] + np.array([0.16 * c_, 0.16 * s_, 7.6]); s_tl = pole_rec[j]["xyz"] + np.array([0.31 * s_, -0.31 * c_, 4.3])   # 저압 랙·端子函 실제 자리
            if np.linalg.norm(pole_rec[j]["xyz"][:2] - tgt[:2]) <= 25 and wire_clear(s_pw, tgt, 0.25, skip=ap.get("bld"), span=False) \
                    and wire_clear(s_pw, tgt, 0.25, span=True) and wire_clear(s_tl, tgt - [0, 0, 0.5], 0.2, span=True):     # 제 집 몸통도 안 꿰뚫음
                drops.append((j, tgt)); break
    globals()["STREET_NET"] = (pole_rec, links, drops)
    # 전봇대 부품: 줄이 한쪽으로 당기는 전봇대(끝 引留柱 · 30° 넘게 꺾인 角度柱)는 반대쪽 땅에 支線, 땅이 없으면 자립
    LANE_P = {pid: (P_, w) for pid, P_, w in all_paths}

    def ground_ok(xy, z, lane=None):
        """支線 땅: 길 밖 땅(높이 차 0.6 m 안) 또는 제 길 가장자리 띠(가장자리에서 0.3 m 안 — 일본 골목에 흔한 길가 支線)."""
        if in_shrine(xy) or not inside_play(xy) or clearance(xy) <= 0.2 or near_line(xy, 0.15) or abs(xy[1] - river_y(xy[0])) <= 2.0 or not drain_clear(xy, 0.15): return False
        if lane is not None:
            P_, w = LANE_P[lane]
            if w / 2 - 0.3 <= _segd(xy, P_) <= w / 2 and not on_road(xy, 0.1, lane): return True
        return not on_road(xy, 0.15) and not near_line(xy, 0.3) and abs(G.bil(float(xy[0]), float(xy[1])) - z) < 0.6

    pull = [np.zeros(2) for _ in pole_rec]; deg_ = [0] * len(pole_rec)
    for i, j, _k in links:
        d_ = pole_rec[j]["xyz"][:2] - pole_rec[i]["xyz"][:2]; d_ = d_ / max(np.linalg.norm(d_), 1e-9)
        pull[i] += d_; pull[j] -= d_; deg_[i] += 1; deg_[j] += 1
    ndrop = [0] * len(pole_rec)
    for j, _h in drops: ndrop[j] += 1
    nguy = nstrut = 0
    for k, r_ in enumerate(pole_rec):
        m = np.linalg.norm(pull[k])
        if m < 2 * math.sin(math.radians(15)) - 1e-6: continue                           # 거의 곧게 지나는 전봇대는 자립
        u = -pull[k] / m; base = r_["xyz"]; done = False
        for name, D in (("pole_guy", 4.0), ("pole_guy_short", 2.6)):
            for rot in (0, 15, -15, 30, -30):                                                 # 실제로도 땅 사정에 따라 조금 비틀어 잡음
                c_, s_ = math.cos(math.radians(rot)), math.sin(math.radians(rot)); v = np.array([c_ * u[0] - s_ * u[1], s_ * u[0] + c_ * u[1]])
                if ground_ok(base[:2] + v * D, base[2], r_["lane"]) and ground_ok(base[:2] + v * D * 0.6, base[2], r_["lane"]):
                    out.append(place(name, "street", base, v, "%s 전봇대 支線(%s)" % (r_["lane"], "引留" if deg_[k] == 1 else "角度"))); nguy += 1; done = True; break
            if done: break
        # 支線 땅이 없으면 실제 주택가에선 대개 더 굵은 자립 전봇대로 버팀 → 아무것도 안 붙임(支柱는 드물어 배치 안 함, 모델만 남김)
    # 柱上開閉器: 줄기(main) 4개 넘게 이어진 길의 2번째마다 하나 정도 / 통신 端子函·クロージャ: 인입선 둘 이상 받는 전봇대
    nsw = 0
    for lane_id, ids in sorted(by_lane.items()):
        idl = [i for i, r_ in enumerate(pole_rec) if r_["lane"] == lane_id]
        for n_, i in enumerate(idl):
            if len(idl) >= 3 and n_ % 3 == 1 and deg_[i] >= 2 and pole_rec[i]["kind"] != "denchu_trans":       # 開閉器와 변압기는 한 전봇대에 같이 안 둠
                out.append(place("pole_switch", "street", pole_rec[i]["xyz"], _face_of(pole_rec[i]["th"]), lane_id + " 柱上開閉器")); nsw += 1
    ntel = 0
    for i, r_ in enumerate(pole_rec):
        if ndrop[i] >= 2:
            out.append(place("pole_telecom", "street", r_["xyz"], _face_of(r_["th"]), r_["lane"] + " 통신 端子函·クロージャ")); ntel += 1
    print("pole parts: guy %d strut %d switch %d telecom %d" % (nguy, nstrut, nsw, ntel))
    kept = None
    # 커브미러(大阪市 등 설치 기준: 담·집으로 시야가 막힌 교차로·T자로·급커브, 隅切り 로 보이면 안 둠)
    mirrors = []

    def add_mirror(cands, z, face, why):
        for xy, sk, ln in cands:
            if clearance(xy) > 0.3 and site_ok(xy, z, skip=sk, line=ln, rad=0.06) and all(np.linalg.norm(xy - o) > 8 for o in mirrors) and all(np.linalg.norm(xy - o) > 1.0 for o in poles):
                mirrors.append(xy); out.append(place("curve_mirror", "street", np.r_[xy, z], face, why)); return True
        return False
    # ① T자·十자 교차: 골목 끝이 다른 길에 닿고, 모퉁이 양쪽이 건물로 막힌(2.5 m 안) 곳 → 큰길 건너편에서 골목 쪽을 봄
    for q in lanes:
        if q["w"] < 1.6: continue
        pts = np.array(q["pts"], float)
        for end, nxt in ((pts[0], pts[1]), (pts[-1], pts[-2])):
            for o in lanes:
                if o["id"] == q["id"]: continue
                op = np.array(o["pts"], float)
                k = int(np.argmin(np.linalg.norm(op[:, :2] - end[:2], axis=1)))
                if np.linalg.norm(op[k, :2] - end[:2]) > 3.5: continue
                m = end[:2] - nxt[:2]; m = m / max(np.linalg.norm(m), 1e-9)           # 골목 → 큰길 방향
                nrm = np.array([-m[1], m[0]])
                c1 = clearance(end[:2] - m * 1.5 + nrm * (q["w"] / 2 + 0.8)); c2 = clearance(end[:2] - m * 1.5 - nrm * (q["w"] / 2 + 0.8))
                if min(c1, c2) > 2.5: continue                                          # 모퉁이가 트여 보이면 안 둠
                add_mirror(edge_spots(op[k, :2], m, o, 0.35, 0.12, 0.1), op[k, 2], -m, "%s→%s 교차(모퉁이 막힘 %.1f/%.1f m)" % (q["id"], o["id"], c1, c2))
    # ② 급커브: 10 m 사이에 45° 이상 돌고 안쪽이 집·담으로 막힌 곳, 바깥쪽에서 안쪽을 봄
    for q in lanes:
        if q["w"] < 1.6: continue
        pts = np.array(q["pts"], float); L = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1).sum()
        best = []
        for s0 in np.arange(6, L - 6, 2.0):
            _, da = path_at(q["id"], (s0 - 5) / L); pm, _ = path_at(q["id"], s0 / L); _, db = path_at(q["id"], (s0 + 5) / L)
            ang = math.degrees(math.acos(np.clip(np.dot(da, db), -1, 1)))
            if ang >= 45: best.append((ang, s0, pm, da, db))
        best.sort(key=lambda t: -t[0])
        for ang, s0, pm, da, db in best:
            bis = db - da; bis = bis / max(np.linalg.norm(bis), 1e-9)
            if clearance(pm[:2] + bis * (q["w"] / 2 + 1.0)) > 2.0: continue                # 안쪽이 트여 있으면 안 둠
            add_mirror(edge_spots(pm[:2], -bis, q, 0.3, 0.12, 0.1), pm[2], bis, "%s 급커브 %.0f°/10 m" % (q["id"], ang))
    # 소화전(표지 + 뚜껑): 큰 길 따라 약 90 m
    for pid in ("K", "LC", "L12", "L17", "S6L"):
        q = P_BY[pid]; pts = np.array(q["pts"], float); L = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1).sum()
        for s in np.arange(30, L - 10, 90):
            p_, d = path_at(pid, s / L)
            for sg in (1, -1):
                n = np.array([-d[1], d[0]]) * sg
                ok_ = [xy for xy, sk, ln in edge_spots(p_[:2], n, q, 0.2, 0.12, 0.1) if clearance(xy) > 0.25 and site_ok(xy, p_[2], skip=sk, line=ln, rad=0.06)]
                if ok_ and abs(ok_[0][1] - river_y(ok_[0][0])) > 3.0 and all(np.linalg.norm(ok_[0] - o) > 1.0 for o in poles):
                    xy = ok_[0]
                    out.append(place("hydrant_sign", "street", np.r_[xy, p_[2]], -n, pid + " 소화전 표지"))
                    out.append(place("hydrant_lid", "street", np.r_[p_[:2] + n * max(q["w"] / 2 - 0.9, 0.0) + d * 0.8, p_[2]], d, pid + " 길바닥 뚜껑(윗면 = 길)"))
                    break
    # 쓰레기 집하장·자전거: 길가 넓은 곳
    gomi, bikes = [], []
    for q in lanes:
        pts = np.array(q["pts"], float); L = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1).sum()
        for s in np.arange(15, L - 5, 6.0):
            p_, d = path_at(q["id"], s / L)
            for sg in (1, -1):
                n = np.array([-d[1], d[0]]) * sg
                if any(np.linalg.norm(p_[:2] + n * q["w"] / 2 - o) < 2.5 for o in poles): continue
                # 집하장: 길 밖 빈 땅, 없으면 넓은 길(3.6 m↑) 가장자리 안(담 앞, 실제 흔한 모양)
                c_g = [(p_[:2] + n * (q["w"] / 2 + 0.7), None, 0.9, 0.5)] + ([(p_[:2] + n * (q["w"] / 2 - 0.6), q["id"], 0.55, 0.1)] if q["w"] >= 3.6 else [])
                c_b = [(p_[:2] + n * (q["w"] / 2 + 0.5), None, 0.4, 0.3)] + ([(p_[:2] + n * (q["w"] / 2 - 0.35), q["id"], 0.3, 0.1)] if q["w"] >= 2.6 else [])
                done_ = False
                if len(gomi) < 6 and all(np.linalg.norm(p_[:2] - o) > 45 for o in gomi):
                    for xy, sk, ln, mg in c_g:
                        if abs(xy[1] - river_y(xy[0])) > 3.5 and clearance(xy) > 0.9 and site_ok(xy, p_[2], skip=sk, margin=mg, line=ln, rad=0.8):
                            gomi.append(xy); out.append(place("gomi_station", "street", np.r_[xy, p_[2]], -n, q["id"] + " 쓰레기 집하장")); done_ = True; break
                if not done_ and len(bikes) < 8 and all(np.linalg.norm(p_[:2] - o) > 28 for o in bikes + gomi):
                    for xy, sk, ln, mg in c_b:
                        if abs(xy[1] - river_y(xy[0])) > 3.5 and clearance(xy) > 0.5 and site_ok(xy, p_[2], skip=sk, margin=mg, line=ln, rad=0.3) \
                                and site_ok(xy + d * 0.8, p_[2], skip=sk, margin=mg, line=ln) and site_ok(xy - d * 0.8, p_[2], skip=sk, margin=mg, line=ln):
                            bikes.append(xy); th = math.degrees(math.atan2(d[1], d[0]))
                            out.append(place("bicycle", "street", np.r_[xy, p_[2]], (math.sin(math.radians(th)), -math.cos(math.radians(th))), q["id"] + " 길가에 세운 자전거")); done_ = True; break
                if done_: break
    # 止まれ: 골목(폭 1.6 m↑) 끝이 旧街道(K)에 닿는 곳 하나씩(10 m 안 겹침 없음)
    Kp = np.array(P_BY["K"]["pts"])[:, :2]; signs = []
    for q in lanes:
        if q["id"] in ("K", "SHOP"): continue
        pts = np.array(q["pts"], float)
        for end, nxt in ((pts[0], pts[1]), (pts[-1], pts[-2])):
            if np.min(np.linalg.norm(Kp - end[:2], axis=1)) > 3.5: continue
            d = (end[:2] - nxt[:2]); d = d / max(np.linalg.norm(d), 1e-9); n = np.array([-d[1], d[0]])
            ok_ = [xy for xy, sk, ln in edge_spots(end[:2] - d * 2.5, n, q, 0.2, 0.12, 0.1) if clearance(xy) > 0.2 and site_ok(xy, end[2], skip=sk, line=ln, rad=0.06)]
            xy = ok_[0] if ok_ else None
            if xy is not None and all(np.linalg.norm(xy - o) > 10 for o in signs):
                signs.append(xy); out.append(place("sign_tomare", "street", np.r_[xy, end[2]], -d, q["id"] + " 旧街道 앞 멈춤"))
    return out, None


def street_wires(net):
    """전선: 같은 길 이웃 전봇대(고압 셋 + 통신) + 갈림길 분기선 + 집마다 인입선. 지도 좌표 그대로(원점 = 지도 원점)."""
    pole_rec, links, drops = net
    p = Prop("SM_P_street_wires")
    hv = p.mat("P_wire_hv", "#2a2a2a", rough=0.6); tel = p.mat("P_wire_tel", "#151515", rough=0.7); svc = p.mat("P_wire_svc", "#202020", rough=0.7)
    lv = p.mat("P_wire_lv", "#1c1c1c", rough=0.7)

    def at_pole(r_, lx, lz, ly=0.0):
        t = math.radians(r_["th"]); return r_["xyz"] + np.array([lx * math.cos(t) - ly * math.sin(t), lx * math.sin(t) + ly * math.cos(t), lz])

    def span(pa, pb, mat, r, sag, n=9):
        prev = None
        for t in np.linspace(0, 1, n):
            q = pa + (pb - pa) * t - np.array([0, 0, sag * 4 * t * (1 - t)])
            if prev is not None: p.seg(mat, prev, q, r, n=4, caps=False)
            prev = q
    for i, j, kind in links:
        a, b = pole_rec[i], pole_rec[j]
        hvw = [(x_, 9.52, 0.0) for x_ in HV_X]
        if kind == "branch": hvw = hvw[:2]                                        # 분기는 고압 둘
        for lx, lz, ly in hvw: span(at_pole(a, lx, lz), at_pole(b, lx, lz), hv, 0.009, 0.35)
        span(at_pole(a, 0.16, 7.66), at_pole(b, 0.16, 7.66), lv, 0.014, 0.45)     # 저압(低圧, 집으로 가는 줄)
        span(at_pole(a, 0.25, 6.0), at_pole(b, 0.25, 6.0), tel, 0.012, 0.5)       # CATV
        span(at_pole(a, 0.25, 5.0), at_pole(b, 0.25, 5.0), tel, 0.022, 0.55)      # 전화·광(가장 굵음, 가장 아래)
    for j, house in drops:
        span(at_pole(pole_rec[j], 0.16, 7.6), house, svc, 0.006, 0.25, n=6)          # 전력 인입선(저압에서)
        span(at_pole(pole_rec[j], 0.0, 4.3, -0.31), house + np.array([0.0, 0, -0.5]), tel, 0.004, 0.2, n=5)  # 통신 인입선(단자함에서)
    return p


# ===================================================================== 방 기준 배치(실내 세트)
# 방 좌표(m): 원점 = 방 바닥 가운데, +y = 창 쪽 벽(방공호는 안쪽 끝 벽), x = 창을 보고 섰을 때 오른쪽.
# yaw = 소품 앞면이 보는 방향을 위에서 반시계로 돌린 각(0 = 앞면이 -y, 90 = +x, 180 = +y, -90 = -x).
# 맥: PROPS_ROOM=<방> PROPS_ROOM_AT="X,Y,Z,yaw" (방 원점의 언리얼 cm·방의 언리얼 yaw) 로 props_import.py 를 돌리면 이대로 놓음.
ROOMS = {
    "jigaku": dict(name="지학실(特3F 地学室)", node="特3F 地学室", size=[9.0, 7.5, 3.0],
                   frame="창(운동장·신사 숲 쪽) = +y 벽, 칠판 = -x 벽(앞), 복도 = -y 벽, 교실 뒤 = +x 벽. 준비실 문은 칠판 벽 복도 쪽 끝.",
                   items=[("school_window", -3.0, 3.75, 0, 0, ""), ("school_window_open", -1.0, 3.75, 0, 0, "시오리 자리(창틀에 걸터앉음, c2_02·c2_12)"),
                          ("school_window", 1.0, 3.75, 0, 0, ""), ("school_window", 3.0, 3.75, 0, 0, ""),
                          ("curtain_school", -4.15, 3.6, 2.5, 0, ""), ("curtain_school", 4.15, 3.6, 2.5, 0, ""),
                          ("blackboard", -4.47, 0.3, 0.85, 90, ""), ("wall_clock", -4.47, 0.3, 2.45, 90, "칠판 위"),
                          ("teacher_lectern", -3.7, 0.3, 0, 90, ""),
                          ("lab_bench", -1.6, -1.0, 0, 0, ""), ("lab_bench", -1.6, 1.6, 0, 0, "창 쪽 앞 실험대 — 끝 장 투명 우산을 이 모서리에(c7_02)"),
                          ("lab_bench", 1.4, -1.0, 0, 0, ""), ("lab_bench", 1.4, 1.6, 0, 0, ""),
                          ("lab_stool", -2.1, -1.85, 0, 0, ""), ("lab_stool", -1.1, -1.85, 0, 0, ""), ("lab_stool", -2.1, 0.75, 0, 0, ""),
                          ("lab_stool", 0.9, -1.85, 0, 0, ""), ("lab_stool", 1.9, -1.85, 0, 0, ""), ("lab_stool", 0.9, 0.75, 0, 0, ""),
                          ("school_chair", -1.1, 0.75, 0, 0, "여는 장면 c0_02 플레이어가 밀고 일어나는 의자"),
                          ("camera_old", -1.3, 1.5, 0.8, 20, "c0_02 책상 위 낡은 카메라(시오리가 턱으로 가리킴)"),
                          ("rock_specimen_box", 1.4, -1.0, 0.8, 0, "암석 표본 상자"),
                          ("school_desk_set", 3.6, 0.2, 0, -90, "뒤쪽 책상 둘(c7_01: 노트·필름 통·쪽지 놓는 곳)"), ("school_desk_set", 3.6, 1.3, 0, -90, ""),
                          ("school_desk_set", 0.4, 2.95, 0, -90, "창가 책상 — 일지(c2_04·c2_12·c5_01)"),
                          ("logbook_club", 0.4, 2.95, 0.72, -90, "창가 책상 위 일지"),
                          ("specimen_cabinet", 2.2, -3.5, 0, 180, "복도 벽 암석 표본장"), ("globe", 2.2, -3.5, 1.84, 180, "표본장 위"),
                          ("prep_door", -4.5, -2.6, 0, 90, "준비실(암실) 문"), ("sign_darkroom_door", -4.465, -2.6, 1.58, 90, "문 고리에 거는 「暗室」 판(c2_02)"),
                          ("umbrella_vinyl_lean", -0.75, 2.5, 0, 0, "끝 장(c7_02)·엔딩 뒤 시작 화면: 창 쪽 실험대 모서리(상판 끝 y 2.2, 높이 0.8)에 손잡이를 걸쳐 기대 세움"),
                          ("fluorescent_light", -2.5, -1.5, 3.0, 0, ""), ("fluorescent_light", 0.0, -1.5, 3.0, 0, ""), ("fluorescent_light", 2.5, -1.5, 3.0, 0, ""),
                          ("fluorescent_light", -2.5, 1.5, 3.0, 0, ""), ("fluorescent_light", 0.0, 1.5, 3.0, 0, ""), ("fluorescent_light", 2.5, 1.5, 3.0, 0, "")]),
    "junbi": dict(name="준비실 = 암실(写真部)", node="特3F 地学室 옆", size=[3.6, 4.5, 3.0],
                  frame="지학실에서 들어오는 문 = -y 벽 가운데, 작업대·싱크 = +y 벽, 약품 선반 = -x 벽.",
                  items=[("darkroom_bench", 0.0, 1.9, 0, 0, "작업대 + 싱크(녹물 연출 c7_04)"), ("safelight", 0.0, 2.25, 2.0, 0, "안전등(붉은 빛 — 언리얼에서 빨간 점광원 하나 더)"),
                         ("print_trays", -0.55, 1.85, 0.9, 0, "인화 트레이 셋(c7_05)"), ("dev_tank", 0.2, 1.75, 0.9, 0, "현상 탱크(뒤집기 입력)"),
                         ("bottle_fixer_old", 0.35, 1.98, 0.9, 0, "빈 병, 「定着液 26.6.18」"),
                         ("darkroom_shelf", -1.8, 0.4, 0, 90, "약품 병 넷(새 라벨)·인화지 상자"),
                         ("clothesline_pins", 0.0, 0.5, 2.0, 0, "빨래집게 줄(c7_06·c7_07)"),
                         ("print_paper", -0.6, 0.5, 1.93, 0, "줄에 건 인화지(셰이더로 바꿔 끼움)"), ("print_paper", -0.25, 0.5, 1.93, 0, ""), ("print_paper", 0.1, 0.5, 1.93, 0, ""),
                         ("blackout_curtain", 0.0, -2.1, 2.15, 180, "문 안쪽 암막"), ("fluorescent_light", 0.0, 0.0, 3.0, 0, "")]),
    "bunker": dict(name="방공호 창고(SB:kura, 사진·천문)", node="SB:kura", size=[3.0, 5.0, 2.2],
                   frame="철문 = -y 벽 가운데(앞면이 바깥 골목), 안쪽 끝 = +y. 천문부 선반 = -x 벽, 사진부 선반 = +x 벽.",
                   items=[("bunker_iron_door", 0.0, -2.5, 0, 0, "철문(c1_09 열쇠 두 번째에 돎, c6_08 잠근 그대로)"),
                          ("hurricane_lantern", 0.8, -2.35, 1.2, 0, "문 옆 못에 건 랜턴(안쪽 벽)"),
                          ("steel_shelf", -1.2, 0.5, 0, 90, "천문부 선반"), ("steel_shelf", 1.2, 0.5, 0, -90, "사진부 선반(거의 빔)"),
                          ("box_shashinbu", 1.2, 0.5, 0.092, -90, "사진부 선반 맨 아래 「写真部」 상자(c1_09)"),
                          ("club_camera", 1.18, 0.42, 0.1, -90, "상자 안(뚜껑 닫힌 동안 안 보임) — c1_09 에서 꺼내 손에 듦"),
                          ("film_new", 1.2, 0.62, 0.1, -90, "상자 안, 카메라 옆 새 필름 한 통"),
                          ("astro_items", -0.95, 1.9, 0, 90, "별자리 판·다리 짧은 삼각대·천체 사진 액자"),
                          ("cardboard_stack", 0.2, 2.1, 0, 0, "짐 상자(오늘 다 빼야 하는 옛 짐)"), ("wooden_crate", 0.95, 1.55, 0, 10, "")]),
}


# ===================================================================== 배치(장면 자리 → 언리얼 cm)
P_BY = {p_["id"]: p_ for p_ in WORLD["paths"]}
B_BY = {b["id"]: b for b in WORLD["buildings"]}
NODES = WORLD["nodes"]


def path_at(pid, t):
    pts = np.array(P_BY[pid]["pts"], float)
    seg = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1); cum = np.r_[0, np.cumsum(seg)]
    s = t * cum[-1]; i = min(int(np.searchsorted(cum, s, side="right")) - 1, len(seg) - 1)
    f = (s - cum[i]) / max(seg[i], 1e-9); p_ = pts[i] + (pts[i + 1] - pts[i]) * f
    j = i
    while j < len(seg) - 1 and seg[j] < 1e-6: j += 1          # 같은 점 겹침 건너뜀
    while j > 0 and seg[j] < 1e-6: j -= 1
    d = pts[j + 1, :2] - pts[j, :2]; d = d / max(np.linalg.norm(d), 1e-9)
    return p_, d


def path_near(pid, xy):
    pts = np.array(P_BY[pid]["pts"], float); best = None
    seg = np.linalg.norm(np.diff(pts[:, :2], axis=0), axis=1); cum = np.r_[0, np.cumsum(seg)]
    for i in range(len(pts) - 1):
        a, b = pts[i, :2], pts[i + 1, :2]; ab = b - a
        f = float(np.clip(np.dot(np.asarray(xy) - a, ab) / max(np.dot(ab, ab), 1e-9), 0, 1))
        dd = np.linalg.norm(a + ab * f - xy)
        if best is None or dd < best[0]: best = (dd, (cum[i] + f * seg[i]) / cum[-1])
    return best[1]


def _poly_dist(xy, poly):
    P = np.array(poly, float); n = len(P); inside = False; dmin = 1e9
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]
        if (a[1] > xy[1]) != (b[1] > xy[1]) and xy[0] < (b[0] - a[0]) * (xy[1] - a[1]) / (b[1] - a[1]) + a[0]: inside = not inside
        ab = b - a; f = np.clip(np.dot(xy - a, ab) / np.dot(ab, ab), 0, 1); dmin = min(dmin, np.linalg.norm(a + ab * f - xy))
    return -dmin if inside else dmin


def _wall_point(poly, frm, door, pref=True):
    """집 벽선에서 frm(전봇대)에 가장 가까운 점 — 현관 쪽 면을 먼저(현관에서 4 m 안), 벽 밖 5 cm. 집을 모르면 현관 점."""
    if poly is None: return np.asarray(door, float)
    P = np.array(poly, float); n = len(P); best = None
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]; ab = b - a; L2 = float(np.dot(ab, ab))
        if L2 < 1e-9: continue
        f = np.clip(np.dot(frm - a, ab) / L2, 0.1, 0.9); q = a + ab * f
        cost = np.linalg.norm(q - frm) + (0 if (not pref or np.linalg.norm(q - door) < 4) else 6)
        if best is None or cost < best[0]:
            nrm = np.array([ab[1], -ab[0]]) / math.sqrt(L2)
            if _poly_dist(q + nrm * 0.05, poly) < 0: nrm = -nrm
            best = (cost, q + nrm * 0.05)
    return best[1]


def clearance(xy):
    """가장 가까운 건물까지 거리(m, 안이면 음수)."""
    return min(_poly_dist(np.asarray(xy, float), b["poly"]) for b in WORLD["buildings"])


def yaw_ue(face_dir):
    """앞면(로컬 -y = 언리얼 +Y)이 설계 방향 face_dir 을 보게 하는 언리얼 yaw(도)."""
    dx, dy = face_dir
    return round(math.degrees(math.atan2(-dx, -dy)), 1)


def ue(xyz):
    return [round(float(xyz[0]) * 100, 1), round(-float(xyz[1]) * 100, 1), round(float(xyz[2]) * 100, 1)]


def place(name, scene, xyz, face, note=""):
    return dict(prop=name, scene=scene, ue_cm=ue(xyz), yaw_ue=yaw_ue(face), xyz_m=[round(float(v), 2) for v in xyz], note=note)


def roadside(pid, t, need, extra=0.6):
    """길 pid 의 t(0~1) 자리 양옆 중 건물에서 더 먼 쪽 가장자리(길 밖 extra m). (자리, 길을 보는 방향, 여유)."""
    p_, d = path_at(pid, t); w = P_BY[pid]["w"]; best = None
    for sgn in (1, -1):
        n = np.array([-d[1], d[0]]) * sgn
        xy = p_[:2] + n * (w / 2 + extra)
        c = clearance(xy)
        if best is None or c > best[2]: best = (np.r_[xy, p_[2]], -n, c)
    return best


def facade(bid, toward):
    """건물 bid 의 변 중 toward(xy) 를 가장 잘 보는 변: (가운데, 바깥 법선, 길이, 방향)."""
    P = np.array(B_BY[bid]["poly"], float); c0 = P.mean(0); best = None
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]; m = (a + b) / 2; e = (b - a) / np.linalg.norm(b - a)
        n = np.array([e[1], -e[0]])
        if np.dot(n, m - c0) < 0: n = -n
        sc = np.dot(n, (np.asarray(toward) - m) / max(np.linalg.norm(np.asarray(toward) - m), 1e-9))
        if best is None or sc > best[0]: best = (sc, m, n, float(np.linalg.norm(b - a)), e)
    return best[1:]


def river_y(x):          # tools/plan10/geo.py 의 yc(개울 중심선)와 같은 식
    return 92 + 6 * math.sin(x / 50) - 0.02 * (x - 160)


def near_pt(pid, xy):
    t = path_near(pid, np.asarray(xy, float)); return path_at(pid, t)[0][:2]


PROP_RAD = {"postbox_round": 0.25, "notice_kaitai": 0.12, "storage_shed": 0.5, "yatai_stall": 0.9, "busstop_shelter": 0.8, "busstop_bench": 0.3,
            "vending_machine": 0.6, "umbrella_stand_lost": 0.2, "reception_table": 0.5, "kakigori_flag": 0.1, "board_kaitai": 0.1}


def _segdist(xy, P_):
    a_, b_ = P_[:-1], P_[1:]; ab = b_ - a_; L2 = np.maximum((ab ** 2).sum(1), 1e-9)
    tt = np.clip(((xy - a_) * ab).sum(1) / L2, 0, 1); return float(np.min(np.linalg.norm(a_ + ab * tt[:, None] - xy, axis=1)))


def placements():
    out = []
    # 버스 정류장(川沿いの道 / 旧街道): 후보 중 건물에서 가장 먼 길가
    cands = []
    for pid, x0, x1 in (("LC", 128, 152), ("K", 150, 172)):
        for t in np.linspace(0, 1, 121):
            p_, _ = path_at(pid, t)
            if x0 <= p_[0] <= x1:
                d0 = path_at(pid, t)[1]; w = P_BY[pid]["w"]
                for sg in (1, -1):
                    n = np.array([-d0[1], d0[0]]) * sg; xy = np.r_[p_[:2] + n * (w / 2 + 0.9), p_[2]]
                    if xy[1] > river_y(xy[0]) + 4.0:      # 개울 쪽(남)은 안 됨
                        cands.append((clearance(xy[:2]), pid, t, xy, -n))
    c, pid, t, xy, face = max(cands, key=lambda k: (min(k[0], 4.0), -abs(k[3][0] - 145)))
    d = np.array([-face[1], face[0]])
    out.append(place("busstop_shelter", "c2_09", xy, face, f"{pid}@{t:.2f} 길가(건물까지 {c:.1f} m). 앞이 길."))
    out.append(place("busstop_sign_kawa", "c2_09", np.r_[xy[:2] + d * 1.6 + face * 0.4, xy[2]], face, "待合所 옆, 길 쪽"))
    out.append(place("umbrella_vinyl_closed", "c2_09", np.r_[xy[:2] - face * 0.15 + d * 0.5, xy[2] + 0.45], face, "의자 위에 눕혀(pitch 80~85°) 둠 — 두고 간 우산"))
    # 역 앞 시간표
    p_, dd = path_at("SHOP", 0.95); xy, face, c = roadside("SHOP", 0.95, 0.5, extra=-0.4)
    out.append(place("busstop_sign_eki", "c1_01", xy, face, "역 처마 밑 길가. 역 건물에 너무 붙으면 옆으로"))
    # 우체통: 상점길(SHOP)과 横丁(L5)이 만나는 모퉁이(사용자 결정 2026-12-09) — L5 입구 바로 역 쪽, 상점길 가장자리
    l5 = np.array(P_BY["L5"]["pts"][0][:2]); t0 = path_near("SHOP", l5)
    p0, d = path_at("SHOP", t0); w = P_BY["SHOP"]["w"]; n = np.array([-d[1], d[0]])
    if np.dot(np.array(P_BY["L5"]["pts"][1][:2]) - l5, n) < 0: n = -n          # L5 가 나가는 쪽
    xy = p0[:2] + d * (P_BY["L5"]["w"] / 2 + 0.45) + n * (w / 2 - 0.3)
    out.append(place("postbox_round", "c1_02", np.r_[xy, p0[2]], -(n - d * 0.4) / np.linalg.norm(n - d * 0.4),
                     "상점길·横丁(L5) 모퉁이 가장자리, 투입구가 모퉁이 쪽(두 길에서 보임). 5장 c5_02(투입구 톡톡)·끝 장 사진에서 다시 씀"))
    # 새 배수구 뚜껑: K@222 길 가운데, 긴 쪽이 길을 가로지름
    t = path_near("K", np.array([222.0, 73.84])); p_, d = path_at("K", t)
    out.append(place("drain_grate_new", "c1_03", p_, np.array([-d[1], d[0]]), "길 가운데 평평하게(윗면 = 길 높이). 긴 쪽이 길을 가로지름"))
    # 맨홀 + 웅덩이: L5@0.4
    p_, d = path_at("L5", 0.4)
    out.append(place("manhole_hero", "c2_07", p_, d, "横丁 가운데(윗면 = 길 높이). 근처 블록아웃 맨홀과 겹치면 그걸 지움"))
    out.append(place("water_puddle", "c2_07", np.r_[p_[:2] + d * 0.2, p_[2]], d, "맨홀 위에 겹쳐 빗물 고인 것"))
    # 물길 철망(2036): U1 입구
    p_, d = path_at("U1", 0.0)
    out.append(place("fence_mesh_kasen", "c6_06", np.r_[p_[:2] + d * 0.4, p_[2]], -d, "U1 입구 0.4 m 안, 앞(표지)이 바깥 쪽. 2036(6장)에만 켬"))
    # 사진관 셔터 종이·쇼윈도
    k = near_pt("K", np.array(B_BY["H_PHOTO"]["poly"]).mean(0))
    m, n, L, e = facade("H_PHOTO", k); z0 = B_BY["H_PHOTO"]["z0"]
    out.append(place("paper_kyugyo", "c1_04", np.r_[m + n * 0.06 - e * 0.35, z0 + 1.25], n, "셔터 면(설계 셔터 위치에 맞춰 바깥 0.06 m). 1장·6장"))
    out.append(place("paper_urimono", "c1_04", np.r_[m + n * 0.06 + e * 0.3, z0 + 1.15], n, "休業中 옆"))
    out.append(place("wedding_frame_easel", "c4_07", np.r_[m - n * 0.5 + e * 1.6, z0 + 0.6], n, "쇼윈도 안 진열대 위(높이는 진열대에 맞춤). 2026(4장)만"))
    out.append(place("board_window_inner", "c6_12", np.r_[m - n * 0.3 + e * 1.6, z0 + 0.2], n, "2036(6장)만. 쇼윈도 유리 바로 안"))
    # 2036 아파트 T2: 길 쪽 면 창마다 합판(층마다)
    near = np.array(P_BY["L12"]["pts"])[:, :2]; T2c = np.array(B_BY["T2"]["poly"]).mean(0)
    tgt = near[np.argmin(np.linalg.norm(near - T2c, axis=1))]
    m, n, L, e = facade("T2", tgt); b = B_BY["T2"]; fh = (b["top"] - b["z0"]) / max(b["floors"], 1)
    k = 0
    for f in range(b["floors"]):
        for u in np.arange(-L / 2 + 1.4, L / 2 - 1.0, 2.6):
            nm = "board_kaitai" if (k % 3 == 0) else "board_plain"; k += 1
            out.append(place(nm, "c6_08", np.r_[m + e * u + n * 0.05, b["z0"] + f * fh + 0.85], n, f"T2 {f + 1}층 창(블록아웃 창 자리에 맞춰 옮길 것)"))
    out.append(place("notice_kaitai", "c6_08", np.r_[m + n * 1.2, b["z0"]], n, "T2 입구 앞"))
    # X4 를 막는 물치(2036)
    p_, d = path_at("X4", 0.0)
    out.append(place("storage_shed", "c6_08", np.r_[p_[:2] + d * 0.6, p_[2]], -d, "X4 들머리 0.6 m 안(앞이 바깥). 2036만. 틈이 다 막히는지 확인"))
    # 찻집 T10: 길(SANDO 쪽 계단길) 면
    tc = np.array(B_BY["T10"]["poly"]).mean(0); best = None
    for pid in P_BY:
        pts = np.array(P_BY[pid]["pts"])[:, :2]; dd = np.min(np.linalg.norm(pts - tc, axis=1))
        if best is None or dd < best[0]: best = (dd, pid, pts[np.argmin(np.linalg.norm(pts - tc, axis=1))])
    m, n, L, e = facade("T10", best[2]); z0 = B_BY["T10"]["z0"]
    out.append(place("kakigori_flag", "c4_03", np.r_[m + n * 0.7 - e * 1.2, z0 + 2.5], n, f"처마 밑(가까운 길 {best[1]}). 2026(4장)만"))
    out.append(place("paper_tenant", "c6_04", np.r_[m + n * 0.03 - e * 1.2, z0 + 1.2], n, "2036(6장): 깃발 자리 유리문에"))
    out.append(place("vending_machine", "c4_03", np.r_[m + n * 0.45 + e * (L / 2 - 0.8), z0], n, "찻집 옆 처마 밑. 바닥 높이 맞출 것"))
    # 체육관 접수대·현수막
    gym = B_BY["SCH_GYM"]; gc = np.array(gym["poly"]).mean(0); gate = np.array(NODES["正門"][:2])
    m, n, L, e = facade("SCH_GYM", gate)
    out.append(place("reception_table", "c1_05", np.r_[m + n * 2.0, gym["z0"]], n, "체육관 입구 앞, 천 늘어진 앞면이 바깥(손님 쪽). 6장 c6_01 에도"))
    out.append(place("umbrella_stand_lost", "c6_01", np.r_[m + n * 2.0 + e * 1.3, gym["z0"]], n, "접수대 옆. 6장만"))
    out.append(place("banner_school", "c1_05", np.r_[gate[0], gate[1], NODES["正門"][2] + 1.6], (0, -1), "교문 위·담에 묶어 맴(방향은 교문 바깥 쪽으로 돌릴 것)"))
    # 노점: 참배 계단 아래(SC 쪽)
    p_, d = path_at("SANDO", 1.0); xy, face, c = roadside("SANDO", 0.97, 1.0, extra=0.6)
    out.append(place("yatai_stall", "c4_04", xy, face, "계단 아래 길가. 4장 불꽃 날만"))
    # 덧문: 빈집 T9 마당
    m, n, L, e = facade("T9", np.array(NODES.get("SB:t9_1f", [114, 160])[:2]) + np.array([0, -8]))
    out.append(place("amado_fallen", "c3_13", np.r_[m + n * 1.2, B_BY["T9"]["z0"]], n, "빈집 마당 풀 속에 눕혀"))
    # 霧屋: 뒷문 자물쇠, 앞문 종
    km = NODES["M1:kiri_back"]
    out.append(place("padlock_new", "c6_07", [km[0], km[1] - 0.1, km[2] + 1.0], (0, -1), "뒷문 고리에. 2036만"))
    m, n, L, e = facade("T7", near_pt("PLAZA", np.array(B_BY["T7"]["poly"]).mean(0)))
    out.append(place("door_bell", "c6_07", np.r_[m - n * 0.05, B_BY["T7"]["z0"] + 2.1], n, "앞문 안쪽 위(문짝 열리면 닿는 자리). 霧屋 앞문 자리 확정 뒤 옮김"))
    out.append(place("kiriya_counter", "c3_09", np.r_[m - n * 2.0, B_BY["T7"]["z0"]], n, "霧屋 안(반지하) — 안 꾸밈 자리 정하면 옮김"))
    # 측구 위 장면 소품은 측구 밖으로 밀어냄(가장 가까운 측구 중심선에서 멀어지는 쪽으로)
    for it in out:
        r_ = PROP_RAD.get(it["prop"])
        if r_ is None: continue
        xy = np.array(it["xyz_m"][:2], float)
        for _k in range(40):
            dd = drain_dist(xy)
            if dd > r_: break
            P_, half, _ = min(DRAINS, key=lambda D_: _segdist(xy, D_[0]) - D_[1])
            a_, b_ = P_[:-1], P_[1:]; ab = b_ - a_; L2 = np.maximum((ab ** 2).sum(1), 1e-9)
            tt = np.clip(((xy - a_) * ab).sum(1) / L2, 0, 1); C = a_ + ab * tt[:, None]; i = int(np.argmin(np.linalg.norm(C - xy, axis=1)))
            nv = xy - C[i]; nv = nv / max(np.linalg.norm(nv), 1e-9)
            xy = xy + nv * (r_ - dd + 0.02)
        if not np.allclose(xy, it["xyz_m"][:2]):
            z = it["xyz_m"][2]; it.update(place(it["prop"], it["scene"], np.r_[xy, z], (0, 0), it["note"] + " (측구 피해 옮김)"), yaw_ue=it["yaw_ue"])
    st, rows = street_placements(); out += st
    out.append(place("kiriya_ledger", "c5_03", np.r_[m - n * 2.0 - e * 0.5, B_BY["T7"]["z0"] + 0.96], n, "카운터 위(펼친 채, 덮지 않음). 2036 에도 같은 페이지"))
    return out


# ===================================================================== 확인용 렌더(소프트웨어)
def render(prop_, size=256, yaw=-35, pitch=22):
    A = prop_.arrays()
    lo, hi = prop_.bounds(); ctr = (lo + hi) / 2; ext = float(np.max(hi - lo)) or 1.0
    a, b = math.radians(yaw), math.radians(pitch)
    R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    Rx = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    M = Rx @ R
    img = np.full((size, size, 3), 236.0); zb = np.full((size, size), -1e9)
    L = np.array([0.4, -0.6, 0.7]); L /= np.linalg.norm(L)
    order = sorted(A.items(), key=lambda kv: prop_.mats.get(kv[0], {}).get("alpha", 1.0) < 1.0)
    for mname, (P, N, UV, F) in order:
        Md = prop_.mats.get(mname, dict(color=(0.6, 0.6, 0.6), tex=None, alpha=1.0, emit=None, mask=False))
        Q = (M @ (P - ctr).T).T                     # x 오른쪽, y 깊이(+ = 멀리), z 위
        sx = (Q[:, 0] / ext * 0.85 + 0.5) * size; sy = (0.5 - Q[:, 2] / ext * 0.85) * size; dep = -Q[:, 1]
        tex = np.asarray(Md["tex"].convert("RGBA"), float) / 255 if Md["tex"] is not None else None
        col = np.array(Md["color"]); al = Md["alpha"]
        for f in F:
            x0, y0 = sx[f], sy[f]
            xmin, xmax = int(max(0, np.floor(x0.min()))), int(min(size - 1, np.ceil(x0.max())))
            ymin, ymax = int(max(0, np.floor(y0.min()))), int(min(size - 1, np.ceil(y0.max())))
            if xmin > xmax or ymin > ymax: continue
            den = (y0[1] - y0[2]) * (x0[0] - x0[2]) + (x0[2] - x0[1]) * (y0[0] - y0[2])
            if abs(den) < 1e-9: continue
            gx, gy = np.meshgrid(np.arange(xmin, xmax + 1) + 0.5, np.arange(ymin, ymax + 1) + 0.5)
            w0 = ((y0[1] - y0[2]) * (gx - x0[2]) + (x0[2] - x0[1]) * (gy - y0[2])) / den
            w1 = ((y0[2] - y0[0]) * (gx - x0[2]) + (x0[0] - x0[2]) * (gy - y0[2])) / den
            w2 = 1 - w0 - w1
            ins = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4)
            if not ins.any(): continue
            z = w0 * dep[f[0]] + w1 * dep[f[1]] + w2 * dep[f[2]]
            sub = zb[ymin:ymax + 1, xmin:xmax + 1]
            ok = ins & (z > sub)
            if not ok.any(): continue
            n = N[f].mean(0); n = M @ n; sh = 0.35 + 0.65 * abs(float(np.dot(n, M @ L)))
            if tex is not None:
                u = w0 * UV[f[0], 0] + w1 * UV[f[1], 0] + w2 * UV[f[2], 0]; v = w0 * UV[f[0], 1] + w1 * UV[f[1], 1] + w2 * UV[f[2], 1]
                th, tw = tex.shape[:2]
                tx = (np.mod(u, 1.0) * (tw - 1)).astype(int); ty = (np.mod(v, 1.0) * (th - 1)).astype(int)
                c = tex[ty, tx, :3] * col; ta = tex[ty, tx, 3]
                if Md["mask"]: ok = ok & (ta > 0.5)
            else:
                c = np.broadcast_to(col, ok.shape + (3,))
            c = c * (1.0 if Md["emit"] else sh)
            reg = img[ymin:ymax + 1, xmin:xmax + 1]
            if al < 1.0:
                reg[ok] = reg[ok] * (1 - al) + c[ok] * 255 * al
            else:
                reg[ok] = c[ok] * 255; sub[ok] = z[ok]
    return Image.fromarray(img.clip(0, 255).astype(np.uint8))


FAB_ONLY = [  # 장면표에 나오지만 여기서 안 만든 것: Fab(퀵셀)으로 충분하거나 언리얼 쪽 일
    ("화분 여럿(c2_07 마당 틈)", "Fab: quixel flower pot / plant pot + 기존 식물 kit", "c2_07, c6_06"),
    ("골판지 상자·나무 상자(방공호 짐)", "Fab: quixel cardboard box / wooden crate", "c1_09, c3_12"),
    ("텃밭 비닐·지주(c3_13)", "Fab: quixel plastic sheet + 기존 식물 kit", "c3_13"),
    ("벽 이끼 손자국·유리 손자국", "데칼 재질(언리얼, Fab 이끼 표면 재질로)", "c2_08, c6_03, c4_07"),
    ("빗물 고인 길·젖은 셰이더·인화지 번짐", "언리얼 재질·셰이더", "c5_08, c7_05"),
    ("NPC(다카노·소마·주인·할머니 등)", "인물 — 이 작업 범위 밖", "-"),
]


def write_readme(man):
    L = ["# 장면 소품 v10 (자동 생성 — `python3 tools/mesh/make_props.py`)", "",
         "장면표(`docs/story/scenes_v10.json`)에 나오는데 지도에 없던 소품. 블렌더 없이 코드로 만든 저폴리 glb(그림은 glb 안에).",
         "간판·종이 글은 전부 지어낸 것(朝霧 = 게임 속 마을). 실존 상표·로고 없음.", "",
         "- 언리얼로: `python3 tools/ue/uemcp.py py tools/ue/live/props_import.py` → `/Game/Props/`, 나니트 끔, 배치표대로 놓고 태그 `scene:<id>`.",
         "- 원점 = 바닥 가운데, 앞면 = 언리얼 +Y(배치표 yaw_ue 가 그 앞면 방향). 예외는 설명에 적음(종이·맨홀은 윗면/뒷면 원점 등).",
         "- 좌표는 지도에서 계산한 **대략값** — 맥에서 보고 옮길 것. 2026/2036 한쪽에만 나오는 건 설명에 적음.", "",
         "| 소품 | 장면 | 삼각형 | KB | 크기(m) | Fab 로 바꿔도 되나 | 설명 |", "|---|---|---|---|---|---|---|"]
    for n, v in man["props"].items():
        fab = ("되면 바꿈: `%s`" % v["fab"]) if v["fab"] else "직접 만든 것만(일본 특유·글자·이야기)"
        L.append("| `%s` | %s | %d | %.0f | %s | %s | %s |" % (n, " ".join(v["scenes"]), v["tris"], v["kb"], "×".join("%.2f" % x for x in v["size_m"]), fab, v["why"]))
    L += ["", "## 배치(장면 id → 소품)", "", "| 장면 | 소품 | 설계 좌표(m) | 언리얼 cm | yaw | 메모 |", "|---|---|---|---|---|---|"]
    for p_ in sorted(man["place"], key=lambda q: q["scene"]):
        L.append("| %s | `%s` | %s | %s | %s | %s |" % (p_["scene"], p_["prop"], p_["xyz_m"], p_["ue_cm"], p_["yaw_ue"], p_["note"]))
    L += ["", "## 방 기준 배치(지학실·준비실 암실·방공호)", "",
          "방 좌표(m): 원점 = 방 바닥 가운데, +y = 창 쪽 벽(방공호는 안쪽 끝), x = 창을 보고 오른쪽. yaw = 앞면 방향(0 = -y, 90 = +x, 180 = +y, -90 = -x).",
          "맥: `PROPS_ROOM=jigaku PROPS_ROOM_AT=\"X,Y,Z,yaw\" python3 tools/ue/uemcp.py py tools/ue/live/props_import.py` (방 원점 언리얼 cm, 방 yaw). 방 크기가 다르면 벽 붙는 것만 옮기면 됨.", ""]
    for rk, r in man["rooms"].items():
        L += ["### %s `%s` — 가정한 크기 %s m" % (r["name"], rk, "×".join(str(v) for v in r["size"])), "", r["frame"], "", "| 소품 | x | y | z | yaw | 메모 |", "|---|---|---|---|---|---|"]
        L += ["| `%s` | %s | %s | %s | %s | %s |" % (i["prop"], i["x"], i["y"], i["z"], i["yaw"], i["note"]) for i in r["items"]]
        L += [""]
    L += ["", "어디에도 안 놓은 것(손에 드는 것·장면 연출용): `film_canister`·`notebook_shiori`·`key_yellow_tag`·`promise_cards`·`bottle_developer` 등 낱병·우산(펼침)·`busstop_bench`·`water_puddle` 여분.", "",
          "## 여기서 안 만든 것", "", "| 무엇 | 어떻게 | 장면 |", "|---|---|---|"]
    L += ["| %s | %s | %s |" % r for r in FAB_ONLY]
    open(os.path.join(OUT, "README.md"), "w").write("\n".join(L) + "\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    sheet = "--sheet" in sys.argv and sys.argv[sys.argv.index("--sheet") + 1]
    only = os.environ.get("PROPS_ONLY", "").split(",") if os.environ.get("PROPS_ONLY") else None
    info, tiles = {}, []
    for name, (fn, meta) in PROPS.items():
        if only and name not in only: continue
        p = Prop("SM_P_" + name); fn(p)
        path = os.path.join(OUT, "SM_P_%s.glb" % name)
        nbytes = p.write_glb(path)
        lo, hi = p.bounds()
        info[name] = dict(file="game/assets/props/SM_P_%s.glb" % name, tris=int(p.tris()), kb=round(nbytes / 1024, 1),
                          size_m=[round(float(v), 3) for v in hi - lo], **meta)
        print(f"{name:24s} tris {p.tris():6d}  {nbytes / 1024:7.1f} KB  size {np.round(hi - lo, 2)}")
        if sheet:
            t = render(p); ImageDraw.Draw(t).text((4, 4), name, font=font(13), fill=(20, 20, 20)); tiles.append(t)
    if only: return
    man = dict(_="장면 소품 배치표 — tools/mesh/make_props.py 가 만듦. 좌표는 지도(world_v10.json)에서 계산한 대략값: 맥에서 보고 조금씩 옮길 것. "
                 "ue_cm = 언리얼 위치(cm), yaw_ue = 소품 앞면(로컬 -y = 언리얼 +Y)이 향하는 yaw. year: 2026/2036 장면에 따라 켜고 끔.",
               props=info, place=placements(),
               rooms={k: dict(v, items=[dict(prop=a, x=b, y=c, z=d, yaw=e, note=f) for (a, b, c, d, e, f) in v["items"]]) for k, v in ROOMS.items()})
    w = street_wires(STREET_NET); nb = w.write_glb(os.path.join(OUT, "SM_P_street_wires.glb"))
    man["props"]["street_wires"] = dict(file="game/assets/props/SM_P_street_wires.glb", tris=int(w.tris()), kb=round(nb / 1024, 1), size_m=[0, 0, 0],
                                        scenes=["street"], fab=None, why="전봇대 사이 전선 + 갈림길 분기선 + 집 인입선(지도 좌표 그대로 — 원점 [0,0,0]·yaw 0 에 하나만 놓음). 전봇대를 옮기면 다시 만들 것.", note="")
    man["place"].append(place("street_wires", "street", [0.0, 0.0, 0.0], (0, -1), "지도 원점에 하나(땅 높이 맞춤 안 함)"))
    print("street_wires tris", w.tris())
    bad = [i["prop"] for r in man["rooms"].values() for i in r["items"] if i["prop"] not in info]
    assert not bad, bad
    json.dump(man, open(os.path.join(OUT, "props_v10.json"), "w"), ensure_ascii=False, indent=1)
    write_readme(man)
    print("props", len(info), "places", len(man["place"]), "total KB", round(sum(v["kb"] for v in info.values()), 1))
    if sheet and tiles:
        cols = 7; rows = (len(tiles) + cols - 1) // cols
        S = Image.new("RGB", (cols * 256, rows * 256), "white")
        for i, t in enumerate(tiles): S.paste(t, ((i % cols) * 256, (i // cols) * 256))
        S.save(sheet); print("sheet", sheet)


if __name__ == "__main__":
    main()
