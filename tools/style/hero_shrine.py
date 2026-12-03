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


# ------------------------------------------------------------------ 1. 朝霧神社 (鎮守の杜 + 鎮守の石段 + 전망대 + 경내)
def asagiri_shrine():
    """鎮守の石段(-128, 60.9 → -130, 87.0) → 중간 전망대(y 19.55) → 상단 계단 → 경내(y 26.25, 배전·본전·데미즈야·사무소·에마·신목)."""
    YP = 26.25                                                                                  # 경내 평탄면 높이(z=90 지형 턱 24.05를 여유 있게 넘김)
    # ---- A. 참배로 입구(-128.0, 60.9, y 13.2): 돌 一の鳥居 + 社号標 + 유래판 + 석등 한 쌍
    y0 = hg(-128.0, 60.4)
    _torii(-128.0, 60.4, y0, yaw=math.pi, w=3.8, h=4.5, stone=True, tablet=False)               # 一の鳥居(북쪽을 봄)
    # 社号標(세로 돌비석 '朝霧神社')
    spx, spz = -125.0, 59.6; spy = hg(spx, spz)
    box("stone_cut", (spx, spy + 0.18, spz), (0.72, 0.36, 0.72), None, SHR_STN)
    box("stone_cut", (spx, spy + 1.38, spz), (0.38, 2.08, 0.38), None, (0.78, 0.77, 0.73))
    dsub((spx, spy + 1.42, spz - 0.195), 0.32, 1.45, rot(math.pi), 29, 0)                       # 朝霧神社 세로 돌비석
    scol(spx - 0.36, spx + 0.36, spy - 0.1, spy + 2.4, spz - 0.36, spz + 0.36)
    # 유래 안내판(입구 서쪽)
    nbx, nbz = -131.6, 59.8; nby = hg(nbx, nbz)
    for dx in (-0.75, 0.75): box("wood_dark", (nbx + dx, nby + 1.05, nbz), (0.09, 2.1, 0.09))
    box("wood_dark", (nbx, nby + 1.42, nbz), (1.7, 0.78, 0.06))
    decal("hero", (nbx, nby + 1.42, nbz - 0.036), 1.6, 0.42, rot(math.pi), 30)                  # 由緒・参拝案内
    box("roof_tile", (nbx, nby + 1.98, nbz), (1.95, 0.08, 0.55), rot(0, -0.25, 0))
    scol(nbx - 0.9, nbx + 0.9, nby - 0.1, nby + 2.0, nbz - 0.2, nbz + 0.2)
    for sx in (-2.4, 2.4): _stone_lantern(-128.0 + sx, 62.6, hg(-128.0 + sx, 62.6), lit=True)

    # ---- B. 돌계단 참배로 도중: 二の鳥居(1참, z=69.2) + 석등 + 중간 전망대(2참, y=19.55, 동쪽 돌출!) + 三の鳥居·코마이누(z=87.0)
    _torii(-128.65, 69.2, hg(-128.65, 69.2), yaw=math.pi, w=3.4, h=4.0, stone=False, tablet=False)
    for sx in (-2.1, 2.1): _stone_lantern(-128.65 + sx, 70.6, hg(-128.65 + sx, 70.6), lit=False)
    # 중간 전망대 (x -128.2..-120.8, z 76.8..81.0, y = 19.55 — 2참 (-129.3, 78.5, y 19.5) 에서 동쪽으로 바로 걸어 나감!)
    vy = 19.55; vx0, vx1, vz0, vz1 = -128.6, -120.8, 76.8, 81.0
    sbox("wood", vx0, vx1, vy - 0.18, vy, vz0, vz1, (0.56, 0.44, 0.32))                         # 전망대 나무 데크
    scol(vx0, vx1, vy - 0.25, vy, vz0, vz1, "wood")
    for px in (-127.8, -124.5, -121.1):                                                         # 비탈 아래까지 내려가는 나무 기둥
        for pz in (vz0 + 0.2, vz1 - 0.2):
            gy = hg(px, pz)
            if vy - gy > 0.2:
                cyl("wood_dark", (px, gy - 0.5, pz), (0, 1, 0), vy - gy + 0.4, 0.13, n=8)
    # 전망대 난간(북·동·남 3면, 서쪽 z 77.6..79.8 은 2참 계단과 트임)
    for a_, b_ in (((vx0, vy, vz0 + 0.08), (vx1 - 0.08, vy, vz0 + 0.08)),
                   ((vx1 - 0.08, vy, vz0 + 0.08), (vx1 - 0.08, vy, vz1 - 0.08)),
                   ((vx1 - 0.08, vy, vz1 - 0.08), (vx0, vy, vz1 - 0.08))):
        a_, b_ = Vector(a_), Vector(b_); d = b_ - a_; L = d.length
        cyl("wood_dark", a_ + Vector((0, 1.02, 0)), d, L, 0.045, n=6)
        cyl("wood_dark", a_ + Vector((0, 0.52, 0)), d, L, 0.03, n=6)
        for i_ in range(max(2, int(L / 1.4)) + 1):
            p_ = a_.lerp(b_, i_ / max(2, int(L / 1.4)))
            box("wood_dark", (p_.x, vy + 0.52, p_.z), (0.08, 1.04, 0.08))
    scol(vx0, vx1, vy, vy + 1.05, vz0, vz0 + 0.16)
    scol(vx1 - 0.16, vx1, vy, vy + 1.05, vz0, vz1)
    scol(vx0, vx1, vy, vy + 1.05, vz1 - 0.16, vz1)
    # 전망대 벤치(남쪽) + 석등
    sbox("wood", -125.5, -123.1, vy + 0.40, vy + 0.46, 80.2, 80.65, (0.60, 0.46, 0.32))
    for bx in (-125.3, -123.3): sbox("wood_dark", bx - 0.05, bx + 0.05, vy, vy + 0.42, 80.25, 80.6)
    scol(-125.5, -123.1, vy, vy + 0.46, 80.2, 80.65)
    _stone_lantern(-121.4, 77.4, vy, lit=True)

    # 三の鳥居 (鎮守の石段 꼭대기 z=86.6, y=22.5)
    y_top = hg(-130.0, 86.6)
    _torii(-130.0, 86.6, y_top, yaw=math.pi, w=3.6, h=4.3, stone=False, tablet=True)

    # ---- C. 상단 참배 돌계단(x -131.6..-128.4, z 86.6..94.4, y 22.5 → 26.25, 22단 — z=90 지형 턱 24.05 위를 부드럽게 덮음!)
    ns = 22; sz0, sz1 = 86.6, 94.4; dz = (sz1 - sz0) / ns; dy = (YP - y_top) / ns
    for k_ in range(ns):
        yt = y_top + (k_ + 1) * dy; za = sz0 + k_ * dz; zb = za + dz + 0.03
        sbox("stone_cut", -131.6, -128.4, yt - 0.65, yt, za, zb, (0.76, 0.74, 0.70))
        for sx in (-131.85, -128.15):                                                           # 계단 따라 올라가는 낮은 돌 턱
            sbox("stone", sx - 0.24, sx + 0.24, yt - 0.8, yt + 0.28, za, zb, (0.66, 0.65, 0.60))
    sramp_z(-131.6, -128.4, sz0, sz1, y_top - 0.5, YP - 0.6, y_top + 0.05, YP + 0.02, "concrete")
    for sx in (-131.85, -128.15):
        sramp_z(sx - 0.24, sx + 0.24, sz0, sz1, y_top - 0.5, YP - 0.6, y_top + 0.35, YP + 0.35)

    # ---- D. 경내 평탄면(境内, x -141.5..-118.5, z 94.2..108.0, y = 25.85) + 석축 기단 + 玉垣(돌울타리)
    sbox("stone", -141.6, -118.4, 21.8, YP - 0.04, 94.2, 108.2, (0.64, 0.63, 0.58))             # 경내 옹벽 기단
    sbox("gravel", -141.4, -118.6, YP - 0.04, YP + 0.01, 94.3, 108.0, (0.82, 0.80, 0.75))       # 자갈 마당
    scol(-141.6, -118.4, 21.8, YP + 0.01, 94.2, 108.2, "concrete")
    # 중앙 화강석 참배 석판(石畳)
    for k_ in range(6):
        sbox("stone_cut", -131.2, -128.8, YP, YP + 0.035, 94.5 + k_ * 0.92, 95.36 + k_ * 0.92, (0.80, 0.79, 0.75))
    # 북쪽 벼랑 끝 돌 울타리(玉垣, 계단 입구 x -131.8..-128.2 제외)
    for xa, xb in ((-141.3, -131.8), (-128.2, -118.7)):
        sbox("stone_cut", xa, xb, YP, YP + 0.22, 94.35, 94.65, SHR_STN)
        sbox("stone_cut", xa, xb, YP + 0.78, YP + 0.90, 94.42, 94.58, SHR_STN)
        for px in np.arange(xa, xb + 0.01, 1.3):
            sbox("stone_cut", px - 0.08, px + 0.08, YP + 0.20, YP + 0.95, 94.40, 94.60, SHR_STN)
        scol(xa, xb, YP, YP + 0.95, 94.35, 94.65)
    for sx in (-132.2, -127.8): _stone_lantern(sx, 95.2, YP, lit=True)
    # 코마이누 한 쌍(경내 계단 위 입구 양옆)
    _komainu(-132.8, 96.4, YP, yaw=math.pi - 0.35)
    _komainu(-127.2, 96.4, YP, yaw=math.pi + 0.35)

    # ---- E. 拝殿 + 本殿 (중심 x = -130.0, z = 102.6, 북쪽을 봄)
    hx, hz = -130.0, 102.4; yp = YP + 0.68                                                      # 縁側 바닥 높이
    # 돌 기단 + 앞 나무 계단 4단 + 縁側
    sbox("stone_cut", hx - 4.8, hx + 4.8, YP - 0.1, yp, hz - 2.3, hz + 2.0, (0.72, 0.70, 0.66))
    scol(hx - 4.8, hx + 4.8, YP - 0.1, yp, hz - 2.3, hz + 2.0, "wood")
    for k_ in range(4):                                                                         # 계단(z 99.1..100.1)
        yt = YP + (yp - YP) * (k_ + 1) / 4; za = 99.0 + k_ * 0.28
        sbox("wood", hx - 1.5, hx + 1.5, YP, yt, za, za + 0.30, SHR_WOD)
    sramp_z(hx - 1.5, hx + 1.5, 99.0, 100.12, YP - 0.1, YP - 0.1, YP, yp, "wood")
    # 拝殿 본체(어두운 나무 기둥 + 회벽 + 중앙 격자문 + 양옆 창살)
    ye = yp + 3.25
    sbox("shikkui", hx - 4.4, hx + 4.4, yp, ye, hz - 1.4, hz + 1.8, (0.94, 0.92, 0.87))
    scol(hx - 4.4, hx + 4.4, yp, ye, hz - 1.4, hz + 1.8)
    for px in (hx - 4.4, hx - 2.2, hx - 1.1, hx + 1.1, hx + 2.2, hx + 4.4):                     # 기둥
        sbox("wood_dark", px - 0.12, px + 0.12, yp, ye, hz - 1.48, hz - 1.32)
    for px in (hx - 4.5, hx - 1.7, hx + 1.7, hx + 4.5):                                         # 縁側 앞 기둥(향배 기둥)
        cyl("wood_dark", (px, yp, hz - 2.18), (0, 1, 0), 3.15, 0.11, n=10)
    sbox("wood_dark", hx - 1.1, hx + 1.1, yp, yp + 2.35, hz - 1.46, hz - 1.38)                  # 중앙 격자문
    for dx in np.linspace(-0.95, 0.95, 9):
        sbox("wood", hx + dx - 0.02, hx + dx + 0.02, yp + 0.2, yp + 2.25, hz - 1.48, hz - 1.44, SHR_WOD)
    # 賽銭箱(새전함) + 鈴(방울)·鈴緒(줄) + 注連縄(시메나와)·紙垂(시데) + 현판 '朝霧神社'
    sbox("wood", hx - 0.72, hx + 0.72, yp, yp + 0.82, hz - 2.08, hz - 1.58, (0.52, 0.36, 0.22))
    for k_ in range(5):
        sbox("wood", hx - 0.64, hx + 0.64, yp + 0.82, yp + 0.86, hz - 2.02 + k_ * 0.09, hz - 1.98 + k_ * 0.09, (0.68, 0.50, 0.32))
    scol(hx - 0.74, hx + 0.74, yp, yp + 0.86, hz - 2.10, hz - 1.56)
    cyl("cloth", (hx, yp + 1.05, hz - 1.85), (0, 1, 0), 1.85, 0.045, n=8, col=(0.88, 0.26, 0.22))  # 鈴緒
    blob("metal_light", (hx, yp + 2.88, hz - 1.85), (0.14, 0.14, 0.14), sub=1, rough=0.05, col=(0.86, 0.74, 0.34))  # 鈴
    # 注連縄(가운데 굵은 짚 줄) + 紙垂 5개
    for k_ in range(8):
        x0_ = hx - 1.65 + k_ * 3.3 / 8; x1_ = x0_ + 3.3 / 8
        t_ = abs((k_ + 0.5) / 4.0 - 1.0); rad_ = 0.14 * (1.0 - 0.55 * t_)
        sag0 = 0.18 * (1 - ((k_ / 4.0 - 1.0) ** 2)); sag1 = 0.18 * (1 - (((k_ + 1) / 4.0 - 1.0) ** 2))
        p0 = Vector((x0_, yp + 2.72 - sag0, hz - 2.18)); p1 = Vector((x1_, yp + 2.72 - sag1, hz - 2.18))
        cyl("cloth", p0, p1 - p0, (p1 - p0).length + 0.02, rad_, n=8, col=SHR_STR)
    for k_ in range(5):
        box("shoji", (hx - 1.2 + k_ * 0.6, yp + 2.38, hz - 2.18), (0.11, 0.30, 0.015), None, (0.98, 0.98, 0.96))
    sbox("wood_dark", hx - 0.75, hx + 0.75, yp + 2.86, yp + 3.24, hz - 2.24, hz - 2.16)
    decal("hero", (hx, yp + 3.05, hz - 2.25), 1.42, 0.34, rot(math.pi), 28)                     # 朝霧神社 현판
    # 처마 밑 따뜻한 등불 2개
    for sx in (-2.5, 2.5):
        cyl("lamp", (hx + sx, yp + 2.45, hz - 2.1), (0, 1, 0), 0.38, 0.12, n=10, col=(1.0, 0.88, 0.62))
        HERO_LIGHTS.append(dict(pos=[hx + sx, yp + 2.3, hz - 2.1], color="#ffd28a", range=6.5, energy=1.0, shadow=False))
    # 拝殿 지붕(동서 용마루 깊은 맞배 기와지붕)
    roof_gable(hx, hz - 0.2, 2.5, 4.9, ye, 0.46, 0.85, 0.55, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    for gx in (hx - 4.5, hx + 4.5):
        tri = [Vector((gx, ye, hz - 2.7)), Vector((gx, ye, hz + 2.3)), Vector((gx, ye + 2.5 * 0.46, hz - 0.2))]
        prim("shikkui", tri, [(0, 1, 2)] if gx > hx else [(2, 1, 0)], (0.92, 0.90, 0.84))
    # 本殿(뒤쪽 한 단 높은 내전 + 千木·鰹木 — 拝殿 지붕 너머로 보이게 높임)
    bhz = hz + 3.3; byp = yp + 0.65; bye = byp + 3.65
    sbox("stone_cut", hx - 2.7, hx + 2.7, YP, byp, bhz - 1.6, bhz + 1.6, SHR_STN)
    sbox("wood_dark", hx - 2.4, hx + 2.4, byp, bye, bhz - 1.3, bhz + 1.3, SHR_DRK)
    scol(hx - 2.7, hx + 2.7, YP, bye, bhz - 1.6, bhz + 1.6)
    ry_ = roof_gable(hx, bhz, 1.5, 2.6, bye, 0.58, 0.65, 0.45, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    for k_ in range(5):                                                                         # 鰹木(지붕 마루 가로 나무 5개)
        cyl("wood_dark", (hx - 1.6 + k_ * 0.8, ry_ + 0.34, bhz - 0.48), (0, 0, 1), 0.96, 0.11, n=8, col=(0.35, 0.26, 0.18))
    for sx in (-2.2, 2.2):                                                                      # 千木(양끝 X자 교차)
        for sd in (-1, 1):
            p0 = Vector((hx + sx, ry_ - 0.25, bhz - sd * 0.6)); p1 = Vector((hx + sx, ry_ + 1.05, bhz + sd * 0.65))
            cyl("wood_dark", p0, p1 - p0, (p1 - p0).length, 0.08, n=6, col=(0.38, 0.28, 0.20))

    # ---- F. 手水舎 (데미즈야, 서쪽 x = -136.5, z = 96.5) + WaterTap Usable!
    tx, tz = -136.5, 96.5
    for dx in (-1.2, 1.2):
        for dz in (-0.95, 0.95):
            cyl("stone_cut", (tx + dx, YP, tz + dz), (0, 1, 0), 0.18, 0.16, n=8, col=SHR_STN)
            cyl("wood_dark", (tx + dx, YP + 0.16, tz + dz), (0, 1, 0), 2.35, 0.09, n=8)
            scol(tx + dx - 0.12, tx + dx + 0.12, YP, YP + 2.5, tz + dz - 0.12, tz + dz + 0.12)
    roof_gable(tx, tz, 1.2, 1.45, YP + 2.5, 0.45, 0.45, 0.35, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    dsub((tx + 1.36, YP + 2.32, tz), 0.44, 0.44, rot(math.pi / 2), 29, 3)                       # 手水舎 판
    # 수반(水盤) + 맑은 물 + 대나무 물통(筧) + 국자(柄杓) + 수도꼭지 Usable
    sbox("stone_cut", tx - 0.78, tx + 0.78, YP, YP + 0.74, tz - 0.46, tz + 0.46, (0.68, 0.67, 0.64))
    sbox("water", tx - 0.64, tx + 0.64, YP + 0.66, YP + 0.72, tz - 0.34, tz + 0.34)
    scol(tx - 0.80, tx + 0.80, YP, YP + 0.76, tz - 0.48, tz + 0.48)
    cyl("leaf", (tx - 0.82, YP + 0.96, tz), (1, 0, 0), 1.64, 0.035, n=8, col=(0.45, 0.56, 0.32))  # 대나무 관
    for dx in (-0.35, 0.35):                                                                    # 나무 국자 2개
        cyl("wood", (tx + dx, YP + 0.76, tz - 0.25), (0, 0, 1), 0.48, 0.012, n=6, col=(0.82, 0.72, 0.52))
        cyl("wood", (tx + dx, YP + 0.75, tz + 0.22), (0, 1, 0), 0.07, 0.045, n=8, col=(0.82, 0.72, 0.52))
    _suse("tap", "shrine_tap", (tx, YP + 0.95, tz), 1.0, 0.0, fall=0.26, state=True)            # 흐르는 약수!

    # ---- G. 絵馬掛け (에마 걸이, x = -136.8, z = 100.4)
    ex, ez = -136.8, 100.4
    for dz in (-1.1, 1.1): box("wood_dark", (ex, YP + 1.0, ez + dz), (0.09, 2.0, 0.09))
    roof_gable(ex, ez, 0.4, 1.25, YP + 2.0, 0.45, 0.25, 0.2, 0.0, "tin", rafters=False, gutter=False, wave_seg=0)
    rr = random.Random(808)
    for row_ in range(3):
        yy = YP + 0.78 + row_ * 0.36
        box("wood_dark", (ex, yy, ez), (0.04, 0.04, 2.15))
        for k_ in range(8):
            pz = ez - 0.92 + k_ * 0.26
            box("wood", (ex + 0.03, yy - 0.08, pz), (0.015, 0.12, 0.16), rot(0, 0, rr.uniform(-0.15, 0.15)),
                (0.88 * rr.uniform(0.92, 1.05), 0.76 * rr.uniform(0.92, 1.05), 0.54))
    dsub((ex + 0.06, YP + 1.82, ez), 0.36, 0.36, rot(math.pi / 2), 31, 1)                       # 絵馬
    scol(ex - 0.25, ex + 0.25, YP, YP + 2.1, ez - 1.2, ez + 1.2)

    # ---- H. 社務所 (신사 사무소, 동쪽 x = -121.6, z = 99.8, 서쪽 경내를 봄)
    ox, oz = -121.6, 99.8
    sbox("stone_cut", ox - 2.0, ox + 2.0, YP, YP + 0.32, oz - 2.6, oz + 2.6, SHR_STN)
    sbox("shikkui", ox - 1.9, ox + 1.9, YP + 0.32, YP + 3.0, oz - 2.5, oz + 2.5, (0.94, 0.92, 0.87))
    scol(ox - 2.0, ox + 2.0, YP, YP + 3.0, oz - 2.6, oz + 2.6)
    sbox("wood_dark", ox - 1.95, ox - 1.88, YP + 0.32, YP + 1.15, oz - 2.5, oz + 2.5)           # 허리판
    sbox("wood", ox - 2.35, ox - 1.88, YP + 1.08, YP + 1.16, oz - 1.3, oz + 1.3, SHR_WOD)       # 授与所 카운터
    sbox("interior", ox - 1.94, ox - 1.88, YP + 1.16, YP + 2.25, oz - 1.2, oz + 1.2, (0.45, 0.40, 0.32))
    dsub((ox - 1.96, YP + 2.52, oz), 0.46, 0.46, rot(-math.pi / 2), 31, 0)                      # 授与所
    dsub((ox - 1.96, YP + 1.65, oz + 1.75), 0.42, 0.42, rot(-math.pi / 2), 29, 2)               # おみくじ
    # 오미쿠지 묶는 줄(おみくじ結び所)
    for dz in (-1.0, 1.0): box("wood_dark", (ox - 2.8, YP + 0.7, oz - 3.2 + dz), (0.06, 1.4, 0.06))
    for k_ in range(3):
        yy = YP + 0.75 + k_ * 0.28
        cyl("wire", (ox - 2.8, yy, oz - 4.2), (0, 0, 1), 2.0, 0.006, n=4)
        for j_ in range(9):
            box("shoji", (ox - 2.8, yy - 0.07, oz - 4.05 + j_ * 0.22), (0.015, 0.14, 0.025), None, (0.98, 0.98, 0.96))
    roof_gable(ox, oz, 2.2, 2.8, YP + 3.0, 0.44, 0.65, 0.4, 0.0, "tile", rafters=False, gutter=False, wave_seg=0)
    HERO_LIGHTS.append(dict(pos=[ox - 2.3, YP + 2.3, oz], color="#ffd594", range=5.5, energy=0.8, shadow=False))

    # ---- I. 삼나무 숲(鎮守の杜) + 거대 御神木
    _sh_cedar(-139.2, 103.8, YP, h=17.5, rad=2.8, seed=701, sacred=True)                        # 御神木!
    cedars = [
        (-134.5, 62.5, 13.5), (-139.5, 66.0, 15.0), (-134.8, 70.5, 14.2), (-141.5, 74.0, 16.0),
        (-135.2, 78.5, 13.8), (-142.0, 82.5, 15.5), (-136.5, 86.5, 14.5), (-143.0, 91.0, 16.2),
        (-122.0, 62.0, 13.0), (-115.5, 64.0, 14.0), (-114.5, 82.0, 14.5),
        (-117.5, 86.5, 14.0), (-122.5, 89.5, 14.8), (-116.5, 92.5, 15.6),
        (-143.5, 100.0, 16.5), (-137.0, 109.5, 16.0), (-130.0, 110.5, 17.0), (-123.0, 109.5, 15.8), (-116.5, 104.0, 15.0),
    ]
    for i_, (cx_, cz_, ch_) in enumerate(cedars):
        _sh_cedar(cx_, cz_, hg(cx_, cz_), h=ch_, rad=2.0 + (i_ % 3) * 0.35, seed=710 + i_)
    _block([(-145.0, 58.0), (-114.0, 58.0), (-114.0, 112.0), (-145.0, 112.0)])
    print("[shrine] Asagiri Jinja built")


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
