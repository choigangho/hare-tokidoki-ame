"""길바닥: 맨홀, 빗물받이, 배수로 뚜껑, 소화전 뚜껑, 물막이. 길을 파지 않고 위에 얹는다. 윗면은 길보다 8 mm 위, 어두운 바닥은 2 mm 위다."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from props_lib import font
from street_lib import paint, prop, noise

TOP = .008
PIT = .002


def planar(p, mat, w, d):
    """여러 조각이 그림 한 장을 이어 쓰도록 위에서 본 자리로 그림 좌표를 다시 매긴다."""
    V, uv = p.parts[mat][0], p.parts[mat][2]
    for i, v in enumerate(V): uv[i] = np.stack([v[:, 0] / w + .5, .5 - v[:, 1] / d], 1)


def iron(relief, seed, tone=(84, 82, 78), polish=.45, rust=.5):
    """돋을새김 높이 그림(0~1)으로 닳은 쇠 표면 그림을 만든다. 높은 곳은 밝게 닳고 낮은 곳에는 흙이 낀다."""
    h, w = relief.shape; rng = np.random.default_rng(seed); r = np.asarray(Image.fromarray((relief * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), float) / 255; gy, gx = np.gradient(r); lit = np.clip((-gx - gy) * 1.6, -.45, .6)
    a = np.ones((h, w, 3)) * np.array(tone, float) * (.62 + polish * r + lit * .55)[..., None]; n = .5 * noise(w, h, 60, rng) + .3 * noise(w, h, 14, rng) + .2 * noise(w, h, 4, rng); m = (np.clip((n - .52) * 4, 0, 1) * rust * (1 - .6 * r))[..., None]; a = a * (1 - m) + np.array([98, 70, 50]) * m; d = (np.clip(1 - r * 1.6, 0, 1) * (.25 + .5 * n))[..., None]; a = a * (1 - d) + np.array([72, 66, 55]) * d
    return Image.fromarray((a * (1 + (rng.random((h, w)) - .5) * .07)[..., None]).clip(0, 255).astype(np.uint8))


def cement(p, seed=240, tone='#8d8a81'): p.mat('cement', '#ffffff', .95, tex=paint(tone, seed, 256, streak=0, dirt=0, edge=.10, fade=.14))


def disc_lid(p, far, tex, r, rim=.045):
    n = 24 if far else 56; p.mat('lid', '#ffffff', .55, .35, tex=tex); p.mat('rim', '#4f4d49', .6, .35); p.mat('gap', '#12110f', 1.); p.disc('lid', 0, 0, TOP, r, n); p.lathe('gap', [(r, TOP - .001), (r + .006, TOP - .001)][::-1], n=n, cap0=False, cap1=False); p.lathe('rim', [(r + rim, -.004), (r + rim, PIT), (r + rim - .008, TOP), (r + .006, TOP)], n=n, cap0=False, cap1=False)


def canvas(size): im = Image.new('L', (size, size), 0); return im, ImageDraw.Draw(im)


def ringed(d, s, r, w, v=255): c = s / 2; d.ellipse([c - r * c, c - r * c, c + r * c, c + r * c], outline=v, width=int(w * c))


@prop('manhole', '맨홀 뚜껑. 지름 0.69 m. 마을 산비탈과 물결 무늬, 「おすい」')
def _(p, far):
    s = 1024; im, d = canvas(s); c = s / 2; ringed(d, s, .97, .035); ringed(d, s, .70, .022)
    for k in range(48): a = k / 48 * 6.28319; q = [(c + c * r * math.cos(a + e), c + c * r * math.sin(a + e)) for r, e in ((.76, -.030), (.76, .030), (.90, .030), (.90, -.030))]; d.polygon(q, fill=235)
    inner = Image.new('L', (s, s), 0); q = ImageDraw.Draw(inner); f = lambda x, y: (c + x * c, c + y * c); q.line([f(-.7, .10), f(-.38, -.20), f(-.15, .02), f(.14, -.34), f(.42, -.04), f(.7, -.22)], fill=255, width=16, joint='curve')
    for hx, hy in ((-.42, .05), (-.16, .13), (.12, -.04), (.36, .10)): q.polygon([f(hx - .11, hy), f(hx, hy - .09), f(hx + .11, hy)], fill=240); q.rectangle([*f(hx - .08, hy + .015), *f(hx + .08, hy + .12)], outline=230, width=9)
    for j in range(4):
        y = .30 + j * .10; q.line([f(x, y + .025 * math.sin(x * 17 + j * 1.6)) for x in np.linspace(-.7, .7, 90)], fill=225, width=12, joint='curve')
    q.ellipse([*f(.28, -.56), *f(.46, -.38)], outline=240, width=12); mask = Image.new('L', (s, s), 0); ImageDraw.Draw(mask).ellipse([*f(-.665, -.665), *f(.665, .665)], fill=255); im.paste(inner, (0, 0), mask); d.rounded_rectangle([*f(-.20, .69), *f(.20, .93)], 20, fill=60, outline=255, width=8); d.text(f(0, .81), 'おすい', font=font(82), fill=255, anchor='mm')
    disc_lid(p, far, iron(np.asarray(im, float) / 255, 241).resize((768, 768), Image.LANCZOS), .30)


@prop('manhole_plain', '격자 무늬 맨홀 뚜껑. 지름 0.69 m')
def _(p, far):
    s = 768; y, x = np.mgrid[0:s, 0:s] / s * 2 - 1; r = np.hypot(x, y); grid = ((np.abs((x * 9) % 1 - .5) < .33) & (np.abs((y * 9) % 1 - .5) < .33)) * .95; h = np.where(r < .84, grid, 0); h = np.where((r > .86) & (r < .97), .9, h); h = np.where((np.hypot(x - .62, y) < .08) | (np.hypot(x + .62, y) < .08), 0, h); disc_lid(p, far, iron(h, 242, rust=.8), .30)


@prop('lid_hydrant', '노란 테두리의 네모 소화전 뚜껑. 0.62×0.48 m. 둘레 노란 칠 포함')
def _(p, far):
    w, h = 768, 576; im = Image.new('L', (w, h), 0); d = ImageDraw.Draw(im); d.rectangle([10, 10, w - 11, h - 11], outline=255, width=14)
    for i in range(24):
        for j in range(18):
            if 5 <= j <= 12 and 3 <= i <= 20: continue
            x, y = 40 + i * 30, 34 + j * 30; d.line([(x - 9, y - 9), (x + 9, y + 9)] if (i + j) % 2 else [(x - 9, y + 9), (x + 9, y - 9)], fill=235, width=9)
    d.rounded_rectangle([130, 186, w - 130, h - 182], 18, outline=255, width=9); d.text((w / 2, h / 2 + 2), '消火栓', font=font(142), fill=255, anchor='mm'); r = np.asarray(im, float) / 255; a = np.asarray(iron(r, 243), float); rng = np.random.default_rng(244); k = (np.clip((noise(w, h, 12, rng) * .5 + noise(w, h, 50, rng) * .5 - .30) * 5, 0, 1) * (r > .5) * .75)[..., None]; a = a * (1 - k) + np.array([176, 136, 48]) * k
    p.mat('lid', '#ffffff', .55, .3, tex=Image.fromarray(a.clip(0, 255).astype(np.uint8))); p.mat('gap', '#12110f', 1.); q = np.asarray(paint('#b08a34', 245, 256, streak=0, dirt=0, edge=0, fade=.1), float); m = np.clip((noise(256, 256, 30, rng) * .4 + noise(256, 256, 6, rng) * .6 - .50) * 7, 0, 1)[..., None] * .85; q = q * (1 - m) + np.array([124, 121, 113]) * m; p.mat('band', '#ffffff', .8, tex=Image.fromarray(q.astype(np.uint8)))
    p.face('lid', (-.31, -.24, TOP), (1, 0, 0), (0, 1, 0), .62, .48, fit=True); p.box('gap', -.318, .318, -.248, .248, -.02, TOP - .0015)
    for a, b, c, e in ((-.42, .42, -.35, -.248), (-.42, .42, .248, .35), (-.42, -.318, -.248, .248), (.318, .42, -.248, .248)): p.box('band', a, b, c, e, -.02, PIT + .001)
    planar(p, 'band', .84, .84)


def grating(p, far, x0, x1, y0, y1, z, pitch, t=.0035, h=.030, cross=.10):
    """쇠 격자. 살은 y 방향으로 놓이고 가는 봉이 x 방향으로 잇는다."""
    m = 'steel'; pitch *= 2 if far else 1; t *= 1.7 if far else 1
    for a, b, c, d in ((x0, x1, y0, y0 + .006), (x0, x1, y1 - .006, y1), (x0, x0 + .006, y0, y1), (x1 - .006, x1, y0, y1)): p.box(m, a, b, c, d, z - h, z, skip=('-z',))
    for x in np.arange(x0 + pitch, x1 - pitch * .5, pitch): p.box(m, x - t / 2, x + t / 2, y0 + .006, y1 - .006, z - h, z, skip=('-z', '-y', '+y'))
    for y in np.arange(y0 + cross / 2, y1, cross): p.box(m, x0 + .006, x1 - .006, y - .003, y + .003, z - .005, z - .001, skip=('-z', '-x', '+x'))


def steel(p, seed, rust): p.mat('steel', '#ffffff', .5, .4, tex=paint('#85898a', seed, 128, rust=rust, streak=0, dirt=0, edge=0, fade=.15)); p.mat('pit', '#0d0d0c', 1.)


@prop('drain', '길가 빗물받이. 0.50×0.42 m, 콘크리트 테두리와 쇠 격자')
def _(p, far):
    cement(p); steel(p, 246, .8); w, d = .25, .21; a, b = .19, .15
    for q in ((-w, w, -d, -b), (-w, w, b, d), (-w, -a, -b, b), (a, w, -b, b)): p.rbox('cement', *q, -.03, TOP, r=.004, seg=1)
    planar(p, 'cement', .5, .5); p.face('pit', (-a, -b, PIT), (1, 0, 0), (0, 1, 0), 2 * a, 2 * b); grating(p, far, -a + .004, a - .004, -b + .004, b - .004, TOP - .001, .026, h=.006)


@prop('gutter', '배수로 콘크리트 뚜껑 한 장. 폭 0.36 m, 길이 0.60 m(로컬 x). 0.605 m 간격으로 잇는다. 색을 주면 조금씩 다르게 보인다')
def _(p, far):
    im = np.asarray(paint('#8f8c83', 247, 512, streak=0, dirt=0, edge=.16, fade=.16), float); rng = np.random.default_rng(248); m = np.clip((noise(512, 512, 40, rng) * .5 + noise(512, 512, 8, rng) * .5 - .58) * 6, 0, 1)[..., None] * .45; im = im * (1 - m) + np.array([74, 80, 58]) * m; p.mat('slab_paint', '#ffffff', .95, tex=Image.fromarray(im.clip(0, 255).astype(np.uint8))); p.mat('pit', '#0d0d0c', 1.); s = 1 if far else 2
    # 양 끝 가운데에 손을 넣는 홈이 있다.
    p.rbox('slab_paint', -.265, .265, -.18, .18, -.05, TOP, r=.006, seg=s)
    for x in (-1, 1):
        for y in (-1, 1): p.rbox('slab_paint', min(x * .30, x * .262), max(x * .30, x * .262), min(y * .18, y * .055), max(y * .18, y * .055), -.05, TOP, r=.006, seg=s)
    planar(p, 'slab_paint', .61, .61); p.face('pit', (-.302, -.18, PIT), (1, 0, 0), (0, 1, 0), .604, .36)


@prop('gutter_grate', '배수로 쇠 격자 뚜껑 한 장. 크기와 놓는 법은 gutter 와 같다')
def _(p, far): steel(p, 249, .6); p.face('pit', (-.302, -.18, PIT), (1, 0, 0), (0, 1, 0), .604, .36); grating(p, far, -.30, .30, -.18, .18, TOP - .001, .030, h=.006)


@prop('ramp', '현관이나 차고 턱에 대는 검은 고무 경사판. 폭 0.60 m, 깊이 0.24 m, 높이 0.10 m. 뒤(z=0)를 턱에 붙인다')
def _(p, far):
    im = np.asarray(paint('#34363a', 250, 256, streak=.1, dirt=.55, edge=.05, fade=.14), float); p.mat('rubber', '#ffffff', .9, tex=Image.fromarray(im.astype(np.uint8))); V = [(x, y, z) for x in (-.30, .30) for y, z in ((-.24, 0), (-.24, .008), (-.05, .10), (0, .10), (0, 0))]; F = [0, 5, 6, 0, 6, 1, 1, 6, 7, 1, 7, 2, 2, 7, 8, 2, 8, 3, 3, 8, 9, 3, 9, 4, 0, 1, 2, 0, 2, 3, 0, 3, 4, 5, 7, 6, 5, 8, 7, 5, 9, 8]; p.add('rubber', V, F, [(v[0] / .6 + .5, 1 + v[1] / .24) for v in V])
    if not far:
        for k in range(6): t = (k + .5) / 6; y, z = -.24 + .19 * t, .008 + .092 * t; p.bar('rubber', (-.27, y, z), (.27, y, z + .0001), .010, .010)
