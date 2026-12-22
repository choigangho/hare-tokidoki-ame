"""뼈대에 붙은 덩어리를 부드럽게 이어 한 겹 살갗을 만드는 도구(numpy 만 씀).

좌표: x 앞, y 위, z 오른쪽, 단위 m. 덩어리는 저마다 뼈 하나에 붙어 있어 자세를 바꾼 몸도 같은 식으로 다시 잴 수 있다.
"""
import numpy as np


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def frame(forward, up=(0, 1, 0)):
    """열이 (앞, 위, 오른쪽)인 회전."""
    f = unit(forward)
    r = unit(np.cross(f, up))
    return np.stack([f, np.cross(r, f), r], 1)


class Blob:
    """둥근 원뿔(a→b, 반지름 ra→rb) 또는 타원체. squash 는 자기 축에서 눌린 비율."""
    def __init__(s, bone, a, b=None, ra=.01, rb=None, k=.01, radii=None, axes=None, squash=(1, 1, 1), op='add', group=0, weight=1.):
        s.bone, s.k, s.op, s.group, s.weight = bone, k, op, group, weight
        s.a = np.asarray(a, float)
        s.b = s.a if b is None else np.asarray(b, float)
        s.ra, s.rb = ra, ra if rb is None else rb
        s.radii = None if radii is None else np.asarray(radii, float)
        s.axes = np.eye(3) if axes is None else np.asarray(axes, float)
        s.squash = np.asarray(squash, float)
        s.bound()

    def bound(s):
        r = (s.radii.max() if s.radii is not None else max(s.ra, s.rb)*s.squash.max())
        s.lo, s.hi = np.minimum(s.a, s.b)-r, np.maximum(s.a, s.b)+r

    def grow(s, move, size):
        """통째로 옮기고 키운다. move 는 점을 옮기는 함수, size 는 배율(축마다 달라도 된다)."""
        each = np.broadcast_to(np.asarray(size, float), 3)
        mean = each.mean()
        s.a, s.b, s.k = move(s.a), move(s.b), s.k*mean
        s.ra, s.rb = s.ra*mean, s.rb*mean
        s.radii = None if s.radii is None else s.radii*(each if np.allclose(s.axes, np.eye(3)) else mean)
        s.bound()

    def dist(s, p):
        q = (p-s.a) @ s.axes
        if s.radii is not None:
            k0 = np.linalg.norm(q/s.radii, axis=-1)
            k1 = np.linalg.norm(q/s.radii**2, axis=-1)
            return np.where(k0 < 1e-6, -s.radii.min(), k0*(k0-1)/np.maximum(k1, 1e-9))
        q = q/s.squash
        c = ((s.b-s.a) @ s.axes)/s.squash
        L = np.linalg.norm(c)
        if L < 1e-9:
            return (np.linalg.norm(q, axis=-1)-s.ra)*s.squash.min()
        u = c/L
        y = q @ u
        x = np.linalg.norm(q-y[..., None]*u, axis=-1)
        sl = np.clip((s.ra-s.rb)/L, -.999, .999)
        ca = np.sqrt(1-sl*sl)
        t = np.clip((y+x*sl/ca)/L, 0, 1)      # 옆면에 수직으로 만나는 축 위 자리
        return (np.hypot(x, y-t*L)-(s.ra+(s.rb-s.ra)*t))*s.squash.min()


class Sculpt:
    def __init__(s):
        s.blobs = []
        s.pair = {}       # 묶음끼리 이을 때의 부드러움

    def add(s, *a, **k):
        s.blobs.append(Blob(*a, **k))

    def _merge(s, get, shape):
        groups = {}
        for i, b in enumerate(s.blobs):
            if b.op != 'add':
                continue
            d, sl = get(b)
            g = groups.setdefault(b.group, np.full(shape, 1., np.float32))
            g[sl] = smin(g[sl], d, b.k)
        out = None
        for key in sorted(groups):
            out = groups[key] if out is None else smin(out, groups[key], s.pair.get(key, .012))
        for b in s.blobs:
            if b.op == 'cut':
                d, sl = get(b)
                out[sl] = -smin(-out[sl], d, b.k)
        return out

    def field(s, xs, ys, zs):
        shape = (len(xs), len(ys), len(zs))

        def get(b):
            m = .05
            ii = [slice(np.searchsorted(ax, lo-m), np.searchsorted(ax, hi+m)) for ax, lo, hi in zip((xs, ys, zs), b.lo, b.hi)]
            g = np.stack(np.meshgrid(xs[ii[0]], ys[ii[1]], zs[ii[2]], indexing='ij'), -1)
            return b.dist(g).astype(np.float32), tuple(ii)
        return s._merge(get, shape)

    def at(s, p, pose=None):
        """점들에서 잰 거리. pose[뼈] = (회전, 이동): 처음 자세 → 바꾼 자세."""
        def get(b):
            if pose is None:
                q = p
            else:
                R, t = pose[b.bone]
                q = (p-t) @ R
            return b.dist(q), slice(None)
        return s._merge(get, (len(p),)).astype(float)

    def grad(s, p, pose=None, e=3e-4):
        T = e*np.array([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]])
        g = sum(np.outer(s.at(p+t, pose), t) for t in T)/(4*e*e)
        return g


