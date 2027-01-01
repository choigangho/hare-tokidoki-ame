"""일인칭의 내 손(Hands.gd). 굵기가 고른 손가락과 통통한 손바닥, 걷은 소매만 있는 단순한 입체다.
손가락은 점을 이은 줄에 살을 붙인 것이라, 그릇이나 병의 치수에 맞춰 점을 놓으면 정말로 쥔 모양이 된다. 부드럽게 이은 거리장을 그물로 떠서 art/hands3d.bin 에 담는다.
    python3 tools/pixel/own/hand3d.py 그림.png     자세를 모아 본다
자세마다 원점이 다르다: stick 은 젓가락 끝, point 는 검지 끝, coin 은 집은 동전, bowl 은 그릇 바닥 가운데, cup 은 쥔 병의 축.
stick point coin 은 +y 가 뻗는 쪽, +z 가 손등 쪽, 엄지가 -x 다. bowl cup 은 +x 가 나, +y 가 위, 손은 -z(오른손) 쪽이다. 왼손은 Hands.gd 가 뒤집는다."""
import json, sys
from pathlib import Path
import numpy as np

ART = Path(__file__).resolve().parents[3] / "game/pixel/art"
V = lambda *a: np.array(a, float)
SKIN, NAIL, WOOD, METAL, CLOTH, CUFF = range(6)


class Shape:
    def __init__(s): s.parts = []      # (이름, [(a, b, ra, rb, 납작한 쪽, 납작한 정도)], 안에서 잇는 정도, 몸에 잇는 정도, 재료)

    def add(s, rods, soft=.004, join=.0, mat=SKIN): s.parts.append((rods, soft, join, mat)); return s

    def finger(s, pts, r=.0098, join=.007, nail=None):
        """pts: 뿌리, 마디, 마디, 끝. nail 은 손톱이 보는 쪽"""
        p = [V(*q) for q in pts]; n = len(p) - 1; s.add([(p[i], p[i + 1], r * (1.06 - .07 * i), r * (1.0 - .07 * i), None, 1) for i in range(n)], .003, join)
        if nail is not None: u = (p[-1] - p[-2]) / np.linalg.norm(p[-1] - p[-2]); k = V(*nail); k = k - u * k.dot(u); k /= np.linalg.norm(k); c = p[-1] + k * r * .46; s.add([(c - u * r * .55, c + u * r * .42, r * .52, r * .50, k, .55)], 0, 0, NAIL)

    def dist(s, P, ids=False):
        body = None; best = np.full(len(P), 9.); who = np.zeros(len(P), int); flesh = []
        for rods, soft, join, mat in s.parts:
            d = None
            for a, b, ra, rb, k, f in rods:
                ab = b - a; L = max(ab.dot(ab), 1e-12); q = P - a; t = np.clip(q @ ab / L, 0, 1); v = q - t[:, None] * ab
                if k is not None: v = v + np.outer(v @ k, k) * (1 / f - 1)
                e = np.linalg.norm(v, axis=1) - (ra + (rb - ra) * t)
                if k is not None: e *= f ** .5
                d = e if d is None else smin(d, e, soft)
            if mat == SKIN:
                if join == 0 and body is None: body = d
                else: flesh.append((d, join))
            else: m = d < best; best = np.where(m, d, best); who[m] = mat
        sk = body
        for d, j in flesh: sk = smin(sk, d, j) if sk is not None else d
        if len(flesh) > 1:      # 손가락끼리는 달라붙지 않고 골이 남는다
            hard = np.minimum.reduce([smin(body, d, j) for d, j in flesh]) if body is not None else np.minimum.reduce([d for d, _ in flesh]); sk = smin(hard, hard, 0)
        if sk is not None: m = sk < best; best = np.where(m, sk, best); who[m] = SKIN
        return (best, who) if ids else best


