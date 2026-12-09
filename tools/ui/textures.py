"""등사 화면용 바탕 재료: 갱지 결(paper.png), 빨간 연필 동그라미(redcircle.svg). web/_bg 에 씀."""
import os, numpy as np, cv2
from scipy.ndimage import gaussian_filter
HERE = os.path.dirname(os.path.abspath(__file__)); BG = os.path.join(HERE, 'web', '_bg'); os.makedirs(BG, exist_ok=True)
rng = np.random.default_rng(5)
N = 1024
def tile_noise(s, sig):
    n = rng.normal(0, 1, (N, N)).astype(np.float32)
    n = gaussian_filter(n, sig, mode="wrap"); return n / (n.std() + 1e-6) * s
base = np.zeros((N, N), np.float32)
base += tile_noise(0.010, 40) + tile_noise(0.008, 6) + tile_noise(0.012, 0.8)
# 섬유: 짧은 가는 선
fib = np.zeros((N, N), np.float32)
for _ in range(900):
    x, y = rng.random(2) * N; a = rng.random() * np.pi; L = rng.random() * 18 + 4
    cv2.line(fib, (int(x), int(y)), (int(x + np.cos(a) * L), int(y + np.sin(a) * L)), float(rng.choice([-1, 1]) * rng.random()), 1, cv2.LINE_AA)
base += cv2.GaussianBlur(fib, (0, 0), 0.6) * 0.03
col = np.array([0xE1, 0xED, 0xF2], np.float32) / 255   # BGR of #F2EDE1
img = np.clip(col[None, None, :] * (1 + base[..., None]), 0, 1)
cv2.imwrite(os.path.join(BG, 'paper.png'), (img * 255 + .5).astype(np.uint8))
# 빨간 연필 동그라미: 시작과 끝이 겹쳐 지나가는 타원 두 바퀴 조금
t = np.linspace(0, 2 * np.pi * 1.12, 140)
pts = []
for k, tt in enumerate(t):
    r = 1 + 0.03 * np.sin(3 * tt + 1) + 0.02 * np.sin(7 * tt)
    pts.append((50 + 46 * r * np.cos(tt - 0.4) + tt * 0.6, 50 + 40 * r * np.sin(tt - 0.4) - tt * 0.5))
d = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts)
open(os.path.join(BG, 'redcircle.svg'), 'w').write(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2 -6 108 110" preserveAspectRatio="none">
<path d="{d}" fill="none" stroke="#E0503C" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" vector-effect="non-scaling-stroke" opacity=".9"/></svg>''')
print('ok')


def viewfinder_mask(path, W=960, H=540):
    """파인더 주변 어둡게(시안 viewfinder.html 의 .vf 와 같은 타원 그라디언트). Slate 에서 화면 크기로 늘여 씀."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.sqrt(((x - W / 2) / (W * 0.62)) ** 2 + ((y - H / 2) / (H * 0.60)) ** 2)
    a = np.clip((r - 0.70) / 0.30, 0, 1) * 0.96
    bgra = np.zeros((H, W, 4), np.uint8); bgra[..., 0:3] = (6, 7, 8); bgra[..., 3] = (a * 255).astype(np.uint8)
    cv2.imwrite(path, bgra)


viewfinder_mask(os.path.join(HERE, '..', '..', 'ue', 'Asagiri', 'Content', 'UI', 'viewfinder_mask.png'))
