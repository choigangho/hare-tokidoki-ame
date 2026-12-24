"""거리 사진을 찍은 자리를 사진끼리 견줘 푼다. 그 자리에서 물건의 게임 좌표를 재고, 모형이 몇 cm 어긋났는지도 센다.

  python tools/photo/pose.py N110 N107 N103 --photos 사진폴더 --index index.csv                 지점 사이의 간격으로 크기를 잡음
  python tools/photo/pose.py N110 N107 N103 --photos 사진폴더 --index index.csv --marks 점.json   아는 자리에 맞추고 나머지 점을 잼

이웃한 지점(2~8 m) 둘 이상, 지점마다 수평 여덟 방향(N110_h045_p+00.jpg, 화각 90도)이 있어야 한다.
점.json 은 사진에서 고른 점이다. 값은 [방위, 가로 픽셀, 세로 픽셀], game 은 게임 좌표 [x, 높이, z] 이고 모르는 축은 null 로 둔다.

  {"집 서쪽 모서리 처마": {"see": {"N110": [45, 212, 88], "N107": [90, 401, 120]}, "game": [286.1, 21.9, -173.0]},
   "우편함 왼쪽 위": {"see": {"N110": [45, 592, 334], "N107": [90, 470, 338]}}}

game 이 있는 점은 자리를 맞추는 데 쓰고, 없는 점은 재서 알려 준다. 사진과 결과는 저장소에 올리지 않는다."""
import argparse
import csv
import json
import math
from itertools import combinations
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.optimize import least_squares
from scipy.sparse import lil_matrix

FOCAL = CENTRE = 320.
BAND = 136                      # 사진마다 가운데 45도만 써서 겹치는 곳을 두 번 세지 않는다
PIXEL = 1. / FOCAL


def ray(heading, px, py):
    """수평 사진의 픽셀이 가리키는 쪽. x 동쪽, y 위, z 남쪽."""
    a = np.radians(heading); r = (np.asarray(px, float) - CENTRE) / FOCAL; up = (CENTRE - np.asarray(py, float)) / FOCAL
    v = np.stack(np.broadcast_arrays(np.sin(a) + r * np.cos(a), up, -np.cos(a) + r * np.sin(a)), -1)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


def turn(yaw, pitch=0., roll=0.):
    """지점의 방위 보정(시계 방향이 +)과 작은 기울기."""
    c, s = math.cos(yaw), math.sin(yaw); Y = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
    c, s = math.cos(pitch), math.sin(pitch); X = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    c, s = math.cos(roll), math.sin(roll); Z = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    return Y @ X @ Z


def features(folder, point):
    from skimage.feature import SIFT
    D, R = [], []
    for h in range(0, 360, 45):
        im = np.asarray(Image.open(folder / f'{point}_h{h:03d}_p+00.jpg').convert('L'), np.float32) / 255
        s = SIFT(c_dog=.008); s.detect_and_extract(im); y, x = s.positions.T
        ok = np.abs(x - CENTRE) < BAND; D.append(s.descriptors[ok].astype(np.float32)); R.append(ray(h, x[ok], y[ok]))
    D = np.sqrt(np.concatenate(D)); D /= np.linalg.norm(D, axis=1, keepdims=True); return D, np.concatenate(R)


def plumb(folder, point):
    """집 모서리와 기둥처럼 곧게 선 선들. 선과 눈을 지나는 면의 방향과 선의 길이를 돌려준다."""
    from skimage.feature import canny
    from skimage.transform import probabilistic_hough_line
    N = []
    for h in range(0, 360, 45):
        edge = canny(np.asarray(Image.open(folder / f'{point}_h{h:03d}_p+00.jpg').convert('L'), float) / 255, 1.2)
        for p, q in probabilistic_hough_line(edge, threshold=30, line_length=50, line_gap=2, theta=np.radians(np.linspace(-14, 14, 113)), rng=0):
            if abs(p[0] - CENTRE) < 260: N.append(np.cross(ray(h, *p), ray(h, *q)))
    N = np.array(N).reshape(-1, 3); L = np.linalg.norm(N, axis=1); return N / L[:, None], L


def upright(N, L):
    """곧은 선이 가장 많이 만나는 쪽이 하늘이다. 비탈의 선은 서로 어긋나 표가 갈린다."""
    g = np.radians(np.arange(-8, 8.01, .1)); a, b = np.meshgrid(g, g); U = np.stack([a.ravel(), np.ones(a.size), b.ravel()], 1); U /= np.linalg.norm(U, axis=1, keepdims=True)
    vote = (L[:, None] * np.exp(-(N @ U.T / math.radians(.35)) ** 2 / 2)).sum(0); u = U[vote.argmax()]; ok = np.abs(N @ u) < math.radians(.8)
    if ok.sum() > 5: w = np.linalg.eigh((N[ok] * L[ok, None]).T @ N[ok])[1][:, 0]; u = w * np.sign(w[1])
    return u, int(ok.sum())


