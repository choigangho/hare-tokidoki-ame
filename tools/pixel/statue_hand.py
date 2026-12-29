"""동상의 손. 본편에 쓰려고 만들어 둔 여자 손 모형(뼈 열일곱 개)을 읽어, 손마디 자리만 주면 뼈를 굽혀 그 자리에 앉힌다.
모형 자리: 손목이 원점, 손가락이 -Z, 손등이 +Y. 왼손은 엄지가 +X 쪽이다."""
import json, struct
from pathlib import Path
import numpy as np
from clay import A

HOME = Path(__file__).resolve().parents[2] / "game/assets/characters/hands"
FINGERS = "Index", "Middle", "Ring", "Little"
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def read(side):
    """모형에서 살, 면, 뼈마다의 무게, 뼈 자리를 읽는다"""
    raw = (HOME / f"SM_HandRig_{side[0]}.glb").read_bytes(); n = struct.unpack("<I", raw[12:16])[0]; doc = json.loads(raw[20:20 + n]); data = raw[28 + n:]
    def get(i):
        a = doc["accessors"][i]; v = doc["bufferViews"][a["bufferView"]]; t = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]); c = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        assert v.get("byteStride", t.itemsize * c) == t.itemsize * c; return np.frombuffer(data, t, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    part = doc["meshes"][0]["primitives"][0]; at = get(part["attributes"]["POSITION"]).astype(float); j, w = get(part["attributes"]["JOINTS_0"]), get(part["attributes"]["WEIGHTS_0"]); skin = doc["skins"][0]
    names = [doc["nodes"][k]["name"].replace(side, "") for k in skin["joints"]]; weight = np.zeros((len(at), len(names))); np.add.at(weight, (np.arange(len(at))[:, None], j), w)
    bone = {m: np.linalg.inv(b.reshape(4, 4).T)[:3, 3] for m, b in zip(names, get(skin["inverseBindMatrices"]))}
    return at, get(part["indices"]).reshape(-1, 3).astype(int), {m: weight[:, k] for k, m in enumerate(names)}, bone


def turn(a, b):
    """a 를 b 로 돌리는 가장 짧은 돌림"""
    a, b = unit(a), unit(b); v = np.cross(a, b); x = A((0, -v[2], v[1]), (v[2], 0, -v[0]), (-v[1], v[0], 0)); return np.eye(3) + x + x @ x / max(1 + a @ b, 1e-6)


def reach(p, long, goal):
    """마디 길이는 지키고 끝을 goal 에 댄다. p 는 처음 자세"""
    root = p[0]; p = [np.array(q, float) for q in p]
    for _ in range(60):
        p[-1] = np.array(goal, float)
        for k in range(len(p) - 2, -1, -1): p[k] = p[k + 1] + unit(p[k] - p[k + 1]) * long[k]
        p[0] = root
        for k in range(1, len(p)): p[k] = p[k - 1] + unit(p[k] - p[k - 1]) * long[k - 1]
    return p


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


def slim(at, near, line, end, thin, calm):
    """손가락 하나를 여위게 한다. calm 만큼 마디의 울퉁불퉁함을 고르게 편다"""
    pick = np.flatnonzero(near > .02); q = at[pick]; line = [*line, end]; best = np.full(len(q), 9.); foot = q * 0; run = np.zeros(len(q)); done = 0.
    for a, b in zip(line, line[1:]):
        L = np.linalg.norm(b - a); u = (q - a) @ (b - a) / L ** 2; u = np.clip(u, 0, 1); c = a + u[:, None] * (b - a); d = np.linalg.norm(q - c, axis=1); s = d < best; best[s] = d[s]; foot[s] = c[s]; run[s] = done + u[s] * L; done += L
    bins = np.linspace(0, done, 40); mean = np.array([best[(np.abs(run - b) < done / 45)].mean() if (np.abs(run - b) < done / 45).any() else np.nan for b in bins]); good = np.isfinite(mean) & (bins > done * .22) & (bins < done * .90)
    fit = np.polyval(np.polyfit(bins[good], mean[good], 2), run); real = np.interp(run, bins[np.isfinite(mean)], mean[np.isfinite(mean)]); on = np.clip((run / done - .04) / .40, 0, 1); on = on * on * (3 - 2 * on); tip = np.clip((.95 - run / done) / .10, 0, 1)
    k = 1 + on * (thin * (1 + calm * tip * (fit / real - 1)) - 1); out = at.copy(); out[pick] = q + (foot + (q - foot) * k[:, None] - q) * np.clip(near[pick] * 1.5, 0, 1)[:, None]; return out


def pose(side, size, wrist, ahead, back, curl, goal, thumb, elbow, thin=1.16, calm=.95, palm=.93, arm=.86, cut=.23):
    """손바닥은 wrist(손목), ahead(손가락 쪽), back(손등 쪽)으로 앉힌다. curl 은 네 손가락의 (벌림, 첫째, 둘째, 끝마디 굽힘)이고, goal 에 자리를 주면 그 손가락 끝을 거기까지 뻗는다.
    thumb 는 엄지 세 마디의 자리이고 마지막이 닿을 곳이다"""
    at, faces, w, bone = read(side); chain = {f: [f + s for s in ("Proximal", "Intermediate", "Distal")] for f in FINGERS}; chain["Thumb"] = ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal"]; end = {}
    for f, c in chain.items():
        a, b = bone[c[1]], bone[c[2]]; d = unit(b - a); own = at[w[c[2]] > .9]; end[f] = b + unit(own[np.argsort((own - b) @ d)[-25:]].mean(0) - b) * ((own - b) @ d).max(); at = slim(at, sum(w[k] for k in c), [bone[k] for k in c], end[f], *((1.04, 0.) if f == "Thumb" else (thin, calm)))
    # 손목을 가늘게, 손바닥을 갸름하게. 손목이 꺾일 때 살이 접히지 않게 두 뼈의 무게를 길게 섞는다
    z = at[:, 2]; soft = lambda a, b: (lambda u: u * u * (3 - 2 * u))(np.clip((z - a) / (b - a), 0, 1)); both = w["LowerArm"] + w["Hand"]; w["LowerArm"] = both * soft(-.022, .050); w["Hand"] = both - w["LowerArm"]
    knit(at, faces, w, bone); thick = 1 + (arm - 1) * soft(-.045, .012); narrow = lambda q, k=1.: np.stack([q[..., 0] * palm * k, q[..., 1] * k, q[..., 2]], -1); hub = {k: narrow(v) for k, v in bone.items()}; at = narrow(at, thick)
    ahead = unit(A(*ahead)); up = A(*back); up = unit(up - ahead * (up @ ahead)); R = np.stack([np.cross(up, -ahead), up, -ahead], 1); move = A(*wrist); spot = {"Hand": move, "LowerArm": move}; rot = {"Hand": R, "LowerArm": turn(R @ A(0, 0, 1), A(*elbow) - move) @ R}; miss = {}; tip = {}
    for f in (*FINGERS, "Thumb"):
        c = chain[f]; rest = [bone[k] for k in c] + [end[f]]; root = move + R @ hub[c[0]] * size; long = [np.linalg.norm(b - a) * size for a, b in zip(rest, rest[1:])]; r = R
        if f == "Thumb": q = [root] + [A(*x) for x in thumb]; aim = thumb[-1]
        else:
            k = FINGERS.index(f); wide, *bend = np.radians(curl[k]); aim = goal.get(f); q = [root]; sum_ = 0.
            for b, l in zip(bend, long): sum_ += b; q.append(q[-1] + R @ A(np.sin(wide) * np.cos(sum_), -np.sin(sum_), -np.cos(wide) * np.cos(sum_)) * l)
        if aim is not None: q = reach(q, long, aim) if f == "Thumb" else arch(root, long, aim, R[:, 1], (.6, .4)); miss[f] = float(np.linalg.norm(q[-1] - A(*aim)))
        for k in range(3): r = turn(r @ (rest[k + 1] - rest[k]), q[k + 1] - q[k]) @ r; rot[c[k]] = r; spot[c[k]] = q[k]
        tip[f] = q[-1], unit(q[-1] - q[-2]), rot[c[2]] @ A(0, 1, 0)
    hub["LowerArm"] = hub["Hand"]; new = sum(w[k][:, None] * ((at - hub[k]) @ rot[k].T * size + spot[k]) for k in rot); keep = z < cut; faces = faces[keep[faces].all(1)]
    # 살을 다독인다. 엄지두덩과 손가락 뿌리는 많이, 손가락은 조금
    same, e = weld(at, faces); root = np.min([np.linalg.norm(at - hub[f + "Proximal"], axis=1) for f in FINGERS], 0); on = np.clip(np.maximum(np.clip((.020 - root) / .010, 0, 1), (w["Hand"] + w["ThumbMetacarpal"]) * 1.5), 0, 1) * np.clip((cut - .02 - z) / .02, 0, 1)
    new = spread(spread(new, same, e, 14, on), same, e, 3, np.clip((cut - .02 - z) / .02, 0, 1)); x = new[faces]; n = np.zeros((same.max() + 1, 3)); g = np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0])
    for k in range(3): np.add.at(n, same[faces[:, k]], g)
    n = unit(n)[same]; swell = ((new - spread(new, same, e, 6, np.ones(len(new)))) * n).sum(1)      # 도드라진 데와 꺼진 데
    return Hand(new, n, faces, swell, R[:, 1], tip, miss)


class Hand:
    def __init__(self, at, nrm, faces, swell, back, tip, miss): self.at, self.nrm, self.faces, self.swell, self.back, self.tip, self.miss = at, nrm, faces, swell, back, tip, miss

    def far(self, p):
        """살 겉면까지의 거리. 가까운 점의 결로 잰다"""
        p = np.asarray(p, float); flat = p.reshape(-1, 3); near = self.at[np.linalg.norm(self.at - flat.mean(0), axis=1) < .03]; n = self.nrm[np.linalg.norm(self.at - flat.mean(0), axis=1) < .03]; k = np.argmin(((flat[:, None] - near[None]) ** 2).sum(2), 1); return ((flat - near[k]) * n[k]).sum(1).reshape(p.shape[:-1])

    def mesh(self, kind):
        """그늘은 손바닥 쪽이 조금 짙다"""
        col = np.stack([.890 + .030 * (self.nrm @ self.back), np.clip(.53 + 120 * self.swell, .45, .80), np.full(len(self.at), kind / 255.)], 1); return self.at.astype(np.float32), self.nrm.astype(np.float32), self.faces, col.astype(np.float32)
