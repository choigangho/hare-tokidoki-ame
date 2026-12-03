# 신사·사찰 구역 (hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 1) 朝霧神社 (鎮守の杜, x -144..-114, z 58..108): 鎮守の石段 참배로 + 도리이 3개(돌1·주홍2) + 석등 + 코마이누 +
#    계단 중간 전망대(마을 조망) + 상단 참배 계단 + 경내(배전·본전·천목·가쓰오기·새전함·시메나와·데미즈야·사무소·에마걸이·신목·삼나무 숲).
# 2) 湧水・水神 (-58.2, 74.0): 서쪽 골짜기 샘터 작은 수신 사당 + 작은 도리이.
# 3) 朝霧寺 (台地の突端): 山門(-13.0, -40.5, 걸어서 통과) + 本堂(-14.0, -52.0) + 崖際 墓地(14.0, -54.0).

SHR_RED = (0.86, 0.24, 0.14)
SHR_STN = (0.72, 0.70, 0.66)
SHR_WOD = (0.48, 0.36, 0.26)
SHR_DRK = (0.28, 0.21, 0.16)
SHR_STR = (0.86, 0.78, 0.54)    # 시메나와 짚 색


def _sh_cedar(x, z, y, h=14.0, rad=2.1, seed=0, sacred=False):
    """삼나무(杉): 곧은 갈색 기둥 + 원뿔형 짙은 녹색 층상 수관(신사 숲 특유 실루엣)."""
    rr = random.Random(seed)
    tr = 0.22 * (h / 12.0) * (1.8 if sacred else 1.0)
    cyl("bark", (x, y - 0.5, z), (0, 1, 0), h * 0.85, tr, tr * 0.28, n=8, col=(0.55, 0.42, 0.34))
    scol(x - tr, x + tr, y - 0.2, y + 2.5, z - tr, z + tr)
    if sacred:                                                                                  # 御神木: 굵은 짚 시메나와 + 시데
        for k_ in range(16):
            a0 = 2 * math.pi * k_ / 16; a1 = 2 * math.pi * (k_ + 1) / 16
            r_ = tr * 0.96 + 0.08
            p0 = Vector((x + math.cos(a0) * r_, y + 1.85, z + math.sin(a0) * r_))
            p1 = Vector((x + math.cos(a1) * r_, y + 1.85, z + math.sin(a1) * r_))
            cyl("cloth", p0, p1 - p0, (p1 - p0).length + 0.02, 0.09, n=6, col=SHR_STR)
        for k_ in range(6):
            a_ = 2 * math.pi * k_ / 6; r_ = tr + 0.12
            box("shoji", (x + math.cos(a_) * r_, y + 1.52, z + math.sin(a_) * r_), (0.14, 0.34, 0.015), rot(-a_ + math.pi / 2), (0.98, 0.98, 0.96))
    # 7단 겹친 침엽수 층상 수관(납작한 가지층 + 거친 윤곽으로 풍선 느낌 제거)
    tiers = 7
    for ti in range(tiers):
        f = ti / (tiers - 1)
        yy = y + h * (0.30 + f * 0.64)
        r_ = rad * (1.05 - f * 0.78) * rr.uniform(0.92, 1.08)
        bh = h * (0.105 - f * 0.03)
        blob("leaf", (x + rr.uniform(-0.14, 0.14), yy, z + rr.uniform(-0.14, 0.14)),
             (r_, bh, r_), sub=2, rough=0.38, seed=seed + ti * 7.3,
             colfn=leafcol((0.24, 0.41, 0.22), 0.24))


