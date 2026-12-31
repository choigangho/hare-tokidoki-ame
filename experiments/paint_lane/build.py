"""긴 돌계단이 갈라지는 자리. 원본 거리 사진에서 잰 폭·높이·집 자리를 따르고, 세부와 빛은 새로 정함."""
import numpy as np
from kit import *
V = lambda x, y, d: np.array([x, y, d], float)
paint = Bag("paint"); leaf = Bag("leaf"); glass = Bag("glass"); trim = Bag("trim"); cast = Bag("cast"); line = Bag("wire")   # 전선과 송전탑은 가늘어서 붓자국 없이 선으로
H = lambda *a: [hexc(h) for h in a]
def pick(cs, s=.03): return np.clip(cs[rng.integers(len(cs))] + rng.normal(0, s) + rng.normal(0, s*.4, 3), 0, 1)

# ---- 길 ----
RD = np.array([-6, -3, 0, 2.5, 5, 7, 9.5, 12, 15, 19, 24.]); RX = np.array([-.35, -.15, -.05, .05, .23, .52, 1.05, 1.95, 3.6, 6.4, 10.5])
def rx(d): return np.interp(d, RD, np.convolve(np.pad(RX, 1, "edge"), [0, 1, 0], "valid"))
from scipy.interpolate import PchipInterpolator as Pc
rx = Pc(RD, RX); gy = Pc([-6, 0, 4, 6, 9.5, 13, 19, 24], [.35, 0, 0, -.12, -.5, -1.0, -1.6, -2.0])
ds = np.linspace(-6, 24, 160)
def strip(o0, o1, y0, y1, col, n=6, ao=None, w=(1, 0), dd=ds):
    t = np.linspace(0, 1, n); P = np.array([[V(rx(d)+o0+(o1-o0)*k, gy(d)+y0+(y1-y0)*k, d) for k in t] for d in dd])
    N = np.tile(unit([0 if y0 == y1 else -(y1-y0), max(abs(o1-o0), 1e-3), 0]), (*P.shape[:2], 1))
    paint.grid(P, lin(col), 1 if ao is None else np.asarray(ao), w, N=N)
ROAD = hexc("9b958f")
Bag.quiet = .6
strip(0, 1.05, 0, 0, ROAD, 8, [.62, .92, 1, 1, 1, 1, .9, .7], (1.5, 0))
# 덧바른 자국
for d0, d1, a, b, c in ((1.6, 3.9, .08, .52, "8b8683"), (4.6, 6.6, .45, .98, "aba59c"), (7.2, 9, .1, .6, "8f8a85")):
    dd = np.linspace(d0, d1, 14); strip(a, b, .004, .004, hexc(c), 4, None, (1.2, 0), dd)
dd = np.linspace(5.6, 6.6, 6); strip(.42, .52, .008, .008, hexc("e9e4da"), 2, None, (.6, 0), dd)
Bag.quiet = 0.
# 배수로와 쇠 덮개
strip(-.05, 0, .012, .012, hexc("c9c2b8"), 2); strip(-.36, -.31, .012, .012, hexc("c4bcb0"), 2)
strip(-.31, -.05, -.10, -.10, hexc("2c3442"), 2)
for d in np.arange(-3, 9.5, .052):
    paint.box(V(rx(d)-.18, gy(d)-.006, d), V(.13, 0, 0), V(0, .012, 0), V(0, 0, .013), hexc("7f93a3"), .004, hi=.9)
for o in (-.30, -.18, -.06):
    paint.grid(np.array([[V(rx(d)+o-.008, gy(d)+.008, d), V(rx(d)+o+.008, gy(d)+.008, d)] for d in np.linspace(-3, 9.5, 60)]), lin(hexc("93a7b3")), N=np.tile([0, 1., 0], (60, 2, 1)))
# 오른쪽 턱
strip(1.05, 1.05, 0, .10, hexc("b6b0aa"), 2, [.6, 1]); strip(1.05, 1.27, .10, .11, hexc("c3bcb2"), 3, [1, 1, .6])
# 왼쪽 흙과 시멘트 자락
strip(-1.6, -.36, .03, .01, hexc("a39a8c"), 8, [.5, .5, .6, .7, .8, .9, 1, 1], (1.2, 0))
strip(1.27, 14, -.3, -2.2, hexc("7d8f62"), 12)

# ---- 왼쪽 높은 석축 ----
GRAY = H("aaa7a8", "9c989d", "b5b0aa", "9593a0", "a8a199", "bdb6aa"); BROWN = H("a89a88", "9f8f80", "b3a48e", "95898a")
def Lw(u, v):
    u = np.asarray(u, float); v = np.asarray(v, float); d = u-5; x = -.76-.2*v-.24*np.sin(np.clip(v/4, 0, 1)*np.pi)+.02*np.sin(u*1.7+v)
    return np.stack([x, v+0*u, d], -1), unit(np.stack([1+0*x, .2+.19*np.cos(np.clip(v/4, 0, 1)*np.pi), 0*x], -1))
def tie(c, to, k): return c*(1-k)+hexc(to)*k
def stonecol(u, v):
    low = np.clip(1.25-v/2.6+.25*np.sin(u*1.3), 0, 1)
    return tie(pick(BROWN if rng.random() < low*.35 else GRAY, .025), "a5a29c", .5)
MORT = hexc("6f6a68")
def back(M, u0, u1, v0, v1, col=MORT, n=(40, 16), ao=(.55, .92)):
    u, v = np.meshgrid(np.linspace(u0, u1, n[0]), np.linspace(v0, v1, n[1]), indexing="ij"); P, N = M(u, v)
    P = P+N*(rng.normal(0, .004, u.shape)[..., None]); paint.grid(P, lin(col)*rng.uniform(.88, 1.06, (*u.shape, 1)), np.interp(v, [v0, v0+.8, v1], [ao[0], ao[1], ao[1]]), (.7, 0), N=N)
back(Lw, 0, 7.96, 0, 3.96)
lay(paint, slabs(7.95, 3.95, .42, .30), Lw, stonecol, .011, .05, .04, 1.0, lambda u, v: np.interp(v, [0, .7], [.62, 1]))
def Le(u, v):   # 계단 쪽 끝 면
    u = np.asarray(u, float); v = np.asarray(v, float); x = Lw(np.full(np.shape(u), 7.95), v)[0][..., 0]; return np.stack([x-.02-u, v, np.full(np.shape(x), 2.93)], -1), np.broadcast_to([0, 0, 1.], (*np.shape(x), 3))
back(Le, 0, 3.5, 0, 3.96, hexc("6f6a68"), (12, 16)); lay(paint, slabs(2.2, 3.95, .42, .30), Le, stonecol, .011, .035, .04)
def Lb(u, v):
    u = np.asarray(u, float); v = np.asarray(v, float); return np.stack([-1.66-0*u-.0*v, 4.02+v, u-5], -1), np.broadcast_to([1., .0, 0], (*np.shape(u), 3))
