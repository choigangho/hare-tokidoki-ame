"""붓질 골목 시험: 모양을 모으는 연장. 좌표는 x 오른쪽, y 위, d 앞(게임에서는 z=-d)."""
import json, os
import numpy as np
from scipy.spatial import Voronoi
from shapely.geometry import Polygon, box as sbox

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "made")
rng = np.random.default_rng(7)

def lin(c):
    c = np.asarray(c, float)
    if c.max() > 1.0: c = c / 255.0
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)

def hexc(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)]) / 255.0
def unit(v):
    v = np.asarray(v, float); return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

class Bag:
    """한 재질의 삼각형 묶음. 색 a = 그늘(AO), uv2 = (붓 크기, 모서리 밝기)"""
    all = {}
    def __init__(s, name): s.h = []; s.p, s.n, s.c, s.u, s.w = [], [], [], [], []; s.name = name; Bag.all[name] = s
    hint = None     # (붓 방향, 길이 한도, 폭 한도): 붓자국을 얹을 때 씀
    def tris(s, p, n, c, uv=None, w=(1, 0), hint=None):
        p = np.asarray(p, float).reshape(-1, 3); k = len(p); g = hint or Bag.hint or ((0, 0, 0), 9., 9.)
        s.h.append(np.broadcast_to(np.r_[np.asarray(g[0], float), g[1], g[2]], (k//3, 5)))
        n = np.broadcast_to(np.asarray(n, float), (k, 3))
        c = np.asarray(c, float)
        if c.shape[-1] == 3: c = np.concatenate([np.broadcast_to(c, (k, 3)), np.ones((k, 1))], 1)
        c = np.broadcast_to(c, (k, 4))
        uv = np.zeros((k, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2)
        s.p.append(p); s.n.append(n); s.c.append(c); s.u.append(uv)
        s.w.append(np.broadcast_to(np.asarray(w, float), (k, 2)))
    def quad(s, a, b, c, d, n, col, ao=None, w=(1, 0), uv=None):
        idx = [0, 1, 2, 0, 2, 3]
        P = np.array([a, b, c, d], float)[idx]
        col = lin(col); ao = np.ones(4) if ao is None else np.asarray(ao, float)
        C = np.concatenate([np.tile(col, (6, 1)), ao[idx][:, None]], 1)
        U = np.array(uv if uv is not None else [[0, 0], [1, 0], [1, 1], [0, 1]], float)[idx]
        s.tris(P, unit(n), C, U, w)
    def grid(s, P, col, ao=None, w=(1, 0), N=None, edge=None, hint=None):
        """P: (a,b,3) 격자. 법선은 옆 점에서 구함. col: (3) 또는 (a,b,3), 이미 lin"""
        a, b, _ = P.shape
        if N is None:
            du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1); N = unit(np.cross(du, dv))
        col = np.broadcast_to(np.asarray(col, float), (a, b, 3))
        ao = np.ones((a, b)) if ao is None else np.broadcast_to(ao, (a, b))
        C = np.concatenate([col, ao[..., None]], -1)
        W = np.zeros((a, b, 2)); W[..., 0] = w[0]; W[..., 1] = w[1] if edge is None else edge
        i, j = np.meshgrid(range(a-1), range(b-1), indexing="ij"); i, j = i.ravel(), j.ravel()
        I = np.stack([i, i+1, i+1, i, i+1, i], 1).ravel(); J = np.stack([j, j, j+1, j, j+1, j+1], 1).ravel()
        s.tris(P[I, J], N[I, J], C[I, J], None, W[I, J], hint)
    def box(s, o, X, Y, Z, col, ch=.008, ao=(1, 1), w=(1, 0), hi=1.0):
        """o 가운데, X,Y,Z 반쪽 축. ch 모서리 깎기, ao=(아래,위)"""
        o, A = np.asarray(o, float), [np.asarray(v, float) for v in (X, Y, Z)]
        L = [np.linalg.norm(v) for v in A]; U = [v / max(l, 1e-9) for v, l in zip(A, L)]
        ch = min(ch, *(l * .6 for l in L)); col = lin(col)
        def V(k, sg):  # 면 k 쪽으로만 끝까지 나온 꼭짓점
            return o + sum(U[m] * sg[m] * (L[m] if m == k else L[m] - ch) for m in range(3))
        def put(P, n, e, fh=((0, 1, 0), .1, .008)):
            P = np.array(P); h = (P - o) @ U[1] / max(L[1], 1e-9) * .5 + .5
            C = np.concatenate([np.tile(col, (len(P), 1)), (ao[0] + (ao[1] - ao[0]) * h)[:, None]], 1)
            s.tris(P, unit(n), C, None, (w[0], e), fh)
        for k in range(3):
            a, b = [(1, 2), (0, 2), (0, 1)][k]
            for q in (-1, 1):
                sg = [[0]*3 for _ in range(4)]
                for t, (x, y) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]): sg[t][k] = q; sg[t][a] = x; sg[t][b] = y
                f = [V(k, g) for g in sg]; put([f[0], f[1], f[2], f[0], f[2], f[3]], U[k]*q, 0, Bag.hint or (U[a] if L[a] > L[b] else U[b], max(L[a], L[b])*2.05, min(L[a], L[b])*1.75))
        for k in range(3):       # 모서리 띠
            a, b = [(1, 2), (0, 2), (0, 1)][k]
            for x in (-1, 1):
                for y in (-1, 1):
                    g0 = [0]*3; g0[a] = x; g0[b] = y; g1 = list(g0); g0[k] = -1; g1[k] = 1
                    f = [V(a, g0), V(a, g1), V(b, g1), V(b, g0)]
                    put([f[0], f[1], f[2], f[0], f[2], f[3]], U[a]*x + U[b]*y, hi)
    def tube(s, path, r, col, n=8, w=(1, 0), ao=1.0, cap=False):
        path = np.asarray(path, float); r = np.broadcast_to(r, (len(path),))
        T = unit(np.gradient(path, axis=0)); up = np.array([0, 1., 0]) if abs(T[0, 1]) < .9 else np.array([1., 0, 0])
        A = unit(np.cross(T, up)); B = np.cross(T, A); t = np.linspace(0, 2*np.pi, n+1)
        N = A[:, None]*np.cos(t)[None, :, None] + B[:, None]*np.sin(t)[None, :, None]
        G = path[:, None] + N*r[:, None, None]
        for i in range(len(path)-1): s.grid(G[i:i+2], lin(col), ao, w, N=N[i:i+2], hint=(unit(path[i+1]-path[i]), float(np.linalg.norm(path[i+1]-path[i]))*1.0, float(np.mean(r))*2.1))
    def save(s):
        soften(s)
        a = [np.concatenate(v).astype("<f4") for v in (s.p, s.n, s.c, s.u, s.w)]
        for k in (0, 1): a[k] = a[k].copy(); a[k][:, 2] *= -1
        with open(f"{OUT}/{s.name}.bin", "wb") as f:
            for v in a: f.write(v.tobytes())
        return len(a[0])

def wobble(p):
    """반듯한 선을 손으로 그은 듯 천천히 흔듦(같은 자리는 같은 만큼 움직여 틈이 안 생김)"""
    d = np.linalg.norm(p-[0, 2, 1], axis=1, keepdims=True); a = np.clip(d*.0032, .006, .05)
    f = lambda s, k: np.sin(p@np.array(s)+k)
    return p+a*np.stack([f((2.1, 3.3, 1.7), .3)+.6*f((5.3, -4.1, 4.7), 1.), f((3.1, 1.3, 2.9), 2.)+.6*f((-4.9, 3.7, 5.9), .5), .6*f((2.7, 3.9, 1.1), 4.)], 1)

def soften(s, limit=.4):
    """긴 삼각형을 잘게 나눈 뒤 흔듦"""
    p, n, c, u, w = [np.concatenate(v).reshape(-1, 3, v[0].shape[-1]) for v in (s.p, s.n, s.c, s.u, s.w)]; h = np.concatenate(s.h); X = np.concatenate([p, n, c, u, w], -1)
    for _ in range(9):
        e = np.stack([np.linalg.norm(X[:, i, :3]-X[:, (i+1) % 3, :3], axis=1) for i in range(3)], 1); near = X[:, :, 2].min(1) < 14; m = (e.max(1) > limit) & near
        if not m.any(): break
        q = e[m].argmax(1); Y = X[m]; i = np.arange(len(Y)); a, b, d = Y[i, q], Y[i, (q+1) % 3], Y[i, (q+2) % 3]; o = (a+b)/2
        X = np.concatenate([X[~m], np.stack([a, o, d], 1), np.stack([o, b, d], 1)]); h = np.concatenate([h[~m], h[m], h[m]])
    X = X.reshape(-1, X.shape[-1])
    if s.name not in ("leaf", "wire"): X[:, :3] = wobble(X[:, :3])
    X[:, 3:6] = unit(X[:, 3:6]); s.p, s.n, s.c, s.u, s.w, s.h = [X[:, :3]], [X[:, 3:6]], [X[:, 6:10]], [X[:, 10:12]], [X[:, 12:14]], [h]

CAMS = np.array([[.42, 1.78, -2.6], [.46, 1.76, -1.2], [0, 2.5, 0], [.3, 2.05, -.2], [.5, 1.75, .8], [.56, 1.74, 2.], [.62, 1.72, 3.3]])
FOCUS = [((-1.3, 2.7, 4.0), 1.0), ((-.8, .5, 3.6), .8), ((-.9, 4.0, 5.0), .9), ((1.9, .3, 11.4), 1.3), ((2.3, 1.45, 3.1), .7)]
def strokes(s):
    """면마다 붓자국을 뿌림. 붓자국 하나는 한 점의 색과 빛만 가짐. 넓은 면은 큰 붓, 볼 곳만 잔붓"""
    P = np.concatenate(s.p).reshape(-1, 3, 3); N = np.concatenate(s.n).reshape(-1, 3, 3); C = np.concatenate(s.c).reshape(-1, 3, 4); W = np.concatenate(s.w).reshape(-1, 3, 2); H = np.concatenate(s.h)
    m = P.mean(1); n = unit(N.mean(1)); area = np.linalg.norm(np.cross(P[:, 1]-P[:, 0], P[:, 2]-P[:, 0]), axis=1)/2
    see = np.zeros(len(P), bool); dist = np.full(len(P), 1e9)
    for q in CAMS:
        v = m-q; d = np.linalg.norm(v, axis=1); ok = ((v*n).sum(1) < .05*d) & (v[:, 2] > .15*d) & (d > .25); see |= ok; dist = np.where(ok, np.minimum(dist, d), dist)
    out = []
    foc = np.max([np.clip(1.6-np.linalg.norm(m-np.array(c), axis=1)/r_, 0, 1) for c, r_ in FOCUS], 0)
    for name, size, asp, cover, lift in (("big", .125, .34, 2.1, .008), ("mid", .070, .32, 1.0, .015), ("fine", .040, .30, 1.0, .021)):
        z = np.clip(dist, 1.1, 400); L = np.minimum(size*z, H[:, 3]); B = np.minimum(size*asp*z, H[:, 4]); L = np.maximum(L, B*1.2)
        thin = H[:, 4]/(size*asp*z); cv = cover*(foc if name == "fine" else 1); num = np.where(see & (thin > .42), cv*area/(L*B*.62), 0); num = np.floor(num+rng.random(len(num))).astype(int); i = np.repeat(np.arange(len(P)), num); k = len(i)
        r1, r2 = np.sqrt(rng.random((k, 1))), rng.random((k, 1)); b = np.concatenate([1-r1, r1*(1-r2), r1*r2], 1)[..., None]
        p = (P[i]*b).sum(1); nn = unit((N[i]*b).sum(1)); c = (C[i]*b).sum(1); e = (W[i]*b).sum(1)[:, 1]
        t = H[i, :3]; none = np.linalg.norm(t, axis=1) < .1; f = np.where(np.abs(nn[:, 1:2]) > .75, [[.15, 0, 1.]], np.cross(nn, [0, 1, 0])+[0, .0, 0]); t = np.where(none[:, None], f, t)
        t = unit(t-nn*(t*nn).sum(1, keepdims=True)+1e-6); tight = np.clip(thin[i], .1, 1)[:, None]; a = rng.normal(0, .16, (k, 1))*np.where(tight < .99, tight*.35, 1); t = unit(t*np.cos(a)+np.cross(nn, t)*np.sin(a)); t *= rng.choice([-1, 1], (k, 1))
        l, w = np.minimum(L[i]*rng.uniform(.7, 1.3, k), H[i, 3]*.95), B[i]*rng.uniform(.75, 1.2, k)
        c = c.copy(); v = rng.normal(0, .045, (k, 1)); hue = rng.normal(0, .035, (k, 1)); c[:, :3] = c[:, :3]*(1+v)*(1+hue*[[1, .1, -1]]); hi = (e > .55) & (rng.random(k) < .5); c[hi, :3] = c[hi, :3]*1.22+.02
        out.append((p+nn*(lift*np.clip(dist[i], 1, 60)[:, None]*.17*rng.uniform(.6, 1.4, (k, 1))), nn, c, t, l, w)); print(name, k)
    p, nn, c, t, l, w = [np.concatenate(v) for v in zip(*out)]; k = len(p); var = rng.integers(0, 16, k)
    q = np.array([(0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)], float); R = lambda v: np.repeat(v, 6, 0)
    uv = np.tile(q, (k, 1)); uv[:, 0] += 2*R(var); sz = np.stack([R(l), R(w)], 1); tt = np.concatenate([R(t), np.ones((k*6, 1))], 1); pp, n3 = R(p), R(nn)
    for a_ in (pp, n3, tt): a_[:, 2] *= -1
    with open(f"{OUT}/stroke.bin", "wb") as f:
        for v in (pp, n3, R(c), uv, sz, tt): f.write(v.astype("<f4").tobytes())
    return k*6

def save_all():
    os.makedirs(OUT, exist_ok=True)
    m = {k: b.save() for k, b in Bag.all.items() if b.p}
    m["stroke"] = strokes(Bag.all["paint"]); json.dump(m, open(f"{OUT}/mesh.json", "w")); print(m, sum(m.values())//3, "삼각형")

# ---- 돌 쌓기 ----
def cells(w, h, sx, sy, jitter=.42, relax=1):
    """w×h 벽을 막돌 모양으로 나눔. sx, sy = 돌 하나의 평균 크기"""
    nx, ny = max(2, round(w/sx)), max(2, round(h/sy)); pts = []
    for j in range(ny):
        for i in range(nx):
            pts.append(((i + .5 + (.5 if j % 2 else 0) * .9 + rng.uniform(-jitter, jitter)) * w/nx,
                        (j + .5 + rng.uniform(-jitter, jitter)) * h/ny))
    pts = np.array(pts)
    pts = pts[rng.random(len(pts)) > .13]
    B = sbox(0, 0, w, h)
    for r in range(relax + 1):
        q = pts * [1, sx/sy]
        far = np.array([[-9*w, -9*h], [9*w+w, -9*h], [-9*w, 10*h*3], [10*w, 10*h*3]]) - 1
        vo = Voronoi(np.concatenate([q, far])); out = []
        for i in range(len(q)):
            reg = vo.regions[vo.point_region[i]]
            if -1 in reg or not reg: continue
            g = Polygon(vo.vertices[reg] / [1, sx/sy]).intersection(B)
            if g.area > 1e-4 and g.geom_type == "Polygon": out.append(g)
        if r < relax: pts = np.array([[g.centroid.x*.5 + p[0]*.5, g.centroid.y*.5 + p[1]*.5] for g, p in zip(out, pts[:len(out)])])
    return out

def bricks(w, h, bw, bh, jit=.0):
    out = []; ny = round(h/bh); bh = h/ny
    for j in range(ny):
        x = -bw * (.5 if j % 2 else 0) - rng.uniform(0, jit)
        while x < w:
            b = bw * (1 + rng.uniform(-jit, jit)); g = sbox(max(0, x), j*bh, min(w, x+b), (j+1)*bh); x += b
            if g.area > 1e-4 and g.geom_type == "Polygon": out.append(g)
    return out

def lay(bag, polys, M, colf, gap=.012, depth=.045, roundness=.03, w=1.0, aof=lambda u, v: 1.0, rough=.012):
    """M(u,v)->(점, 법선). 돌마다 가장자리를 깎아 도톰하게"""
    for g in polys:
        q = g.buffer(-gap - roundness, join_style=1).buffer(roundness, quad_segs=2)
        if q.is_empty or q.geom_type != "Polygon": continue
        c = np.array(q.exterior.coords)[:-1]
        if not q.exterior.is_ccw: c = c[::-1]
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[c, c[:1]], axis=0), axis=1))]; n = int(np.clip(L[-1]/.05, 10, 34))
        t = np.linspace(0, L[-1], n, endpoint=False); cc = np.r_[c, c[:1]]
        ring = np.stack([np.interp(t, L, cc[:, 0]), np.interp(t, L, cc[:, 1])], 1)
        ring += rng.normal(0, rough*.35, ring.shape)
        cen = ring.mean(0); size = np.sqrt(q.area); dep = depth*rng.uniform(.65, 1.25)
        tilt = rng.normal(0, .10, 2); b = min(.045, size*.13)
        rr = [(1.0, 0.0), (1 - b*.35/size*2, .62), (1 - b*1.25/size*2, .95), (.45, 1.06)]
        rows = []
        for k, (f, h) in enumerate(rr):
            uv = cen + (ring-cen)*f
            H = dep*h + (uv-cen) @ tilt*.35*min(h*1.3, 1) + (rng.normal(0, rough*.45, n) if k == 3 else 0)
            P, N = M(uv[:, 0], uv[:, 1]); rows.append(P + N*H[:, None])
        P, N = M(cen[:1], cen[1:]); top = (P + N*(dep*1.05))[0]; N0 = N[0]
        R = np.array(rows); R = np.concatenate([R, R[:, :1]], 1)
        a, m = R.shape[:2]; col = lin(colf(cen[0], cen[1])); ao = float(aof(cen[0], cen[1]))
        out = unit(R - (R[0].mean(0)))
        Ns = np.stack([unit(out[0]*1.0 + N0*.35), unit(out[1]*.75 + N0*.8), unit(out[2]*.22 + N0), unit(out[3]*.05 + N0 + rng.normal(0, .05, 3))])
        sd = rng.normal(0, .5); P2, _ = M(cen[:1]+np.cos(sd)*.05, cen[1:]+np.sin(sd)*.05); hs = (unit(P2[0]-P[0]), size*.85, size*.40)
        A = np.array([.62, .92, 1, 1])[:, None]*ao; E = np.array([0, .9, .35, 0])[:, None]
        A, E = np.broadcast_to(A, (a, m)), np.broadcast_to(E, (a, m))
        bag.grid(R[:3], col, A[:3], (w, 0), N=Ns[:3], edge=E[:3], hint=((0, 1, 0), .1, .01)); bag.grid(R[2:], col, A[2:], (w, 0), N=Ns[2:], edge=E[2:], hint=hs)
        k = np.arange(m-1); T = np.stack([R[-1][k], R[-1][k+1], np.tile(top, (m-1, 1))], 1).reshape(-1, 3)
        TN = np.stack([Ns[-1][k], Ns[-1][k+1], np.tile(N0, (m-1, 1))], 1).reshape(-1, 3)
        bag.tris(T, TN, np.r_[col, ao], None, (w, 0), hs)

