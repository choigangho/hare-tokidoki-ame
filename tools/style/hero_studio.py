# 宿場 사진관(hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 柳瀬写真館(지어낸 이름) — 다이쇼 말 擬洋風 나무 2층. 크림색 칠한 下見板 벽에 흰 모서리판·창틀, 2층 세로로 긴 오르내리창 셋
# 위엔 작은 삼각 창 머리(ペディメント). 1층: 왼쪽 내민 진열창(陳列窓, 액자 사진·차림 판), 오른쪽 흰 기둥 둘 현관 + 작은 박공 지붕,
# 유리 넣은 여닫이 두 짝. 뒤채 2층은 写場: 북쪽으로 기운 커다란 유리 지붕(北側採光) + 그 밑 빛 가리는 흰 천.
# 1층 대기실(걸어 들어감): 나무 바닥, 흰 벽에 액자, 접수대, 긴 의자, 야자 화분, 갓 씌운 전구.

STUDIO_TRIM = (0.93, 0.91, 0.86)


def photo_studio(b):
    G = _hero_frame(b); f0 = G["front"]
    L = f0.L
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    full = 2 * G["hu"] if alongU else 2 * G["hv"]
    y0 = b["y"]; yb = y0 + 0.45
    f1, f2 = 3.3, 3.0; y2 = yb + f1; ye = y2 + f2
    FD = min(8.5, full * 0.55)                                   # 앞채 깊이(그 뒤가 写場 채)
    ROOM = 4.6                                                   # 대기실 깊이
    gmin = min(hg(*f0.P(su * L / 2, 0, -oo)[0::2]) for su in (-1, 1) for oo in (0.0, full))
    TR = STUDIO_TRIM
    WALL = "lap_cream"
    print(f"[studio] L={L:.2f} full={full:.2f} y0={y0:.2f} gmin={gmin:.2f}")
    # ---- 몸채
    fb(f0, "stone_cut", 0, (gmin - 0.3 + yb) / 2, -full / 2, L + 0.1, yb - gmin + 0.3, full + 0.1, (0.72, 0.7, 0.66))   # 돌 기단
    fb(f0, WALL, 0, (y2 + ye) / 2, -FD / 2, L, ye - y2, FD)                                                       # 앞채 2층
    fb(f0, WALL, 0, (yb + y2) / 2, -(ROOM + FD) / 2, L, f1, FD - ROOM)                                             # 앞채 1층 뒤쪽(대기실 뒤)
    for su in (-1, 1):
        fb(f0, WALL, su * (L / 2 - 0.075), (yb + y2) / 2, -ROOM / 2, 0.15, f1, ROOM)                              # 대기실 옆 바깥벽
    yb2 = ye + 1.9                                                                                                 # 写場 채 앞 처마(높은 쪽)
    fb(f0, WALL, 0, (yb + ye) / 2, -(FD + full) / 2, L - 0.3, ye - yb, full - FD)                                  # 뒤채 1·2층
    for su in (-1, 1):                                                                                             # 写場 옆벽(사다리꼴: 앞 높고 뒤 낮음)
        u = su * (L / 2 - 0.15)
        A, B_ = f0.P(u, ye, -FD), f0.P(u, ye, -full)
        prim(WALL, [Vector(A), Vector(B_), Vector(f0.P(u, ye + 0.35, -full)), Vector(f0.P(u, yb2, -FD))],
             [(0, 1, 2, 3)] if su > 0 else [(3, 2, 1, 0)])
    fb(f0, WALL, 0, (ye + yb2) / 2, -FD - 0.05, L - 0.3, yb2 - ye, 0.1)                                            # 写場 앞 높은 벽
    for k in range(3):                                                                                             # 그 벽의 가로 채광창
        window(f0.P(-L / 3 + k * L / 3, (ye + yb2) / 2 + 0.2, -FD + 0.01), f0.yaw, 1.6, 0.7, kind="wood", depth_m="cloth", depth=0.05)
    # 북쪽 유리 지붕: 살(쇠) + 유리 + 밑에 흰 천 블라인드
    n_ = max(4, int((L - 0.3) / 1.1))
    for i in range(n_ + 1):
        u = -(L - 0.3) / 2 + i * (L - 0.3) / n_
        prim("metal_dark", [Vector(f0.P(u - 0.03, yb2 + 0.02, -FD)), Vector(f0.P(u + 0.03, yb2 + 0.02, -FD)),
                            Vector(f0.P(u + 0.03, ye + 0.37, -full)), Vector(f0.P(u - 0.03, ye + 0.37, -full))], [(0, 1, 2, 3)])
    prim("glass", [Vector(f0.P(-(L - 0.3) / 2, yb2, -FD)), Vector(f0.P((L - 0.3) / 2, yb2, -FD)),
                   Vector(f0.P((L - 0.3) / 2, ye + 0.35, -full)), Vector(f0.P(-(L - 0.3) / 2, ye + 0.35, -full))], [(0, 1, 2, 3), (3, 2, 1, 0)])
    for k in range(4):                                                                                             # 빛 가리는 천(반쯤 걷힘)
        a = (k + 0.5) / 4; oo = -FD - a * (full - FD); yy = yb2 + (ye + 0.35 - yb2) * a - 0.35
        fb(f0, "cloth", -L * 0.12, yy, oo, L * 0.6, 0.02, (full - FD) / 4 - 0.15, (0.95, 0.94, 0.9))
    fb(f0, "wood_dark", 0, yb2 + 0.05, -FD + 0.05, L - 0.2, 0.12, 0.2)                                           # 유리 지붕 위 끝 갓
    fb(f0, "metal_gutter", 0, ye + 0.3, -full - 0.1, L - 0.2, 0.1, 0.16)                                          # 아래 끝 물받이
    # 앞채 지붕: 앞뒤로 흐르는 기와 맞배(용마루는 앞면과 나란히)
    hc = f0.P(0, 0, -FD / 2)
    roof_gable(hc[0], hc[2], FD / 2, L / 2, ye, 0.48, 0.55, 0.35, f0.yaw + math.pi / 2, "tile", rafters=False, gutter=True)
    for sv in (-1, 1):                                                                                             # 박공 삼각(판벽)
        tri = [Vector(f0.P(sv * L / 2, ye, 0)), Vector(f0.P(sv * L / 2, ye, -FD)), Vector(f0.P(sv * L / 2, ye + FD / 2 * 0.48, -FD / 2))]
        prim(WALL, tri, [(0, 1, 2)] if sv < 0 else [(2, 1, 0)])
    # ---- 흰 장식: 모서리판, 층 띠, 처마 돌림띠(コーニス)
    for su in (-1, 1):
        fb(f0, "paint_metal", su * (L / 2 - 0.08), (yb + ye) / 2, 0.03, 0.18, ye - yb, 0.06, TR)
    fb(f0, "paint_metal", 0, y2, 0.05, L + 0.04, 0.2, 0.1, TR)                                                            # 2층 바닥 띠
    fb(f0, "paint_metal", 0, ye - 0.12, 0.08, L + 0.2, 0.24, 0.16, TR)                                                    # 처마 돌림띠
    fb(f0, "paint_metal", 0, ye - 0.3, 0.05, L + 0.1, 0.06, 0.1, TR)
    fb(f0, "wood", 0, yb + 0.12, 0.03, L, 0.24, 0.06, (0.5, 0.5, 0.48))                                            # 걸레받이(진회색)
    # ---- 2층 앞: 오르내리창 셋 + 삼각 창 머리 + 창 밑 받침
    for k in (-1, 0, 1):
        u = k * L / 3.4; wy = y2 + 1.5
        window(f0.P(u, wy, 0.0), f0.yaw, 0.95, 1.65, kind="wood", depth_m="interior", depth=0.3)
        fb(f0, "cloth", u - 0.3, wy + 0.1, -0.08, 0.35, 1.4, 0.02, (0.92, 0.9, 0.84))                            # 안 흰 커튼(반쯤)
        fb(f0, "paint_metal", u, wy, 0.04, 1.15, 1.85, 0.03, TR)                                                         # 흰 창틀(뒤판)
        fb(f0, "paint_metal", u, wy - 0.95, 0.08, 1.3, 0.07, 0.14, TR)                                                    # 창 밑 받침
        hy = wy + 0.98
        prim("paint_metal", [Vector(f0.P(u - 0.72, hy, 0.1)), Vector(f0.P(u + 0.72, hy, 0.1)), Vector(f0.P(u, hy + 0.36, 0.1))], [(0, 1, 2)], col=TR)
        fb(f0, "paint_metal", u, hy - 0.03, 0.08, 1.5, 0.06, 0.14, TR)
    # ---- 1층: 대기실(걸어 들어감)
    iw = L - 0.3
    DU, DW = L / 2 - 1.75, 1.7                                                                                     # 현관 문 가운데·폭
    SU, SW = -L / 2 + 2.3, 3.0                                                                                     # 진열창 가운데·폭
    fb(f0, "floor_wood", 0, yb - 0.02, -ROOM / 2, iw, 0.04, ROOM, (0.62, 0.48, 0.34))
    fb(f0, "plaster", 0, yb + f1 - 0.25, -ROOM / 2, iw, 0.03, ROOM, (0.95, 0.94, 0.9))                            # 천장
    fb(f0, "plaster", 0, yb + 1.45, -ROOM + 0.01, iw, 2.9, 0.02, (0.94, 0.92, 0.86))                               # 뒤 벽
    for su in (-1, 1):
        fb(f0, "plaster", su * (iw / 2 - 0.01), yb + 1.45, -ROOM / 2, 0.02, 2.9, ROOM, (0.94, 0.92, 0.86))
        fb(f0, "wood", su * (iw / 2 - 0.03), yb + 0.45, -ROOM / 2, 0.03, 0.9, ROOM, (0.5, 0.36, 0.25))           # 허리 판
    # 벽 액자(사진 넷 판을 왼쪽 벽·뒤 벽에)
    wl = Face(f0.P(-iw / 2 + 0.02, 0, -ROOM / 2)[0::2], (-f0.n[0], -f0.n[1]), (f0.t[0], f0.t[1]), ROOM)
    decal("hero", wl.P(0, yb + 1.75, 0.01), 2.6, 0.65, wl.r, 7)
    decal("hero", f0.P(-0.6, yb + 1.8, -ROOM + 0.03), 2.4, 0.6, rot(f0.yaw), 7)
    # 접수대(뒤 오른쪽) + 장부·벨, 긴 의자(왼쪽 벽), 야자 화분, 우산꽂이
    cu, co = 1.2, -ROOM + 0.9
    fb(f0, "wood_dark", cu, yb + 0.5, co, 1.8, 1.0, 0.5, (0.42, 0.3, 0.2))
    fb(f0, "wood", cu, yb + 1.02, co, 1.9, 0.04, 0.58, (0.6, 0.45, 0.3))
    fb(f0, "cloth", cu - 0.4, yb + 1.05, co, 0.3, 0.02, 0.22, (0.85, 0.8, 0.68))
    cyl("metal_light", f0.P(cu + 0.5, yb + 1.04, co), (0, 1, 0), 0.05, 0.05, n=10, col=(0.8, 0.7, 0.4))
    hcol(f0, cu - 0.95, cu + 0.95, co - 0.3, co + 0.3, yb, yb + 1.05)
    bu, bo = -iw / 2 + 0.3, -ROOM / 2 - 0.3
    fb(f0, "wood", bu, yb + 0.44, bo, 0.42, 0.05, 2.0, (0.55, 0.4, 0.28))
    fb(f0, "cloth", bu, yb + 0.47, bo, 0.4, 0.02, 1.9, (0.25, 0.3, 0.42))
    for sv in (-1, 1):
        fb(f0, "wood", bu, yb + 0.21, bo + sv * 0.9, 0.38, 0.42, 0.05, (0.5, 0.36, 0.25))
    hcol(f0, bu - 0.22, bu + 0.22, bo - 1.0, bo + 1.0, yb, yb + 0.47)
    cyl("pot", f0.P(-0.3, yb, -ROOM + 0.4), (0, 1, 0), 0.45, 0.22, 0.18, n=12, col=(0.55, 0.4, 0.3))
    for k in range(6):
        a = k * math.pi / 3
        cyl("leaf", f0.P(-0.3, yb + 0.45, -ROOM + 0.4), (math.cos(a) * 0.8, 1, math.sin(a) * 0.8), 0.9, 0.05, 0.02, n=5, col=(0.32, 0.5, 0.28))
    hcol(f0, -0.55, -0.05, -ROOM + 0.15, -ROOM + 0.65, yb, yb + 1.2)
    for k, oo in enumerate((-1.2, -ROOM + 1.3)):                                                                  # 갓 씌운 전구
        fb(f0, "wire", 0.2, yb + f1 - 0.45, oo, 0.01, 0.4, 0.01)
        cyl("lamp", f0.P(0.2, yb + f1 - 0.75, oo), (0, 1, 0), 0.12, 0.07, 0.04, n=10)
        cyl("glass_clear", f0.P(0.2, yb + f1 - 0.72, oo), (0, 1, 0), 0.12, 0.24, 0.05, n=12, col=(0.95, 0.9, 0.75))
        HERO_LIGHTS.append(dict(pos=list(f0.P(0.2, yb + f1 - 0.85, oo)), color="#ffd59a", range=4.0, energy=1.1, shadow=False))
    # ---- 앞벽(문·진열창 자리 빼고) + 문 위 판
    def wall_seg(u0, u1, ya, yb_):
        fb(f0, WALL, (u0 + u1) / 2, (ya + yb_) / 2, -0.05, u1 - u0, yb_ - ya, 0.1)
        if yb_ > yb + 0.1:                                                                             # 안쪽 흰 벽
            fb(f0, "plaster", (u0 + u1) / 2, (ya + min(yb_, yb + f1 - 0.25)) / 2, -0.11, u1 - u0, min(yb_, yb + f1 - 0.25) - ya, 0.02, (0.94, 0.92, 0.86))
        hcol(f0, u0, u1, -0.12, 0.05, ya, yb_)
    wall_seg(-L / 2, SU - SW / 2, yb, y2)
    wall_seg(SU + SW / 2, DU - DW / 2, yb, y2)
    wall_seg(DU + DW / 2, L / 2, yb, y2)
    wall_seg(SU - SW / 2, SU + SW / 2, yb + 2.55, y2)
    wall_seg(DU - DW / 2, DU + DW / 2, yb + 2.35, y2)
    hcol(f0, -L / 2, -iw / 2, -ROOM, 0.0, yb, y2); hcol(f0, iw / 2, L / 2, -ROOM, 0.0, yb, y2)
    hcol(f0, -L / 2, L / 2, -full, -ROOM, yb - 1.0, ye + 0.5)                                                      # 뒤는 막힘
    hcol(f0, -L / 2, L / 2, -full, 0.0, y0 - 1.0, yb)                                                              # 바닥
    # 진열창: 0.4 m 내민 유리 상자, 아래 판벽, 안에 사진 판 + 따뜻한 불
    so = 0.4
    fb(f0, WALL, SU, yb + 0.35, so / 2, SW, 0.7, so, (1, 1, 1))
    fb(f0, "paint_metal", SU, yb + 0.72, so / 2, SW + 0.08, 0.05, so + 0.06, TR)
    fb(f0, "glass_clear", SU, yb + 1.6, so, SW - 0.1, 1.7, 0.01)
    for su in (-1, 1):
        fb(f0, "glass_clear", SU + su * (SW / 2 - 0.02), yb + 1.6, so / 2, 0.01, 1.7, so)
        fb(f0, "paint_metal", SU + su * (SW / 2), yb + 1.6, so, 0.07, 1.75, 0.07, TR)
    for k in (-1, 1):
        fb(f0, "paint_metal", SU + k * SW / 6, yb + 1.6, so, 0.04, 1.7, 0.04, TR)
    fb(f0, "paint_metal", SU, yb + 2.5, so / 2, SW + 0.1, 0.1, so + 0.08, TR)
    fb(f0, "cloth", SU, yb + 1.6, -0.05, SW - 0.1, 1.75, 0.02, (0.35, 0.12, 0.12))                                 # 뒤 붉은 천
    decal("hero", f0.P(SU, yb + 1.75, -0.03), SW - 0.3, (SW - 0.3) / 4, rot(f0.yaw), 7)
    decal("hero", f0.P(SU, yb + 1.0, 0.2), 1.5, 0.37, rot(f0.yaw), 6)                                             # 차림 판(눕혀 세운)
    for k in range(3):                                                                                             # 세운 액자 셋
        fb(f0, "wood_dark", SU - 0.9 + k * 0.9, yb + 1.0 + (k % 2) * 0.12, 0.05, 0.4 + 0.1 * (k % 2), 0.5, 0.03, (0.3, 0.22, 0.15))
    HERO_LIGHTS.append(dict(pos=list(f0.P(SU, yb + 2.3, 0.15)), color="#ffe0b0", range=2.2, energy=0.9, shadow=False))
    hcol(f0, SU - SW / 2, SU + SW / 2, -0.12, so + 0.03, yb, yb + 2.55)
    # 현관: 흰 기둥 둘 + 작은 박공 지붕, 돌 계단 셋, 유리 여닫이 두 짝(왼쪽 열림)
    po = 1.3
    for su in (-1, 1):
        cyl("paint_metal", f0.P(DU + su * (DW / 2 + 0.25), yb, po), (0, 1, 0), 2.75, 0.11, n=12, col=TR)
        fb(f0, "stone_cut", DU + su * (DW / 2 + 0.25), yb + 0.08, po, 0.32, 0.16, 0.32, (0.75, 0.73, 0.7))
        hcol(f0, DU + su * (DW / 2 + 0.25) - 0.13, DU + su * (DW / 2 + 0.25) + 0.13, po - 0.13, po + 0.13, yb, yb + 2.8)
    pw = DW + 1.0
    fb(f0, "paint_metal", DU, yb + 2.82, po / 2, pw + 0.2, 0.16, po + 0.3, TR)                                            # 들보
    for sv in (-1, 1):
        prim("roof_tile2", [Vector(f0.P(DU + sv * (pw / 2 + 0.2), yb + 2.9, -0.0)), Vector(f0.P(DU + sv * (pw / 2 + 0.2), yb + 2.9, po + 0.25)),
                            Vector(f0.P(DU, yb + 3.5, po + 0.25)), Vector(f0.P(DU, yb + 3.5, 0.0))],
             [(0, 1, 2, 3)] if sv < 0 else [(3, 2, 1, 0)], col=(0.5, 0.48, 0.46))
    prim("wood", [Vector(f0.P(DU - pw / 2 - 0.1, yb + 2.9, po + 0.2)), Vector(f0.P(DU + pw / 2 + 0.1, yb + 2.9, po + 0.2)),
                  Vector(f0.P(DU, yb + 3.42, po + 0.2))], [(0, 1, 2)], col=TR)                                    # 박공 삼각
    fb(f0, "stone_cut", DU, yb - 0.05, po / 2, pw, 0.1, po + 0.1, (0.75, 0.73, 0.7))                               # 현관 바닥
    for k in range(3):                                                                                             # 계단(기단 높이만큼)
        st_y = yb - 0.15 * (k + 1)
        fb(f0, "stone_cut", DU, (st_y + gmin - 0.2) / 2, po + 0.15 + 0.3 * k, pw, st_y - gmin + 0.2 + 0.1, 0.3, (0.72, 0.7, 0.66))
    hramp(f0, DU - pw / 2, DU + pw / 2, po + 1.05, po - 0.05, y0 - 0.6, y0, yb)
    hcol(f0, DU - pw / 2, DU + pw / 2, -0.1, po, y0 - 0.6, yb)
    for su in (-1, 1):
        fb(f0, "paint_metal", DU + su * (DW / 2 + 0.04), yb + 1.18, 0.0, 0.08, 2.36, 0.14, TR)                           # 문틀
    fb(f0, "paint_metal", DU, yb + 2.36, 0.0, DW + 0.16, 0.08, 0.14, TR)
    fb(f0, "glass", DU, yb + 2.48, 0.0, DW, 0.16, 0.02)                                                            # 문 위 欄間 유리
    for su, st in ((-1, True), (1, False)):
        use_add("hinge", f"studio_door{0 if su < 0 else 1}", f0, DU + su * DW / 2, yb + 0.01, -0.02,
                x=(-su * f0.t[0], 0, -su * f0.t[1]), toward=(-f0.n[0], 0, -f0.n[1]),
                w=DW / 2 - 0.02, h=2.3, thick=0.045, mat="wood", col=(0.35, 0.25, 0.18), window=True, angle=1.45, state=st)
    # 간판: 1·2층 사이 띠 위 큰 판(지어낸 이름)
    fb(f0, "wood", -0.4, y2 + 0.32, 0.1, 3.4, 0.62, 0.06, (0.3, 0.24, 0.18))
    decal("hero", f0.P(-0.4, y2 + 0.32, 0.135), 3.2, 0.55, rot(f0.yaw), 5)
    # 옆·뒤 창, 홈통, 계량기
    for g in G["sides"]:
        if in_bldg(*g.P(0, 0, 0.6)[0::2]): continue
        for u in (-g.L / 4, g.L / 4):
            window(g.P(u, y2 + 1.4, 0.0), g.yaw, 0.8, 1.3, kind="wood", depth_m="cloth", depth=0.05)
    bk = G["back"]                                                                                  # 뒤: 1층 창 둘 + 부엌 문, 2층 写場 창
    for u in (-bk.L / 3, bk.L / 3):
        window(bk.P(u, yb + 1.5, 0.0), bk.yaw, 1.2, 1.0, kind="wood", lattice=True, depth_m="shoji", depth=0.05)
        window(bk.P(u, y2 + 1.5, 0.0), bk.yaw, 1.6, 1.4, kind="wood", depth_m="cloth", depth=0.05)
    fb(bk, "wood_dark", 0, yb + 1.0, 0.02, 0.85, 2.0, 0.05, (0.4, 0.3, 0.2))
    fb(bk, "tin", 0, yb + 2.3, 0.35, 1.3, 0.04, 0.7, (0.6, 0.6, 0.58), rx=0.2)
    gf = G["sides"][0]
    cyl("metal_gutter", gf.P(gf.L / 2 - 0.15, yb, 0.08), (0, 1, 0), ye - yb, 0.04, n=8)
    HERO_POLY.append(_grow(b["p"], 0.15))


