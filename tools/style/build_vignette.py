# 화풍 비교용 견본 장면 '개울목' — 모양만 만든다(재질은 Godot에서 화풍별로 입힘).
#   blender -b -P tools/style/build_vignette.py -- assets/style/vignette.glb
# 좌표는 게임 기준: x 동, y 위, z 남 (m). y=0 이 다리 상판·개울 길 높이.
# 재질 이름(kind)마다 물체 하나. 꼭짓점 색 = 돌·판 하나하나의 색 흔들림(곱하기 1 근처).
import bpy, math, random, sys
from mathutils import Vector, Matrix, noise

R = random.Random(11)
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "vignette.glb"

# ------------------------------------------------------------------ 누적기
class Acc:
    def __init__(s):
        s.v, s.f, s.c, s.sm = [], [], [], []
ACC = {}
def acc(m):
    return ACC.setdefault(m, Acc())

def G(p):  # 게임 → 블렌더
    return (p[0], -p[2], p[1])

def prim(m, verts, faces, col=(1, 1, 1), smooth=False, cols=None):
    a = acc(m)
    o = len(a.v)
    a.v.extend(G(v) for v in verts)
    for i, f in enumerate(faces):
        a.f.append([o + k for k in f])
        a.c.append(cols[i] if cols else col)
        a.sm.append(smooth)

def rot(yaw=0.0, pitch=0.0, roll=0.0):
    return (Matrix.Rotation(yaw, 3, 'Y') @ Matrix.Rotation(pitch, 3, 'X') @ Matrix.Rotation(roll, 3, 'Z'))

BOXF = [(0, 4, 6, 2), (1, 3, 7, 5), (0, 1, 5, 4), (2, 6, 7, 3), (0, 2, 3, 1), (4, 5, 7, 6)]
def box(m, c, s, r=None, col=(1, 1, 1)):
    c = Vector(c)
    vs = []
    for i in range(8):
        p = Vector(((1 if i & 1 else -1) * s[0] / 2, (1 if i & 2 else -1) * s[1] / 2, (1 if i & 4 else -1) * s[2] / 2))
        if r is not None:
            p = r @ p
        vs.append(c + p)
    prim(m, vs, BOXF, col)

def box2(m, a, b, col=(1, 1, 1)):  # 두 모서리로 (축 정렬)
    box(m, [(a[i] + b[i]) / 2 for i in range(3)], [abs(b[i] - a[i]) for i in range(3)], None, col)

def basis(d):
    d = Vector(d).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.95 else Vector((1, 0, 0))
    a = d.cross(up).normalized()
    b = a.cross(d).normalized()
    return d, a, b

def cyl(m, p, d, L, r0, r1=None, n=10, col=(1, 1, 1), caps=True, smooth=True):
    r1 = r0 if r1 is None else r1
    d, a, b = basis(d)
    p = Vector(p)
    vs = []
    for k in (0, 1):
        r = r0 if k == 0 else r1
        for i in range(n):
            t = 2 * math.pi * i / n
            vs.append(p + d * (L * k) + (a * math.cos(t) + b * math.sin(t)) * r)
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    fl = [smooth] * n
    if caps:
        fs.append(tuple(reversed(range(n))))
        fs.append(tuple(range(n, 2 * n)))
    a_ = acc(m); o = len(a_.v)
    a_.v.extend(G(v) for v in vs)
    for i, f in enumerate(fs):
        a_.f.append([o + k for k in f]); a_.c.append(col); a_.sm.append(i < n and smooth)