back(Lb, 0, 7.9, -.06, .66, hexc("6e4a40"), (30, 4), (.7, .9))
BR_ = H("ad6f5e", "9d6150", "b67f69", "935c54", "a87262")
lay(paint, bricks(7.9, .62, .215, .069, .03), Lb, lambda u, v: pick(BR_, .012), .005, .016, .004, .7, rough=.003)
paint.box(V(-1.72, 4.69, -1.05), V(.14, 0, 0), V(0, .04, 0), V(0, 0, 3.97), hexc("cdbfae"), .012)

# ---- 돌계단: 길에서 왼쪽으로 오름 ----
Bag.quiet = .65
for i in range(13):
    x1 = -.40-.27*i; y = .165*(i+1)
    x = x1; seg = np.linspace(2.92, 4.10, rng.integers(2, 4)+1)
    for a, b in zip(seg[:-1], seg[1:]):
        c = pick(H("c0b7a8", "b7aea2", "c6bcac"), .012); m = (a+b)/2
        paint.box(V(x-.20+(m-2.9)*.07, y-.09+rng.normal(0, .004), m), V(.21, rng.normal(0, .003), 0), V(0, .09, 0), V(.012, 0, (b-a)/2-.005), c, .018, (.5, 1), (1, 0), 1)

# ---- 집 받침 돌담: 길을 따라 휘어짐 ----
BD = [4.05, 5.4, 7, 9.5, 12, 15, 19, 24]; BX = Pc(BD, [-.90, -.38, .08, .72, 1.62, 3.2, 5.9, 9.9])
dd = np.linspace(4.05, 24, 400); pp = np.stack([BX(dd), dd], 1); su = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pp, axis=0), axis=1))]
def Sw(u, v):
    u = np.asarray(u, float); v = np.asarray(v, float); d = np.interp(u, su, dd); dx = BX.derivative()(d); nx, nd = 1/np.hypot(1, dx), -dx/np.hypot(1, dx)
    y = v-1.6; k = .11*(y-.3); return np.stack([BX(d)-nx*k, y, d-nd*k], -1), np.stack([nx*.99, 0*nx+.11, nd*.99], -1)
def scol(u, v): return pick(H("a8a29c", "8f8d94", "bab2a6", "85848f", "9d9a9f", "b9aa98", "97a096"), .02)*.45+hexc("a5a09a")*.55
aS = lambda u, v: float(np.interp(v-1.6-gy(np.interp(u, su, dd)), [0, .6], [.6, 1]))
back(Sw, 0, 20, 0, 3.7, hexc("6d6763"), (80, 14), (.7, .9))
A, B = slabs(7, 3.7, .48, .38), slabs(13, 3.7, .52, .40)
from shapely.affinity import translate
lay(paint, A+[translate(g, 7) for g in B], Sw, scol, .010, .042, .03, .9, aS)
def Fw(u, v):
    u = np.asarray(u, float); v = np.asarray(v, float); return np.stack([-4+u, v, 4.10+.05*v], -1), np.broadcast_to(unit([0, .05, -1]), (*np.shape(u), 3))
back(Fw, 0, 3.1, 0, 2.1, hexc("5f5c60"), (12, 8), (.6, .8))
lay(paint, bricks(3.12, 2.1, .52, .35, .12), Fw, lambda u, v: pick(H("8f8a8e", "979090", "88848b", "9b928c"), .015), .006, .022, .012, 1, lambda u, v: np.interp(v, [.3, 1.3], [.55, .95]))
# 모서리 돌
for i in range(6): paint.box(V(-.90-.011*(i*.35)-.1, .175+.35*i, 4.18), V(.13, 0, 0), V(0, .174, 0), V(.03, 0, .13), pick(H("a69a90", "9a918f", "b0a392"), .02), .016)

Bag.quiet = 0.
# ---- 집 ----
CREAM = H("e2dac9", "dcd4c6", "e8e0d1", "d8d1c5", "e0d5c1"); DARK = hexc("74827f"); TRIM = hexc("efe4c8")
def boards(p0, p1, y0, y1, cols, bh=.185, n=None, out=.014):
    """겹쳐 댄 판자벽. p0→p1 은 (x,d), 바깥은 오른쪽/앞"""
    p0, p1 = np.array(p0, float), np.array(p1, float); t = unit(p1-p0); L = np.linalg.norm(p1-p0); nn = np.array([t[1], -t[0]]); k = round((y1-y0)/bh); bh = (y1-y0)/k
    for i in range(k):
        cuts = np.r_[0, np.sort(rng.uniform(.4, L-.4, max(0, int(L/3)))), L] if L > 1 else [0, L]
        for a, b in zip(cuts[:-1], cuts[1:]):
            m = p0+t*(a+b)/2; c = pick(cols, .024)
            paint.box(V(m[0]+nn[0]*out, y0+bh*(i+.5), m[1]+nn[1]*out), V(t[0]*(b-a)/2, 0, t[1]*(b-a)/2), V(-nn[0]*.012, bh*.5, -nn[1]*.012), V(nn[0]*.012, 0, nn[1]*.012), c, .006, (.55, 1), (.8, 0), .9)
def wall(p0, p1, y0, y1, col, ao=(.9, .75), w=(1.3, 0)):
    p0, p1 = np.array(p0, float), np.array(p1, float); t = unit(p1-p0); n = V(t[1], 0, -t[0]); a, b = np.linspace(0, 1, 12), np.linspace(0, 1, 6)
    P = np.array([[V(*(p0+(p1-p0)*i)[[0, 0]], 0) for j in b] for i in a]); P[..., 0] = (p0[0]+(p1-p0)[0]*a)[:, None]; P[..., 2] = (p0[1]+(p1-p0)[1]*a)[:, None]; P[..., 1] = y0+(y1-y0)*b
    paint.grid(P, lin(col), np.interp(b, [0, 1], ao)[None], w, N=np.tile(n, (12, 6, 1)))
def window(p0, p1, y0, y1, frame=TRIM, panes=2, fw=.06, out=.05, tint="7fb0c4", sash=None, seed=0.):
    p0, p1 = np.array(p0, float), np.array(p1, float); t = unit(p1-p0); L = np.linalg.norm(p1-p0); nn = np.array([t[1], -t[0]]); T = V(t[0], 0, t[1]); N = V(nn[0], 0, nn[1]); Y = V(0, 1, 0); o = V(p0[0], 0, p0[1])
    q = lambda a, y, z: o+T*a+Y*y+N*z
    glass.quad(q(0, y0, .04), q(L, y0, .04), q(L, y1, .04), q(0, y1, .04), N, hexc(tint), None, (1, seed), [[0, 0], [L, 0], [L, y1-y0], [0, y1-y0]])
    B = lambda a, y, z, l, h, th, c: paint.box(q(a, y, z), T*l, Y*h, N*th, c, .007, w=(.7, 0))
    for a in (-fw/2, L+fw/2): B(a, (y0+y1)/2, out/2+.01, fw/2, (y1-y0)/2+fw, out/2, frame)
    B(L/2, y1+fw/2, out/2+.012, L/2+fw, fw/2, out/2+.006, frame); B(L/2, y0-fw/2, out/2+.02, L/2+fw*1.2, fw/2, out/2+.02, frame)
    s = hexc("d5dbd9") if sash is None else sash
    for i in range(panes+1): B(np.clip(L*i/panes, .02, L-.02), (y0+y1)/2, .055, .018, (y1-y0)/2, .014, s)
    for y in (y0+.02, y1-.02): B(L/2, y, .055, L/2, .02, .013, s)
