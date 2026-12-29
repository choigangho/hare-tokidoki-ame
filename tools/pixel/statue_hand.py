"""동상의 손. 블렌더 재단이 공식으로 내놓은 사람 몸(Human Base Meshes, CC0)의 여자 손을 읽어, 굽힘만 주면 뼈를 굽혀 그 자리에 앉힌다.
모형을 떼어 오고 뼈를 심는 일은 hand_from_blender.py 가 한다.
모형 자리: 손목이 원점, 손가락이 -Z, 손등이 +Y. 왼손은 엄지가 +X 쪽이다."""
from pathlib import Path
import numpy as np
from clay import A

HOME = Path(__file__).with_name("statue_hand.npz")
FINGERS = "Index", "Middle", "Ring", "Little"
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def read(side):
    """모형에서 살, 면, 뼈마다의 무게, 뼈 자리, 손끝을 읽는다. 모형은 왼손이라 오른손은 거울에 비춘다"""
    d = np.load(HOME); at, faces, flip = d["at"].astype(float), d["faces"].astype(int), A(-1, 1, 1) if side == "Right" else A(1, 1, 1); w = d["weight"] / d["weight"].sum(1, keepdims=True, dtype=float)
    if side == "Right": faces = faces[:, ::-1]
    return at * flip, faces, {str(m): w[:, k] for k, m in enumerate(d["names"])}, {str(m): v * flip for m, v in zip(d["names"], d["bone"])}, dict(zip((*FINGERS, "Thumb"), d["tip"] * flip))


def turn(a, b):
    """a 를 b 로 돌리는 가장 짧은 돌림"""
    a, b = unit(a), unit(b); v = np.cross(a, b); x = A((0, -v[2], v[1]), (v[2], 0, -v[0]), (-v[1], v[0], 0)); return np.eye(3) + x + x @ x / max(1 + a @ b, 1e-6)


def arch(root, long, goal, up, share):
    """손가락을 고르게 굽혀 끝을 goal 에 댄다. 마디마다 share 만큼 나눠 굽고, 굽는 쪽은 손등 up 의 반대다"""
    way = A(*goal) - root; far = np.linalg.norm(way); way = way / far; up = unit(up - way * (up @ way)); share = np.cumsum([0, *share]); lo, hi = 0., 2.6
    for _ in range(40):
        a = (lo + hi) / 2; x, y = sum(l * np.cos(a * s) for l, s in zip(long, share)), sum(l * np.sin(a * s) for l, s in zip(long, share)); lo, hi = (a, hi) if np.hypot(x, y) > far else (lo, a)
    t = np.arctan2(y, x); q = [root]
    for l, s in zip(long, share): q.append(q[-1] + (way * np.cos(a * s - t) - up * np.sin(a * s - t)) * l)
    return q


def weld(at, faces):
    """같은 자리의 점을 묶은 번호와 이웃 쌍"""
    _, same = np.unique(np.round(at, 6), axis=0, return_inverse=True); same = same.ravel(); e = same[faces]; e = np.concatenate([e[:, [0, 1]], e[:, [1, 2]], e[:, [2, 0]]]); e = np.unique(np.sort(e, 1), axis=0); return same, e[e[:, 0] != e[:, 1]]


def spread(v, same, e, times, on):
    """이웃과 섞어 고르게 편다. on 은 점마다 섞는 세기"""
    n = same.max() + 1; u = np.zeros((n, v.shape[1])); u[same] = v; m = np.zeros((n, 1)); m[same, 0] = on; many = np.maximum(np.bincount(e.ravel(), minlength=n), 1)[:, None]
    for _ in range(times): u = u + m * (np.stack([np.bincount(e[:, 0], u[e[:, 1], k], n) + np.bincount(e[:, 1], u[e[:, 0], k], n) for k in range(u.shape[1])], 1) / many - u) * .8
    return u[same]