# 단위 이십면체(세분 1·2) — 잎 덩어리, 자갈, 감
def _ico(sub):
    t = (1 + 5 ** 0.5) / 2
    V = [Vector(v).normalized() for v in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        cache = {}
        def mid(i, j):
            k = (min(i, j), max(i, j))
            if k not in cache:
                V.append(((V[i] + V[j]) / 2).normalized()); cache[k] = len(V) - 1
            return cache[k]
        NF = []
        for a, b, c in F:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            NF += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        F = NF
    return V, F
ICO = {1: _ico(1), 2: _ico(2)}

def blob(m, c, rad, sub=2, rough=0.22, col=(1, 1, 1), seed=0.0, squash=1.0, smooth=True, colfn=None):
    V, F = ICO[sub]
    c = Vector(c)
    vs = []
    for v in V:
        n = noise.noise(v * 1.6 + Vector((seed, seed * 0.7, seed * 1.3)))
        n2 = noise.noise(v * 4.0 + Vector((seed * 2, 0, 0)))
        k = 1 + rough * n + rough * 0.4 * n2
        vs.append(c + Vector((v.x * rad[0], v.y * rad[1] * squash, v.z * rad[2])) * k)
    cols = None
    if colfn:
        cols = [colfn((vs[a] + vs[b] + vs[d]) / 3) for a, b, d in F]
    prim(m, vs, F, col, smooth, cols)

def jit(a=0.08):
    return 1 + R.uniform(-a, a)

def tint(a=0.08, warm=0.0):
    k = jit(a)
    return (k * (1 + warm), k, k * (1 - warm))

# ------------------------------------------------------------------ 돌쌓기
def masonry(m, O, U, N, u0, u1, ybot, top, hmin, hmax, lmin, lmax, depth=0.4, batter=0.0, prot=0.025,
            core="mortar", gap=0.022, tintfn=None):
    """면 O + U*u + N*n, 높이 ybot..top(u). 줄쌓기 돌(벽 앞면이 N 방향). batter: 높이 1 m당 뒤로 기우는 양."""
    O, U, N = Vector(O), Vector(U).normalized(), Vector(N).normalized()
    yaw = math.atan2(-U.z, U.x)  # 로컬 +x 를 U 로
    r = rot(yaw)
    tmax = max(top(u0 + (u1 - u0) * i / 20) for i in range(21))
    # 속 채움(줄눈 색)
    steps = max(1, int((u1 - u0) / 0.5))
    for i in range(steps):
        ua, ub = u0 + (u1 - u0) * i / steps, u0 + (u1 - u0) * (i + 1) / steps
        tp = min(top(ua), top(ub))
        if tp - ybot < 0.05:
            continue
        for yb in [ybot + j * 0.5 for j in range(int((tp - ybot) / 0.5) + 1)]:
            yt = min(yb + 0.5, tp)
            if yt - yb < 0.02:
                continue
            bk = batter * ((yb + yt) / 2 - ybot)
            c = O + U * ((ua + ub) / 2) + N * (-0.06 - depth / 2 - bk) + Vector((0, (yb + yt) / 2, 0))
            box(core, c, (ub - ua + 0.01, yt - yb + 0.01, depth), r)
    y = ybot
    row = 0
    while y < tmax - 0.06:
        h = R.uniform(hmin, hmax)
        u = u0 - R.uniform(0, lmax * 0.6) if row % 2 else u0
        while u < u1:
            L = R.uniform(lmin, lmax)
            ua, ub = max(u, u0), min(u + L, u1)
            u += L
            if ub - ua < 0.12:
                continue
            tp = min(top(ua + 0.05), top(ub - 0.05))
            hh = min(h, tp - y)
            if hh < 0.09:
                continue
            hs = hh * R.uniform(0.9, 1.0) - gap
            bk = batter * (y + hh / 2 - ybot)
            pr = R.uniform(-prot, prot)
            c = O + U * ((ua + ub) / 2) + N * (pr - depth / 2 - bk) + Vector((0, y + hh / 2, 0))
            rr = r @ Matrix.Rotation(R.uniform(-0.015, 0.015), 3, 'Z') @ Matrix.Rotation(-math.atan(batter) + R.uniform(-0.02, 0.02), 3, 'X') if True else r
            col = tintfn(c) if tintfn else tint(0.1, R.uniform(-0.03, 0.04))
            box(m, c, (ub - ua - gap, hs, depth), rr, col)
        y += h
        row += 1

def wet(base_y, span=0.9, green=0.0):
    """물가 쪽으로 어둡고 푸르스름하게."""
    def f(c):
        k = jit(0.1)
        w = max(0.0, 1 - (c.y - base_y) / span)
        d = 1 - 0.35 * w
        return (k * d * (1 - 0.06 * w * green), k * d, k * d * (1 - 0.15 * w * green))
    return f

# ------------------------------------------------------------------ 기와·함석 지붕
def roof_gable(cx, cz, half_u, half_v, ye, k, oe, og, yaw=0.0, kind="tile", period=0.30, rowlen=0.235,
               fascia=True, rafters=True, gutter=True, ridge=True, deck_m="wood_dark"):
    """맞배지붕. 로컬 u = 처마 방향(양쪽 경사), v = 용마루 방향. ye = 벽선에서의 처마 높이, k = 기울기(tan)."""
    R3 = rot(yaw)
    C = Vector((cx, 0, cz))
    def W(u, y, v):
        return C + R3 @ Vector((u, y, v))
    ridge_y = ye + half_u * k
    norm = math.sqrt(1 + k * k)
    v0, v1 = -half_v - og, half_v + og
    for side in (-1, 1):
        # 경사면 위의 점: u = side*(half_u+oe) 처마끝 → 0 용마루
        eave_u = side * (half_u + oe)
        eave_y = ye - oe * k
        up = Vector((-side, k, 0)) / norm            # 경사 따라 위로
        nrm = Vector((side * k, 1, 0)) / norm         # 지붕면 바깥
        slope_len = (half_u + oe) * norm
        base = Vector((eave_u, eave_y, 0))
        # 바탕(지붕널): 두께 0.08
        th = 0.08
        p0 = base - nrm * th; ln = slope_len
        cen = p0 + up * (ln / 2) + nrm * (th / 2)
        # 바탕 상자: 로컬 축 (경사방향 up, 법선 nrm, v)
        M = Matrix((up, nrm, up.cross(nrm))).transposed()  # 열 = up, nrm, 옆
        box(deck_m, C + R3 @ cen, (ln, th, v1 - v0), R3 @ M)
        if kind == "tile":
            nrow = int(slope_len / rowlen) + 1
            ns = max(8, int((v1 - v0) / period * 6))
            for j in range(nrow):
                s0 = j * rowlen; s1 = min(s0 + rowlen + 0.03, slope_len - 0.02)
                if s1 - s0 < 0.05:
                    continue
                def wave(v):
                    t = ((v - v0) / period) % 1.0
                    return 0.012 * (1 - math.cos(2 * math.pi * t / 0.72)) / 2 if t < 0.72 else 0.012 + 0.03 * (1 - math.cos(2 * math.pi * (t - 0.72) / 0.28)) / 2
                lift = 0.045
                vs, fs, cols = [], [], []
                for i in range(ns + 1):
                    v = v0 + (v1 - v0) * i / ns
                    w = wave(v)
                    a = base + up * s0
                    b = base + up * s1
                    vs.append(W(*(a + nrm * (lift + w) + Vector((0, 0, v)))))      # 아래 끝 위
                    vs.append(W(*(b + nrm * (w * 0.6) + Vector((0, 0, v)))))         # 위 끝
                    vs.append(W(*(a + nrm * (w * 0.25) - up * 0.004 + Vector((0, 0, v)))))  # 아래 끝 밑(마구리)
                tc = tint(0.07)
                for i in range(ns):
                    q = 3 * i; n_ = q + 3
                    if side < 0:
                        fs.append((q, n_, n_ + 1, q + 1)); fs.append((q + 2, n_ + 2, n_, q))
                    else:
                        fs.append((q, q + 1, n_ + 1, n_)); fs.append((q + 2, q, n_, n_ + 2))
                    cols += [tc, (tc[0] * 0.8, tc[1] * 0.8, tc[2] * 0.8)]
                prim("roof_tile", vs, fs, cols=cols, smooth=True)
            # 박공 끝 기와(けらば): 경사 따라 둥근 막대
            for vv in (v0 + 0.06, v1 - 0.06):
                a = base + nrm * 0.06 + Vector((0, 0, vv))
                cyl("roof_tile", W(*a), (R3 @ up), slope_len - 0.05, 0.07, n=8)
        elif kind == "tin":
            ns = max(8, int((v1 - v0) / 0.13 * 6))
            vs, fs = [], []
            for i in range(ns + 1):
                v = v0 + (v1 - v0) * i / ns
                w = 0.018 * (0.5 + 0.5 * math.cos(2 * math.pi * v / 0.13))
                vs.append(W(*(base + nrm * (0.01 + w) + Vector((0, 0, v)))))
                vs.append(W(*(base + up * slope_len + nrm * (0.01 + w) + Vector((0, 0, v)))))
            for i in range(ns):
                q = 2 * i
                fs.append((q, q + 2, q + 3, q + 1) if side < 0 else (q, q + 1, q + 3, q + 2))
            prim("tin", vs, fs, smooth=True)
        elif kind == "simple":
            pass
        # 처마 끝 판(鼻隠し)
        if fascia:
            fc = base - nrm * 0.06 + Vector((0, 0, 0))
            box("wood_dark", W(*(fc + Vector((side * 0.02, -0.05, 0)))), (0.04, 0.2, v1 - v0 + 0.04), R3)
        # 서까래 끝
        if rafters:
            n_r = int((v1 - v0) / 0.45)
            for i in range(n_r + 1):
                v = v0 + 0.1 + (v1 - v0 - 0.2) * i / max(1, n_r)
                ln_r = oe * norm + 0.15
                cc = Vector((side * (half_u + oe / 2 - 0.03), ye - (oe / 2) * k - 0.13, v))
                box("wood_dark", W(*cc), (ln_r, 0.07, 0.055), R3 @ M)
        # 물받이 + 선홈통(북서 모서리 쪽에만)
        if gutter:
            gp = Vector((eave_u + side * 0.08, eave_y - 0.13, v0))
            cyl("metal_gutter", W(*gp), R3 @ Vector((0, 0, 1)), v1 - v0, 0.055, n=8)
    if ridge:
        # 용마루: 착 쌓은 납작 기와 3켜 + 둥근 기와 + 회 줄
        box("plaster", W(0, ridge_y + 0.03, 0), (0.22, 0.1, v1 - v0 - 0.1), R3)
        for i in range(3):
            box("roof_tile", W(0, ridge_y + 0.09 + i * 0.055, 0), (0.3 - i * 0.03, 0.05, v1 - v0 - 0.05 - i * 0.04), R3, tint(0.04))
        cyl("roof_tile", W(0, ridge_y + 0.27, v0 + 0.02), R3 @ Vector((0, 0, 1)), v1 - v0 - 0.04, 0.085, n=10)
        for vv in (v0 - 0.02, v1 + 0.02):  # 귀면 기와 자리(단순 덩어리)
            box("roof_tile", W(0, ridge_y + 0.2, vv), (0.36, 0.42, 0.12), R3)
            box("roof_tile", W(0, ridge_y + 0.43, vv), (0.2, 0.08, 0.12), R3)
    # 박공널(破風板)
    if fascia:
        for vv in (v0 - 0.02, v1 + 0.02):
            for side in (-1, 1):
                eu = side * (half_u + oe); ey = ye - oe * k
                a = Vector((eu, ey - 0.05, vv)); b = Vector((0, ridge_y - 0.02, vv))
                d = b - a
                dn = d.normalized()
                M = Matrix((dn, Vector((0, 0, 1)).cross(dn), Vector((0, 0, 1)))).transposed()
                box("wood_dark", W(*((a + b) / 2)), (d.length + 0.1, 0.22, 0.045), R3 @ M)
    return ridge_y

# ------------------------------------------------------------------ 창·문
def window(face_c, yaw, w, h, kind="wood", lattice=False, depth_m="interior"):
    """벽면 중심 face_c(바닥 아래 끝 중앙 아님: 창 중심), yaw: 바깥이 로컬 +z 쪽."""
    r = rot(yaw)
    C = Vector(face_c)
    def P(x, y, z):
        return C + r @ Vector((x, y, z))
    fm = "wood_dark" if kind == "wood" else "metal_light"
    t = 0.06 if kind == "wood" else 0.04
    box(depth_m, P(0, 0, -0.25), (w, h, 0.4), r)
    box("glass", P(0, 0, -0.02), (w - 0.02, h - 0.02, 0.01), r)
    box(fm, P(0, h / 2 + t / 2, 0.01), (w + 2 * t, t, 0.08), r)
    box(fm, P(0, -h / 2 - t / 2, 0.02), (w + 2 * t + 0.06, t, 0.1), r)
    for sx in (-1, 1):
        box(fm, P(sx * (w / 2 + t / 2), 0, 0.01), (t, h, 0.08), r)
    box(fm, P(0, 0, 0.0), (0.035, h, 0.05), r)  # 미서기 가운데 문살
    if kind == "wood":
        for yy in (-h / 6, h / 6):
            box(fm, P(0, yy, -0.005), (w, 0.02, 0.03), r)
    if lattice:  # 면격자: 세로 나무 살
        n = int(w / 0.075)
        for i in range(n + 1):
            box("wood", P(-w / 2 + w * i / n, 0, 0.09), (0.028, h + 0.04, 0.035), r, tint(0.05))
        for yy in (-h / 2 + 0.06, h / 2 - 0.06):
            box("wood_dark", P(0, yy, 0.115), (w + 0.04, 0.04, 0.03), r)

# ------------------------------------------------------------------ 나무
def tree(base, height, crown, leaf="leaf", nblob=10, trunk_r=0.12, fruit=0, lean=(0, 0), seed=0.0, colfn=None, sub=2, cards=260, card_size=0.11):
    b = Vector(base)
    top = b + Vector((lean[0], height * 0.62, lean[1]))
    segs = 4
    prev = b
    for i in range(segs):
        t = (i + 1) / segs
        p = b.lerp(top, t) + Vector((R.uniform(-0.12, 0.12), 0, R.uniform(-0.12, 0.12))) * (1 if i < segs - 1 else 0)
        d = p - prev
        cyl("bark", prev, d, d.length + 0.03, trunk_r * (1 - 0.5 * i / segs), trunk_r * (1 - 0.5 * (i + 1) / segs), n=8)
        prev = p
    cc = b + Vector((lean[0], height - crown[1], lean[1]))
    for i in range(5):  # 가지
        ang = R.uniform(0, 2 * math.pi)
        s = top + Vector((0, -R.uniform(0, height * 0.2), 0))
        d = Vector((math.cos(ang), R.uniform(0.4, 0.9), math.sin(ang)))
        cyl("bark", s, d, crown[0] * 0.7, trunk_r * 0.4, trunk_r * 0.15, n=6)
    pts = []
    for i in range(nblob):
        a = R.uniform(0, 2 * math.pi); rr = R.uniform(0.2, 0.75)
        p = cc + Vector((math.cos(a) * crown[0] * rr, R.uniform(-0.45, 0.55) * crown[1], math.sin(a) * crown[2] * rr))
        rad = R.uniform(0.45, 0.65)
        rr3 = (crown[0] * rad, crown[1] * rad * 0.85, crown[2] * rad)
        blob(leaf, p, rr3, sub=sub, rough=0.3, seed=seed + i * 3.1, colfn=colfn)
        if cards:
            leafcards("card_" + leaf, p, rr3, int(2.4 * cards * rad * rad * crown[0] * crown[2] / 2.0), colfn, size=card_size, seed=seed + i * 3.1)
        pts.append((p, crown[0] * rad))
    for i in range(fruit):
        p, rad = R.choice(pts)
        d = Vector((R.uniform(-1, 1), R.uniform(-0.6, 0.5), R.uniform(-1, 1))).normalized()
        blob("fruit", p + d * rad * 1.08, (0.065, 0.058, 0.065), sub=1, rough=0.05)

def leafcards(m, c, rad, count, colfn, size=0.1, seed=0.0):
    """덩어리 겉에 잎 모양 작은 판(6각)을 흩뿌림."""
    c = Vector(c)
    vs, fs, cols = [], [], []
    for i in range(count):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1) * 0.9 + 0.15, R.gauss(0, 1))).normalized()
        n = noise.noise(d * 1.6 + Vector((seed, seed * 0.7, seed * 1.3)))
        k = (1 + 0.3 * n) * R.uniform(0.92, 1.1)
        p = c + Vector((d.x * rad[0], d.y * rad[1], d.z * rad[2])) * k
        nn = (d + Vector((R.uniform(-0.6, 0.6), R.uniform(-0.3, 0.6), R.uniform(-0.6, 0.6)))).normalized()
        t = nn.cross(Vector((0, 1, 0)) if abs(nn.y) < 0.9 else Vector((1, 0, 0))).normalized()
        a = R.uniform(0, 6.283)
        t = (t * math.cos(a) + nn.cross(t) * math.sin(a)).normalized()
        b = nn.cross(t)
        L = size * R.uniform(0.75, 1.3); W = L * 0.45
        o = len(vs)
        for (u, v) in ((-1, 0), (-0.45, 0.85), (0.45, 0.85), (1, 0), (0.45, -0.85), (-0.45, -0.85)):
            vs.append(p + t * (u * L / 2) + b * (v * W / 2) + nn * (0.012 * (1 - abs(u))))
        fs.append((o, o + 1, o + 2, o + 3, o + 4, o + 5))
        cc = colfn(p)
        sh = 0.75 + 0.35 * max(0.0, d.y * 0.5 + 0.5)    # 위쪽 잎이 밝게
        cols.append((cc[0] * sh, cc[1] * sh, cc[2] * sh))
    prim(m, vs, fs, cols=cols)

