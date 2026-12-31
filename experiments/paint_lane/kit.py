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

INK = []
def ink(P, w=2.0, col="2b2a38", over=.0):
    """날렵한 선 하나: 양끝이 뾰족하고 가운데가 굵음. over = 모서리를 살짝 지나침"""
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    if s[-1] < .03: return
    n = int(np.clip(s[-1]/.12, 6, 26)); u = np.linspace(-over, s[-1]+over, n); Q = np.stack([np.interp(u, s, P[:, i]) for i in range(3)], 1)
    Q[0] -= unit(P[1]-P[0])*over; Q[-1] += unit(P[-1]-P[-2])*over; INK.append((Q, w, lin(hexc(col))))

def boxink(o, A, L):
    q = np.argsort(L); a, b, c = A[q[2]], A[q[1]], A[q[0]]; big = min(1.25, .7+.25*max(L))
    for x in (-1, 1):
        for y in (-1, 1):
            if rng.random() < .62:
                e0, e1 = (0, 1) if rng.random() < .5 else sorted(rng.uniform(0, 1, 2)) if L[q[2]] > .8 else (0, 1)
                if e1-e0 > .15: ink([o+b*x+c*y+a*(2*e0-1), o+b*x+c*y+a*(2*e1-1)], rng.uniform(1.2, 2.4)*big, over=.012)
    if L[q[1]] > .10:
        for x in (-1, 1):
            for y in (-1, 1):
                if rng.random() < .6: ink([o+a*x+c*y-b, o+a*x+c*y+b], rng.uniform(1.2, 2.2)*big, over=.01)