def knit(at, faces, w, bone):
    """손바닥, 엄지두덩, 손가락 뿌리에서는 뼈의 무게를 넓게 섞는다. 엄지를 크게 돌려도 살이 접히지 않는다"""
    names = list(w); near = np.min([np.linalg.norm(at - bone[f + "Proximal"], axis=1) for f in FINGERS], 0); on = np.maximum(np.clip((.019 - near) / .008, 0, 1), np.clip((w["Hand"] + w["ThumbMetacarpal"]) * 3, 0, 1)) * np.clip((.03 - at[:, 2]) / .02, 0, 1)
    v = spread(np.stack([w[k] for k in names], 1), *weld(at, faces), 45, on); v /= v.sum(1, keepdims=True)
    for k, m in enumerate(names): w[m] = v[:, k]


def pose(side, size, wrist, ahead, back, curl, goal, thumb, elbow, palm=.97, arm=.90, cut=.19):
    """손바닥은 wrist(손목), ahead(손가락 쪽), back(손등 쪽)으로 앉힌다. curl 은 네 손가락의 (벌림, 첫째, 둘째, 끝마디 굽힘)이고, goal 에 자리를 주면 그 손가락 끝을 거기까지 뻗는다.
    thumb 는 엄지 끝이 닿을 곳이다(오른손은 손목에서 잰 모형 자리)"""
    at, faces, w, bone, end = read(side); chain = {f: [f + s for s in ("Proximal", "Intermediate", "Distal")] for f in FINGERS}; chain["Thumb"] = ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"]
    # 손목을 가늘게, 손바닥을 갸름하게. 손목이 꺾일 때 살이 접히지 않게 두 뼈의 무게를 길게 섞는다
    z = at[:, 2]; soft = lambda a, b: (lambda u: u * u * (3 - 2 * u))(np.clip((z - a) / (b - a), 0, 1)); both = w["LowerArm"] + w["Hand"]; w["LowerArm"] = both * soft(-.022, .050); w["Hand"] = both - w["LowerArm"]
    knit(at, faces, w, bone); thick = 1 + (arm - 1) * soft(-.045, .012) - .24 * soft(.03, .15); narrow = lambda q, k=1.: np.stack([q[..., 0] * palm * k, q[..., 1] * k, q[..., 2]], -1); hub = {k: narrow(v) for k, v in bone.items()}; at = narrow(at, thick)
    ahead = unit(A(*ahead)); up = A(*back); up = unit(up - ahead * (up @ ahead)); R = np.stack([np.cross(up, -ahead), up, -ahead], 1); move = A(*wrist); spot = {"Hand": move, "LowerArm": move}; rot = {"Hand": R, "LowerArm": turn(R @ A(0, 0, 1), A(*elbow) - move) @ R}; miss = {}; tip = {}; swell_ = []
    for f in (*FINGERS, "Thumb"):
        c = chain[f]; rest = [bone[k] for k in c] + [end[f]]; root = move + R @ hub[c[0]] * size; long = [np.linalg.norm(b - a) * size for a, b in zip(rest, rest[1:])]; r = R
        side_ = R @ A(-1. if side == "Right" else 1., 0, 0)      # 엄지손톱이 보는 쪽
        if f == "Thumb": aim = thumb if side == "Left" else move + R @ (A(*thumb) * size); up_ = turn(R @ (rest[3] - rest[0]), A(*aim) - root) @ side_; q = None
        else:
            k = FINGERS.index(f); wide, *bend = np.radians(curl[k]); aim = goal.get(f); q = [root]; sum_ = 0.
            for b, l in zip(bend, long): sum_ += b; q.append(q[-1] + R @ A(np.sin(wide) * np.cos(sum_), -np.sin(sum_), -np.cos(wide) * np.cos(sum_)) * l)
        if aim is not None: q = arch(root, long, aim, up_, (.45, .55)) if f == "Thumb" else arch(root, long, aim, R[:, 1], (.6, .4)); miss[f] = float(np.linalg.norm(q[-1] - A(*aim)))
        for k in range(3): r = turn(r @ (rest[k + 1] - rest[k]), q[k + 1] - q[k]) @ r; rot[c[k]] = r; spot[c[k]] = q[k]
        tip[f] = q[-1], unit(q[-1] - q[-2]), rot[c[2]] @ (R.T @ side_ if f == "Thumb" else A(0, 1, 0))
        if f != "Thumb":      # 굽힌 만큼 손마디 뼈가 손등으로 솟는다
            for k, (b, r) in enumerate(((R[:, 1], .0032), (rot[c[0]] @ A(0, 1, 0), .0012))): fold = 1 - unit(q[k + 1] - q[k]) @ (-R[:, 2] if k == 0 else unit(q[k] - q[k - 1])); swell_.append((q[k] + b * .006, b, r * np.clip(fold * 1.6, 0, 1), .0068 if k == 0 else .005))
    hub["LowerArm"] = hub["Hand"]; new = sum(w[k][:, None] * ((at - hub[k]) @ rot[k].T * size + spot[k]) for k in rot); keep = z < cut; faces = faces[keep[faces].all(1)]
    for q, b, r, s in swell_: new = new + b * (r * np.exp(-((new - q) ** 2).sum(1) / (2 * s * s)))[:, None]
    # 살을 다독인다. 엄지두덩과 손가락 뿌리는 많이, 손가락은 조금
    same, e = weld(at, faces); root = np.min([np.linalg.norm(at - hub[f + "Proximal"], axis=1) for f in FINGERS], 0); on = np.clip(np.maximum(np.clip((.020 - root) / .010, 0, 1), (w["Hand"] + w["ThumbMetacarpal"]) * 1.5), 0, 1) * np.clip((cut - .02 - z) / .02, 0, 1)
    new = spread(spread(spread(new, same, e, 8, np.clip(w["ThumbMetacarpal"] * 1.6, 0, 1) * np.clip((cut - .02 - z) / .02, 0, 1)), same, e, 2, on), same, e, 1, np.clip((cut - .02 - z) / .02, 0, 1)); x = new[faces]; n = np.zeros((same.max() + 1, 3)); g = np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0])
    for k in range(3): np.add.at(n, same[faces[:, k]], g)
    n = unit(n)[same]; swell = ((new - spread(new, same, e, 6, np.ones(len(new)))) * n).sum(1)      # 도드라진 데와 꺼진 데
    # 손바닥과 손가락 뿌리의 결을 고르게 편다. 손가락 틈으로 든 볕이 손등에 동그랗게 맺히면 구멍처럼 보인다
    n = unit(n * .15 + spread(n, same, e, 40, on))
    return Hand(new, n, faces, swell, R[:, 1], tip, miss)


