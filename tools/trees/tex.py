"""나무 텍스처(결정적, 파이썬만): 잎 가지 카드 아틀라스(2×2 칸, RGBA)·나무껍질(이음매 없는 반복 + 법선).

잎 카드 한 칸 = 잔가지 하나에 잎 여러 장(아래 가운데가 가지에 붙는 점). 나무껍질은 FFT 잡음이라 저절로 이어짐.
"""
import io, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = 512            # 잎 칸 한 변(아틀라스는 2×2 = 1024)
SS = 2                # 그릴 때 2배로 그리고 줄임(가장자리 부드럽게)


def hx(c):
    c = c.lstrip("#"); return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float)


def jit(rng, base, dv=0.12, dh=0.06):
    """색 하나를 밝기·초록/노랑 쪽으로 조금 흔듦."""
    c = hx(base) if isinstance(base, str) else np.asarray(base, float)
    c = c * rng.uniform(1 - dv, 1 + dv)
    c[0] *= rng.uniform(1 - dh, 1 + dh); c[2] *= rng.uniform(1 - dh * 1.5, 1 + dh)
    return tuple(int(v) for v in np.clip(c, 0, 255))


# ------------------------------------------------------------------ 잡음
def fnoise(n, power=1.6, aniso=(1.0, 1.0), seed=0, m=None):
    """주기 잡음(이음매 없음): 1/f^power 스펙트럼, aniso = (가로, 세로) 주파수 늘림 → 결 방향."""
    m = m or n
    rng = np.random.default_rng(seed)
    fy = np.fft.fftfreq(n)[:, None] * n; fx = np.fft.fftfreq(m)[None, :] * m
    f = np.sqrt((fx * aniso[0]) ** 2 + (fy * aniso[1]) ** 2); f[0, 0] = 1
    spec = (rng.normal(size=(n, m)) + 1j * rng.normal(size=(n, m))) / f ** power
    spec[0, 0] = 0
    a = np.real(np.fft.ifft2(spec))
    a -= a.min(); a /= max(a.max(), 1e-9)
    return a


# ------------------------------------------------------------------ 잎 모양
def leaf_poly(L, W, prof="ovate", serr=0.0, teeth=12, n=24):
    """잎 윤곽(밑동 (0,0) → 끝 (0,-L), 위가 -y). 왼쪽 반·오른쪽 반 따로 돌려줌."""
    t = np.linspace(0, 1, n)
    if prof == "ovate":   w = np.sin(np.pi * t ** 0.72) * (1 - 0.2 * t)
    elif prof == "obovate": w = np.sin(np.pi * t ** 1.35)
    elif prof == "lance": w = np.sin(np.pi * t ** 0.55) * (1 - t) ** 0.25
    elif prof == "narrow": w = np.sin(np.pi * t ** 0.5) * (1 - t) ** 0.45
    else:                 w = np.sin(np.pi * t)
    w = w * (1 - 0.35 * np.clip((t - 0.8) / 0.2, 0, 1) ** 2)        # 뾰족한 끝
    if serr:
        w = w * (1 - serr * ((t * teeth) % 1.0) * (t > 0.15))
    w = np.maximum(w, 0) * W / 2
    y = -t * L
    left = list(zip(-w, y)); right = list(zip(w[::-1], y[::-1]))
    return left, right


def _xf(pts, x, y, ang):
    c, s = math.cos(ang), math.sin(ang)
    return [(x + px * c - py * s, y + px * s + py * c) for px, py in pts]


def draw_leaf(dr, rng, x, y, ang, L, W, col, prof="ovate", serr=0.0, teeth=12, vein=True, two_tone=0.12, gloss=0.0):
    """잎 한 장: 반쪽마다 밝기를 달리(접힌 느낌), 가운데 잎맥, 가장자리 어둡게."""
    left, right = leaf_poly(L, W, prof, serr, teeth)
    mid = [(0, 0), (0, -L)]
    c = np.array(col, float)
    dark = tuple(int(v) for v in np.clip(c * (1 - two_tone), 0, 255))
    lite = tuple(int(v) for v in np.clip(c * (1 + two_tone * 0.6) + gloss * 40, 0, 255))
    lp = _xf(left + mid[::-1], x, y, ang); rp = _xf(right + mid, x, y, ang)
    dr.polygon(lp, fill=dark + (255,)); dr.polygon(rp, fill=lite + (255,))
    edge = tuple(int(v) for v in c * 0.7) + (255,)
    dr.line(_xf(left + right, x, y, ang), fill=edge, width=max(1, int(L * 0.012)))
    if vein:
        vc = tuple(int(v) for v in np.clip(c * 1.25 + 18, 0, 255)) + (255,)
        dr.line(_xf([(0, 0), (0, -L * 0.92)], x, y, ang), fill=vc, width=max(1, int(L * 0.02)))


