"""학교 쪽 네 구간을 다시 다듬으며 더한 소품. 돌계단 위의 다듬은 소나무, 담 위의 둥근 나무, 은빛 덮개를 씌운 스쿠터, 벽보, 담 위에 놓인 화분들."""
import math
import numpy as np
from PIL import Image, ImageFilter
from street_lib import paint, prop, noise, supersample
from street_signs import wear, letters
from street_plants import Plant, soil

Z = np.array((0, 0, 1.))


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)


def bark(seed, w=256, h=512):
    """거북등처럼 갈라진 소나무 껍질. 골은 어둡고 등은 잿빛이 도는 붉은 갈색이다."""
    rng = np.random.default_rng(seed); q = rng.random((260, 2)) * (w, h); y, x = np.mgrid[0:h, 0:w]; first = np.full((h, w), 1e9); second = first.copy(); who = np.zeros((h, w), int)
    for i, (cx, cy) in enumerate(q):
        dx = abs(x - cx); dy = abs(y - cy); d = np.hypot(np.minimum(dx, w - dx) * 1.7, np.minimum(dy, h - dy) * .7); near = d < first
        second = np.where(near, first, np.minimum(second, d)); who = np.where(near, i, who); first = np.minimum(first, d)
    crack = np.clip((second - first) / 7, 0, 1); tone = rng.uniform(.80, 1.14, 260)[who]; n = noise(w, h, 5, rng); red = noise(w, h, 40, rng)
    a = np.array((98, 86, 76.)) * (tone * (.80 + .4 * n))[..., None] + np.array((20, 5, -4.)) * red[..., None]; a = a * crack[..., None] ** .7 + np.array((46, 38, 33.)) * (1 - crack[..., None] ** .7)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def needles(seed, size=256):
    """솔잎 다발이 빽빽한 겉면. 구름 모양 잎 덩어리의 바탕에 쓴다."""
    rng = np.random.default_rng(seed); a = np.empty((size, size, 3)); a[:] = (24, 34, 20); im = Image.fromarray(a.astype(np.uint8)); from PIL import ImageDraw; d = ImageDraw.Draw(im)
    for i in range(1500):
        x, y = rng.uniform(0, size, 2); k = i / 1500; tone = np.array((40, 58, 30.)) * (.6 + .75 * k) * rng.uniform(.8, 1.2)
        for _ in range(7):
            t = rng.uniform(0, 6.283); r = rng.uniform(6, 13)
            for ox in (-size, 0, size):
                for oy in (-size, 0, size): d.line([x + ox, y + oy, x + ox + r * math.cos(t), y + oy + r * math.sin(t)], fill=tuple(int(v) for v in tone), width=1)
    return im


def tube(p, mat, pts, radii, n):
    """굵기가 변하는 굽은 줄기. 점마다 반지름을 따로 준다."""
    pts = np.asarray(pts, float); V, UV, F = [], [], []; run = 0.; side = unit(np.cross(pts[1] - pts[0], (.3, 1, .1)))
    for i, c in enumerate(pts):
        way = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]); side = unit(side - way * (side @ way)); up = np.cross(way, side); run += np.linalg.norm(c - pts[max(i - 1, 0)])
        for k in range(n + 1): a = 2 * math.pi * k / n; r = radii[i] * (1 + .07 * math.sin(3 * a + i * .9) + .05 * math.sin(5 * a - i * .6)); V.append(c + side * r * math.cos(a) + up * r * math.sin(a)); UV.append((k / n, run / 1.1))
    for i in range(len(pts) - 1):
        for k in range(n): q = [i * (n + 1) + k, i * (n + 1) + k + 1, (i + 1) * (n + 1) + k + 1, (i + 1) * (n + 1) + k]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add(mat, V, F, UV, smooth=True)


def curve(pts, k):
    """점을 부드럽게 잇는 곡선(캣멀-롬)."""
    q = [np.asarray(v, float) for v in pts]; q = [2 * q[0] - q[1]] + q + [2 * q[-1] - q[-2]]; out = []
    for i in range(1, len(q) - 2):
        for t in np.linspace(0, 1, k, endpoint=False): a, b, c, d = q[i - 1:i + 3]; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [q[-2]])


