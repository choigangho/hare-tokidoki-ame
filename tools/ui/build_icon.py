"""앱 아이콘(투명 비닐우산 너머 여우비 해) → png 여러 크기·.ico·.icns·스팀 184 jpg.
    python3 tools/ui/build_icon.py OUTDIR
윈도우 실행 파일 아이콘은 ue/Asagiri/Build/Windows/Application.ico 로도 복사."""
import os, sys, subprocess, cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import keyart
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
img = keyart.render(1024, 1024, seed=3, horizon=0.78, sun=(0.36, 0.34), density=0.0)
yy = np.linspace(0, 1, 1024)[:, None, None]
img = img * (1 - 0.45 * np.clip((yy - 0.45) / 0.55, 0, 1))
cv2.imwrite(os.path.join(HERE, 'web', 'icon_bg.png'), (img[..., ::-1] * 255 + .5).astype(np.uint8))
big = os.path.join(out, 'icon_1024.png')
subprocess.run(['node', os.path.join(HERE, 'render.js'), os.path.join(HERE, 'web', 'icon.html'), '1024', '1024', big, 't'], check=True)
im = Image.open(big).convert('RGBA')
for s in (512, 256, 128, 64, 32, 16):
    im.resize((s, s), Image.LANCZOS).save(os.path.join(out, f'icon_{s}.png'))
# 스팀 앱 아이콘(184, jpg — 둥근 모서리 밖은 어두운 색으로)
bg = Image.new('RGB', (1024, 1024), (40, 48, 54)); bg.paste(im, mask=im.split()[3])
bg.resize((184, 184), Image.LANCZOS).save(os.path.join(out, 'steam_app_icon_184.jpg'), quality=92)
im.save(os.path.join(out, 'icon.ico'), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
im.save(os.path.join(out, 'icon.icns'))
# 유튜브·X 프로필 사진(정사각 800, 원형으로 잘려도 우산이 다 보임)
sq = os.path.join(out, 'social_profile_800.png')
subprocess.run(['node', os.path.join(HERE, 'render.js'), os.path.join(HERE, 'web', 'icon.html') + '?square', '1024', '1024', '/tmp/_sq.png'], check=True)
Image.open('/tmp/_sq.png').convert('RGB').resize((800, 800), Image.LANCZOS).save(sq)
print('WROTE icons in', out)
