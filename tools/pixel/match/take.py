"""한 샷의 관절과 촬영 경로를 같은 원본 프레임 번호로 푼다. 입력과 결과는 작업 폴더에 둔다."""
import argparse
import json
from pathlib import Path

import numpy as np

from ann import P
from fit import pchip, pose, solve, KP
from where import WORK, ROOT


def axes(camera):
    eye = camera[:, :3]
    front = camera[:, 3:6] - eye
    right = np.cross(front, [0., 1., 0.])
    for v in (front, right):
        size = np.linalg.norm(v, axis=1, keepdims=True)
        if np.any(size < 1e-7):
            raise ValueError("카메라 방향 확인 필요")
        v /= size
    up = np.cross(right, front)
    if camera.shape[1] == 8:
        angle = camera[:, 7:8]
        c, s = np.cos(angle), np.sin(angle)
        right, up = c*right - s*up, s*right + c*up
    return right, up, front


def fit_actor(actor, frames, camera, center, fps):
    marks = {int(k): P(v) if isinstance(v, str) else v for k, v in actor["marks"].items()}
    keys = sorted(marks)
    if len(keys) < 2 or keys[0] != frames[0] or keys[-1] != frames[-1]:
        raise ValueError("처음과 끝을 포함해 두 장 이상 측정 필요")
    indices = [frames.index(k) for k in keys]
    cam = camera[indices]
    right, up, front = axes(cam)
    focal = center[1]/np.tan(np.deg2rad(cam[:, 6])/2)

    def project(pos):
        delta = pos - cam[:, :3]
        x, y, z = [(delta * a).sum(-1) for a in (right, up, front)]
        return center + np.stack([x, -y], -1) * (focal / np.maximum(z, .01))[..., None]

    def seed(i, mark, row):
        # 가려진 발을 관측값으로 추가하지 않는다. 첫 추정에서만 골반 아래에 둔다.
        for field, start in (("pv", 0), ("aL", 18), ("aR", 21)):
            pt = mark.get(field, mark.get("pv", mark.get("hd")))
            if pt is None:
                raise ValueError(f"{keys[i]}에서 최소 하나의 기준 관절 필요")
            dx, dy = (pt - center) / focal[i]
            ray = front[i] + dx*right[i] - dy*up[i]
            origin = cam[i, :3]
            depth = np.linalg.norm(cam[i, 3:6] - origin)
            if abs(ray[2]) > 1e-6 and -origin[2]/ray[2] > 0:
                depth = -origin[2]/ray[2]
            point = origin + depth * ray
            row[start] = point[0]
            row[start + (1 if start == 0 else 2)] = point[2]

    air = {(k, side) for side, spans in actor.get("air", {}).items()
           for a, b in spans for k in keys if a <= k <= b}
    times = np.array(indices) / fps
    _, _, x, _, error = solve(marks, air, clock=times, project=project, seed=seed)
    rows = pose(pchip(times, x, np.arange(len(frames))/fps))
    report = {}
    for k, e in zip(keys, error):
        report[k] = {joint: round(float(d), 2) if np.isfinite(d) else None
                     for joint, d in zip(KP, e)}
    return rows, report


def build(spec):
    fps = spec["fps"]
    start, end = spec["range"]
    holds = set(spec.get("holds", []))
    if fps <= 0 or start >= end or any(not start < k <= end for k in holds):
        raise ValueError("프레임 범위와 중복 번호 확인 필요")
    frames = [k for k in range(start, end+1) if k not in holds]
    lookup = np.searchsorted(frames, np.arange(start, end+1), side="right") - 1
    center = np.array(spec["size"], dtype=float)/2
    points = sorted((int(k), v) for k, v in spec["camera"].items())
    if len(points) > 1 and (points[0][0], points[-1][0]) != (start, frames[-1]):
        raise ValueError("움직이는 카메라의 처음과 끝 필요")
    ix = [frames.index(k) for k, _ in points]
    samples = np.array([v for _, v in points], dtype=float)
    if samples.shape not in ((len(ix), 7), (len(ix), 8)) or not np.isfinite(samples).all() or np.any(
            (samples[:, 6] <= 0) | (samples[:, 6] >= 180)):
        raise ValueError("카메라 값 확인 필요")
    camera = np.stack([np.interp(np.arange(len(frames)), ix, col) for col in samples.T], 1)
    axes(camera)
    out = {"fps": fps, "camera": camera[lookup].tolist()}
    report = {}
    for actor in ("n", "f"):
        rows, report[actor] = fit_actor(spec[actor], frames, camera, center, fps)
        out[actor] = [rows[i] for i in lookup]
    return out, report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spec", type=Path)
    args = parser.parse_args()
    folder = WORK / args.spec.stem
    if folder.resolve().is_relative_to(ROOT.resolve()):
        parser.error("MATCH_WORK는 저장소 밖에 둔다")
    data, errors = build(json.loads(args.spec.read_text()))
    folder.mkdir(parents=True, exist_ok=True)
    for name, value in (("track", data), ("errors", errors)):
        (folder / (name+".json")).write_text(json.dumps(value, allow_nan=False))
    print(folder, len(data["n"]), "frames")