def leafcol(base, var):
    def f(c):
        n = noise.noise(c * 0.6)
        k = 1 + var * n + R.uniform(-0.05, 0.05)
        top = 1 + 0.12 * max(0, n)
        return (base[0] * k * top, base[1] * k * top, base[2] * k)
    return f

def tuft(m, p, h=0.25, n=7, spread=0.12, col=None):
    p = Vector(p)
    for i in range(n):
        a = R.uniform(0, 2 * math.pi)
        o = Vector((math.cos(a), 0, math.sin(a))) * R.uniform(0, spread)
        hh = h * R.uniform(0.6, 1.2)
        tip = p + o * 2.2 + Vector((R.uniform(-0.06, 0.06), hh, R.uniform(-0.06, 0.06)))
        side = Vector((-math.sin(a), 0, math.cos(a))) * 0.018
        c = col or tint(0.15, R.uniform(-0.05, 0.1))
        prim(m, [p + o - side, p + o + side, tip], [(0, 1, 2), (0, 2, 1)], c)

def wire(a, b, sag, r=0.012, n=18):
    a, b = Vector(a), Vector(b)
    prev = a
    for i in range(1, n + 1):
        t = i / n
        p = a.lerp(b, t) - Vector((0, sag * 4 * t * (1 - t), 0))
        d = p - prev
        cyl("wire", prev, d, d.length, r, n=5, caps=False)
        prev = p

# ================================================================== 장면
CH = 1.2           # 개울 안쪽 반폭
WY = -2.12         # 물 높이
BED = -2.4
ZN, ZS = -120.0, 120.0

# --- 서쪽 길(아스팔트) + 흰 선
box2("road", (-4.6, -0.4, ZN), (-1.6, 0.0, ZS))
for z0, z1 in ((ZN, -1.3), (1.3, ZS)):
    box2("paint", (-2.02, 0.0, z0), (-1.92, 0.006, z1))
box2("concrete", (-5.2, -0.4, ZN), (-4.6, 0.08, ZS))  # 길가 측구 덮개
for z in range(int(ZN), int(ZS), 1):
    box("concrete", (-4.9, 0.085, z + 0.5), (0.52, 0.02, 0.96), None, tint(0.06))
# 서쪽 길 건너편 집들(맞은편 낮은 담·집) — 세 번째 샷 배경
def house_generic(x0, x1, z0, z1, y0, floors, wall="plaster", roof="tile", yaw_ridge=0.0, front=-1, seed=0):
    hgt = floors * 2.75 + 0.4
    box2("concrete", (x0, y0, z0), (x1, y0 + 0.4, z1))
    box2(wall, (x0 + 0.02, y0 + 0.4, z0 + 0.02), (x1 - 0.02, y0 + hgt, z1 - 0.02))
    # 층 띠
    for f in range(1, floors):
        yy = y0 + 0.4 + f * 2.75
        box2("wood_dark" if wall != "plaster_grey" else "concrete", (x0 - 0.03, yy - 0.06, z0 - 0.03), (x1 + 0.03, yy + 0.06, z1 + 0.03))
    # 창: 앞면(front=-1 → x0 면, +1 → x1 면)
    fx = x0 if front < 0 else x1
    yawf = -math.pi / 2 if front < 0 else math.pi / 2
    for f in range(floors):
        n = max(1, int((z1 - z0) / 2.4))
        for i in range(n):
            if R.random() < 0.2:
                continue
            zz = z0 + (z1 - z0) * (i + 0.5) / n
            ww = R.choice([0.9, 1.2, 1.6])
            window((fx + front * 0.01, y0 + 0.4 + f * 2.75 + 1.45, zz), yawf, ww, 1.0 if f else 1.1,
                   kind=R.choice(["wood", "alu"]) if wall == "plaster" else "alu", lattice=(f == 0 and R.random() < 0.4))
    # 현관 미닫이 + 작은 차양 + 댓돌
    dz = z0 + (z1 - z0) * R.uniform(0.2, 0.35)
    door_m = R.choice(["wood_dark", "metal_light"])
    fo = front * 0.03
    box2("interior", (fx + fo - 0.01, y0 + 0.4, dz - 0.8), (fx + fo + 0.01, y0 + 2.4, dz + 0.8))
    for zz_ in (dz - 0.8, dz, dz + 0.8):
        box(door_m, (fx + fo * 1.5, y0 + 1.4, zz_), (0.05, 2.0, 0.06))
    box(door_m, (fx + fo * 1.5, y0 + 2.42, dz), (0.06, 0.07, 1.66))
    box(door_m, (fx + fo * 1.5, y0 + 0.43, dz), (0.06, 0.07, 1.66))
    box2("glass", (fx + fo - 0.005, y0 + 0.8, dz - 0.77), (fx + fo + 0.005, y0 + 2.38, dz + 0.77))
    box("tin" if R.random() < 0.5 else "roof_tile", (fx + front * 0.45, y0 + 2.75, dz), (0.9, 0.05, 2.1), rot(0, 0, -front * 0.25))
    box2("concrete", (fx + front * 0.02, y0, dz - 0.7), (fx + front * 0.6, y0 + 0.2, dz + 0.7))
    # 선홈통
    cyl("metal_gutter", (fx + front * 0.08, y0, z1 - 0.15), (0, 1, 0), hgt, 0.035, n=8)
    if R.random() < 0.6:   # 실외기
        az = z1 - R.uniform(0.6, 1.4)
        box2("metal_light", (fx + front * 0.05, y0 + 0.02, az - 0.4), (fx + front * 0.35, y0 + 0.6, az + 0.4))
        cyl("interior", (fx + front * 0.355, y0 + 0.31, az), (front, 0, 0), 0.01, 0.2, n=14)
    if R.random() < 0.5:   # 화분 몇 개
        for i in range(R.randint(2, 4)):
            pz = dz + 1.0 + i * 0.4
            px = fx + front * 0.3
            cyl("pot", (px, y0, pz), (0, 1, 0), 0.22, 0.1, 0.13, n=10)
            blob("leaf", (px, y0 + 0.34, pz), (0.17, 0.2, 0.17), sub=1, rough=0.35, seed=pz, colfn=leafcol((0.8, 1.0, 0.75), 0.3))
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    if yaw_ridge == 0.0:
        roof_gable(cx, cz, (x1 - x0) / 2, (z1 - z0) / 2, y0 + hgt, 0.42 if roof == "tile" else 0.3, 0.5, 0.35, 0.0, roof,
                   rafters=False)
    else:
        roof_gable(cx, cz, (z1 - z0) / 2, (x1 - x0) / 2, y0 + hgt, 0.42 if roof == "tile" else 0.3, 0.5, 0.35, math.pi / 2, roof,
                   rafters=False)