def bezier(p0, p1, p2, n=16):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * np.array(p0) + 2 * (1 - t) * t * np.array(p1) + t ** 2 * np.array(p2)


def stem(dr, pts, w0, w1, col):
    n = len(pts)
    for i in range(n - 1):
        w = int(round(w0 + (w1 - w0) * i / (n - 1)))
        dr.line([tuple(pts[i]), tuple(pts[i + 1])], fill=col + (255,), width=max(1, w))


# ------------------------------------------------------------------ 잎 칸 그리기(종류별)
def cell_broad(dr, rng, S, sp):
    """어긋나기 잎 잔가지(활엽수 대부분)."""
    lv = sp["leaf"]
    top = (S * rng.uniform(0.38, 0.62), S * 0.08)
    ctrl = (S * rng.uniform(0.3, 0.7), S * 0.5)
    main = bezier((S * 0.5, S * 0.99), ctrl, top, 20)
    branches = [main]
    ns = lv.get("side", 4)
    for k in range(ns):              # 곁가지(칸을 채우게 양옆으로 넓게)
        i = int((0.15 + 0.55 * k / max(1, ns - 1) + rng.uniform(-0.05, 0.05)) * len(main)); p = main[i]
        side = 1 if k % 2 == 0 else -1
        e = (S * 0.5 + side * S * rng.uniform(0.3, 0.42), p[1] - S * rng.uniform(0.18, 0.36))
        branches.append(bezier(p, ((p[0] + e[0]) / 2, p[1] - S * 0.05), e, 12))
    scol = jit(rng, lv.get("stem", "#5a4a30"), 0.1)
    for b in branches: stem(dr, b, S * 0.016, S * 0.006, scol)
    leaves = []
    for bi, b in enumerate(branches):
        n = lv.get("n", 9) if bi == 0 else max(3, lv.get("n", 9) // 2)
        for k in range(n):
            t = 0.18 + 0.82 * k / max(1, n - 1)
            i = min(len(b) - 2, int(t * (len(b) - 1)))
            p = b[i]; d = b[i + 1] - b[i]
            a0 = math.atan2(d[1], d[0]) + math.pi / 2           # 가지 방향(위 = -y 이므로 +90°)
            side = 1 if k % 2 == 0 else -1
            ang = a0 + side * math.radians(rng.uniform(*lv.get("spread", (35, 65)))) * (0.4 if k == n - 1 else 1)
            sz = 1.2 * lv["size"] * S * (0.7 + 0.45 * math.sin(math.pi * min(1, t * 1.1))) * rng.uniform(0.85, 1.1) * (1 if bi == 0 else 0.8)
            leaves.append((rng.uniform(), p, ang, sz))
    leaves.sort(key=lambda e: e[0])
    for _, p, ang, sz in leaves:
        col = jit(rng, lv["col"], lv.get("dv", 0.14))
        if rng.uniform() < lv.get("young", 0.0): col = jit(rng, lv.get("young_col", "#8fa04a"), 0.1)
        pet = sz * lv.get("petiole", 0.08)
        px, py = p[0] + math.sin(ang) * pet, p[1] - math.cos(ang) * pet
        if lv.get("palm"):
            for j in range(lv["palm"]):
                a = ang + math.radians(-95 + 190 * j / (lv["palm"] - 1))
                draw_leaf(dr, rng, px, py, a, sz * (1 - 0.35 * abs(j - lv["palm"] // 2) / (lv["palm"] // 2)), sz * 0.28, col,
                          "lance", serr=0.25, teeth=8, vein=False, two_tone=0.08)
        else:
            draw_leaf(dr, rng, px, py, ang, sz, sz * lv["aspect"], col, lv.get("prof", "ovate"), lv.get("serr", 0.0),
                      teeth=lv.get("teeth", 12), gloss=lv.get("gloss", 0.0))


def cell_fan(dr, rng, S, sp):
    """은행잎: 짧은 가지(短枝) 끝마다 부채꼴 잎 3~5장."""
    lv = sp["leaf"]
    main = bezier((S * 0.5, S * 0.99), (S * rng.uniform(0.35, 0.65), S * 0.5), (S * rng.uniform(0.4, 0.6), S * 0.1), 20)
    stem(dr, main, S * 0.016, S * 0.008, jit(rng, "#6a5a44"))
    spots = []
    for k in range(7):
        spots.append(main[int((0.15 + 0.8 * k / 6) * (len(main) - 1))])
    for k in range(3):
        p0 = main[int((0.2 + 0.25 * k) * (len(main) - 1))]; side = 1 if k % 2 == 0 else -1
        b = bezier(tuple(p0), (p0[0] + side * S * 0.15, p0[1] - S * 0.12), (S * 0.5 + side * S * rng.uniform(0.3, 0.4), p0[1] - S * 0.3), 8)
        stem(dr, b, S * 0.01, S * 0.006, jit(rng, "#6a5a44"))
        spots += [b[4], b[7]]
    for p in spots:
        for j in range(int(rng.integers(3, 6))):
            ang = math.radians(rng.uniform(-100, 100))
            sz = lv["size"] * S * rng.uniform(0.8, 1.1)
            col = jit(rng, lv["col"], 0.12)
            pet = sz * 0.45
            ex, ey = p[0] + math.sin(ang) * pet, p[1] - math.cos(ang) * pet
            dr.line([tuple(p), (ex, ey)], fill=jit(rng, "#7a8a40") + (255,), width=max(1, int(S * 0.004)))
            arc = [(ex, ey)]
            for a in np.linspace(-0.62, 0.62, 14):
                r = sz * (0.62 if abs(a) > 0.08 else 0.5)        # 가운데 갈라짐
                arc.append((ex + math.sin(ang + a) * r, ey - math.cos(ang + a) * r))
            dr.polygon(arc, fill=col + (255,))
            dr.line(arc + [arc[0]], fill=tuple(int(v * 0.75) for v in col) + (255,), width=1)


def cell_needle(dr, rng, S, sp, kind):
    """침엽: sugi = 송곳 잎이 빙 둘러난 가지 다발, hinoki = 납작한 비늘잎 깃꼴, matsu = 바늘잎 붓 다발."""
    lv = sp["leaf"]
    if kind == "matsu":
        for k in range(int(rng.integers(3, 5))):
            bx = S * rng.uniform(0.3, 0.7); by = S * rng.uniform(0.35, 0.6)
            b = bezier((S * 0.5, S * 0.99), ((S * 0.5 + bx) / 2, S * 0.8), (bx, by), 10)
            stem(dr, b, S * 0.018, S * 0.012, jit(rng, "#5a4a3a"))
            for j in range(140):
                t = rng.uniform(0.55, 1.0)
                i = min(len(b) - 1, int(t * (len(b) - 1))); p = b[i]
                ang = math.radians(rng.normal(0, 38)) + (math.atan2(b[-1][1] - b[0][1], b[-1][0] - b[0][0]) + math.pi / 2) * 0.6
                ln = S * rng.uniform(0.14, 0.24)
                e = (p[0] + math.sin(ang) * ln, p[1] - math.cos(ang) * ln)
                dr.line([tuple(p), e], fill=jit(rng, lv["col"], 0.18) + (255,), width=max(1, int(S * 0.006)))
        return
    main = bezier((S * 0.5, S * 0.99), (S * rng.uniform(0.4, 0.6), S * 0.5), (S * rng.uniform(0.42, 0.58), S * 0.04), 24)
    def frond(b, w0, depth):
        stem(dr, b, w0, w0 * 0.5, jit(rng, lv.get("stem", "#4c5a2a"), 0.1))
        n = len(b)
        for i in range(1, n):
            p = b[i]; d = b[i] - b[i - 1]
            a0 = math.atan2(d[1], d[0]) + math.pi / 2
            t = i / (n - 1)
            if kind == "sugi":                    # 송곳 잎: 짧은 갈고리 획
                for side in (-1, 1):
                    ang = a0 + side * math.radians(rng.uniform(30, 55))
                    ln = S * 0.075 * (1.1 - 0.5 * t) * (0.7 if depth else 1)
                    e = (p[0] + math.sin(ang) * ln, p[1] - math.cos(ang) * ln)
                    dr.line([tuple(p), e], fill=jit(rng, lv["col"], 0.15) + (255,), width=max(2, int(S * 0.014 * (1 - 0.4 * t))))
            else:                                 # 비늘잎: 마디마다 통통한 줄기
                dr.line([tuple(b[i - 1]), tuple(p)], fill=jit(rng, lv["col"], 0.1) + (255,), width=max(2, int(S * 0.03 * (1 - 0.6 * t) * (0.6 if depth else 1))))
            if depth == 0 and i % 2 == 1 and t < 0.92:
                side = 1 if (i // 2) % 2 else -1
                ang = a0 + side * math.radians(rng.uniform(40, 62))
                ln = S * (0.44 if kind == "hinoki" else 0.4) * (1 - 0.6 * t)
                e = (p[0] + math.sin(ang) * ln, p[1] - math.cos(ang) * ln)
                m = ((p[0] + e[0]) / 2 + rng.normal(0, S * 0.01), (p[1] + e[1]) / 2 - S * 0.02)
                frond(bezier(tuple(p), m, e, 8), w0 * 0.6, 1)
    frond(main, S * 0.02, 0)


def cell_weep(dr, rng, S, sp):
    """버들 실가지: 아래 가운데(붙는 점)에서 뻗은 가는 줄 + 짧은 잎. 카드가 세로로 약 4배 늘어나므로
    잎은 짧고 통통하게 그림(늘어나면 버들잎 비율). 기하에서 카드를 거꾸로 매달아 늘어지게."""
    lv = sp["leaf"]
    for k in range(int(rng.integers(6, 9))):
        x1 = S * rng.uniform(0.1, 0.9)
        b = bezier((S * 0.5 + rng.normal(0, S * 0.05), S * 0.99), (S * 0.5 + (x1 - S * 0.5) * 0.4, S * 0.55), (x1, S * rng.uniform(0.0, 0.25)), 48)
        stem(dr, b, S * 0.005, S * 0.003, jit(rng, "#6a7a3a"))
        for i in range(3, len(b)):
            p = b[i]; d = b[i] - b[i - 1]
            a0 = math.atan2(d[1], d[0]) + math.pi / 2
            side = 1 if i % 2 else -1
            if rng.uniform() < 0.15: continue
            ang = a0 + side * math.radians(rng.uniform(25, 50))
            sz = lv["size"] * S * rng.uniform(0.8, 1.2) * (1 - 0.4 * i / len(b))
            draw_leaf(dr, rng, p[0], p[1], ang, sz, sz * lv["aspect"], jit(rng, lv["col"], 0.12), "lance", vein=False, two_tone=0.12)


def cell_bamboo(dr, rng, S, sp):
    lv = sp["leaf"]
    main = bezier((S * 0.5, S * 0.99), (S * rng.uniform(0.35, 0.65), S * 0.55), (S * rng.uniform(0.3, 0.7), S * 0.2), 16)
    stem(dr, main, S * 0.012, S * 0.006, jit(rng, "#7a8040"))
    for k in range(5):
        i = int((0.3 + 0.7 * k / 4) * (len(main) - 1)); p = main[i]
        base = math.radians(rng.uniform(-70, 70))
        for j in range(int(rng.integers(3, 6))):
            ang = base + math.radians(rng.uniform(-50, 50)) + (math.pi * 0.5 if j % 2 else -math.pi * 0.5) * 0.4
            sz = lv["size"] * S * rng.uniform(0.75, 1.1)
            draw_leaf(dr, rng, p[0], p[1], ang, sz, sz * lv["aspect"], jit(rng, lv["col"], 0.14), "lance", vein=True, two_tone=0.14)


def leaf_atlas(sp, seed):
    """2×2 칸 아틀라스(RGBA 1024). 투명한 곳 색은 둘레 잎 색으로 채움(밉맵 가장자리 검게 안 됨)."""
    rng = np.random.default_rng(seed)
    S = CELL * SS
    full = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0))
    for c in range(4):
        im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); dr = ImageDraw.Draw(im)
        t = sp["leaf"]["type"]
        if t == "fan": cell_fan(dr, rng, S, sp)
        elif t in ("sugi", "hinoki", "matsu"): cell_needle(dr, rng, S, sp, t)
        elif t == "weep": cell_weep(dr, rng, S, sp)
        elif t == "bamboo": cell_bamboo(dr, rng, S, sp)
        else: cell_broad(dr, rng, S, sp)
        full.paste(im, ((c % 2) * S, (c // 2) * S))
    full = full.resize((CELL * 2, CELL * 2), Image.LANCZOS)
    a = np.asarray(full).astype(np.float32)
    rgb, al = a[..., :3], a[..., 3:] / 255.0
    # 잎 결: 작은 잡음으로 밝기 얼룩
    nz = fnoise(CELL * 2, 1.2, seed=seed + 7)[..., None]
    rgb = rgb * (0.88 + 0.24 * nz)
    # 투명한 곳 색 채우기(점점 넓게 흐림)
    acc = rgb * al; w = al.copy()
    out = rgb.copy()
    filled = al[..., 0] > 0.5
    for r in (2, 4, 8, 16, 32, 64):
        A = Image.fromarray(np.clip(acc / 1.0, 0, 255).astype(np.uint8))
        bl = np.asarray(Image.fromarray(np.clip(acc, 0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r))).astype(np.float32)
        bw = np.asarray(Image.fromarray((w[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r))).astype(np.float32)[..., None] / 255.0
        m = (~filled) & (bw[..., 0] > 0.01)
        out[m] = (bl[m] / bw[m])
        filled = filled | m
    out[~filled] = rgb[al[..., 0] > 0.5].mean(0) if (al > 0.5).any() else 80
    img = np.concatenate([np.clip(out, 0, 255), al * 255], -1).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


# ------------------------------------------------------------------ 나무껍질
def bark(kind, seed, n=512):
    """(albedo RGB, 법선 RGB) 이음매 없는 반복. 가로 = 둘레, 세로 = 줄기 방향."""
    b = BARK[kind]
    h = np.zeros((n, n))
    rng = np.random.default_rng(seed)
    if b["style"] == "fissure":              # 세로 갈라짐(녹나무·은행·삼나무)
        f = fnoise(n, 1.5, aniso=(1.0, b.get("stretch", 6.0)), seed=seed)
        cr = np.abs(f - 0.5) * 2
        h = 1 - np.clip((b.get("crack", 0.22) - cr) / b.get("crack", 0.22), 0, 1) ** 0.6
        h = h * 0.8 + 0.2 * fnoise(n, 1.8, seed=seed + 1)
    elif b["style"] == "plates":             # 거북등 판(소나무)
        f = fnoise(n, 1.4, aniso=(1.0, 2.2), seed=seed)
        g = fnoise(n, 1.4, aniso=(2.2, 1.0), seed=seed + 3)
        cr = np.minimum(np.abs(f - 0.5), np.abs(g - 0.5)) * 2
        h = np.clip(cr / 0.25, 0, 1) ** 0.5 * (0.7 + 0.3 * fnoise(n, 2.0, seed=seed + 4))
    elif b["style"] == "lenticel":           # 벚나무: 매끈 + 가로 숨구멍 줄
        h = 0.6 + 0.25 * fnoise(n, 2.0, seed=seed)
        lt = fnoise(n, 1.0, aniso=(8.0, 1.0), seed=seed + 2)
        h -= np.clip((lt - 0.72) / 0.1, 0, 1) * 0.45
        h += 0.15 * (fnoise(n, 1.6, aniso=(4.0, 1.0), seed=seed + 5) - 0.5)
    elif b["style"] == "flake":              # 느티나무: 매끈 회색 + 비늘처럼 벗겨진 얼룩
        h = 0.55 + 0.2 * fnoise(n, 2.2, seed=seed)
    elif b["style"] == "smooth":
        h = 0.5 + 0.3 * fnoise(n, 1.9, aniso=(1.0, 2.0), seed=seed)
    elif b["style"] == "culm":               # 대나무 줄기: 마디 고리
        v = np.linspace(0, 1, n, endpoint=False)[:, None]
        ring = np.exp(-((v - 0.03) / 0.012) ** 2) + np.exp(-((v - 0.03 + 1) / 0.012) ** 2)
        h = 0.5 + 0.05 * fnoise(n, 2.0, aniso=(1, 8), seed=seed) + 0.35 * ring
    h = (h - h.min()) / max(h.max() - h.min(), 1e-6)
    c0, c1 = hx(b["dark"]), hx(b["lite"])
    col = c0[None, None] + (c1 - c0)[None, None] * h[..., None]
    tint = fnoise(n, 2.4, seed=seed + 9)[..., None]
    col *= (0.85 + 0.3 * tint)
    if b["style"] == "flake":
        p = fnoise(n, 2.0, aniso=(1.0, 1.6), seed=seed + 11)
        m = np.clip((p - 0.58) / 0.06, 0, 1)[..., None]
        col = col * (1 - m) + hx(b["patch"])[None, None] * (0.85 + 0.3 * tint) * m
        h = h + m[..., 0] * 0.15
    if b["style"] == "culm":
        v = np.linspace(0, 1, n, endpoint=False)[:, None, None]
        powder = np.clip(1 - (v - 0.05) / 0.08, 0, 1) * (v > 0.04)
        col = col * (1 - 0.35 * powder) + 200 * 0.35 * powder
    if b.get("lichen"):                       # 희끄무레한 지의류 얼룩
        p = fnoise(n, 2.2, seed=seed + 13)
        m = np.clip((p - 0.68) / 0.08, 0, 1)[..., None] * b["lichen"]
        col = col * (1 - m) + hx("#9a9c88")[None, None] * m
    alb = np.clip(col, 0, 255).astype(np.uint8)
    # 법선(높이 → 기울기, 주기 경계로)
    s = b.get("depth", 4.0)
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    nn = np.stack([-dx, dy, np.ones_like(h)], -1)
    nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    nrm = ((nn * 0.5 + 0.5) * 255).astype(np.uint8)
    return Image.fromarray(alb, "RGB"), Image.fromarray(nrm, "RGB")


BARK = {
    "kusu":   dict(style="fissure", dark="#3b3128", lite="#7d6d5a", stretch=5.0, crack=0.2, depth=5.0, lichen=0.15),
    "ichou":  dict(style="fissure", dark="#3e372e", lite="#857a68", stretch=3.0, crack=0.28, depth=6.0),
    "sugi":   dict(style="fissure", dark="#4a2c20", lite="#8c5c44", stretch=14.0, crack=0.3, depth=4.0),
    "hinoki": dict(style="fissure", dark="#57301f", lite="#9a5e44", stretch=12.0, crack=0.18, depth=3.0),
    "matsu":  dict(style="plates", dark="#2a2420", lite="#6a5c50", depth=7.0),
    "sakura": dict(style="lenticel", dark="#2e2220", lite="#6a5048", depth=3.0),
    "keyaki": dict(style="flake", dark="#6a665e", lite="#a49e92", patch="#8a6a4e", depth=2.5),
    "broad":  dict(style="smooth", dark="#4a463e", lite="#8a8476", depth=2.5, lichen=0.5),
    "kaki":   dict(style="plates", dark="#2e2a26", lite="#5e544a", depth=4.0),
    "ume":    dict(style="fissure", dark="#2a2420", lite="#5c4c40", stretch=2.5, crack=0.3, depth=5.0, lichen=0.6),
    "momiji": dict(style="smooth", dark="#4e5046", lite="#8c8a7a", depth=1.8),
    "bamboo": dict(style="culm", dark="#4e5e2a", lite="#88984e", depth=2.0),
}


def png_bytes(img):
    b = io.BytesIO(); img.save(b, "PNG", optimize=True); return b.getvalue()
