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
    def __init__(s, name): s.p, s.n, s.c, s.u, s.w = [], [], [], [], []; s.name = name; Bag.all[name] = s
    def tris(s, p, n, c, uv=None, w=(1, 0)):
        p = np.asarray(p, float).reshape(-1, 3); k = len(p)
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
    def grid(s, P, col, ao=None, w=(1, 0), N=None, edge=None):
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
        s.tris(P[I, J], N[I, J], C[I, J], None, W[I, J])
    def box(s, o, X, Y, Z, col, ch=.008, ao=(1, 1), w=(1, 0), hi=1.0):
        """o 가운데, X,Y,Z 반쪽 축. ch 모서리 깎기, ao=(아래,위)"""
        o, A = np.asarray(o, float), [np.asarray(v, float) for v in (X, Y, Z)]
        L = [np.linalg.norm(v) for v in A]; U = [v / max(l, 1e-9) for v, l in zip(A, L)]
        ch = min(ch, *(l * .6 for l in L)); col = lin(col)
        def V(k, sg):  # 면 k 쪽으로만 끝까지 나온 꼭짓점
            return o + sum(U[m] * sg[m] * (L[m] if m == k else L[m] - ch) for m in range(3))
        def put(P, n, e):
            P = np.array(P); h = (P - o) @ U[1] / max(L[1], 1e-9) * .5 + .5
            C = np.concatenate([np.tile(col, (len(P), 1)), (ao[0] + (ao[1] - ao[0]) * h)[:, None]], 1)
            s.tris(P, unit(n), C, None, (w[0], e))
        for k in range(3):
            a, b = [(1, 2), (0, 2), (0, 1)][k]
            for q in (-1, 1):
                sg = [[0]*3 for _ in range(4)]
                for t, (x, y) in enumerate([(-1, -1), (1, -1), (1, 1), (-1, 1)]): sg[t][k] = q; sg[t][a] = x; sg[t][b] = y
                f = [V(k, g) for g in sg]; put([f[0], f[1], f[2], f[0], f[2], f[3]], U[k]*q, 0)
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
        s.grid(path[:, None] + N*r[:, None, None], lin(col), ao, w, N=N)
    def save(s):
        a = [np.concatenate(v).astype("<f4") for v in (s.p, s.n, s.c, s.u, s.w)]
        for k in (0, 1): a[k] = a[k].copy(); a[k][:, 2] *= -1
        with open(f"{OUT}/{s.name}.bin", "wb") as f:
            for v in a: f.write(v.tobytes())
        return len(a[0])

def save_all():
    os.makedirs(OUT, exist_ok=True)
    m = {k: b.save() for k, b in Bag.all.items() if b.p}
    json.dump(m, open(f"{OUT}/mesh.json", "w")); print(m, sum(m.values())//3, "삼각형")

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
        A = np.array([.45, .85, 1, 1])[:, None]*ao; E = np.array([0, .9, .35, 0])[:, None]
        bag.grid(R, col, np.broadcast_to(A, (a, m)), (w, 0), N=Ns, edge=np.broadcast_to(E, (a, m)))
        k = np.arange(m-1); T = np.stack([R[-1][k], R[-1][k+1], np.tile(top, (m-1, 1))], 1).reshape(-1, 3)
        TN = np.stack([Ns[-1][k], Ns[-1][k+1], np.tile(N0, (m-1, 1))], 1).reshape(-1, 3)
        bag.tris(T, TN, np.r_[col, ao], None, (w, 0))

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

GREEN = [lin(hexc(h)) for h in ("71904a", "93a856", "b9c274", "4d7c58", "35605c")]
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
