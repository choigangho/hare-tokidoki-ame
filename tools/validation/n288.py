"""N288 수평 8면의 겹침 각도와 지면 기준점을 원본 파일에서 재측정한다."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates
from scipy.optimize import minimize_scalar


def frame(yaw, pitch=0):
    """사진의 오른쪽, 아래쪽, 전방을 동쪽·위·남쪽 좌표계로 표현한다."""
    a, b = np.radians([yaw, pitch])
    forward = np.array([np.sin(a), 0, -np.cos(a)])
    up = np.array([0, 1, 0])
    return np.array([
        [np.cos(a), 0, np.sin(a)],
        forward * np.sin(b) - up * np.cos(b),
        forward * np.cos(b) + up * np.sin(b),
    ])


def read(path):
    with Image.open(path) as image:
        if image.size != (640, 640):
            raise ValueError(f"{path}: 640×640 필요")
        return np.asarray(image.convert("RGB"), dtype=float).mean(axis=2)


def overlap(left, right):
    # 가장자리와 저작권 표기가 있는 아래쪽을 피한다.
    y, x = np.mgrid[60:580:3, 345:605:3]

    def error(angle, focal=320):
        pixels = np.stack([x - 319.5, y - 319.5, np.full_like(x, focal, dtype=float)], axis=2)
        rays = pixels @ frame(0) @ frame(angle).T
        xy = 319.5 + rays[:, :, :2] * focal / rays[:, :, 2:]
        other = map_coordinates(right, xy[:, :, ::-1].transpose(2, 0, 1), order=1)
        return np.abs(other - left[y, x]).mean()

    # 두 값은 독립적으로 추정하지 못하므로 하나씩 고정하여 진단한다.
    yaw = minimize_scalar(error, bounds=(40, 50), method="bounded")
    focal = minimize_scalar(lambda f: error(45, f), bounds=(295, 350), method="bounded")
    return yaw.x, focal.x


def features(folder, station):
    from skimage.feature import SIFT

    rays, descriptors = [], []
    for yaw in range(0, 360, 45):
        detector = SIFT(upsampling=1, c_dog=.007)
        detector.detect_and_extract(read(folder / f"N{station}_h{yaw:03d}_p+00.jpg") / 255)
        y, x = detector.positions.T
        keep = (y < 578) & (x > 32) & (x < 608)
        coords = np.stack([x - 319.5, y - 319.5, x*0 + 320.65], axis=1)
        directions = coords[keep] @ frame(yaw)
        rays.append(directions / np.linalg.norm(directions, axis=1)[:, None])
        descriptors.append(detector.descriptors[keep])
    return np.concatenate(rays), np.concatenate(descriptors)


def bearing(source, target):
    """공통 방위를 가정한다. 대응 광선 쌍의 평면이 만나는 이동축만 구한다."""
    from scipy.spatial.distance import cdist

    a, da = source
    b, db = target
    matches = []
    for start in range(0, len(a), 256):
        chunk = da[start:start+256]
        distances = cdist(chunk, db)
        nearest = distances.argmin(1)
        best = distances[np.arange(len(chunk)), nearest]
        # 두 사진에 겹쳐 등장한 같은 방향은 두 번째 후보에서 제외한다.
        distances[b[nearest] @ b.T > .9997] = np.inf
        keep = best < .71 * distances.min(1)
        matches.extend(zip(a[start:start+256][keep], b[nearest[keep]]))
    if len(matches) < 8:
        return None
    u, v = np.array(matches).transpose(1, 0, 2)
    normals = np.cross(u, v)
    mask = np.linalg.norm(normals, axis=1) > .085
    w = normals[mask]
    if len(w) < 8:
        return None
    w /= np.linalg.norm(w, axis=1)[:, None]
    rng = np.random.default_rng(288)
    pairs = rng.integers(len(w), size=(2, 2000))
    axes = np.cross(w[pairs[0]], w[pairs[1]])
    axes = axes[np.linalg.norm(axes, axis=1) > 1e-7]
    if not len(axes):
        return None
    axes /= np.linalg.norm(axes, axis=1)[:, None]
    axis = axes[np.argmax((abs(w @ axes.T) < .025).sum(0))]
    for _ in range(3):
        ok = abs(w @ axis) < .035
        if ok.sum() < 8:
            return None
        axis = np.linalg.svd(w[ok], full_matrices=False)[2][-1]
    if np.median((u[mask] - v[mask])[ok] @ axis) < 0:
        axis = -axis
    yaw = np.degrees(np.arctan2(axis[0], -axis[2])) % 360
    return f"{yaw:.2f}°  후보 {len(w)}쌍 중 {ok.sum()}쌍"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--render", action="store_true", help="Godot --n288 --ring 결과 사용")
    parser.add_argument("--neighbors", action="store_true", help="인접 지점의 상대 방위 추정")
    args = parser.parse_args()
    files = [f"hare-town-{i}.png" if args.render else f"N288_h{i*45:03d}_p+00.jpg"
             for i in range(8)]
    images = [read(args.folder / name) for name in files]
    for i, left in enumerate(images):
        angle, focal = overlap(left, images[(i + 1) % 8])
        print(f"{i*45:03d} → {(i+1)*45%360:03d}   f=320일 때 {angle:.3f}°   45°일 때 {focal:.2f}px")
    if args.render:
        return
    if args.neighbors:
        source = features(args.folder, 288)
        for station in (287, 291, 292):
            estimate = bearing(source, features(args.folder, station))
            print(f"N288 → N{station}", estimate or "대응점 부족")
    # p-25 사진을 520×520으로 표시해 직접 읽은 첫 단 하단 양 끝.
    # 가려진 목조집 쪽 끝은 직선을 연장한 추정치다. 같은 평면에만 적용한다.
    for yaw, points in [(315, [(256, 414), (417, 377)]), (90, [(254, 508), (291, 370)])]:
        for x, y in points:
            ray = np.array([x*640/520 - 319.5, y*640/520 - 319.5, 320]) @ frame(yaw, -25)
            point = ray * (-1.56 / ray[1])
            print(f"H{yaw:03d} ({x}, {y})   카메라 기준 평면 좌표 {point[0]:.3f}, {point[2]:.3f} m")


if __name__ == "__main__":
    main()
