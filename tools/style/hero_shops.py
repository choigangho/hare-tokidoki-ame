# 집 한 채씩 손으로 짓기(무작위 배정 대신). build_town9_detail.py 가 exec 로 읽음(같은 전역 공유).
# 집은 땅 위 가운데 점(x, z)으로 찾음 → 마을 자료 순서가 바뀌어도 같은 집에 붙음.
# 재질은 bake_hero.py 에서 그 집에 필요한 것만 굽는다.


def _grow(P, d):
    """네모를 가운데에서 d m 바깥으로 넓힘(경계 위 벽 삼각형도 안에 들게)."""
    P = np.array(P, float); c = P.mean(0)
    return [[float(x), float(z)] for x, z in (c + (q - c) * (1 + d / max(np.linalg.norm(q - c), 1e-6)) for q in P)]


def hero_trim(B):
    """손으로 짓는 집 땅이 우선: 겹친 옆집 네모를 그 집 옆 변(바깥쪽 반평면)으로 잘라 네 점이 남으면 바꿔 끼움."""
    heroes = [b for b in B if _hero_find(b)]                 # 손으로 짓는 집끼리는 서로 자르지 않음(먼저 찾아 둠)
    for hb in heroes:
        HP = np.array(hb["p"], float); hc = HP.mean(0)
        for b in B:
            if any(b is h for h in heroes): continue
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
    json.dump({"rects": out, "lights": HERO_LIGHTS, "polys": HERO_POLY, "boxes": HERO_COL, "use": HERO_USE}, open(path, "w"))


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


def _v(x): return [round(float(c), 4) for c in x]


def use_add(kind, id_, face, u, y, o, **kw):
    """손으로 쓰는 것(Godot world/kit/*.gd 가 만듦): 위치 = face.P(u, y, o), 가로 방향 = face 의 t."""
    t = (face.t[0], 0.0, face.t[1])
    if "x" in kw:                                   # 가로 방향을 세계 방향으로 직접(경첩 → 손잡이)
        x = kw.pop("x"); t = (x[0], 0.0, x[-1])
    if "z" in kw:                                   # 앞(Godot 기저 Z = t × 위)이 이 세계 방향을 보게
        z = kw.pop("z"); t = (z[-1], 0.0, -z[0])
    d = dict(type=kind, id=id_, pos=_v(face.P(u, y, o)), t=_v(t))
    for k, v in kw.items():
        d[k] = _v(v) if isinstance(v, (tuple, list)) else v
    HERO_USE.append(d)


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
    depth = (2 * hu if alongU else 2 * hv) - DEP
    WT = 0.15; RD = max(2.6, min(depth - 0.9, 4.2))                                            # 가게 뒤 작업장(作業場) 깊이
    IU = L / 2 - WT; O0 = -WT; O1 = -RD - WT                                                    # 작업장 안: u ±IU, o O1..O0
    yc = yb + f1 - 0.1                                                                          # 작업장 천장
    print(f"[niku] L={L:.2f} depth={depth:.2f} RD={RD:.2f} room_c={[round(float(v), 2) for v in f.P(0, yb, (O0 + O1) / 2)]}")
    fb(f, "plaster_old", 0, (yc + ye) / 2, -depth / 2, L, ye - yc, depth, wallc)                  # 2층
    # 작업장 뒤: 살림채 덩어리 + 왼쪽(−u) 벽 따라 통로(通り土間) → 옆벽 끝 뒷문(勝手口)으로 찻집 뒷마당에 나감
    CW = 1.1; CU1 = -IU + CW; OB = -depth + WT; od = OB + 0.55                                  # 통로 폭, 통로 끝, 뒷문 가운데
    fb(f, "plaster_old", (CU1 + L / 2) / 2, (yb + yc) / 2, (O1 - depth) / 2, L / 2 - CU1, yc - yb, depth + O1, wallc)  # 살림채
    fb(f, "plaster_old", (-L / 2 + CU1) / 2, (yb + yc) / 2, (OB - depth) / 2, CU1 + L / 2, yc - yb, WT, wallc)        # 통로 끝 벽
    for su in (-1, 1):
        fb(f, "plaster_old", su * (L / 2 - WT / 2), (yb + yc) / 2, O1 / 2, WT, yc - yb, -O1, wallc)  # 작업장 옆 벽
    for a_, b_ in ((O1, od + 0.45), (od - 0.45, OB)):                                            # 통로 옆벽(뒷문 구멍 남김)
        fb(f, "plaster_old", -L / 2 + WT / 2, (yb + yc) / 2, (a_ + b_) / 2, WT, yc - yb, a_ - b_, wallc)
        hcol(f, -L / 2, -IU, b_, a_, yb, yc)
    fb(f, "plaster_old", -L / 2 + WT / 2, (yb + 1.9 + yc) / 2, od, WT, yc - yb - 1.9, 0.9, wallc)
    hcol(f, -L / 2, -IU, od - 0.45, od + 0.45, yb + 1.9, yc)
    box("concrete", (bc[0], yb + f1, bc[1]), (sx_ + 0.06, 0.1, sz_ + 0.06), r, tint(0.03))      # 층 띠
    hcol(f, -L / 2, L / 2, -depth, 0.0, y0 - 1.0, yb)                                           # 바닥(작업장)
    hcol(f, -L / 2, L / 2, -depth, 0.0, yc, top)                                                # 2층
    hcol(f, CU1, L / 2, -depth, O1, yb, yc)                                                     # 살림채
    hcol(f, -L / 2, CU1, -depth, OB, yb, yc)                                                    # 통로 끝 벽
    hcol(f, -L / 2, -IU, O1, 0.0, yb, yc); hcol(f, IU, L / 2, O1, 0.0, yb, yc)                  # 작업장 옆 벽
    niku_back(f, L, yb, yc, IU, O1, CU1, OB, od, wallc)
    HERO_POLY.append(_grow(b["p"], 0.15))
    # ---- 1층 가게
    yo = yb + 2.6                           # 가게 입구 위 끝
    gw = L - 0.5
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
    niku_room(f, L, gw, yb, yo, yc, eu, IU, O0, O1, WT, wallc)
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