AX = np.array([-1.05, 4.0]); DR = unit(np.array([.2, 1.0])); at = lambda s, o=0.: AX+DR*s+np.array([DR[1], -DR[0]])*o
HL = 5.6; FL = np.array([-5., 4.0])
wall(FL, AX, 3.55, 5.72, DARK); wall(AX, at(HL), 3.55, 5.72, DARK)
boards(FL, AX, 2.1, 3.6, CREAM); boards(AX, at(HL), 2.1, 3.6, CREAM)
# 바닥 턱
paint.box(V(-3.02, 2.05, 3.97), V(1.99, 0, 0), V(0, .05, 0), V(0, 0, .05), hexc("b9a98a"), .01)
m = at(HL/2, .0); paint.box(V(m[0], 2.05, m[1]), V(DR[0], 0, DR[1])*(HL/2), V(0, .05, 0), V(.05, 0, -.01), hexc("b9a98a"), .01)
paint.box(V(-1.05, 3.63, 4.0), V(.03, 0, 0), V(0, .03, 0), V(0, 0, .03), TRIM)
for p, q in ((FL, AX), (AX, at(HL))):
    m = (p+q)/2; t = unit(q-p); L = np.linalg.norm(q-p); paint.box(V(m[0]+t[1]*.03, 3.62, m[1]-t[0]*.03), V(t[0], 0, t[1])*(L/2+.02), V(0, .03, 0), V(t[1], 0, -t[0])*.03, TRIM, .008)
for z in (0,): paint.box(V(-1.05, 2.85, 4.0), V(.035, 0, 0), V(0, .76, 0), V(.0, 0, .035), TRIM, .008)
window([-2.20, 4.0], [-1.50, 4.0], 3.34, 4.88, tint="4f8d8d", panes=1, seed=.3); window(at(.55), at(2.15), 3.36, 4.70, tint="9cc7da", panes=2, seed=.7)
window(at(3.3), at(4.9), 3.75, 4.75, frame=hexc("6d6470"), tint="86a9ba", panes=3, seed=.1)
# 허리 난간(먼 쪽 창)
for s in np.linspace(3.2, 5.0, 13): p = at(s, .22); paint.tube([V(p[0], 3.62, p[1]), V(p[0], 4.05, p[1])], .009, hexc("4d4a5a"), 5)
for y in (3.62, 4.05): p, q = at(3.15, .22), at(5.05, .22); paint.tube([V(p[0], y, p[1]), V(q[0], y, q[1])], .013, hexc("55505f"), 5)

def tiled(P0, U, W, nu, nw, tw, tl, cols, w=.8):
    """기와면. P0 처마 끝, U 처마 방향, W 위로 오르는 방향(단위벡터), 물결 한 장 tw × 단 tl"""
    U, W = unit(U), unit(W); N = unit(np.cross(U, W)); N = N*np.sign(N[1]); s = np.array([0, .10, .42, .60, .66, .78, .90, 1.0])
    prof = .036*np.array([0, -.6, -.6, -.1, .75, 1.0, .75, 0])
    for j in range(nw):
        for i in range(nu):
            c = lin(pick(cols, .025)); l = rng.normal(0, .003)
            rows = np.array([(0, -.030), (0, .012), (.10, .020), (1.08, -.012)]); G = np.array([[P0+U*tw*(i+a)+W*tl*(j+f)+N*(h+p*(1 if k else .8)+l) for a, p in zip(s, prof)] for k, (f, h) in enumerate(rows)])
            Ns = np.tile(N, (4, 8, 1)); sl = np.repeat(np.diff(prof)/np.diff(s*tw), 1); sl = np.r_[sl, sl[-1]]; Ns = unit(Ns-U*sl[None, :, None]*.9); Ns[0] = unit(-W+N*.1); Ns[1] = unit(N*.8-W*.6)
            ao = np.array([.45, 1, 1, .72])[:, None]*np.interp(prof, [-.02, .01], [.72, 1])[None]; e = np.array([0, .8, .3, 0])[:, None]*np.interp(prof, [-.02, .02], [.3, 1])[None]
            paint.grid(G[:2], c, ao[:2], (w, 0), N=Ns[:2], edge=e[:2], hint=(U, .1, .008)); paint.grid(G[1:], c, ao[1:], (w, 0), N=Ns[1:], edge=e[1:], hint=(W, 1, 1))
            if rng.random() < .55: ink([P0+U*tw*(i+a)+W*tl*j+N*(p+.014) for a, p in zip(s, prof)], rng.uniform(.9, 1.8))
def ridge(a, b, r, col, step=.26):
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b-a); n = int(L/step); t = (b-a)/L
    for i in range(n): paint.tube([a+t*step*i, a+t*step*(i+.93)], [r*1.06, r*.96], pick(col, .03), 10, (.7, 0))
KAW = H("707688", "787e90", "6a7084")
# 집 1 지붕: 네 면으로 내려오는 지붕, 아래에서는 처마 밑이 보임
def pt(p, y): return V(p[0], y, p[1])
EY = 5.42; OV = .72
c0 = at(-.65, OV); c1 = at(HL+.25, OV); cL = np.array([-6., c0[1]+.0]); rise = .42
wc = V(-1.05, EY+.22, 4.0); w1 = pt(at(HL+.25), EY+.22)
for q, n in (([pt(cL, EY), pt(c0, EY), V(-1.05, EY+.2, 4.0), V(-6, EY+.2, 4.0)], [0, -1, -.2]), ([pt(c0, EY), pt(c1, EY), w1, wc], [.2, -1, 0])):
    paint.quad(*q, n, hexc("7d6a62"), [1, 1, .55, .55])
for s in np.arange(-.3, HL+.2, .42):
    a, b = pt(at(s, .02), EY+.13), pt(at(s, OV-.04), EY-.035); m = (a+b)/2; h = (b-a)/2; paint.box(m, h, V(0, .045, 0), V(DR[0], 0, DR[1])*.03, hexc("8d7466"), .006, (.7, .8))
for x in np.arange(-3.4, -.9, .42):
    a, b = V(x, EY+.13, 3.98), V(x, EY-.035, c0[1]+.05); paint.box((a+b)/2, (b-a)/2, V(0, .045, 0), V(.03, 0, 0), hexc("8d7466"), .006, (.7, .8))