# ---- 旧街道 宿場 길가: 宿場 입구·枡形의 常夜灯, 枡形 모퉁이 道標, 本陣 문 옆 高札場, 町家 앞 天水桶·縁台·화분
def _lantern(x, z, s=1.0):
    y = hg(x, z); print(f"[kaido] lantern {x:.1f},{z:.1f}")
    fb_ = lambda m, yy, w, h, col=(0.62, 0.6, 0.56): box(m, (x, yy, z), (w * s, h * s, w * s), rot(0.3), col)
    fb_("stone_cut", y + 0.15 * s, 1.1, 0.3); fb_("stone_cut", y + 0.4 * s, 0.8, 0.2)
    cyl("stone_cut", (x, y + 0.5 * s, z), (0, 1, 0), 1.3 * s, 0.17 * s, n=8, col=(0.6, 0.58, 0.54))       # 竿
    fb_("stone_cut", y + 1.9 * s, 0.7, 0.2)                                                              # 中台
    fb_("wood", y + 2.3 * s, 0.55, 0.6, (0.3, 0.25, 0.2))                                                # 火袋(나무 격자)
    box("lamp", (x, y + 2.3 * s, z), (0.4 * s, 0.45 * s, 0.4 * s), rot(0.3), (1.0, 0.85, 0.6))
    prim("roof_tile", [Vector((x + a * 0.6 * s, y + 2.62 * s, z + c * 0.6 * s)) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))] +
         [Vector((x, y + 3.0 * s, z))], [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)], col=(0.45, 0.43, 0.4))
    cyl("stone_cut", (x, y + 3.0 * s, z), (0, 1, 0), 0.18 * s, 0.08 * s, n=8, col=(0.6, 0.58, 0.54))   # 宝珠
    HERO_LIGHTS.append(dict(pos=[x, y + 2.3 * s, z], color="#ffb060", range=5.0, energy=0.5, shadow=False))
    HERO_COL.append([[x + a * 0.55 * s, yy, z + c * 0.55 * s] for a in (-1, 1) for c in (-1, 1) for yy in (y - 0.5, y + 2.6 * s)])