def niku_room(f, L, gw, yb, yo, yc, eu, IU, O0, O1, WT, wallc):
    """정육점 뒤 작업장(作業場): 가게 안벽 문(포렴)으로 들어감. 흰 타일 허리벽, 콘크리트 바닥 + 배수 홈,
    업무용 나무 냉장고(한쪽 문은 E 로 엶, 안에 고기), 가운데 두꺼운 도마대, 뒤에 스테인리스 작업대 + 고기 가는 기계,
    구석 개수대(꼭지는 E 로 틂), 앞치마·장화 걸이, 칼 걸이, 형광등 둘(문 옆 스위치로 켜고 끔)."""
    DW, DH = 0.9, 2.0
    # 가게 쪽 안벽(타일) + 작업장 쪽 앞 벽: 문 구멍 남기고
    for a_, b_ in ((-gw / 2, eu - DW / 2), (eu + DW / 2, gw / 2)):
        fb(f, "tile100", (a_ + b_) / 2, yb + 1.3, 0.012, b_ - a_, 2.6, 0.02)
    fb(f, "tile100", eu, (yb + DH + yo) / 2, 0.012, DW, yo - yb - DH, 0.02)
    for a_, b_ in ((-IU, eu - DW / 2), (eu + DW / 2, IU)):
        fb(f, "plaster_old", (a_ + b_) / 2, (yb + yc) / 2, -WT / 2, b_ - a_, yc - yb, WT - 0.004, wallc)
        hcol(f, a_, b_, O0, 0.0, yb, yc)
    fb(f, "plaster_old", eu, (yb + DH + yc) / 2, -WT / 2, DW, yc - yb - DH, WT - 0.004, wallc)
    hcol(f, eu - DW / 2, eu + DW / 2, O0, 0.0, yb + DH, yc)
    for su in (-1, 1):                                                                            # 문틀
        fb(f, "wood_dark", eu + su * (DW / 2 + 0.03), yb + DH / 2, -WT / 2, 0.06, DH, WT + 0.04)
    fb(f, "wood_dark", eu, yb + DH + 0.03, -WT / 2, DW + 0.12, 0.06, WT + 0.04)
    use_add("hinge", "niku_inner", f, eu - DW / 2 + 0.01, yb + 0.01, -WT + 0.025, x=(f.t[0], 0, f.t[1]), toward=(-f.n[0], 0, -f.n[1]),
            w=DW - 0.02, h=DH - 0.03, thick=0.04, mat="wood", col=(0.62, 0.5, 0.38), window=True, angle=1.55, state=False)
    # 안벽: 흰 타일 허리(1.5 m) + 위 흰 칠, 바닥 콘크리트 + 배수 홈, 천장
    W_ = 2 * IU; D_ = O0 - O1; mo = (O0 + O1) / 2
    for su in (-1, 1):
        fb(f, "tile100", su * (IU - 0.006), yb + 0.75, mo, 0.012, 1.5, D_)
    CU1 = -IU + 1.1                                                                               # 통로 입구(왼쪽 뒤)
    fb(f, "tile100", (CU1 + IU) / 2, yb + 0.75, O1 + 0.006, IU - CU1, 1.5, 0.012)
    fb(f, "wood_dark", CU1 + 0.03, yb + 1.0, O1 + 0.02, 0.06, 2.0, 0.05)                          # 통로 입구 기둥
    for a_, b_ in ((-IU, eu - DW / 2), (eu + DW / 2, IU)):
        fb(f, "tile100", (a_ + b_) / 2, yb + 0.75, O0 - 0.006, b_ - a_, 1.5, 0.012)
    fb(f, "plaster_old", 0, yc - 0.01, mo, W_, 0.02, D_, (0.95, 0.95, 0.93))
    fb(f, "concrete", 0, yb + 0.005, mo, W_, 0.01, D_, (0.7, 0.7, 0.68))
    fb(f, "metal_dark", (CU1 + IU) / 2, yb + 0.008, O1 + 0.12, IU - CU1 - 0.2, 0.01, 0.1, (0.25, 0.25, 0.25))   # 배수 홈 뚜껑
    # 형광등 둘(스위치 tag niku_work) + 스위치(문 안 왼쪽)
    for k, oo in enumerate((O0 - D_ * 0.3, O0 - D_ * 0.72)):
        fb(f, "metal_light", 0, yc - 0.04, oo, 1.3, 0.06, 0.12, (0.9, 0.9, 0.9))
        HERO_LIGHTS.append(dict(pos=list(f.P(0, yc - 0.3, oo)), color="#eef3ff", range=4.2, energy=1.1, shadow=False,
                                tag="niku_work", tube=[1.2, 0.035, 0.035], tube_dy=0.2, t=_v((f.t[0], 0, f.t[1]))))
    nz = (-f.n[0], 0.0, -f.n[1])                                                                  # 작업장 쪽에서 앞 벽을 바라봄
    use_add("switch", "niku_light", f, eu - DW / 2 - 0.25, yb + 1.3, O0 - 0.008, z=nz, tag="niku_work", state=True)
    # 업무용 나무 냉장고(왼쪽 벽): 앞면은 +u 를 봄, 문 둘(앞쪽 문이 E 로 열림)
    fd, fh = 0.72, 1.95; fu = -IU + fd / 2; fo0 = O0 - 0.35; fw = min(1.7, D_ - 0.7); fo1 = fo0 - fw
    wc = (0.93, 0.92, 0.88)
    fb(f, "porcelain", fu - fd / 2 + 0.03, yb + fh / 2, (fo0 + fo1) / 2, 0.06, fh, fw, wc)        # 뒤판
    for yy in (yb + 0.15, yb + fh - 0.03):
        fb(f, "porcelain", fu, yy, (fo0 + fo1) / 2, fd, 0.06 if yy > yb + 1 else 0.3, fw, wc)       # 바닥(다리 높이)·지붕
    for oo in (fo0 - 0.03, fo1 + 0.03, (fo0 + fo1) / 2):
        fb(f, "porcelain", fu, yb + fh / 2, oo, fd, fh, 0.06, wc)                                    # 옆판·칸막이
    fb(f, "metal_light", fu + fd / 2 - 0.02, yb + fh + 0.02, (fo0 + fo1) / 2, 0.04, 0.04, fw + 0.02, (0.8, 0.8, 0.8))
    hm = (fo0 + fo1) / 2
    for k, sy in enumerate((0.5, 0.95, 1.4)):                                                    # 앞 칸 안 선반 + 고기
        fb(f, "metal_light", fu, yb + sy, (fo0 + hm) / 2, fd - 0.14, 0.02, fw / 2 - 0.1, (0.8, 0.8, 0.8))
        for j in range(2):
            oo = hm + (fo0 - hm) * (0.3 + 0.4 * j)
            fb(f, "plastic", fu + 0.05, yb + sy + 0.03, oo, 0.36, 0.03, 0.3, (0.95, 0.95, 0.95))
            fb(f, "plastic", fu + 0.05, yb + sy + 0.07, oo, 0.3, 0.06 + 0.04 * R.random(), 0.24,
               R.choice([(0.62, 0.14, 0.14), (0.75, 0.3, 0.28), (0.9, 0.78, 0.7)]))
    HERO_LIGHTS.append(dict(pos=list(f.P(fu + 0.1, yb + 1.7, (fo0 + hm) / 2)), color="#dff0ff", range=0.9, energy=0.35, shadow=False))
    fb(f, "porcelain", fu + fd / 2 + 0.03, yb + 0.15 + 1.75 / 2, (hm + fo1) / 2, 0.06, 1.75, fw / 2 - 0.02, wc)   # 뒤쪽 문(닫힘)
    fb(f, "metal_light", fu + fd / 2 + 0.08, yb + 1.1, hm - 0.12, 0.04, 0.32, 0.04, (0.85, 0.85, 0.85))
    use_add("hinge", "niku_fridge", f, fu + fd / 2 + 0.03, yb + 0.15, fo0, x=(-f.n[0], 0, -f.n[1]),
            toward=(f.t[0], 0, f.t[1]), w=fw / 2 - 0.02, h=1.75, thick=0.06, mat="porcelain", col=wc)
    hcol(f, -IU, fu + fd / 2, fo1, fo0, yb, yb + fh)
    # 도마대(가운데): 두꺼운 나무 덩어리 + 고깃덩이 + 식칼
    bu, bo = -0.1 + 0.25, mo + 0.15
    fb(f, "wood", bu, yb + 0.37, bo, 0.85, 0.74, 0.7, (0.62, 0.5, 0.38))
    fb(f, "wood", bu, yb + 0.76, bo, 0.85, 0.04, 0.7, (0.78, 0.68, 0.55))
    fb(f, "plastic", bu - 0.12, yb + 0.83, bo, 0.32, 0.1, 0.2, (0.6, 0.13, 0.13))
    fb(f, "plastic", bu - 0.12, yb + 0.86, bo + 0.07, 0.3, 0.05, 0.05, (0.95, 0.92, 0.85))        # 기름
    fb(f, "metal_light", bu + 0.2, yb + 0.785, bo - 0.05, 0.22, 0.005, 0.1, (0.85, 0.85, 0.88))   # 식칼 날
    fb(f, "wood_dark", bu + 0.36, yb + 0.79, bo - 0.05, 0.12, 0.02, 0.03)
    hcol(f, bu - 0.43, bu + 0.43, bo - 0.35, bo + 0.35, yb, yb + 0.8)
    # 뒤 벽: 스테인리스 작업대 + 고기 가는 기계, 위 칼 걸이
    tu, to_ = -0.1, O1 + 0.33
    fb(f, "metal_light", tu, yb + 0.84, to_, 1.4, 0.03, 0.6, (0.82, 0.82, 0.84))
    fb(f, "metal_light", tu, yb + 0.2, to_, 1.3, 0.02, 0.5, (0.7, 0.7, 0.72))
    for su in (-1, 1):
        for sv in (-1, 1):
            fb(f, "metal_light", tu + su * 0.66, yb + 0.42, to_ + sv * 0.26, 0.04, 0.84, 0.04, (0.7, 0.7, 0.72))
    mu = tu - 0.3
    cyl("porcelain", f.P(mu, yb + 0.86, to_), (0, 1, 0), 0.22, 0.12, 0.14, n=14, col=(0.85, 0.85, 0.82))   # 받침
    cyl("metal_light", f.P(mu - 0.2, yb + 1.05, to_), (f.t[0], 0, f.t[1]), 0.42, 0.08, n=14, col=(0.78, 0.78, 0.8))  # 몸통
    cyl("metal_light", f.P(mu - 0.05, yb + 1.12, to_), (0, 1, 0), 0.14, 0.05, 0.16, n=14, col=(0.78, 0.78, 0.8))   # 넣는 깔때기
    fb(f, "metal_light", mu - 0.05, yb + 1.27, to_, 0.4, 0.015, 0.3, (0.8, 0.8, 0.82))           # 쟁반
    fb(f, "metal_dark", mu + 0.24, yb + 1.05, to_ + 0.08, 0.03, 0.2, 0.03, (0.2, 0.2, 0.2))       # 손잡이 막대
    fb(f, "plastic", mu - 0.3, yb + 0.9, to_, 0.24, 0.08, 0.2, (0.95, 0.95, 0.95))                # 다진 고기 받는 그릇
    fb(f, "plastic", mu - 0.3, yb + 0.93, to_, 0.2, 0.04, 0.16, (0.72, 0.3, 0.3))
    fb(f, "plastic", tu + 0.4, yb + 0.88, to_, 0.4, 0.05, 0.28, (0.95, 0.95, 0.95))               # 빈 쟁반 둘
    fb(f, "plastic", tu + 0.4, yb + 0.92, to_, 0.4, 0.03, 0.28, (0.95, 0.95, 0.95))
    fb(f, "metal_dark", tu + 0.2, yb + 1.6, O1 + 0.02, 0.7, 0.04, 0.02, (0.2, 0.2, 0.2))          # 칼 걸이
    for k in range(4):
        fb(f, "metal_light", tu - 0.05 + k * 0.17, yb + 1.45, O1 + 0.035, 0.05 + 0.01 * k, 0.24, 0.004, (0.85, 0.85, 0.88))
        fb(f, "wood_dark", tu - 0.05 + k * 0.17, yb + 1.65, O1 + 0.04, 0.03, 0.12, 0.02)
    hcol(f, tu - 0.7, tu + 0.7, to_ - 0.3, to_ + 0.3, yb, yb + 0.86)
    # 개수대(뒤 오른쪽 구석) + 꼭지(E 로 틂) + 양동이
    ku, ko = IU - 0.45, O1 + 0.3
    fb(f, "porcelain", ku, yb + 0.35, ko, 0.85, 0.7, 0.58, (0.9, 0.9, 0.88))                     # 받침
    for su in (-1, 1):
        fb(f, "porcelain", ku + su * 0.4, yb + 0.79, ko, 0.05, 0.18, 0.58, (0.95, 0.95, 0.93))
    for sv in (-1, 1):
        fb(f, "porcelain", ku, yb + 0.79, ko + sv * 0.265, 0.85, 0.18, 0.05, (0.95, 0.95, 0.93))
    fb(f, "metal_dark", ku, yb + 0.705, ko, 0.75, 0.01, 0.48, (0.3, 0.32, 0.33))                 # 개수대 바닥
    cyl("metal_light", f.P(ku, yb + 1.08, O1 + 0.01), (f.n[0], 0, f.n[1]), 0.3, 0.018, n=8, col=(0.85, 0.85, 0.85))   # 꼭지 관
    cyl("metal_light", f.P(ku, yb + 1.08, O1 + 0.31), (0, -1, 0), 0.07, 0.016, n=8, col=(0.85, 0.85, 0.85))
    cyl("metal_light", f.P(ku, yb + 1.12, O1 + 0.12), (0, 1, 0), 0.04, 0.03, n=8, col=(0.7, 0.2, 0.2))  # 손잡이
    use_add("bag", "niku_bag1", f, IU - 1.45, yb, O1 + 0.4)                                       # 묶은 쓰레기 봉투
    use_add("tap", "niku_tap", f, ku, yb + 1.01, O1 + 0.31, fall=0.3, state=False)
    cyl("plastic", f.P(ku - 0.65, yb, O1 + 0.3), (0, 1, 0), 0.32, 0.15, 0.17, n=14, col=(0.25, 0.4, 0.6))   # 양동이
    hcol(f, ku - 0.43, ku + 0.43, ko - 0.3, ko + 0.3, yb, yb + 0.9)
    # 앞치마·장화(오른쪽 벽 앞쪽), 벽시계(앞 벽 안쪽, 문 위 왼쪽)
    for k in range(3):
        fb(f, "metal_dark", IU - 0.04, yb + 1.75, O0 - 0.35 - k * 0.35, 0.06, 0.03, 0.03, (0.2, 0.2, 0.2))
    fb(f, "cloth", IU - 0.05, yb + 1.3, O0 - 0.35, 0.02, 0.85, 0.5, (0.95, 0.95, 0.95))
    fb(f, "cloth", IU - 0.05, yb + 1.35, O0 - 0.7, 0.02, 0.75, 0.45, (0.92, 0.88, 0.8))
    for k in range(2):
        for j in range(2):
            fb(f, "plastic", IU - 0.15 - j * 0.12, yb + 0.18, O0 - 0.4 - k * 0.3, 0.1, 0.36, 0.25, (0.08, 0.08, 0.08))
    cyl("porcelain", f.P(eu - DW / 2 - 0.6, yb + 2.3, O0 - 0.01), (-f.n[0], 0, -f.n[1]), 0.04, 0.15, n=20, col=(0.95, 0.95, 0.92))
    fb(f, "metal_dark", eu - DW / 2 - 0.6, yb + 2.33, O0 - 0.06, 0.012, 0.09, 0.005, (0.1, 0.1, 0.1))
    fb(f, "metal_dark", eu - DW / 2 - 0.57, yb + 2.3, O0 - 0.06, 0.07, 0.012, 0.005, (0.1, 0.1, 0.1))