class Bag:
    """한 재질의 삼각형 묶음. 색 a = 그늘(AO), uv2 = (붓 크기, 모서리 밝기)"""
    all = {}
    def __init__(s, name): s.h = []; s.p, s.n, s.c, s.u, s.w = [], [], [], [], []; s.name = name; Bag.all[name] = s
    quiet = 0.0     # 붓결을 얼마나 줄일지(0 그대로 ~ 1 없음)
    hint = None     # (붓 방향, 길이 한도, 폭 한도): 붓자국을 얹을 때 씀
    def tris(s, p, n, c, uv=None, w=(1, 0), hint=None):
        p = np.asarray(p, float).reshape(-1, 3); k = len(p); g = hint or Bag.hint or ((0, 0, 0), 9., 9.)
        s.h.append(np.broadcast_to(np.r_[np.asarray(g[0], float), g[1], g[2]], (k//3, 5)))
        n = np.broadcast_to(np.asarray(n, float), (k, 3))
        c = np.asarray(c, float)
        if c.shape[-1] == 3: c = np.concatenate([np.broadcast_to(c, (k, 3)), np.ones((k, 1))], 1)
        c = np.broadcast_to(c, (k, 4))
        uv = np.tile([Bag.quiet, 0.], (k, 1)) if uv is None else np.asarray(uv, float).reshape(-1, 2)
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
        ch = min(ch*.7, *(l * .3 for l in L)); col = lin(col)
        if max(L) > .16 and s.name in ('paint', 'trim'): boxink(o, A, L)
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
        A = unit(np.cross(T, up)); B = np.cross(T, A); n = 6 if n > 6 else 5; t = np.linspace(0, 2*np.pi, n+1)+.35
        N = A[:, None]*np.cos(t)[None, :, None] + B[:, None]*np.sin(t)[None, :, None]
        G = path[:, None] + N*r[:, None, None]
        F = unit(N[:, :-1]+N[:, 1:])
        for i in range(len(path)-1):
            hh = (unit(path[i+1]-path[i]), 1., 1.)
            for q in range(n): s.grid(G[i:i+2, q:q+2], lin(col)*(1+.05*np.sin(q*2.3)), ao, w, N=np.repeat(F[i:i+2, q:q+1], 2, 1), hint=hh)
        if s.name in ("paint", "trim") and np.mean(r) > .018:
            v = unit(np.cross(T, path.mean(0)-[0, 2.2, 0])); 
            for sg in (-1, 1): ink([p+v[i]*sg*r[i] for i, p in enumerate(path)], 1.7)
    def rod(s, path, r, col, n=28, w=(1, 0), ao=1.0, cap=True, smooth=True):
        """둥근 기둥: 법선이 매끄럽고, 붓은 기둥을 따라 감. uv.y = 100 + 둘레를 따라 잰 길이(붓질 폭이 안 일그러지게)"""
        path = np.asarray(path, float); r = np.broadcast_to(r, (len(path),)).astype(float); T = unit(np.gradient(path, axis=0)); up = np.array([0, 1., 0]) if abs(T[0, 1]) < .9 else np.array([1., 0, 0])
        A = unit(np.cross(T, up)); B = np.cross(T, A); t = np.linspace(0, 2*np.pi, n+1); N = A[:, None]*np.cos(t)[None, :, None]+B[:, None]*np.sin(t)[None, :, None]; G = path[:, None]+N*r[:, None, None]; off = 100+rng.uniform(0, 40)
        U = np.zeros((*G.shape[:2], 2)); U[..., 1] = off+t[None]*r.mean(); U[..., 0] = Bag.quiet; i, j = [x.ravel() for x in np.meshgrid(range(len(path)-1), range(n), indexing="ij")]
        I = np.stack([i, i+1, i+1, i, i+1, i], 1).ravel(); J = np.stack([j, j, j+1, j, j+1, j+1], 1).ravel(); c = lin(col); ao = np.broadcast_to(ao, (len(path),))
        hs = np.repeat(np.concatenate([unit(path[i+1]-path[i]), np.ones((len(i), 2))], 1), 2, 0)
        s.tris(G[I, J], N[I, J], np.concatenate([np.tile(c, (len(I), 1)), ao[I][:, None]], 1), U[I, J], w); s.h[-1] = hs
        if cap:
            for e, q in ((0, -1), (-1, 1)):
                for k in range(n): s.tris([path[e], G[e, k], G[e, k+1]], T[e]*q, np.r_[c, 1], None, w, (A[e], 1., 1.))
    def save(s):
        soften(s)
        a = [np.concatenate(v).astype("<f4") for v in (s.p, s.n, s.c, s.u, s.w)]
        if s.name in ("paint", "wire", "trim"):
            t = np.repeat(np.concatenate(s.h)[:, :3], 3, 0); nn = np.concatenate(s.n); no = np.linalg.norm(t, axis=1) < .1; t[no] = np.where(np.abs(nn[no][:, 1:2]) > .75, [[.15, 0, 1.]], np.cross(nn[no], [0, 1, 0])); t = unit(t-nn*(t*nn).sum(1, keepdims=True)+1e-7); t[:, 2] *= -1
            a.append(np.concatenate([t, np.ones((len(t), 1))], 1).astype("<f4"))
        for k in (0, 1): a[k] = a[k].copy(); a[k][:, 2] *= -1
        with open(f"{OUT}/{s.name}.bin", "wb") as f:
            for v in a: f.write(v.tobytes())
        return len(a[0])

def wobble(p):
    """반듯한 선을 손으로 그은 듯 천천히 흔듦(같은 자리는 같은 만큼 움직여 틈이 안 생김)"""
    d = np.linalg.norm(p-[0, 2, 1], axis=1, keepdims=True); a = np.clip(d*.0010, .003, .008)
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

def save_ink():
    """선마다 띠 하나. VERTEX 선 위의 점, TANGENT 방향, UV = (옆 -1/1, 길이 0~1), UV2 = (굵기 px, 0)"""
    V_, T_, C_, U_, W_ = [], [], [], [], []
    for Q, w, c in INK:
        Q = wobble(Q); T = unit(np.gradient(Q, axis=0)); n = len(Q); s = np.linspace(0, 1, n); i = np.arange(n-1); I = np.stack([i, i+1, i+1, i, i+1, i], 1).ravel(); S = np.tile([-1, -1, 1, -1, 1, 1], n-1)
        V_.append(Q[I]); T_.append(T[I]); C_.append(np.tile(np.r_[c, 1], (len(I), 1))); U_.append(np.stack([S, s[I]], 1)); W_.append(np.tile([w, rng.random()], (len(I), 1)))
    v, t, c, u, w = [np.concatenate(x).astype("<f4") for x in (V_, T_, C_, U_, W_)]; v[:, 2] *= -1; t[:, 2] *= -1; t = np.concatenate([t, np.ones((len(t), 1), "<f4")], 1)
    with open(f"{OUT}/ink.bin", "wb") as f:
        for a in (v, v*0+[0, 1, 0], c, u, w, t): f.write(a.astype("<f4").tobytes())
    return len(v)

def save_all():
    os.makedirs(OUT, exist_ok=True)
    m = {k: b.save() for k, b in Bag.all.items() if b.p}
    m["ink"] = save_ink(); json.dump(m, open(f"{OUT}/mesh.json", "w")); print(m, sum(m.values())//3, "삼각형")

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

def slabs(w, h, sx, sy, skew=.16):
    """자르듯 나눈 막돌: 네모를 비스듬한 직선으로 거듭 쪼갬. 크기가 고르지 않고 모서리가 날카로움"""
    todo, out = [sbox(0, 0, w, h)], []
    while todo:
        g = todo.pop(); x0, y0, x1, y1 = g.bounds; a, b = (x1-x0)/sx, (y1-y0)/sy
        if a*b < rng.uniform(1.0, 2.6) and max(a, b) < 2.0: out.append(g); continue
        t = rng.uniform(.34, .66); s = rng.normal(0, skew); far = 50
        if a*rng.uniform(.8, 1.25) > b: c = x0+(x1-x0)*t; ym = (y0+y1)/2; L = Polygon([(c-far*s, ym-far), (c+far*s, ym+far), (-far*3, ym+far), (-far*3, ym-far)])
        else: c = y0+(y1-y0)*t; xm = (x0+x1)/2; s *= .8; L = Polygon([(xm-far, c-far*s), (xm+far, c+far*s), (xm+far, -far*3), (xm-far, -far*3)])
        p, q = g.intersection(L), g.difference(L); ok = [v for v in (p, q) if v.geom_type == "Polygon" and v.area > .12*g.area]
        if len(ok) == 2: todo += ok
        else: out.append(g)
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
    """M(u,v)->(점, 법선). 끌로 친 돌: 곧은 모서리, 두세 장의 평평한 면, 어두운 틈"""
    old, Bag.quiet = Bag.quiet, .55
    for g in polys:
        q = g.simplify(min(.05, np.sqrt(g.area)*.10)).buffer(-gap*.75, join_style=2)
        if q.is_empty or q.geom_type != "Polygon": continue
        c = np.array(q.exterior.coords)[:-1]
        if not q.exterior.is_ccw: c = c[::-1]
        n = len(c); cen = c.mean(0); size = np.sqrt(q.area); dep = depth*rng.uniform(.45, .85)
        if n < 3: continue
        b = min(.022, size*.07); inn = cen+(c-cen)*(1-b*2.2/size*rng.uniform(.6, 1.5, (n, 1))); h = dep*rng.uniform(.8, 1.15, n)
        def at(uv, H): P, N = M(uv[:, 0], uv[:, 1]); return P+N*np.reshape(H, (-1, 1)), N
        O, N = at(c, np.zeros(n)); I, _ = at(inn, h); N0 = unit(N.mean(0)); base = lin(colf(cen[0], cen[1])); ao = float(aof(cen[0], cen[1]))
        P2, _ = at(cen[None]+[[.03, -.05]], [0]); P1, _ = at(cen[None], [0]); a_ = rng.normal(.25, .30); hd = unit(P2[0]-P1[0]); hs = (unit(hd*np.cos(a_)+np.cross(N0, hd)*np.sin(a_)), 1., 1.)
        for e in range(n):                     # 깎인 테두리
            f = (e+1) % n; nn = unit(np.cross(O[f]-O[e], I[e]-O[e])); nn = nn*np.sign(nn@N0+1e-9); nn = unit(nn+N0*.25); ed = unit(O[f]-O[e])
            bag.tris([O[e], O[f], I[f], O[e], I[f], I[e]], nn, np.r_[base*1.02, ao*.9], None, (w, .7), (ed, 1., 1.))
        ap, _ = at((cen+rng.normal(0, .16, 2)*size)[None], [dep*rng.uniform(1.2, 1.5)]); ap = ap[0]
        cut = np.sort(rng.choice(n, min(n, int(rng.integers(2, 4))), replace=False)); grp = np.searchsorted(cut, np.arange(n), side="right") % len(cut)
        for gi in range(len(cut)):
            ids = np.where(grp == gi)[0]; fn = unit(sum(np.cross(I[e]-ap, I[(e+1) % n]-ap) for e in ids)+1e-9); fn = fn*np.sign(fn@N0+1e-9); fn = unit(N0+(fn-N0*(fn@N0))*.8); cc = base*(1+rng.normal(0, .03))
            for e in ids: bag.tris([ap, I[e], I[(e+1) % n]], fn, np.r_[cc, ao], None, (w, 0), hs)
        for e in range(n):                     # 아래와 옆 틈의 선. 굵기가 다름
            f = (e+1) % n; low = -(np.cross(unit(O[f]-O[e]), N0)@[0, -1, 0]); L = np.linalg.norm(O[f]-O[e])
            if L > .07 and rng.random() < (.8 if low < -.2 else .30): ink([O[e]+N0*.012, O[f]+N0*.012], np.clip(size*6, .8, 3.4)*rng.uniform(.6, 1.2)*(1.25 if low < -.2 else .7), over=.01)
        if size > .22 and rng.random() < .30:  # 금
            p = inn[rng.integers(n)]; m = cen+rng.normal(0, .12, 2)*size; mid = (p+m)/2+rng.normal(0, .06, 2)*size; Q, _ = at(np.array([p, mid, m]), [dep*1.1, dep*1.35, dep*1.5]); ink(Q, 1.3)
    Bag.quiet = old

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
    d = unit(rng.normal(0, 1, (n, 3))); ax = unit(rng.normal(0, 1, (7, 3))*[1, .7, 1]+[0, .35, 0]); rad = rng.uniform(.55, 1.05, (n, 1))
    p = np.asarray(c) + d*rad*r*np.asarray(flat)
    fl = ax[np.argmax(d@ax.T, 1)]; leaves(bag, p, fl*1.6 + d*.4 + [0, .15, 0], size, green(t + spread*d[:, 1] + rng.normal(0, .07, n) - (1-rad[:, 0])*.5), **k)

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
