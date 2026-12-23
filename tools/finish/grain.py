"""공통 마감 그림을 만든다. r·g 요철은 finish_detail.png 의 것을 쓰고, b 결은 방향이 없는 얼룩과 알갱이로 새로 만든다.

콘크리트 거푸집 사진에서 얻은 예전 결은 세로줄이 있어 칠한 쇠나 종이도 나무처럼 보였다."""
from pathlib import Path

import numpy as np
from PIL import Image

GEN = Path(__file__).resolve().parents[2]/'game/assets/textures/gen'
SIZE = 1024


def cloud(rng, slope, low, high):
    """이음매 없이 이어지는 잡음. slope 가 클수록 덩어리가 크다."""
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(SIZE, 1/SIZE), np.fft.fftfreq(SIZE, 1/SIZE)))
    band = np.where((f >= low) & (f <= high), np.maximum(f, 1)**-slope, 0)
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((SIZE, SIZE)))*band).real
    return a/a.std()


rng = np.random.default_rng(1223)
blot = cloud(rng, 1.25, 3, 400)
sand = cloud(rng, .35, 60, 420)
# 곳곳에 난 작은 구멍과 튄 자국
spots = np.minimum(0, 2.1-cloud(rng, .9, 25, 160))*-1
grain = .75*blot+.55*sand-1.6*spots
grain = np.clip((grain-grain.mean())/grain.std(), -3.2, 3.2)*.085+.5
old = Image.open(GEN/'finish_detail.png').convert('RGB').resize((SIZE, SIZE), Image.LANCZOS)
out = np.asarray(old).copy()
out[..., 2] = np.round(grain*255).astype('u1')
Image.fromarray(out).save(GEN/'finish_grain.png')
