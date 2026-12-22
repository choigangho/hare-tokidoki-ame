"""네 발 짐승의 뼈대를 자세 값에서 푼다. 발은 땅에 닿는 자리로 주고 다리 관절은 거꾸로 계산한다."""
import numpy as np
from sculpt import unit


def turn(axis, deg):
    a = np.deg2rad(deg)
    x, y, z = unit(axis)
    K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K


def euler(e):
    """(끄덕임: 코가 위로 +, 돌림: 오른쪽 +, 갸웃: 오른쪽으로 기움 +)"""
    pitch, yaw, roll = e
    return turn((0, 1, 0), -yaw) @ turn((0, 0, 1), pitch) @ turn((1, 0, 0), roll)


def swing(a, b):
    a, b = unit(a), unit(b)
    v = np.cross(a, b)
    s, c = np.linalg.norm(v), a@b
    if s < 1e-8:
        return np.eye(3)
    return turn(v/s, np.rad2deg(np.arctan2(s, c)))


def two_bone(a, c, l1, l2, pole):
    d = c-a
    L = np.linalg.norm(d)
    L2 = np.clip(L, abs(l1-l2)*1.02, (l1+l2)*.998)
    u = d/max(L, 1e-9)
    x = (l1*l1-l2*l2+L2*L2)/(2*L2)
    h = np.sqrt(max(l1*l1-x*x, 0))
    side = unit(pole-u*(pole@u))
    return a+u*x+side*h, a+u*L2


def solve(cat, p):
    """뼈마다 (전체 회전 R, 관절 자리 J)."""
    rest = cat.REST
    par = {b[0]: b[1] for b in cat.BONES}
    R, J = {'root': np.eye(3)}, {'root': np.zeros(3)}

    def put(b, r, at=None):
        q = par[b]
        J[b] = J[q]+R[q]@(rest[b]-rest[q]) if at is None else at
        R[b] = r
    put('pelvis', euler(p['pelvis']), rest['pelvis']+np.array(p['at'], float))
    for b in ('loin', 'back', 'chest'):
        put(b, R[par[b]] @ euler(p[b]))
    lim = np.array(p['head'], float)
    put('neck', R['chest'] @ euler(p['neck']))
    H = euler(lim)
    # 목덜미는 목과 머리의 중간을 따른다
    d = R['neck'].T @ H
    ang = np.arccos(np.clip((np.trace(d)-1)/2, -1, 1))
    if ang > 1e-5:
        ax = np.array([d[2, 1]-d[1, 2], d[0, 2]-d[2, 0], d[1, 0]-d[0, 1]])
        put('nape', R['neck'] @ turn(ax, np.rad2deg(ang)*.45))
    else:
        put('nape', R['neck'])
    put('head', H)
    for side, z in (('L', -1), ('R', 1)):
        put('ear'+side, H @ turn((0, 1, 0), p['ears'][0 if z < 0 else 1]*-z) @ turn((1, 0, 0), p['lay']*z))
    a = p['tail']
    n = sum(b[0].startswith('tail') for b in cat.BONES)
    for i in range(1, n+1):
        q = 'pelvis' if i == 1 else f'tail{i-1}'
        # 꼬리는 뒤를 보므로 끄덕임 부호를 뒤집어 +가 위로 들리게 한다
        e = (-a[0], a[1], 0) if i == 1 else (-a[3], a[4], 0)
        tip = i/n
        put(f'tail{i}', R[q] @ euler((e[0]-a[2]*tip, e[1]+a[5]*tip, 0)))
    for side, z in (('L', -1), ('R', 1)):
        for limb in ('fore', 'hind'):
            x, y, w, pitch, yaw = p[limb+side]
            ball = np.array([x, y, w])
            foot = turn((0, 1, 0), -yaw) @ turn((0, 0, 1), pitch)
            if limb == 'fore':
                put('scapula'+side, R['chest'] @ turn((0, 0, 1), p['scap'+side]))
                up, mid, low, toe = ('arm', 'forearm', 'hand', 'fingers')
                pole = R['chest'] @ np.array([-1., -.1, .16*z])
            else:
                up, mid, low, toe = ('thigh', 'shin', 'foot', 'toes')
                pole = R['pelvis'] @ np.array([1., .25, .22*z])
                pole = unit(pole)+np.array([.25, .5*(abs(pitch) > 30), 0])
            up, mid, low, toe = (b+side for b in (up, mid, low, toe))
            q = par[up]
            hip = J[q]+R[q]@(rest[up]-rest[q])
            ankle = ball-foot@(rest[toe]-rest[low])
            l1, l2 = np.linalg.norm(rest[mid]-rest[up]), np.linalg.norm(rest[low]-rest[mid])
            knee, ankle = two_bone(hip, ankle, l1, l2, pole)
            r1 = swing(R[q]@(rest[mid]-rest[up]), knee-hip) @ R[q]
            put(up, r1, hip)
            r2 = swing(r1@(rest[low]-rest[mid]), ankle-knee) @ r1
            put(mid, r2, knee)
            put(low, foot, ankle)
            flat = p.get('toe_'+limb+side, 0)
            keep = turn((0, 1, 0), -yaw) @ turn((0, 0, 1), flat)
            if limb == 'fore' and abs(pitch) > 60:
                keep = foot
            put(toe, keep, ankle+foot@(rest[toe]-rest[low]))
    return R, J


def placed(cat, R, J):
    """덩어리와 살갗을 옮기는 변환: 새 자리 = R p + t."""
    return {b: (R[b], J[b]-R[b]@cat.REST[b]) for b in cat.NAMES}


def deform(V, pose, names, top, w):
    Rs = np.stack([pose[n][0] for n in names])
    ts = np.stack([pose[n][1] for n in names])
    M = (Rs[top]*w[..., None, None]).sum(1)
    return np.einsum('nij,nj->ni', M, V)+(ts[top]*w[..., None]).sum(1), M


def blend(a, b, t):
    out = {}
    for k in a:
        u, v = np.asarray(a[k], float), np.asarray(b[k], float)
        out[k] = u+(v-u)*t
    return out