def niku_back(f, L, yb, yc, IU, O1, CU1, OB, od, wallc):
    """작업장 뒤 통로(通り土間)와 뒷문(勝手口). 통로: 콘크리트 바닥, 전구 하나, 스티로폼 상자·접은 상자·빗자루, 봉투 하나.
    뒷문: 간유리 달린 알루미늄 문(E), 밖에 콘크리트 디딤, 함석 차양, 전구, 파란 ポリバケツ 둘(뚜껑 E, 봉투를 들고 E 면 버림), 기름통."""
    WT = L / 2 - IU; cmu = (-IU + CU1) / 2
    fb(f, "concrete", cmu, yb + 0.004, (O1 + OB) / 2, CU1 + IU, 0.008, O1 - OB, (0.62, 0.62, 0.6))
    fb(f, "plaster_old", cmu, yc - 0.01, (O1 + OB) / 2, CU1 + IU, 0.02, O1 - OB, (0.9, 0.88, 0.84))
    fb(f, "wood_dark", cmu, yb + 2.05, O1 - 0.02, CU1 + IU, 0.08, 0.06)                          # 통로 입구 위 인방
    co_ = (O1 + OB) / 2
    cyl("lamp", f.P(cmu, yc - 0.3, co_), (0, 1, 0), 0.1, 0.05, 0.03, n=10)
    HERO_LIGHTS.append(dict(pos=list(f.P(cmu, yc - 0.45, co_)), color="#ffd39a", range=3.6, energy=0.8, shadow=False))
    for j in range(4):                                                                            # 스티로폼 상자
        fb(f, "plastic", -IU + 0.2, yb + 0.15 + j * 0.3, O1 - 1.0, 0.36, 0.28, 0.45, (0.96, 0.96, 0.95))
    hcol(f, -IU, -IU + 0.4, O1 - 1.25, O1 - 0.75, yb, yb + 1.2)
    fb(f, "cloth", CU1 - 0.04, yb + 0.55, O1 - 1.9, 0.02, 1.1, 0.8, (0.62, 0.48, 0.32))           # 접은 상자(벽에 기댐)
    fb(f, "cloth", CU1 - 0.07, yb + 0.5, O1 - 1.95, 0.02, 1.0, 0.75, (0.58, 0.45, 0.3))
    cyl("wood", f.P(-IU + 0.08, yb + 0.25, O1 - 2.7), (0.08, 1, 0), 1.25, 0.015, n=6, col=(0.7, 0.55, 0.35))   # 빗자루
    fb(f, "cloth", -IU + 0.07, yb + 0.12, O1 - 2.7, 0.06, 0.25, 0.22, (0.55, 0.45, 0.25))
    use_add("bag", "niku_bag2", f, CU1 - 0.35, yb, od + 0.95)
    # 뒷문(勝手口): 경첩은 앞쪽(od + 0.4), 밖(−u)으로 열림
    for oo in (od + 0.45, od - 0.45):
        fb(f, "metal_light", -L / 2 + WT / 2, yb + 0.95, oo, WT + 0.02, 1.9, 0.05, (0.7, 0.7, 0.68))
    fb(f, "metal_light", -L / 2 + WT / 2, yb + 1.92, od, WT + 0.02, 0.05, 0.95, (0.7, 0.7, 0.68))
    use_add("hinge", "niku_back", f, -L / 2 + 0.005, yb + 0.01, od + 0.4, x=(-f.n[0], 0, -f.n[1]), toward=(-f.t[0], 0, -f.t[1]),
            w=0.8, h=1.86, thick=0.045, mat="metal_light", col=(0.78, 0.78, 0.76), window=True, angle=1.5, state=False)
    gx = f.P(-L / 2 - 0.5, 0, od); gy = hg(gx[0], gx[2])
    fb(f, "concrete", -L / 2 - 0.32, (gy - 0.3 + yb - 0.12) / 2, od, 0.6, yb - 0.12 - gy + 0.3, 1.0, (0.7, 0.7, 0.68))   # 디딤
    hcol(f, -L / 2 - 0.62, -L / 2, od - 0.5, od + 0.5, gy - 0.3, yb - 0.12)
    fb(f, "kakunami", -L / 2 - 0.3, yb + 2.15, od, 0.62, 0.03, 1.3, (0.8, 0.82, 0.8), rx=0.0)    # 霧除け 차양
    fb(f, "metal_dark", -L / 2 - 0.05, yb + 2.0, od + 0.62, 0.08, 0.1, 0.08, (0.2, 0.2, 0.2))
    cyl("lamp", f.P(-L / 2 - 0.12, yb + 1.97, od + 0.62), (0, -1, 0), 0.08, 0.045, 0.03, n=10)
    HERO_LIGHTS.append(dict(pos=list(f.P(-L / 2 - 0.4, yb + 1.85, od + 0.6)), color="#ffd39a", range=3.0, energy=0.7, shadow=False))
    for k, oo in enumerate((od + 0.85, od + 1.5)):                                               # ポリバケツ 둘
        p = f.P(-L / 2 - 0.48, 0, oo)
        use_add("bin", f"niku_bin{k + 1}", f, -L / 2 - 0.48, hg(p[0], p[2]), oo, col=(0.22, 0.42, 0.62), bags=1 + k, state=False)
    p = f.P(-L / 2 - 0.3, 0, od - 0.75)
    box("metal_light", (p[0], hg(p[0], p[2]) + 0.18, p[2]), (0.24, 0.35, 0.24), f.r, (0.75, 0.72, 0.6))   # 기름 담은 네모 깡통(一斗缶)
    p2 = f.P(-L / 2 - 0.3, 0, od - 1.05)
    box("plastic", (p2[0], hg(p2[0], p2[2]) + 0.15, p2[2]), (0.45, 0.3, 0.35), f.r, (0.96, 0.96, 0.95))
    print(f"[niku] corridor_in={[round(float(v), 2) for v in f.P(cmu, yb, O1 - 0.4)]} corridor_end={[round(float(v), 2) for v in f.P(cmu, yb, od)]} "
          f"outside={[round(float(v), 2) for v in f.P(-L / 2 - 1.0, gy, od)]} yard={[round(float(v), 2) for v in f.P(-L / 2 - 3.2, gy, od + 1.6)]}")