R.seed(5)
zz = ZN
while zz < ZS - 4:
    w = R.uniform(5.5, 8.5)
    fl = R.choice([1, 2, 2])
    wall = R.choice(["plaster", "plaster_grey", "wood"])
    house_generic(-11.0, -6.2, zz + 0.4, zz + w - 0.4, 0.0, fl, wall, R.choice(["tile", "tile", "tin"]), R.choice([0.0, 1.0]), +1)
    # 집 앞 낮은 블록담
    for z in [zz + 0.4 + i * 0.4 for i in range(int((w - 0.8) / 0.4))]:
        box("concrete", (-5.6, 0.45, z + 0.2), (0.15, 0.9, 0.39), None, tint(0.05))
    box2("dirt", (-6.2, -0.3, zz), (-5.2, 0.02, zz + w))
    zz += w
R.seed(11)

# --- 자판기(무늬·상표 없음) 서쪽 길가
vx, vz = -5.15, -4.2
box2("metal_light", (vx - 0.7, 0.0, vz - 0.55), (vx, 1.83, vz + 0.55))
box2("glass", (vx + 0.005, 0.95, vz - 0.47), (vx + 0.012, 1.7, vz + 0.47))
for r_ in range(3):
    for c_ in range(6):
        col = [(1.1, 0.4, 0.3), (0.4, 0.7, 1.1), (1.1, 1.0, 0.5), (0.5, 1.0, 0.6)][(r_ * 6 + c_) % 4]
        box("cloth", (vx + 0.0, 1.08 + r_ * 0.22, vz - 0.38 + c_ * 0.152), (0.02, 0.13, 0.06), None, col)
        box("porcelain", (vx + 0.02, 1.0 + r_ * 0.22, vz - 0.38 + c_ * 0.152), (0.02, 0.025, 0.05))
box2("interior", (vx + 0.0, 0.25, vz - 0.3), (vx + 0.02, 0.45, vz + 0.3))
box2("metal_dark", (vx - 0.72, 1.83, vz - 0.57), (vx + 0.02, 1.88, vz + 0.57))
box("lamp", (vx + 0.01, 1.76, vz), (0.01, 0.06, 0.9))

# --- 서쪽 강가 난간(아연 관)
for z0, z1 in ((ZN, -1.35), (1.35, ZS)):
    n = int((z1 - z0) / 2.0)
    for i in range(n + 1):
        z = z0 + (z1 - z0) * i / n
        cyl("metal_light", (-1.45, 0, z), (0, 1, 0), 0.95, 0.03, n=8)
    for yy in (0.5, 0.9):
        cyl("metal_light", (-1.45, yy, z0), (0, 0, 1), z1 - z0, 0.024, n=8)

# --- 개울: 갓돌, 벽, 바닥, 물, 바위
for sx in (-1, 1):
    # 갓돌
    z = ZN
    while z < ZS:
        L = R.uniform(0.7, 1.1)
        box("stone_cut", (sx * (CH + 0.2), -0.07, z + L / 2), (0.46, 0.16, L - 0.02), None, tint(0.07))
        z += L
    masonry("stone", (sx * CH, 0, 0), (0, 0, 1), (-sx, 0, 0), ZN, ZS, BED, lambda u: -0.15,
            0.26, 0.42, 0.45, 0.95, depth=0.45, batter=0.0, tintfn=wet(WY + 0.1, 0.8, 1.0))
box2("concrete", (-CH - 0.1, BED - 0.25, ZN), (CH + 0.1, BED, ZS))
for i in range(260):  # 자갈
    p = (R.uniform(-CH + 0.1, CH - 0.1), BED, R.uniform(-30, 30))
    s = R.uniform(0.06, 0.16)
    blob("pebble", p, (s * 1.3, s * 0.6, s), sub=1, rough=0.25, seed=i, smooth=True, col=tint(0.15))
for p, s in [((-0.6, BED + 0.1, -3.5), 0.38), ((0.5, BED + 0.05, 4.0), 0.32), ((0.2, BED + 0.1, -8.0), 0.42), ((-0.4, BED, 9.0), 0.3), ((0.7, BED, -14), 0.35)]:
    blob("stone", p, (s * 1.3, s * 0.9, s), sub=2, rough=0.2, seed=p[2], smooth=False, col=tint(0.05))
# 물(잘게 나눈 판: 화풍별 셰이더가 물결)
nz = 180
vs, fs = [], []
for i in range(nz + 1):
    z = ZN + (ZS - ZN) * i / nz
    for x in (-CH, -CH / 3, CH / 3, CH):
        vs.append((x, WY, z))
for i in range(nz):
    for j in range(3):
        q = i * 4 + j
        fs.append((q, q + 4, q + 5, q + 1))
prim("water", vs, fs)
# 물가 풀
for i in range(70):
    sx = R.choice((-1, 1))
    tuft("grass_blade", (sx * (CH - 0.05), WY + 0.02, R.uniform(-25, 25)), h=0.3, n=9)
for i in range(60):
    sx = R.choice((-1, 1))
    tuft("grass_blade", (sx * (CH - 0.02), R.uniform(-1.6, -0.5), R.uniform(-25, 25)), h=0.18, n=5, spread=0.05)

# --- 돌다리
for i, zc in enumerate((-0.66, 0.0, 0.66)):
    box("stone_cut", (0, -0.17, zc), (3.5, 0.32, 0.64), None, tint(0.06))
for sz in (-1, 1):
    zc = sz * 0.9
    box("stone_cut", (0, 0.07, zc), (3.2, 0.14, 0.2), None, tint(0.05))
    for x in (-1.55, 1.55):
        box("stone_cut", (x, 0.42, zc), (0.26, 0.84, 0.26), None, tint(0.05))
        box("stone_cut", (x, 0.88, zc), (0.3, 0.08, 0.3))
        prim("stone_cut", [(x - 0.13, 0.92, zc - 0.13), (x + 0.13, 0.92, zc - 0.13), (x + 0.13, 0.92, zc + 0.13), (x - 0.13, 0.92, zc + 0.13), (x, 1.04, zc)],
             [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (0, 3, 2, 1)])
    box("stone_cut", (0, 0.36, zc), (0.18, 0.58, 0.18))
    box("stone_cut", (0, 0.64, zc), (2.9, 0.13, 0.16), None, tint(0.04))
# 다리 밑 그림자 쪽 받침
for sx in (-1, 1):
    box("stone_cut", (sx * 1.28, -0.42, 0), (0.3, 0.2, 2.2))