def match(a, b, ratio=.86):
    """서로에게 가장 닮고 둘째와 뚜렷이 다른 짝."""
    S = a @ b.T; j = S.argmax(1); i = np.arange(len(a)); best = S[i, j]; back = S.argmax(0)[j] == i; S[i, j] = -1; second = S.max(1)
    ok = back & (2 - 2 * best < ratio ** 2 * (2 - 2 * second)); return np.stack([i[ok], j[ok]], 1)


def pair(ra, rb, seed=0, tries=4000):
    """두 지점의 방위 차이와 옮겨 간 쪽을 찾고 어긋난 짝을 버린다."""
    rng = np.random.default_rng(seed); best = (0, None, None); limit = 1.6 * PIXEL
    for yaw in np.radians(np.arange(-9, 9.01, .75)):
        n = np.cross(ra, rb @ turn(yaw).T); size = np.linalg.norm(n, axis=1); far = size > math.radians(1.2)  # 거의 안 움직인 먼 점은 방향을 못 정한다
        if far.sum() < 8: continue
        m = n[far] / size[far, None]; k = rng.integers(0, len(m), (tries // 25, 2)); t = np.cross(m[k[:, 0]], m[k[:, 1]]); L = np.linalg.norm(t, axis=1); t = t[L > .05] / L[L > .05, None]
        hit = np.abs(n @ t.T) < limit * 1.6; score = hit[far].sum(0); q = int(score.argmax())
        if score[q] > best[0]: best = (score[q], yaw, t[q])
    if best[1] is None: raise SystemExit('두 지점 사이에서 같은 물건을 찾지 못했습니다. 더 가까운 지점을 함께 넣어 주세요.')
    t, yaw = best[2], best[1]
    for _ in range(4):
        def off(q): return np.cross(ra, rb @ turn(q[0], q[1], q[2]).T) @ (q[3:] / np.linalg.norm(q[3:]))
        ok = np.abs(off([yaw, 0, 0, *t]) if _ == 0 else off(s.x)) < limit * (1.6 if _ == 0 else 1.)
        s = least_squares(lambda q: np.concatenate([off(q)[ok] / PIXEL, q[1:3] / math.radians(4), [10 * (np.linalg.norm(q[3:]) - 1)]]), [yaw, 0, 0, *t] if _ == 0 else s.x, loss='soft_l1')
    q = s.x; t = q[3:] / np.linalg.norm(q[3:]); R = turn(*q[:3]); depth = [meet(np.array([[0, 0, 0], t]), np.array([a, R @ b]))[1] for a, b in zip(ra[ok], rb[ok])]
    ahead = np.array([(d > 0).all() for d in depth])
    if ahead.mean() < .5: t = -t; ahead = ~ahead
    keep = np.flatnonzero(ok)[ahead]; return q[:3], t, keep


def meet(C, D):
    """여러 자리에서 쏜 선들이 가장 가까이 모이는 점과 선마다의 깊이."""
    A = np.zeros((3, 3)); b = np.zeros(3)
    for c, d in zip(C, D): M = np.eye(3) - np.outer(d, d); A += M; b += M @ c
    X = np.linalg.lstsq(A, b, rcond=None)[0]; return X, np.einsum('ij,ij->i', X - C, D)


def tracks(points, links):
    """짝을 이어 여러 지점에 함께 보이는 점으로 묶는다."""
    root = {}
    def top(a):
        while root.setdefault(a, a) != a: a = root[a]
        return a
    for (a, b), ij in links.items():
        for i, j in ij: root[top((a, int(i)))] = top((b, int(j)))
    out = {}
    for q in root: out.setdefault(top(q), []).append(q)
    return [g for g in out.values() if len({q[0] for q in g}) == len(g) > 1]


def adjust(points, start, rays, extra, gaps):
    """모든 지점의 자리·방향과 점의 자리를 함께 다듬는다. 첫 지점이 원점이다."""
    n = len(points); where = {p: k for k, p in enumerate(points)}
    def cams(q): q = np.concatenate([np.zeros(6), q]).reshape(n, 6); return q[:, :3], [turn(*r) for r in q[:, 3:]]
    C, R = start; X = []; seen = []
    for g in rays:
        x, d = meet(np.array([C[where[p]] for p, _ in g]), np.array([R[where[p]] @ v for p, v in g]))
        if (d > .3).all() and np.linalg.norm(x) < 150: X.append(x); seen.append(g)
    X = np.array(X); cam = np.array([where[p] for g in seen for p, _ in g]); at = np.array([k for k, g in enumerate(seen) for _ in g]); V = np.array([v for g in seen for _, v in g]); weight = np.array([2. if k >= len(seen) - extra else 1. for k in at])
    q0 = np.concatenate([np.concatenate([C[k], angles(R[k])]) for k in range(1, n)] + [X.ravel()]); m = 6 * (n - 1)
    def off(q):
        c, r = cams(q[:m]); P = q[m:].reshape(-1, 3); d = P[at] - c[cam]; d /= np.linalg.norm(d, axis=1, keepdims=True); w = np.einsum('nij,nj->ni', np.array(r)[cam], V)
        tilt = q[:m].reshape(-1, 6)[:, 4:].ravel() / math.radians(6); size = sum(np.linalg.norm(c[where[a]] - c[where[b]]) for a, b in gaps) - sum(gaps.values())
        return np.concatenate([((d - w) / PIXEL * weight[:, None]).ravel(), tilt, [size * 200]])
    J = lil_matrix((3 * len(cam) + 2 * (n - 1) + 1, len(q0)), dtype=int)
    for k, (c, a) in enumerate(zip(cam, at)):
        J[3 * k:3 * k + 3, m + 3 * a:m + 3 * a + 3] = 1
        if c: J[3 * k:3 * k + 3, 6 * (c - 1):6 * c] = 1
    J[3 * len(cam):, :m] = 1
    s = least_squares(off, q0, jac_sparsity=J, loss='soft_l1', x_scale='jac', max_nfev=80); c, r = cams(s.x[:m]); e = off(s.x)[:3 * len(cam)].reshape(-1, 3) / weight[:, None]
    return c, r, s.x[m:].reshape(-1, 3), seen, np.linalg.norm(e, axis=1)


def angles(R): return np.array([math.atan2(R[2, 0], R[0, 0]), math.atan2(-R[1, 2], math.hypot(R[1, 0], R[1, 1])), math.atan2(R[1, 0], R[1, 1])])


def place(C, R, marks, index, points, tight):
    """푼 모양 전체를 게임 좌표로 옮긴다. 크기, 방위, 자리 다섯 값을 푼다."""
    where = {p: k for k, p in enumerate(points)}; known = {k: v for k, v in marks.items() if v.get('game')}; mid = np.mean([index[p] for p in points], 0)
    def move(q, x): return math.exp(q[0]) * (np.asarray(x) @ turn(q[1]).T) + q[2:]
    def miss(q, v):
        views = [(move(q, C[where[p]]), turn(q[1]) @ R[where[p]] @ ray(*o)) for p, o in v['see'].items()]; goal = np.array([np.nan if g is None else g for g in v['game']], float)
        if len(views) == 1:
            if np.isnan(goal).any(): raise SystemExit('한 사진에만 보이는 점은 게임 좌표 세 값이 모두 있어야 합니다.')
            c, d = views[0]; return goal - c - d * ((goal - c) @ d)
        return np.nan_to_num(goal - meet(*map(np.array, zip(*views)))[0])
    def off(q):
        c = move(q, C); r = [((c[k, [0, 2]] - np.array([index[p][0], index[p][2]])) / (.4 if not known else 6.)) for p, k in where.items()] + [[(c[:, 1].mean() - mid[1]) / (.01 if not known else 20.)]]
        if not known: r += [[q[1] / math.radians(2)]]
        return np.concatenate(r + [miss(q, v) / tight for v in known.values()])
    s = min((least_squares(off, [0, a, *(mid - C.mean(0))], loss='soft_l1') for a in (-.05, 0, .05)), key=lambda s: s.cost)
    return s.x, move, {k: miss(s.x, v) for k, v in known.items()}


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument('points', nargs='+'); a.add_argument('--photos', type=Path, required=True); a.add_argument('--index', type=Path, required=True); a.add_argument('--marks', type=Path); a.add_argument('--out', type=Path); a.add_argument('--tight', type=float, default=.05, help='아는 자리를 얼마나 믿는지(m)')
    o = a.parse_args(); pts = o.points; index = {}
    if len(pts) < 2: a.error('지점이 둘 이상 있어야 합니다')
    for row in csv.DictReader(open(o.index, encoding='utf-8-sig')):
        if row['point'] in pts: index[row['point']] = (float(row['game_x']), float(row['elev_m']) + 1.9, -float(row['game_y']))
    marks = json.loads(o.marks.read_text()) if o.marks else {}
    seen = {p: features(o.photos, p) for p in pts}; links, moves = {}, {}
    for p, q in combinations(pts, 2):
        ij = match(seen[p][0], seen[q][0])
        if len(ij) < 20: continue
        ang, t, keep = pair(seen[p][1][ij[:, 0]], seen[q][1][ij[:, 1]])
        print(f'{p}–{q}: 닮은 점 {len(ij)}, 맞는 점 {len(keep)}, 방위 차이 {math.degrees(ang[0]):+.2f}도')
        if len(keep) >= 15: links[p, q] = ij[keep]; moves[p, q] = (ang, t)
    # 첫 지점에서 가장 많이 겹치는 지점부터 차례로 잇는다. 간격은 색인 값으로 시작한다.
    C, R = {pts[0]: np.zeros(3)}, {pts[0]: np.eye(3)}; gap = lambda p, q: float(np.hypot(index[p][0] - index[q][0], index[p][2] - index[q][2]))
    while len(C) < len(pts):
        near = [(len(links[k]), k) for k in links if (k[0] in C) != (k[1] in C)]
        if not near: raise SystemExit('이어지지 않는 지점: ' + ' '.join(p for p in pts if p not in C))
        p, q = max(near)[1]; ang, t = moves[p, q]; M = turn(*ang)
        if p in C: R[q] = R[p] @ M; C[q] = C[p] + R[p] @ t * gap(p, q)
        else: R[p] = R[q] @ M.T; C[p] = C[q] - R[p] @ t * gap(p, q)
    groups = [[(p, seen[p][1][i]) for p, i in g] for g in tracks(pts, links)]; hand = [[(p, ray(*v)) for p, v in m['see'].items()] for m in marks.values() if len(m['see']) > 1]
    ends = {(p, q): gap(p, q) for p, q in zip(pts, pts[1:])}
    c, r, X, used, err = adjust(pts, ([C[p] for p in pts], [R[p] for p in pts]), groups + hand, len(hand), ends)
    # 사진은 몇 도씩 기울어 있다. 모든 지점의 곧은 선을 모아 하늘 쪽을 찾고 전체를 바로 세운다.
    lines = [plumb(o.photos, p) for p in pts]; u, count = upright(np.concatenate([n @ r[k].T for k, (n, _) in enumerate(lines)]), np.concatenate([L for _, L in lines]))
    v = np.cross(u, [0, 1, 0]); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); stand = np.eye(3) + K + K @ K / (1 + u[1]); c = c @ stand.T; r = [stand @ m for m in r]
    print(f'\n곧은 선 {count}개로 바로 세움(처음 지점에서 {math.degrees(math.acos(min(1, u[1]))):.1f}도 기울어 있었음)')
    q, move, miss = place(c, r, marks, index, pts, o.tight); eye = move(q, c); spin = turn(q[1])
    print(f'\n점 {len(X)}개, 어긋남 가운데값 {np.median(err):.2f}픽셀, 크기 {math.exp(q[0]):.3f}배(색인 간격과 견줌)')
    out = {}
    for k, p in enumerate(pts):
        w = angles(spin @ r[k]); out[p] = dict(x=round(eye[k][0], 3), y=round(eye[k][1], 3), z=round(eye[k][2], 3), yaw=round(math.degrees(w[0]), 2), pitch=round(math.degrees(w[1]), 2), roll=round(math.degrees(w[2]), 2))
        print(f"{p}  x {eye[k][0]:.2f}  눈높이(절대) {eye[k][1]:.2f}  z {eye[k][2]:.2f}  방위 보정 {out[p]['yaw']:+.2f}도  기울기 {out[p]['pitch']:+.2f} {out[p]['roll']:+.2f}")
    if miss:
        print('\n모형이 사진과 어긋난 거리(cm, 모형 - 사진)')
        for k, v in miss.items(): print(f'  {k}: x {v[0] * 100:+.0f}  높이 {v[1] * 100:+.0f}  z {v[2] * 100:+.0f}  모두 {np.linalg.norm(v) * 100:.0f}')
    else: print('아는 자리를 주지 않아 색인 좌표에 맞췄습니다. 자리와 크기는 어림이고, 눈높이는 색인 땅 높이 + 1.9 m 입니다.')
    found = {}
    for k, v in marks.items():
        if v.get('game') or len(v['see']) < 2: continue
        P, D = map(np.array, zip(*[(eye[pts.index(p)], spin @ r[pts.index(p)] @ ray(*w)) for p, w in v['see'].items()])); x, d = meet(P, D)
        A = sum((np.eye(3) - np.outer(u, u)) / (PIXEL * z) ** 2 for u, z in zip(D, d)); found[k] = [round(t, 3) for t in x]
        print(f"  {k}: x {x[0]:.2f}  높이 {x[1]:.2f}  z {x[2]:.2f}  (한 픽셀 잘못 고르면 {math.sqrt(np.trace(np.linalg.inv(A))) * 100:.0f} cm){'  뒤쪽으로 만남, 점을 다시 확인' if (d < 0).any() else ''}")
    if o.out: o.out.write_text(json.dumps(dict(cameras=out, points=found, miss={k: [round(float(t), 3) for t in v] for k, v in miss.items()}), ensure_ascii=False, indent=1))


if __name__ == '__main__': main()