P0 = pt(c0, EY+.03); U = V(DR[0], 0, DR[1]); Wd = unit(V(-DR[1], rise, DR[0]))
tiled(P0, U, Wd, 24, 9, .27, .25, KAW)
tiled(pt(cL, EY+.03), V(1, 0, 0), unit(V(0, rise, 1)), 20, 8, .272, .25, KAW)
ridge(P0+V(0, .05, 0), P0+V(-2.6, 1.15, 2.7), .075, KAW)
for i in range(24): p = P0+U*(.27*i+.22)+V(0, .035, 0); paint.tube([p+V(.03, 0, 0), p-V(.12, -.05, 0)], .042, pick(KAW, .03), 8, cap=True); paint.box(p+V(.028, 0, 0), V(.006, 0, 0), V(0, .036, 0), U*.036, pick(KAW, .02)*1.05, .01)
for i in range(20): p = pt(cL, EY+.065)+V(.272*i+.22, 0, 0); paint.box(p-V(0, 0, .01), V(.036, 0, 0), V(0, .036, 0), V(0, 0, .012), pick(KAW, .02), .01)
# 물받이와 선홈통
g0, g1 = pt(c0, EY-.03)+V(.05, 0, 0), pt(c1, EY-.07)+V(.05, 0, 0); paint.tube([g0, g1], .045, hexc("b8c0c6"), 8)
paint.tube([pt(at(-.05, .08), EY+.05), pt(at(-.03, .07), 3.75), pt(at(-.02, .10), 3.6), pt(at(-.02, .10), 2.3)], .028, hexc("e6e4dd"), 8)
paint.tube([pt(at(2.75, .62), EY-.06), pt(at(2.75, .12), EY-.35), pt(at(2.75, .10), 2.2), pt(at(2.75, .22), 1.9), V(*[float(x) for x in Sw(2.9, 1.7)[0]*[1, 1, 1]+[.07, 0, 0]])], .03, hexc("8f98a6"), 8)

# 먼 집들: 같은 담 위에 이어짐
def simple(p, q, y0, y1, dep, wc_, rc, eave=.5, rs=.4, ty=None, winf=TRIM):
    """길 쪽 벽 p→q, 뒤로 dep. 맞배지붕"""
    p, q = np.array(p, float), np.array(q, float); t = unit(q-p); n = np.array([t[1], -t[0]]); L = np.linalg.norm(q-p)
    b0, b1 = p-n*dep, q-n*dep
    (boards if ty == "b" else wall)(p, q, y0, y1, wc_ if ty == "b" else wc_[0]); (boards if ty == "b" else wall)(b0, p, y0, y1, wc_ if ty == "b" else wc_[0])
    U = V(t[0], 0, t[1]); Nn = V(n[0], 0, n[1]); e = pt(p, y1)+Nn*eave-U*.35-V(0, rs*eave, 0)
    pk = pt(p-n*dep/2, y1+rs*dep/2); paint.tris([pt(p, y1), pt(b0, y1), pk], -U, np.r_[lin(wc_[0]), .85])
    W = unit(-Nn+V(0, rs, 0)); sl = (dep/2+eave)/W[[0, 2]].dot(-n)
    nw = max(3, round(sl/.27)); tiled(e, U, W, round((L+.7)/.29), nw, (L+.7)/round((L+.7)/.29), sl/nw, rc)
    paint.quad(e-V(0, .03, 0), e+U*(L+.7)-V(0, .03, 0), pt(q, y1-.02)+U*.35, pt(p, y1-.02)-U*.35, [n[0]*.2, -1, n[1]*.2], hexc("7b6a66"), [.9, .9, .5, .5])
    top = e+W*sl; ridge(top+V(0, .06, 0), top+U*(L+.7)+V(0, .06, 0), .09, rc)
    e2 = e+W*sl; W2 = unit(Nn*-1+V(0, -rs, 0)); paint.quad(e2, e2+U*(L+.7), e2+U*(L+.7)+W2*sl, e2+W2*sl, [-n[0]*.3, 1, -n[1]*.3], rc[0])
    a0 = e-V(0, .02, 0); paint.box((a0+top)/2-V(0, .06, 0), (top-a0)/2, V(0, .05, 0), U*.02, hexc("a4938a"), .006)
    return U
s2 = [float(BX(9.7))-.08, 9.7]; e2 = [float(BX(12.9))-.05, 12.9]
simple(s2, e2, 1.9, 4.35, 4, H("cdb79a", "c6ae90", "d6c2a6"), H("a4655a", "b17265", "9a5c58"), ty="b"); window(np.array(s2)+[.32, 1.0], np.array(s2)+[.72, 2.15], 2.9, 3.8, seed=.5)
s3 = [float(BX(13.4))-.1, 13.4]; e3 = [float(BX(17.5)), 17.5]
simple(s3, e3, 1.7, 3.9, 4, H("cfd6d8", "c4ccd2"), KAW, ty="b"); window(np.array(s3)+[.75, 1.2], np.array(s3)+[1.45, 2.3], 2.6, 3.4, frame=hexc("8b93a0"), seed=.2)
# 담 앞의 작은 헛간
boards([1.35, 11.2], [2.25, 11.2], -.8, .85, CREAM, .2); boards([2.25, 11.2], [2.6, 12.6], -.8, .85, CREAM, .2); paint.box(V(1.85, .92, 11.75), V(.62, 0, 0), V(-.02, .03, 0), V(0, 0, .7), hexc("8fa3ad"), .01)
# 마주 보이는 푸른 지붕 집, 흰 집
simple([2.9, 16.6], [10.4, 18.2], -2.6, 1.55, 5, H("c3cdd4", "b8c4ce", "ccd5da"), H("6f8fb0", "7c9bb9", "6586a8"), rs=.42, ty="b", eave=.6)
window([4.9, 17.02], [5.9, 17.24], -.1, .9, seed=.9); window([7.3, 17.54], [8.4, 17.77], -.1, .9, seed=.4)
wall([4.4, 25.6], [13, 27.4], -2, 4.2, hexc("efeae0")); wall([2.4, 31], [4.4, 25.6], -2, 4.2, hexc("dcd9d8")); paint.box(V(8.2, 4.28, 28.6), V(4.7, 0, 1.), V(0, .1, 0), V(-.6, 0, 2.6), hexc("b9bfca"), .03)
window([6.2, 25.98], [7.6, 26.27], 2.5, 3.6, frame=hexc("9aa4b0"), seed=.6)