def _torii(x, z, y, yaw=0.0, w=3.6, h=4.2, stone=False, tablet=False):
    """明神鳥居: 기둥 2(기초석 포함) + 貫 + 島木·笠木(양끝 들림) + 額束 + 선택 현판."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    m = "stone_cut" if stone else "vermilion"
    col = SHR_STN if stone else (1.0, 1.0, 1.0)
    pr = 0.20 * (w / 3.6)
    for su in (-1, 1):
        # 기둥 기초석(亀腹)
        cyl("stone_cut" if stone else "metal_dark", F.P(su * w / 2, y - 0.2, 0), (0, 1, 0), 0.72, pr * 1.38, pr * 1.12, n=12,
            col=(0.45, 0.44, 0.42) if stone else (0.14, 0.14, 0.15))
        cyl(m, F.P(su * w / 2, y + 0.48, 0), (-F.t[0] * su * 0.03, 1.0, -F.t[1] * su * 0.03), h - 0.5, pr, pr * 0.86, n=12, col=col)
        hcol(F, su * w / 2 - pr * 1.2, su * w / 2 + pr * 1.2, -pr * 1.2, pr * 1.2, y - 0.3, y + h)
    # 貫(아래 가로보) + 島木 + 笠木(위 지붕보, 양끝 살짝 들림)
    fb(F, m, 0, y + h * 0.78, 0, w * 1.34, 0.22, 0.18, col)
    fb(F, m, 0, y + h * 0.94, 0, w * 1.44, 0.22, 0.26, col)
    fb(F, "stone_cut" if stone else "metal_dark", 0, y + h * 1.01, 0, w * 1.54, 0.14, 0.34,
       (0.62, 0.60, 0.56) if stone else (0.14, 0.14, 0.15))
    for su in (-1, 1):                                                                          # 양끝 젖힌 笠木 날개
        box("stone_cut" if stone else "metal_dark", F.P(su * w * 0.78, y + h * 1.05, 0), (0.42, 0.14, 0.34),
            F.r @ Matrix.Rotation(su * 0.28, 3, 'Z'),
            (0.62, 0.60, 0.56) if stone else (0.14, 0.14, 0.15))
    fb(F, m, 0, y + h * 0.86, 0, 0.22, h * 0.16, 0.20, col)                                     # 額束
    if tablet:
        fb(F, "wood_dark", 0, y + h * 0.86, 0.14, 0.72, 0.46, 0.06, (0.16, 0.12, 0.10))
        decal("hero", F.P(0, y + h * 0.86, 0.175), 0.66, 0.22, rot(F.yaw), 28)                  # 朝霧神社 현판


def _stone_lantern(x, z, y, lit=False):
    """이끼 낀 석등(石灯籠): 기단 + 간주 + 화대 + 화구 + 삿갓 지붕 + 보주."""
    c = (0.70, 0.70, 0.64)
    box("stone_cut", (x, y + 0.12, z), (0.64, 0.24, 0.64), None, c)
    cyl("stone_cut", (x, y + 0.24, z), (0, 1, 0), 0.88, 0.13, 0.11, n=8, col=c)
    box("stone_cut", (x, y + 1.18, z), (0.46, 0.12, 0.46), None, c)
    box("lamp" if lit else "shoji", (x, y + 1.42, z), (0.30, 0.34, 0.30), None, (1.0, 0.86, 0.58) if lit else (0.85, 0.82, 0.74))
    for dx in (-0.15, 0.15):
        for dz in (-0.15, 0.15): box("stone_cut", (x + dx, y + 1.42, z + dz), (0.06, 0.36, 0.06), None, c)
    cyl("stone_cut", (x, y + 1.60, z), (0, 1, 0), 0.26, 0.44, 0.08, n=6, col=(0.64, 0.64, 0.58))
    cyl("stone_cut", (x, y + 1.86, z), (0, 1, 0), 0.14, 0.08, 0.02, n=6, col=c)
    scol(x - 0.32, x + 0.32, y - 0.1, y + 1.9, z - 0.32, z + 0.32)
    if lit:
        HERO_LIGHTS.append(dict(pos=[x, y + 1.42, z], color="#ffcf88", range=5.5, energy=0.75, shadow=False))


def _komainu(x, z, y, yaw=0.0):
    """코마이누(狛犬): 2단 화강석 대좌 + 앉은 석사자 실루엣."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    fb(F, "stone_cut", 0, y + 0.20, 0, 0.92, 0.40, 0.92, (0.68, 0.67, 0.63))
    fb(F, "stone_cut", 0, y + 0.72, 0, 0.72, 0.64, 0.72, (0.74, 0.73, 0.69))
    fb(F, "stone_cut", 0, y + 1.08, 0, 0.80, 0.10, 0.80, (0.70, 0.69, 0.65))
    # 앉은 몸통·앞다리·갈기 머리·꼬리
    blob("stone_cut", F.P(0, y + 1.42, -0.06), (0.22, 0.30, 0.30), sub=1, rough=0.18, seed=x, col=(0.76, 0.75, 0.71))
    blob("stone_cut", F.P(0, y + 1.76, 0.10), (0.21, 0.22, 0.22), sub=1, rough=0.22, seed=x + 3, col=(0.78, 0.77, 0.73))
    for su in (-0.12, 0.12):
        cyl("stone_cut", F.P(su, y + 1.12, 0.16), (0, 1, 0), 0.44, 0.065, 0.055, n=6, col=(0.76, 0.75, 0.71))
    blob("stone_cut", F.P(0, y + 1.56, -0.32), (0.12, 0.22, 0.10), sub=1, rough=0.2, seed=x + 9, col=(0.74, 0.73, 0.69))
    hcol(F, -0.46, 0.46, -0.46, 0.46, y - 0.1, y + 1.95)


def _sh_ramp(F, u0, u1, o0, o1, yl0, yl1, yt0, yt1, surf="concrete", axis="o"):
    """회전된 면 F 위 경사 충돌 상자(axis='o': o0→o1 경사, axis='u': u0→u1 경사)."""
    pts = []
    if axis == "o":
        for u in (u0, u1):
            for o, yl, yt in ((o0, yl0, yt0), (o1, yl1, yt1)):
                for yy in (yl, yt):
                    p = F.P(u, yy, o)
                    pts.append([round(float(p[0]), 4), round(float(p[1]), 4), round(float(p[2]), 4)])
    else:
        for o in (o0, o1):
            for u, yl, yt in ((u0, yl0, yt0), (u1, yl1, yt1)):
                for yy in (yl, yt):
                    p = F.P(u, yy, o)
                    pts.append([round(float(p[0]), 4), round(float(p[1]), 4), round(float(p[2]), 4)])
    HERO_COL.append(dict(p=pts, s=surf))


