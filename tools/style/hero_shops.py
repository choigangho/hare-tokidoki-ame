# 집 한 채씩 손으로 짓기(무작위 배정 대신). build_town9_detail.py 가 exec 로 읽음(같은 전역 공유).
# 집은 땅 위 가운데 점(x, z)으로 찾음 → 마을 자료 순서가 바뀌어도 같은 집에 붙음.
# 재질은 bake_hero.py 에서 그 집에 필요한 것만 굽는다.


def _grow(P, d):
    """네모를 가운데에서 d m 바깥으로 넓힘(경계 위 벽 삼각형도 안에 들게)."""
    P = np.array(P, float); c = P.mean(0)
    return [[float(x), float(z)] for x, z in (c + (q - c) * (1 + d / max(np.linalg.norm(q - c), 1e-6)) for q in P)]


def hero_trim(B):
    """손으로 짓는 집 땅이 우선: 겹친 옆집 네모를 그 집 옆 변(바깥쪽 반평면)으로 잘라 네 점이 남으면 바꿔 끼움."""
    for (hx, hz) in HERO:
        hb = next((b for b in B if abs(np.mean([p[0] for p in b["p"]]) - hx) < 1.5 and abs(np.mean([p[1] for p in b["p"]]) - hz) < 1.5), None)
        if hb is None: continue
        HP = np.array(hb["p"], float); hc = HP.mean(0)
        for b in B:
            if b is hb: continue
            P = np.array(b["p"], float); c = P.mean(0)
            if np.linalg.norm(c - hc) > 15: continue
            # 옆집 쪽을 향한 이 집의 변
            best = None
            for k in range(4):
                a, e = HP[k], HP[(k + 1) % 4]; t = e - a; n = np.array([t[1], -t[0]]) / np.linalg.norm(t)
                if np.dot(n, (a + e) / 2 - hc) < 0: n = -n
                s_ = np.dot(c - (a + e) / 2, n)
                if best is None or s_ > best[0]: best = (s_, a, n)
            _, a, n = best
            d = (P - a) @ n                                  # 바깥 쪽이 +, 이 집 안쪽이 -
            if (d >= -0.01).all() or (d < 0).all(): continue
            out = []
            for i in range(4):
                p, q = P[i], P[(i + 1) % 4]; dp, dq = d[i], d[(i + 1) % 4]
                if dp >= 0: out.append(p)
                if (dp >= 0) != (dq >= 0):
                    out.append(p + (q - p) * dp / (dp - dq))
            if len(out) == 4:
                HERO_POLY.append(_grow(b["p"], 0.15))                              # 원래 땅의 충돌은 빼고
                b["p"] = [[float(x), float(z)] for x, z in out]
                yb_ = b["y"]                                                         # 잘린 땅으로 충돌 상자를 다시
                HERO_COL.append([[float(x), yy, float(z)] for x, z in out for yy in (yb_ - 1.0, yb_ + b["h"] + 2.0)])
                print("hero trim", [round(float(v), 1) for v in c])


def hero_export(B, path):
    """손으로 지은 집 자리(땅 네모 + 둘레 3 m)를 Godot 에 넘김 → 설계도 덩어리의 처마·차양을 거기서 안 그림."""
    out = []
    for b in B:
        if _hero_find(b):
            P = np.array(b["p"], float); n = _hero_frame(b)["front"].n
            Q = np.vstack([P, P + np.array(n) * 3.0])                                   # 앞으로 3 m 까지만(옆집 처마는 둠)
            out.append([float(Q[:, 0].min() - 0.2), float(Q[:, 1].min() - 0.2), float(Q[:, 0].max() + 0.2), float(Q[:, 1].max() + 0.2)])
    json.dump({"rects": out, "lights": HERO_LIGHTS, "polys": HERO_POLY, "boxes": HERO_COL}, open(path, "w"))


def _hero_find(b):
    c = np.array(b["p"], float).mean(0)
    for (hx, hz), fn in HERO.items():
        if abs(c[0] - hx) < 1.5 and abs(c[1] - hz) < 1.5:
            return fn
    return None


