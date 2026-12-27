"""주인공 휴대폰 화면 세 장을 만든다: 잠금 화면(가족사진), 음성 메시지, 전화 거는 자판.
    python3 tools/story/scenes/phone.py 가족사진.png"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
ROOT = Path(__file__).resolve().parents[3] / 'game'
OUT = ROOT / 'story/scenes/strike'
W, H = 198, 426
def font(size): return ImageFont.truetype(str(ROOT / 'assets/fonts/PretendardJP-Medium.otf'), size)
def middle(d, y, text, size, fill): d.text((W / 2, y), text, font=font(size), fill=fill, anchor='mm')

photo = Image.open(sys.argv[1]).convert('RGB')
high = round(photo.width * H / W)
photo = photo.crop((0, photo.height - high, photo.width, photo.height)) if high < photo.height else photo
photo = photo.resize((W, H), Image.LANCZOS)
d = ImageDraw.Draw(photo)
middle(d, 52, '0:43', 50, (255, 255, 255))
photo.save(OUT / 'lock.png')

voice = Image.new('RGB', (W, H), (13, 16, 22))
d = ImageDraw.Draw(voice)
middle(d, 78, '家', 46, (240, 240, 240))
middle(d, 122, '留守番電話', 17, (150, 158, 172))
rng = np.random.default_rng(4)
for i in range(27):
    h = 8 + 58 * abs(np.sin(i * .71)) * rng.uniform(.4, 1)
    d.rectangle((18 + i * 6, 215 - h / 2, 21 + i * 6, 215 + h / 2), fill=(96, 190, 255))
d.ellipse((74, 316, 124, 366), fill=(236, 240, 246))
d.rectangle((90, 330, 96, 352), fill=(13, 16, 22)); d.rectangle((102, 330, 108, 352), fill=(13, 16, 22))
voice.save(OUT / 'voice.png')

pad = Image.new('RGB', (W, H), (12, 14, 18))
d = ImageDraw.Draw(pad)
for i, n in enumerate('123456789*0#'):
    x, y = 42 + i % 3 * 57, 168 + i // 3 * 52
    d.ellipse((x - 22, y - 22, x + 22, y + 22), fill=(44, 49, 60))
    d.text((x, y), n, font=font(24), fill=(235, 238, 244), anchor='mm')
d.ellipse((74, 366, 124, 416), fill=(30, 190, 84))
pad.save(OUT / 'pad.png')
