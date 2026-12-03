# 겉모습 만들기 공용 도구(Blender 안에서 실행): 누적기·기본 도형·돌쌓기·지붕·창·나무·잎·전선·내보내기.
# build_vignette.py(견본)와 build_town9_detail.py(마을)가 함께 씀. 좌표는 게임 기준(x 동, y 위, z 남).
import bpy, math, random, sys
from mathutils import Vector, Matrix, noise

R = random.Random(11)
# ------------------------------------------------------------------ 누적기
class Acc:
    def __init__(s):
        s.v, s.f, s.c, s.sm = [], [], [], []
        s.uv, s.n = {}, {}   # 면 번호 → 모서리별 UV / 법선 (잎 판만)
ACC = {}
HUE = {}   # 재질 → 색 곱(집 한 채씩 칠 색을 바꿀 때 잠깐 채움). 재질 몇 개로 집마다 다른 색.
ALIAS = {}  # 재질 → 바꿔 쓸 재질(집 한 채씩: plaster → plaster_3 처럼 사진 재질 변형을 고름)
import os, collections
PROF = collections.Counter() if os.environ.get("VLIB_PROF") else None   # 삼각형 수를 부른 함수·재질별로 셈(무거운 곳 찾기)
def _prof(m, faces):
    f = sys._getframe(2)
    while f and f.f_code.co_filename.endswith("vlib.py"): f = f.f_back
    PROF[(ALIAS.get(m, m), f.f_code.co_name if f else "?")] += sum(len(x) - 2 for x in faces)
def acc(m):
    return ACC.setdefault(ALIAS.get(m, m), Acc())

def G(p):  # 게임 → 블렌더
    return (p[0], -p[2], p[1])

def prim(m, verts, faces, col=(1, 1, 1), smooth=False, cols=None, uvs=None, nrm=None):
    if PROF is not None: _prof(m, faces)
    a = acc(m)
    o = len(a.v)
    a.v.extend(G(v) for v in verts)
    for i, f in enumerate(faces):
        if uvs is not None: a.uv[len(a.f)] = uvs[i]
        if nrm is not None: a.n[len(a.f)] = [G(x) for x in nrm[i]]
        a.f.append([o + k for k in f])
        c_ = cols[i] if cols else col
        h_ = HUE.get(m)
        if h_ is not None: c_ = (c_[0] * h_[0], c_[1] * h_[1], c_[2] * h_[2])
        a.c.append(c_)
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

ATLAS = {"signh": (4, 16), "signv": (16, 4), "plate": (8, 21), "poster": (8, 5), "hero": (2, 25)}
def decal(kind, c, w, h, r, idx=None, col=(1, 1, 1)):
    """그림 판(아틀라스) 한 칸을 붙인 얇은 네모. r 의 로컬 +z 가 바깥. 재질 이름 = atlas_<kind>."""
    cols, rows = ATLAS[kind]
    i = R.randrange(cols * rows) if idx is None else idx % (cols * rows)
    cx, cy = i % cols, i // cols
    u0, u1 = cx / cols, (cx + 1) / cols; vt, vb = 1 - cy / rows, 1 - (cy + 1) / rows
    c = Vector(c)
    vs = [c + r @ Vector((x, y, 0)) for (x, y) in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
    prim("atlas_" + kind, vs, [(0, 1, 2, 3)], col, uvs=[[(u0, vb), (u1, vb), (u1, vt), (u0, vt)]])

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
    if PROF is not None: _prof(m, fs)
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
            core="mortar", gap=0.022, tintfn=None, courses=None, stagger=None):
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
        h = courses[row % len(courses)] if courses else R.uniform(hmin, hmax)   # courses: 줄 높이를 이웃 토막과 맞춤
        u = u0 - (stagger[row % len(stagger)] if stagger else R.uniform(0, lmax * 0.6)) if row % 2 else u0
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
               fascia=True, rafters=True, gutter=True, ridge=True, deck_m="wood_dark", wave_seg=6):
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
            ns = max(8, int((v1 - v0) / period * wave_seg)) if wave_seg else 1   # wave_seg=0: 물결 없이 줄 단만(먼 집)
            for j in range(nrow):
                s0 = j * rowlen; s1 = min(s0 + rowlen + 0.03, slope_len - 0.02)
                if s1 - s0 < 0.05:
                    continue
                def wave(v):
                    if not wave_seg: return 0.0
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
            ns = max(8, int((v1 - v0) / 0.13 * (wave_seg or 2)))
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
def window(face_c, yaw, w, h, kind="wood", lattice=False, depth_m="interior", depth=0.4):
    """벽면 중심 face_c(바닥 아래 끝 중앙 아님: 창 중심), yaw: 바깥이 로컬 +z 쪽."""
    r = rot(yaw)
    C = Vector(face_c)
    def P(x, y, z):
        return C + r @ Vector((x, y, z))
    fm = "wood_dark" if kind == "wood" else "metal_light"
    t = 0.06 if kind == "wood" else 0.04
    box(depth_m, P(0, 0, -0.05 - depth / 2), (w, h, depth), r)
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
        if cards:   # 잎 판이 있으면 덩어리는 안쪽 그늘(작고 어둡게)만
            dk = (lambda c, f=colfn: tuple(v * 0.38 for v in f(c))) if colfn else (lambda c: (0.3, 0.33, 0.25))
            blob(leaf, p, tuple(v * 0.72 for v in rr3), sub=sub, rough=0.3, seed=seed + i * 3.1, colfn=dk)
        else:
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
    vs, fs, cols, uvs, nrm = [], [], [], [], []
    HEX = ((-1, 0), (-0.45, 0.85), (0.45, 0.85), (1, 0), (0.45, -0.85), (-0.45, -0.85))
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
        for (u, v) in HEX:
            vs.append(p + t * (u * L / 2) + b * (v * W / 2) + nn * (0.012 * (1 - abs(u))))
        fs.append((o, o + 1, o + 2, o + 3, o + 4, o + 5))
        uvs.append([((u + 1) / 2, (v + 1) / 2) for (u, v) in HEX])
        sn = (d * 0.75 + nn * 0.25).normalized()      # 덩어리 바깥쪽으로 눕힌 법선 → 잎 무리가 부드럽게 받는 빛
        nrm.append([sn] * 6)
        cc = colfn(p)
        sh = 0.75 + 0.35 * max(0.0, d.y * 0.5 + 0.5)    # 위쪽 잎이 밝게
        cols.append((cc[0] * sh, cc[1] * sh, cc[2] * sh))
    prim(m, vs, fs, cols=cols, uvs=uvs, nrm=nrm)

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


