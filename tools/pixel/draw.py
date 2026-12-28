"""도트 그림을 모두 다시 찍는다: python3 tools/pixel/draw.py  (손으로 고친 그림은 game/pixel/hand/ 에 같은 이름으로 두면 그것을 쓴다)"""
import sys
from PIL import Image
from brush import ART, COLORS
from shops import all_shops
from goods import all_goods
from rooms import all_rooms

for old in ART.glob('*.png'): old.unlink()
all_shops(); all_goods(); all_rooms()
Image.fromarray(COLORS[None]).save(ART / "palette.png")
if len(sys.argv) > 1:   # 모아 보기
    fs = [f for f in sorted(ART.glob("*.png")) if ".glow" not in f.name and not f.name.startswith("floor") and f.name != "palette.png"]
    W, x, y, row = Image.new("RGB", (1500, 4000), (60, 70, 90)), 4, 4, 0
    for im, _ in sorted(((Image.open(f), f) for f in fs), key=lambda t: -t[0].height):
        if x + im.width > 1496: x, y, row = 4, y + row + 4, 0
        W.paste(im, (x, y), im.convert("RGBA")); x += im.width + 4; row = max(row, im.height)
    W.crop((0, 0, 1500, y + row + 4)).save(sys.argv[1])
