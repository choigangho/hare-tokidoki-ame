"""만화 콘티: 이미 찍은 장을 먹선과 망점으로 바꾸고 위에 그려 새 장면을 렌더 없이 먼저 본다. python3 tools/pixel/toon.py 장폴더 나올폴더"""
import math, os, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
SRC, OUT = sys.argv[1:3]
FONT = Path(__file__).resolve().parents[2] / "game/assets/fonts"
pen = lambda n: ImageFont.truetype(str(FONT / "NanumPenScript-Regular.ttf"), n)
txt = lambda n: ImageFont.truetype(str(FONT / "PretendardJP-Medium.otf"), n)
W, H, M, INK, PAPER, RED = 1500, 2100, 40, (22, 21, 26), (250, 248, 242), (206, 52, 40)
rnd = random.Random(3)


def frame(n):
    c, i = n.split("_"); i = int(i)
    while not os.path.exists(f"{SRC}/{c}_{i:04d}.png"): i -= 1
    return Image.open(f"{SRC}/{c}_{i:04d}.png").convert("RGB")


def ink(im, size, box=None, gain=1.):
    """웹툰처럼: 자잘한 점을 뭉개 넓은 색면으로 만들고, 밝기를 여섯 단계로 끊고, 먹선을 두른다"""
    if box: im = im.crop(box)
    w, h = size; r = max(w / im.width, h / im.height); small = im
    if r > .9:
        for _ in range(2): small = small.filter(ImageFilter.MedianFilter(3))
    big = small.resize((math.ceil(im.width * r), math.ceil(im.height * r)), Image.BICUBIC); x, y = (big.width - w) // 2, (big.height - h) // 2; big = big.crop((x, y, x + w, y + h))
    a = np.asarray(big.filter(ImageFilter.GaussianBlur(min(2.6, r * .5)))).astype(float); g = a @ [.3, .59, .11]; lo, hi = np.percentile(g, 1), np.percentile(g, 98.5); n = np.clip((g - lo) / (hi - lo + 1e-6), 0, 1) ** (.60 / gain)
    q = n * 6; q = (np.floor(q) + np.clip((q % 1 - .5) * 5 + .5, 0, 1)) / 6; hue = a / np.maximum(g, 6)[..., None]; hue = 1 + (hue - 1) * .92; flat = np.clip((.10 + .90 * q)[..., None] * 238 * hue, 0, 250)
    G = Image.fromarray((n * 255).astype(np.uint8)); near, wide = [np.asarray(G.filter(ImageFilter.GaussianBlur(v * max(.45, min(1.3, r / 3))))).astype(float) / 255 for v in (1.7, 5.)]; line = np.clip((wide - near) * 11 - .42, 0, 1)[..., None] * .92
    return Image.fromarray((flat * (1 - line) + np.array(INK) * line).astype(np.uint8))


def on(box, size):
    """원본 장의 자리를 칸의 자리로"""
    w, h = size; r = max(w / (box[2] - box[0]), h / (box[3] - box[1])); dx, dy = ((box[2] - box[0]) * r - w) / 2, ((box[3] - box[1]) * r - h) / 2; return lambda x, y: ((x - box[0]) * r - dx, (y - box[1]) * r - dy)


def sfx(im, at, s, n, tilt=0, fill=PAPER, edge=INK, wide=9):
    f = pen(n); l, t, r, b = f.getbbox(s, stroke_width=wide); c = Image.new("RGBA", (r - l + 20, b - t + 20)); ImageDraw.Draw(c).text((10 - l, 10 - t), s, font=f, fill=fill, stroke_width=wide, stroke_fill=edge)
    c = c.rotate(tilt, expand=True, resample=Image.BICUBIC); im.paste(c, (int(at[0] - c.width / 2), int(at[1] - c.height / 2)), c)


def tag(im, at, s, n=30, fill=PAPER, ink_=INK):
    d = ImageDraw.Draw(im); f = txt(n); w = d.textlength(s, font=f); d.rounded_rectangle((at[0] - w / 2 - 14, at[1] - n * .75, at[0] + w / 2 + 14, at[1] + n * .75), 8, fill=fill, outline=INK, width=3); d.text((at[0], at[1]), s, font=f, fill=ink_, anchor="mm")


