"""거리 소품용 메시 도구. props_lib 위에 둥근 모서리, 각도별 음영, 때 묻은 도장 그림을 더한다.

좌표는 props_lib 와 같다: x 오른쪽, y 안쪽, z 위, 앞은 -y. 벽에 붙는 소품은 y=0 이 벽면이다.
Godot 에서는 벽 바깥이 +Z, 위가 +Y 가 된다.
"""
import math
from collections import defaultdict
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from props_lib import Prop, hexc

PROPS = {}


def prop(name, note, far=True):
    def keep(fn):
        PROPS[name] = (fn, note, far); return fn
    return keep


class Street(Prop):
    crease = math.cos(math.radians(42))
    jpeg = 90

    def mat(s, name, color='#888888', *a, **k):
        # glTF 의 바탕색은 선형 값이다. 그림 없이 쓰는 색이 허옇게 뜨지 않게 바꿔 넣는다.
        super().mat(name, color, *a, **k)
        s.mats[name]['color'] = tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in s.mats[name]['color'])
        return name

    def arrays(s):
        """이웃 면과 42도 안쪽으로 만나는 곳만 부드럽게 잇는다. 넓은 면의 방향을 더 따른다."""
        out = {}
        for m, (Ps, Fs, UVs, _) in s.parts.items():
            P = np.concatenate(Ps); F = np.concatenate(Fs); UV = np.concatenate(UVs)
            fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
            area = np.linalg.norm(fn, axis=1); ok = area > 1e-10
            F, fn, area = F[ok], fn[ok], area[ok]
            unit = fn / area[:, None]
            corner = F.ravel(); owner = np.repeat(np.arange(len(F)), 3)
            keys = np.unique(np.round(P[corner] * 1e5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
            groups = defaultdict(list)
            for i, k in enumerate(keys): groups[k].append(i)
            N = np.zeros((len(corner), 3))
            for ids in groups.values():
                f = owner[ids]; u = unit[f]
                near = (u @ u.T) > s.crease
                N[ids] = near @ fn[f]
            N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
            rows = np.round(np.concatenate([P[corner], N, UV[corner]], 1), 5)
            uniq, back = np.unique(rows, axis=0, return_inverse=True)
            out[m] = (uniq[:, :3], uniq[:, 3:6], uniq[:, 6:8], back.ravel().reshape(-1, 3))
        return out

    def lathe_at(s, mat, x, y, z, prof, n):
        with s.at(x, y, z): s.lathe(mat, prof, n=n)

    def rbox(s, mat, x0, x1, y0, y1, z0, z1, r=.008, seg=2, skip=(), mats=None):
        """모서리를 둥글린 상자. 여섯 면 모두 그림 한 장을 꽉 채워 쓴다."""
        lo, hi = np.array([x0, y0, z0], float), np.array([x1, y1, z1], float)
        r = min(r, float((hi - lo).min()) * .49)
        t = r * (1 - np.cos(np.linspace(0, math.pi / 2, seg + 1))) if seg > 1 else np.array([0, r])
        axes = {"-y": (0, 2, 1, 0), "+y": (0, 2, 1, 1), "-x": (1, 2, 0, 0), "+x": (1, 2, 0, 1), "+z": (0, 1, 2, 1), "-z": (0, 1, 2, 0)}
        for name, (a, b, c, top) in axes.items():
            if name in skip: continue
            ga = np.concatenate([lo[a] + t, hi[a] - t[::-1]]); gb = np.concatenate([lo[b] + t, hi[b] - t[::-1]])
            A, B = np.meshgrid(ga, gb, indexing="ij")
            V = np.zeros((A.size, 3)); V[:, a] = A.ravel(); V[:, b] = B.ravel(); V[:, c] = hi[c] if top else lo[c]
            inner = np.clip(V, lo + r, hi - r); d = V - inner
            V = inner + d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9) * r
            u = (A.ravel() - lo[a]) / (hi[a] - lo[a]); v = 1 - (B.ravel() - lo[b]) / (hi[b] - lo[b])
            if name in ("+y", "-x"): u = 1 - u
            n = len(gb); F = []
            for i in range(len(ga) - 1):
                for j in range(n - 1):
                    q = [i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1]
                    F += [q[0], q[1], q[2], q[0], q[2], q[3]]
            F = np.array(F).reshape(-1, 3)
            e = np.zeros(3); e[a] = 1; g = np.zeros(3); g[b] = 1
            if np.cross(e, g)[c] * (1 if top else -1) < 0: F = F[:, ::-1]
            s.add((mats or {}).get(name, mat), V, F, np.stack([u, v], 1), smooth=True)

    def ring(s, mat, c, R, r, axis="y", n=36, m=6, a0=0., a1=360.):
        """고리. axis 는 고리가 도는 축."""
        u = np.radians(np.linspace(a0, a1, n + 1)); w = np.linspace(0, 2 * math.pi, m + 1)
        U, W = np.meshgrid(u, w, indexing="ij")
        a = (R + r * np.cos(W)) * np.cos(U); b = (R + r * np.cos(W)) * np.sin(U); h = r * np.sin(W)
        V = {"y": (a, -h, b), "z": (a, b, h), "x": (h, a, b)}[axis]
        V = np.stack([k.ravel() for k in V], 1) + np.asarray(c, float)
        F = []
        for i in range(n):
            for j in range(m):
                q = [i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1]
                F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        s.add(mat, V, F, np.stack([U.ravel() / (2 * math.pi) * 6, W.ravel() / (2 * math.pi)], 1), smooth=True)

    def loft(s, mat, rings, caps=True):
        """같은 개수의 점으로 된 고리들을 차례로 잇는다."""
        n = len(rings[0]); V = np.concatenate([np.vstack([r, r[:1]]) for r in rings]); F = []
        L = np.concatenate([[0], np.cumsum([np.linalg.norm(b.mean(0) - a.mean(0)) for a, b in zip(rings, rings[1:])])]); L /= max(L[-1], 1e-6)
        UV = [(j / n, 1 - t) for t in L for j in range(n + 1)]
        for i in range(len(rings) - 1):
            for j in range(n):
                q = [i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j]
                F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        F = np.array(F).reshape(-1, 3); P = V[F]
        # 부피가 음수면 바깥이 뒤집힌 것이다.
        out = np.einsum('ij,ij->', P[:, 0] - V.mean(0), np.cross(P[:, 1] - V.mean(0), P[:, 2] - V.mean(0))) < 0
        s.add(mat, V, F[:, ::-1] if out else F, UV, smooth=True)
        if caps:
            for r, last in ((rings[0], False), (rings[-1], True)):
                f = []
                for j in range(n): f += [0, 1 + j, 1 + (j + 1) % n] if last != out else [0, 1 + (j + 1) % n, 1 + j]
                s.add(mat, np.vstack([r.mean(0)[None], r]), f, [(.5, .5)] * (n + 1), smooth=True)

    def fender(s, mat, c, R, w, a0, a1, n=20, drop=.018):
        """바퀴를 덮는 둥근 흙받이. 안팎 두 면을 만든다."""
        A = np.radians(np.linspace(a0, a1, n + 1)); prof = [(-w, -drop), (-w * .8, -drop * .3), (-w * .4, 0), (w * .4, 0), (w * .8, -drop * .3), (w, -drop)]
        V = [(c[0] + (R + d) * math.cos(a), c[1] + y, c[2] + (R + d) * math.sin(a)) for a in A for y, d in prof]; m = len(prof); F = []
        for i in range(n):
            for j in range(m - 1):
                q = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        F = np.array(F).reshape(-1, 3); UV = [(i / n, j / (m - 1)) for i in range(n + 1) for j in range(m)]
        P = np.array(V)[F[2]]; mid = P.mean(0) - np.asarray(c, float); mid[1] = 0
        if np.cross(P[1] - P[0], P[2] - P[0]) @ mid < 0: F = F[:, ::-1]
        s.add(mat, V, F, UV, smooth=True)
        V2 = [(c[0] + (R + d - .0025) * math.cos(a), c[1] + y * .97, c[2] + (R + d - .0025) * math.sin(a)) for a in A for y, d in prof]
        s.add(mat, V2, F[:, ::-1], UV, smooth=True)

    def path(s, mat, pts, r, n=10, bend=None, caps=True, steps=6):
        """꺾이는 곳을 둥글린 관. 단면 틀을 앞에서 뒤로 넘겨 비틀리지 않게 한다."""
        pts = [np.asarray(p, float) for p in pts]; bend = r * 2.2 if bend is None else bend
        line = [pts[0]]
        for a, b, c in zip(pts, pts[1:], pts[2:]):
            la, lc = np.linalg.norm(a - b), np.linalg.norm(c - b); k = min(bend, la * .48, lc * .48)
            p, q = b + (a - b) / la * k, b + (c - b) / lc * k
            line += [(1 - t) ** 2 * p + 2 * t * (1 - t) * b + t * t * q for t in np.linspace(0, 1, steps)]
        line.append(pts[-1]); L = np.array(line)
        T = np.gradient(L, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
        x = np.cross(T[0], [0, 0, 1.]) if abs(T[0][2]) < .9 else np.cross(T[0], [1., 0, 0]); x /= np.linalg.norm(x)
        w = np.linspace(0, 2 * math.pi, n + 1); V, UV, F = [], [], []; run = 0.
        for i, (p, t) in enumerate(zip(L, T)):
            x = x - t * (x @ t); x /= np.linalg.norm(x); y = np.cross(t, x)
            if i: run += np.linalg.norm(p - L[i - 1])
            for a in w:
                V.append(p + r * (math.cos(a) * x + math.sin(a) * y)); UV.append((a / 6.283, run))
        for i in range(len(L) - 1):
            for j in range(n):
                q = [i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j]
                F += [q[0], q[1], q[2], q[0], q[2], q[3]]
        s.add(mat, V, F, UV, smooth=True)
        if caps:
            for i, flip in ((0, True), (len(L) - 1, False)):
                o = len(V[0:0]); ringv = V[i * (n + 1):(i + 1) * (n + 1)]
                f = []
                for j in range(n): f += [0, j + 2, j + 1] if flip else [0, j + 1, j + 2]
                s.add(mat, [L[i]] + ringv, f, [(.5, .5)] * (n + 2))


def oval(c, u, v, a, b, n=24, e=2.4):
    """모서리가 조금 각진 타원 고리. u, v 는 두 축이다."""
    t = np.linspace(0, 2 * math.pi, n, endpoint=False); f = lambda q: np.sign(q) * np.abs(q) ** (2 / e)
    return np.asarray(c, float) + np.outer(f(np.cos(t)) * a, u) + np.outer(f(np.sin(t)) * b, v)


def noise(w, h, cell, rng):
    n = rng.random((max(2, h // cell + 1), max(2, w // cell + 1)))
    return np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255


def soft_columns(w, h, n, rng):
    return np.asarray(Image.fromarray((rng.random((5, n)) ** 3 * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255


def paint(base, seed=0, size=256, streak=.3, rust=0., dirt=.35, edge=.18, fade=.06):
    """햇볕에 바랜 도장. 위에서 흐른 물때, 아래쪽 흙먼지, 모서리의 녹을 넣는다."""
    rng = np.random.default_rng(seed); w = h = size
    c = np.array(hexc(base)) * 255
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(0, 1, w)[None, :]
    a = np.ones((h, w, 3)) * c
    a *= (1 - fade + 2 * fade * (.6 * noise(w, h, 64, rng) + .4 * noise(w, h, 9, rng)))[..., None]
    a *= (1 + (rng.random((h, w)) - .5) * .022)[..., None]
    # 물때: 세로로 길게 늘인 잡음
    s = .7 * soft_columns(w, h, w // 14, rng) + .3 * soft_columns(w, h, w // 4, rng)
    s = s * (.35 + .65 * np.exp(-y * 1.6)) * streak
    a = a * (1 - s[..., None]) + np.array([96, 90, 76]) * s[..., None]
    d = np.clip((y - .72) / .28, 0, 1) ** 1.6 * (.45 + .8 * noise(w, h, 22, rng)) * dirt
    a = a * (1 - d[..., None]) + np.array([104, 93, 74]) * d[..., None]
    e = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    a *= (1 - edge * np.exp(-e * 34))[..., None]
    if rust:
        # 가장자리와 아래에서 번지는 녹. 잔 알갱이를 섞고 밑으로 녹물을 흘린다.
        n = .40 * noise(w, h, 40, rng) + .25 * noise(w, h, 13, rng) + .20 * noise(w, h, 5, rng) + .15 * rng.random((h, w))
        m = np.clip((n - (.86 - .20 * rust - .30 * np.exp(-e * 22) - .10 * y ** 3)) * 11, 0, 1)
        run = np.zeros_like(m); acc = np.zeros(w)
        for i in range(h):
            acc = np.maximum(acc * (1 - 9. / h), m[i]); run[i] = acc
        stain = np.clip(run - m, 0, 1) * .34 * noise(w, h, 5, rng)
        a = a * (1 - stain[..., None]) + np.array([128, 88, 55]) * stain[..., None]
        r = np.array([92, 58, 40]) * (.70 + .6 * noise(w, h, 4, rng))[..., None]
        m = m * .92
        a = a * (1 - m[..., None]) + r * m[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def supersample(size, draw, k=3):
    im = Image.new("RGB", (size[0] * k, size[1] * k)); draw(ImageDraw.Draw(im), k)
    return im.resize(size, Image.LANCZOS)


def sticker(w, h, seed=0, head="#3b5f66", warn=False):
    """읽히지 않을 만큼 작은 사양표. 실제 회사 이름은 넣지 않는다."""
    rng = np.random.default_rng(seed)
    def go(d, k):
        d.rectangle([0, 0, w * k, h * k], fill="#dcdacf"); d.rectangle([0, 0, w * k, h * k * .2], fill="#c9a62a" if warn else head)
        for i in range(6):
            yy = h * k * (.29 + .115 * i); x = w * k * .06
            d.line([(w * k * .04, yy + h * k * .085), (w * k * .96, yy + h * k * .085)], fill="#aaa89f", width=k)
            while x < w * k * .85:
                L = rng.uniform(.03, .13) * w * k
                if rng.random() < .75: d.rectangle([x, yy, x + L, yy + h * k * .045], fill="#5b5d5c")
                x += L + w * k * .03
    return supersample((w, h), go)
