# 화풍 B(손그림)용 붓 질감을 코드로 만든다. 이어 붙여도 이음매 없는 512x512 RGBA 한 장.
#   python3 tools/style/make_brush.py assets/style/brush.png
# R: 크게 번진 얼룩   G: 둥근 붓 자국(여러 방향)   B: 가로로 긴 붓 자국   A: 종이 결·잔점
import sys
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(3)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)


def wrapdist(a, b):
    d = np.abs(a - b)
    return np.minimum(d, N - d)


def dabs(count, rmin, rmax, elong, ang_spread, base_ang=0.0, soft=0.35):
    img = np.full((N, N), 0.5, np.float32)
    for _ in range(count):
        cx, cy = rng.uniform(0, N, 2)
        r = rng.uniform(rmin, rmax)
        a = base_ang + rng.uniform(-ang_spread, ang_spread)
        el = rng.uniform(*elong)
        v = rng.uniform(0.15, 0.85)
        # 작은 창 안에서만 계산(이어 붙임 고려)
        R = int(r * el) + 3
        xs = (np.arange(int(cx) - R, int(cx) + R) % N)
        ys = (np.arange(int(cy) - R, int(cy) + R) % N)
        X, Y = np.meshgrid(xs, ys)
        dx = (X - cx + N / 2) % N - N / 2
        dy = (Y - cy + N / 2) % N - N / 2
        u = (dx * np.cos(a) + dy * np.sin(a)) / (r * el)
        w = (-dx * np.sin(a) + dy * np.cos(a)) / r
        # 붓 털 줄무늬: 길이 방향 따라 가는 줄
        bristle = 0.85 + 0.15 * np.sin(w * rng.uniform(6, 11) + rng.uniform(0, 6.28))
        d = np.sqrt(u * u + w * w)
        alpha = np.clip((1 - d) / soft, 0, 1) * rng.uniform(0.5, 0.95)
        sub = img[np.ix_(ys, xs)]
        img[np.ix_(ys, xs)] = sub * (1 - alpha) + v * bristle * alpha
    return img


def blur_wrap(img, k):
    f = np.fft.fft2(img)
    fy = np.fft.fftfreq(N)[:, None]
    fx = np.fft.fftfreq(N)[None, :]
    g = np.exp(-(fx ** 2 + fy ** 2) * (2 * np.pi * k) ** 2 / 2)
    return np.real(np.fft.ifft2(f * g)).astype(np.float32)


def norm(img):
    img = img - img.mean()
    img = img / (np.abs(img).max() + 1e-6) * 0.48
    return img + 0.5


def fbm():
    out = np.zeros((N, N), np.float32)
    amp = 1.0
    for oc in range(5):
        n = rng.standard_normal((N, N)).astype(np.float32)
        out += blur_wrap(n, 40 / (2 ** oc)) * amp * (2 ** oc) ** 0.5
        amp *= 0.55
    return out


R = norm(fbm())
R = norm(dabs(260, 22, 46, (1.0, 1.6), 3.14, soft=0.7) * 0.5 + R * 0.5)
G = norm(dabs(2200, 6, 13, (1.2, 2.2), 3.14, soft=0.45))
B = norm(dabs(1800, 4, 8, (3.0, 6.0), 0.15, soft=0.4))
grain = rng.standard_normal((N, N)).astype(np.float32)
A = norm(blur_wrap(grain, 0.7) * 0.7 + blur_wrap(grain, 2.5) * 0.3)

img = np.stack([R, G, B, A], -1)
Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
print("brush", sys.argv[1], [round(float(c.std()), 3) for c in (R, G, B, A)])