def _hero_frame(b):
    """_house 와 같은 규칙으로 축·네 면·앞면을 구함."""
    P = np.array(b["p"], float); c = P.mean(0)
    e0, e1, e2, e3 = P[1] - P[0], P[2] - P[1], P[3] - P[2], P[0] - P[3]
    Lu = (np.linalg.norm(e0) + np.linalg.norm(e2)) / 2; Lv = (np.linalg.norm(e1) + np.linalg.norm(e3)) / 2
    U = (e0 - e2); U = U / (np.linalg.norm(U) + 1e-9); V = np.array([-U[1], U[0]])
    hu, hv = Lu / 2 - 0.02, Lv / 2 - 0.02
    cx, cz = float(c[0]), float(c[1])
    F = faces_of((cx, cz), (float(U[0]), float(U[1])), (float(V[0]), float(V[1])), hu, hv)
    dist = [road_dist(f.c[0] + f.n[0] * 2.5, f.c[1] + f.n[1] * 2.5) for f in F]
    fi = int(np.argmin(dist))
    return dict(cx=cx, cz=cz, U=U, V=V, hu=hu, hv=hv, yaw=yaw_of(U[0], U[1]), F=F, front=F[fi], back=F[fi ^ 1],
                sides=[F[i] for i in range(4) if i not in (fi, fi ^ 1)])


def hcol(face, u0, u1, o0, o1, ya, yb_):
    """걷기 충돌 상자(8 점) → hero_<ver>.json → Godot 가 볼록 모양으로 붙임."""
    HERO_COL.append([list(face.P(u, y, o)) for u in (u0, u1) for o in (o0, o1) for y in (ya, yb_)])