class Hand:
    def __init__(self, at, nrm, faces, swell, back, tip, miss): self.at, self.nrm, self.faces, self.swell, self.back, self.tip, self.miss = at, nrm, faces, swell, back, tip, miss

    def far(self, p):
        """살 겉면까지의 거리. 가까운 점의 결로 잰다"""
        p = np.asarray(p, float); flat = p.reshape(-1, 3); near = self.at[np.linalg.norm(self.at - flat.mean(0), axis=1) < .03]; n = self.nrm[np.linalg.norm(self.at - flat.mean(0), axis=1) < .03]; k = np.argmin(((flat[:, None] - near[None]) ** 2).sum(2), 1); return ((flat - near[k]) * n[k]).sum(1).reshape(p.shape[:-1])

    def mesh(self, kind):
        """밝기 단계의 한가운데에 머물게 해 손등에 얼룩이 지지 않는다. 손가락 사이처럼 깊은 골만 짙다"""
        s = 120 * self.swell; s = np.sign(s) * np.maximum(np.abs(s) - np.where(s > 0, .07, .12), 0)
        # 고도는 시계 방향으로 감긴 면을 앞으로 본다. 블렌더 모형은 거꾸로라, 뒤집지 않으면 손등이 뚫려 안쪽 벽이 보인다
        col = np.stack([(.833 - .085 * self.nrm[:, 1]) / .95, np.clip(.5 + s, .40, .55), np.full(len(self.at), kind / 255.)], 1); return self.at.astype(np.float32), self.nrm.astype(np.float32), self.faces[:, ::-1], col.astype(np.float32)
