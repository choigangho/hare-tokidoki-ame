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
# 비치는 갱지(paper_a.png): 뒤 장면이 조금 비침(사용자 2026-12-09 「배경이 좀 더 보이게」). 알파 0.86 ± 0.03(섬유 결만큼)
PAPER_A = float(os.environ.get('PAPER_A', '0.86'))
alpha = np.clip(PAPER_A + base * 0.5, PAPER_A - 0.03, PAPER_A + 0.03)   # 얼룩지지 않게 아주 조금만 흔들림
cv2.imwrite(os.path.join(BG, 'paper_a.png'), np.dstack([(img * 255 + .5).astype(np.uint8), (alpha * 255 + .5).astype(np.uint8)]))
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


# 필름 퍼포레이션 줄(360×14, 둥근 네모 구멍 24개): 준비 중 진행 줄(perf.svg 흰색 → Content/UI/perf_strip.png, perf_amber.svg 시안용)
for _name, _col in (('perf.svg', '#fff'), ('perf_amber.svg', '#C98B45')):
    _r = ''.join(f'<rect x="{3 + i * 15:.1f}" y="2" width="9" height="10" rx="2" fill="{_col}"/>' for i in range(24))
    open(os.path.join(BG, _name), 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="360" height="14" viewBox="0 0 360 14">{_r}</svg>')
