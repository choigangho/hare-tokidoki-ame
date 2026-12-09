"""앱 아이콘: 일기예보 「맑음 때때로 비」 마크 — 해(빨강)와 투명 우산(파랑)을 등사로 겹쳐 찍은 그림(web/icon4.html: 파랑 판 바탕 + 빨간 해 + 종이색 비닐우산).
    python3 tools/ui/build_icon.py OUTDIR
png 16~1024(둥근 모서리), .ico, .icns, 스팀 앱 아이콘 184 jpg·프로필 800(네모, 원형으로 잘려도 됨).
윈도우 실행 파일 아이콘은 ue/Asagiri/Build/Windows/Application.ico 로 복사해 씀."""
import os, sys, subprocess
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
subprocess.run([sys.executable, os.path.join(HERE, 'textures.py')], check=True)
R = lambda q, dst: subprocess.run(['node', os.path.join(HERE, 'render.js'), os.path.join(HERE, 'web', 'icon4.html') + q, '1024', '1024', dst, 't'], check=True)
big = os.path.join(out, 'icon_1024.png'); R('', big)
im = Image.open(big).convert('RGBA')
for s in (512, 256, 128, 64, 32, 16):
    im.resize((s, s), Image.LANCZOS).save(os.path.join(out, f'icon_{s}.png'))
im.save(os.path.join(out, 'icon.ico'), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
im.save(os.path.join(out, 'icon.icns'))
R('?square', '/tmp/_sq.png')
sq = Image.open('/tmp/_sq.png').convert('RGB')
sq.resize((800, 800), Image.LANCZOS).save(os.path.join(out, 'social_profile_800.png'))
sq.resize((184, 184), Image.LANCZOS).save(os.path.join(out, 'steam_app_icon_184.jpg'), quality=92)
print('WROTE icons in', out)
