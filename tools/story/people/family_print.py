"""찍은 가족사진을 오래 쥐고 다닌 인화지로 만든다. python3 family_print.py 들어갈.png 나올.jpg"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
im = Image.open(sys.argv[1]).convert('RGB').resize((1016, 712), Image.LANCZOS)
a = np.asarray(im.filter(ImageFilter.GaussianBlur(.8))).astype(np.float32) / 255
rng = np.random.default_rng(3)
a = .09 + a * .82
a *= np.array([1.05, .99, .88], np.float32)
a += rng.normal(0, .018, a.shape[:2])[..., None]
# 접힌 금과 구김
fold = Image.new('L', im.size, 0)
d = ImageDraw.Draw(fold)
d.line([(498, 0), (505, 240), (499, 500), (507, 712)], fill=255, width=3)
for _ in range(14):
    p = np.array([rng.uniform(0, 1016), rng.uniform(0, 712)])
    way = rng.uniform(0, 6.28)
    pts = [tuple(p)]
    for _ in range(4):
        way += rng.normal(0, .5)
        p = p + np.array([np.cos(way), np.sin(way)]) * rng.uniform(15, 45)
        pts.append(tuple(p))
    d.line(pts, fill=int(rng.uniform(60, 150)), width=1)
f = np.asarray(fold.filter(ImageFilter.GaussianBlur(.7))).astype(np.float32)[..., None] / 255
soft = np.asarray(fold.filter(ImageFilter.GaussianBlur(7))).astype(np.float32)[..., None] / 255
a = a * (1 - f * .8) + .86 * f * .8 - soft * .22
out = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
sheet = Image.new('RGB', (1080, 757), (226, 221, 208))
sheet.paste(out, (32, 22))
sheet.save(sys.argv[2], quality=88)