def fb(face, m, u, y, o, sx, sy, sz, col=(1, 1, 1), rx=0.0):
    """면 기준 상자: 가운데 (u, y, o), 크기 (가로, 높이, 두께). rx = 앞으로 숙임(rad)."""
    rr = face.r @ Matrix.Rotation(rx, 3, 'X') if rx else face.r
    box(m, face.P(u, y, o), (sx, sy, sz), rr, col)


def glass_door(face, u, yb, w, h, o=0.0, koshi=0.55):
    """나무 틀 유리 미닫이 한 짝: 아래 나무 허리판, 위 유리, 가로살 두 줄."""
    t = 0.045; fm = "wood_dark"
    fb(face, "wood", u, yb + koshi / 2, o, w - 0.02, koshi, 0.03, (0.75, 0.6, 0.45))                  # 허리판
    fb(face, "glass_clear", u, yb + koshi + (h - koshi) / 2, o, w - 2 * t, h - koshi - t, 0.006)
    for yy in (yb + t / 2, yb + koshi, yb + h - t / 2, yb + koshi + (h - koshi) / 3, yb + koshi + 2 * (h - koshi) / 3):
        fb(face, fm, u, yy, o + 0.01, w, t if yy in (yb + t / 2, yb + h - t / 2, yb + koshi) else 0.02, 0.04)
    for su in (-1, 1):
        fb(face, fm, u + su * (w / 2 - t / 2), yb + h / 2, o + 0.01, t, h, 0.045)


