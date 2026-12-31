#!/usr/bin/env python3
"""영상에 얹는 도트 글자: 이름표(tag)와 끝 제목(title, 지금 영상에는 쓰지 않는다). 비교선(wipe.scatter)과 같은 점으로 흩어진다.

q 는 글자가 맺힌 정도(0 흩어짐, 1 다 맺힘). 그림은 (높이, 폭, 3) 배열.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from wipe import rnd

FONTS = Path(__file__).resolve().parents[2] / "game/assets/fonts"
SERIF, SANS = "GowunBatang-Regular.ttf", "PretendardJP-Medium.otf"


def glyphs(text, size, font=SERIF, bold=0):
    """글자를 도트 자리표(참거짓)로 바꾼다. size 는 도트 수."""
    f = ImageFont.truetype(str(FONTS / font), size * 4)
    x0, y0, x1, y1 = f.getbbox(text, stroke_width=bold)
    m = Image.new("L", (x1 - x0 + 8, y1 - y0 + 8))
    ImageDraw.Draw(m).text((4 - x0, 4 - y0), text, 255, font=f, stroke_width=bold)
    m = m.resize((-(-m.width // 4), -(-m.height // 4)), Image.BOX)
    return np.asarray(m) > 112


def stamp(img, mask, x, y, dot, color, alpha=1.0):
    """도트 자리표를 그림 위에 찍는다. x, y 는 화소 자리(도트 격자에 맞춘다)."""
    h, w = img.shape[:2]
    x, y = round(x / dot) * dot, round(y / dot) * dot
    c = np.broadcast_to(np.asarray(color, np.float32), mask.shape + (3,))
    k = np.broadcast_to(np.asarray(alpha, np.float32), mask.shape) * mask
    c, k = (v.repeat(dot, 0).repeat(dot, 1) for v in (c, k))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + k.shape[1], w), min(y + k.shape[0], h)
    if x1 <= x0 or y1 <= y0:
        return
    c, k = c[y0 - y:y1 - y, x0 - x:x1 - x], k[y0 - y:y1 - y, x0 - x:x1 - x, None]
    img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - k) + c * k


def gather(mask, q, way=(1, 0), reach=26, seed=1, stray=0.0):
    """흩어진 점에서 글자가 맺히는 모습. (자리표, 둘레 여백 도트 수)를 돌려준다.

    q 0 이면 흩어져 없고 1 이면 온전하다. way 는 점이 흩어져 있던 쪽.
    stray 는 다 맺힌 뒤에도 way 쪽 끝에 남는 점의 양.
    """
    room = int(reach * 1.6) + 4
    out = np.zeros(np.array(mask.shape) + room * 2, bool)
    y, x = np.nonzero(mask)
    h, w = mask.shape
    along = (x / w if way[0] >= 0 else 1 - x / w) if abs(way[0]) > abs(way[1]) else y / h
    late = 0.55 * along + 0.45 * rnd(x // 2, y // 2, seed)        # way 쪽 끝이 늦게 맺힌다
    k = np.clip((q * 1.45 - late) / 0.45, 0, 1)
    k = k * k * (3 - 2 * k)

    def put(x, y, d, on):
        bx, by = x // 2, y // 2                                   # 두 도트씩 뭉쳐 다닌다
        nx = np.round(x + way[0] * d + (rnd(bx, by, seed, 8) - .5) * d * 0.6).astype(int) + room
        ny = np.round(y + way[1] * d + (rnd(bx, by, seed, 9) - .5) * d * 0.6).astype(int) + room
        on = on & (nx >= 0) & (ny >= 0) & (nx < out.shape[1]) & (ny < out.shape[0])
        out[ny[on], nx[on]] = True

    far = np.floor((0.15 + rnd(x // 2, y // 2, seed, 3)) * reach)
    put(x, y, np.round(far * (1 - k)), rnd(x // 2, y // 2, seed, 4) < k * 1.6)
    if stray and q > 0.5:
        d = 5 + np.floor(-np.log(1 - rnd(x // 2, y // 2, seed, 5) * 0.97) * reach * 0.34)
        put(x, y, d, (rnd(x // 2, y // 2, seed, 6) < stray * (along > 0.6)))
    return out, room


def soft(img, x, y, w, h, spread, alpha):
    """글자 뒤를 아주 옅게 가라앉힌다. 판이나 테두리처럼 보이지 않는다."""
    yy, xx = np.ogrid[0:img.shape[0], 0:img.shape[1]]
    dx = np.maximum(np.abs(xx - x - w / 2) - w / 2, 0) / spread
    dy = np.maximum(np.abs(yy - y - h / 2) - h / 2, 0) / spread
    img *= (1 - alpha * np.clip(1 - np.hypot(dx, dy), 0, 1) ** 2)[..., None]


def tag(img, text, side="left", q=1.0, dot=2, size=17, edge=36):
    """이름표(예전/지금). side 는 화면의 어느 아래 구석에 둘지. 흩어지는 쪽은 화면 가운데다."""
    img = img.astype(np.float32).copy()
    g = glyphs(text, size, SANS)
    h, w = g.shape
    x = edge if side == "left" else img.shape[1] - edge - w * dot
    y = img.shape[0] - edge - h * dot
    m, r = gather(g, q, (1, -0.15) if side == "left" else (-1, -0.15), 24, 3)
    soft(img, x, y, w * dot, h * dot, 46, 0.5 * min(q * 1.5, 1))
    stamp(img, m, x - (r - 1) * dot, y - (r - 1) * dot, dot, [10, 12, 20], 0.8)
    stamp(img, m, x - r * dot, y - r * dot, dot, [244, 236, 216])
    return np.clip(img, 0, 255).astype(np.uint8)


def title(img, q=1.0, dot=2, size=38, center=None):
    """끝 제목. 「맑음,」은 햇빛 색, 「비」는 비의 색이고 아래에 흩어진 점에서 맺힌다."""
    img = img.astype(np.float32).copy()
    cx, cy = center or (img.shape[1] / 2, img.shape[0] * 0.3)
    text = "맑음, 때때로 비"
    g = glyphs(text, size, bold=1)
    h, n = g.shape
    cut = n - glyphs("비", size, bold=1).shape[1] - 2
    x, y = cx - n * dot / 2, cy - h * dot / 2
    soft(img, x, y, n * dot, h * dot, 120, 0.42 * min(q * 1.5, 1))
    warm, pale, wet = (np.array(c, np.float32) for c in ([255, 224, 164], [240, 236, 226], [186, 208, 236]))
    word, rainy = g.copy(), g.copy()
    word[:, cut:] = False
    rainy[:, :cut] = False
    for part, way, seed, stray in ((word, (1, -0.1), 5, 0), (rainy, (-0.12, 1), 8, 0)):
        m, r = gather(part, q, way, 34, seed, stray)
        k = np.clip((np.arange(m.shape[1]) - r) / n, 0, 1)[None, :, None]
        c = np.where(k < 0.5, warm + (pale - warm) * np.clip((k - 0.22) / 0.2, 0, 1), pale + (wet - pale) * np.clip((k - 0.62) / 0.25, 0, 1))
        stamp(img, m, x - (r - 1) * dot, y - (r - 1) * dot, dot, [10, 12, 22], 0.65)
        stamp(img, m, x - r * dot, y - r * dot, dot, np.broadcast_to(c, m.shape + (3,)))
    return np.clip(img, 0, 255).astype(np.uint8)
