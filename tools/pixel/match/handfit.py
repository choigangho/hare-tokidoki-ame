"""Godot으로 출력한 손뼈를 같은 시점에서 돌려 보고, 관측한 손 모양에 맞춘다."""
import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation

from fit import rx, rz
from take import axes

DIGITS = ("thumb", "index", "middle", "ring", "pinky")
PALM = [2, 5, 9, 13, 17]


def project(camera, size):
    c = np.array(camera, dtype=float)
    x, y, z = axes(c[None])
    basis = np.stack([x[0], -y[0], z[0]])
    lens = size[1] / (2 * np.tan(np.deg2rad(c[6]) / 2))

    def pixels(world):
        p = (world - c[:3]) @ basis.T
        if np.any(p[..., 2] <= 0):
            raise ValueError("카메라 뒤의 관절")
        return p[..., :2] / p[..., 2:] * lens + np.asarray(size) / 2
    return pixels


class Hand:
    """Reel.pose_hands의 적용 순서와 부호를 사용한다. 단위는 도, 미터."""
    def __init__(self, bones, side, controls, *, wrap_thumb=False):
        self.wrap_thumb = wrap_thumb
        if side not in ("L", "R"):
            raise ValueError(side)
        self.sign = 1 if side == "L" else -1
        suffix = "_" + side.lower()
        names = ["hand"] + [d + "_" + j for d in DIGITS
                            for j in ("01", "02", "03", "04_leaf")]
        self.ref = np.asarray(controls, dtype=float)
        self.orig = np.array([bones[k + suffix][:3] for k in names])
        self.wrist = self.orig[0]
        v = self.wrist - np.array(bones["lowerarm" + suffix][:3])
        if np.linalg.norm(v) < 1e-6:
            raise ValueError("아래팔의 방향 없음")
        self.axis = v / np.linalg.norm(v) * self.sign
        q = [bones[k + suffix][3:7] for k in names]
        self.rot = Rotation.from_quat(q).as_matrix()
        self.base = self.rot[0] @ self.bend(self.ref).T
        self.joints = self.rot[1:].reshape(5, 4, 3, 3)
        self.phalanges = self.orig[1:].reshape(5, 4, 3)
        self.curl = np.array([[.42, .56, .46]] + [[1.31, 1.67, 1.05]] * 4)

    def bend(self, controls):
        _, flex, tilt = np.deg2rad(controls[:3])
        return rz(-self.sign * flex) @ rx(tilt)

    def thumb(self, controls, wrap):
        start = Rotation.from_rotvec(np.outer(self.curl[0] * controls[3], [1., 0., 0.]))
        if not wrap:
            return start.as_matrix()
        # Reel의 smoothstep과 짧은 호의 구면 선형 보간을 그대로 적용한다.
        x = np.clip((min(controls[3:5]) - .63) / .31, 0., 1.)
        arc = np.array([[-.112, 0, -.083], [1.042, 0, .290], [.875, 0, -.247]])
        arc[:, 2] *= self.sign
        delta = start.inv() * Rotation.from_rotvec(arc)
        return (start * Rotation.from_rotvec(delta.as_rotvec() * x*x*(3-2*x))).as_matrix()

    def pose(self, controls, *, wrap_thumb=None):
        twist = np.deg2rad(controls[0] - self.ref[0]) * self.axis
        orient = Rotation.from_rotvec(twist).as_matrix() @ self.base @ self.bend(controls)
        delta = orient @ self.rot[0].T
        points = np.empty_like(self.phalanges)
        points[:, 0] = self.wrist + (self.phalanges[:, 0] - self.wrist) @ delta.T
        bends = rx(self.curl * (np.asarray(controls[3:]) - self.ref[3:])[:, None])
        if wrap_thumb is None:
            wrap_thumb = self.wrap_thumb
        if wrap_thumb or self.wrap_thumb:
            base = self.thumb(self.ref, self.wrap_thumb)
            bends[0] = base.swapaxes(1, 2) @ self.thumb(controls, wrap_thumb)
        for j in range(3):
            r = self.joints[:, j]
            delta = delta @ r @ bends[:, j] @ r.swapaxes(1, 2)
            segment = self.phalanges[:, j+1] - self.phalanges[:, j]
            points[:, j+1] = points[:, j] + (delta @ segment[:, :, None])[:, :, 0]
        return np.vstack([self.wrist, points.reshape(-1, 3)])


