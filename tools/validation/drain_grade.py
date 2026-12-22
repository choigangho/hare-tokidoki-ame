"""N228·231·236 원본 24장에서 카메라 간 경사와 이동 거리를 추정한다.

사용법: python3 tools/validation/drain_grade.py 사진폴더
numpy, Pillow, scipy, scikit-image 필요. 모델 좌표와 목록 표고는 사용하지 않는다.
"""
import argparse
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.distance import cdist
from scipy.spatial.transform import Rotation
from skimage.feature import SIFT

from n288 import read
from photo_measure import ROOT, cached, depths, rays, signature


def features(folder, point):
    directions, desc = [], []
    for h in range(0, 360, 45):
        image = read(folder / f"N{point}_h{h:03}_p-25.jpg")
        sift = SIFT(upsampling=1, c_dog=.007)
        sift.detect_and_extract(image / 255.)
        y, x = sift.positions.T
        use = (y > 25) & (y < 580) & (x > 45) & (x < 595)
        directions.append(rays(sift.positions[use, ::-1], h))
        desc.append(sift.descriptors[use])
    return np.concatenate(directions), np.concatenate(desc)


def matches(first, second):
    a, left = first
    b, right = second
    pairs = []
    for start in range(0, len(left), 400):
        distances = cdist(left[start:start+400], right, "sqeuclidean")
        best = distances.argmin(axis=1)
        rows = np.arange(len(best))
        nearest = distances[rows, best]
        distances[rows, best] = np.inf
        for row in np.flatnonzero(nearest < .78**2 * distances.min(axis=1)):
            pairs.append((start + row, best[row]))
    if len(pairs) < 30:
        raise ValueError("대응점 부족")
    i, j = np.array(pairs).T
    return a[i], b[j]


def geometry(params, b):
    yaw, angle, grade = params
    return (np.array([np.cos(angle), -grade, np.sin(angle)]),
            Rotation.from_rotvec([0, -yaw, 0]).apply(b))


def estimate(a, b):
    # 수평 이동 1 단위. 두 광선과 이동 벡터가 한 평면에 놓이도록 맞춘다.
    def residual(params):
        t, v = geometry(params, b)
        normal = np.cross(t, a)
        return (normal*v).sum(axis=1) / np.maximum(np.linalg.norm(normal, axis=1), 1e-10)

    best = 0
    solution = None
    for yaw in np.arange(-.4, .41, .1):
        for grade in [.1, .45]:
            result = least_squares(residual, [yaw, .18, grade], loss="cauchy",
                                   bounds=([-.65, -.55, -.5], [.65, .92, .82]),
                                   f_scale=.006)
            t, v = geometry(result.x, b)
            d, e = depths(a, v, t)
            good = (abs(result.fun) < .007) & (d > 0) & (e > 0) & (d < 20)
            if good.sum() > best:
                best = good.sum()
                solution = result.x
    if best < 30:
        raise ValueError("안정적인 상대 위치를 찾지 못함")
    return solution, best


def distances(params, headings, xy, eye):
    a = rays(xy[:, :2], headings[0])
    t, b = geometry(params, rays(xy[:, 2:], headings[1]))
    d, e = depths(a, b, t)
    if np.any(d <= 0) or np.any(e <= 0):
        raise ValueError("노면 기준점이 카메라 뒤로 투영됨")
    points = a*d[:, None]
    # 두 촬영점 사이의 노면을 한 경사면으로 근사한다.
    along = points[:, [0, 2]] @ t[[0, 2]]
    below = -points[:, 1] - along*params[2]
    if np.any(below <= 0):
        raise ValueError("노면 기준점이 눈높이보다 높음")
    return eye/below


def measure_pair(folder, start, end, directory):
    import scipy
    import skimage
    code = signature([Path(__file__).with_name(name) for name in
                      ("drain_grade.py", "photo_measure.py", "n288.py")])
    code += repr((np.__version__, scipy.__version__, skimage.__version__))

    def fingerprint(point):
        return code + signature(folder / f"N{point}_h{h:03}_p-25.jpg"
                                for h in range(0, 360, 45))

    keys = [fingerprint(point) for point in (start, end)]

    def solve():
        def get(point, key):
            return cached(f"N{point}_features", key, lambda: features(folder, point), directory)
        a, b = matches(get(start, keys[0]), get(end, keys[1]))
        params, count = estimate(a, b)
        return params, count, len(a)

    return cached(f"N{start}_N{end}_pose", "".join(keys), solve, directory)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, nargs="?", default=ROOT / "photos")
    parser.add_argument("--no-cache", action="store_true")
    parser.add_argument("--eye", type=float, default=1.6)
    args = parser.parse_args()
    # 두 원본에서 판독한 맨홀, 배수로 끝과 모서리, 주황색 노면 표시 중심.
    pairs = [
        (228, 231, (90, 315), [[310, 526, 241, 476], [210, 449, 396, 461],
                               [255, 454, 364, 486], [269, 423, 404, 538]]),
        (231, 236, (135, 270), [[326, 473, 331, 401]]),
    ]
    directory = None if args.no_cache else ROOT / "analysis"
    total = 0.
    for start, end, headings, xy in pairs:
        params, count, candidates = measure_pair(args.folder, start, end, directory)
        scale = distances(params, headings, np.array(xy), args.eye)
        length = np.median(scale)
        total += length * params[2]
        print(f"N{start}→N{end} 대응 {count}/{candidates}, 상대 방위 {np.degrees(params[0]):.2f}°, "
              f"내리막 {params[2]:.1%}, 수평 {length:.2f}m, 하강 {length*params[2]:.2f}m")
    print(f"눈높이 {args.eye:.2f}m 가정 시 총 하강 {total:.2f}m")


if __name__ == "__main__":
    main()