def cloud(p, far, rng, c, r, high):
    """가위로 다듬은 솔잎 구름 하나. 위가 둥글고 밑이 평평한 덩어리 겉에 솔잎 다발을 촘촘히 세운다."""
    nu, nv = (9, 4) if far else (18, 7); ph = rng.uniform(0, 6.28, 4); V, UV, F = [], [], []
    shape = lambda a: r * (1 + .13 * math.sin(2 * a + ph[0]) + .10 * math.sin(3 * a + ph[1]) + .05 * math.sin(7 * a + ph[2]))
    def at(a, v):
        b = -.42 + v * (math.pi / 2 + .42); k = math.cos(b) if b > 0 else math.cos(b * 1.9); lump = 1 + .10 * math.sin(4 * a + 5 * v + ph[3]); return np.array((shape(a) * k * math.cos(a), shape(a) * k * math.sin(a), high * lump * (math.sin(b) if b > 0 else .55 * math.sin(b))))
    for j in range(nv + 1):
        for i in range(nu + 1): a = 2 * math.pi * i / nu; V.append(c + at(a, j / nv) * .93); UV.append((a * r * .9, j / nv * r * 1.3))
    for j in range(nv):
        for i in range(nu): q = [j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
    p.add('green', V, F, UV, smooth=True)
    n = int(190 * (r / .5) ** 1.5); V, UV, F = [], [], []
    for i in range(n):
        v = 1 - (i + .5) / n; v = .04 + .96 * v ** 1.25; a = i * 2.39996 + rng.uniform(-.2, .2); b = at(a, v); e = unit(b * (1 / r ** 2, 1 / r ** 2, 1 / high ** 2)); root = c + b * .90; size = (.105 if far else .092) * rng.uniform(.8, 1.2); tone = rng.uniform(.05, .85)
        for k in range(4):
            w = unit(e + Z * .45 + rng.normal(size=3) * .55); s = unit(np.cross(w, rng.normal(size=3)))
            if far and (i % 2 or k > 1): continue      # 먼 모델도 난수는 똑같이 써야 가지와 구름의 자리가 안 바뀐다
            s = s * (.020 if far else .0125); m = len(V)
            V += [root - s * .55, root + s * .55, root + w * size * .6 + s, root + w * size * .6 - s, root + w * size]; UV += [(tone, .0), (tone + .02, .0), (tone + .02, .5), (tone, .5), (tone + .01, 1.)]; F += [m, m + 1, m + 2, m, m + 2, m + 3, m + 3, m + 2, m + 4]
    p.add('tuft', V, F, UV, smooth=False)


def tuft_tone(seed, w=128, h=64):
    """솔잎 색. 밑은 짙고 끝은 밝다. 가로로 다발마다 조금씩 다르다."""
    rng = np.random.default_rng(seed); t = np.repeat(rng.uniform(.78, 1.22, (1, 32)), w // 32, 1); warm = np.repeat(rng.random((1, 32)) ** 4, w // 32, 1); y = np.linspace(0, 1, h)[:, None]  # v 는 아래로 자란다
    a = (np.array((30, 44, 24.)) * (1 - y[..., None]) + np.array((82, 104, 54.)) * y[..., None]) * t[..., None] + np.array((34, 14, -4.)) * warm[..., None]; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def pine(p, far, seed, trunk, girth, limbs):
    """다듬은 정원 소나무. limbs 는 (줄기에서 나는 자리 0~1, 방향, 뻗는 길이, 올라가는 높이, 구름 반지름)."""
    rng = np.random.default_rng(seed); p.mat('bark', '#ffffff', .95, tex=bark(seed)); p.mat('green', '#ffffff', .95, tex=needles(seed + 1)); p.mat('tuft', '#ffffff', .85, tex=tuft_tone(seed + 2), double=True)
    q = curve(trunk, 9); m = len(q); r = girth * (1 - .72 * np.linspace(0, 1, m) ** .8); r[:2] *= (1.35, 1.12); k = 3 if far else 1; tube(p, 'bark', q[::k], r[::k], 7 if far else 18)
    for t, turn, out, rise, size in limbs:
        a = q[int(t * (m - 1))]; d = np.array((math.cos(turn), math.sin(turn), 0.)); bend = np.array((-d[1], d[0], 0)) * rng.uniform(-.16, .16) * out; end = a + d * out + Z * rise
        path = curve([a, a + d * out * .30 + Z * (rise * .1 - .05) + bend, a + d * out * .66 + Z * (rise * .45 - .06) + bend * .4, end], 2 if far else 5); k = r[int(t * (m - 1))]; tube(p, 'bark', path, np.linspace(k * .52, .018, len(path)), 5 if far else 10)
        if not far:
            for g in (-.8, .5): f = unit(d * math.cos(g) + np.array((-d[1], d[0], 0)) * math.sin(g)); tube(p, 'bark', [path[-4], path[-4] + f * size * .35 + Z * .03, end + f * size * .55 + Z * .01], (.017, .012, .006), 6)
        cloud(p, far, rng, end + Z * .03, size, size * rng.uniform(.46, .58))
        if size > .42: f = rng.uniform(0, 6.28); cloud(p, far, rng, end + np.array((math.cos(f), math.sin(f), 0)) * size * .85 + Z * rng.uniform(-.10, .02), size * .62, size * .34)


@prop('school_garden_pine', '가지마다 구름처럼 다듬은 정원 소나무. 높이 4.5 m, 폭 3.4 m. 줄기가 +x 로 기울다 되돌아온다')
def _(p, far):
    pine(p, far, 1201, [(0, 0, -.25), (.10, .02, .55), (.42, .10, 1.35), (.62, .02, 2.10), (.40, -.10, 2.90), (.18, -.02, 3.55), (.22, .02, 4.05)], .165,
         [(.36, 2.9, 1.25, .10, .56), (.44, -.5, 1.05, .16, .50), (.52, 1.3, .95, .22, .46), (.60, -2.3, 1.10, .25, .52), (.70, .3, 1.15, .32, .50), (.74, 2.5, .90, .30, .44), (.82, -1.2, .75, .32, .40), (.90, 1.0, .55, .32, .36), (.93, -2.9, .60, .28, .38), (1., .4, .08, .20, .46)])


@prop('school_garden_pine_low', '가지마다 구름처럼 다듬은 낮은 정원 소나무. 높이 3.2 m, 폭 3.0 m')
def _(p, far):
    pine(p, far, 1211, [(0, 0, -.25), (-.12, .04, .45), (-.10, .12, 1.0), (.18, .06, 1.6), (.30, -.05, 2.2), (.16, 0, 2.75)], .150,
         [(.34, .2, 1.15, .06, .54), (.42, 2.7, 1.10, .12, .56), (.52, -1.7, .95, .15, .46), (.62, 1.4, .85, .20, .46), (.70, 3.3, .90, .24, .44), (.80, -.5, .85, .26, .44), (.90, 2.0, .50, .24, .36), (1., .4, .08, .17, .46)])


@prop('school_round_tree', '담 위에서 둥글게 다듬은 상록수. 폭 1.7 m, 높이 2.3 m. 잔잎이 빽빽하고 햇볕 받는 위쪽에 누런 새잎이 섞였다')
def _(p, far):
    q = Plant(p, far, 1221); rng = np.random.default_rng(1222); p.mat('core', '#ffffff', 1., tex=needles(1223).point(lambda v: int(v * .55)))
    for i in range(5): a = i * 1.257; d = np.array((math.cos(a), math.sin(a), 0)); q.stem([d * .05 - Z * .2, d * .12 + Z * .5, d * .42 + Z * 1.3], .030, col=2)
    c = Z * 1.42; R = np.array((.83, .80, .84)); ph = rng.uniform(0, 6.28, 5); lump = lambda u: 1 + .07 * math.sin(4 * u[0] + ph[0]) * math.sin(3 * u[2] + ph[1]) + .06 * math.sin(6 * u[1] + ph[2] + 3 * u[2])
    V, UV, F = [], [], []; nu, nv = (10, 6) if far else (20, 12)
    for j in range(nv + 1):
        for i in range(nu + 1): a, b = 2 * math.pi * i / nu, -math.pi / 2 + math.pi * j / nv; u = np.array((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b))); V.append(c + u * R * lump(u) * .70); UV.append((i / nu * 5, j / nv * 2.5))
    for j in range(nv):
        for i in range(nu): k = [j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i]; F += [k[0], k[1], k[2], k[0], k[2], k[3]]
    p.add('core', V, F, UV, smooth=True); n = 520 if far else 2700
    for i in range(n):
        h = 1 - 2 * (i + .5) / n; a = i * 2.39996 + rng.uniform(-.2, .2); s = math.sqrt(1 - h * h); u = np.array((s * math.cos(a), s * math.sin(a), h)); r = rng.uniform(.70, 1.02); col = int(rng.choice((4, 0, 4, 1, 6))) if rng.random() > .10 + .22 * max(h, 0) else int(rng.choice((5, 7, 3)))
        q.leaf(c + u * R * lump(u) * r, u * .8 + Z * .35 + rng.normal(size=3) * .5, u + rng.normal(size=3) * .4, (.135 if far else .078) * rng.uniform(.8, 1.2), .090 if far else .044, .3, .3, col, 0, 'broad', 2)


def blur(a, k):
    """부동소수 격자를 흐린다."""
    m = max(1, int(3 * k)); w = np.exp(-(np.arange(-m, m + 1) / max(k, .1)) ** 2 / 2); w /= w.sum()
    for ax in (0, 1): a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, m, 'edge'), w, 'valid'), ax, a)
    return a