def shop_cha(b):
    """다이쇼 찻집(松尾茶舗), 出桁造り 나무 상가.
    1층: 60 cm 들인 가게 방(깊이 1.5 m) — 유리 미닫이 넷 + 오른쪽 내민 격자(出格子), 위에 기와 下屋庇 + 腕木, 차양 위 지붕 간판,
    문 위 쪽빛 포렴(御茶). 안은 찻통·차 상자 선반, 전구 따뜻한 빛.
    2층: 회벽(真壁 기둥이 드러남), 허리 높이 유리문(뒤에 장지) 둘, 長押, 나무 난간.
    지붕: 평입 기와, 앞 처마 깊게(1 m) — 2층 벽에서 내민 腕木 셋이 出桁(앞 도리)을 받침. 옆벽: 아래 그을린 삼나무 판, 위 회벽."""
    G = _hero_frame(b); f0 = G["front"]; r = rot(G["yaw"])
    cx, cz, hu, hv = G["cx"], G["cz"], G["hu"], G["hv"]
    DEP = 0.6
    f = Face((f0.c[0] - f0.n[0] * DEP, f0.c[1] - f0.n[1] * DEP), f0.t, f0.n, f0.L)              # 1층 가게 앞 선
    L = f0.L
    alongU = abs(f0.n[0] * G["U"][0] + f0.n[1] * G["U"][1]) > 0.7
    full = 2 * hu if alongU else 2 * hv
    ROOM = max(1.5, min(full - DEP - 1.0, 4.6))                                                   # 걸어 들어가는 가게 방 깊이
    y0 = b["y"]; yb = y0 + 0.25
    f1, f2 = 3.0, 2.5; yo = yb + 2.7; ye = yb + f1 + f2
    gmin = min(hg(*(cx + G["U"][0] * su * hu + G["V"][0] * sv * hv, cz + G["U"][1] * su * hu + G["V"][1] * sv * hv)) for su in (-1, 1) for sv in (-1, 1))
    def body(face, o_front, o_back, ya, yb_, m, col=(1, 1, 1)):
        fb(face, m, 0, (ya + yb_) / 2, (o_front + o_back) / 2, L, yb_ - ya, o_front - o_back, col)
    body(f0, 0.03, -full - 0.03, min(gmin, y0) - 0.3, yb, "stone_cut", (0.8, 0.79, 0.76))        # 돌 기단
    body(f, -ROOM, -(full - DEP), yb, yb + f1, "wood_dark2")                                     # 1층 몸통(그을린 판)
    body(f0, 0.0, -full, yb + f1, ye, "shikkui")                                                 # 2층 회벽
    fb(f0, "wood_dark", 0, yb + f1, 0.02, L + 0.04, 0.16, 0.08)                                  # 2층 바닥 띠(胴差)
    # 옆벽 아래 그을린 판 띠가 1층 앞까지(들인 자리 양옆 벽)
    for su in (-1, 1):
        fb(f, "wood_dark2", su * (L / 2 - 0.06), yb + f1 / 2, (DEP - ROOM) / 2 + 0.0, 0.12, f1, DEP + ROOM)
    # ---- 가게 방(깊이 ROOM, 걸어 들어감): 土間 + 뒤쪽 다다미 帳場(높이 40 cm), 옆벽 선반, 판매대, 차 볶는 화로
    iw = L - 0.24; PL = 1.4                                                                       # 안 폭, 帳場 깊이
    print(f"[cha] L={L:.2f} full={full:.2f} ROOM={ROOM:.2f} y0={y0:.2f} yb={yb:.2f} room_c={[round(v, 2) for v in f.P(0, yb, -ROOM / 2)]}")
    fb(f, "concrete", 0, yb - 0.02, -ROOM / 2, iw, 0.04, ROOM, (0.62, 0.6, 0.56))                  # 土間(다진 흙빛)
    fb(f, "wood", 0, yo - 0.02, -ROOM / 2 + DEP / 2, iw, 0.04, ROOM + DEP, (0.55, 0.42, 0.3))      # 천장 판
    for k in range(int(ROOM / 0.9) + 1):                                                           # 천장 들보
        fb(f, "wood_dark", 0, yo - 0.1, -0.3 - k * 0.9, iw, 0.12, 0.1)
    fb(f, "shikkui", 0, yb + 1.35, -ROOM + 0.01, iw, 2.7, 0.02, (0.9, 0.87, 0.8))                  # 뒤 회벽
    for su in (-1, 1):                                                                             # 옆 안벽: 아래 판, 위 회벽
        sx0 = su * (iw / 2 - 0.01)
        fb(f, "wood", sx0, yb + 0.5, -ROOM / 2, 0.02, 1.0, ROOM, (0.5, 0.38, 0.27))
        fb(f, "shikkui", sx0, yb + 1.85, -ROOM / 2, 0.02, 1.7, ROOM, (0.9, 0.87, 0.8))
    # 帳場: 다다미 단(上がり框) + 帳場格子 + 화로 + 방석 + 쌓은 茶箱
    po = -ROOM + PL / 2
    fb(f, "wood", 0, yb + 0.2, po, iw, 0.4, PL, (0.45, 0.33, 0.22))
    fb(f, "tatami", 0, yb + 0.405, po, iw - 0.1, 0.01, PL - 0.06)
    fb(f, "wood_dark", 0, yb + 0.37, -ROOM + PL + 0.03, iw, 0.07, 0.09)                             # 上がり框
    fb(f, "wood", 0, yb + 0.17, -ROOM + PL + 0.2, 1.6, 0.06, 0.3, (0.5, 0.38, 0.26))                # 踏み石 대신 디딤판
    for i in range(5):                                                                             # 帳場格子(낮은 칸막이)
        fb(f, "wood_dark", 0.4 + i * 0.25, yb + 0.7, -ROOM + PL - 0.25, 0.025, 0.55, 0.025)
    fb(f, "wood_dark", 0.9, yb + 0.98, -ROOM + PL - 0.25, 1.05, 0.03, 0.04)
    fb(f, "wood", 0.9, yb + 0.55, -ROOM + PL - 0.6, 0.9, 0.28, 0.45, (0.45, 0.3, 0.2))              # 낮은 책상
    fb(f, "cloth", 0.9, yb + 0.43, -ROOM + PL - 1.05, 0.5, 0.05, 0.5, (0.5, 0.22, 0.18))            # 방석
    cyl("pot", f.P(-0.5, yb + 0.41, -ROOM + 0.7), (0, 1, 0), 0.32, 0.22, n=16, col=(0.4, 0.3, 0.22))   # 화로(火鉢)
    cyl("metal_dark", f.P(-0.5, yb + 0.73, -ROOM + 0.7), (0, 1, 0), 0.2, 0.09, 0.07, n=12)           # 쇠 주전자
    for j in range(3):
        fb(f, "wood", -iw / 2 + 0.35, yb + 0.6 + j * 0.42, -ROOM + 0.3, 0.5, 0.4, 0.42, (0.85, 0.75, 0.55))   # 茶箱 쌓음
    # 옆벽 선반(왼쪽 안벽): 찻통·차 상자
    shu = -iw / 2 + 0.2; sd = ROOM - PL - 0.3
    for k, sy in enumerate((0.5, 1.0, 1.5, 2.0)):
        fb(f, "wood", shu, yb + sy, -0.3 - sd / 2, 0.36, 0.03, sd, (0.62, 0.48, 0.34))
        oo = -0.45
        while oo > -0.3 - sd + 0.2:
            if R.random() < 0.3:
                w_ = R.uniform(0.3, 0.42); fb(f, "wood", shu, yb + sy + 0.17, oo - w_ / 2, 0.3, 0.32, w_, (0.85, 0.75, 0.55))
                oo -= w_ + 0.05
            else:
                rad = R.uniform(0.06, 0.09); hh = R.uniform(0.16, 0.26)
                cyl("metal_light", f.P(shu, yb + sy + 0.015, oo - rad), (0, 1, 0), hh, rad, n=12,
                    col=R.choice([(0.25, 0.35, 0.25), (0.55, 0.15, 0.12), (0.15, 0.15, 0.18), (0.75, 0.65, 0.35)]))
                oo -= 2 * rad + 0.05
    for su in (-1, 1):
        fb(f, "wood_dark", shu, yb + 1.12, -0.3 - (sd / 2) * (1 + su) + 0.03 * su, 0.36, 2.2, 0.04)  # 선반 옆판
    # 판매대(오른쪽 안, 격자창 앞): 유리 덮은 나무 진열대 + 항아리·저울
    cu = iw / 2 - 0.45; co = -1.3; cl = min(2.2, ROOM - PL - 1.0)
    fb(f, "wood", cu, yb + 0.42, co - cl / 2 + 0.6, 0.7, 0.84, cl, (0.5, 0.36, 0.24))
    fb(f, "glass_clear", cu, yb + 0.86, co - cl / 2 + 0.6, 0.68, 0.01, cl - 0.04)
    for i in range(int(cl / 0.45)):
        cyl("porcelain", f.P(cu - 0.1, yb + 0.87, co + 0.35 - i * 0.45), (0, 1, 0), 0.24, 0.1, n=12, col=(0.9, 0.88, 0.82))   # 차 항아리
    fb(f, "metal_light", cu + 0.15, yb + 0.92, co + 0.4, 0.22, 0.1, 0.18, (0.6, 0.55, 0.4))           # 저울
    # 차 볶는 화로(焙炉): 가운데 뒤쪽, 숯불 위 종이 바른 나무틀
    ru, ro = -0.2, -ROOM + PL + 0.75
    fb(f, "stone_cut", ru, yb + 0.35, ro, 0.9, 0.7, 0.6, (0.6, 0.55, 0.5))
    fb(f, "wood", ru, yb + 0.78, ro, 0.95, 0.16, 0.65, (0.55, 0.4, 0.28))
    fb(f, "cloth", ru, yb + 0.86, ro, 0.85, 0.01, 0.55, (0.8, 0.7, 0.5))
    fb(f, "cloth", ru, yb + 0.875, ro, 0.6, 0.02, 0.38, (0.25, 0.3, 0.12))                             # 볶는 찻잎
    HERO_LIGHTS.append(dict(pos=list(f.P(ru, yb + 0.5, ro + 0.35)), color="#ff8a3c", range=1.2, energy=0.6, shadow=False))   # 숯불
    # ---- 사람 사는 가게처럼: 뒤 벽 안쪽 문(内暖簾), 品書き, 달력, 神棚, 帳場 위 算盤·장부, 손님 걸상, 우산꽂이, 판매대 위 봉투
    bo = -ROOM + 0.025; pt = yb + 0.41                                                            # 뒤 벽 앞, 다다미 위
    du, dwid = -1.25, 0.85                                                                         # 안채로 가는 문
    fb(f, "interior", du, pt + 0.9, bo, dwid, 1.8, 0.01)
    for su in (-1, 1):
        fb(f, "wood_dark", du + su * (dwid / 2 + 0.03), pt + 0.92, bo + 0.01, 0.06, 1.84, 0.04)
    fb(f, "wood_dark", du, pt + 1.83, bo + 0.01, dwid + 0.12, 0.06, 0.04)
    for i in range(2):
        fb(f, "cloth", du - dwid / 4 + i * dwid / 2, pt + 1.45, bo + 0.04, dwid / 2 - 0.02, 0.72, 0.006, (0.16, 0.2, 0.35))   # 内暖簾
    fb(f, "wood_dark", 0.55, yb + 2.17, bo + 0.01, 1.8, 0.04, 0.03)                                # 품서 거는 대
    decal("hero", f.P(0.55, yb + 1.9, bo + 0.02), 1.7, 0.42, f.r, 3)                               # 品書き 다섯
    decal("hero", f.P(-0.6, yb + 1.7, bo + 0.01), 0.54, 0.135, f.r, 4)                             # 달력
    ky = yb + 2.3                                                                                  # 神棚
    fb(f, "wood", 1.75, ky, bo + 0.15, 0.7, 0.03, 0.3, (0.82, 0.72, 0.55))
    for su in (-1, 1):
        fb(f, "wood", 1.75 + su * 0.3, ky - 0.1, bo + 0.07, 0.03, 0.18, 0.12, (0.82, 0.72, 0.55))
    fb(f, "wood", 1.75, ky + 0.13, bo + 0.12, 0.36, 0.22, 0.18, (0.85, 0.76, 0.58))
    prim("roof_tile", [f.P(1.75 + a_, ky + 0.24 + h_, bo + 0.12 + c_) for a_, h_, c_ in
         ((-0.22, 0, -0.12), (0.22, 0, -0.12), (0.22, 0.08, 0), (-0.22, 0.08, 0), (-0.22, 0, 0.12), (0.22, 0, 0.12))],
         [(0, 1, 2), (0, 2, 3), (3, 2, 5), (3, 5, 4)], col=(0.4, 0.38, 0.36))
    for su in (-1, 1):
        cyl("porcelain", f.P(1.75 + su * 0.24, ky + 0.015, bo + 0.2), (0, 1, 0), 0.1, 0.03, n=8)
        cyl("leaf", f.P(1.75 + su * 0.24, ky + 0.1, bo + 0.2), (0, 1, 0), 0.14, 0.06, 0.02, n=8, col=(0.25, 0.4, 0.2))   # 榊
    dk = (0.9, yb + 0.69, -ROOM + PL - 0.6)                                                       # 낮은 책상 위
    fb(f, "wood_dark", dk[0] - 0.15, dk[1] + 0.015, dk[2], 0.32, 0.03, 0.11)                      # 算盤
    for j in range(3):
        fb(f, "cloth", dk[0] + 0.22, dk[1] + 0.01 + j * 0.025, dk[2] + 0.02 * j, 0.22, 0.022, 0.3, (0.85, 0.8, 0.68))   # 장부
    fb(f, "cloth", dk[0] + 0.22, dk[1] + 0.085, dk[2], 0.22, 0.004, 0.3, (0.2, 0.25, 0.4))
    cyl("porcelain", f.P(dk[0] - 0.3, dk[1], dk[2] + 0.12), (0, 1, 0), 0.07, 0.035, n=10, col=(0.75, 0.82, 0.78))     # 찻잔
    # 손님 걸상(縁台): 붉은 천 깔고 찻잔 둘과 쟁반
    bu, bo2 = 0.55, -1.0
    fb(f, "wood", bu, yb + 0.4, bo2, 1.2, 0.05, 0.42, (0.55, 0.4, 0.28))
    for su in (-1, 1):
        for sv in (-1, 1):
            fb(f, "wood", bu + su * 0.52, yb + 0.19, bo2 + sv * 0.16, 0.05, 0.38, 0.05, (0.5, 0.36, 0.25))
    fb(f, "cloth", bu, yb + 0.43, bo2, 1.1, 0.01, 0.44, (0.68, 0.14, 0.12))
    fb(f, "wood_dark", bu + 0.25, yb + 0.445, bo2, 0.34, 0.015, 0.24)
    for k in range(2):
        cyl("porcelain", f.P(bu + 0.17 + k * 0.16, yb + 0.455, bo2), (0, 1, 0), 0.07, 0.035, n=10, col=(0.75, 0.82, 0.78))
    fb(f, "cloth", bu - 0.3, yb + 0.47, bo2, 0.12, 0.08, 0.08, (0.85, 0.75, 0.5))                  # 茶菓子 봉지
    hcol(f, bu - 0.6, bu + 0.6, bo2 - 0.21, bo2 + 0.21, yb, yb + 0.45)
    # 우산꽂이(문 안 왼쪽) + 기름종이 우산 둘
    uu_ = -iw / 2 + 0.45
    cyl("pot", f.P(uu_, yb, -0.35), (0, 1, 0), 0.5, 0.12, n=12, col=(0.35, 0.32, 0.3))
    for k, (dx, dz, cc) in enumerate(((-0.03, 0.02, (0.6, 0.2, 0.12)), (0.04, -0.03, (0.2, 0.25, 0.3)))):
        cyl("cloth", f.P(uu_ + dx, yb + 0.1, -0.35 + dz), (dx * 2, 1, dz * 2), 0.85, 0.05, 0.03, n=8, col=cc)
    # 판매대 위: 차 봉투 묶음·찻숟가락·작은 찻통
    for j in range(4):
        fb(f, "cloth", cu + 0.15, yb + 0.88 + j * 0.012, co + 0.05, 0.22, 0.01, 0.16, (0.82, 0.74, 0.58))
    for k in range(3):
        cyl("metal_light", f.P(cu + 0.18, yb + 0.86, co - 0.35 - k * 0.17), (0, 1, 0), 0.14, 0.055, n=10,
            col=[(0.25, 0.35, 0.25), (0.55, 0.15, 0.12), (0.15, 0.15, 0.18)][k])
    fb(f, "wood", cu - 0.05, yb + 0.875, co - 0.1, 0.03, 0.01, 0.18, (0.75, 0.6, 0.4))               # 찻숟가락
    # 백열등 셋
    for k, oo in enumerate((-0.6, -ROOM / 2, -ROOM + 0.8)):
        fb(f, "wire", 0.2, yo - 0.25, oo, 0.01, 0.3, 0.01)
        cyl("lamp", f.P(0.2, yo - 0.5, oo), (0, 1, 0), 0.12, 0.07, 0.04, n=10)
        cyl("porcelain", f.P(0.2, yo - 0.42, oo), (0, 1, 0), 0.05, 0.2, 0.03, n=12, col=(0.95, 0.95, 0.92))   # 흰 법랑 갓
        HERO_LIGHTS.append(dict(pos=list(f.P(0.2, yo - 0.6, oo)), color="#ffcf96", range=3.6, energy=1.2 if k else 1.0, shadow=False))
    # ---- 1층 앞: 유리 미닫이 넷(왼쪽) + 내민 격자(오른쪽)
    gw = L - 0.24; lw = 1.35; dw = gw - lw
    for i in range(4):                                                                             # Godot 가 만드는 미닫이(E 로 여닫음), 둘째만 열어 둠
        use_add("slide", f"cha_door{i}", f, -gw / 2 + dw * (i + 0.5) / 4, yb, 0.02 + 0.03 * (i % 2),
                w=dw / 4 + 0.02, h=2.25, koshi=0.55, slide=(-1 if i % 2 else 1) * dw / 4, state=(i == 1))
    fb(f, "wood_dark", 0, yb + 2.3, 0.04, gw, 0.1, 0.12)                                          # 鴨居
    fb(f, "wood_dark", 0, yb + 0.02, 0.04, gw, 0.05, 0.12)                                        # 敷居
    fb(f, "shikkui", 0, (yb + 2.35 + yo) / 2, 0.0, gw, yo - yb - 2.35, 0.03)                      # 문 위 벽
    lu = gw / 2 - lw / 2
    fb(f, "glass_clear", lu, yb + 1.3, 0.01, lw, 1.6, 0.01)                                         # 격자 안 유리(안에서도 밖이 보임)
    for yy in (yb + 0.5, yb + 2.1):
        fb(f, "wood_dark", lu, yy, 0.0, lw, 0.06, 0.06)
    fb(f, "wood_dark", lu, yb + 0.25, 0.2, lw + 0.06, 0.5, 0.42)                                  # 격자 아래 받침
    fb(f, "wood_dark", lu, yb + 2.1, 0.2, lw + 0.06, 0.06, 0.42)
    n_ = int(lw / 0.055)
    for i in range(n_ + 1):
        fb(f, "wood", lu - lw / 2 + lw * i / n_, yb + 1.3, 0.4, 0.028, 1.6, 0.03, (0.55, 0.4, 0.28))
    for yy in (yb + 0.75, yb + 1.85):
        fb(f, "wood", lu, yy, 0.37, lw, 0.03, 0.02, (0.55, 0.4, 0.28))
    # 포렴(御茶): 문 위에서 60 cm
    nu = -gw / 2 + dw / 2
    fb(f, "wood_dark", nu, yb + 2.22, 0.12, 1.75, 0.03, 0.03)
    for i in range(3):
        fb(f, "cloth", nu - 0.56 + i * 0.56, yb + 1.92, 0.13, 0.54, 0.58, 0.008, (0.14, 0.18, 0.33))
    decal("hero", f.P(nu, yb + 1.95, 0.138), 1.6, 0.42, f.r, 1)
    decal("hero", f.P(lu, yb + 2.45, 0.02), 1.3, 0.3, f.r, 2)                                    # 작은 차림표
    # ---- 下屋庇(기와) + 腕木 + 지붕 간판
    ed = DEP + 0.95
    fb(f, "roof_tile", 0, yo + 0.22, ed / 2, L + 0.2, 0.06, ed + 0.1, (1, 1, 1), rx=-0.3)
    fb(f, "wood_dark", 0, yo + 0.07, ed, L + 0.2, 0.12, 0.05)                                     # 처마 앞 판(鼻隠し)
    for su in (-1, -0.33, 0.33, 1):
        fb(f, "wood_dark", su * (L / 2 - 0.15), yo + 0.0, ed / 2, 0.08, 0.1, ed)                   # 腕木
    fb(f0, "sign", 0, yo + 0.85, 0.36, 2.8, 0.66, 0.07, (0.22, 0.15, 0.1))                         # 지붕 간판 판(차양 위에 섬)
    decal("hero", f0.P(0, yo + 0.85, 0.397), 2.7, 0.6, f0.r, 0)
    fb(f0, "wood_dark", 0, yo + 1.2, 0.36, 2.95, 0.06, 0.12)                                     # 간판 갓
    for su in (-1, 1):
        fb(f0, "wood_dark", su * 1.25, yo + 0.5, 0.34, 0.07, 0.75, 0.07)                           # 간판 다리
    for i in range(int((L + 0.2) / 0.27) + 1):                                                   # 차양 끝 기와(軒瓦) 줄
        cyl("roof_tile", f.P(-L / 2 - 0.1 + i * 0.27, yo + 0.07, ed + 0.04), (f.n[0], 0.3, f.n[1]), 0.08, 0.06, n=8)
    # ---- 2층: 유리문(뒤 장지) 둘 + 長押 + 난간 + 真壁 기둥
    wy = yb + f1 + 1.05
    for u in (-L / 4, L / 4):
        window(f0.P(u, wy, 0.0), f0.yaw, L / 2 - 0.5, 1.3, kind="wood", depth_m="shoji")
    fb(f0, "wood_dark", 0, wy + 0.78, 0.03, L, 0.12, 0.06)                                      # 長押
    for su in (-1, 1):
        fb(f0, "wood_dark", su * (L / 2 - 0.06), yb + f1 + f2 / 2, 0.03, 0.13, f2, 0.06)          # 기둥
    ry = yb + f1 + 0.1
    for i in range(9):
        fb(f0, "wood_dark", -L / 2 + 0.2 + i * (L - 0.4) / 8, ry + 0.35, 0.28, 0.05, 0.7, 0.05)    # 난간 동자
    for yy in (ry + 0.72, ry + 0.06):
        fb(f0, "wood_dark", 0, yy, 0.28, L - 0.3, 0.06, 0.07)
    for su in (-1, 1):
        fb(f0, "wood_dark", su * (L / 2 - 0.2), ry + 0.02, 0.14, 0.05, 0.05, 0.3)                 # 난간 받침
    # ---- 지붕: 평입 기와, 앞 처마 1 m, 出桁 + 腕木
    ridge_v = alongU
    if ridge_v:
        roof_gable(cx, cz, hu, hv, ye, 0.5, 1.0, 0.1, G["yaw"], "tile", rafters=True, wave_seg=6, gutter=True)
    else:
        roof_gable(cx, cz, hv, hu, ye, 0.5, 1.0, 0.1, G["yaw"] + math.pi / 2, "tile", rafters=True, wave_seg=6, gutter=True)
    fb(f0, "wood_dark", 0, ye - 0.06, 0.78, L + 0.5, 0.15, 0.13)                                  # 出桁
    for su in (-1, 0, 1):
        fb(f0, "wood_dark", su * (L / 2 - 0.25), ye - 0.18, 0.42, 0.1, 0.13, 0.9)                 # 腕木
    for sv in (-1, 1):                                                                            # 박공 삼각(회벽)
        yw_ = G["yaw"] + (math.pi / 2 if not ridge_v else 0.0)
        hb_, hl_ = (hu, hv) if ridge_v else (hv, hu)
        tri = [Vector((-hb_, ye, sv * hl_)), Vector((hb_, ye, sv * hl_)), Vector((0, ye + hb_ * 0.5, sv * hl_))]
        prim("shikkui", [Vector((cx, 0, cz)) + rot(yw_) @ v for v in tri], [(0, 1, 2)])
    # ---- 옆·뒤 2층 작은 창, 홈통, 전기
    for g in G["sides"] + [G["back"]]:
        if in_bldg(*g.P(0, 0, 0.5)[0::2]): continue
        window(g.P(0, yb + f1 + 1.2, 0.0), g.yaw, 0.9, 0.9, kind="wood", lattice=True, depth_m="shoji")
    cyl("metal_gutter", G["back"].P(G["back"].L / 2 - 0.12, yb, 0.1), (0, 1, 0), f1 + f2, 0.035, n=8)
    p = f0.P(L / 2 - 0.3, ye - 0.3, 0.05); box("metal_dark", p, (0.12, 0.06, 0.12), f0.r); DROPS.append(Vector(p))
    # ---- 걷기 충돌·땅
    hcol(f0, -L / 2, L / 2, -full, 0.03, y0 - 1.0, yb)                                             # 기단·土間 바닥
    hcol(f, -L / 2, L / 2, -(full - DEP), -ROOM, y0 - 1.0, ye)                                     # 가게 방 뒤 몸통
    hcol(f, -L / 2, -L / 2 + 0.12, -ROOM, 0.06, yb, ye)                                            # 옆 벽
    hcol(f, L / 2 - 0.12, L / 2, -ROOM, 0.06, yb, ye)
    hcol(f, -L / 2, -gw / 2, -0.06, 0.08, yb, yb + 2.4)                                            # 앞 벽(문 자리는 미닫이가 막음)
    hcol(f, -gw / 2 + dw, L / 2, -0.06, 0.08, yb, yb + 2.4)
    hcol(f, -L / 2, L / 2, -0.06, 0.08, yb + 2.3, ye)                                              # 문 위 벽
    hcol(f, -L / 2, L / 2, -ROOM, -ROOM + PL, yb, yb + 0.4)                                        # 帳場 단(신 신고는 안 오름)
    hcol(f, shu - 0.2, shu + 0.2, -0.3 - sd, -0.3, yb, yb + 2.2)                                   # 선반
    hcol(f, cu - 0.36, cu + 0.36, co - cl + 0.6, co + 0.6, yb, yb + 1.0)                           # 판매대
    hcol(f, ru - 0.48, ru + 0.48, ro - 0.33, ro + 0.33, yb, yb + 0.9)                              # 焙炉
    hcol(f, lu - lw / 2 - 0.03, lu + lw / 2 + 0.03, 0.0, 0.42, y0 - 0.5, yb + 2.15)               # 내민 격자
    hcol(f0, -L / 2, L / 2, -full, 0.0, yb + f1 - 0.1, ye)
    HERO_POLY.append(_grow(b["p"], 0.15))


HERO_COL = []                             # 걷기 충돌 상자(8 점씩)
HERO_POLY = []                            # 설계도 집 덩어리(bld_*)를 뺄 땅 네모
HERO_LIGHTS = []                          # 손으로 지은 집의 불빛 → hero_<ver>.json
HERO_USE = []                             # 손으로 쓰는 것(문·스위치·꼭지) → hero_<ver>.json "use"
HERO = {(136.73, -3.32): shop_niku,       # 東の道 북쪽 줄 가게(쇼와 30년대 2층 정육점, 간판건축)
        (142.67, -4.56): shop_cha}        # 그 동쪽 옆(다이쇼 2층 찻집, 出桁造り)
