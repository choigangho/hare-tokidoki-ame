"""점토처럼 빚는 모양. 거리값(SDF)을 덧붙이고 파내어 덩어리를 만들고 겉면을 뽑아 art/이름.clay 로 남긴다. 게임에서는 Clay.gd 가 읽는다.
    f = Field(아래끝, 위끝, 칸크기); f.ball(가운데, 반지름 셋); f.limb([점...], [굵기...]); f.groove([점...], 굵기); f.save([...])
자리는 미터이고 y 가 위다. 점마다 그늘(움푹한 곳), 볼록한 정도, 재료 번호를 함께 남긴다."""
import numpy as np
from brush import ART

A = lambda *v: np.array(v, np.float32)


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def spin(yaw=0., pitch=0., roll=0.):
    """yaw 는 y축, pitch 는 z축, roll 은 x축 둘레. 도(度)"""
    y, p, r = np.radians([yaw, pitch, roll]); c, s = np.cos, np.sin
    return (np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[c(p), -s(p), 0], [s(p), c(p), 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, c(r), -s(r)], [0, s(r), c(r)]])).astype(np.float32)


class Field:
    def __init__(self, low, high, step):
        self.low, self.step = A(*low), step; self.n = np.ceil((A(*high) - self.low) / step).astype(int) + 1
        self.d = np.full(self.n, .2, np.float32); self.kind = np.zeros(self.n, np.uint8); self.now = 0; self.lit = -1; self.ink = None
        # ink: 먹처럼 어둡게 찍을 자리(눈, 입)의 진하기 0~1. lit: 깊은 틈이 먹으로 잘못 읽히지 않게 할 재료

    def patch(self, a, b):
        i = np.clip(np.floor((a - self.low) / self.step).astype(int), 0, self.n); j = np.clip(np.ceil((b - self.low) / self.step).astype(int) + 1, 0, self.n)
        s = tuple(slice(p, max(p, q)) for p, q in zip(i, j))
        g = np.meshgrid(*[self.low[k] + np.arange(s[k].start, s[k].stop, dtype=np.float32) * self.step for k in range(3)], indexing="ij", sparse=True)
        return s, g

    def lay(self, a, b, fn, k=0., cut=False):
        pad = .05 + k; s, g = self.patch(A(*a) - pad, A(*b) + pad)
        if 0 in self.d[s].shape: return
        e = fn(*g).astype(np.float32); d = self.d[s]
        if cut: self.d[s] = -smin(-d, e, k)
        else:
            self.kind[s] = np.where(e < d, self.now, self.kind[s]); self.d[s] = smin(d, e, k)

    def ball(self, c, r, k=.03, turn=None, cut=False):
        c, r = A(*c), A(*r); R = np.eye(3, dtype=np.float32) if turn is None else turn
        def fn(x, y, z):
            p = [R[0, i] * (x - c[0]) + R[1, i] * (y - c[1]) + R[2, i] * (z - c[2]) for i in range(3)]
            k0 = np.sqrt(sum((q / w) ** 2 for q, w in zip(p, r))); k1 = np.sqrt(sum((q / w ** 2) ** 2 for q, w in zip(p, r))); return k0 * (k0 - 1) / np.maximum(k1, 1e-5)
        m = r.max(); self.lay(c - m, c + m, fn, k, cut)

    def box(self, c, half, soft=.01, k=0., turn=None, cut=False, bend=None):
        c, half = A(*c), A(*half); R = np.eye(3, dtype=np.float32) if turn is None else turn
        def fn(x, y, z):
            p = [R[0, i] * (x - c[0]) + R[1, i] * (y - c[1]) + R[2, i] * (z - c[2]) for i in range(3)]
            if bend: p = bend(*p)
            q = [np.abs(v) - h + soft for v, h in zip(p, half)]
            return np.sqrt(sum(np.maximum(v, 0) ** 2 for v in q)) + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - soft
        m = np.abs(R) @ half; self.lay(c - m, c + m, fn, k, cut)

    def limb(self, pts, r, k=.02, cut=False, flat=(1., 1., 1.)):
        """굵기가 변하는 줄기. flat 은 축마다 납작한 정도(1보다 크면 그쪽으로 얇다)"""
        pts = [A(*p) for p in pts]; r = np.broadcast_to(r, len(pts)); w = A(*flat); lo, hi = np.min(pts, 0) - max(r), np.max(pts, 0) + max(r)
        def fn(x, y, z):
            best = None
            for a, b, ra, rb in zip(pts, pts[1:], r, r[1:]):
                u = (b - a) * w; q = [(x - a[0]) * w[0], (y - a[1]) * w[1], (z - a[2]) * w[2]]; t = np.clip(sum(v * m for v, m in zip(q, u)) / max(float(u @ u), 1e-9), 0, 1)
                e = np.sqrt(sum((v - m * t) ** 2 for v, m in zip(q, u))) - (ra + (rb - ra) * t); best = e if best is None else smin(best, e, .012)
            return best / w.max()
        self.lay(lo, hi, fn, k, cut)

    def touch(self, p):
        """점들을 겉면으로 옮긴다"""
        for _ in range(4):
            e = self.look(p); g = np.stack([self.look(p + A(*(np.eye(3)[k] * .008))) - self.look(p - A(*(np.eye(3)[k] * .008))) for k in range(3)], 1); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6); p = (p - g * np.clip(e, -.05, .05)[:, None] * .9).astype(np.float32)
        return p

    def folds(self, a, b, n=1, amp=.010, wide=.014, dice=None):
        """천의 주름. 두 줄 a 와 b 사이를 n 갈래로 채운다. 줄은 골이 되고 양옆은 부풀며, 끝으로 갈수록 스러진다"""
        a, b = np.array(smooth(a, 17), np.float32), np.array(smooth(b if b is not None else a, 17), np.float32); dice = dice or np.random.default_rng(n + int(abs(a[0, 0]) * 1e4))
        a, b = self.touch(a), self.touch(b)
        for i in range(n):
            u = (i + .5 * (n == 1)) / max(n - 1, 1) + (dice.uniform(-.25, .25) / max(n - 1, 1) if n > 2 else 0); m = a + (b - a) * u; w = wide * dice.uniform(.8, 1.25) if n > 1 else wide; h = amp * dice.uniform(.65, 1.2) if n > 1 else amp
            m = self.touch(m)
            if n > 2: m = m[int(dice.integers(0, 4)):17 - int(dice.integers(0, 4))]
            pad = w * 4; g_, g = self.patch(m.min(0) - pad, m.max(0) + pad)
            if 0 in self.d[g_].shape: continue
            best = None
            for k, (p, q) in enumerate(zip(m, m[1:])):
                e = q - p; v = [g[j] - p[j] for j in range(3)]; t = np.clip(sum(x * y for x, y in zip(v, e)) / max(float(e @ e), 1e-9), 0, 1); s2 = sum((x - y * t) ** 2 for x, y in zip(v, e)); r = (k + t) / (len(m) - 1)
                if best is None: best, at = s2, np.broadcast_to(r, s2.shape).copy()
                else: hit = s2 < best; best = np.where(hit, s2, best); at = np.where(hit, r, at)
            self.d[g_] += h * np.sin(np.pi * np.clip(at * .86 + .10, 0, 1)) ** .7 * (np.exp(-best / w ** 2) - .55 * np.exp(-best / (2.2 * w) ** 2))

    def groove(self, pts, r, k=.02): self.limb(smooth(pts), r if np.isscalar(r) else np.interp(np.linspace(0, 1, 13), np.linspace(0, 1, len(r)), r), k, cut=True)

    def ridge(self, pts, r, k=.02): self.limb(smooth(pts), r if np.isscalar(r) else np.interp(np.linspace(0, 1, 13), np.linspace(0, 1, len(r)), r), k)

    def slab(self, poly, z0, z1, soft=.03, k=.03, taper=None):
        """옆모습(x, y)을 z 로 밀어낸 덩어리"""
        poly = np.array(poly, np.float32); lo, hi = A(*poly.min(0), z0), A(*poly.max(0), z1)
        def fn(x, y, z):
            d = np.full(np.broadcast(x, y).shape, 9., np.float32); inside = np.zeros(d.shape, bool)
            for a, b in zip(poly, np.roll(poly, -1, 0)):
                e = b - a; t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1); d = np.minimum(d, np.hypot(x - a[0] - e[0] * t, y - a[1] - e[1] * t))
                if e[1]: inside ^= ((y >= a[1]) != (y >= b[1])) & (x < a[0] + (y - a[1]) * e[0] / e[1])
            d = np.where(inside, -d, d) + soft; h = (z1 - z0) / 2 - (taper(x, y) if taper else 0.); q = np.abs(z - (z0 + z1) / 2) - h + soft
            return np.minimum(np.maximum(d, q), 0) + np.sqrt(np.maximum(d, 0) ** 2 + np.maximum(q, 0) ** 2) - soft
        self.lay(lo, hi, fn, k)

    def look(self, p):
        """어디서나 거리값을 읽는다(칸 사이는 잇는다)"""
        q = np.clip((p - self.low) / self.step, 0, self.n - 1.001); i = q.astype(int); f = q - i; out = 0.
        for c in range(8):
            o = np.array([c & 1, c >> 1 & 1, c >> 2]); w = np.prod(np.where(o, f, 1 - f), -1); out = out + w * self.d[tuple((i + o).T)]
        return out

    def mesh(self):
        """겉면. 칸마다 점 하나를 두고 이웃 칸끼리 잇는다"""
        d = self.d; s = d < 0; n = np.array(d.shape) - 1; near = np.zeros(n, np.int8)
        for c in range(8): o = (c & 1, c >> 1 & 1, c >> 2); near += s[tuple(slice(k, k + m) for k, m in zip(o, n))]
        cells = np.argwhere((near > 0) & (near < 8)); num = np.full(n, -1); num[tuple(cells.T)] = np.arange(len(cells)); total = np.zeros((len(cells), 3)); count = np.zeros(len(cells))
        for axis in range(3):
            for c in range(4):
                o = np.insert([c & 1, c >> 1], axis, 0); e = np.eye(3, dtype=int)[axis]; a = d[tuple((cells + o).T)]; b = d[tuple((cells + o + e).T)]; hit = (a < 0) != (b < 0)
                t = np.where(hit, a / np.where(hit, a - b, 1), 0); total += np.where(hit[:, None], o + e * t[:, None], 0); count += hit
        at = (self.low + (cells + total / count[:, None]) * self.step).astype(np.float32); faces = []
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3; a = s[tuple(slice(1, n[k]) if k != axis else slice(0, n[k]) for k in range(3))]; b = s[tuple(slice(1, n[k]) if k != axis else slice(1, n[k] + 1) for k in range(3))]
            for flip in (False, True):
                q = np.argwhere(~a & b if flip else a & ~b); q[:, u] += 1; q[:, v] += 1; eu, ev = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[v]
                r = [num[tuple(c.T)] for c in (q - eu - ev, q - ev, q, q - eu)]; faces.append(np.stack(r[::-1] if not flip else r, 1))
        f = np.concatenate(faces); h = self.step
        nrm = np.stack([self.look(at + A(*(np.eye(3)[k] * h))) - self.look(at - A(*(np.eye(3)[k] * h))) for k in range(3)], 1); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-6)
        open_ = sum(np.clip(self.look(at + nrm * r) / r, 0, 1) for r in (.012, .03, .07, .13)) / 4; curve = lambda q: (self.look(at + nrm * q) + self.look(at - nrm * q)) / (2 * q); bump = np.clip(.5 + .5 * curve(.012) + .8 * curve(.030), 0, 1)      # 가는 골과 넓은 주름을 함께 잰다
        i = np.clip(np.round((at - nrm * h * .8 - self.low) / h).astype(int), 0, np.array(d.shape) - 1); open_ = np.where(self.kind[tuple(i.T)] == self.lit, np.maximum(open_, .5), open_); open_ = open_ if self.ink is None else open_ * (1 - self.ink[tuple(i.T)]); return at, nrm, np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]]), np.stack([open_, bump, self.kind[tuple(i.T)] / 255.], 1)


def smooth(pts, n=13):
    """점들을 지나는 매끄러운 줄"""
    p = np.array(pts, float)
    if len(p) == 2: return [p[0] + (p[1] - p[0]) * t for t in np.linspace(0, 1, n)]
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for t in np.linspace(0, len(p) - 3 - 1e-6, n):
        i = int(t); t -= i; a, b, c, d = p[i:i + 4]; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def join(parts):
    n = 0; out = [[], [], [], []]
    for a in parts:
        for k in range(4): out[k].append(a[k] + n if k == 2 else a[k])
        n += len(a[0])
    return [np.concatenate(v) for v in out]


def save(name, m):
    at, nrm, f, c = m; col = np.concatenate([np.clip(c, 0, 1), np.ones((len(c), 1))], 1)
    (ART / f"{name}.clay").write_bytes(np.array([len(at), f.size], "<i4").tobytes() + at.astype("<f4").tobytes() + nrm.astype("<f4").tobytes() + col.astype("<f4").tobytes() + f.astype("<i4").tobytes())
    print(name, len(at), "점", len(f), "면")