def drape(W, D, size=1024):
    """덮개의 바탕 그림. 처마 그늘에서도 주름이 읽히게 골은 어둡고 능선은 밝게 칠하고 밑자락에 흙물을 들인다."""
    grow = lambda a: np.asarray(Image.fromarray(a.astype(np.float32).T).resize((size, size), Image.BICUBIC)); slim = blur
    N = np.cross(np.gradient(W, axis=0), np.gradient(W, axis=1)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); N *= np.where(N[..., 2:].sum() < 0, -1, 1)
    k = W.shape[0] / 231; lit = N @ unit((-.55, .25, .80)); lit = lit - slim(lit, 9 * k); bump = slim(D, .8 * k) - slim(D, 7 * k)
    tone = 1 + np.clip(grow(lit) * .44, -.24, .26) + np.clip(grow(bump) * 20, -.22, .18); z = grow(W[..., 2]); rng = np.random.default_rng(1231)
    stain = np.clip((.42 - z) / .32, 0, 1) ** 1.5 * (.4 + .8 * noise(size, size, 50, rng)); a = np.array((116, 121, 124.)) * (tone * (.97 + .06 * noise(size, size, 40, rng)))[..., None]
    a = a * (1 - .45 * stain)[..., None] + np.array((84, 76, 62.)) * (.45 * stain)[..., None]; return Image.fromarray(a.clip(0, 255).astype(np.uint8))