def offsets(points, ids=PALM):
    return points[ids, :2] - points[0, :2]


def fit(hand, pixels, xy, digits=False):
    """한 프레임의 후보. 상대 위치를 사용하고 크기는 제한된 범위에서만 보정한다."""
    n = 8 if digits else 3
    ids = list(range(1, 21)) if digits else PALM
    target = offsets(xy, ids)
    if not np.isfinite(target).all() or np.linalg.norm(xy[5, :2] - xy[17, :2]) < 7:
        raise ValueError("손바닥 단서 부족")
    size = np.median(np.linalg.norm(offsets(xy), axis=1))
    sigma = max(1.5, size * .10)
    std = np.array([42, 19, 14, .24, .20, .20, .20, .20])
    limits = np.array([87, 38, 26] + [1] * 5)

    def residual(x):
        controls = np.r_[x[:n], hand.ref[n:]]
        pred = offsets(pixels(hand.pose(controls)), ids)
        prior = (x[:n] - hand.ref[:n]) / std[:n]
        return np.r_[((x[-1] * pred - target) / sigma).ravel(), prior, (x[-1]-1)/.20]

    lo = np.r_[-limits[:3], np.zeros(n-3), .68]
    hi = np.r_[limits[:n], 1.36]
    start = np.clip(np.r_[hand.ref[:n], 1.], lo, hi)
    solution = least_squares(residual, start, bounds=(lo, hi), loss="soft_l1", max_nfev=40)
    return np.r_[solution.x[:n], hand.ref[n:]]


def track(previous, current, a, b):
    """같은 컷의 관측 쌍만 입력한다. 매 프레임 검출 위치에서 다시 시작한다."""
    import cv2 as cv
    start = np.ascontiguousarray(a, np.float32).reshape(-1, 1, 2)
    params = dict(winSize=(13, 13), maxLevel=2)
    end, ok, err = cv.calcOpticalFlowPyrLK(previous, current, start, None, **params)
    back, rev, _ = cv.calcOpticalFlowPyrLK(current, previous, end, None, **params)
    fb = np.linalg.norm(back - start, axis=2)[:, 0]
    diff = np.linalg.norm(end[:, 0] - b, axis=1)
    inside = np.ones(len(start), bool)
    for img, pts in [(previous, start[:, 0]), (current, end[:, 0]), (current, b)]:
        inside &= np.all((pts >= 0) & (pts < img.shape[1::-1]), axis=1)
    return inside & (ok & rev).ravel().astype(bool) & (err.ravel() < 25) & (fb <= 1.5) & (diff <= 7)


def candidate(hand, pixels, a, b, tracked, *, digits=False):
    """한 인물의 같은 손에 대한 두 관측에서 후보를 구한다. 불확실하면 None."""
    ids = [0, *PALM]
    if (np.count_nonzero(tracked) < 3 or not np.isfinite(a[ids, :3]).all()
            or not np.isfinite(b[ids, :3]).all() or a[ids, 2].mean() < 3.2
            or b[ids, 2].mean() < .50 or np.linalg.norm(a[5, :2] - a[17, :2]) < 8
            or np.linalg.norm(b[5, :2] - b[17, :2]) < 7
            or np.linalg.norm(pixels(hand.wrist) - a[0, :2]) > 24
            or np.median(np.linalg.norm(a[ids, :2] - b[ids, :2], axis=1)) > 7):
        return None
    if digits and not (np.isfinite(a[:, :2]).all() and np.isfinite(b[:, :2]).all()):
        return None
    x, y = [fit(hand, pixels, obs, digits) for obs in (a, b)]
    if abs(x[0] - y[0]) > 18:
        return None
    return (x + y) / 2
