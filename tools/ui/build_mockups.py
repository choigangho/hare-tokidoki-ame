"""UI 시안 그림(1920×1080) → docs/ui/mock/*.jpg
    python3 tools/ui/build_mockups.py [게임장면.png]
게임 장면 바탕은 지금 맥 옛 블록아웃 사진(프로젝트 파일 old_shots)을 잘라 씀. 맥에서 새 장면을 찍으면 인자로 넣기."""
import os, sys, subprocess, cv2, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import keyart
ROOT = os.path.dirname(os.path.dirname(HERE)); BG = os.path.join(HERE, 'web', '_bg'); OUT = os.path.join(ROOT, 'docs', 'ui', 'mock')
os.makedirs(BG, exist_ok=True); os.makedirs(OUT, exist_ok=True)
src = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/old_shots/2026-12-08/v2_u14_front_props.png'
im = cv2.imread(src)
if src.endswith('v2_u14_front_props.png'): im = im[126:555, 0:763]   # 에디터 화면에서 뷰포트만
im = cv2.resize(im, (1920, 1080), interpolation=cv2.INTER_CUBIC).astype(np.float32) / 255
rng = np.random.default_rng(1)
g = keyart.grade(keyart.srgb2lin(im[..., ::-1]) * 0.8, rng, grain=0.03, vignette=0.4, warm=0.06)   # 2026: 필름 톤
cv2.imwrite(f'{BG}/game_2026.png', (g[..., ::-1] * 255 + .5).astype(np.uint8))
s = np.clip((im[..., ::-1] - 0.5) * 1.05 + 0.5 + np.array([-0.02, 0, 0.03]), 0, 1)                 # 2036: 깨끗한 디지털
cv2.imwrite(f'{BG}/game_2036.png', (s[..., ::-1] * 255 + .5).astype(np.uint8))
t = keyart.render(1920, 1080, seed=7, horizon=0.52, sun=(0.66, 0.17), clear=(0.03, 0.08, 0.5, 0.5))
cv2.imwrite(f'{BG}/title_bg.png', (t[..., ::-1] * 255 + .5).astype(np.uint8))
gr = (np.random.default_rng(2).normal(0.5, 0.12, (540, 960)) * 255).clip(0, 255).astype(np.uint8)
cv2.imwrite(f'{BG}/grain.png', cv2.resize(gr, (1920, 1080), interpolation=cv2.INTER_NEAREST) // 6)
subprocess.run([sys.executable, os.path.join(HERE, 'textures.py')], check=True)
subprocess.run([sys.executable, os.path.join(HERE, 'sketch_overlay.py'), f'{BG}/game_2036.png', f'{BG}/overlay_24.png', '--seed', '24'], check=True)
MOCKS = ['title', 'pause', 'settings', 'confirm', 'chapters', 'loading', 'credits', 'hud_2026', 'chapter_2026', 'chapter_2036', 'viewfinder', ('viewfinder_focus', 'viewfinder.html?focus'),
         'phone_2036', 'notebook', 'contact_sheet', 'yt_thumb']
for m in MOCKS:
    name, page = (m, m + '.html') if isinstance(m, str) else m
    W, H = (1280, 720) if name == 'yt_thumb' else (1920, 1080)
    png = f'/tmp/_mock_{name}.png'
    subprocess.run(['node', os.path.join(HERE, 'render.js'), os.path.join(HERE, 'web', 'mock', page), str(W), str(H), png], check=True, capture_output=True)
    cv2.imwrite(f'{OUT}/{name}.jpg', cv2.imread(png), [cv2.IMWRITE_JPEG_QUALITY, 88])
    print('WROTE', f'{OUT}/{name}.jpg')