@prop('school_moto_cover', '은빛 덮개를 씌운 스쿠터. 짐칸 모서리와 거울 끝에서 천이 당겨져 주름이 퍼지고 밑자락은 고무줄로 오므라졌다. 길이 1.80 m, 높이 1.24 m. 앞바퀴가 +x')
def _(p, far):
    p.mat('tyre', '#191a1b', .9); p.mat('strap', '#2c2e30', .8)
    rng = np.random.default_rng(1232); nx, nv = (30, 18) if far else (230, 120)
    # 길이를 따라 재는 등줄기 높이와 반폭. 뒤 짐칸, 앉는 자리, 손잡이와 거울, 앞바퀴 순서다.
    xs = (-1, -.93, -.80, -.62, -.44, -.25, 0, .18, .30, .42, .54, .68, .85, 1)
    tall = (.50, .66, .82, .86, .82, .765, .75, .81, .99, 1.13, 1.05, .86, .66, .46); wide = (.0, .12, .205, .245, .25, .235, .22, .235, .27, .285, .25, .19, .13, .0)
    curve = lambda q, ys: float(np.interp(q, xs, ys)); fine = np.linspace(-1, 1, 401); ker = np.hanning(33); ker /= ker.sum()
    soft = lambda ys: np.convolve(np.pad([curve(q, ys) for q in fine], 16, 'edge'), ker, 'valid')
    H, B = soft(tall), soft(wide); B[:20] = np.minimum(B[:20], .25 * np.sqrt(np.linspace(0, .28, 20))); B[-20:] = B[:20][::-1]
    pins = [((-.68, .17, .80), .034, 11, .50), ((-.68, -.17, .80), .036, 10, .52), ((.36, .19, 1.20), .034, 9, .62), ((.36, -.19, 1.17), .034, 10, .60), ((-.86, 0, .72), .030, 12, .46), ((.62, 0, .86), .028, 10, .45)]
    turns = rng.uniform(0, 6.28, (len(pins), 3)); waves = [(unit(rng.normal(size=3)) * rng.uniform(26, 60), rng.uniform(0, 6.28)) for _ in range(9)]
    W = np.zeros((nx + 1, nv + 1, 3))
    for i in range(nx + 1):
        s = -math.cos(math.pi * i / nx); s = .55 * s + .45 * (2 * i / nx - 1); h = float(np.interp(s, fine, H)); b = float(np.interp(s, fine, B))
        for j in range(nv + 1):
            t = 2 * j / nv - 1; f = math.pi / 2 * (1 - abs(t)); low = .13 + .035 * math.sin(7 * s + (2 if t > 0 else 0)) + .03 * s * s
            z = low + (h - low) * math.sin(f) ** .62; y = math.copysign(b * math.cos(f) ** .52, t); k = (z - low) / max(h - low, .1)
            y *= 1 + .10 * math.sin(math.pi * min(1, k * 1.2)) - .26 * (1 - min(1, k / .20)) ** 2
            x = .90 * s * (1 - .10 * (1 - min(1, k / .3)) ** 2 - .07 * k ** 3 * s * s)
            for cx, cy, r, up in ((.36, .19, .085, .15), (.36, -.19, .085, .12), (-.64, .15, .10, .03), (-.64, -.15, .10, .03)):
                near = math.exp(-((x - cx) / r) ** 2 - ((y - cy) / r) ** 2); z += up * near * k ** 4
            W[i, j] = (x, y, z)
    N = np.cross(np.gradient(W, axis=0), np.gradient(W, axis=1)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    if (N[..., 2] * (W[..., 2] > .6)).sum() < 0: N = -N
    # 받침점에서 부챗살로 퍼지는 접힌 주름. 능선은 날카롭고 골은 넓다.
    D = np.zeros(W.shape[:2])
    for (c, amp, n, reach), ph in zip(pins, turns):
        r = W - np.array(c); l = np.linalg.norm(r, axis=2); g = np.arctan2(r[..., 2], r[..., 0] + r[..., 1] * .9 * (1 if c[1] >= 0 else -1))
        g = g + .10 * np.sin(l * 14 + ph[0]); ridge = (1 - np.abs(np.sin(g * n * .5 + ph[1]))) ** 2.4; vary = .55 + .45 * np.sin(g * 2.3 + ph[2])
        D += amp * vary * ridge * np.minimum(1, l / .10) * np.exp(-(l / reach) ** 2)
    # 밑단 고무줄이 모은 잔주름과 비닐 천의 구김
    base = W[..., 2]; hem = np.clip((.36 - base) / .24, 0, 1); D += .013 * hem * (1 - np.abs(np.sin(W[..., 0] * 34 + W[..., 1] * 21 + 1.2 * np.sin(W[..., 0] * 9)))) ** 1.5
    fold = sum(1 - np.abs(np.sin(W @ w + q + 1.1 * np.sin(W @ w[::-1] * .4 + q))) for w, q in waves) / len(waves); D += .026 * (fold - fold.mean())
    # 앞뒤 끝의 솔기에서는 양쪽 천이 만난다.
    if not far:
        for _ in range(3): D[1:-1, 1:-1] = .4 * D[1:-1, 1:-1] + .15 * (D[:-2, 1:-1] + D[2:, 1:-1] + D[1:-1, :-2] + D[1:-1, 2:])
    edge = np.clip(np.minimum(W[..., 0] - W[0, :, 0], W[-1, :, 0] - W[..., 0]) / .10, 0, 1); D = D * edge + .5 * (D + D[:, ::-1]) * (1 - edge) * .5
    for e, way in ((0, -1.), (-1, 1.)): D[e] = .5 * (D[e] + D[e][::-1]) + .004; N[e] = (way, 0, 0)
    W = W + N * D[..., None]; W[..., 2] = np.maximum(W[..., 2], .05)
    if not far:
        for _ in range(2): W[1:-1, 1:-1] = .5 * W[1:-1, 1:-1] + .125 * (W[:-2, 1:-1] + W[2:, 1:-1] + W[1:-1, :-2] + W[1:-1, 2:])
    G = np.concatenate([np.zeros((nx + 1, 1)), np.cumsum(np.linalg.norm(np.diff(W, axis=1), axis=2), 1)], 1)
    p.mat('silver', '#ffffff', .46, .0, tex=drape(W, D), double=True)
    U, F = [((i + .5) / (nx + 1), (j + .5) / (nv + 1)) for i in range(nx + 1) for j in range(nv + 1)], []
    for i in range(nx):
        for j in range(nv): k = [i * (nv + 1) + j, i * (nv + 1) + j + 1, (i + 1) * (nv + 1) + j + 1, (i + 1) * (nv + 1) + j]; F += [k[0], k[2], k[1], k[0], k[3], k[2]]
    p.add('silver', W.reshape(-1, 3), F, U, smooth=True); n = 12 if far else 28
    for x in (-.56, .55):
        with p.at(x, 0, .215): p.ring('tyre', (0, 0, 0), .165, .048, n=n, m=5 if far else 10)
    if not far: p.path('strap', [(-.05, .17, .19), (-.05, .165, .12), (-.05, .12, .08), (-.05, 0, .07), (-.05, -.12, .08), (-.05, -.165, .12), (-.05, -.17, .19)], .008, n=6, bend=.05)


def bill(seed, sky, land, title, lines, foot, moon):
    """지어낸 벽보. 먼 바다와 비탈 마을의 윤곽, 큰 제목."""
    def go(d, k):
        w, h = 400, 580; d.rectangle([0, 0, w * k, h * k], fill=sky[0]); r = np.random.default_rng(seed)
        for i in range(60): t = i / 59; c = tuple(int(a * (1 - t) + b * t) for a, b in zip(*[tuple(int(v[j:j + 2], 16) for j in (1, 3, 5)) for v in sky])); d.rectangle([0, i * 6.4 * k, w * k, (i + 1) * 6.4 * k], fill=c)
        d.ellipse([(moon[0] - 44) * k, (moon[1] - 44) * k, (moon[0] + 44) * k, (moon[1] + 44) * k], fill=moon[2]); d.polygon([(0, 330 * k), (70 * k, 280 * k), (150 * k, 312 * k), (240 * k, 250 * k), (330 * k, 300 * k), (400 * k, 268 * k), (400 * k, 460 * k), (0, 460 * k)], fill=land[0])
        for i in range(34):
            x, y = r.uniform(0, 380), r.uniform(330, 440); q = r.uniform(18, 34); d.rectangle([x * k, y * k, (x + q) * k, (y + q * .8) * k], fill=land[1 + i % 2]); d.polygon([((x - 4) * k, y * k), ((x + q / 2) * k, (y - q * .45) * k), ((x + q + 4) * k, y * k)], fill=land[3])
        d.rectangle([0, 456 * k, w * k, h * k], fill=foot[0]); letters(d, k, title, 62, 178, 58, '#f4efe2', vertical=True, step=1.1)
        for i, t in enumerate(lines): letters(d, k, t, 200, 490 + i * 38, (30, 21)[min(i, 1)], foot[1])
    im = supersample((400, 580), go); return wear(im, seed, .22, .30)


@prop('school_wall_bills', '격자창 가운데 판자에 붙인 벽보 두 장. 폭 1.06 m, 높이 0.84 m. y 의 0 은 왼쪽 판자 앞면이다. 학교 축제와 항구 음악회, 모두 지어낸 글이다. z 의 0 은 아래')
def _(p, far):
    p.mat('tack', '#8f9290', .35, .6)
    p.mat('bill0', '#ffffff', .5, tex=bill(1242, ('#27415c', '#c98f6a'), ('#2c3f4d', '#c9b48c', '#a8653f', '#5b3a30'), '坂の学園祭', ('歌と模擬店と展示', '十一月の土曜 朝九時から'), ('#22303c', '#efe4c8'), (300, 120, '#f0d9a0'))); p.mat('bill1', '#ffffff', .5, tex=bill(1243, ('#1f5a63', '#a9c4b4'), ('#33584f', '#d8cfb4', '#6f8f86', '#8a4a38'), '港の音楽会', ('夕なぎ吹奏楽団', '入場無料 雨のときは講堂で'), ('#e7dfc9', '#22433f'), (286, 96, '#f3ecd6')))
    for i, (x, w, z, h, tilt) in enumerate(((-.27, .52, .0, .755, .008), (.27, .50, .03, .725, -.012))):
        y0 = -.004 - .014 * i; nx, nz = (2, 3) if far else (14, 20); V, UV, F = [], [], []
        for b in range(nz + 1):
            for a in range(nx + 1):
                u, v = a / nx, b / nz; c = min(u, 1 - u); curl = .018 * max(0, 1 - (c + (v if i else 1 - v)) * 5) ** 2 + .0035 * math.sin(9 * v + 4 * u + i) * math.sin(math.pi * u); V.append((x - w / 2 + w * u + tilt * (v - .5), y0 - max(curl, -.002), z + h * v)); UV.append((u, 1 - v))
        for b in range(nz):
            for a in range(nx): k = [b * (nx + 1) + a, b * (nx + 1) + a + 1, (b + 1) * (nx + 1) + a + 1, (b + 1) * (nx + 1) + a]; F += [k[0], k[1], k[2], k[0], k[2], k[3]]
        p.add(f'bill{i}', V, F, UV, smooth=True)
        if not far:
            for sx in (-1, 1):
                for sz in (z + .02, z + h - .02): p.lathe_at('tack', x + sx * (w / 2 - .02), y0 - .003, sz, [(.006, -.003), (.006, .003)], 8)


@prop('school_ledge_pots', '담 위 철망 안쪽에 늘어놓은 빈 화분과 흙 담긴 화분. 폭 1.45 m. 질그릇 셋, 녹슨 깡통, 누운 화분, 금 간 흰 상자. 받친 널이 2.2 cm 아래로 내려간다')
def _(p, far):
    n = 14 if far else 36; rng = np.random.default_rng(1251); s = 1 if far else 2
    for i, c in enumerate(('#4c2c20', '#56332a', '#3f281f')): p.mat(f'clay{i}', '#ffffff', .9, tex=paint(c, 1252 + i, 256, streak=.35, dirt=.55, fade=.25))
    p.mat('tin', '#ffffff', .8, .2, tex=paint('#8a6a3c', 1256, 128, streak=.4, rust=.95, dirt=.3)); p.mat('foam', '#ffffff', .8, tex=paint('#b9b8b0', 1257, 128, streak=.3, dirt=.6))
    p.mat('plank', '#ffffff', .9, tex=paint('#6d6152', 1259, 128, streak=.5, dirt=.5)); p.rbox('plank', -.75, .77, -.145, .145, -.022, 0, r=.003, seg=1)
    def pot(k, r, h): p.lathe(f'clay{k}', [(r * .66, 0), (r * .70, .004), (r * .93, h * .74), (r * 1.03, h * .75), (r * 1.06, h * .98), (r * 1.02, h), (r * .92, h), (r * .88, h * .74), (r * .62, .02)], n=n, cap1=False)
    q = Plant(p, far, 1258)
    for x, y, k, r, h, full in ((-.60, 0, 0, .105, .19, 1), (-.36, .02, 1, .115, .17, 1), (.10, .0, 2, .098, .20, 0)):
        with p.at(x, y, 0):
            pot(k, r, h)
            if full:
                soil(p, r * .87, h * .82)
                for i in range(6 if far else 22): a = rng.uniform(0, 6.28); d = np.array((math.cos(a), math.sin(a), 0)); q.leaf(d * r * .5 * rng.random() + Z * h * .82, d * .5 + Z, Z, rng.uniform(.07, .16), .010, 1.1, .3, int(rng.choice((5, 7, 3, 1))), 1, 'blade', 3)
    with p.at(-.13, -.01, .098, roll=88, yaw=24): pot(1, .098, .18)
    with p.at(.33, .01, 0): p.lathe('tin', [(.075, 0), (.078, .004), (.076, .01), (.076, .165), (.079, .17), (.074, .172), (.073, .02)], n=n, cap1=False); soil(p, .070, .120)
    for x0, x1, y0, y1, z0, z1 in ((.46, .74, -.11, .11, 0, .02), (.46, .48, -.11, .11, .02, .17), (.72, .74, -.11, .11, .02, .15), (.48, .72, -.11, -.09, .02, .165), (.48, .72, .09, .11, .02, .17)): p.rbox('foam', x0, x1, y0, y1, z0, z1, r=.004, seg=s)