for q in ([pt(cL, EY), pt(c0, EY)], [pt(c0, EY), pt(c1, EY)], [pt(c0, EY+.09), pt(c1, EY+.09)], [V(-1.05, 2.1, 3.98), V(-1.05, 5.6, 3.98)], [pt(AX, 2.1), pt(at(HL), 2.1)], [V(-4, 2.1, 3.96), V(-1.05, 2.1, 3.96)], [V(-1.05, 3.66, 3.96), pt(at(HL), 3.66)]): ink(q, 3.0, over=.05)
for o_ in (0, 1.05, 1.27): ink([V(rx(d)+o_, gy(d)+(.0 if o_ == 0 else .012 if o_ < 1.1 else .11), d) for d in np.linspace(1.2, 11, 30)], 2.0)
# ---- 배관·계량기·잡동사니 ----
PIPE = hexc("b9c4cc")
paint.box(V(-1.68, 2.55, 3.88), V(.10, 0, 0), V(0, .12, 0), V(0, 0, .07), hexc("d4d8d3"), .015); paint.box(V(-1.68, 2.58, 3.80), V(.055, 0, 0), V(0, .035, 0), V(0, 0, .01), hexc("5e6b78"), .004)
paint.tube([V(-1.80, 2.66, 3.9), V(-1.80, 2.78, 3.9), V(-1.50, 2.78, 3.9), V(-1.50, 2.36, 3.9)], .02, PIPE, 8)
paint.tube([V(-1.82, 2.6, 3.92), V(-1.82, 1.86, 3.92), V(-1.80, 1.82, 3.92), V(-1.02, 1.80, 3.93), V(-.97, 1.76, 3.93), V(-.97, .42, 3.93), V(-.95, .30, 3.9), V(-.72, .27, 3.88), V(-.70, .1, 3.88)], .026, PIPE, 8)
for p in (V(-1.4, 1.8, 3.93), V(-.97, 1.1, 3.93)): paint.box(p, V(.02, 0, 0) if p[0] < -1 else V(.036, 0, 0), V(0, .036, 0) if p[0] < -1 else V(0, .02, 0), V(0, 0, .034), hexc("7f8a96"), .005)
P, N = Sw(1.05, 3.0); 0 and paint.box(P+N*.07+V(0, .02, 0), V(.012, 0, 0), V(0, .36, 0), V(.045, 0, .16), hexc("e8ecec"), .006)
for u, r, c in ((1.75, .022, "7a7f8e"), (2.05, .03, "a8b4bd"), (4.6, .03, "8c93a2")):
    vs = np.linspace(3.66, 1.6+float(gy(np.interp(u, su, dd)))+.05, 8); paint.tube([Sw(u+.02*np.sin(i), v)[0]+Sw(u, v)[1]*.085 for i, v in enumerate(vs)], r, hexc(c), 7)
# 처마 밑 삐딱한 물받이
paint.tube([V(-1.42, 4.15, 3.86), V(-1.02, 3.52, 3.72)], .05, hexc("cfd2d0"), 8)
# 실외기와 화분, 양동이
def pot(x, d, r, h, col, t=.6, big=.24):
    y = gy(d)+.02; T = np.linspace(0, 1, 5); th = np.linspace(0, 2*np.pi, 17); R = r*np.array([.72, .85, .95, 1.06, 1.06]); Y = np.array([0, .4, .8, .82, 1])*h
    G = np.array([[V(x+a*np.cos(q), y+b, d+a*np.sin(q)) for q in th] for a, b in zip(R, Y)]); N = np.array([[V(np.cos(q), -.1, np.sin(q)) for q in th] for _ in R]); paint.grid(G, lin(hexc(col)), np.array([.6, .85, 1, 1, 1])[:, None], (.6, 0), N=N, edge=np.array([0, 0, 0, .3, 1])[:, None])
    tuft(leaf, V(x, y+h*.9, d), big*2.6, 46, r*.8, t, wide=.020); tuft(leaf, V(x, y+h*.9, d), big*1.7, 30, r, t-.15, wide=.024)
pot(-.30, 4.62, .11, .19, "c0714f"); pot(-.24, 4.98, .09, .16, "6d8794", .7, .17); pot(-.10, 5.95, .12, .2, "b86a4c", .5, .26); pot(.14, 7.0, .1, .17, "d8d3c8", .65, .2)

# ---- 콘크리트 전봇대와 전선 ----
CONC = hexc("aeadab"); STEEL = hexc("b4bcc8"); PORC = hexc("e9e8e0"); CABLE = hexc("343a4c")
def insul(p, s=1., up=1):
    """사기 애자: 접시 셋"""
    h = np.array([0, .03, .034, .05, .065, .069, .085, .10, .104, .12, .14])*s*up; r = np.array([.018, .018, .058, .052, .024, .052, .046, .022, .044, .036, .02])*s; paint.rod([p+V(0, y, 0) for y in h], r, PORC, 20, (.6, 0)); return p+V(0, .13*s*up, 0)
def bolt(b, y, a, r):
    d = V(np.cos(a), 0, np.sin(a)); o = b+V(0, y, 0)+d*(r-.01); paint.rod([o, o+d*.13], .009, STEEL, 10, (.6, 0)); paint.rod([o+d*.125+V(0, -.004, 0), o+d*.125+V(0, .035, 0)], .009, STEEL, 10, (.6, 0))
def pole(b, H_, r0, r1, near=True, yaw=0.):
    rr = lambda y: r0+(r1-r0)*y/H_; ys = np.r_[0, np.linspace(.4, H_, 18)]; paint.rod([b+V(0, y, 0) for y in ys], [rr(y) for y in ys], CONC, 40, (1, 0), np.interp(ys, [0, .5], [.7, 1])); top_ = b+V(0, H_, 0)
    paint.rod([top_-V(0, .01, 0), top_+V(0, .10, 0)], r1*1.07, hexc("d9dbdc"), 40)
    ax = V(np.cos(yaw), 0, np.sin(yaw)); ay = V(-np.sin(yaw), 0, np.cos(yaw)); out = []
    band = lambda y, h=.022, c=STEEL: paint.rod([b+V(0, y-h, 0), b+V(0, y+h, 0)], rr(y)+.006, c, 40, (.6, 0))
    for y, L in ((H_-.45, .92), (H_-1.15, .80)):                       # 가로대
        o = b+V(0, y, 0)-ay*(rr(y)+.045); paint.box(o, ax*L, V(0, .045, 0), ay*.04, STEEL, .008, (.8, 1), (1, 0), .6); band(y)
        for sg in (-1, 1): paint.rod([o+ax*sg*L*.62-V(0, .04, 0), b+V(0, y-.42, 0)-ay*(rr(y)+.012)+ax*sg*.03], .013, STEEL, 10, (.6, 0))
        band(y-.42)
        for q in (-.88, -.42, .42, .88): out.append(insul(o+ax*q*L+V(0, .045, 0)))
    if near:
        for y in (.95, 2.05, 3.05, 4.1): band(y, .016)
        for i in range(12): bolt(b, 1.9+.36*i, (.12 if i % 2 else np.pi-.25), rr(1.9+.36*i))
        for y0, y1, c in ((2.30, 2.72, "e8e8e2"), (2.72, 2.78, "3f5f94"), (2.16, 2.30, "3f5f94")): paint.rod([b+V(0, y0, 0), b+V(0, y1, 0)], [rr(y0)+.005, rr(y1)+.005], hexc(c), 40, (1, 0), 1, False)     # 빈 안내판
        o = b+V(0, H_-2.25, 0)+unit(V(.75, 0, -.66))*(r1+.30); paint.rod([o+V(0, y, 0) for y in (-.36, -.34, .30, .32)], [.19, .205, .205, .19], hexc("a9b2b8"), 36, (.6, 0)); paint.rod([o+V(0, .32, 0), o+V(0, .37, 0)], .215, hexc("c3cbd0"), 36)       # 변압기
        for a in np.linspace(0, 2*np.pi, 17)[:-1]: d = V(np.cos(a), 0, np.sin(a)); paint.box(o+d*.225-V(0, .03, 0), d*.025, V(0, .24, 0), unit(V(-d[2], 0, d[0]))*.006, hexc("9fa9b1"), .002, (.8, 1), (.7, 0), .3)
        paint.box((o+b+V(0, H_-2.25, 0))/2, unit(V(.75, 0, -.66))*.16, V(0, .03, 0), unit(V(.66, 0, .75))*.03, STEEL, .005)
        for q in (-.09, .09): e = insul(o+V(q, .37, 0), .8); line.tube(bez(e, e+V(0, .35, -.05), out[6 if q > 0 else 5]+V(0, -.35, -.12), out[6 if q > 0 else 5]), .011, CABLE, 6)
        q0, q1 = out[2], out[7]; line.tube(bez(q0, q0+V(.22, -.10, -.10), q1+V(.30, .05, -.16), q1), .012, CABLE, 6); q0, q1 = out[0], out[4]; line.tube(bez(q0, q0+V(-.26, -.15, -.12), q1+V(-.30, .1, -.14), q1), .012, CABLE, 6)
        y = H_-3.55; g = b+V(0, y, 0); d = unit(V(.95, 0, -.3)); paint.rod(bez(g+d*.1, g+d*.35+V(0, .05, 0), g+d*.55+V(0, .75, 0), g+d*.98+V(0, .86, 0)), .021, hexc("c6cdca"), 16); e = g+d*1.14+V(0, .865, 0); paint.box(e, d*.21, V(0, .032, 0), unit(V(-d[2], 0, d[0]))*.075, hexc("ccd3cf"), .02); band(y); band(y-.12)        # 가로등
    return out