# ---- 풀과 잎 ----
def leaves(bag, pos, nor, size, col, up=.0, tilt=.7, sway=1.0):
    """잎 붓자국 카드. nor = 덩어리의 법선(빛은 이것으로 받음)"""
    k = len(pos); pos = np.asarray(pos, float); nor = unit(nor)
    f = unit(nor + rng.normal(0, tilt, (k, 3))); a = unit(np.cross(f, rng.normal(0, 1, (k, 3)))); b = np.cross(f, a)
    if up: a = unit(a*(1-up) + np.array([0, -1, 0])*up); b = unit(np.cross(f, a))
    s = np.broadcast_to(size, (k,))[:, None] * rng.uniform(.7, 1.3, (k, 1)) * .5
    c = [pos - a*s - b*s, pos + a*s - b*s, pos + a*s + b*s, pos - a*s + b*s]
    v = rng.integers(0, 4, k); ox, oy = (v % 2)*.5, (v//2)*.5
    U = [np.stack([ox + x*.5, oy + y*.5], 1) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))]
    I = [0, 1, 2, 0, 2, 3]
    bag.tris(np.stack([c[i] for i in I], 1).reshape(-1, 3), np.repeat(nor, 6, 0),
             np.concatenate([np.repeat(np.broadcast_to(col, (k, 3)), 6, 0), np.ones((k*6, 1))], 1),
             np.stack([U[i] for i in I], 1).reshape(-1, 2), (sway, 0))