# --- 동쪽 골목(흙·자갈)
box2("dirt", (1.6, -0.4, ZN), (5.2, 0.0, ZS))
for i in range(140):  # 흩어진 자갈
    p = (R.uniform(1.7, 4.9), 0.0, R.uniform(-20, 20))
    s = R.uniform(0.03, 0.07)
    blob("pebble", p, (s, s * 0.5, s), sub=1, rough=0.2, seed=i + 500, col=tint(0.2))
# 길가 경계석
z = ZN
while z < ZS:
    L = R.uniform(0.5, 0.8)
    box("stone_cut", (1.68, 0.03, z + L / 2), (0.16, 0.1, L - 0.02), None, tint(0.08))
    z += L

# --- 가운데단 석축 (x=5.0, 1 m 올라갈 때 0.1 뒤로)
TY = 3.2
BAT = 0.1
WX = 5.0
def terrace_tint(c):
    k = jit(0.12)
    w = max(0.0, 1 - c.y / 1.2)
    st = 0.0
    for zs in (-6.0, 9.4, 14.0):     # 물빼기 구멍 아래 얼룩
        if abs(c.z - zs) < 0.35 and c.y < 2.4:
            st = 0.2
    d = 1 - 0.22 * w - st
    return (k * d * 1.02, k * d, k * d * 0.94)
masonry("stone", (WX, 0, 0), (0, 0, 1), (-1, 0, 0), ZN, ZS, 0.0, lambda u: TY - 0.12, 0.3, 0.55, 0.55, 1.25,
        depth=0.55, batter=BAT, prot=0.035, tintfn=terrace_tint)
for zs in (-6.0, 9.4, 14.0, -14.0, 20.0):
    cyl("pipe", (WX + 0.25, 1.5, zs), (-1, 0, 0), 0.45, 0.05, n=10)
# 갓돌 (계단 꼭대기 자리 비움)
z = ZN
while z < ZS:
    L = R.uniform(0.8, 1.2)
    if not (5.8 < z + L / 2 < 7.8):
        box("stone_cut", (WX + BAT * TY + 0.1, TY - 0.05, z + L / 2), (0.5, 0.2, L - 0.02), None, tint(0.07))
    z += L
# 석축 밑 풀, 틈 풀, 담쟁이
for i in range(90):
    tuft("grass_blade", (WX - 0.05, 0.0, R.uniform(-30, 30)), h=0.28, n=8)
for i in range(40):
    tuft("grass_blade", (WX + BAT * 1.5 - 0.04, R.uniform(0.4, 2.8), R.uniform(-30, 30)), h=0.16, n=4, spread=0.04)
for zc in (-9.0, 12.5, -16.0):
    for i in range(14):
        y = R.uniform(0.6, 2.9)
        blob("leaf", (WX + BAT * y - 0.08, y, zc + R.uniform(-1.2, 1.2)), (0.08, R.uniform(0.25, 0.45), R.uniform(0.25, 0.5)),
             sub=1, rough=0.3, seed=i + zc, colfn=leafcol((0.85, 1.0, 0.8), 0.25))

# --- 돌계단 (다리 동쪽 끝 옆, 남쪽으로 오름)
NS = 18
Z0, Z1 = 0.4, 6.0
SX0, SX1 = 3.82, 5.25
rise = TY / NS
run = (Z1 - Z0) / NS
for i in range(NS):
    zt = Z0 + i * run
    yt = (i + 1) * rise
    box("stone_cut", ((SX0 + SX1) / 2, yt - 0.18, zt + run / 2 + 0.01), (SX1 - SX0, 0.36, run + 0.04), None, tint(0.06))
    if R.random() < 0.5:
        tuft("grass_blade", (SX1 - 0.12, yt, zt + run - 0.03), h=0.12, n=4, spread=0.03)
# 층계참
box2("stone_cut", (SX0, TY - 0.3, Z1), (WX + BAT * TY, TY, Z1 + 1.6))
def stair_top(u):  # u = z
    if u < Z0:
        return 0.0
    if u < Z1:
        return (u - Z0) / (Z1 - Z0) * TY
    return TY
masonry("stone", (3.6, 0, 0), (0, 0, 1), (-1, 0, 0), Z0 - 0.05, Z1 + 1.6, 0.0, lambda u: stair_top(u) - 0.05, 0.25, 0.4, 0.4, 0.85,
        depth=0.3, batter=0.0, tintfn=terrace_tint)
masonry("stone", (3.6, 0, Z1 + 1.6), (1, 0, 0), (0, 0, 1), 0.0, WX - 3.6 + 0.1, 0.0, lambda u: TY - 0.05, 0.25, 0.4, 0.4, 0.85,
        depth=0.3, tintfn=terrace_tint)
# 옆벽 위 비스듬한 갓돌
pitch = math.atan2(TY, Z1 - Z0)
L = math.hypot(TY, Z1 - Z0)
box("stone_cut", (3.73, TY / 2 + 0.06, (Z0 + Z1) / 2), (0.3, 0.12, L + 0.1), rot(0, -pitch), tint(0.04))
box("stone_cut", (3.73, TY + 0.06, Z1 + 0.8), (0.3, 0.12, 1.6))
# 손잡이 난간(짙은 녹색 칠 쇠)
posts = [(0.55, None), (2.0, None), (3.45, None), (4.9, None), (6.0, None), (7.5, None)]
pts = []
for z, _ in posts:
    y = stair_top(z) + 0.12
    cyl("metal_dark", (3.73, y, z), (0, 1, 0), 0.85, 0.022, n=8)
    pts.append(Vector((3.73, y + 0.85, z)))
for a, b in zip(pts, pts[1:]):
    cyl("metal_dark", a, b - a, (b - a).length, 0.025, n=8)
for a, b in zip(pts, pts[1:]):
    m1, m2 = a - Vector((0, 0.42, 0)), b - Vector((0, 0.42, 0))
    cyl("metal_dark", m1, m2 - m1, (m2 - m1).length, 0.014, n=6)

# --- 가운데단 바닥(풀·흙), 디딤돌, 생울타리
box2("grass", (WX + 0.2, TY - 0.6, ZN), (12.6, TY, ZS))
box2("dirt", (5.6, TY - 0.58, 5.8), (7.0, TY + 0.005, 7.7))
for i, (x, z) in enumerate([(6.1, 6.5), (6.4, 5.7), (6.55, 4.9), (6.6, 4.1), (6.62, 3.4)]):
    blob("stone_cut", (x, TY + 0.02, z), (0.3, 0.06, 0.26), sub=1, rough=0.12, seed=i * 7, smooth=False, col=tint(0.08))
hedge_col = leafcol((0.78, 0.95, 0.7), 0.3)
for z0, z1 in ((ZN, 5.6), (7.9, ZS)):
    z = z0
    while z < z1:
        hgt = R.uniform(0.34, 0.46)
        cp = (WX + BAT * TY + 0.55 + R.uniform(-0.06, 0.06), TY + hgt * 0.9, z)
        rr3 = (R.uniform(0.36, 0.44), hgt, R.uniform(0.42, 0.55))
        blob("leaf", cp, rr3, sub=2, rough=0.22, seed=z, colfn=hedge_col)
        if abs(z) < 30:
            leafcards("card_leaf", cp, rr3, 190, hedge_col, size=0.08, seed=z)
        z += R.uniform(0.45, 0.6)
for i in range(200):
    x = R.uniform(5.6, 12.3); z = R.uniform(-20, 20)
    if 6.8 < x < 11.3 and 0.2 < z < 6.0:
        continue
    tuft("grass_blade", (x, TY, z), h=0.16, n=6, spread=0.1)

# --- 다이쇼 무렵 나무집 (가운데단)
HX0, HX1, HZ0, HZ1 = 7.0, 11.0, 0.5, 5.7
FY = TY + 0.45       # 마루 높이
EY = FY + 2.75       # 처마 벽선 높이
box2("concrete", (HX0 - 0.04, TY - 0.1, HZ0 - 0.04), (HX1 + 0.04, FY - 0.05, HZ1 + 0.04))
box2("interior", (HX0 + 0.15, FY, HZ0 + 0.15), (HX1 - 0.15, EY, HZ1 - 0.15))
for (x, z) in ((HX0, HZ0), (HX1, HZ0), (HX0, HZ1), (HX1, HZ1), (HX0, 2.55), (HX0, 4.65), (HX1, 3.1), (9.0, HZ0), (9.0, HZ1)):
    box("wood_dark", (x, (FY - 0.08 + EY) / 2, z), (0.13, EY - FY + 0.08, 0.13))
