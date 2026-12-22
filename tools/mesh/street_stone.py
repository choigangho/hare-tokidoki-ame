"""돌 재질과 덩어리 조각. 부드럽게 붙인 둥근 덩어리를 면으로 바꾸고, 돌결을 세 방향에서 입힌다."""
import math
import numpy as np
from PIL import Image


def tiled(size, cell, rng):
    """가장자리가 이어지는 잡음."""
    k = max(3, size // cell); n = np.pad(rng.random((k, k)), 2, mode='wrap'); u = size / k; m = round(size + 4 * u); im = Image.fromarray((n * 255).astype(np.uint8)).resize((m, m), Image.BICUBIC); o = round(2 * u); return np.asarray(im, float)[o:o + size, o:o + size] / 255


def stone_skin(tone, seed, size=512, moss=.25, speck=.10):
    """화강암 알갱이와 옅은 이끼. 되풀이해도 이은 금이 보이지 않는다."""
    rng = np.random.default_rng(seed); c = np.array([int(tone[i:i + 2], 16) for i in (1, 3, 5)], float); t = lambda q: tiled(size, q, rng); a = np.ones((size, size, 3)) * c
    a *= (.90 + .20 * (.5 * t(170) + .3 * t(50) + .2 * t(12)))[..., None]; g = .6 * rng.random((size, size)) + .4 * t(3); a *= (1 + np.where(g > .74, speck, np.where(g < .24, -speck * 1.5, 0)))[..., None]
    # 비가 고이는 자리의 검은 때, 이끼, 흰 지의류 점. 경계를 잔 잡음으로 흐린다.
    for col, k, lo, big, soft in (((70, 69, 62), .30, .50, 130, 2.2), ((92, 98, 70), moss * .8, .54, 100, 2.6), ((168, 167, 154), moss * .7, .66, 22, 6.)):
        m = np.clip((.55 * t(big) + .25 * t(big // 4) + .20 * t(5) - lo) * soft, 0, 1)[..., None] * min(.7, k * 1.6); a = a * (1 - m) + np.array(col, float) * m
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def wrap(p, mat, scale=.8):
    """면이 향한 쪽에 따라 그림을 위·옆·앞에서 입힌다. 모든 조각을 넣은 뒤 한 번 부른다."""
    Ps, Fs, UVs, rest = p.parts[mat]
    P = np.concatenate([np.asarray(v)[np.asarray(f).ravel()] for v, f in split(Ps, Fs)]); T = P.reshape(-1, 3, 3); n = np.abs(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])); k = np.repeat(n.argmax(1), 3); uv = np.where((k == 0)[:, None], P[:, [1, 2]], np.where((k == 1)[:, None], P[:, [0, 2]], P[:, [0, 1]])) / scale
    p.parts[mat][0][:] = [P]; p.parts[mat][1][:] = [np.arange(len(P)).reshape(-1, 3)]; p.parts[mat][2][:] = [uv * (1, -1)]


def split(Ps, Fs):
    """parts 의 면 번호는 앞 조각의 점 개수만큼 밀려 있다."""
    o = 0
    for v, f in zip(Ps, Fs): yield v, np.asarray(f) - o; o += len(v)


# ---------------------------------------------------------------- 덩어리
def ball(c, r):
    """타원체. r 은 숫자 하나 또는 세 축 반지름."""
    r = np.ones(3) * r; c = np.asarray(c, float)
    def f(P): q = (P - c) / r; k = np.linalg.norm(q, axis=-1); g = np.linalg.norm(q / r, axis=-1); return np.where(g > 1e-6, k * (k - 1) / np.maximum(g, 1e-6), -r.min())
    return f


def rod(a, b, ra, rb=None):
    a, b = np.asarray(a, float), np.asarray(b, float); rb = ra if rb is None else rb; d = b - a; L = d @ d
    def f(P): t = np.clip(((P - a) @ d) / L, 0, 1); return np.linalg.norm(P - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    return f


def turned(f, deg, about):
    """세로축으로 돌린 덩어리."""
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); o = np.asarray(about, float)
    def g(P): q = P - o; return f(np.stack([q[..., 0] * c + q[..., 1] * s, -q[..., 0] * s + q[..., 1] * c, q[..., 2]], -1) + o)
    return g


def blend(parts, k):
    """부드럽게 붙이기."""
    def f(P):
        d = parts[0](P)
        for q in parts[1:]: e = q(P); h = np.clip(.5 + .5 * (d - e) / k, 0, 1); d = d * (1 - h) + e * h - k * h * (1 - h)
        return d
    return f


def cut(a, b): return lambda P: np.maximum(a(P), -b(P))


def carve(p, mat, f, lo, hi, step):
    """거리 함수의 겉면을 그물로 만든다(surface nets). 칸마다 점 하나를 겉면에 맞춘다."""
    lo, hi = np.asarray(lo, float), np.asarray(hi, float); n = np.ceil((hi - lo) / step).astype(int) + 1; G = np.stack(np.meshgrid(*[lo[i] + step * np.arange(n[i]) for i in range(3)], indexing='ij'), -1); D = f(G); I = D < 0
    m = n - 1; S = np.zeros((*m, 3)); C = np.zeros(m); idx = np.stack(np.meshgrid(*[np.arange(k) for k in m], indexing='ij'), -1).astype(float); corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]; at = lambda A, c: A[c[0]:c[0] + m[0], c[1]:c[1] + m[1], c[2]:c[2] + m[2]]
    for a in corner:
        for ax in range(3):
            if a[ax]: continue
            b = list(a); b[ax] = 1; da, db = at(D, a), at(D, b); x = at(I, a) != at(I, b); t = np.where(x, da / np.where(np.abs(da - db) < 1e-9, 1e-9, da - db), 0); q = np.zeros((*m, 3)); q[:] = a; q[..., ax] += t; S += q * x[..., None]; C += x
    on = C > 0; num = -np.ones(m, int); num[on] = np.arange(on.sum()); V = lo + step * (idx[on] + S[on] / C[on][:, None]); F = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3; e = np.zeros(3, int); e[ax] = 1; a = I[tuple(slice(0, n[i] - e[i]) for i in range(3))]; b = I[tuple(slice(e[i], n[i]) for i in range(3))]; w = np.argwhere(a != b); w = w[(w[:, u] > 0) & (w[:, v] > 0) & (w[:, u] < n[u] - 1) & (w[:, v] < n[v] - 1)]; inside = a[tuple(w.T)]
        def cell(du, dv): q = w.copy(); q[:, u] -= du; q[:, v] -= dv; return num[tuple(q.T)]
        q = np.stack([cell(1, 1), cell(0, 1), cell(0, 0), cell(1, 0)], 1); q[~inside] = q[~inside][:, ::-1]; F.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    p.add(mat, V, np.concatenate(F), np.zeros((len(V), 2)), smooth=True)
