"""도트 그림을 모두 다시 찍는다: python3 tools/pixel/draw.py  (손으로 고친 그림은 game/pixel/hand/ 에 같은 이름으로 두면 그것을 쓴다)"""
import json
import numpy as np
from PIL import Image
from brush import ART, COLORS, SIZES
from people import all_people
from ramen import all_ramen
from shops import all_shops
from goods import all_goods
from rooms import all_rooms
from uta import all_uta

for old in ART.glob('*.png'): old.unlink()
all_shops(); all_goods(); all_rooms(); all_people(); all_ramen(); all_uta()
# 앞면마다 비워 둔 문간의 자리(m): 왼쪽 끝, 위, 너비, 높이
holes = {}
for f in list(ART.glob("[ns]_*.png")) + [ART / "rm_front.png"]:
    if ".glow" in f.name: continue
    a = np.array(Image.open(f).convert("RGBA"))[..., 3] == 0
    if a.any(): ys, xs = np.nonzero(a); holes[f.stem] = [round(float(v) / 96, 4) for v in (xs.min(), ys.min(), xs.max() + 1 - xs.min(), ys.max() + 1 - ys.min())]
(ART / 'holes.json').write_text(json.dumps(holes))
(ART / 'sizes.json').write_text(json.dumps(SIZES))
Image.fromarray(COLORS[None]).save(ART / "palette.png")