for (a, b) in (((HX0, HZ0), (HX1, HZ0)), ((HX0, HZ1), (HX1, HZ1)), ((HX0, HZ0), (HX0, HZ1)), ((HX1, HZ0), (HX1, HZ1))):
    for yy, hh in ((FY - 0.02, 0.12), (FY + 2.05, 0.1), (EY - 0.05, 0.14)):
        if a[0] == b[0]:
            box("wood_dark", (a[0], yy, (a[1] + b[1]) / 2), (0.15, hh, abs(b[1] - a[1]) + 0.13))
        else:
            box("wood_dark", ((a[0] + b[0]) / 2, yy, a[1]), (abs(b[0] - a[0]) + 0.13, hh, 0.15))

def clapboard(face, u0, u1, y0, y1, holes=()):
    """face: ('x', x, outward ±1) 또는 ('z', z, ±1). 아래가 살짝 들린 겹친 판 + 세로 누름대."""
    ax, val, out = face
    bh = 0.21
    y = y0
    while y < y1 - 0.02:
        hh = min(bh, y1 - y)
        segs = [(u0, u1)]
        for (hu0, hu1, hy0, hy1) in holes:
            if y + hh > hy0 and y < hy1:
                ns = []
                for a, b in segs:
                    if b <= hu0 or a >= hu1:
                        ns.append((a, b))
                    else:
                        if a < hu0: ns.append((a, hu0))
                        if b > hu1: ns.append((hu1, b))
                segs = ns
        for a, b in segs:
            if b - a < 0.05:
                continue
            c = tint(0.12, R.uniform(-0.02, 0.04))
            if ax == 'x':
                box("wood", (val + out * 0.035, y + hh / 2, (a + b) / 2), (0.025, hh + 0.025, b - a), rot(0, 0, out * 0.13), c)
            else:
                box("wood", ((a + b) / 2, y + hh / 2, val + out * 0.035), (b - a, hh + 0.025, 0.025), rot(0, 0, 0) @ Matrix.Rotation(-out * 0.13, 3, 'X'), c)
        y += bh
    # 누름대
    n = int((u1 - u0) / 0.45)
    for i in range(1, n):
        u = u0 + (u1 - u0) * i / n
        if any(hu0 - 0.02 < u < hu1 + 0.02 for (hu0, hu1, hy0, hy1) in holes):
            # 구멍 위아래만
            for (hu0, hu1, hy0, hy1) in holes:
                if hu0 - 0.02 < u < hu1 + 0.02:
                    for ya, yb in ((y0, hy0), (hy1, y1)):
                        if yb - ya > 0.05:
                            if ax == 'x':
                                box("wood_dark", (val + out * 0.065, (ya + yb) / 2, u), (0.03, yb - ya, 0.035))
                            else:
                                box("wood_dark", (u, (ya + yb) / 2, val + out * 0.065), (0.035, yb - ya, 0.03))
            continue
        if ax == 'x':
            box("wood_dark", (val + out * 0.065, (y0 + y1) / 2, u), (0.03, y1 - y0, 0.035))
        else:
            box("wood_dark", (u, (y0 + y1) / 2, val + out * 0.065), (0.035, y1 - y0, 0.03))

CB = FY + 2.0  # 판벽 위 끝 → 위는 회벽
ENT = (2.75, 4.45, FY, FY + 1.95)   # 현관 (z0,z1,y0,y1)
WIN1 = (0.95, 2.35, FY + 0.8, FY + 1.85)
clapboard(('x', HX0, -1), HZ0 + 0.07, HZ1 - 0.07, FY, CB, holes=(ENT, WIN1))
clapboard(('x', HX1, 1), HZ0 + 0.07, HZ1 - 0.07, FY, CB)
WIN2 = (8.0, 9.4, FY + 0.85, FY + 1.85)
clapboard(('z', HZ0, -1), HX0 + 0.07, HX1 - 0.07, FY, CB, holes=(WIN2,))
clapboard(('z', HZ1, 1), HX0 + 0.07, HX1 - 0.07, FY, CB)
# 회벽 띠(판벽 위 ~ 처마)
box2("plaster", (HX0 - 0.03, CB + 0.05, HZ0 + 0.07), (HX0 + 0.02, EY - 0.12, HZ1 - 0.07))
box2("plaster", (HX1 - 0.02, CB + 0.05, HZ0 + 0.07), (HX1 + 0.03, EY - 0.12, HZ1 - 0.07))
box2("plaster", (HX0 + 0.07, CB + 0.05, HZ0 - 0.03), (HX1 - 0.07, EY - 0.12, HZ0 + 0.02))
box2("plaster", (HX0 + 0.07, CB + 0.05, HZ1 - 0.02), (HX1 - 0.07, EY - 0.12, HZ1 + 0.03))
# 현관 미닫이(격자 유리문 두 짝)
ez0, ez1, ey0, ey1 = ENT
box2("interior", (HX0 + 0.02, ey0, ez0), (HX0 + 0.6, ey1, ez1))
for k, (za, zb) in enumerate(((ez0 + 0.03, (ez0 + ez1) / 2 + 0.02), ((ez0 + ez1) / 2 - 0.02, ez1 - 0.03))):
    xo = HX0 - 0.03 - k * 0.04
    box2("wood_dark", (xo - 0.03, ey0, za), (xo + 0.01, ey1, za + 0.06))
    box2("wood_dark", (xo - 0.03, ey0, zb - 0.06), (xo + 0.01, ey1, zb))
    box2("wood_dark", (xo - 0.03, ey0, za), (xo + 0.01, ey0 + 0.25, zb))
    box2("wood_dark", (xo - 0.03, ey1 - 0.06, za), (xo + 0.01, ey1, zb))
    box2("glass", (xo - 0.01, ey0 + 0.25, za + 0.06), (xo, ey1 - 0.06, zb - 0.06))
    n = 7
    for i in range(1, n):
        z = za + (zb - za) * i / n
        box2("wood_dark", (xo - 0.035, ey0 + 0.25, z - 0.012), (xo - 0.005, ey1 - 0.06, z + 0.012))
    for y in (ey0 + 0.95, ey0 + 1.25):
        box2("wood_dark", (xo - 0.035, y - 0.012, za), (xo - 0.005, y + 0.012, zb))
box2("wood_dark", (HX0 - 0.08, ey1, ez0 - 0.1), (HX0 + 0.03, ey1 + 0.1, ez1 + 0.1))  # 문 위 인방
box2("stone_cut", (HX0 - 0.7, TY, ez0 + 0.15), (HX0 - 0.05, FY - 0.12, ez1 - 0.15))  # 댓돌
# 현관 차양(작은 기와 지붕): 벽에서 바깥으로 경사
cz = (ez0 + ez1) / 2
for j in range(4):
    s = j * 0.2
    y = ey1 + 0.55 - s * 0.45 - 0.0
    for i in range(10):
        z = ez0 - 0.35 + (ez1 - ez0 + 0.7) * (i + 0.5) / 10
        box("roof_tile", (HX0 - 0.15 - s, y, z), (0.24, 0.035, (ez1 - ez0 + 0.7) / 10 - 0.012), rot(0, 0, math.atan(0.45)), tint(0.06))
box("wood_dark", (HX0 - 0.86, ey1 + 0.12, cz), (0.04, 0.14, ez1 - ez0 + 0.75))
for zz in (ez0 - 0.25, ez1 + 0.25):
    box("wood_dark", (HX0 - 0.42, ey1 + 0.22, zz), (0.8, 0.06, 0.06), rot(0, 0, math.atan(0.45)))
# 창들
window((HX0 - 0.01, (WIN1[2] + WIN1[3]) / 2, (WIN1[0] + WIN1[1]) / 2), -math.pi / 2, WIN1[1] - WIN1[0], WIN1[3] - WIN1[2], "wood", lattice=True)
window(((WIN2[0] + WIN2[1]) / 2, (WIN2[2] + WIN2[3]) / 2, HZ0 - 0.01), math.pi, WIN2[1] - WIN2[0], WIN2[3] - WIN2[2], "wood")
# 박공 삼각(세로 판)
HU = (HX1 - HX0) / 2
K = 0.45
for zf, out in ((HZ0, -1), (HZ1, 1)):
    n = 24
    for i in range(n):
        x = HX0 + 0.05 + (HX1 - HX0 - 0.1) * (i + 0.5) / n
        top = EY + (HU - abs(x - (HX0 + HX1) / 2)) * K
        box("wood", (x, (EY - 0.1 + top) / 2, zf + out * 0.02), ((HX1 - HX0 - 0.1) / n - 0.008, top - EY + 0.1, 0.03), None, tint(0.05, 0.01))
    # 환기창
    box("wood_dark", ((HX0 + HX1) / 2, EY + 0.45, zf + out * 0.05), (0.42, 0.3, 0.04))
    for i in range(4):
        box("interior", ((HX0 + HX1) / 2, EY + 0.36 + i * 0.06, zf + out * 0.07), (0.34, 0.02, 0.02))
