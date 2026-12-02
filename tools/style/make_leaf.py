# 잎 한 장 무늬(코드 생성): 알파 = 잎 모양, 색 = 잎맥·가장자리 밝기(꼭짓점 색에 곱함).
#   python3 tools/style/make_leaf.py assets/style/leaf.png
import sys, numpy as np
from PIL import Image, ImageFilter
N = 512
y, x = np.mgrid[0:N, 0:N] / (N - 1)
u = x * 2 - 1                    # -1 꼭지 … 1 끝
v = (y * 2 - 1) / 0.85           # 판 높이에 맞춤
t = (u + 1) / 2
half = 0.92 * np.sin(np.pi * np.clip(t, 0, 1) ** 0.7) ** 1.3   # 잎 반폭
half += 0.012 * np.sin(t * 70) * (t > 0.1)                                     # 가장자리 톱니
inside = np.abs(v) < half
edge = np.clip((half - np.abs(v)) / 0.08, 0, 1)
a = (inside & (u > -0.97) & (u < 0.98)).astype(float)
# 잎자루
a = np.maximum(a, ((np.abs(v) < 0.035) & (u < -0.85) & (u > -1.0)).astype(float))
rng = np.random.default_rng(3)
mid = np.exp(-(v / 0.03) ** 2)
side = 0.0
for k in range(9):
    s0 = -0.75 + k * 0.19
    line = np.abs((u - s0) - np.abs(v) * 0.9)          # 비스듬한 곁맥
    side = np.maximum(side, np.exp(-(line / 0.018) ** 2) * (np.abs(v) < half * 0.9) * (u > s0))
blot = np.array(Image.fromarray((rng.random((32, 32)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255.0
lum = 0.82 + 0.10 * mid + 0.05 * side - 0.18 * (1 - edge) + 0.10 * (blot - 0.5) + 0.08 * (v < 0) * 0
lum = np.clip(lum + 0.12, 0, 1.0)
rgb = np.stack([lum, lum, lum], -1)
img = Image.fromarray((np.dstack([rgb, a]) * 255).astype(np.uint8))
img = img.filter(ImageFilter.GaussianBlur(0.6))
img.save(sys.argv[1])
print("wrote", sys.argv[1])