# ------------------------------------------------------------------ 출력
BEVEL = {"stone": 0.035, "stone_cut": 0.02, "concrete": 0.01, "wood": 0.004, "wood_dark": 0.008, "metal_light": 0.006,
         "plaster": 0.01, "plaster_grey": 0.01, "mortar": 0.0}
def _split(name, a, tile):
    """한 재질 묶음을 tile m 칸으로 나눔(멀리 있는 칸은 Godot이 화면 밖이면 안 그림)."""
    groups = {}
    for fi, f in enumerate(a.f):
        x = sum(a.v[k][0] for k in f) / len(f); zb = sum(a.v[k][1] for k in f) / len(f)   # 블렌더 (x, -z)
        groups.setdefault((int(math.floor(x / tile)), int(math.floor(-zb / tile))), []).append(fi)
    out = []
    for (tx, tz), fl in groups.items():
        b = Acc(); remap = {}
        for fi in fl:
            nf = []
            for k in a.f[fi]:
                if k not in remap: remap[k] = len(b.v); b.v.append(a.v[k])
                nf.append(remap[k])
            if fi in a.uv: b.uv[len(b.f)] = a.uv[fi]
            if fi in a.n: b.n[len(b.f)] = a.n[fi]
            b.f.append(nf); b.c.append(a.c[fi]); b.sm.append(a.sm[fi])
        out.append(("%s@%d_%d" % (name, tx, tz), b))
    return out


def _box_uv(a):
    out = []
    V = a.v
    for f in a.f:
        p0, p1, p2 = V[f[0]], V[f[1]], V[f[-1]]
        ax, ay, az = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        bx, by, bz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx, ny, nz = abs(ay * bz - az * by), abs(az * bx - ax * bz), abs(ax * by - ay * bx)   # 블렌더 (x, -z, 위)
        if nz >= nx and nz >= ny: out.append([(V[k][0], V[k][1]) for k in f])      # 바닥·지붕
        elif nx >= ny: out.append([(V[k][1], V[k][2]) for k in f])                 # 동서 벽: 가로 = 남북, 세로 = 위
        else: out.append([(V[k][0], V[k][2]) for k in f])                          # 남북 벽
    return out


def export(OUT, bevel=True, tile=0.0):
    if PROF is not None:
        for (m, fn), t in PROF.most_common(40): print("PROF %-16s %-22s %8d" % (m, fn, t))
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    items = []
    for name, a in ACC.items():
        items += _split(name, a, tile) if tile > 0 else [(name, a)]
    for oname, a in items:
        name = oname.split("@")[0]
        me = bpy.data.meshes.new(oname)
        me.from_pydata(a.v, [], a.f)
        me.update()
        attr = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
        flat = []
        for f, c in zip(a.f, a.c):
            flat.extend((c[0], c[1], c[2], 1.0) * len(f))
        attr.data.foreach_set("color", flat)
        me.polygons.foreach_set("use_smooth", a.sm)
        me.color_attributes.active_color = attr
        # UV: 면마다 가장 가까운 축 평면에 상자 투영(1 = 1 m). Godot이 세 방향 투영(맵마다 3번 읽기) 대신 한 번만 읽게.
        # 첫 층 = 무늬(잎 판은 제 UV), 둘째 층 = 같은 상자 투영(얼룩·비바람 층용).
        box_uv = _box_uv(a)
        ul = me.uv_layers.new(name="UVMap")
        buf = []
        for fi, f in enumerate(a.f):
            buf.extend(c for uv in (a.uv[fi] if fi in a.uv else box_uv[fi]) for c in uv)
        ul.data.foreach_set("uv", buf)
        u2 = me.uv_layers.new(name="UV2")
        u2.data.foreach_set("uv", [c for fi in range(len(a.f)) for uv in box_uv[fi] for c in uv])
        if a.n:
            cn = []
            for fi, f in enumerate(a.f):
                cn.extend(a.n.get(fi, [(0, 0, 1)] * len(f)))
            me.polygons.foreach_set("use_smooth", [True] * len(a.f))
            me.normals_split_custom_set(cn)
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(oname, me)
        bpy.context.scene.collection.objects.link(ob)
        w = BEVEL.get(name, 0.0) if bevel else 0.0
        if w > 0:
            md = ob.modifiers.new("bv", 'BEVEL')
            md.width = w
            md.segments = 1
            md.limit_method = 'ANGLE'
            md.angle_limit = math.radians(40)
            md.harden_normals = False
        print("obj", oname, len(a.v), len(a.f))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_vertex_color='ACTIVE',
                              export_all_vertex_colors=False, export_normals=True, export_texcoords=True, export_materials='EXPORT')
    print("WROTE", OUT)