ridge_y = roof_gable((HX0 + HX1) / 2, (HZ0 + HZ1) / 2, HU, (HZ1 - HZ0) / 2, EY, K, 0.6, 0.45, 0.0, "tile")
# 선홈통(북서 모서리)
cyl("metal_gutter", (HX0 - 0.48, EY - 0.42, HZ0 - 0.38), (0.5, -0.6, 0.5), 0.5, 0.035, n=8)
cyl("metal_gutter", (HX0 - 0.15, TY + 0.05, HZ0 - 0.08), (0, 1, 0), EY - TY - 0.75, 0.035, n=8)
# 실외기·배관·계량기·문패·화분·우편함
box2("metal_light", (8.0, TY + 0.02, HZ0 - 0.42), (8.82, TY + 0.6, HZ0 - 0.1))
cyl("interior", (8.38, TY + 0.31, HZ0 - 0.425), (0, 0, -1), 0.01, 0.2, n=16)
for i in range(5):
    box("metal_dark", (8.38, TY + 0.13 + i * 0.09, HZ0 - 0.435), (0.44, 0.012, 0.01))
cyl("porcelain", (8.85, TY + 0.4, HZ0 - 0.2), (0, 1, 0), 1.1, 0.03, n=8)
cyl("porcelain", (8.85, TY + 1.5, HZ0 - 0.2), (0, 0, 1), 0.2, 0.03, n=8)
box2("metal_light", (HX0 - 0.06, FY + 1.3, HZ0 + 0.2), (HX0 - 0.02, FY + 1.7, HZ0 + 0.48))
box2("wood", (HX0 - 0.05, FY + 1.3, 4.6), (HX0 - 0.02, FY + 1.62, 4.68))
for i, (x, z) in enumerate(((6.55, 2.35), (6.7, 4.75), (6.6, 5.1))):
    cyl("pot", (x, TY, z), (0, 1, 0), 0.26, 0.13, 0.17, n=12, smooth=True)
    blob("leaf", (x, TY + 0.42, z), (0.24, 0.24, 0.24), sub=2, rough=0.35, seed=i * 11, colfn=leafcol((0.8, 1.0, 0.75), 0.3))
    leafcards("card_leaf", (x, TY + 0.42, z), (0.24, 0.24, 0.24), 70, leafcol((0.8, 1.0, 0.75), 0.3), size=0.07, seed=i * 11)
cyl("metal_dark", (5.9, TY, 7.85), (0, 1, 0), 1.0, 0.03, n=8)
box2("metal_dark", (5.78, TY + 1.0, 7.72), (6.02, TY + 1.32, 8.0))
# 빨래 장대 (집 남쪽)
for z in (6.2, 8.6):
    cyl("metal_light", (9.2, TY, z), (0, 1, 0), 1.9, 0.025, n=8)
cyl("metal_light", (9.2, TY + 1.85, 6.2), (0, 0, 1), 2.4, 0.02, n=8)
for i, z in enumerate((6.6, 7.2, 7.75, 8.2)):
    box("cloth", (9.2, TY + 1.5, z), (0.02, 0.7, 0.42), None, (1, 1, 1) if i % 2 else (0.75, 0.85, 1.05))

# --- 감나무 (집 북쪽)
R.seed(23)
def kaki_col(c):
    n = noise.noise(c * 0.9 + Vector((3, 0, 0)))
    g = max(0.0, min(1.0, 0.5 + n))
    base = (0.95, 0.72, 0.42) if g > 0.45 else (0.78, 0.86, 0.5)
    k = 1 + R.uniform(-0.08, 0.08)
    return (base[0] * k, base[1] * k, base[2] * k)
tree((8.0, TY, -1.8), 5.0, (1.8, 1.4, 1.7), leaf="leaf_autumn", nblob=22, trunk_r=0.13, fruit=46, lean=(-0.3, 0.1), seed=3.0,
     colfn=kaki_col, cards=420, card_size=0.12)

# --- 윗단 석축과 쇼와 30년대 2층 집
UX = 12.5; UY = 8.7
masonry("stone", (UX, TY, 0), (0, 0, 1), (-1, 0, 0), ZN, ZS, TY, lambda u: UY - 0.1, 0.35, 0.6, 0.6, 1.3, depth=0.55, batter=0.12,
        tintfn=lambda c: tint(0.12, 0.02))
z = ZN
while z < ZS:
    L = R.uniform(0.8, 1.2)
    box("stone_cut", (UX + 0.12 * (UY - TY) + 0.1, UY - 0.03, z + L / 2), (0.5, 0.18, L - 0.02), None, tint(0.07))
    z += L
box2("grass", (UX + 0.6, UY - 0.6, ZN), (60, UY, ZS))
for i in range(60):
    tuft("grass_blade", (UX + 0.03 + 0.12 * R.uniform(0, 5), TY + 0.02, R.uniform(-25, 25)), h=0.25, n=6)
sx0, sx1, sz0, sz1 = 14.0, 20.5, -3.0, 4.5
house_generic(sx0, sx1, sz0, sz1, UY, 2, "plaster_grey", "tin", 0.0, -1)
R.seed(41)
for (a, b) in ((-30, -21), (-19.5, -12.5), (7.0, 13.5), (16.0, 23.0), (25.0, 33.0), (35, 43), (-42, -33), (46, 54), (-55, -45)):
    house_generic(UX + 1.4 + R.uniform(0, 1.5), UX + 7.5 + R.uniform(0, 2), a, b, UY, R.choice([1, 2, 2]),
                  R.choice(["plaster", "plaster_grey", "wood"]), R.choice(["tile", "tile", "tin"]), R.choice([0.0, 1.0]), -1)
R.seed(43)
# 2층 발코니 + 빨래
by = UY + 0.4 + 2.75
box2("concrete", (sx0 - 0.9, by - 0.12, -1.8), (sx0, by, 3.2))
for i in range(18):
    z = -1.75 + 4.9 * i / 17
    box("metal_dark", (sx0 - 0.88, by + 0.45, z), (0.02, 0.9, 0.02))
box2("metal_dark", (sx0 - 0.9, by + 0.88, -1.8), (sx0 - 0.85, by + 0.93, 3.2))
cyl("metal_light", (sx0 - 0.5, by + 1.9, -1.6), (0, 0, 1), 4.6, 0.02, n=6)
for i in range(7):
    z = -1.3 + i * 0.6
    c = [(1.05, 1.0, 0.95), (0.7, 0.8, 1.1), (1.1, 0.85, 0.8)][i % 3]
    box("cloth", (sx0 - 0.5, by + 1.55, z), (0.02, 0.62, 0.45), None, c)
# 큰 느티나무(윗단)
R.seed(31)
tree((14.2, UY, -9.0), 11.0, (4.2, 3.2, 4.0), leaf="leaf_autumn", nblob=26, trunk_r=0.32, seed=9.0, colfn=leafcol((1.0, 0.7, 0.42), 0.4), cards=160, card_size=0.16)
tree((13.4, UY, 9.5), 7.0, (2.4, 2.4, 2.4), leaf="leaf", nblob=18, trunk_r=0.2, seed=4.0, colfn=leafcol((0.8, 0.95, 0.72), 0.3), cards=200, card_size=0.13)

# --- 함석 창고 (동쪽 골목 남쪽)
box2("wood", (2.1, 0, 12.0), (4.7, 2.3, 15.5))
roof_gable(3.4, 13.75, 1.3, 1.75, 2.3, 0.25, 0.25, 0.2, 0.0, "tin", fascia=False, rafters=False, gutter=False, ridge=False)
box2("metal_dark", (2.05, 0.1, 12.6), (2.1, 2.0, 14.0))

# --- 전봇대·전선·방범등
def pole(x, z, h=9.5):
    cyl("concrete_pole", (x, 0, z), (0, 1, 0), h, 0.17, 0.12, n=12)
    box2("stripe", (x - 0.18, 0.4, z - 0.18), (x + 0.18, 2.2, z + 0.18))
    for y in (h - 0.6, h - 1.4):
        box("metal_dark", (x, y, z), (1.5, 0.08, 0.08))
        for dx in (-0.6, -0.2, 0.2, 0.6):
            cyl("porcelain", (x + dx, y + 0.04, z), (0, 1, 0), 0.14, 0.035, n=8)
    for i in range(10):
        y = 2.4 + i * 0.45
        cyl("metal_dark", (x, y, z), (1 if i % 2 else -1, 0, 0), 0.32, 0.012, n=5)
    return [Vector((x + dx, h - 0.6 + 0.18, z)) for dx in (-0.6, -0.2, 0.2, 0.6)] + [Vector((x + dx, h - 1.4 + 0.18, z)) for dx in (-0.6, 0.6)]
