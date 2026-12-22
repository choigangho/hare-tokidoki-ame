"""N236→N216 수동 판독점으로 상대 위치를 추정한다. 사진 목록 좌표는 사용하지 않는다."""
import argparse

import numpy as np
from scipy.optimize import least_squares

from photo_measure import depths, rays


def ray(heading, x, y):
    # 475px로 축소해 읽은 H090, H270. 아래 계산 순서는 골목의 동, 북, 높이.
    east, up, south = rays(np.array([[x, y]]) * 640 / 475, heading)[0]
    return np.array([east, -south, up])


def estimate(eye):
    first = np.array([4.91, -1.6, -6.14 + eye])

    def residual(params):
        u, v, floor, heading = params
        camera = np.array([u, v, floor + eye])
        errors = []
        # 초록 배관 하단과 상단. 하단만 노면 위에 있다고 가정한다.
        for x, y, bx, by in [(194, 256, 65, 212), (211, 232, 52, 164)]:
            a = ray(90 - 1.38, x, y)
            b = ray(270 + heading, bx, by)
            d, e = depths(a[None, :], b[None, :], camera - first)
            point = first + d * a
            errors.extend((point - camera - e * b) / .05)
            if x == 194:
                grade = (floor + 6.14) / (u - first[0])
                errors.append((point[2] + 6.14 - grade * (point[0] - first[0])) / .09)
        # N231 파란 구조물 위아래와 N236 굽이. 기존 모델의 오차도 포함된다.
        for anchor, x, y in [([3.35, -2.9, -4.395], 90, 87),
                             ([3.35, -2.9, -6.29], 95, 146),
                             ([4.91, -1.6, -6.14], 109, 145)]:
            vec = anchor - camera
            errors.extend((vec / np.linalg.norm(vec) - ray(270 + heading, x, y)) / .025)
        return errors

    result = least_squares(residual, [12, 1.5, -7.3, 0], bounds=(
        [5., -10., -12., -30.], [35., 15., -4., 30.]))
    if not result.success:
        raise ValueError(result.message)
    return result.x


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--eye", type=float, default=1.6)
    u, v, h, yaw = estimate(parser.parse_args().eye)
    distance = np.hypot(u - 4.91, v + 1.6)
    print(f"N216 ({u:.3f}, {v:.3f}, {h:.3f}) 방위 {yaw:.3f}° "
          f"수평 {distance:.2f}m 하강 {-6.14-h:.2f}m 경사 {(-6.14-h)/distance:.1%}")
