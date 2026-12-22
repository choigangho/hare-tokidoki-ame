"""금붕어(和金, 갈라진 꼬리). 주둥이에서 꼬리 끝까지 17.7 cm. 헤엄은 셰이더가 등뼈를 따라 물결로 휘게 한다."""
import numpy as np
from sculpt import Sculpt, spaced, surface, unit, normals


def body():
    s = Sculpt()
    add = s.add
    add('b', (.004, .004, 0), radii=(.044, .0275, .0190), k=.02)
    add('b', (.012, -.006, 0), radii=(.032, .0205, .0180), k=.02)
    add('b', (-.016, .005, 0), (-.057, .007, 0), .0190, .0075, k=.02, squash=(1, 1, .72))
    add('b', (.040, .001, 0), radii=(.0235, .0185, .0160), k=.016)
    add('b', (.0575, -.001, 0), radii=(.0068, .0058, .0062), k=.010)
    for z in (-1, 1):
        add('b', (.0465, .0040, .0125*z), radii=(.0056, .0056, .0034), k=.0016)
        # 아가미덮개의 뒤 가장자리와 콧구멍
        for a, b in (((.0290, .0115), (.0255, .0030)), ((.0255, .0030), (.0285, -.0080)), ((.0285, -.0080), (.0365, -.0130))):
            f = lambda q: .0168*z*np.sqrt(max(0, 1-(q[1]/.024)**2))
            add('b', (*a, f(a)), (*b, f(b)), .0007, .0007, k=.0022, op='cut')
        add('b', (.0555, .0040, .0040*z), radii=(.0011, .0009, .0011), k=.0012, op='cut')
    add('b', (.0660, -.0030, 0), (.0585, -.0042, 0), .0010, .0004, k=.0020, op='cut', )
    return s


def fan(roots, tips, rays=13, along=9, cup=None, thick=0.):
    """뿌리 선과 끝 선 사이를 살로 잇는 지느러미. 살 사이는 얇은 막이라 끝이 톱니처럼 살짝 파인다."""
    t = np.linspace(0, 1, rays)
    line = lambda P: np.stack([np.interp(t, np.linspace(0, 1, len(P)), np.array(P, float)[:, k]) for k in range(3)], 1)
    a, b = line(roots), line(tips)
    k = np.linspace(0, 1, along)[:, None, None]
    V = a+(b-a)*k
    if cup is not None:
        V = V+np.asarray(cup, float)*(np.sin(k*np.pi*.75))
    ray = np.broadcast_to(t[None, :], (along, rays))
    U = np.stack([ray.ravel(), np.broadcast_to(k[..., 0], (along, rays)).ravel()], 1)
    i = (np.arange(along-1)[:, None]*rays+np.arange(rays-1)).ravel()
    return V.reshape(-1, 3), np.concatenate([np.stack([i, i+rays, i+rays+1], 1), np.stack([i, i+rays+1, i+1], 1)]), U


def curve(points, n=25):
    """몇 점을 부드럽게 잇는 곡선(캣멀롬)."""
    P = np.array(points, float)
    P = np.concatenate([2*P[:1]-P[1:2], P, 2*P[-1:]-P[-2:-1]])
    out = []
    for t in np.linspace(0, len(P)-3-1e-6, n):
        i = int(t)
        f = t-i
        a, b, c, d = P[i:i+4]
        out.append(.5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f*f+(3*b-a-3*c+d)*f**3))
    return out


def fins():
    parts = []
    for z in (-1, 1):
        # 꼬리 두 장. 위아래 잎 사이가 깊게 갈린다
        parts.append((fan(curve([(-.052, .0125, .0008*z), (-.056, .007, .0014*z), (-.052, .0010, .0008*z)]),
                          curve([(-.098, .040, .011*z), (-.112, .034, .015*z), (-.108, .021, .017*z), (-.092, .009, .017*z), (-.106, -.004, .017*z), (-.111, -.017, .015*z), (-.096, -.024, .011*z)]),
                          rays=31, along=11, cup=(0, 0, .0045*z)), 1.))
        parts.append((fan(curve([(.0225, -.0085, .0165*z), (.0215, -.0115, .0160*z)]),
                          curve([(.0010, -.0110, .0330*z), (-.0020, -.0170, .0340*z), (.0030, -.0235, .0300*z), (.0130, -.0250, .0230*z)]), rays=11, along=7, cup=(0, 0, .003*z)), .8))
        parts.append((fan(curve([(.002, -.0215, .0060*z), (-.006, -.0205, .0060*z)]),
                          curve([(-.0060, -.0375, .0140*z), (-.0140, -.0400, .0150*z), (-.0210, -.0350, .0130*z), (-.0200, -.0270, .0100*z)]), rays=9, along=6), .6))
        parts.append((fan(curve([(-.030, -.0110, .0020*z), (-.041, -.0060, .0020*z)]),
                          curve([(-.0400, -.0250, .0060*z), (-.0500, -.0260, .0070*z), (-.0560, -.0160, .0050*z)]), rays=8, along=6), .6))
    parts.append((fan(curve([(.020, .0265, 0), (.004, .0300, 0), (-.014, .0265, 0), (-.032, .0170, 0)]),
                      curve([(.0100, .0455, .0000), (-.0040, .0510, .0010), (-.0200, .0445, .0012), (-.0330, .0360, .0010), (-.0440, .0260, .0005)]), rays=21, along=7), .45))
    V, T, C, base = [], [], [], 0
    for (v, t, u), sway in parts:
        V.append(v)
        T.append(t+base)
        C.append(np.column_stack([u, np.ones(len(v)), np.full(len(v), sway)]))
        base += len(v)
    return np.concatenate(V), np.concatenate(T), np.concatenate(C)


def make(g, out):
    from build import g3
    s = body()
    xs = spaced([(-.070, .0036), (.02, .0030), (.036, .0015), (.070, .0013)])
    ys = spaced([(-.032, .0032), (-.010, .0017), (.012, .0017), (.036, .0032)])
    z = spaced([(0, .0018), (.024, .0020)])
    V, T = surface(s, xs, ys, np.concatenate([-z[:0:-1], z])-.0002)
    N = unit(s.grad(V, e=1e-4))
    F, FT, FC = fins()
    prims = []
    for v, n, t, c, label in ((V, N, T, np.zeros((len(V), 4)), 'Body'), (F, normals(F, FT), FT, FC, 'Fins')):
        # 금붕어는 예전처럼 +X가 머리라 좌표를 돌리지 않는다
        same = lambda a: np.asarray(a, 'f')
        a = dict(POSITION=g.acc(same(v), 'VEC3', 34962, bounds=True), NORMAL=g.acc(same(n), 'VEC3', 34962),
                 COLOR_0=g.acc(np.round(c*65535).astype('H'), 'VEC4', 34962, norm=True))
        g.j['materials'].append(dict(name=label))
        prims.append(dict(attributes=a, indices=g.acc(t.astype('I').ravel(), 'SCALAR', 34963), material=len(prims)))
        print(label, len(v), 'points', len(t), 'faces')
    g.j['meshes'].append(dict(name='goldfish', primitives=prims))
    g.j['nodes'].append(dict(name='Fish', mesh=0))
    g.j['scenes'][0]['nodes'] = [0]
    g.save(out)
