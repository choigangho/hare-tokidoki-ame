"""거리 함수로 빚는 작은 도구. p 는 (n,3) 점, 돌려주는 값은 겉면까지의 거리(m)다."""
import numpy as np
from skimage.measure import marching_cubes

def V(*a):
    return np.array(a, np.float32)

def ball(p, c, r):
    return np.linalg.norm(p - V(*c), axis=1) - r

def egg(p, c, r):
    q = p - V(*c)
    r = V(*r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)

def rod(p, a, b, ra, rb=None):
    """양 끝 굵기가 다른 둥근 막대"""
    a, b = V(*a), V(*b)
    rb = ra if rb is None else rb
    d = b - a
    t = np.clip((p - a) @ d / max(d @ d, 1e-9), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1) - (ra + (rb - ra) * t)

def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)

def cut(a, b, k=.004):
    return -join(-a, b, k)

def both(a, b, k=.004):
    return -join(-a, -b, k)

def mirror(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q

def turned(p, c, axis, angle):
    """c 를 중심으로 거꾸로 돌린 점"""
    q = p - V(*c)
    i, j = [(1, 2), (2, 0), (0, 1)]['xyz'.index(axis)]
    s, k = np.sin(-angle), np.cos(-angle)
    o = q.copy()
    o[:, i] = q[:, i] * k - q[:, j] * s
    o[:, j] = q[:, i] * s + q[:, j] * k
    return o + V(*c)

def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def _hash(i, seed):
    n = (i[:, 0] * 374761393 + i[:, 1] * 668265263 + i[:, 2] * 2147483647 + seed * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 32767.5 - 1

def noise(p, scale, seed=0):
    q = p / np.asarray(scale, np.float32)
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    out = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = (f[:, 0] if x else 1 - f[:, 0]) * (f[:, 1] if y else 1 - f[:, 1]) * (f[:, 2] if z else 1 - f[:, 2])
                out = out + w * _hash(i + np.array([x, y, z]), seed)
    return out

def mesh(f, low, high, size, keep=.4):
    """거리 함수 f 의 겉면을 칸 size 로 뽑는다. 겉면에서 먼 덩이는 건너뛴다."""
    low, high = V(*low), V(*high)
    n = np.ceil((high - low) / size).astype(int) + 1
    # 여덟 칸마다 먼저 재어 겉면이 지나지 않는 곳은 채우기만 한다.
    axes = [low[k] + np.arange(n[k]) * size for k in range(3)]
    field = np.empty(n, np.float32)
    B = 8
    coarse = np.stack(np.meshgrid(*[np.arange(0, n[k], B) for k in range(3)], indexing='ij'), -1).reshape(-1, 3)
    centre = low + (coarse + B / 2) * size
    d = f(centre.astype(np.float32))
    near = np.abs(d) < B * size * 1.6
    for c, dist in zip(coarse[~near], d[~near]):
        field[c[0]:c[0] + B, c[1]:c[1] + B, c[2]:c[2] + B] = dist
    off = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing='ij'), -1).reshape(-1, 3)
    hot = coarse[near]
    for s in range(0, len(hot), 1500):
        i = (hot[s:s + 1500, None] + off[None]).reshape(-1, 3)
        i = i[(i < n).all(1)]
        field[i[:, 0], i[:, 1], i[:, 2]] = f((low + i * size).astype(np.float32))
    v, t, nor, _ = marching_cubes(field, 0, spacing=(size,) * 3)
    v = (v + low).astype(np.float32)
    t = thin(v, t.astype(np.int64), int(len(t) * keep))
    used = np.unique(t)
    back = np.zeros(len(v), np.int64)
    back[used] = np.arange(len(used))
    v, t = v[used], back[t]
    # 바깥을 보는 방향으로 맞춘다.
    e = size * .7
    g = np.stack([f(v + V(*(e * (k == j) for j in range(3)))) - f(v - V(*(e * (k == j) for j in range(3)))) for k in range(3)], 1)
    g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    if (np.cross(b - a, c - a) * g[t[:, 0]]).sum() < 0:
        t = t[:, ::-1]
    return v, g.astype(np.float32), t.astype(np.uint32)