GREEN = [lin(hexc(h)) for h in ("6f9150", "97ab58", "c3c878", "4a7d62", "356264")]
def green(t):
    """0 그늘진 청록 ~ 1 햇빛 연두"""
    t = np.clip(np.asarray(t, float), 0, 1)*4; o = [GREEN[k] for k in (4, 3, 0, 1, 2)]
    i = np.minimum(t.astype(int), 3); f = (t-i)[..., None]; o = np.array(o); return o[i]*(1-f) + o[i+1]*f

def clump(bag, c, r, n, size, t=.5, flat=(1, 1, 1), spread=.25, **k):
    d = unit(rng.normal(0, 1, (n, 3))); rad = rng.uniform(.55, 1.05, (n, 1))
    p = np.asarray(c) + d*rad*r*np.asarray(flat)
    leaves(bag, p, d + [0, .25, 0], size, green(t + spread*d[:, 1] + rng.normal(0, .07, n) - (1-rad[:, 0])*.5), **k)

def tuft(bag, c, h, n, r=.08, t=.55, lean=(0, 0), wide=.012):
    """풀포기: 끝이 가는 날. 뿌리는 어둡고 끝이 밝음"""
    for _ in range(n):
        a = rng.uniform(0, 2*np.pi); o = np.array([np.cos(a), 0, np.sin(a)]); q = rng.uniform(0, 1)**.6
        hh = h*rng.uniform(.55, 1.15); base = np.asarray(c) + o*r*q; bend = o*q*hh*rng.uniform(.3, .9) + np.array([lean[0], 0, lean[1]])*hh
        s = unit(np.cross(o, [0, 1, 0]) + rng.normal(0, .3, 3)*[1, 0, 1])*wide*rng.uniform(.7, 1.5)
        S = np.linspace(0, 1, 5); mid = base + np.array([0, 1, 0])*(hh*(S - .22*S**3*q*1.5))[:, None] + bend*(S**2)[:, None]
        W = (np.array([.8, 1, .85, .5, .02]))[:, None]*s
        P = np.stack([mid-W, mid+W], 1); tt = t + rng.normal(0, .1); C = np.stack([green(tt-.45+.62*S)]*2, 1)
        N = np.broadcast_to(unit(o*.35*q + [.1, 1, 0]), P.shape)
        A = np.stack([.45+.55*S]*2, 1); W2 = np.stack([S]*2, 1)
        i = np.arange(4)
        I = np.stack([i, i+1, i+1, i, i+1, i], 1).ravel(); J = np.tile([0, 0, 1, 0, 1, 1], 4)
        bag.tris(P[I, J], N[I, J], np.concatenate([C, A[..., None]], -1)[I, J], None, np.stack([W2, W2*0], -1)[I, J])