def arrow(im, pts, color=RED, w=11):
    """세 점을 지나는 굽은 화살표"""
    d = ImageDraw.Draw(im); a, b, c = [np.array(p, float) for p in pts]; q = [(1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for t in np.linspace(0, 1, 40)]
    for col, ww in ((PAPER, w + 8), (color, w)): d.line([tuple(p) for p in q], fill=col, width=ww, joint="curve")
    v = q[-1] - q[-4]; v /= np.hypot(*v); n = np.array([-v[1], v[0]]); tip = q[-1] + v * w * 2.6
    d.polygon([tuple(tip), tuple(q[-1] + n * w * 1.7), tuple(q[-1] - n * w * 1.7)], fill=color, outline=PAPER)


def focus(im, at, inner, n=150, color=INK, seed=1):
    """집중선"""
    r = random.Random(seed); d = ImageDraw.Draw(im); R = math.hypot(*im.size)
    for i in range(n):
        a = (i + r.random()) / n * math.tau; k = inner * r.uniform(1., 1.45); w = r.uniform(.002, .011)
        d.polygon([(at[0] + math.cos(a) * k * 1.35, at[1] + math.sin(a) * k), (at[0] + math.cos(a - w) * R, at[1] + math.sin(a - w) * R), (at[0] + math.cos(a + w) * R, at[1] + math.sin(a + w) * R)], fill=color)


def burst(im, at, r0, r1, n=26, seed=2, fill=PAPER):
    r = random.Random(seed); ImageDraw.Draw(im).polygon([(at[0] + math.cos(i / n * math.pi) * (r1 * r.uniform(.8, 1.15) if i % 2 else r0) * 1.35, at[1] + math.sin(i / n * math.pi) * (r1 * r.uniform(.8, 1.15) if i % 2 else r0)) for i in range(n * 2)], fill=fill, outline=INK, width=5)


def rain(im, n, lean, long, seed=1, box=None, w=4):
    r = random.Random(seed); d = ImageDraw.Draw(im); x0, y0, x1, y1 = box or (0, 0, *im.size)
    for _ in range(n):
        x, y, l = r.uniform(x0, x1), r.uniform(y0, y1), long * r.uniform(.5, 1.2); d.line((x, y, x + lean * l, y + l), fill=INK, width=w + 4); d.line((x, y, x + lean * l, y + l), fill=PAPER, width=w)


def splash(im, pts, out, seed=1, size=30):
    """윤곽을 따라 튀는 물. out 은 튀어 나가는 쪽"""
    r = random.Random(seed); d = ImageDraw.Draw(im)
    for a, b in zip(pts, pts[1:]):
        for _ in range(max(3, int(math.dist(a, b) / 9))):
            t = r.random(); x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t; g = math.atan2(out[1], out[0]) + r.uniform(-1., 1.); f = size * r.uniform(.15, .5); l = f + size * r.uniform(.3, 1.3); c, v = math.cos(g), math.sin(g); q = r.uniform(3, 6.5)
            d.polygon([(x + c * f, y + v * f), (x + c * l - v * q, y + v * l + c * q), (x + c * (l + q), y + v * (l + q)), (x + c * l + v * q, y + v * l - c * q)], fill=(236, 244, 250), outline=INK)


def drop(im, at, r):
    d = ImageDraw.Draw(im); x, y = at; q = [(x + math.sin(t) * r * (1 - math.cos(t)) / 1.3, y - math.cos(t) * r * 1.3 * -1 * -1) for t in np.linspace(0, math.tau, 60)]
    d.polygon(q, fill=PAPER, outline=INK, width=6); d.arc((x - r * .55, y - r * .1, x + r * .5, y + r * 1.0), 100, 190, fill=INK, width=5)


def couple():
    """찍힌 사진: 동상 옆에 여자친구가 우산을 들고 선 모습"""
    a, b = frame("b03_0096"), frame("b03_0300"); m = Image.new("L", b.size); d = ImageDraw.Draw(m); d.ellipse((283, 80, 405, 112), fill=255); d.polygon([(282, 96), (404, 96), (400, 110), (344, 112), (346, 262), (296, 262), (298, 112)], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(1.2)); k = 1.12; s = (int(480 * k), int(270 * k)); a = a.copy(); a.paste(b.resize(s), (int(318 - 325 * k), int(262 - 262 * k) - 4), m.resize(s)); return a


def phone(im, box, photo, tilt=0):
    x0, y0, x1, y1 = box; w, h = x1 - x0, y1 - y0; c = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(c); d.rounded_rectangle((0, 0, w - 1, h - 1), 46, fill=INK, outline=PAPER, width=5); e = int(h * .06); s = (w - e * 2 - 90, h - e * 2); c.paste(photo(s), (e + 10, e))
    d.ellipse((w - 58, h // 2 - 9, w - 40, h // 2 + 9), fill=PAPER); c = c.rotate(tilt, expand=True, resample=Image.BICUBIC); im.paste(c, (x0 + (w - c.width) // 2, y0 + (h - c.height) // 2), c)


# ---- 칸
def p1(s):
    a, b = frame("r04_0000"), frame("r04_0066"); a.paste(b.crop((184, 66, 220, 186)), (203, 66)); im = ink(a, s, gain=1.15); w, h = s
    arrow(im, [(w * .43, h * .90), (w * .60, h * 1.02), (w * .86, h * .84)]); tag(im, (w * .655, h * .60), "비가 새는 자리"); tag(im, (w * .17, h * .93), "마른 길"); sfx(im, (w * .56, h * .34), "쏴아", 120, 8); return im
def p2(s):
    im = ink(frame("r02_0050"), s, (90, 30, 420, 270), 1.15); w, h = s; arrow(im, [(w * .60, h * .80), (w * .40, h * .92), (w * .20, h * .74)]); sfx(im, (w * .80, h * .60), "투둑", 100, -8); return im
def p3(s):
    im = ink(frame("r04_0066"), s, (150, 40, 345, 190), 1.15); w, h = s; sfx(im, (w * .30, h * .24), "팡!", 150, 10, RED, PAPER); return im
def p4(s): im = ink(frame("b03_0044"), s, gain=1.2); w, h = s; sfx(im, (w * .52, h * .20), "토도도독", 110, -6); return im
def p5(s): return ink(frame("b03_0252"), s, (170, 40, 420, 240), 1.25)
def p6(s): return ink(frame("b03_0300"), s, (205, 70, 435, 268), 1.25)
def p7(s):
    b = (150, 104, 460, 191); im = ink(frame("b03_0252"), s, b, 1.25); at = on(b, s)(300, 140); focus(im, at, s[1] * .46, 170, PAPER); burst(im, at, s[1] * .22, s[1] * .42); sfx(im, at, "찰칵!", 200, 6, RED, PAPER, 12); return im
def p8(s):
    w, h = s; im = ink(frame("b03_0252"), s, (300, 0, 480, 130), .9).filter(ImageFilter.GaussianBlur(5)); phone(im, (int(w * .05), int(h * .12), int(w * .95), int(h * .86)), lambda q: ink(couple(), q, (95, 45, 430, 262), 1.3), -3); return im
def p9(s):
    w, h = s; im = ink(couple(), s, (120, 50, 330, 200), 1.3); focus(im, (w * .36, h * .45), h * .46, 170, PAPER); focus(im, (w * .36, h * .45), h * .62, 90, INK, 5); arrow(im, [(w * .95, h * .92), (w * .86, h * .84), (w * .72, h * .70)], w=16); return im
def p10(s):
    b = (80, 84, 415, 258); im = ink(frame("b03_0132"), s, b, .82); w, h = s; f = on(b, s); rain(im, 70, -.22, 95, 4); splash(im, [f(208, 130), f(214, 116), f(228, 105), f(250, 101), f(270, 106), f(286, 120), f(296, 136)], (.05, -1), 2, 44); splash(im, [f(172, 250), f(186, 240), f(208, 232)], (-.3, -1), 3, 34); splash(im, [f(312, 236), f(334, 248)], (.4, -1), 9, 34)
    sfx(im, (w * .15, h * .20), "타닥", 120, 10); sfx(im, (w * .86, h * .30), "타다닥", 105, -10); return im
def p11(s):
    b = (20, 74, 420, 254); im = ink(frame("b03_0168"), s, b, .82); w, h = s; f = on(b, s); x = f(240, 0)[0]
    rain(im, 90, -.55, 120, 6, (x, -60, w + 60, h)); rain(im, 8, -.35, 60, 8, (0, 0, f(80, 0)[0], h), 3)
    splash(im, [f(150, 88), f(180, 82), f(206, 90), f(226, 108), f(238, 128), f(238, 148), f(226, 164)], (.75, -.65), 5, 46); splash(im, [f(212, 186), f(232, 204), f(248, 232), f(254, 254)], (.9, -.45), 7, 42)
    arrow(im, [(w * .96, h * .16), (w * .91, h * .25), (w * .84, h * .36)], w=15); tag(im, (w * .90, h * .09), "비가 오는 쪽"); return im
def p12(s):
    b = (50, 172, 194, 267); im = ink(frame("b03_0168"), s, b, .82); w, h = s; drop(im, on(b, s)(102, 229), h * .11); sfx(im, (w * .16, h * .30), "또륵", 96, 8); return im
def p13(s):
    w, h = s; im = Image.new("RGB", s, INK); d = ImageDraw.Draw(im)
    for i, r in enumerate((60, 120, 190)): d.ellipse((w * .22 - r * 1.6, h * .80 - r * .32, w * .22 + r * 1.6, h * .80 + r * .32), outline=PAPER, width=7 - i * 2)
    for y in (.12, .2, .28): d.line((w * .22, h * y, w * .22, h * (y + .05)), fill=PAPER, width=5)
    drop(im, (w * .22, h * .52), h * .11); sfx(im, (w * .10, h * .40), "똑", 130, 6); q = (w * .68, h * .5); focus(im, q, h * .42, 150, PAPER); burst(im, q, h * .24, h * .44); sfx(im, q, "찰칵!", 200, -6, RED, PAPER, 12); return im
def p14(s): im = ink(frame("b05_0200"), s, gain=1.); return im
def p15(s):
    a = frame("b06_0050").copy(); a.paste(couple().crop((90, 40, 420, 226)).resize((156, 82)), (267, 80)); im = ink(a, s, (40, 40, 480, 230), 1.05); w, h = s; q = ((345 - 40) / 440 * w, h * .84); arrow(im, [(q[0], h * .98), (q[0] - 8, h * .93), (q[0], h * .86)], w=12); return im
def p16(s): return ink(frame("b07_0150"), s, gain=1.2)


PAGES = [
    ("1  육교로 새는 비", [
        (p1, 0, 1, 690, "다들 비가 새는 자리를 알고 피해서 간다. 우산은 아무도 안 쓴다.", "계단으로 쏟아지는 비, 마른 발소리"),
        (p2, 0, .5, 500, "젖은 바닥 앞에서 한 걸음 비켜 간다.", "발소리가 살짝 빨라짐"),
        (p3, .5, .5, 500, "육교를 건널 사람만 계단 앞에서 우산을 편다.", "우산 펴는 소리, 천에 닿는 비"),
        (p4, 0, 1, 470, "(라멘집 다음) 우산 위에서 내려다보며 커플에게 다가간다.", "우산 위 빗소리가 두 우산으로 나뉨")]),
    ("2  커플의 찰칵이 먼저", [
        (p5, 0, .5, 480, "남자가 폰을 든다.", "빗소리 속에 옷깃 소리"),
        (p6, .5, .5, 480, "여자친구가 동상 옆에 선다. 동상은 아직 작게만.", "멀리서 전철 소리"),
        (p7, 0, 1, 400, "찰칵. 그 순간 비도 멈춘다.", "셔터와 함께 모든 소리가 뚝 끊김"),
        (p8, 0, .58, 590, "폰을 들여다본다. 동상과 여자친구가 찍혀 있다.", "조용함. 화면 켜지는 작은 소리만"),
        (p9, .58, .42, 590, "사진 속으로 들어간다.", "먹먹한 비가 멀리서부터 돌아옴")]),
    ("3  사진 속, 비 맞는 동상", [
        (p10, 0, 1, 740, "사진 속에서 비가 다시 내린다. 머리와 어깨에서 물이 튄다.", "청동에 닿는 단단한 빗소리, 가까이"),
        (p11, 0, 1, 640, "옆으로 돌면 등이 비를 막고 있다. 튀는 물이 윤곽을 그린다.", "등 뒤는 거센 비, 얼굴 쪽은 고요"),
        (p12, 0, .42, 380, "코끝에 한 방울이 맺힌다.", "빗소리가 천천히 멀어짐"),
        (p13, .42, .58, 380, "떨어지는 순간, 또 한 번 찰칵.", "물방울 소리가 셔터 소리로")]),
    ("4  사진관의 찰칵", [
        (p14, 0, 1, 700, "같은 찰칵으로 사진관이다. 가족사진을 막 찍었다.", "플래시 터지는 소리, 웃음"),
        (p15, 0, .6, 480, "줄에 걸린 사진들. 가족사진 옆에 커플 사진도 걸린다.", "종이 스치는 소리, 사진마다 그곳의 소리"),
        (p16, .6, .4, 480, "오락기 화면을 지나 첫 장면으로.", "오락실 소리, 시장 소리로")])]


def wrap(d, s, f, w):
    o, l = [], ""
    for q in s.split(" "):
        if d.textlength(l + " " + q, font=f) > w: o.append(l); l = q
        else: l = (l + " " + q).strip()
    return o + [l]


def page(k):
    title, cells = PAGES[k]; strip = k == len(PAGES) - 1; im = Image.new("RGB", (W, 3000), PAPER); d = ImageDraw.Draw(im); d.text((M, 30), title, font=pen(84), fill=INK); y = 140; no = sum(len(p[1]) for p in PAGES[:k]); row = 0
    for i, (f, x, wide, h, say, snd) in enumerate(cells):
        if x == 0 and i: y += row; row = 0
        x0 = int(M + x * (W - 2 * M) + (10 if x else 0)); x1 = int(M + (x + wide) * (W - 2 * M) - (10 if x + wide < .999 else 0)); s = (x1 - x0, h); im.paste(f(s), (x0, y)); d.rectangle((x0, y, x1 - 1, y + h - 1), outline=INK, width=7)
        d.ellipse((x0 + 14, y + 14, x0 + 70, y + 70), fill=PAPER, outline=INK, width=4); d.text((x0 + 42, y + 42), str(no + i + 1), font=txt(30), fill=INK, anchor="mm"); t = y + h + 12
        for l in wrap(d, say, txt(31), s[0]): d.text((x0, t), l, font=txt(31), fill=INK); t += 40
        for l in wrap(d, "소리  " + snd, txt(26), s[0]): d.text((x0, t), l, font=txt(26), fill=(150, 62, 48)); t += 34
        row = max(row, t - y + 26)
    y += row
    if strip:
        d.text((M, y), "영상 전체 순서", font=pen(64), fill=INK); y += 84; n = 5; w = (W - 2 * M - 4 * 16) // n; h = w * 9 // 16
        L = [("b01_0000", "시장 전경"), ("b01_0290", "벽이 걷히는 가게들"), ("b01_0440", "장난감 가게 모형 속"), ("b02_0060", "비 오는 시장"), ("r04_0066", "육교 비 (1~3)"), ("b22_0300", "라멘집 1층과 2층"), ("b03_0252", "커플 찰칵 (4~9)"), ("b03_0132", "비 맞는 동상 (10~12)"), ("b05_0200", "사진관 찰칵 (13~14)"), ("b06_0050", "걸린 사진, 처음으로 (15~16)")]
        for i, (f, s) in enumerate(L):
            x, q = M + i % n * (w + 16), y + i // n * (h + 62); im.paste(ink(frame(f), (w, h), gain=1.2), (x, q)); d.rectangle((x, q, x + w - 1, q + h - 1), outline=RED if "(" in s else INK, width=6); d.text((x + w / 2, q + h + 26), s, font=txt(23), fill=INK, anchor="mm")
        y += 2 * (h + 62)
    im = im.crop((0, 0, W, y + 20)); im.save(f"{OUT}/만화콘티_{k + 1}.png", optimize=True); print(k + 1, im.size)


for k in range(len(PAGES)): page(k)
