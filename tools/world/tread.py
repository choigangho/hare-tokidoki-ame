"""보행 지도에서 닳음 지도를 만든다. 칸마다 가장 가까운 길바닥의 높이와 길 가장자리까지의 거리(안쪽 +, 바깥 -)를 담는다.

셰이더(FinishAge.gdshaderinc)가 밟아서 반들해진 길 가운데, 때가 끼는 가장자리, 벽 밑의 튄 흙을 고르는 데 쓴다."""
import struct
import sys
import zlib
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt

STEP = 2  # 보행 지도 두 칸을 한 칸으로 줄인다(25 cm)
VOID = -32768


def tread(walk, dest):
    raw = Path(walk).read_bytes()
    x0, y0, w, h, scale = struct.unpack('<iiIII', raw[4:24])
    grid = np.frombuffer(zlib.decompress(raw[24:]), '<i2').reshape(h, w)[::STEP, ::STEP]
    open_ = grid != VOID
    size = STEP/scale
    outside, near = distance_transform_edt(~open_, return_indices=True)
    inside = distance_transform_edt(open_)
    floor = grid[near[0], near[1]].astype('f4')*.01
    edge = np.where(open_, inside-.5, .5-outside)*size
    data = np.stack([floor, np.clip(edge, -8, 8)], -1).astype('<f2')
    h, w = floor.shape
    Path(dest).write_bytes(b'TD12'+struct.pack('<iiIII', x0, y0, w, h, scale//STEP)+zlib.compress(data.tobytes(), 6))


if __name__ == '__main__':
    out = Path(__file__).resolve().parents[2]/'game/generated'
    tread(out/'walk.bin', sys.argv[1] if len(sys.argv) > 1 else out/'tread.bin')