# ------------------------------------------------------------------ 1. 朝霧神社 (북동향 확장 축제 경내 + 넓은 불꽃·야경 관람 돌계단)
def asagiri_shrine():
    """확장 朝霧神社: 중심 (-147, 97), 정면 북동향 35° (fwd=(0.5736, -0.8192) — 宿場·朝霧駅·朝霧川 불꽃놀이 방향!).
    - 넓은 5.6m 3단 돌계단(o=41.5 → 10.0, y=13.3 → 26.5): 사람들이 나란히 앉아 야경·불꽃놀이를 바라보는 열린 시야!
    - 확장 축제 경내(42m × 26m, u=-21..+21, o=-16..+10, y=26.5): 양쪽 12×14m 축제 노점 예정 마당(祭り露店予定地) 확보!
    - 拝殿·本殿(千木/鰹木)·手水舎(shrine_tap)·絵馬掛け·社務所(授与所·おみくじ)·御神木·삼나무 숲(북동 시야는 완전히 비움!)."""
    FS = mkface((-147.0, 97.0), (0.5736, -0.8192), 1.0)                                         # +o = 북동(마을·불꽃), +u = 북서(좌)
    YP = 26.50                                                                                  # 확장 경내 평탄면 높이

    # ---- A. 참배로 입구(o = 40.6, (-123.7, 63.7), y ≈ 13.4): 돌 一の鳥居 + 社号標 + 유래판 + 석등 한 쌍
    p_ent = FS.P(0, 0, 41.2); y0 = hg(p_ent[0], p_ent[2])
    p_t1 = FS.P(0, 0, 40.6)
    _torii(p_t1[0], p_t1[2], hg(p_t1[0], p_t1[2]), yaw=FS.yaw, w=4.6, h=4.9, stone=True, tablet=False)  # 큰 돌 一の鳥居(북동향)
    # 社号標(세로 돌비석 '朝霧神社', 입구 우측 SE)
    ps = FS.P(-4.2, 0, 43.0); spy = hg(ps[0], ps[2])
    fb(FS, "stone_cut", -4.2, spy + 0.18, 43.0, 0.78, 0.36, 0.78, SHR_STN)
    fb(FS, "stone_cut", -4.2, spy + 1.42, 43.0, 0.42, 2.15, 0.42, (0.78, 0.77, 0.73))
    dsub(FS.P(-4.2, spy + 1.46, 43.22), 0.34, 1.50, rot(FS.yaw), 29, 0)
    hcol(FS, -4.6, -3.8, 42.6, 43.4, spy - 0.1, spy + 2.5)
    # 유래 안내판(입구 좌측 NW)
    pn = FS.P(4.4, 0, 42.8); nby = hg(pn[0], pn[2])
    for du in (-0.78, 0.78): fb(FS, "wood_dark", 4.4 + du, nby + 1.05, 42.8, 0.09, 2.1, 0.09)
    fb(FS, "wood_dark", 4.4, nby + 1.44, 42.8, 1.78, 0.80, 0.06)
    decal("hero", FS.P(4.4, nby + 1.44, 42.84), 1.65, 0.44, rot(FS.yaw), 30)                    # 由緒・参拝案内
    fb(FS, "roof_tile", 4.4, nby + 2.00, 42.8, 2.0, 0.08, 0.56, rx=-0.24)
    hcol(FS, 3.4, 5.4, 42.5, 43.1, nby - 0.1, nby + 2.1)
    for su in (-3.4, 3.4):
        pl = FS.P(su, 0, 40.2); _stone_lantern(pl[0], pl[2], hg(pl[0], pl[2]), lit=True)

    # ---- B. 넓은 북동향 불꽃·야경 관람 돌계단(폭 5.6m, u=-2.8..+2.8, 3단 계단 + 2단 踊り場, o=41.2 → 10.0, y=13.3 → 26.5)
    # 하단 접속판(o=41.2..43.2) → 1줄기(41.2→32.2, y0→17.7) → 1참(32.2→29.2, 17.7, 二の鳥居!) →
    # 2줄기(29.2→20.6, 17.7→22.1) → 2참(20.6→17.8, 22.1, 야경 관람 넓은 참!) → 3줄기(17.8→10.0, 22.1→26.5)
    SW_H = 2.85                                                                                 # 계단 반폭(총 5.7m — 여럿이 나란히 앉음!)
    y_l0 = y0 + 0.05; y_l1 = 17.70; y_l2 = 22.10; y_l3 = YP
    # 입구 접속 경사로
    p_b0 = FS.P(0, 0, 43.2); yb_e = hg(p_b0[0], p_b0[2])
    fb(FS, "stone_cut", 0, (yb_e - 0.4 + y_l0) / 2, 42.2, SW_H * 2, y_l0 - yb_e + 0.4, 2.1, (0.76, 0.74, 0.70))
    _sh_ramp(FS, -SW_H, SW_H, 41.2, 43.2, yb_e - 0.4, yb_e - 0.4, y_l0, yb_e + 0.04, "concrete")
    flights = [
        (41.2, 32.2, y_l0, y_l1, 22),
        (29.2, 20.6, y_l1, y_l2, 22),
        (17.8, 10.0, y_l2, y_l3, 22),
    ]
    for oa, ob, ya, yb_, nst in flights:
        do = (ob - oa) / nst; dy = (yb_ - ya) / nst
        for k_ in range(nst):
            o0_ = oa + k_ * do; o1_ = o0_ + do; yt = ya + (k_ + 1) * dy
            fb(FS, "stone_cut", 0, yt - 0.55, (o0_ + o1_) / 2, SW_H * 2, 1.10, abs(do) + 0.05, (0.76, 0.74, 0.70))
            for su in (-1, 1):                                                                  # 양쪽 낮은 돌 턱
                fb(FS, "stone", su * (SW_H + 0.28), yt - 0.45, (o0_ + o1_) / 2, 0.56, 1.48, abs(do) + 0.05, (0.64, 0.63, 0.58))
        _sh_ramp(FS, -SW_H, SW_H, ob, oa, yb_ - 0.6, ya - 0.6, yb_ + 0.02, ya + 0.02, "concrete")
        for su in (-1, 1):
            _sh_ramp(FS, su * (SW_H + 0.02), su * (SW_H + 0.56), ob, oa, yb_ - 0.6, ya - 0.6, yb_ + 0.34, ya + 0.34)
    # 2개 踊り場(중간 참: 1참 o=29.2..32.2, 2참 o=17.8..20.6)
    for (o0_, o1_, yl_, w_pad) in ((29.2, 32.2, y_l1, SW_H * 2 + 1.2), (17.8, 20.6, y_l2, SW_H * 2 + 2.4)):
        fb(FS, "stone_cut", 0, yl_ - 1.2, (o0_ + o1_) / 2, w_pad, 2.4, o1_ - o0_ + 0.1, (0.75, 0.73, 0.69))
        hcol(FS, -w_pad / 2, w_pad / 2, o0_, o1_, yl_ - 1.2, yl_ + 0.02, "concrete")
    # 二の鳥居(1참 o=30.6, y=17.7) + 2참 야경 관람 석등 + 三の鳥居(경내 입구 o=10.2, y=26.5, 현판!)
    p_t2 = FS.P(0, 0, 30.6); _torii(p_t2[0], p_t2[2], y_l1, yaw=FS.yaw, w=4.6, h=4.7, stone=False, tablet=False)
    for su in (-3.6, 3.6):
        p1 = FS.P(su, 0, 31.0); _stone_lantern(p1[0], p1[2], y_l1, lit=True)
        p2 = FS.P(su, 0, 19.2); _stone_lantern(p2[0], p2[2], y_l2, lit=True)
    p_t3 = FS.P(0, 0, 10.2); _torii(p_t3[0], p_t3[2], YP, yaw=FS.yaw, w=4.8, h=4.9, stone=False, tablet=True)

    # ---- C. 확장 축제 경내 평탄면(境内, 42m × 26m: u=-21..+21, o=-16..+10, y=26.5) + 석축 기단 + 玉垣 + 축제 提灯 기둥!
    fb(FS, "stone", 0, (19.5 + YP - 0.05) / 2, -3.0, 42.4, YP - 19.55, 26.4, (0.64, 0.63, 0.58))  # 옹벽 기단
    fb(FS, "gravel", 0, YP - 0.02, -3.0, 42.0, 0.06, 26.0, (0.83, 0.81, 0.76))                    # 넓은 자갈 축제 마당
    hcol(FS, -21.2, 21.2, -16.2, 10.2, 19.5, YP + 0.02, "concrete")
    # 중앙 참배 화강석 석판(石畳, o = -6.0..+10.0) + 좌우 노점 마당 진입 가로 석판
    for k_ in range(14):
        fb(FS, "stone_cut", 0, YP + 0.02, 9.6 - k_ * 1.12, 3.2, 0.04, 1.02, (0.80, 0.79, 0.75))
    for k_ in range(14):
        fb(FS, "stone_cut", -18.5 + k_ * 2.85, YP + 0.02, 4.8, 2.5, 0.04, 1.6, (0.79, 0.78, 0.74))
    # 북동 벼랑 끝 돌 울타리(玉垣, o = +9.85, 계단 입구 u = -3.0..+3.0 열림!)
    for ua, ub in ((-20.8, -3.1), (3.1, 20.8)):
        um = (ua + ub) / 2; ul = ub - ua
        fb(FS, "stone_cut", um, YP + 0.12, 9.85, ul, 0.24, 0.30, SHR_STN)
        fb(FS, "stone_cut", um, YP + 0.84, 9.85, ul, 0.12, 0.16, SHR_STN)
        for pu in np.arange(ua, ub + 0.01, 1.6):
            fb(FS, "stone_cut", pu, YP + 0.56, 9.85, 0.16, 0.76, 0.18, SHR_STN)
        hcol(FS, ua, ub, 9.65, 10.05, YP, YP + 0.98)
    # 코마이누 한 쌍 + 경내 입구 석등 + 축제 노점 구역(양쪽 12×14m 빈 마당 가장자리 나무 提灯 기둥 6쌍 — 노점은 추후 배치!)
    for su in (-3.6, 3.6):
        pk = FS.P(su, 0, 8.2); _komainu(pk[0], pk[2], YP, yaw=FS.yaw + (0.28 if su > 0 else -0.28))
        pl = FS.P(su * 1.15, 0, 9.1); _stone_lantern(pl[0], pl[2], YP, lit=True)
    for su_s in (-1, 1):
        for oo_f in (8.6, 2.0, -4.6):
            pf = FS.P(su_s * 19.6, YP, oo_f)
            cyl("wood_dark", (pf[0], YP, pf[2]), (0, 1, 0), 3.4, 0.07, n=6)
            cyl("lamp", (pf[0], YP + 2.85, pf[2]), (0, 1, 0), 0.36, 0.13, n=8, col=(1.0, 0.84, 0.56))
        HERO_LIGHTS.append(dict(pos=list(FS.P(su_s * 15.0, YP + 3.2, 2.5)), color="#ffd696", range=14.0, energy=0.9, shadow=False))

    # ---- D. 拝殿 + 本殿 (u = 0, o = -9.2, 북동향 +o 정면!)
    o_h = -9.2; yp = YP + 0.72; ye = yp + 3.45
    fb(FS, "stone_cut", 0, (YP - 0.1 + yp) / 2, o_h, 11.2, yp - YP + 0.1, 4.8, (0.72, 0.70, 0.66))
    hcol(FS, -5.6, 5.6, o_h - 2.4, o_h + 2.4, YP - 0.1, yp, "wood")
    for k_ in range(4):
        yt = YP + (yp - YP) * (k_ + 1) / 4; oo = o_h + 3.4 - k_ * 0.28
        fb(FS, "wood", 0, (YP + yt) / 2, oo, 3.6, yt - YP, 0.30, SHR_WOD)
    _sh_ramp(FS, -1.8, 1.8, o_h + 2.3, o_h + 3.55, YP - 0.1, YP - 0.1, yp, YP, "wood")
    fb(FS, "shikkui", 0, (yp + ye) / 2, o_h - 0.3, 10.2, ye - yp, 3.6, (0.94, 0.92, 0.87))
    hcol(FS, -5.1, 5.1, o_h - 2.1, o_h + 1.5, yp, ye)
    for pu in (-5.1, -2.55, -1.25, 1.25, 2.55, 5.1):
        fb(FS, "wood_dark", pu, (yp + ye) / 2, o_h + 1.50, 0.24, ye - yp, 0.18)
    for pu in (-5.2, -2.0, 2.0, 5.2):
        cyl("wood_dark", FS.P(pu, yp, o_h + 2.28), (0, 1, 0), ye - yp - 0.1, 0.12, n=10)
    fb(FS, "wood_dark", 0, yp + 1.25, o_h + 1.54, 2.5, 2.5, 0.08)                                # 중앙 격자문
    for du in np.linspace(-1.1, 1.1, 9):
        fb(FS, "wood", du, yp + 1.25, o_h + 1.58, 0.04, 2.2, 0.04, SHR_WOD)
    # 賽銭箱 + 鈴緒 + 注連縄 + 현판 '朝霧神社'
    fb(FS, "wood", 0, yp + 0.42, o_h + 1.95, 1.65, 0.84, 0.56, (0.52, 0.36, 0.22))
    hcol(FS, -0.84, 0.84, o_h + 1.65, o_h + 2.25, yp, yp + 0.86)
    cyl("cloth", FS.P(0, yp + 1.05, o_h + 1.98), (0, 1, 0), 1.95, 0.048, n=8, col=(0.88, 0.26, 0.22))
    blob("metal_light", FS.P(0, yp + 3.00, o_h + 1.98), (0.15, 0.15, 0.15), sub=1, rough=0.05, col=(0.86, 0.74, 0.34))
    for k_ in range(8):
        u0_ = -1.9 + k_ * 3.8 / 8; u1_ = u0_ + 3.8 / 8
        t_ = abs((k_ + 0.5) / 4.0 - 1.0); rad_ = 0.15 * (1.0 - 0.55 * t_)
        sag0 = 0.18 * (1 - ((k_ / 4.0 - 1.0) ** 2)); sag1 = 0.18 * (1 - (((k_ + 1) / 4.0 - 1.0) ** 2))
        p0 = Vector(FS.P(u0_, yp + 2.86 - sag0, o_h + 2.28)); p1 = Vector(FS.P(u1_, yp + 2.86 - sag1, o_h + 2.28))
        cyl("cloth", p0, p1 - p0, (p1 - p0).length + 0.02, rad_, n=8, col=SHR_STR)
    for k_ in range(5):
        fb(FS, "shoji", -1.4 + k_ * 0.7, yp + 2.52, o_h + 2.28, 0.12, 0.32, 0.02, (0.98, 0.98, 0.96))
    fb(FS, "wood_dark", 0, yp + 3.18, o_h + 2.30, 1.65, 0.42, 0.08)
    decal("hero", FS.P(0, yp + 3.18, o_h + 2.35), 1.56, 0.38, rot(FS.yaw), 28)
    for su in (-2.9, 2.9):
        cyl("lamp", FS.P(su, yp + 2.60, o_h + 2.20), (0, 1, 0), 0.40, 0.13, n=10, col=(1.0, 0.88, 0.62))
        HERO_LIGHTS.append(dict(pos=list(FS.P(su, yp + 2.4, o_h + 2.2)), color="#ffd28a", range=7.5, energy=1.1, shadow=False))
    hc_h = FS.P(0, 0, o_h + 0.2)
    roof_gable(hc_h[0], hc_h[2], 2.75, 5.7, ye, 0.46, 0.95, 0.65, FS.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    # 本殿 (뒤쪽 o = -13.2, 千木·鰹木)
    o_b = -13.2; byp = yp + 0.72; bye = byp + 3.85
    fb(FS, "stone_cut", 0, (YP + byp) / 2, o_b, 6.2, byp - YP, 3.6, SHR_STN)
    fb(FS, "wood_dark", 0, (byp + bye) / 2, o_b, 5.5, bye - byp, 3.0, SHR_DRK)
    hcol(FS, -3.1, 3.1, o_b - 1.8, o_b + 1.8, YP, bye)
    hc_b = FS.P(0, 0, o_b)
    ry_ = roof_gable(hc_b[0], hc_b[2], 1.7, 3.0, bye, 0.58, 0.72, 0.50, FS.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    for k_ in range(5):
        p0 = Vector(FS.P(-1.8 + k_ * 0.9, ry_ + 0.34, o_b - 0.52)); p1 = Vector(FS.P(-1.8 + k_ * 0.9, ry_ + 0.34, o_b + 0.52))
        cyl("wood_dark", p0, p1 - p0, (p1 - p0).length, 0.11, n=8, col=(0.35, 0.26, 0.18))
    for su in (-2.5, 2.5):
        for sd in (-1, 1):
            p0 = Vector(FS.P(su, ry_ - 0.25, o_b - sd * 0.65)); p1 = Vector(FS.P(su, ry_ + 1.10, o_b + sd * 0.70))
            cyl("wood_dark", p0, p1 - p0, (p1 - p0).length, 0.085, n=6, col=(0.38, 0.28, 0.20))

    # ---- E. 手水舎 (NW 쪽 u = +8.8, o = +4.2) + WaterTap + 絵馬掛け (u = +9.5, o = -0.8)
    tu, to = 8.8, 4.2
    for du in (-1.2, 1.2):
        for do in (-0.95, 0.95):
            pt = FS.P(tu + du, YP, to + do)
            cyl("stone_cut", pt, (0, 1, 0), 0.18, 0.16, n=8, col=SHR_STN)
            cyl("wood_dark", (pt[0], YP + 0.16, pt[2]), (0, 1, 0), 2.35, 0.09, n=8)
    hcol(FS, tu - 1.3, tu + 1.3, to - 1.05, to + 1.05, YP, YP + 2.5)
    ptc = FS.P(tu, 0, to)
    roof_gable(ptc[0], ptc[2], 1.25, 1.5, YP + 2.5, 0.45, 0.45, 0.35, FS.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    dsub(FS.P(tu - 1.36, YP + 2.32, to), 0.44, 0.44, rot(FS.yaw - math.pi / 2), 29, 3)           # 手水舎
    fb(FS, "stone_cut", tu, YP + 0.37, to, 1.6, 0.74, 0.96, (0.68, 0.67, 0.64))
    fb(FS, "water", tu, YP + 0.69, to, 1.32, 0.06, 0.70)
    p_bm0 = Vector(FS.P(tu - 0.82, YP + 0.96, to)); p_bm1 = Vector(FS.P(tu + 0.82, YP + 0.96, to))
    cyl("leaf", p_bm0, p_bm1 - p_bm0, (p_bm1 - p_bm0).length, 0.035, n=8, col=(0.45, 0.56, 0.32))
    _suse("tap", "shrine_tap", FS.P(tu, YP + 0.95, to), FS.t[0], FS.t[1], fall=0.26, state=True)
    # 絵馬掛け (u = +10.2, o = -1.2)
    eu, eo = 10.2, -1.2
    for do in (-1.1, 1.1): fb(FS, "wood_dark", eu, YP + 1.0, eo + do, 0.09, 2.0, 0.09)
    pec = FS.P(eu, 0, eo)
    roof_gable(pec[0], pec[2], 0.42, 1.3, YP + 2.0, 0.45, 0.25, 0.2, FS.yaw, "tin", rafters=False, gutter=False, wave_seg=0)
    rr = random.Random(808)
    for row_ in range(3):
        yy = YP + 0.78 + row_ * 0.36
        fb(FS, "wood_dark", eu, yy, eo, 0.04, 0.04, 2.15)
        for k_ in range(8):
            fb(FS, "wood", eu - 0.03, yy - 0.08, eo - 0.92 + k_ * 0.26, 0.015, 0.12, 0.16,
               (0.88 * rr.uniform(0.92, 1.05), 0.76 * rr.uniform(0.92, 1.05), 0.54))
    dsub(FS.P(eu - 0.06, YP + 1.82, eo), 0.36, 0.36, rot(FS.yaw - math.pi / 2), 31, 1)
    hcol(FS, eu - 0.25, eu + 0.25, eo - 1.2, eo + 1.2, YP, YP + 2.1)

    # ---- F. 社務所 (SE 쪽 u = -11.5, o = -7.2 — 축제 마당 앞쪽을 넓게 비움!)
    ou, oo = -11.5, -7.2
    fb(FS, "stone_cut", ou, YP + 0.16, oo, 4.4, 0.32, 5.4, SHR_STN)
    fb(FS, "shikkui", ou, YP + 1.66, oo, 4.2, 2.68, 5.2, (0.94, 0.92, 0.87))
    hcol(FS, ou - 2.2, ou + 2.2, oo - 2.7, oo + 2.7, YP, YP + 3.0)
    fb(FS, "wood_dark", ou + 2.12, YP + 0.74, oo, 0.06, 0.84, 5.2)
    fb(FS, "wood", ou + 2.32, YP + 1.12, oo, 0.48, 0.08, 2.8, SHR_WOD)
    fb(FS, "interior", ou + 2.12, YP + 1.70, oo, 0.05, 1.10, 2.5, (0.45, 0.40, 0.32))
    dsub(FS.P(ou + 2.16, YP + 2.52, oo), 0.46, 0.46, rot(FS.yaw + math.pi / 2), 31, 0)           # 授与所
    dsub(FS.P(ou + 2.16, YP + 1.65, oo + 1.85), 0.42, 0.42, rot(FS.yaw + math.pi / 2), 29, 2)    # おみくじ
    poc = FS.P(ou, 0, oo)
    roof_gable(poc[0], poc[2], 2.3, 2.9, YP + 3.0, 0.44, 0.65, 0.4, FS.yaw, "tile", rafters=False, gutter=False, wave_seg=0)
    HERO_LIGHTS.append(dict(pos=list(FS.P(ou + 2.5, YP + 2.3, oo)), color="#ffd594", range=6.5, energy=0.9, shadow=False))

    # ---- G. 거대 御神木 + 鎮守の杜 삼나무 숲(북동쪽 계단 정면 시야 u=-7..+7, o>10 은 완전히 비워 야경·불꽃 조망!)
    pg = FS.P(14.8, YP, -11.2); _sh_cedar(pg[0], pg[2], YP, h=18.5, rad=3.0, seed=701, sacred=True)
    ring_uo = [
        # 뒤쪽(SW) + 좌우(NW/SE) 숲 — 북동쪽 시야는 활짝 열어둠!
        (-22.5, -16.5, 16.5), (-14.0, -18.5, 17.5), (-5.0, -19.0, 18.0), (5.0, -19.0, 17.8),
        (14.0, -18.5, 17.0), (22.5, -15.5, 16.5), (23.5, -6.0, 16.0), (23.5, 4.0, 15.5),
        (-23.5, -6.0, 15.5), (-23.5, 4.0, 15.0),
        # 계단 양옆(u = ±8.5..±14.0)을 감싸는 장엄한 참배로 삼나무 줄
        (-9.5, 16.0, 14.5), (-11.0, 24.0, 15.0), (-9.8, 32.0, 14.0), (-10.5, 39.0, 13.5),
        (9.5, 16.0, 15.0), (11.2, 24.0, 15.5), (10.0, 32.0, 14.5), (10.8, 39.0, 14.0),
    ]
    for i_, (cu_, co_, ch_) in enumerate(ring_uo):
        pc = FS.P(cu_, 0, co_)
        _sh_cedar(pc[0], pc[2], hg(pc[0], pc[2]), h=ch_, rad=2.2 + (i_ % 3) * 0.35, seed=710 + i_)

    # ---- H. 남동쪽(SE) 뒷산 연결 裏参道 출구(u = -21.0..-23.5, o = -13.0..-9.0 → 뒷산 메인 등산로로 직결!)
    p_ex = FS.P(-23.2, 0, -11.0); y_ex = hg(p_ex[0], p_ex[2])
    for k_ in range(4):
        uu = -21.0 - k_ * 0.58; yt = YP + (y_ex - YP) * (k_ + 1) / 4
        fb(FS, "stone_cut", uu, (min(YP, y_ex) - 0.5 + yt) / 2, -11.0, 0.62, yt - min(YP, y_ex) + 0.5, 3.6, (0.76, 0.74, 0.70))
    _sh_ramp(FS, -23.4, -21.0, -12.8, -9.2, min(YP, y_ex) - 0.5, min(YP, y_ex) - 0.5, y_ex + 0.04, YP + 0.02, "concrete", axis="u")
    _block([FS.P(u_, 0, o_)[0::2] for u_, o_ in ((-23.0, -18.0), (23.0, -18.0), (23.0, 44.0), (-23.0, 44.0))])
    print("[shrine] Expanded NE-facing Asagiri Jinja (42x26m plaza + 5.7m fireworks steps) built")


# ------------------------------------------------------------------ 2. 湧水・水神 (-58.2, 74.0)
def water_shrine():
    """서쪽 골짜기 끝 샘터(湧水) + 작은 주홍 도리이 + 석축 위 수호신 祠(호코라) + 석등."""
    # 서쪽(-60.4, 73.2)은 평탄한 낮은 샘터(y≈8.6), 동쪽(-58.0, 74.4)은 비탈 턱(y≈10.2) → 연못은 서쪽에 깊게 묻고 사당은 동쪽 석축 위에!
    px, pz = -60.2, 73.2; yp = hg(px, pz)
    cyl("stone", (px, yp - 1.2, pz), (0, 1, 0), 1.48, 1.85, n=14, col=(0.58, 0.60, 0.55))       # 비탈 아래까지 깊게 받치는 돌 연못
    cyl("water", (px, yp + 0.22, pz), (0, 1, 0), 0.05, 1.55, n=14)                              # 맑은 샘 연못
    scol(px - 1.7, px + 1.7, yp - 0.5, yp + 0.25, pz - 1.7, pz + 1.7)
    # 작은 주홍 도리이(샘터 북쪽 평탄한 자리)
    tx, tz = -59.5, 71.2; yt = hg(tx, tz)
    _torii(tx, tz, yt, yaw=math.pi, w=1.7, h=2.1, stone=False, tablet=False)
    # 동쪽 언덕 턱 위 석축 기단 + 작은 나무 사당(祠) + '水神' 돌비석 + 석등
    sx, sz = -57.8, 74.2; ys = hg(sx, sz)
    sbox("stone_cut", sx - 0.85, sx + 0.85, ys - 1.8, ys + 0.55, sz - 0.75, sz + 0.75, SHR_STN)
    sbox("wood_dark", sx - 0.48, sx + 0.48, ys + 0.55, ys + 1.45, sz - 0.42, sz + 0.42, SHR_DRK)
    roof_gable(sx, sz, 0.58, 0.68, ys + 1.45, 0.55, 0.25, 0.2, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    scol(sx - 0.88, sx + 0.88, ys - 1.5, ys + 1.9, sz - 0.78, sz + 0.78)
    bx, bz = -57.6, 72.1; yb_ = hg(bx, bz)
    box("stone_cut", (bx, yb_ + 0.55, bz), (0.34, 1.5, 0.28), None, SHR_STN)
    dsub((bx, yb_ + 0.72, bz - 0.145), 0.26, 0.72, rot(math.pi), 31, 2)                         # 水神 비석
    _stone_lantern(-61.6, 71.4, hg(-61.6, 71.4), lit=True)
    _sh_cedar(-55.8, 76.2, hg(-55.8, 76.2), h=11.5, rad=1.8, seed=755)
    _block([(-63.5, 69.5), (-54.0, 69.5), (-54.0, 78.5), (-63.5, 78.5)])
    print("[shrine] Suijin spring built")


# ------------------------------------------------------------------ 3. 朝霧寺 (台地の突端: 山門·本堂·墓地)
def temple_sanmon(b):
    """山門 (-13.0, -40.5): 남쪽 참배로를 보고 선 4기둥 기와 산문(걸어서 통과) + 朝霧寺 현판."""
    G = _hero_frame(b); f = max(G["F"], key=lambda x: x.n[1])                                   # 반드시 남쪽(+z)을 정면으로!
    HERO_POLY.append(_grow(b["p"], 0.15))
    y0 = b["y"]; L, D_ = 6.0, 3.0; ye = y0 + 3.4
    for su in (-1, 1):
        for so in (-1, 1):
            p = f.P(su * 2.1, y0, -D_ / 2 + so * 1.1)
            cyl("stone_cut", (p[0], y0 - 0.2, p[2]), (0, 1, 0), 0.35, 0.26, n=8, col=SHR_STN)
            cyl("wood_dark", (p[0], y0 + 0.12, p[2]), (0, 1, 0), 3.3, 0.17, n=10)
        hcol(f, su * 2.1 - 0.25, su * 2.1 + 0.25, -D_, 0.0, y0 - 0.2, ye)                       # 양쪽 기둥만 충돌(가운데 3.7m 열림!)
    fb(f, "wood_dark", 0, ye - 0.18, -D_ / 2, 5.2, 0.36, 2.5)                                   # 두공·보
    fb(f, "wood_dark", 0, ye - 0.25, 0.08, 0.9, 0.55, 0.08)
    dsub(f.P(0, ye - 0.25, 0.13), 0.65, 0.65, f.r, 31, 3)                                       # 朝霧寺 현판
    hc = f.P(0, 0, -D_ / 2)
    roof_gable(hc[0], hc[2], D_ / 2 + 0.5, L / 2 + 0.4, ye, 0.52, 0.85, 0.65, f.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    print("[shrine] temple sanmon built")


def temple_hondo(b):
    """本堂 (-14.0, -52.0): 남쪽 산문을 향해 열린 에도 목조 본당 + 넓은 縁側 + 향로 + 깊은 기와지붕."""
    G = _hero_frame(b); f = max(G["F"], key=lambda x: x.n[1])                                   # 반드시 남쪽(+z, 산문 쪽)을 정면으로!
    HERO_POLY.append(_grow(b["p"], 0.15))
    L = f.L; alongU = abs(f.n[0] * G["U"][0] + f.n[1] * G["U"][1]) > 0.7
    D_ = 2 * G["hu"] if alongU else 2 * G["hv"]
    y0 = b["y"]; yp = y0 + 0.85; ye = yp + 4.0
    fb(f, "stone_cut", 0, (y0 - 0.4 + yp) / 2, -D_ / 2, L + 0.2, yp - y0 + 0.4, D_ + 0.2, SHR_STN)
    fb(f, "shikkui", 0, (yp + ye) / 2, -D_ / 2 - 0.6, L - 0.6, ye - yp, D_ - 1.2, (0.93, 0.91, 0.86))
    for u in np.linspace(-L / 2 + 0.4, L / 2 - 0.4, 7):
        fb(f, "wood_dark", u, (yp + ye) / 2, -1.18, 0.18, ye - yp, 0.18)
        cyl("wood_dark", f.P(u, yp, -0.18), (0, 1, 0), ye - yp, 0.12, n=8)
    fb(f, "wood_dark", 0, yp + 1.35, -1.2, 3.2, 2.7, 0.12)                                      # 중앙 대문
    for k_ in range(4):                                                                         # 앞 나무 계단
        yt = y0 + (yp - y0) * (k_ + 1) / 4
        fb(f, "wood", 0, (y0 + yt) / 2, 0.9 - k_ * 0.28, 3.0, yt - y0, 0.30, SHR_WOD)
    cyl("stone_cut", f.P(0, y0, 2.2), (0, 1, 0), 1.05, 0.46, 0.54, n=12, col=(0.55, 0.54, 0.50))  # 常香炉(향로)
    hcol(f, -L / 2 - 0.1, L / 2 + 0.1, -D_ - 0.1, 0.2, y0 - 0.4, ye)
    hc = f.P(0, 0, -D_ / 2)
    roof_gable(hc[0], hc[2], D_ / 2 + 0.4, L / 2 + 0.4, ye, 0.48, 1.1, 0.8, f.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    for sx in (-3.0, 3.0):
        HERO_LIGHTS.append(dict(pos=list(f.P(sx, yp + 2.8, -0.5)), color="#ffd28a", range=6.0, energy=0.85, shadow=False))
    # 옆 崖際 墓地 (x 7..21, z -58..-50): 묘비 3줄
    rr = random.Random(852)
    for row_ in range(3):
        for col_ in range(6):
            gx_ = 8.0 + col_ * 2.2 + rr.uniform(-0.15, 0.15); gz_ = -57.5 + row_ * 3.0 + rr.uniform(-0.15, 0.15)
            gy_ = hg(gx_, gz_); c_ = (0.66 + rr.uniform(-0.06, 0.06),) * 3
            box("stone_cut", (gx_, gy_ + 0.16, gz_), (0.68, 0.32, 0.56), None, c_)
            box("stone_cut", (gx_, gy_ + 0.68, gz_), (0.28, 0.78, 0.24), None, c_)
    print("[shrine] temple hondo + cemetery built")


def shrine_build():
    for fn in (asagiri_shrine, water_shrine):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[shrine] fail", fn.__name__, ex)