def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def net(shape, step=.0025):
    """거리장을 네모 그물로(surface nets)"""
    lo = np.min([np.minimum(a, b) - max(ra, rb) for rods, *_ in shape.parts for a, b, ra, rb, *_ in rods], 0) - step * 3; hi = np.max([np.maximum(a, b) + max(ra, rb) for rods, *_ in shape.parts for a, b, ra, rb, *_ in rods], 0) + step * 3
    n = np.ceil((hi - lo) / step).astype(int) + 1; G = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3); D = np.concatenate([shape.dist(lo + g * step) for g in np.array_split(G, max(1, len(G) // 200000))]).reshape(n)
    s = D < 0; corners = np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]); C = np.stack([D[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k] for i, j, k in corners], -1); S = C < 0; live = S.any(-1) & ~S.all(-1); cell = np.argwhere(live); c = C[live]; acc = np.zeros((len(cell), 3)); cnt = np.zeros(len(cell))
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(corners[a] - corners[b]).sum() != 1: continue
            m = (c[:, a] < 0) != (c[:, b] < 0); t = np.where(m, c[:, a] / np.where(m, c[:, a] - c[:, b], 1), 0); acc += m[:, None] * (corners[a] + t[:, None] * (corners[b] - corners[a])); cnt += m
    P = lo + (cell + acc / cnt[:, None]) * step; idx = np.full(np.array(n) - 1, -1); idx[live] = np.arange(len(cell)); F = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3; A = [slice(0, n[i] - 1) for i in range(3)]; a = s[tuple(A)]; B = list(A); B[ax] = slice(1, n[ax]); b = s[tuple(B)]; e = np.argwhere(a != b); e = e[(e[:, u] > 0) & (e[:, v] > 0)]; du = np.eye(3, dtype=int)[u]; dv = np.eye(3, dtype=int)[v]; q = [idx[tuple((e - o).T)] for o in (0 * du, du, du + dv, dv)]; q = np.stack(q, 1); inside = a[tuple(e.T)]; q[inside] = q[inside][:, ::-1]; F.append(q)
    F = np.concatenate(F); F = F[(F >= 0).all(1)]; h = .0006; N = np.stack([shape.dist(P + h * d) - shape.dist(P - h * d) for d in np.eye(3)], 1); N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
    _, who = shape.dist(P + N * .0003, True); shade = np.clip(np.minimum(shape.dist(P + N * .007) / .007, shape.dist(P + N * .016) / .016), 0, 1)      # 손가락 사이와 접힌 데는 어둡다
    return P, N, F, who, shade


def palm(s, wrist, roots, r=.0165, k=None, heel=None):
    """손목에서 손가락 뿌리까지의 살"""
    w = V(*wrist); R = [V(*q) for q in roots]; c = sum(R) / len(R); rods = [(w + (c - w) * .30 + (q - c) * .55, q, r * 1.12, r * .92, k, .86) for q in R] + [(w, w + (c - w) * .45, .0225, r * 1.35, k, .9)]
    if heel is not None: rods.append((w + (c - w) * .2, V(*heel), r * 1.1, r * .95, None, 1))
    s.add(rods, .010)


def wristlet(s, wrist, way): w = V(*wrist); d = V(*way); d /= np.linalg.norm(d); s.parts[0][0].append((w, w - d * .018, .0225, .0225, None, 1))


def stick(t):
    """젓가락. t 0 벌림 → 1 집음"""
    s = Shape(); B = V(-.001, .042, -.002); g = 1 - t; R = [(.006, -.187, .019), (.025, -.183, .019), (.043, -.189, .013), (.058, -.199, .004)]; W = (.040, -.275, .004); palm(s, W, R, heel=(-.008, -.222, -.004)); wristlet(s, W, (-.1, 1, 0))
    s.finger([R[0], (-.002 - .004 * g, -.150, .029), (-.005 - .008 * g, -.128, .020), (-.006 - .010 * g, -.113, .009)], nail=(-.2, .2, 1)); s.finger([R[1], (.017, -.143, .026), (.011 - .003 * g, -.121, .013), (.007 - .004 * g, -.113, .0)], nail=(.3, .2, 1))
    s.finger([R[2], (.040, -.148, .014), (.029, -.130, -.004), (.014, -.130, -.011)]); s.finger([R[3], (.055, -.164, .001), (.043, -.150, -.014), (.029, -.153, -.019)], .0088)
    s.finger([(-.010, -.220, -.002), (-.021, -.186, .006), (-.019, -.158, .009), (-.014, -.137, .007)], .0112, .010, nail=(-.5, .1, 1))
    s.add([(V(.0026, 0, -.0015), V(.006, -.262, .004), .0021, .0038, None, 1)], 0, 0, WOOD); s.add([(V(-.0026 - .030 * g, .001 * g, .0), V(-.004 + .010 * g, -.262, .018), .0021, .0038, None, 1)], 0, 0, WOOD);
    for q in range(len(s.parts) - 2): s.parts[q] = ([(a - B, b - B, *z) for a, b, *z in s.parts[q][0]], *s.parts[q][1:])
    return s


def point(t):
    s = Shape(); R = [(.0, -.082, .004), (.021, -.085, .006), (.040, -.091, .002), (.056, -.100, -.004)]; W = (.030, -.172, -.006); palm(s, W, R, heel=(-.012, -.122, -.012)); wristlet(s, W, (-.1, 1, 0))
    s.finger([R[0], (-.001, -.050, .006), (-.001, -.026, .004), (0, -.007, 0)], nail=(0, .1, 1))
    for q, k in zip(R[1:], (0, .004, .008)): s.finger([q, (q[0] - .001, q[1] + .034 - k, -.004), (q[0] - .004, q[1] + .024 - k, -.026), (q[0] - .005, q[1] - .001, -.027)], .0098 if k < .008 else .0088)
    s.finger([(-.014, -.120, -.012), (-.019, -.090, -.016), (-.008, -.070, -.022), (.008, -.060, -.024)], .0112, .010, nail=(-.5, .5, .6)); return s


def coin(t):
    """엄지와 검지로 집은 동전. t 1 이면 놓은 손"""
    s = Shape(); o = .010 * t; R = [(.012, -.078, .046), (.031, -.082, .045), (.049, -.090, .039), (.064, -.100, .031)]; W = (.036, -.165, .030); palm(s, W, R, heel=(-.012, -.108, .022)); wristlet(s, W, (-.1, 1, .1))
    s.finger([R[0], (.007, -.040, .050), (.004 + o * .4, -.016 + o * .5, .034), (.002 + o, -.003 + o, .012)], nail=(0, .7, .7)); s.finger([R[1], (.027, -.044, .046), (.022, -.022, .030), (.015, -.014, .012)], nail=(0, .7, .7))
    s.finger([R[2], (.046, -.056, .036), (.040, -.040, .018), (.030, -.040, .006)]); s.finger([R[3], (.060, -.070, .026), (.053, -.058, .010), (.043, -.061, .002)], .0088)
    s.finger([(-.014, -.108, .022), (-.022, -.070, .020), (-.019 - o * .6, -.040, .015), (-.009 - o, -.014 - o * .4, .008)], .0112, .010, nail=(-.9, .2, .5))
    if t < .5: s.add([(V(-.0045, -.004, .0005), V(-.0030, -.0035, .0005), .0128, .0128, V(1, .2, 0) / 1.0198, .12)], 0, 0, METAL)
    return s


def bowl(t):
    """그릇을 옆에서 받쳐 든 손. 네 손가락은 벽을 타고 밑으로, 엄지는 테두리 위로"""
    s = Shape(); out = lambda a, r, y: (np.sin(a) * r, y, -np.cos(a) * r); A = (-.50, -.31, -.12, .06); o = .016 * (1 - t); R = [out(a * .92, .127 + o, y) for a, y in zip(A, (.062, .059, .055, .051))]; W = (.090 + o * .4, .046, -.170 - o); palm(s, W, R, heel=(.040, .066, -.134 - o)); wristlet(s, W, (-.75, .0, .6))
    for i, a in enumerate(A): s.finger([R[i], out(a, .108 + o, .043), out(a * .98, .092 + o, .025), out(a * .95, .072 + o, .0135)], .0098 if i < 3 else .0088)
    s.finger([(.046, .068, -.136 - o), (.033, .086, -.128 - o), (.016, .094 + o * .3, -.113 - o), (.001, .0905 + o * .4, -.095 - o * .8)], .0112, .010, nail=(.15, 1, .1)); return s


def cup(t):
    """병이나 잔을 옆에서 감싸 쥔 손. 반지름 3cm 쯤에 맞다"""
    s = Shape(); R = [(-.010, y, -.050) for y in (.030, .010, -.010, -.029)]; W = (.082, -.012, -.088); palm(s, W, R, heel=(.030, .012, -.050)); wristlet(s, W, (-.8, .1, .5))
    for i, (x, y, z) in enumerate(R): s.finger([(x, y, z), (-.034, y, -.032), (-.041, y - .001, -.006), (-.031, y - .001, .019)], .0098 if i < 3 else .0088)
    s.finger([(.032, .014, -.050), (.047, .024, -.030), (.047, .029, -.008), (.037, .030, .014)], .0112, .010, nail=(1, .2, .2)); return s


def sleeve():
    """걷어 올린 소매. 손목이 원점이고 -y 로 팔꿈치까지"""
    s = Shape(); rods = []; r = lambda y: .0335 + .018 * min(1, y / .30); ys = np.linspace(.030, .62, 20)
    for i in range(19): w = .0022 * np.sin(i * 2.4) + .0014 * np.sin(i * 5.1); rods.append((V(.003 * np.sin(i * 1.7), -ys[i], .002 * np.cos(i * 2.1)), V(.003 * np.sin(i * 1.7 + 1.7), -ys[i + 1], .002 * np.cos(i * 2.1 + 2.1)), r(ys[i]) + w, r(ys[i + 1]) - w, None, 1))
    s.add(rods, .005, 0, CLOTH); s.add([(V(0, -.030, 0), V(0, -.060, 0), .0400, .0410, None, 1)], 0, 0, CUFF); return s


POSES = {"stick": [stick(i / 4) for i in range(5)], "point": [point(0)], "coin": [coin(0), coin(1)], "bowl": [bowl(i / 2) for i in range(3)], "cup": [cup(0)], "sleeve": [sleeve()]}


def bake():
    head, data, at = {}, [], 0
    for name, all_ in POSES.items():
        for i, s in enumerate(all_):
            P, N, F, who, sh = net(s, .0025 if name != "sleeve" else .0045); T = F[:, [0, 1, 2, 0, 2, 3]].reshape(-1, 3); n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); T[(n * N[T[:, 0]]).sum(1) > 0] = T[(n * N[T[:, 0]]).sum(1) > 0][:, ::-1]; T = T.ravel(); C = np.stack([who / 8., sh, sh * 0, sh * 0 + 1], 1)      # 고도는 시계 방향이 앞면이다
            head[f"{name}{i}"] = [at, len(P), len(T)]; b = b"".join(q.astype("<f4").tobytes() for q in (P, N, C)) + T.astype("<i4").tobytes(); data.append(b); at += len(b)
    (ART / "hands3d.bin").write_bytes(b"".join(data)); (ART / "hands3d.json").write_text(json.dumps(head)); print("손", at // 1024, "KB", {k: v[2] // 3 for k, v in head.items()})


def draw(): bake()


def look(path, views=None, size=330):
    """자세를 모아 보는 그림. 그물을 촘촘히 찍어 대충 그린다"""
    from PIL import Image
    col = np.array([(222, 160, 122), (240, 196, 168), (196, 150, 92), (190, 186, 172), (58, 74, 104), (76, 94, 126)], float); tiles = []
    for name, e in views or (("stick0", (.1, -.9, 1.2)), ("stick4", (.1, -.9, 1.2)), ("point0", (-.3, -1, 1)), ("coin0", (-.5, -1, .9)), ("bowl2", (1, 1.1, .1)), ("bowl2", (.3, 1, .0)), ("cup0", (1, .8, .2)), ("sleeve0", (0, -.5, 1))):
        s = POSES[name[:-1]][int(name[-1])]; P, N, F, who, sh = net(s, .0025 if "sleeve" not in name else .005); e = V(*e); e /= np.linalg.norm(e); up = V(0, 1, 0) if abs(e[1]) < .9 or name[:-1] in ("bowl", "cup") else V(0, 1, 0); x = np.cross(up, e); x /= np.linalg.norm(x); y = np.cross(e, x); tri = P[F]; w = np.linspace(0, 1, 4); Q = np.concatenate([(tri[:, 0] * (1 - a) + tri[:, 1] * a) * (1 - b) + (tri[:, 3] * (1 - a) + tri[:, 2] * a) * b for a in w for b in w]); n = np.tile(N[F[:, 0]], (16, 1)); m = np.tile(who[F[:, 0]], 16); a_ = np.tile(sh[F[:, 0]], 16)
        k = n @ e > -.1; Q, n, m, a_ = Q[k], n[k], m[k], a_[k]; c = (P.min(0) + P.max(0)) / 2; span = max(np.ptp(P @ x), np.ptp(P @ y)) * 1.08; u = ((Q - c) @ x / span + .5) * size; v = (.5 - (Q - c) @ y / span) * size; z = Q @ e; o = np.argsort(z); im = np.full((size, size, 3), 60.); L = unit_(V(.3, .2, .2) + e * .6 + y * .7); sh_ = np.clip(n @ L * .7 + .35, .2, 1.1) * (.45 + .55 * a_); px = np.clip(v.astype(int), 0, size - 1), np.clip(u.astype(int), 0, size - 1); im[px[0][o], px[1][o]] = (col[m] * sh_[:, None])[o]; tiles.append(im)
    while len(tiles) % 4: tiles.append(tiles[0] * 0)
    Image.fromarray(np.clip(np.concatenate([np.concatenate(tiles[i:i + 4], 1) for i in range(0, len(tiles), 4)]), 0, 255).astype("u1")).save(path)


unit_ = lambda v: v / np.linalg.norm(v)
if __name__ == "__main__": look(sys.argv[1]); bake()