def bez(a, b, c, d, n=22): t = np.linspace(0, 1, n)[:, None]; return a*(1-t)**3+3*b*t*(1-t)**2+3*c*t*t*(1-t)+d*t**3
b = V(.15, float(gy(5.4)), 5.4)
def wire(a, c, sag, r=.010, n=26, col="3f4457"):
    t = np.linspace(0, 1, n)[:, None]; a, c = np.array(a, float), np.array(c, float); P = a+(c-a)*t; P[:, 1] -= 4*sag*(t*(1-t))[:, 0]; dist = np.linalg.norm(P-[0, 2.5, 0], axis=1); line.tube(P, np.maximum(r, dist*.0009), hexc(col), 5, ao=.9)
A_ = pole(b, 7.3, .150, .100, yaw=.12); B_ = pole(V(3.0, -1.2, 14.6), 7.6, .15, .10, False, .5); C_ = pole(V(13.5, -2.4, 27), 8, .16, .1, False, .8)
for i in range(8): wire(A_[i], A_[i]+V(-.9, .5, -13), .45, .012, col="343a4c"); wire(A_[i], B_[i], .40, .012, col="343a4c"); wire(B_[i], C_[i], .5, .012, col="4a5268")
for y, sg, c in ((4.42, .5, .020), (4.22, .42, .015)): q = b+V(.17, y, -.03); paint.box(q-V(.05, 0, 0), V(.06, 0, 0), V(0, .035, 0), V(0, 0, .05), STEEL, .006); wire(q, b+V(-.6, y+.3, -13), sg, c, col="2f3546"); wire(q, V(3.0, -1.2+y, 14.5), sg, c, col="2f3546")
# 송전탑
def tower(c, h, s=1.):
    c = np.array(c, float); col = hexc("7c8aa8"); r = .13*s
    f = lambda y: np.interp(y, [0, .55*h, h], [2.6, 1.0, .75])*s; ys = np.r_[np.linspace(0, .55*h, 5), np.linspace(.62*h, h, 6)]
    for sx, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)): line.tube([c+V(sx*f(y), y, sz*f(y)) for y in ys], r, col, 4)
    for y0, y1 in zip(ys[:-1], ys[1:]):
        for a, b_ in ((V(1, 0, -1), V(-1, 0, -1)), (V(-1, 0, -1), V(-1, 0, 1)), (V(1, 0, 1), V(1, 0, -1))):
            for p, q in ((a, b_), (b_, a)): line.tube([c+p*f(y0)+V(0, y0, 0), c+q*f(y1)+V(0, y1, 0)], r*.6, col, 3)
            line.tube([c+a*f(y1)+V(0, y1, 0), c+b_*f(y1)+V(0, y1, 0)], r*.6, col, 3)
    out = []
    for y, l in ((.70*h, 4.2), (.84*h, 7.5), (.97*h, 6.2)):
        for k in (-1, 1): line.tube([c+V(0, y+.4*s, -.8*s), c+V(k*l*s, y, -.8*s)], r*.8, col, 4); line.tube([c+V(0, y-.5*s, -.8*s), c+V(k*l*s, y, -.8*s)], r*.8, col, 4); out.append(c+V(k*l*s, y-1.0*s, -.8*s)); line.tube([c+V(k*l*s, y, -.8*s), out[-1]], r*.9, hexc("dfe3ea"), 4)
    return out
tw = tower(V(55, -2, 80), 38, .95)
for p in tw: wire(p, V(p[0]+48, p[1]+9, -10), 6, .02, 40, "6a7792")
wire(tw[0], V(-60, 26, 190), 6, .02, 30, "8a97b0"); wire(tw[2], V(-64, 30, 190), 6, .02, 30, "8a97b0")

# ---- 오른쪽 함석 울타리 ----
keep_, paint = paint, trim      # 골진 그림자가 톱니처럼 보여, 그늘은 곧은 판이 대신 드리움
FD = np.array([-5, -1, 1.1, 2.5, 5, 7, 9.5, 11, 12.2]); FX = Pc(FD, [.90, 1.0, 1.10, 1.32, 1.52, 1.80, 2.26, 2.75, 3.35]); top = lambda d: 1.74-.150*d if d > -1 else 1.89-.05*(d+1)
for p_, q_ in zip(np.linspace(-5, 12, 40)[:-1], np.linspace(-5, 12, 40)[1:]): cast.quad(V(FX(p_), gy(p_), p_), V(FX(q_), gy(q_), q_), V(FX(q_), top(q_), q_), V(FX(p_), top(p_), p_), [1, 0, 0], hexc("000000"))
seams = np.r_[np.arange(-5, 11.5, .82), 12.2]
for a, c in zip(seams[:-1], seams[1:]):
    col = lin(pick(H("87a09f", "93aaa6", "7c9596", "9db0a9"), .02)); dl = np.arange(a, c+.05, .0095); lift = rng.normal(0, .016); off = rng.uniform(0, .008)
    ph = 2*np.abs(((dl/.105) % 1)*2-1)-1; vs = np.array([0, .1, .35, .7, .985, 1.0]); G = []; Cc = []
    for v in vs: G.append([V(FX(min(d, 12.2))+.016*p+off, (gy(d)+.10)*(1-v)+(top(d)+lift+.0*p)*v, d) for d, p in zip(dl, ph)]); Cc.append(col*(1-.0) if v > .1 else col*.55+lin(hexc("a5694c"))*.45*rng.uniform(.6, 1.1, (len(dl), 1)))
    G = np.array(G); C = np.array([np.broadcast_to(x, (len(dl), 3)) for x in Cc]); N = unit(np.stack([-np.ones_like(dl), 0*dl, np.where((dl/.105) % 1 < .5, -.75, .75)], 1)); N = np.tile(N, (len(vs), 1, 1))
    paint.grid(G, C, np.array([.5, .8, 1, 1, 1, 1])[:, None]*np.interp(ph, [-1, 1], [1, .60])[None], (2.4, 0), N=N, edge=np.array([0, 0, 0, 0, .5, 1])[:, None], hint=((0, 1, 0), 1, 1)); ink([V(FX(min(x, 12.2)), top(x)+lift, x) for x in np.linspace(a, c, 6)], 2.2); ink([V(FX(min(c, 12.2))-.018, gy(c)+.12, c), V(FX(min(c, 12.2))-.018, top(c)+lift, c)], 1.8)
    p = V(FX(c if c < 12 else 12)+.045, 0, c); paint.box(V(p[0], (top(c)+gy(c))/2-.03, c), V(.022, 0, 0), V(0, (top(c)-gy(c))/2, 0), V(0, 0, .03), hexc("8a7b76"), .006)
    for v in (.22, .8):
        for dd_ in np.arange(a+.06, c, .228): paint.box(V(FX(min(dd_, 12))-.013, gy(dd_)*(1-v)+top(dd_)*v, dd_), V(.005, 0, 0), V(0, .009, 0), V(0, 0, .009), hexc("6b6670"), .003, hi=0) if v > .5 and dd_ > 3 else None