def _signpost(F, u, o):
    y = hg(*F.P(u, 0, o)[0::2])
    fb(F, "stone_cut", u, y + 0.75, o, 0.26, 1.5, 0.26, (0.7, 0.68, 0.64))
    fb(F, "stone_cut", u, y + 1.53, o, 0.22, 0.06, 0.22, (0.66, 0.64, 0.6))
    for k in range(4):                                                                                   # 새긴 글 자국(읽히지 않는 홈)
        fb(F, "stone_cut", u - 0.06 + (k % 2) * 0.12, y + 1.25 - (k // 2) * 0.45, o + 0.131, 0.05, 0.35, 0.005, (0.42, 0.4, 0.38))
    hcol(F, u - 0.15, u + 0.15, o - 0.15, o + 0.15, y - 0.3, y + 1.55)


def _kosatsu(F, u, o):
    """高札場: 돌 기단 + 나무 기둥 둘 + 판 여럿 + 작은 기와 지붕 + 앞 대나무 울."""
    y = hg(*F.P(u, 0, o)[0::2]); W = 3.2
    fb(F, "stone_cut", u, y + 0.25, o, W + 0.4, 0.5, 1.2, (0.66, 0.64, 0.6))
    for su in (-1, 1): fb(F, "wood_dark", u + su * W / 2, y + 1.7, o, 0.14, 2.4, 0.14)
    fb(F, "wood_dark", u, y + 2.85, o, W + 0.2, 0.12, 0.16)
    for k in range(4):
        fb(F, "wood", u - W / 2 + 0.45 + k * (W - 0.9) / 3, y + 1.95, o + 0.08, 0.66, 0.95 - (k % 2) * 0.15, 0.03, (0.78, 0.7, 0.55))
    fb(F, "roof_tile", u, y + 3.05, o, W + 0.8, 0.06, 1.1, (0.55, 0.52, 0.5), rx=0.0)
    for sv in (-1, 1): fb(F, "roof_tile", u, y + 3.15, o + sv * 0.3, W + 0.8, 0.05, 0.62, (0.5, 0.48, 0.45), rx=sv * 0.35)
    for k in range(9):                                                                                   # 竹矢来(낮은 대 울)
        fb(F, "wood", u - W / 2 + k * W / 8, y + 0.95, o + 0.9, 0.04, 0.9, 0.04, (0.6, 0.6, 0.4))
    for yy in (y + 0.8, y + 1.3): fb(F, "wood", u, yy, o + 0.9, W + 0.1, 0.04, 0.04, (0.6, 0.6, 0.4))
    hcol(F, u - W / 2 - 0.2, u + W / 2 + 0.2, o - 0.6, o + 0.95, y - 0.3, y + 2.9)


def _tensui(F, u, o):
    """天水桶: 나무 통 위에 작은 물통 셋 피라미드."""
    y = hg(*F.P(u, 0, o)[0::2])
    cyl("wood", F.P(u, y, o), (0, 1, 0), 0.75, 0.42, 0.38, n=14, col=(0.45, 0.33, 0.22))
    for yy in (y + 0.15, y + 0.6): cyl("metal_dark", F.P(u, yy, o), (0, 1, 0), 0.04, 0.43, n=14)
    cyl("water", F.P(u, y + 0.7, o), (0, 1, 0), 0.02, 0.36, n=12)
    for k, (a, c) in enumerate(((-0.17, 0), (0.17, 0), (0, 0))):
        cyl("wood", F.P(u + a, y + 0.76 + (0.26 if k == 2 else 0), o + c), (0, 1, 0), 0.25, 0.13, 0.11, n=10, col=(0.7, 0.3, 0.2))
    hcol(F, u - 0.45, u + 0.45, o - 0.45, o + 0.45, y - 0.3, y + 1.1)


def _bench(F, u, o):
    y = hg(*F.P(u, 0, o)[0::2])
    fb(F, "wood", u, y + 0.42, o, 1.6, 0.05, 0.55, (0.55, 0.42, 0.3))
    for su in (-1, 1):
        for sv in (-1, 1): fb(F, "wood", u + su * 0.7, y + 0.2, o + sv * 0.2, 0.06, 0.4, 0.06, (0.5, 0.38, 0.27))
    hcol(F, u - 0.8, u + 0.8, o - 0.28, o + 0.28, y - 0.2, y + 0.45)


def kaido_dress(roads):
    """宿場 구간 길가 소품. 길 중심선에서 폭/2 + 0.6 바깥, 집·틈·문 앞은 피함."""
    rr = random.Random(1603)
    shuku = [r for r in roads if r.get("name") == "宿場"]
    if not shuku: return
    P = np.array(shuku[0]["pts"], float)[:, :2]; w = shuku[0]["w"]
    cs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    def at(s_, side, off):
        k = min(max(int(np.searchsorted(cs, s_)), 1), len(P) - 1); t = P[k] - P[k - 1]; t = t / np.linalg.norm(t)
        n = np.array([-t[1], t[0]]) * side
        c = np.array([np.interp(s_, cs, P[:, 0]), np.interp(s_, cs, P[:, 1])]) + n * off
        return mkface((float(c[0]), float(c[1])), (float(-n[0]), float(-n[1])), 1.0), c
    for lx, lz, ls in ((P[0][0] + 0.5, P[0][1] - (w / 2 + 1.0), 1.0), (P[0][0] + 0.5, P[0][1] + w / 2 + 1.0, 1.0),   # 宿場 서쪽 입구(見付) 양쪽
                       (27.4, 8.6, 0.9)):                                                                            # 枡形 안 모퉁이
        if in_bldg(lx, lz) or road_dist(lx, lz) < 0.3: print("[kaido] lantern skip", lx, lz); continue
        _lantern(lx, lz, ls)
    F, _ = at(cs[-1] - 1.0, -1, w / 2 + 0.6); _signpost(F, 0, 0)        # 枡形 모퉁이 道標
    F = mkface((-40.0, 3.0), (0.0, -1.0), 1.0)                          # 本陣 문(-40, 7.6) 옆, 길 쪽을 봄
    for uk in (4.6, -4.6):
        q = F.P(uk, 0, -0.6)
        if not any(in_bldg(q[0] + a, q[2] + c) for a in (-1.8, 1.8) for c in (-0.7, 0.7)):
            _kosatsu(F, uk, -0.6); print("[kaido] kosatsu", round(q[0], 1), round(q[2], 1)); break
    s_ = 6.0; k = 0
    while s_ < cs[-1] - 4:
        side = 1 if k % 2 else -1
        F, c = at(s_, side, w / 2 - 0.2)
        if not (in_bldg(c[0], c[1], 0.3) or in_gap(c[0], c[1], 0.5) or abs(c[0] + 40) < 4.5 or abs(c[0] - 1.6) < 3.5):
            kind = rr.choice(("tensui", "tensui", "bench", "pots"))
            if kind == "tensui": _tensui(F, 0, 0)
            elif kind == "bench": _bench(F, 0, 0)
            else:
                y = hg(c[0], c[1])
                for j in range(rr.randint(2, 4)):
                    u = -0.6 + j * 0.4
                    cyl("pot", F.P(u, y, 0), (0, 1, 0), 0.3, 0.15, 0.12, n=10, col=(0.5, 0.36, 0.26))
                    blob("leaf", F.P(u, y + 0.45, 0), (0.22, 0.25, 0.22), sub=1, col=(0.4, 0.56, 0.3))
            print(f"[kaido] {kind} s={s_:.0f} side={side}")
        s_ += rr.uniform(5.5, 9.0); k += 1
