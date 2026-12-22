"""정사각형 원본의 시선, 지면 투영, 두 시점 깊이와 지점별 계산 캐시."""
import hashlib
import os
from pathlib import Path
from tempfile import NamedTemporaryFile
from zipfile import BadZipFile

import numpy as np
from n288 import frame

ROOT = Path.home() / ".cache/onomichi"


def rays(xy, heading, pitch=-25, size=640, fov=90):
    """동·위·남 단위벡터. 좌상단 화소 중심을 (0,0)으로 센다."""
    xy = np.asarray(xy, dtype=float)
    if xy.ndim != 2 or xy.shape[1] != 2 or size <= 0 or not 0 < fov < 180:
        raise ValueError("사진 좌표나 화각 오류")
    focal = size / (2 * np.tan(np.radians(fov / 2))) if fov != 90 else size / 2
    v = np.column_stack((xy - (size-1)/2, np.full(len(xy), focal))) @ frame(heading, pitch)
    return v / np.linalg.norm(v, axis=1)[:, None]


def ground(directions, eye, slope):
    """카메라 아래를 원점으로 한다. slope는 동·남 방향의 지면 상승률."""
    a = np.asarray(directions, dtype=float)
    below = a[:, [0, 2]] @ slope - a[:, 1]
    if not np.isfinite(eye) or eye <= 0 or not np.all(np.isfinite(below) & (below > 1e-6)):
        raise ValueError("눈높이 또는 지면 교차 오류")
    return a * (eye / below[:, None]) + [0, eye, 0]


def depths(a, b, t):
    """같은 축의 두 단위 시선과 카메라 변위 t. 음수 깊이는 후방이다."""
    cosine = (a*b).sum(axis=1)
    d = (a@t - cosine * (b@t)) / np.maximum(1 - cosine**2, 1e-12)
    return d, d*cosine - b@t


def triangulate(a, b, t):
    """두 시선의 중간점과 어긋난 거리. 첫 카메라 기준."""
    if np.any(np.linalg.norm(np.cross(a, b), axis=1) < 1e-4):
        raise ValueError("시선이 거의 평행함")
    d, e = depths(a, b, t)
    if not np.all((d > 0) & (e > 0)):
        raise ValueError("카메라 뒤의 점")
    left, right = a*d[:, None], t + b*e[:, None]
    return (left+right)/2, np.linalg.norm(left-right, axis=1)


def signature(paths):
    """경로를 옮겨도 같은 이름과 내용이면 재사용한다."""
    h = hashlib.sha256()
    for path in paths:
        h.update(path.name.encode() + b'\0')
        h.update(hashlib.sha256(path.read_bytes()).digest())
    return h.hexdigest()


def cached(label, key, compute, directory):
    """데이터와 지문을 함께 원자적으로 교체한다. 캐시가 깨지면 다시 계산한다."""
    if directory is None:
        return compute()
    path = directory / (label + ".npz")
    try:
        with np.load(path, allow_pickle=False) as data:
            if data["key"].item() == key:
                return tuple(data[str(i)] for i in range(len(data.files)-1))
    except (OSError, EOFError, ValueError, BadZipFile, KeyError):
        pass
    values = compute()
    directory.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=directory, delete=False) as f:
        temp = Path(f.name)
        try:
            np.savez(f, key=key, **{str(i): v for i, v in enumerate(values)})
            f.flush()
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)
    return values