paint = keep_
# 위 테두리 각목
for v in (.86,): paint.grid(np.array([[V(FX(d)+.07, top(d)*v+gy(d)*(1-v)+k, d) for k in (0, .07)] for d in np.linspace(-5, 12.2, 40)]), lin(hexc("8d7a6c")), N=np.tile([1., 0, 0], (40, 2, 1)))

# ---- 오른쪽 흙벽집 ----
EARTH = hexc("a98a68")
wall([2.42, -4], [2.42, 5.4][:2], -1.2, 2.5, EARTH, (.8, .62), (1.6, 0)); P = V
# wall() 의 바깥은 오른쪽이라 길 쪽을 보게 다시 세움
def earth():
    a, b_ = np.linspace(-4, 5.4, 40), np.linspace(-1.2, 2.5, 14); G = np.array([[V(2.40+.01*np.sin(i*3+j*2), j, i) for j in b_] for i in a]); paint.grid(G, lin(EARTH)*rng.uniform(.94, 1.05, (40, 14, 1)), np.interp(b_, [-1, 0, 1.9, 2.5], [.7, .95, .95, .55])[None], (1.6, 0), N=np.tile([-1., 0, 0], (40, 14, 1)))
Bag.quiet = .62; Bag.hint = ((0, 1, .45), 1, 1); earth(); Bag.quiet = 0.; Bag.hint = None; wall([2.40, 5.4], [9, 5.4], -1.2, 2.5, EARTH)
for d in (5.38, 1.2): paint.box(V(2.38, .65, d), V(.05, 0, 0), V(0, 1.85, 0), V(0, 0, .06), hexc("6d5148"), .01)
paint.box(V(2.38, 2.28, .7), V(.04, 0, 0), V(0, .07, 0), V(0, 0, 4.75), hexc("6d5148"), .01)
glass.quad(V(2.365, 1.0, 2.76), V(2.365, 1.0, 3.37), V(2.365, 1.88, 3.37), V(2.365, 1.88, 2.76), [-1, 0, 0], hexc("3e4a5e"), None, (0, .4))
for y in (.97, 1.91): paint.box(V(2.345, y, 3.065), V(.05, 0, 0), V(0, .03, 0), V(0, 0, .38), hexc("8a6450"), .008)
for d in np.linspace(2.74, 3.39, 6): paint.box(V(2.345, 1.44, d), V(.009, 0, 0), V(0, .45, 0), V(0, 0, .017), hexc("946d56"), .006)
KW2 = H("8f93a1", "979aa7", "898d9c", "9f9fa9"); ink([V(1.88, 2.36, -1), V(1.88, 2.36, 5.92)], 3.2); ink([V(2.40, -1, 5.42), V(2.40, 2.4, 5.42)], 3.0); e0 = V(1.88, 2.34, -4); Wr = unit(V(1, .36, 0))
keep_, paint = paint, trim
tiled(e0+V(0, .05, 0), V(0, 0, 1), Wr, 37, 15, .268, .262, KW2, .7)
far = 5.92; tp = e0+Wr*3.95; tp[2] = far; lo = V(1.88, 2.40, far)
ridge(lo, tp+V(0, .08, 0), .085, KW2); ridge(V(tp[0], tp[1]+.12, -4), tp+V(0, .12, 0), .12, KW2)
paint.box((lo+tp)/2-V(0, .10, -.02), (tp-lo)/2, V(0, .07, 0), V(0, 0, .02), hexc("7f6258"), .008)
paint.quad(V(1.90, 2.30, -4), V(1.90, 2.30, far), V(2.42, 2.48, far), V(2.42, 2.48, -4), [-.3, -1, 0], hexc("73574d"), [.9, .9, .5, .5]); paint.box(V(1.89, 2.325, .96), V(.014, 0, 0), V(0, .035, 0), V(0, 0, 4.96), hexc("80645a"), .006)
for d in np.arange(-3.8, 5.9, .4): paint.box(V(2.16, 2.36, d), V(.24, .085, 0), V(0, .035, 0), V(0, 0, .025), hexc("866a5e"), .005, (.7, .8))
for i in range(37): p = e0+V(-.012, .078, .268*(i+.81)); paint.box(p, V(.012, 0, 0), V(0, .036, 0), V(0, 0, .036), pick(KW2, .02), .011)

paint = keep_
# ---- 풀과 나무 ----
# 벽돌담 위에서 넘어온 덩굴
for i in range(34):
    d = rng.uniform(-3.4, 2.75); q = rng.random()**1.5; y = 4.85+rng.uniform(-.1, .5)-q*1.0*(1.25 if 1 < d < 2.8 else .6); clump(leaf, V(-1.62+.12*rng.random()+(4.7-y)*.05, y, d), rng.uniform(.16, .30), 150, .105, .52-.12*q, up=.45)
for i in range(12): clump(leaf, V(-1.60, 4.55-.35*rng.random(), rng.uniform(1.9, 2.75)), .2, 150, .10, .5, up=.4)
for i in range(16): clump(leaf, V(-2.2-rng.random()*.8, 5.2+rng.random()*.7, rng.uniform(-3, 2.4)), rng.uniform(.4, .65), 380, .15, .55)
for d, L in ((2.35, 1.5), (2.05, .9), (1.6, .6), (.9, .9), (2.62, .8)):     # 담을 타고 내려온 줄기
    n = int(L*110); s = np.sort(rng.random(n))*L; w = np.cumsum(rng.normal(0, .010, n)); P, N = Lw(d+5+w, 3.96-s); leaves(leaf, P+N*(.08+.03*rng.random((n, 1))), N+[0, .5, 0]+rng.normal(0, .25, (n, 3)), .085*(1-.35*s/L), green(.62-.1*s+rng.normal(0, .09, n)), up=.6, tilt=.35, sway=.4)