def thin(v, t, goal):
    """평평한 곳부터 모서리를 접어 면을 goal 개로 줄인다(이차 오차). 서로 닿지 않는 모서리를 한꺼번에 접는다."""
    n = len(v)
    p = v.astype(np.float64)
    def planes(t):
        c = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        size = np.linalg.norm(c, axis=1)
        return c / np.maximum(size, 1e-14)[:, None], size
    face, size = planes(t)
    d = -(face * p[t[:, 0]]).sum(1)
    q = np.concatenate([face, d[:, None]], 1)
    q = q[:, :, None] * q[:, None, :] * size[:, None, None]
    Q = np.zeros((n, 4, 4))
    for k in range(3):
        np.add.at(Q, t[:, k], q)
    dice = np.random.default_rng(1)
    for _ in range(60):
        if len(t) <= goal:
            break
        e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1)
        code, many = np.unique(e[:, 0] * n + e[:, 1], return_counts=True)
        e = np.stack([code // n, code % n], 1)
        rim = np.zeros(n, bool)
        rim[e[many == 1].ravel()] = True
        e = e[~(rim[e[:, 0]] | rim[e[:, 1]])]
        # 한 끝을 다른 끝이나 가운데로 옮긴다.
        s = Q[e[:, 0]] + Q[e[:, 1]]
        spots = np.stack([p[e[:, 0]], p[e[:, 1]], (p[e[:, 0]] + p[e[:, 1]]) / 2], 1)
        h = np.concatenate([spots, np.ones(spots.shape[:2] + (1,))], 2)
        cost = np.einsum('nki,nij,nkj->nk', h, s, h)
        best = cost.argmin(1)
        cost = cost[np.arange(len(e)), best] + 1e-13 * ((p[e[:, 0]] - p[e[:, 1]]) ** 2).sum(1)
        spot = spots[np.arange(len(e)), best]
        order = np.argsort(cost)[:max(200, int(len(e) * .30))]
        rank = np.full(len(e), len(e))
        rank[order] = dice.permutation(len(order))
        # 싼 모서리 가운데 둘레 두 칸 안에서 겹치지 않는 것만 고른다.
        low = np.full(n, len(e))
        np.minimum.at(low, e[:, 0], rank); np.minimum.at(low, e[:, 1], rank)
        ring = low.copy()
        for a, b in ((0, 1), (1, 2), (2, 0)):
            np.minimum.at(ring, t[:, a], low[t[:, b]]); np.minimum.at(ring, t[:, b], low[t[:, a]])
        pick = (rank < len(e)) & (ring[e[:, 0]] == rank) & (ring[e[:, 1]] == rank)
        pick = np.nonzero(pick)[0]
        pick = pick[np.argsort(rank[pick])][:max(1, (len(t) - goal) // 2 + 1)]
        if not len(pick):
            break
        to = np.arange(n)
        to[e[pick, 1]] = e[pick, 0]
        old = p.copy()
        before, _s = planes(t)
        p[e[pick, 0]] = spot[pick]
        moved = to[t]
        alive = (moved[:, 0] != moved[:, 1]) & (moved[:, 1] != moved[:, 2]) & (moved[:, 2] != moved[:, 0])
        after, wide = planes(moved)
        flipped = alive & (((before * after).sum(1) < .3) | (wide < 1e-12))
        if flipped.any():
            # 뒤집히는 면을 낳는 접기는 되돌린다.
            bad = np.zeros(n, bool)
            bad[moved[flipped].ravel()] = True
            undo = bad[e[pick, 0]]
            p[e[pick[undo], 0]] = old[e[pick[undo], 0]]
            to[e[pick[undo], 1]] = e[pick[undo], 1]
            pick = pick[~undo]
            moved = to[t]
            alive = (moved[:, 0] != moved[:, 1]) & (moved[:, 1] != moved[:, 2]) & (moved[:, 2] != moved[:, 0])
        Q[e[pick, 0]] += Q[e[pick, 1]]
        t = moved[alive]
    v[:] = p
    return t