def surface(sculpt, xs, ys, zs, steps=3):
    """고르지 않은 격자에서 겉면을 뽑는다. 격자가 촘촘한 곳(얼굴·발)은 살갗도 촘촘하다."""
    F = sculpt.field(xs, ys, zs)
    I = F < 0
    n = np.array(F.shape)
    acc = np.zeros(tuple(n-1)+(3,), np.float32)
    cnt = np.zeros(tuple(n-1), np.int16)
    axes = (xs, ys, zs)
    edges = []
    for ax in range(3):
        lo = [slice(None)]*3
        hi = [slice(None)]*3
        lo[ax], hi[ax] = slice(0, -1), slice(1, None)
        e = np.argwhere(I[tuple(lo)] != I[tuple(hi)])
        o = [(ax+1) % 3, (ax+2) % 3]
        e = e[(e[:, o[0]] > 0) & (e[:, o[1]] > 0) & (e[:, o[0]] < n[o[0]]-1) & (e[:, o[1]] < n[o[1]]-1)]
        e2 = e.copy()
        e2[:, ax] += 1
        fa, fb = F[tuple(e.T)], F[tuple(e2.T)]
        t = fa/(fa-fb)
        P = np.stack([axes[k][e[:, k]] for k in range(3)], 1).astype(float)
        P[:, ax] += t*(axes[ax][e2[:, ax]]-axes[ax][e[:, ax]])
        ring = []
        for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
            c = e.copy()
            c[:, o[0]] -= du
            c[:, o[1]] -= dv
            np.add.at(acc, tuple(c.T), P)
            np.add.at(cnt, tuple(c.T), 1)
            ring.append(c)
        edges.append((ring, fa < 0))
    ids = np.full(cnt.shape, -1)
    live = cnt > 0
    ids[live] = np.arange(live.sum())
    V = (acc[live]/cnt[live][:, None]).astype(float)
    T = []
    for ring, out in edges:
        q = np.stack([ids[tuple(c.T)] for c in ring], 1)
        q[~out] = q[~out][:, ::-1]
        T += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    T = np.concatenate(T)
    V = settle(sculpt, V, steps=steps)
    return keep_largest(V, T)


def settle(sculpt, V, pose=None, steps=3, limit=.004):
    for _ in range(steps):
        d = sculpt.at(V, pose)
        g = sculpt.grad(V, pose)
        step = d[:, None]*g/np.maximum((g*g).sum(1, keepdims=True), .2)
        L = np.linalg.norm(step, axis=1, keepdims=True)
        V = V-step*np.minimum(1, limit/np.maximum(L, 1e-9))
    return V


def keep_largest(V, T):
    lab = np.arange(len(V))
    while True:
        m = lab[T].min(1)
        new = lab.copy()
        for k in range(3):
            np.minimum.at(new, T[:, k], m)
        new = new[new]
        if (new == lab).all():
            break
        lab = new
    big = np.bincount(lab).argmax()
    keep = lab == big
    ids = np.cumsum(keep)-1
    return V[keep], ids[T[keep[T].all(1)]]


def normals(V, T):
    fn = np.cross(V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]])
    N = np.stack([sum(np.bincount(T[:, k], fn[:, c], len(V)) for k in range(3)) for c in range(3)], 1)
    return unit(N)


def edges_of(T):
    e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    return np.unique(np.sort(e, 1), axis=0)


def smooth(X, E, n, rate=.5):
    deg = np.bincount(E.ravel(), minlength=len(X)).astype(float)
    for _ in range(n):
        S = np.stack([np.bincount(E[:, 0], X[E[:, 1], c], len(X))+np.bincount(E[:, 1], X[E[:, 0], c], len(X)) for c in range(X.shape[1])], 1)
        X = X+rate*(S/deg[:, None]-X)
    return X


def skin(sculpt, V, T, bones, reach=.006, rounds=10):
    """가까운 덩어리의 뼈를 따르게 하고, 살갗을 따라 번지게 해 관절이 부드럽게 접히도록 한다."""
    W = np.zeros((len(V), len(bones)))
    D = np.full_like(W, 9.)
    for b in sculpt.blobs:
        if b.op == 'add' and b.weight > 0:
            j = bones.index(b.bone)
            D[:, j] = np.minimum(D[:, j], b.dist(V)/b.weight+getattr(b, 'shy', 0))   # shy: 이웃 뼈에 살을 양보하는 거리
    best = D.min(1, keepdims=True)
    W = np.exp(-((D-best)/reach)**2*2)
    W /= W.sum(1, keepdims=True)
    W = smooth(W, edges_of(T), rounds)
    top = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, top, 1)
    w[w < .01] = 0
    return top, w/w.sum(1, keepdims=True)


def spaced(marks):
    """[(자리, 그 뒤의 간격), ...] → 간격이 천천히 바뀌는 눈금."""
    at, out = marks[0][0], [marks[0][0]]
    X = [m[0] for m in marks]
    S = [m[1] for m in marks]
    while at < X[-1]:
        at += float(np.interp(at, X, S))
        out.append(at)
    return np.array(out)