# 돌 틈 풀
for u, v, h, n in ((5.6, 2.6, .16, 16), (6.9, 1.15, .22, 26), (7.25, 1.75, .18, 22), (6.35, 1.9, .14, 14), (7.5, .55, .2, 20), (5.2, 1.5, .15, 14), (7.3, 2.75, .14, 14), (4.6, 2.9, .2, 18), (6.6, .35, .18, 16)):
    P, N = Lw(u, v); tuft(leaf, P+N*.05, h, n, .05, .72, (.35, 0), .013); clump(leaf, P+N*.07+[0, -.02, 0], .07, 16, .09, .6, sway=.4)
for u, v in ((3.4, 2.2), (.6, 1.9), (4.2, 2.6), (6.1, 2.4), (8.0, 2.9)): P, N = Sw(u, v); tuft(leaf, P+N*.05, .2, 16, .05, .65, (.3, 0), .009); clump(leaf, P+N*.08, .09, 20, .10, .55, sway=.4)
# 담 밑 풀
for d in np.r_[rng.uniform(4.15, 11, 95)]:
    a, c = float(BX(d))+.05, float(rx(d))-.40
    if c > a: k = rng.random()**1.4; tuft(leaf, V(a+(c-a)*k, gy(d)+.01, d), rng.uniform(.22, .58)*(1.1-.45*k), int(rng.integers(9, 22)), .08, rng.uniform(.4, .75), (rng.normal(.05, .1), rng.normal(0, .1)), .024)
for d in np.r_[rng.uniform(.3, 2.9, 26)]: tuft(leaf, V(-.66+.05*rng.random(), .02, d), rng.uniform(.10, .30), int(rng.integers(8, 18)), .06, rng.uniform(.45, .75), (.2, 0), .018)
for d in rng.uniform(.8, 11, 34): tuft(leaf, V(float(FX(d))-.06, gy(d)+.11, d), rng.uniform(.06, .2), int(rng.integers(6, 14)), .05, rng.uniform(.45, .7), (-.15, 0), .016)
tuft(leaf, V(-.36, .02, 3.05), .34, 40, .10, .7, (.1, -.1), .018); tuft(leaf, V(-.52, .02, 2.72), .26, 34, .09, .62, (.15, 0), .018)
for d in rng.uniform(7, 16, 60): tuft(leaf, V(float(FX(min(d, 12)))+rng.uniform(.3, 3.5), -.9-.07*(d-7), d), rng.uniform(.4, .9), 14, .2, rng.uniform(.5, .85), (.1, 0), .025)
# 전봇대 밑과 담 밑의 무성한 풀
for i in range(150):
    d = rng.uniform(4.1, 9.5) if i > 60 else rng.normal(5.2, .5); a, c = float(BX(d))+.04, float(rx(d))-.02; k = rng.random()
    if d > 4.1: tuft(leaf, V(a+(c-a)*k, gy(d)+.01, d), rng.uniform(.30, .75)*(1.15-.5*k), int(rng.integers(12, 26)), .10, rng.uniform(.30, .95), (rng.normal(.12, .1), rng.normal(-.05, .1)), .017)
# 함석 너머와 집들 사이의 나무
def tree(c, r, n, s, t=.45, k=7):
    for i in range(k): o = rng.normal(0, .5, 3)*[1, .55, 1]*r; clump(leaf, np.array(c, float)+o, r*rng.uniform(.42, .68), n//k, s, t+.18*o[1]/r)
tree([2.3, 3.4, 21], 2.0, 900, .7); tree([4.3, 3.9, 33], 2.6, 900, 1.0, .4); tree([-1.6, 6.6, 15], 1.9, 900, .6, .42); tree([13.5, 1.8, 30], 2.8, 900, 1.0, .5); tree([3.0, .2, 9.2], .55, 420, .22, .6); tree([3.5, .7, 7.6], .7, 520, .24, .55); tree([18, 1, 40], 4, 1100, 1.5, .45); tree([9, 1.5, 44], 4, 1100, 1.5, .38); tree([31, 2, 60], 6, 1200, 2.2, .45); tree([48, 2, 78], 7, 1200, 2.8, .4)
# 카메라 뒤의 박공집과 전봇대: 담과 길에 곧은 사선 그늘을 드리움
zz = -2.75
for a, b_, c_ in (((-6, 0), (9, 0), (9, 5.7)), ((-6, 0), (9, 5.7), (-.4, 10.8)), ((-6, 0), (-.4, 10.8), (-6, 7.4))): cast.tris([V(*a, zz), V(*b_, zz), V(*c_, zz)], [0, 0, 1], [0, 0, 0])
for o, X, Y in ((V(2.35, 8, zz), V(.10, 0, 0), V(0, 4.6, 0)), (V(2.35, 11.6, zz), V(.75, 0, 0), V(0, .06, 0)), (V(2.35, 10.9, zz), V(.5, 0, 0), V(0, .05, 0))): cast.quad(o-X-Y, o+X-Y, o+X+Y, o-X+Y, [0, 0, 1], hexc("000000"))
# 먼 산과 언덕 마을
def hill(d, xs, ys, col, w):
    x = np.linspace(xs[0], xs[-1], 160); y = np.interp(x, xs, ys)+(np.convolve(rng.normal(0, 1, 160+8), np.ones(9)/9, "valid"))*d*.006
    G = np.stack([np.stack([x, y*k-14*(1-k), np.full_like(x, d-(1-k)*d*.25)], 1) for k in np.linspace(0, 1, 8)], 1); N = np.tile(unit([.2, .8, -.55]), (160, 8, 1)); paint.grid(G, lin(hexc(col)), 1, (w, 0), N=N)
hill(620, [-500, -200, 60, 300, 520, 800, 1100], [60, 96, 66, 112, 78, 118, 60], "86aecb", 90); hill(330, [-300, -60, 60, 160, 290, 420, 640], [40, 34, 20, 34, 24, 46, 30], "7fb0a8", 46); hill(150, [-120, 0, 60, 120, 180, 300], [16, 9, 4, 8, 13, 9], "7fae78", 20)
for i in range(46):
    d = rng.uniform(48, 125); x = d*rng.uniform(.10, 1.15); y = -5+d*.035*rng.random(); s = rng.uniform(2, 3.4); paint.box(V(x, y+1.4, d), V(s, 0, rng.normal(0, .5)), V(0, 2.2, 0), V(0, 0, s*.8), pick(H("e4ded6", "d7d9dc", "dccdb6"), .02), .1); r = pick(H("7488a4", "a97468", "82879c", "6c809a"), .03)
    for k in (-1, 1): paint.quad(V(x-s*1.1, y+4.9, d), V(x+s*1.1, y+4.9, d), V(x+s*1.1, y+3.5, d+k*s), V(x-s*1.1, y+3.5, d+k*s), [0, 1, k*.5], r)
save_all()