def shop_niku(b):
    """쇼와 30년대 정육점, 간판건축(看板建築).
    사진 기준: 2층 정면을 평평한 동판(一文字葺き, 녹청)으로 막아 맞배지붕을 가림, 위에 돌림띠와 가운데 솟은 머리.
    2층 창 둘 + 쇠 난간. 1층은 통째로 열린 가게: 흰 타일 안벽, 앞에 흰 법랑 진열장(유리 위에 고기 쟁반),
    오른쪽 드나드는 곳에 짧은 포렴, 위에 함석 차양. 옆·뒤는 칠한 모르타르, 지붕은 함석."""
    G = _hero_frame(b); f0 = G["front"]; F = G["F"]; r = rot(G["yaw"])
    DEP = 1.2                               # 가게는 1.2 m 안으로 들임 → 간판벽이 원래 벽선(f0)에 섬
    f = Face((f0.c[0] - f0.n[0] * DEP, f0.c[1] - f0.n[1] * DEP), f0.t, f0.n, f0.L)
    cx, cz, hu, hv = G["cx"], G["cz"], G["hu"], G["hv"]
    def W(u, y, v): return (cx + G["U"][0] * u + G["V"][0] * v, y, cz + G["U"][1] * u + G["V"][1] * v)
    y0 = b["y"]; yb = y0 + 0.15
    f1, f2 = 3.0, 2.7                       # 가게 층은 높게
    ye = yb + f1 + f2                       # 처마(벽 위)
    top = ye + 1.6                          # 간판벽 위
    L = f.L
    gmin = min(hg(*W(su * hu, 0, sv * hv)[::2]) for su in (-1, 1) for sv in (-1, 1))
    box("concrete", W(0, (min(gmin, y0) - 0.3 + yb) / 2, 0), (2 * hu + 0.06, yb - min(gmin, y0) + 0.3, 2 * hv + 0.06), r, tint(0.05))
    wallc = (0.93, 0.90, 0.83)              # 옆·뒤: 바랜 크림색 모르타르
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    sx_, sz_ = (2 * hu - DEP, 2 * hv) if alongU else (2 * hu, 2 * hv - DEP)
    bc = (cx - f0.n[0] * DEP / 2, cz - f0.n[1] * DEP / 2)
    box("plaster_old", (bc[0], yb + (f1 + f2) / 2, bc[1]), (sx_, f1 + f2, sz_), r, wallc)
    box("concrete", (bc[0], yb + f1, bc[1]), (sx_ + 0.06, 0.1, sz_ + 0.06), r, tint(0.03))      # 층 띠
    depth = (2 * hu if alongU else 2 * hv) - DEP
    hcol(f, -L / 2, L / 2, -depth, 0.0, y0 - 1.0, top)                                         # 몸통(들인 가게 뒤)
    HERO_POLY.append(_grow(b["p"], 0.15))
    # ---- 1층 가게
    yo = yb + 2.6                           # 가게 입구 위 끝
    gw = L - 0.5
    box("tile100", f.P(0, yb + 1.3, 0.012), (gw, 2.6, 0.02), f.r)                         # 흰 타일 안벽
    box("porcelain", f.P(0, yo - 0.03, 0.6), (gw, 0.04, 1.2), f.r, (0.9, 0.9, 0.88))            # 가게 천장
    for i in range(3):                                                                         # 형광등 빛(Godot 에서 OmniLight)
        HERO_LIGHTS.append(dict(pos=list(f.P(-gw / 3 + i * gw / 3, yo - 0.25, 0.7)), color="#eef3ff", range=3.2, energy=0.9, shadow=False))
    for i in range(3):                                                                         # 형광등
        box("lamp", f.P(-gw / 3 + i * gw / 3, yo - 0.08, 0.6), (1.2, 0.04, 0.05), f.r)
    for su in (-1, 1):                                                                         # 양 끝 기둥(타일 붙인 모르타르)
        box("tile100", f.P(su * (L / 2 - 0.13), yb + 1.3, 0.6), (0.26, 2.6, 1.2), f.r)
    for su in (-1, 1):
        hcol(f, su * (L / 2 - 0.13) - 0.13, su * (L / 2 - 0.13) + 0.13, 0.0, 1.2 + 0.14, y0 - 0.5, top)   # 양 끝 기둥·간판벽 옆
    # 진열장: 왼쪽 2/3, 흰 법랑 몸통 + 비스듬한 유리 + 고기 쟁반
    sw = gw * 0.62; su0 = -gw / 2 + sw / 2 + 0.1
    box("porcelain", f.P(su0, yb + 0.4, 0.95), (sw, 0.8, 0.6), f.r, (0.95, 0.95, 0.92))
    box("metal_light", f.P(su0, yb + 0.06, 1.0), (sw, 0.12, 0.5), f.r, (0.5, 0.5, 0.5))      # 걸레받이
    box("porcelain", f.P(su0, yb + 0.81, 0.95), (sw, 0.02, 0.6), f.r, (0.85, 0.85, 0.83))      # 진열 바닥
    trays = [(0.68, 0.16, 0.16), (0.78, 0.30, 0.30), (0.86, 0.62, 0.55), (0.70, 0.22, 0.20), (0.92, 0.85, 0.78)]
    u = su0 - sw / 2 + 0.12
    while u < su0 + sw / 2 - 0.2:
        tw_ = R.uniform(0.28, 0.4)
        box("plastic", f.P(u + tw_ / 2, yb + 0.835, 0.95), (tw_, 0.03, 0.4), f.r, (0.95, 0.95, 0.95))   # 흰 쟁반
        box("plastic", f.P(u + tw_ / 2, yb + 0.86, 0.95), (tw_ - 0.06, 0.03, 0.32), f.r, R.choice(trays))
        box("sign", f.P(u + tw_ / 2, yb + 0.9, 1.18), (0.09, 0.05, 0.005), f.r, (0.98, 0.98, 0.95))  # 값표
        u += tw_ + 0.04
    HERO_LIGHTS.append(dict(pos=list(f.P(su0, yb + 1.15, 0.9)), color="#ffd6cc", range=1.6, energy=0.7, shadow=False))   # 진열장 안 고기용 분홍빛 등
    hcol(f, su0 - sw / 2, su0 + sw / 2, 0.0, 1.25, y0 - 0.5, yb + 1.25)                      # 진열장
    gl = f.r @ Matrix.Rotation(-0.35, 3, 'X')
    box("glass_clear", f.P(su0, yb + 1.02, 1.2), (sw, 0.42, 0.006), gl)                       # 앞 유리(비스듬)
    box("glass_clear", f.P(su0, yb + 1.21, 0.95), (sw, 0.006, 0.5), f.r)                       # 위 유리
    for sx in (-1, 1):
        box("metal_light", f.P(su0 + sx * sw / 2, yb + 1.02, 0.95), (0.03, 0.42, 0.6), f.r)
    box("metal_light", f.P(su0, yb + 0.6, 0.66), (sw, 0.03, 0.03), f.r)                       # 안쪽 손잡이 줄
    # 뒤 선반·저울
    box("metal_light", f.P(su0, yb + 1.0, 0.25), (sw, 0.04, 0.4), f.r, (0.85, 0.85, 0.85))
    box("porcelain", f.P(su0 + 0.4, yb + 1.12, 0.95), (0.3, 0.2, 0.25), f.r, (0.95, 0.95, 0.92))  # 저울
    # 오른쪽 드나드는 곳: 짧은 포렴(짙은 남색) 세 폭
    eu = su0 + sw / 2 + (gw - sw - 0.1) / 2; ew = gw - sw - 0.25
    for i in range(3):
        box("cloth", f.P(eu - ew / 3 + i * ew / 3, yo - 0.42, 0.08), (ew / 3 - 0.05, 0.75, 0.01), f.r, (0.16, 0.2, 0.32))
    box("wood_dark", f.P(eu, yo - 0.04, 0.08), (ew + 0.1, 0.03, 0.03), f.r)
    box("terrazzo", f.P(0, y0 + 0.04, 0.6), (gw, 0.1, 1.2), f.r, tint(0.04))                    # 테라초 바닥
    # 함석 차양 + 받침쇠
    box("kakunami", f.P(0, yo + 0.25, 1.55), (L + 0.1, 0.03, 0.95), f.r @ Matrix.Rotation(-0.22, 3, 'X'), (0.8, 0.82, 0.8))
    for su in (-1, 0, 1):
        box("metal_dark", f.P(su * (L / 2 - 0.3), yo + 0.1, 1.5), (0.03, 0.03, 0.9), f.r @ Matrix.Rotation(0.5, 3, 'X'))
    box("sign", f.P(0, yo + 0.1, 2.0), (L + 0.12, 0.16, 0.03), f.r, (0.80, 0.82, 0.78))      # 차양 앞 막이판(칠한 함석)
    # 안벽: 나무 값표 한 줄 + 달력 + 안쪽 방으로 드는 문(포렴)
    for i in range(9):
        box("wood", f.P(su0 - sw / 2 + 0.25 + i * (sw - 0.5) / 8, yb + 1.95, 0.03), (0.12, 0.32, 0.015), f.r, (0.95, 0.9, 0.78))
        box("sign", f.P(su0 - sw / 2 + 0.25 + i * (sw - 0.5) / 8, yb + 1.98, 0.04), (0.03, 0.18, 0.004), f.r, (0.15, 0.1, 0.08))
    box("sign", f.P(su0 - sw / 2 + 0.25 + 9 * (sw - 0.5) / 8 + 0.1, yb + 1.85, 0.03), (0.32, 0.45, 0.01), f.r, (0.95, 0.94, 0.9))   # 달력
    box("sign", f.P(su0 - sw / 2 + 0.25 + 9 * (sw - 0.5) / 8 + 0.1, yb + 2.0, 0.036), (0.28, 0.1, 0.004), f.r, (0.75, 0.15, 0.12))
    box("interior", f.P(eu, yb + 0.95, 0.03), (0.85, 1.9, 0.02), f.r)                          # 안쪽 문 자리
    for i in range(2):
        box("cloth", f.P(eu - 0.21 + i * 0.42, yb + 1.55, 0.05), (0.39, 0.7, 0.01), f.r, (0.85, 0.82, 0.72))
    # ---- 2층 간판벽(동판): 창 구멍 둘을 남기고 조각으로 붙임
    o = 0.12; z = DEP                      # 간판벽 앞면 = 가게 앞(1.2 m 나옴)과 같은 선
    ww, wh = 1.5, 1.05; wy = yb + f1 + 1.25; wu = (-L / 4 - 0.1, L / 4 + 0.1)
    def panel(u0, u1, ya, yc_):
        if u1 - u0 > 0.01 and yc_ - ya > 0.01:
            box("doban", f.P((u0 + u1) / 2, (ya + yc_) / 2, z + o / 2), (u1 - u0, yc_ - ya, o), f.r)
    lo, hi = wy - wh / 2, wy + wh / 2
    panel(-L / 2, L / 2, yo, lo)                                                                # 창 아래
    panel(-L / 2, L / 2, hi, top)                                                               # 창 위 ~ 머리
    edges = [-L / 2, wu[0] - ww / 2, wu[0] + ww / 2, wu[1] - ww / 2, wu[1] + ww / 2, L / 2]
    for a_, b_ in ((edges[0], edges[1]), (edges[2], edges[3]), (edges[4], edges[5])):
        panel(a_, b_, lo, hi)
    box("doban", f.P(0, top + 0.18, z + 0.03), (2.4, 0.36, o + 0.06), f.r)                    # 가운데 솟은 머리
    box("doban", f.P(0, top + 0.4, z + 0.1), (2.6, 0.08, 0.3), f.r, (0.85, 0.85, 0.85))       # 머리 갓
    box("doban", f.P(0, top - 0.02, z + 0.12), (L + 0.16, 0.12, 0.34), f.r, (0.85, 0.85, 0.85))  # 위 돌림띠
    box("doban", f.P(0, top - 0.22, z + 0.15), (L + 0.08, 0.05, 0.08), f.r, (0.85, 0.85, 0.85)) # 띠 아래 쇠시리
    box("doban", f.P(0, yo + 0.05, z + 0.13), (L + 0.08, 0.1, 0.12), f.r, (0.85, 0.85, 0.85))   # 가게 위 띠
    for su in (-1, 1):                                                                          # 양 끝 붙임기둥
        box("doban", f.P(su * (L / 2 - 0.09), (yo + top) / 2, z + o + 0.03), (0.18, top - yo, 0.06), f.r, (0.9, 0.9, 0.9))
    # 간판벽 뒤 빈칸 막기(옆에서 보면 판이 얇은 벽으로 보이게): 위에 덮개, 옆에 판
    box("tin", f.P(0, top - 0.05, z / 2), (L, 0.04, z), f.r, (0.5, 0.52, 0.5))
    for su in (-1, 1):
        box("plaster_old", f.P(su * (L / 2 - 0.03), (yo + top) / 2, z / 2), (0.06, top - yo, z), f.r, wallc)
    # 가게 이름: 머리 아래 검은 나무판 + 지어낸 이름
    box("sign", f.P(0, top - 0.62, z + o + 0.02), (2.9, 0.55, 0.04), f.r, (0.12, 0.1, 0.08))
    decal("signh", f.P(0, top - 0.62, z + o + 0.045), 2.8, 0.47, f.r, 59)   # 59 = 石原精肉店(bake_signs 순서)
    # 2층 창(나무 틀 미서기) + 쇠 난간
    for u in wu:
        window(f.P(u, wy, z + o), f.yaw, ww, wh, kind="wood", depth_m="shoji")
        ff = Face((f.c[0] + f.n[0] * (z + o), f.c[1] + f.n[1] * (z + o)), f.t, f.n, f.L)
        window_plus(ff, u, wy, ww, wh)                                                          # 커튼·창턱
        ry = lo - 0.02
        for k in range(13):
            box("metal_dark", f.P(u - ww / 2 + k * ww / 12, ry + 0.3, z + o + 0.2), (0.016, 0.58, 0.016), f.r)
        box("metal_dark", f.P(u, ry + 0.6, z + o + 0.2), (ww + 0.1, 0.03, 0.04), f.r)
        box("metal_dark", f.P(u, ry + 0.05, z + o + 0.2), (ww + 0.1, 0.02, 0.03), f.r)
        for sx in (-1, 1):
            box("metal_dark", f.P(u + sx * (ww / 2 + 0.03), ry + 0.3, z + o + 0.1), (0.02, 0.02, 0.2), f.r)
    # 내민 세로 간판은 뺌: 구운 세로 간판에 이 집 이름이 없음(다른 이름이 걸리면 어색)
    # ---- 옆·뒤: 2층 나무 창 + 창 위 함석 차양, 뒤는 실외기·홈통
    for g in G["sides"] + [G["back"]]:
        n = max(1, int(g.L / 3.2))
        for i in range(n):
            uu = -g.L / 2 + g.L * (i + 0.5) / n
            if g is not G["back"] and abs(uu) > g.L / 2 - 1.6: continue
            if in_bldg(*g.P(uu, 0, 0.5)[0::2]): continue
            window(g.P(uu, yb + f1 + 1.3, 0.0), g.yaw, 1.2, 1.0, kind="wood", depth_m="shoji")
            hood(g, uu, yb + f1 + 1.3 + 0.5, 1.2)
    for g in (G["back"],):
        cyl("metal_gutter", g.P(g.L / 2 - 0.12, yb, 0.08), (0, 1, 0), f1 + f2, 0.035, n=8)
        uu = R.uniform(-g.L / 4, g.L / 4)
        box("plastic", g.P(uu, y0 + 0.31, 0.2), (0.8, 0.58, 0.3), g.r, tint(0.04))
        cyl("interior", g.P(uu, y0 + 0.31, 0.355), (g.n[0], 0, g.n[1]), 0.01, 0.2, n=14)
    wall_pipes(G["sides"][0], y0, yb, f1 + f2)
    p = f.P(L / 2 - 0.4, top - 0.3, z + o + 0.05); box("metal_dark", p, (0.12, 0.06, 0.12), f.r); DROPS.append(Vector(p))
    # ---- 지붕: 함석 맞배, 몸통(들인 만큼 뺀 땅)에 얹음 → 앞 박공은 간판벽 뒤에 숨음
    hu2, hv2 = (hu - DEP / 2, hv) if alongU else (hu, hv - DEP / 2)
    ridge_v = not alongU                    # 용마루는 앞뒤 방향(앞에서 보면 박공이지만 간판벽이 가림)
    if ridge_v:
        roof_gable(bc[0], bc[1], hu2, hv2, ye, 0.3, 0.35, 0.0, G["yaw"], "tin", rafters=False, wave_seg=6, gutter=True)
    else:
        roof_gable(bc[0], bc[1], hv2, hu2, ye, 0.3, 0.35, 0.0, G["yaw"] + math.pi / 2, "tin", rafters=False, wave_seg=6, gutter=True)
    a_, b_ = (hu2, hv2) if ridge_v else (hv2, hu2)
    yw_ = G["yaw"] if ridge_v else G["yaw"] + math.pi / 2
    for sv in (-1, 1):
        tri = [Vector((-a_, ye, sv * b_)), Vector((a_, ye, sv * b_)), Vector((0, ye + a_ * 0.3, sv * b_))]
        prim("plaster_old", [Vector((bc[0], 0, bc[1])) + rot(yw_) @ v for v in tri], [(0, 1, 2)], wallc)

HERO_COL = []                             # 걷기 충돌 상자(8 점씩)
HERO_POLY = []                            # 설계도 집 덩어리(bld_*)를 뺄 땅 네모
HERO_LIGHTS = []                          # 손으로 지은 집의 불빛 → hero_<ver>.json
HERO = {(136.73, -3.32): shop_niku}       # 東の道 북쪽 줄 가게(쇼와 30년대 2층)
