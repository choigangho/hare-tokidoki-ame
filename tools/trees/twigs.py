"""숲에 쓰는 잔가지 그림. 잎 한 장을 결까지 그려 두고 저마다 기울여 겹쳐, 가까이서도 진짜 잎처럼 보이게 한다.

    python3 tools/trees/twigs.py [출력 폴더(기본 game/generated/forest)]

<이름>_Color.png 색과 투명도, <이름>_Normal.png 면 방향(rg)과 빛이 비치는 정도(b).
twig_shii 구실잣밤, twig_momiji 단풍, twig_sugi 삼나무, twig_matsu 소나무, twig_fern 고사리, twig_take 메다케는 2×2 칸, litter 낙엽은 4×4 칸이다.
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tex import fnoise, hx, bezier

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
T = 192          # 잎 본 한 변


def template(kind, rng, col, vein_col, spot=0.0, brown=0.0):
    """잎 한 장의 색, 투명도, 면 방향. 밑동이 (0,-1) 끝이 (0,1)인 -1~1 평면."""
    y, x = np.mgrid[1:-1:T * 1j, -1:1:T * 1j]
    t = (y + 1) / 2
    if kind == "palm":
        # 단풍: 일곱 갈래 손바닥
        cx, cy = 0.0, -.55
        ang = np.arctan2(x - cx, y - cy); r = np.hypot(x - cx, y - cy)
        inside = np.zeros_like(x) - 1; ridge = np.ones_like(x)
        for k, a in enumerate(np.radians([-128, -84, -42, 0, 42, 84, 128])):
            L = [.55, .95, 1.3, 1.5, 1.3, .95, .55][k]
            d = ang - a
            u = r * np.cos(d) / L; v = r * np.sin(d)
            w = L * .155 * np.sin(np.pi * np.clip(u, 0, 1) ** .62) * (1 - .25 * np.clip(u, 0, 1)) * (1 - .18 * ((u * 13) % 1))
            here = np.where((u > 0) & (u < 1), (w - np.abs(v)) / .02, -1)
            better = here > inside
            ridge = np.where(better, np.abs(v) / np.maximum(w, 1e-3), ridge)
            inside = np.maximum(inside, here)
        alpha = np.clip(inside, 0, 1); across = ridge; side = np.sign(x)
        vein = np.exp(-(ridge / .10) ** 2)
        nx = side * .15 * ridge; ny = np.zeros_like(x)
    else:
        prof = {"shii": lambda t: np.sin(np.pi * t ** .80) * (1 - .15 * t), "round": lambda t: np.sin(np.pi * t ** .75),
                "lance": lambda t: np.sin(np.pi * t ** .62) * (1 - t) ** .2}[kind]
        aspect = {"shii": .36, "round": .56, "lance": .24}[kind]
        bend = .07 * np.sin(t * 2.4 + rng.uniform(0, 6)) * rng.choice([-1, 1])
        xx = x - bend
        w = np.maximum(prof(np.clip(t, 1e-4, 1)), 0) * aspect
        w = w * (1 + .012 * np.sin(t * 60 + rng.uniform(0, 6)) + .03 * np.sin(t * 17))
        # 뾰족한 끝을 조금 늘인다
        alpha = np.clip((w - np.abs(xx)) / .018, 0, 1)
        across = np.clip(np.abs(xx) / np.maximum(w, 1e-3), 0, 1); side = np.sign(xx)
        mid = np.exp(-(xx / .013) ** 2)
        n = 8 if kind != "lance" else 12
        q = t * n - across * .9 + .06 * np.sin(across * 9)
        lat = np.exp(-(((q + .5) % 1 - .5) / .055) ** 2) * (1 - across ** 3)
        vein = np.clip(mid + .42 * lat, 0, 1)
        nx = side * (.30 - .20 * across) + side * .0
        ny = .10 * np.sin(t * 7 + rng.uniform(0, 6))
        nx = nx + .10 * np.gradient(lat, axis=1) * T / 30
    s = int(rng.integers(1e6))
    big = fnoise(T, 1.9, seed=s); fine = fnoise(T, 1.0, seed=s + 1)
    c = hx(col)[None, None] * (.80 + .30 * big + .16 * (fine - .5))[..., None]
    c = c * (1 - .16 * across ** 4)[..., None]
    c = c + (hx(vein_col)[None, None] - c) * (.42 * vein)[..., None]
    if brown:
        # 마르거나 벌레 먹은 가장자리
        m = np.clip((fnoise(T, 1.7, seed=s + 2) + .35 * across ** 2 - (1.12 - brown * .5)) / .06, 0, 1)[..., None]
        c = c * (1 - m) + hx("#5a4120")[None, None] * (.6 + .7 * fine[..., None]) * m
    if spot:
        m = np.clip((fnoise(T, 1.2, seed=s + 3) - (.86 - spot * .1)) / .03, 0, 1)[..., None]
        c = c * (1 - .55 * m)
    nx = nx + .5 * np.gradient(big, axis=1) * 8; ny = ny - .5 * np.gradient(big, axis=0) * 8
    nz = np.ones_like(nx); L = np.sqrt(nx * nx + ny * ny + 1)
    thin = np.clip(.95 - .45 * vein, 0, 1)
    return (np.clip(c, 0, 255).astype(np.float32), alpha.astype(np.float32),
            np.stack([nx / L, ny / L, nz / L], -1).astype(np.float32), thin.astype(np.float32))


class Sheet:
    def __init__(s, n):
        s.n = n
        s.c = np.zeros((n, n, 3), np.float32); s.a = np.zeros((n, n), np.float32)
        s.nm = np.zeros((n, n, 3), np.float32); s.nm[..., 2] = 1; s.th = np.zeros((n, n), np.float32)

    def leaf(s, tp, at, ang, size, tilt, roll, shade=1.0, tint=(1, 1, 1), box=None):
        """본을 기울여 붙인다. ang 화면 안 방향(0 위), tilt 끝이 앞뒤로 누운 각, roll 축 둘레로 돈 각."""
        ca, sa = math.cos(ang), math.sin(ang)
        # 잎의 세 축(화면: x 오른쪽, y 위, z 보는 쪽)
        yv = np.array([sa * math.cos(tilt), ca * math.cos(tilt), math.sin(tilt)])
        xv0 = np.array([ca, -sa, 0.0]); zv0 = np.cross(xv0, yv)
        xv = xv0 * math.cos(roll) + zv0 * math.sin(roll); zv = np.cross(xv, yv)
        if zv[2] < 0: xv, zv = -xv, -zv
        h = size / 2
        M = np.array([[xv[0], yv[0]], [xv[1], yv[1]]]) * h
        if abs(np.linalg.det(M)) < h * h * .06: return
        c0 = np.array([at[0], at[1]]) + np.array([yv[0], -yv[1]]) * h          # 그림 좌표(아래가 +)
        ext = np.abs(M).sum(1) + 1
        x0, x1 = int(max(0, c0[0] - ext[0])), int(min(s.n, c0[0] + ext[0] + 1))
        y0, y1 = int(max(0, c0[1] - ext[1])), int(min(s.n, c0[1] + ext[1] + 1))
        if box: x0, y0, x1, y1 = max(x0, box[0]), max(y0, box[1]), min(x1, box[2]), min(y1, box[3])
        if x1 <= x0 or y1 <= y0: return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        Mi = np.linalg.inv(M)
        dx, dy = xx - c0[0], -(yy - c0[1])
        u = Mi[0, 0] * dx + Mi[0, 1] * dy; v = Mi[1, 0] * dx + Mi[1, 1] * dy
        ok = (np.abs(u) < 1) & (np.abs(v) < 1)
        iu = ((u + 1) / 2 * (T - 1)).clip(0, T - 1).astype(int); iv = ((1 - v) / 2 * (T - 1)).clip(0, T - 1).astype(int)
        col, al, nm, th = tp
        a = al[iv, iu] * ok
        n = nm[iv, iu]
        nw = n[..., :1] * xv + n[..., 1:2] * yv + n[..., 2:] * zv
        sl = (slice(y0, y1), slice(x0, x1))
        A = a[..., None]
        s.c[sl] = s.c[sl] * (1 - A) + col[iv, iu] * shade * np.array(tint, np.float32) * A
        s.nm[sl] = s.nm[sl] * (1 - A) + nw * A
        s.th[sl] = s.th[sl] * (1 - a) + th[iv, iu] * a
        s.a[sl] = np.maximum(s.a[sl], a)

    def stick(s, pts, w0, w1, col):
        im = Image.new("L", (s.n, s.n)); dr = ImageDraw.Draw(im)
        n = len(pts)
        for i in range(n - 1):
            w = max(1, int(round(w0 + (w1 - w0) * i / (n - 1))))
            dr.line([tuple(pts[i]), tuple(pts[i + 1])], fill=255, width=w)
        a = np.asarray(im, np.float32) / 255
        s.c = s.c * (1 - a[..., None]) + hx(col)[None, None] * a[..., None]; s.th *= 1 - a; s.a = np.maximum(s.a, a)

    def save(s, path, size):
        a = s.a
        c = s.c / np.maximum(a, .02)[..., None] if False else s.c
        # 투명한 곳은 둘레 잎 색으로 채워 멀리서 가장자리가 검어지지 않게 한다.
        out = c.copy(); done = a > .6
        w = (a > .6).astype(np.float32)
        for r in (2, 5, 12, 30, 80):
            bw = np.asarray(Image.fromarray((w * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r)), np.float32) / 255
            bl = np.asarray(Image.fromarray(np.clip(c * w[..., None], 0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r)), np.float32)
            m = (~done) & (bw > .02); out[m] = bl[m] / bw[m][:, None]; done |= m
        out[~done] = c[a > .6].mean(0)
        col = Image.fromarray(np.dstack([np.clip(out, 0, 255), a * 255]).astype(np.uint8), "RGBA").resize((size, size), Image.BOX)
        nm = s.nm / np.maximum(np.linalg.norm(s.nm, axis=-1, keepdims=True), 1e-4)
        nn = Image.fromarray(np.dstack([nm[..., 0] * 127.5 + 127.5, nm[..., 1] * 127.5 + 127.5, s.th * 255]).astype(np.uint8)).resize((size, size), Image.BOX)
        col.save(path + "_Color.png"); nn.save(path + "_Normal.png")


def broad(seed, kind, cols, vein, n_main, n_side, sides, size, stem, young=(.0, "#b9b45a"), flat=.35, S=2048):
    """2×2 칸. 잔가지마다 어긋나는 잎을 뒤에서 앞으로 겹친다."""
    rng = np.random.default_rng(seed)
    tps = [template(kind, rng, cols[i % len(cols)], vein, spot=.5, brown=rng.uniform(0, .45)) for i in range(9)]
    ytp = [template(kind, rng, young[1], "#d8d490") for _ in range(2)]
    sh = Sheet(S); C = S // 2
    for cell in range(4):
        ox, oy = (cell % 2) * C, (cell // 2) * C
        box = (ox + 4, oy + 4, ox + C - 4, oy + C - 4)
        P = lambda u, v: (ox + u * C, oy + v * C)
        main = bezier(P(.5, .995), P(rng.uniform(.38, .62), .55), P(rng.uniform(.4, .6), .10), 40)
        arms = [(main, n_main, 1.)]
        for k in range(sides):
            i = int((.10 + .66 * k / max(1, sides - 1)) * 39); p = main[i]; sd = 1 if k % 2 else -1
            e = P(.5 + sd * rng.uniform(.24, .37), (p[1] - oy) / C - rng.uniform(.10, .26))
            arms.append((bezier(p, ((p[0] + e[0]) / 2, p[1] - .02 * C), e, 20), n_side, .9))
        for pts, _, z in arms: sh.stick(pts, C * .011 * z, C * .004, stem)
        todo = []
        for pts, n, z in arms:
            for k in range(n):
                t = .12 + .88 * k / max(1, n - 1); i = min(len(pts) - 2, int(t * (len(pts) - 1)))
                d = pts[i + 1] - pts[i]; a0 = math.atan2(d[0], -d[1])
                sd = 1 if k % 2 else -1
                ang = a0 + sd * math.radians(rng.uniform(25, 75)) * (.3 if k == n - 1 else 1)
                todo.append((rng.uniform(), pts[i], ang, size * C * rng.uniform(.72, 1.18) * z, t))
        todo.sort(key=lambda q: q[0])
        for depth, p, ang, sz, t in todo:
            yes = rng.uniform() < young[0] * (2 * t)
            tp = ytp[rng.integers(len(ytp))] if yes else tps[rng.integers(len(tps))]
            hue = rng.normal(0, .06)
            sh.leaf(tp, p, ang, sz, rng.normal(0, flat), rng.normal(0, flat * 1.3), shade=(.62 + .38 * depth) * rng.uniform(.9, 1.1),
                    tint=(1 + hue, 1, 1 - .5 * hue), box=box)
    return sh


def sugi(seed, S=2048):
    """삼나무: 짧은 송곳 잎이 빙 둘러난 가지가 여러 갈래로 처진다."""
    rng = np.random.default_rng(seed)
    sh = Sheet(S); C = S // 2
    greens = ["#34502a", "#2c4524", "#44602f", "#3a5a34"]
    im = Image.new("RGBA", (S, S)); dr = ImageDraw.Draw(im); nm = Image.new("RGB", (S, S), (128, 128, 90)); dn = ImageDraw.Draw(nm)
    for cell in range(4):
        ox, oy = (cell % 2) * C, (cell // 2) * C
        def spray(pts, thick, lng):
            n = len(pts)
            for i in range(1, n):
                p = pts[i]; d = pts[i] - pts[i - 1]; a0 = math.atan2(d[0], -d[1]); t = i / n
                for j in range(5):
                    off = rng.uniform(-1, 1)                      # -1 왼쪽, 1 오른쪽, 0 이쪽으로 선 잎
                    ang = a0 + off * math.radians(48)
                    ln = lng * (1.15 - .55 * t) * (1 - .35 * (1 - abs(off))) * rng.uniform(.8, 1.15)
                    q = (p[0] + d[0] * rng.uniform(), p[1] + d[1] * rng.uniform())
                    e = (q[0] + math.sin(ang) * ln, q[1] - math.cos(ang) * ln)
                    if not (ox + 6 < e[0] < ox + C - 6 and oy + 6 < e[1] < oy + C): continue
                    c = hx(greens[rng.integers(4)]) * rng.uniform(.65, 1.25) * (1.25 - .45 * abs(off))
                    if t > .85: c = c * np.array([1.15, 1.2, .9])
                    m = (q[0] + (e[0] - q[0]) * .55 , q[1] + (e[1] - q[1]) * .55)
                    f = tuple(int(v) for v in np.clip(c, 0, 255)) + (255,); g = tuple(int(v) for v in np.clip(c * 1.35, 0, 255)) + (255,)
                    dr.line([q, m], fill=f, width=thick); dr.line([m, e], fill=g, width=max(1, thick - 2))
                    nx = math.sin(a0 + math.pi / 2) * off * .75; ny = math.cos(a0 + math.pi / 2) * off * .75
                    dn.line([q, e], fill=(int(128 + 120 * nx), int(128 + 120 * ny), 110), width=thick)
        for turn in range(2):
            main = bezier((ox + C * .5, oy + C * .995), (ox + C * rng.uniform(.4, .6), oy + C * .5), (ox + C * rng.uniform(.42, .58), oy + C * .06), 60)
            for k in range(13):
                i = 6 + k * 4; p = main[min(i, 59)]; sd = 1 if (k + turn) % 2 else -1
                ln = C * .40 * (1 - .62 * k / 13) * rng.uniform(.8, 1.1)
                a = sd * math.radians(rng.uniform(38, 60))
                e = (p[0] + math.sin(a) * ln, p[1] - math.cos(a) * ln)
                spray(bezier(p, ((p[0] + e[0]) / 2 + sd * C * .03, (p[1] + e[1]) / 2 + C * .035), e, int(12 + 26 * ln / (C * .4))), 5, C * .036)
            spray(main, 6, C * .042)
    a = np.asarray(im, np.float32); sh.c = a[..., :3].copy(); sh.a = a[..., 3] / 255
    b = np.asarray(nm, np.float32); xy = (b[..., :2] - 128) / 127
    sh.nm = np.dstack([xy, np.sqrt(np.clip(1 - (xy ** 2).sum(-1), .05, 1))]).astype(np.float32); sh.th = b[..., 2] / 255
    return sh


def matsu(seed, S=2048):
    """소나무: 가지 끝마다 두 개씩 난 바늘잎이 붓처럼 모인다."""
    rng = np.random.default_rng(seed); sh = Sheet(S); C = S // 2; greens = ["#3f5a30", "#4c6a36", "#35502c", "#5a7540"]
    im = Image.new("RGBA", (S, S)); dr = ImageDraw.Draw(im); nm = Image.new("RGB", (S, S), (128, 128, 90)); dn = ImageDraw.Draw(nm)
    for cell in range(4):
        ox, oy = (cell % 2) * C, (cell // 2) * C
        main = bezier((ox + C * .5, oy + C * .995), (ox + C * rng.uniform(.4, .6), oy + C * .6), (ox + C * rng.uniform(.42, .58), oy + C * .30), 40); arms = [main]
        for k in range(6):
            p = main[8 + k * 5]; a = (1 if k % 2 else -1) * math.radians(rng.uniform(35, 65)); ln = C * rng.uniform(.16, .26)
            arms.append(bezier(p, (p[0] + math.sin(a) * ln * .6, p[1] - math.cos(a) * ln * .4), (p[0] + math.sin(a) * ln, p[1] - math.cos(a) * ln), 14))
        for arm in arms:
            dr.line([tuple(q) for q in arm], fill=(92, 66, 46, 255), width=9); d = arm[-1] - arm[-4]; a0 = math.atan2(d[0], -d[1]); n = len(arm)
            for j in range(330):
                off = rng.normal(0, .55); i = min(n - 1, int(n * (1 - .5 * rng.uniform() ** 1.6))); q = arm[i]; ang = a0 + off; ln = C * rng.uniform(.13, .20) * (1 - .15 * abs(off))
                e = (q[0] + math.sin(ang) * ln, q[1] - math.cos(ang) * ln)
                if not (ox + 6 < e[0] < ox + C - 6 and oy + 6 < e[1] < oy + C - 2): continue
                m = ((q[0] + e[0]) / 2 + rng.normal(0, 4), (q[1] + e[1]) / 2); c = hx(greens[rng.integers(4)]) * rng.uniform(.6, 1.35)
                dr.line([tuple(q), m, e], fill=tuple(int(v) for v in np.clip(c, 0, 255)) + (255,), width=4)
                dn.line([tuple(q), e], fill=(int(128 + 90 * math.sin(ang)), int(128 + 90 * math.cos(ang)), 110), width=4)
    a = np.asarray(im, np.float32); sh.c = a[..., :3].copy(); sh.a = a[..., 3] / 255; b = np.asarray(nm, np.float32); xy = (b[..., :2] - 128) / 127
    sh.nm = np.dstack([xy, np.sqrt(np.clip(1 - (xy ** 2).sum(-1), .05, 1))]).astype(np.float32); sh.th = b[..., 2] / 255
    return sh


def fern(seed, S=2048):
    """홍지네고사리(ベニシダ): 두 번 깃꼴로 갈라진 달걀꼴 잎. 한 칸에 잎자루 하나. 깃조각 사이가 떠야 멀리서도 고사리로 읽힌다."""
    rng = np.random.default_rng(seed)
    sh = Sheet(S); C = S // 2
    tps = [template("lance", rng, c, "#9fb56c", spot=.3, brown=rng.uniform(0, .5)) for c in ("#4a7029", "#557d2f", "#3f6426", "#648a36", "#4c6d2c", "#75913d")]
    for cell in range(4):
        ox, oy = (cell % 2) * C, (cell // 2) * C
        box = (ox + 4, oy + 4, ox + C - 4, oy + C - 2)
        rib = bezier((ox + C * .5, oy + C * .998), (ox + C * rng.uniform(.44, .56), oy + C * .5), (ox + C * rng.uniform(.42, .58), oy + C * .02), 90)
        sh.stick(rib, C * .012, C * .003, "#6d6a35")
        for k in range(15, -1, -1):
            t = .16 + .83 * k / 15; i = min(88, int(t * 89)); p = rib[i]; d = rib[i + 1] - rib[i]; a0 = math.atan2(d[0], -d[1])
            for sd in (-1, 1):
                ln = C * .33 * math.sin(math.pi * (1 - t) * .8 + .015) * rng.uniform(.9, 1.08)
                a = a0 + sd * math.radians(rng.uniform(62, 72) - 18 * t)
                e = (p[0] + math.sin(a) * ln, p[1] - math.cos(a) * ln)
                arm = bezier(p, ((p[0] + e[0]) / 2, (p[1] + e[1]) / 2 + C * .012), (e[0], e[1] - C * .012), 24)
                sh.stick(arm, C * .004, 2, "#7f8a48")
                m = max(4, int(ln / (C * .0145))); up = rng.uniform(.82, 1.12); tp = tps[rng.integers(len(tps))]
                for j in range(m):
                    u = (j + .5) / m; q = arm[min(22, int(u * 23))]
                    for s2 in (-1, 1):
                        sz = C * .054 * (1 - u) ** .55 * (1 - .45 * t) * rng.uniform(.9, 1.1) + 6
                        sh.leaf(tp, q, a + s2 * math.radians(62), sz, rng.normal(.1, .2), rng.normal(0, .3), shade=up * rng.uniform(.92, 1.08) * (.9 + .2 * u), box=box)
                sh.leaf(tp, arm[21], a, C * .03, 0., 0., shade=up, box=box)
    return sh


def take(seed, S=2048):
    """메다케 잔가지: 가는 가지 끝에 길고 뾰족한 잎이 부채처럼 모여 늘어진다. 마른 잎이 섞인다."""
    rng = np.random.default_rng(seed); sh = Sheet(S); C = S // 2
    tps = [template("lance", rng, c, "#b9c98a", spot=.3, brown=b) for c, b in (("#5f8433", 0), ("#6f9440", 0), ("#517a2e", .1), ("#83a34a", 0), ("#8c9a4c", .4), ("#a8925a", .8))]
    for cell in range(4):
        ox, oy = (cell % 2) * C, (cell // 2) * C; box = (ox + 4, oy + 4, ox + C - 4, oy + C - 2)
        rib = bezier((ox + C * .5, oy + C * .998), (ox + C * rng.uniform(.4, .6), oy + C * .7), (ox + C * rng.uniform(.42, .58), oy + C * .42), 60); sh.stick(rib, C * .008, C * .003, "#8f9450")
        for k in range(11):
            p = rib[min(58, 14 + k * 4)]; a = (1 if k % 2 else -1) * math.radians(rng.uniform(18, 74) * (1.1 - .05 * k)) if k < 10 else rng.normal(0, .1)
            sh.leaf(tps[rng.integers(6)], p, a, C * rng.uniform(.34, .47), rng.normal(0, .15), rng.normal(0, .3), shade=rng.uniform(.8, 1.12), box=box)
    return sh


def blade(out, n=256):
    """소엽맥문동 잎 한 장. 가운데 골과 나란한 잎맥뿐이라 그림 전체를 채운다."""
    y, x = np.mgrid[0:1:n * 1j, -1:1:n * 1j]; vein = .5 + .5 * np.cos(x * 28); c = (hx("#3f6128") * (1 - y[..., None] * .35) + hx("#7d9a48") * (.35 * (1 - y[..., None]) ** 2)) * (.86 + .16 * vein + .18 * np.exp(-(x / .12) ** 2))[..., None]
    Image.fromarray(np.dstack([np.clip(c, 0, 255), np.full((n, n), 255.)]).astype(np.uint8)).save(out + "/blade_Color.png")
    Image.fromarray(np.dstack([128 + 50 * x, np.full((n, n), 128.), np.full((n, n), 120.)]).astype(np.uint8)).save(out + "/blade_Normal.png")


def litter(seed, S=2048):
    """떨어진 잎 열여섯 장. 갈색이 되어 말랐거나 아직 노란 것이 섞인다."""
    rng = np.random.default_rng(seed)
    sh = Sheet(S); C = S // 4
    dry = ["#7a5a34", "#8a6a3c", "#6b4a2c", "#94743f", "#5c4128", "#a5803f", "#7d5230", "#4f3b28"]
    for i in range(16):
        kind = ["shii", "shii", "round", "shii", "lance", "shii", "palm", "round"][i % 8]
        col = dry[i % 8] if i < 12 else ["#a8652a", "#b08a3a", "#8c8a44", "#9a4424"][i - 12]
        tp = template(kind, rng, col, "#b89a68" if i < 12 else "#d8b870", spot=1., brown=rng.uniform(.3, .8))
        ox, oy = (i % 4) * C, (i // 4) * C
        sh.leaf(tp, (ox + C * .5, oy + C * .97), 0., C * .94, 0., 0., box=(ox + 4, oy + 4, ox + C - 4, oy + C - 4))
    return sh


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "game/generated/forest")
    os.makedirs(out, exist_ok=True)
    broad(11, "shii", ["#3d5a26", "#486a2c", "#34501f", "#55752f", "#3f5f30"], "#93a865", 15, 9, 7, .185, "#5b4c38", young=(.14, "#8fa045")).save(out + "/twig_shii", 1024)
    broad(23, "palm", ["#5e7f2c", "#6f8f34", "#527328", "#7f9a3a"], "#a8b868", 9, 6, 6, .24, "#6a4a38", young=(.08, "#a88a3c"), flat=.5).save(out + "/twig_momiji", 1024)
    sugi(37).save(out + "/twig_sugi", 1024)
    matsu(47).save(out + "/twig_matsu", 1024)
    fern(53).save(out + "/twig_fern", 1024)
    take(59).save(out + "/twig_take", 1024)
    blade(out)
    litter(41).save(out + "/litter", 1024)


if __name__ == "__main__":
    main()