P1 = pole(2.3, -2.6)
cyl("metal_light", (2.45, 6.6, -2.6), (0, 1, 0), 0.9, 0.26, n=14)  # 변압기
cyl("metal_dark", (2.3, 5.2, -2.6), (1, 0.15, 0), 0.9, 0.025, n=6)  # 방범등 팔
box("metal_light", (3.2, 5.28, -2.6), (0.34, 0.07, 0.14))
box("lamp", (3.2, 5.24, -2.6), (0.28, 0.02, 0.1))
P2 = pole(2.3, 22.0)
P0 = pole(2.3, -28.0)
P3 = pole(-5.4, -9.0, 9.0)
for a, b in zip(P1, P2):
    wire(a, b, 0.55)
for a, b in zip(P0, P1):
    wire(a, b, 0.5)
for a, b in zip(P3[:2], P1[:2]):
    wire(a, b, 0.4)
wire(P1[3] + Vector((0, -0.8, 0)), Vector((HX0 - 0.05, EY - 0.3, HZ0 + 0.05)), 0.35, r=0.009)
cyl("wire", (2.3, 1.5, -2.6), (0, 1, 0), 6.6, 0.025, n=6)   # 통신선 관
# 곡선 거울 하나(서쪽 길)
cyl("metal_light", (-4.4, 0, 2.2), (0, 1, 0), 2.6, 0.04, n=8)
cyl("stripe", (-4.4, 2.7, 2.2), (0.6, 0, 0.8), 0.06, 0.34, n=16)
cyl("glass", (-4.37, 2.7, 2.24), (0.6, 0, 0.8), 0.02, 0.3, n=16)

# --- 떨어진 잎(골목·계단·다리)
def fallen(n, xr, zr, yfn):
    for i in range(n):
        x = R.uniform(*xr); z = R.uniform(*zr)
        y = yfn(x, z) + 0.008
        a = R.uniform(0, math.pi)
        s = R.uniform(0.04, 0.07)
        c = R.choice([(1.1, 0.55, 0.2), (1.05, 0.8, 0.3), (0.75, 0.45, 0.25), (0.95, 0.4, 0.2)])
        d1 = Vector((math.cos(a), 0, math.sin(a))) * s
        d2 = Vector((-math.sin(a), 0, math.cos(a))) * s * 0.6
        p = Vector((x, y, z))
        prim("leaf_fallen", [p - d1, p + d2, p + d1, p - d2], [(0, 1, 2, 3)], c)
fallen(260, (1.75, 4.9), (-8, 10), lambda x, z: 0.0)
fallen(90, (-1.6, 1.6), (-0.95, 0.95), lambda x, z: 0.0)
fallen(70, (SX0 + 0.05, SX1 - 0.3), (Z0, Z1), lambda x, z: (int((z - Z0) / run) + 1) * rise)
fallen(160, (5.6, 9.5), (-5, 1), lambda x, z: TY)
fallen(40, (-4.4, -2.1), (-12, 6), lambda x, z: 0.0)

# --- 먼 언덕(사방) + 숲 + 먼 집 + 구름
def hill_h(x, z):
    n = 4 * noise.noise(Vector((x * 0.02, z * 0.02, 0.5))) + 2 * noise.noise(Vector((x * 0.07, z * 0.07, 2)))
    if x > 18:          # 동쪽: 마을이 올라가는 비탈
        return UY - 0.4 + (x - 22) * 0.26 * (x > 22) + n
    if x < -12:         # 서쪽 건너 언덕(낮게 시작)
        return -0.4 + max(0, -x - 16) * 0.2 + n * (min(1, max(0, -x - 14) / 10))
    return -30.0
STEP = 6.0
xs = [-260 + i * STEP for i in range(int(520 / STEP) + 1)]
zs = [-260 + j * STEP for j in range(int(520 / STEP) + 1)]
nx = len(xs)
vs, fs = [], []
for z in zs:
    for x in xs:
        y = hill_h(x, z)
        if abs(z) > 125 and -12 <= x <= 18:   # 남북 끝: 골짜기를 막는 낮은 산
            y = 6 + (abs(z) - 125) * 0.3 + 3 * noise.noise(Vector((x * 0.05, z * 0.05, 7)))
        vs.append((x, y, z))
for j in range(len(zs) - 1):
    for i in range(nx - 1):
        q = j * nx + i
        if all(vs[k][1] < -10 for k in (q, q + 1, q + nx, q + nx + 1)):
            continue
        fs.append((q, q + nx, q + nx + 1, q + 1))
prim("hill", vs, fs, smooth=True)
def hill_y(x, z):
    i = min(nx - 2, max(0, int((x + 260) / STEP))); j = min(len(zs) - 2, max(0, int((z + 260) / STEP)))
    tx = (x + 260) / STEP - i; tz = (z + 260) / STEP - j
    a = vs[j * nx + i][1]; b = vs[j * nx + i + 1][1]; c = vs[(j + 1) * nx + i][1]; d = vs[(j + 1) * nx + i + 1][1]
    return (a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + d * tx) * tz
R.seed(77)
placed = 0
while placed < 900:
    x = R.uniform(-250, 250); z = R.uniform(-250, 250)
    if -14 < x < 20 and abs(z) < 128:
        continue
    if 18 < x < 40 and abs(z) < 60:
        continue
    y = hill_y(x, z)
    if y < -5:
        continue
    s_ = R.uniform(2.4, 5.0) * (1 + max(0, abs(x) + abs(z) - 150) / 200)
    autumn = R.random() < 0.38
    blob("leaf_autumn" if autumn else "leaf", (x, y + s_ * 0.75, z), (s_, s_ * 1.15, s_), sub=1, rough=0.25, seed=placed,
         colfn=leafcol((1.0, 0.72 + R.uniform(-0.1, 0.1), 0.45) if autumn else (0.72 + R.uniform(-0.12, 0.1), 0.92, 0.66), 0.25))
    placed += 1
for i, (x, z, w, d) in enumerate([(23, -16, 6, 5), (24, 10, 5, 7), (27, 22, 6, 6), (30, -30, 7, 5), (35, 0, 6, 6), (22, 32, 5, 6), (34, 18, 5, 5),
                                   (24, 44, 6, 6), (26, -44, 6, 5), (38, -14, 6, 6), (31, 56, 5, 6), (-24, -20, 6, 6), (-26, 6, 6, 7), (-23, 30, 6, 5),
                                   (-30, -40, 6, 6), (-34, 50, 7, 6)]):
    y = hill_y(x + w / 2, z + d / 2) - 0.3
    house_generic(x, x + w, z, z + d, y, R.choice([1, 2]), R.choice(["plaster", "plaster_grey", "wood"]), R.choice(["tile", "tin"]),
                  R.choice([0.0, 1.0]), -1 if x > 0 else 1)
# 구름: 납작한 덩어리 무리
R.seed(91)
for (cx, cy, cz, sc) in ((320, 120, 160, 1.0), (380, 150, -60, 1.3), (250, 95, 330, 0.9), (-150, 110, -330, 1.1), (-320, 140, -120, 1.2),
                         (60, 130, 400, 1.0), (420, 175, 240, 1.4), (-60, 160, -420, 1.3)):
    for k in range(R.randint(7, 11)):
        o = Vector((R.uniform(-60, 60), R.uniform(-4, 14), R.uniform(-40, 40))) * sc
        r_ = R.uniform(16, 30) * sc
        blob("cloud", (cx + o.x, cy + o.y, cz + o.z), (r_ * 1.4, r_ * 0.55, r_), sub=2, rough=0.18, seed=k + cx)

# ------------------------------------------------------------------ 출력
BEVEL = {"stone": 0.035, "stone_cut": 0.02, "concrete": 0.01, "wood": 0.004, "wood_dark": 0.008, "metal_light": 0.006,
         "plaster": 0.01, "plaster_grey": 0.01, "mortar": 0.0}
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
for name, a in ACC.items():
    me = bpy.data.meshes.new(name)
    me.from_pydata(a.v, [], a.f)
    me.update()
    attr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
    flat = []
    for f, c in zip(a.f, a.c):
        flat.extend((c[0], c[1], c[2], 1.0) * len(f))
    attr.data.foreach_set("color", flat)
    me.polygons.foreach_set("use_smooth", a.sm)
    me.color_attributes.active_color = attr
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    w = BEVEL.get(name, 0.0)
    if w > 0:
        md = ob.modifiers.new("bv", 'BEVEL')
        md.width = w
        md.segments = 1
        md.limit_method = 'ANGLE'
        md.angle_limit = math.radians(40)
        md.harden_normals = False
    print("obj", name, len(a.v), len(a.f))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_vertex_color='ACTIVE',
                          export_all_vertex_colors=False, export_normals=True, export_texcoords=False, export_materials='EXPORT')
print("WROTE", OUT)
