"""양복점 テーラーはなむら 의 그림. 단층 간판집에 물 빠진 푸른 나무 진열창, 안은 회칠 벽과 떡갈나무, 모직 두루마리.
꾸밈은 오래된 맞춤 양복점의 정석(진열창의 몸통, 재단대, 발틀, 옷감 선반, 전신 거울)이고 빛은 낮은 볕과 젖빛 유리등이다."""
import math

import numpy as np
from PIL import Image

from brush import ART, Canvas, HUSH, SIZES
from parts import mortar
from people import C, Figure, S_, V, keys, walk
from ramen import T, plank
from uta import rub

for names, how in (("front side", (.40, .95, .80)), ("wall left back", (.55, .93, 1.0)), ("floor oak drawers", (.38, .92, .80)), ("blue", (.40, .92, .85)), ("shelf", (.12, .95, .85)), ("base mosaic", (.40, .85, .6)), ("ceil", (.5, .9, .8)), ("board", (.15, .98, .85)), ("curtain", (.3, .9, .8))):
    for n in names.split(): HUSH["yo_" + n] = how

WOOL = ("k2", "k3", "b1", "b2", "s2", "s3", "w3", "g2", "b2", "b1", "s1", "w2", "r1", "s4", "w4")


def blue(c, x, y, w, h, down=True):
    """여러 번 덧칠했다가 물 빠진 푸른 나무. 모서리는 닳아 속살이 비친다."""
    c.rect(x, y, w, h, "b2")
    for _ in range(int(w * h / 5)):
        a, b, l = c.d.uniform(0, w), c.d.uniform(0, h), c.d.uniform(1, 9)
        c.shift(x + a, y + b, T, min(l, h - b), c.d.choice([-1, -1, 1])) if down else c.shift(x + a, y + b, min(l, w - a), T, c.d.choice([-1, -1, 1]))
    c.edge(x, y, w, h, "b4", "b0", T)
    for _ in range(int((w + h) / 5)): c.rect(x + c.d.choice([0, w - T]), y + c.d.uniform(0, h - 1), T, c.d.uniform(.4, 1.8), "w5")


def panel(c, x, y, w, h, k="b"):
    """액자처럼 파낸 널"""
    c.edge(x, y, w, h, f"{k}0" if k == "b" else "w2", f"{k}4" if k == "b" else "w5", T); c.shift(x + T, y + T, w - T * 2, T, -1); c.edge(x + 1.4, y + 1.4, w - 2.8, h - 2.8, f"{k}4" if k == "b" else "w5", f"{k}1" if k == "b" else "w2", T)


def weave(c, x, y, w, h, tone, kind):
    """모직 무늬. 0 민무늬, 1 줄무늬, 2 헤링본, 3 격자"""
    c.rect(x, y, w, h, tone)
    X, Y, W, H = (round(v * 3) for v in (x, y, w, h))
    for j in range(H):
        for i in range(W):
            on = (kind == 1 and i % 5 == 0) or (kind == 2 and (i % 8 < 4) == ((i + j * (1 if i // 4 % 2 else -1)) % 4 < 2) and j % 2 == 0) or (kind == 3 and (i % 9 == 0 or j % 9 == 0)) or (kind == 0 and (i * 7 + j * 5) % 11 == 0)
            if on: c.shift((X + i) * T, (Y + j) * T, T, T, 1)


def front():
    c = Canvas(96, 147, None, 501)
    c.rect(0, 26, 96, 121, "s5"); mortar(c, 0, 26, 96, 60, "s", 5)
    # 가운데가 봉긋한 간판벽. 미장으로 돋운 테두리와 글자
    for i in range(96 * 3):
        x = i * T; u = abs(x - 48) / 48; y = 14 if u > .62 else 14 - 11 * math.cos(u / .62 * math.pi / 2) ** .8
        c.rect(x, y, T, 27 - y, "s5"); c.rect(x, y, T, 2.2, "s4"); c.rect(x, y, T, T * 2, "s6"); c.rect(x, y + 2.2, T, T * 2, "s2")
    mortar(c, 26, 14, 44, 14, "s", 5); c.fade(0, 18, 96, 12, -1, .5, 0)
    for x in (0, 90): c.rect(x, 16, 6, 131, "s5"); c.edge(x, 14, 6, 133, "s6", "s2", T); [c.rect(x + 1.6 + q * 1.4, 26, T, 100, "s3") for q in range(3)]; c.rect(x - .5, 14, 7, 3, "s4"); c.edge(x, 14, 6, 3, "s6", "s2", T)
    c.ring(48, 14.6, 5.4, "s4", "s5", None, .8); c.line(45.4, 17.6, 50.2, 11.2, "s2", None, T * 2); c.line(50.6, 17.6, 45.8, 11.2, "s2", None, T * 2); c.ring(45, 17.8, 1.1, "s2", None, None, T * 2); c.ring(51, 17.8, 1.1, "s2", None, None, T * 2)      # 가위를 돋운 둥근 장식
    c.edge(9, 30, 78, 19, "s3", "s6", T * 2); c.edge(10.4, 31.4, 75.2, 16.2, "s6", "s3", T)
    c.fade(9, 30, 78, 6, -1, .8, 0)
    c.rect(0, 52, 96, 3.4, "s4"); c.rect(0, 52, 96, T * 2, "s6"); c.rect(0, 55.4, 96, .8, "s2"); [c.rect(3 + q * 4, 53.6, 1.8, 1.8, "s5") for q in range(23)]; c.fade(0, 56, 96, 7, -1, 1, 0)
    for x, n in ((22, 40), (80, 26)):
        y = 26.
        for _ in range(n): c.rect(x, y, T, .7, "s2"); y += .7; x += c.d.choice([-T, 0, 0, T])
    c.drips(0, 56, 96, 26, 10); c.drips(8, 26, 80, 14, 12)
    # 푸른 나무 진열창
    blue(c, 3, 62, 90, 85); c.rect(3, 62, 90, 4.6, "b2"); c.edge(3, 62, 90, 4.6, "b4", "b0", T)
    for a, b, w, h in ((5, 67, 32, 80), (41, 69, 50, 61)): c.rect(a, b, w, h, None); c.edge(a - 1.4, b - 1.4, w + 2.8, h + 2.8, "b0", "b4", T)
    c.rect(41, 82, 50, 1.6, "b2"); c.rect(41, 82, 50, T, "b4"); c.rect(41, 83.3, 50, T, "b0")
    for x in (53.4, 65.8, 78.2): c.rect(x, 69, 1., 13, "b2"); c.rect(x, 69, T, 13, "b4")
    c.rect(39, 130, 54, 2.4, "b3"); c.rect(39, 130, 54, T, "b5"); c.rect(39, 132.4, 54, T * 2, "k1")
    tiles_(c, 39, 133, 54, 14); c.rect(0, 144, 96, 3, "s3"); c.fade(0, 138, 96, 9, -1, 0, .8); c.rect(5, 67, 32, 80, None)
    for x, y in ((38, 120), (92, 96), (4, 126)): rub(c, x, y, 1.2, 14, 50)
    c.save("yo_front")


def board():
    """간판벽에 덧댄 짙푸른 나무 간판. 금박은 군데군데 벗겨졌다."""
    c = Canvas(76, 17, "b1", 511); plank(c, 0, 0, 76, 17, "b", 1, 8.5, False); c.edge(0, 0, 76, 17, "b3", "k1", T * 2); c.edge(1.6, 1.6, 72.8, 13.8, "o2", "o2", T)
    c.text("はなむら", 27, 8.4, 11, "o4", 26, "min", under="k1"); c.text("洋服店", 60, 9.4, 7, "o4", 26, "min", under="k1")
    for _ in range(150): c.shift(c.d.uniform(4, 72), c.d.uniform(3, 14), c.d.uniform(.3, .9), T, -1)
    c.drips(0, 0, 76, 14, 8); c.save("yo_sign")


def tiles_(c, x, y, w, h):
    """손바닥만 한 청회색 유약 타일. 몇 장은 이가 나갔다."""
    c.rect(x, y, w, h, "k2")
    for j in range(int(h // 3.5)):
        for i in range(int(w // 6) + 1):
            a = x + i * 6 - (j % 2) * 3; b = max(a, x); e = min(a + 5.7, x + w)
            if e - b > .4: c.rect(b, y + j * 3.5, e - b, 3.2, c.d.choice(["b1", "b2", "b1", "t2"])); c.rect(b, y + j * 3.5, e - b, T, "b4"); c.rect(b + .5, y + j * 3.5 + .8, min(1.4, e - b - .5), T, "b5") if e - b > 2 else None; c.d.random() < .08 and c.rect(b, y + j * 3.5 + 2, 1.2, 1.2, "s3")


def outside():
    c = Canvas(256, 116, "s4", 502)      # 골목 쪽 옆벽: 아래는 널, 위는 색 바랜 함석
    from parts import tin, uprights
    tin(c, 0, 0, 256, 64, "s", 2); plank(c, 0, 64, 256, 52, "w", 2, 7); c.rect(0, 62, 256, 2, "w4"); c.rect(0, 62, 256, T, "w5"); c.rect(0, 64, 256, T * 2, "k1")
    for x in (3, 60, 122, 192, 252): c.rect(x - 2, 0, 3.6, 116, "w3"); c.rect(x - 2, 0, T, 116, "w5"); c.rect(x + 1.2, 0, T, 116, "k1")
    x, y = 136, 46; c.rect(x - 2, y - 2, 42, 36, "b2"); c.edge(x - 2, y - 2, 42, 36, "b4", "b0", T)      # 젖빛 유리창
    for i in range(3): c.rect(x + i * 12.7, y, 12, 32, "w6", 100); c.fade(x + i * 12.7, y, 12, 32, -1, .7, 0); c.rect(x + i * 12.7, y + 16, 12, .8, "b2")
    c.rect(x - 3, y + 33, 44, 1.6, "b3"); c.fade(0, 100, 256, 16, -1, 0, .9); c.drips(0, 0, 256, 60, 40); c.save("yo_side")
    c = Canvas(24, 80, "b2", 503); blue(c, 0, 0, 24, 80); panel(c, 3, 4, 18, 34); panel(c, 3, 42, 18, 34); c.rect(7, 12, 10, 14, "o2"); c.edge(7, 12, 10, 14, "o4", "o0", T); [c.text(a, 12, b, 2.6, "k1", None, "min") for a, b in (("御誂", 15.4), ("仕立直し", 19), ("寸法承", 22.6))]; c.save("yo_blue")
    c = Canvas(24, 17, "b2", 504); tiles_(c, 0, 3, 24, 14); c.rect(0, 0, 24, 3, "b3"); c.rect(0, 0, 24, T, "b5"); c.save("yo_base")
    c = Canvas(32, 24, "s4", 505)        # 문 앞 바닥: 잘게 깐 모자이크 타일
    for j in range(16):
        for i in range(22): k = "b1" if (i in (1, 20) or j in (1, 14)) else ("k2" if (i + j) % 6 == 0 and (i - j) % 6 == 0 else c.d.choice(["s5", "s5", "s4"])); c.rect(i * 1.5, j * 1.5, 1.2, 1.2, k)
    rub(c, 16, 14, 10, 10, 260, -1); c.save("yo_mosaic")
    c = Canvas(27, 66, "b2", 506)        # 유리문. 놋쇠 손잡이와 밀판
    blue(c, 0, 0, 27, 66); c.rect(4, 4, 19, 40, None); c.edge(3, 3, 21, 42, "b0", "b4", T); panel(c, 4, 48, 19, 13); c.rect(4, 14, 19, .9, "b2"); c.rect(4, 14, 19, T, "b4")
    c.rect(22.8, 26, 2.2, 13, "o2"); c.edge(22.8, 26, 2.2, 13, "o5", "o0", T); c.rect(20, 31, 4, 1.2, "o3"); c.rect(20, 31, 4, T, "o5"); c.rect(2, 62, 23, 2.4, "o2"); c.rect(2, 62, 23, T, "o4"); rub(c, 23, 40, 2, 5, 40); c.save("yo_door")
    c = Canvas(19, 11, None, 507); c.rect(0, 0, 19, 11, "w4"); c.edge(0, 0, 19, 11, "w6", "w2", T); c.text("営業中", 9.5, 5.4, 5, "k1", None, "min"); c.save("yo_open")
    c = Canvas(50, 13, None, 508)        # 진열창 윗칸마다 한 글자씩 붙인 금박
    for q, ch in enumerate("テーラー"): c.text(ch, (6.2, 18.9, 31.3, 43.6)[q], 6.4, 8.4, "o4", 60, "min", under="k1")
    c.save("yo_gilt")
    c = Canvas(18, 27, None, 509)        # 골목 모퉁이에 매단 쇠가위
    for s in (-1, 1): c.line(9 + s * 3.4, 25, 9 - s * 1.6, 9, "k2", None, 1.2); c.line(9 - s * 1.6, 9, 9 - s * .2, 1, "k3", None, .9); c.ring(9 + s * 4, 22.6, 3.4, "k3", None, None, 1.2)
    c.ring(9, 12.6, 1, "s4", "k2"); c.outline("k0"); c.save("yo_shears")
    c = Canvas(64, 64, "s3", 510); from parts import tin as tin_; tin_(c, 0, 0, 64, 64, "s", 2); [c.rect(c.d.uniform(0, 60), c.d.uniform(0, 60), c.d.uniform(1, 5), T, c.d.choice(["o1", "o0", "w3"])) for _ in range(90)]; c.save("yo_roof")


def room():
    def plaster(c, w, h, x=0):
        c.rect(x, 0, w, h, "w6"); [c.shift(x + c.d.uniform(0, w - 2), c.d.uniform(0, h), c.d.uniform(.4, 1.8), T, -1) for _ in range(int(w * 4))]; c.rect(x, 0, w, 2, "w4"); c.rect(x, 0, w, T, "w5"); c.rect(x, 2, w, T, "w2"); c.fade(x, 2, w, 14, -1, .6, 0)
        y = h - 31; c.rect(x, y, w, 31, "w4"); plank(c, x, y, w, 31, "w", 4, 8); c.rect(x, y - 1, w, 2, "w5"); c.rect(x, y - 1, w, T, "w6"); c.rect(x, y + 1, w, T, "w2"); c.rect(x, h - 4, w, 4, "w3"); c.rect(x, h - 4, w, T, "w5"); c.fade(x, h - 8, w, 8, -1, 0, .6); c.drips(x, 3, w, int(w / 6), 8)
    H = 94; c = Canvas(188, H, "s5", 520); plaster(c, 188, H)
    x, y = 56, 24; c.rect(x - 2, y - 2, 42, 36, "w4"); c.edge(x - 2, y - 2, 42, 36, "w6", "w2", T)      # 골목으로 난 젖빛 창. 저녁빛이 푸르스름하게 밴다.
    for i in range(3): c.rect(x + i * 12.7, y, 12, 32, "b4", 80); c.fade(x + i * 12.7, y, 12, 14, 1, .8, 0); c.fade(x + i * 12.7, y + 18, 12, 14, -1, 0, .6); c.rect(x + i * 12.7, y + 16, 12, .8, "w4")
    c.rect(x - 3, y + 33, 44, 1.8, "w5"); c.rect(x - 3, y + 33, 44, T, "w6"); c.fade(x - 3, y + 35, 44, 4, -1, .8, 0)
    c.rect(100, 26, 34, 1.4, "w3"); c.rect(100, 26, 34, T, "w5"); [c.rect(104 + q * 8, 27, .7, 1.4, "o3") for q in range(4)]      # 형지를 거는 못대
    rub(c, 40, 62, 36, 5, 200); rub(c, 120, 64, 40, 4, 160); c.save("yo_left")
    c = Canvas(90, H, "s5", 521); plaster(c, 90, H); c.save("yo_back")
    c = Canvas(96, 40, "s5", 522); plaster(c, 96, 71); c.save("yo_wall")
    c = Canvas(96, 96, "w4", 523); plank(c, 0, 0, 96, 96, "w", 4, 5.4); [c.rect(c.d.uniform(0, 95), c.d.uniform(0, 95), *c.d.choice([(T, 1.4), (1.6, T), (.9, T)]), c.d.choice(["s6", "b3", "k2", "r3", "s6"])) for _ in range(90)]; rub(c, 22, 48, 14, 48, 900); c.save("yo_floor")
    c = Canvas(96, 96, "s4", 524); [plank(c, 0, 0, 96, 96, "s", 4, 12)]; c.save("yo_ceil")
    c = Canvas(64, 48, "w4", 525); plank(c, 0, 0, 64, 48, "w", 4, 9); c.save("yo_oak")
    c = Canvas(72, 28, "w3", 526)        # 재단대 옆면: 얕은 서랍이 층층이
    plank(c, 0, 0, 72, 28, "w", 3, 9, False); c.edge(0, 0, 72, 28, "w5", "w1", T)
    for i in range(3):
        for j in range(3): a, b = 2 + i * 23.2, 2 + j * 7.6; c.rect(a, b, 21.6, 6.6, "w4"); c.edge(a, b, 21.6, 6.6, "w6", "w2", T); [c.shift(a + c.d.uniform(1, 14), b + c.d.uniform(1, 5), c.d.uniform(2, 6), T, -1) for _ in range(6)]; c.rect(a + 8.6, b + 2.6, 4.4, 1.6, "o2"); c.rect(a + 8.6, b + 2.6, 4.4, T, "o5"); rub(c, a + 10.8, b + 4.6, 4, 1, 20)
    c.save("yo_drawers")
    c = Canvas(52, 26, "s4", 527); [c.rect(i * T, 0, T, 26, f"s{(3, 4, 5, 5, 4)[int((math.sin(i * .42) + math.sin(i * .17 + 1) + 2) * 1.1)]}") for i in range(156)]; c.rect(0, 0, 52, 1, "s6"); c.rect(0, 25, 52, 1, "s3"); c.save("yo_curtain")


def shelf():
    """옷감 선반: 판에 감은 모직을 뉘어 층층이 쌓았다. 끝단마다 색과 무늬가 다르다."""
    c = Canvas(80, 90, "k1", 530)
    c.rect(0, 0, 80, 3, "w4"); c.rect(0, 0, 80, T, "w6"); c.rect(0, 2.6, 80, T, "w2")
    for r in range(4):
        y0, h = 3 + r * 15.4, 15.4
        for k in range(3):
            x0 = 1.4 + k * 26.4; w = 25; y = y0 + h - 1.6; c.fade(x0, y0, w, 5, -1, 1, .3)
            while y > y0 + 2.6:
                t = c.d.uniform(1.6, 2.7); a = c.d.uniform(0, 1.6); e = w - a - c.d.uniform(0, 1.8); tone = c.d.choice(WOOL)
                if y - t < y0 + 1: break
                weave(c, x0 + a, y - t, e, t, tone, c.d.choice([0, 0, 1, 2, 3])); c.shift(x0 + a, y - t, e, T, 1); c.rect(x0 + a, y - T, e, T, "k0"); c.shift(x0 + a + e - 1.2, y - t, 1.2, t, -1); c.rect(x0 + a, y - t + T, T, t - T * 2, "k0")
                if c.d.random() < .3: q = x0 + a + c.d.uniform(2, e - 5); c.rect(q, y - t + T, 2, 1.7, "s6"); c.rect(q + T, y - t + T * 3, 1.2, T, "k2")      # 값표
                y -= t
        c.rect(0, y0 + h - 1.6, 80, 1.6, "w4"); c.rect(0, y0 + h - 1.6, 80, T, "w6"); c.rect(0, y0 + h - T, 80, T, "w1")
    for x in (0, 26.4, 52.8, 78.6): c.rect(x, 0, 1.4, 66, "w4"); c.rect(x, 0, T, 66, "w6"); c.rect(x + 1, 0, T, 66, "w2")
    c.rect(0, 64.6, 80, 25.4, "w3"); plank(c, 0, 64.6, 80, 25.4, "w", 3, 9, False); c.rect(0, 64.6, 80, 1.4, "w5"); c.rect(0, 64.6, 80, T, "w6")
    for k in range(3): c.rect(2 + k * 26.4, 68, 23, 9, "w4"); c.edge(2 + k * 26.4, 68, 23, 9, "w6", "w2", T); c.rect(2 + k * 26.4, 79, 23, 9, "w4"); c.edge(2 + k * 26.4, 79, 23, 9, "w6", "w2", T); [c.rect(11.6 + k * 26.4, y, 4, 1.2, "o3") for y in (72, 83)]
    c.save("yo_shelf")


def things():
    c = Canvas(27, 72, "w5", 540)        # 위에서 본 재단대: 펼친 감색 모직과 형지, 초크 자국, 자, 가위
    plank(c, 0, 0, 27, 72, "w", 5, 9); c.edge(0, 0, 27, 72, "w6", "w2", T * 2); weave(c, 2, 11, 23.4, 44, "b1", 2); c.rect(2, 55, 23.4, .7, "k1"); c.rect(2, 11, 23.4, T, "b3"); c.shift(2, 34, 23.4, T, -1); c.shift(2, 34 + T, 23.4, T, 1)
    for a, b, w, h in ((4.6, 14, 9.6, 17), (15.6, 15, 7, 15)):      # 누런 형지
        for j in range(int(h * 3)): q = 1.6 * math.sin(j / h * .9) ** 2; c.rect(a + q, b + j * T, w - q * 1.6, T, "w6")
        c.edge(a + 1, b + 1, w - 2.6, h - 2, "o3", "o3", T); c.rect(a + w * .4, b + 3, T, h - 6, "k2"); c.ring(a + w * .4, b + h * .6, .8, "k2", None, None, T); c.rect(a + 2, b + h - 1, w - 4, .8, "s4")
    for a, b, d, e in ((4, 37, 21, 36), (6, 40, 6.6, 53), (6.6, 53, 20, 51), (21, 36, 22, 50)): c.line(a, b, d, e, "s5", None, T)
    c.rect(1.4, 57.6, 24, 1.7, "o3"); c.rect(1.4, 57.6, 24, T, "o5"); [c.rect(1.8 + q, 58, T, .9 if q % 5 == 0 else .5, "k1") for q in range(24)]
    for s in (-1, 1): c.line(8, 64, 15, 64 + s * .8, "s4", None, T * 2); c.ring(6, 64 + s * 1.7, 1.7, "k2", None, None, T * 2)      # 재단 가위
    c.ring(20, 63, 2.6, "r2", "r3"); [c.rect(18.4 + c.d.uniform(0, 3), 61.4 + c.d.uniform(0, 3), T, T, c.d.choice(["s6", "o5", "b4"])) for _ in range(12)]      # 바늘방석
    c.rect(21, 67.4, 3, 1.4, "s6"); c.rect(3, 4, 11, 4, "g2"); c.edge(3, 4, 11, 4, "g4", "g0", T); [c.ring(18 + q * 2.6, 5.6, 1, k, k) for q, k in enumerate(("r3", "b3", "o3"))]; rub(c, 1.4, 36, 1, 26, 120); c.save("yo_board")
    c = Canvas(9, 6, None, 541); c.turned(3.8, 2.6, [(0, 2.4), (.5, 3), (2.6, 3.6)], "s", 2.4); c.rect(.4, 4.8, 7.4, .9, "s4"); c.rect(1, .4, 5.4, 1.1, "w4"); c.rect(1, .4, 5.4, T, "w6"); c.rect(1.4, 1.4, .8, 1.6, "s3"); c.rect(5.2, 1.4, .8, 1.6, "s3"); c.save("yo_iron")
    c = Canvas(26, 17, None, 542)        # 까만 몸통에 금박을 두른 재봉틀
    c.rect(1, 14.6, 24, 2, "k2"); c.rect(1, 14.6, 24, T, "s4"); c.rect(2, 15.4, 22, T, "o4"); c.rect(18, 4, 4.4, 10.8, "k2"); c.rect(4, 3, 18, 3.8, "k2"); c.rect(3, 3, 3.6, 7.6, "k2"); c.ring(19, 6, 2.6, "k2", "k2"); c.rect(4, 3, 18, T, "s4"); c.rect(3, 3, T, 7, "k3"); c.rect(18, 7, T, 7.6, "k3")
    c.rect(8, 4.6, 9, T, "o4"); c.rect(8, 5.8, 9, T, "o3"); [c.rect(8.6 + q * 1.1, 5.1, T, T, "o5") for q in range(8)]; c.ring(20.4, 11, 1, "o3", None, None, T); c.rect(3.6, 7, 2, 2, "s4"); c.rect(3.6, 7, 2, T, "s6"); c.rect(4.4, 10.6, T * 2, 3, "s5"); c.rect(3.6, 13.4, 2.4, .7, "s5"); c.rect(11, .6, 1.4, 2.4, "r3"); c.rect(11, .6, T, 2.4, "r5"); c.rect(10.6, .4, 2.2, T, "w5"); c.save("yo_machine")
    c = Canvas(9, 9, None, 543); c.ring(4.5, 4.5, 4, "k3", None, None, 1.1); [c.line(4.5, 4.5, 4.5 + 3.4 * math.cos(a), 4.5 + 3.4 * math.sin(a), "k3", None, T * 2) for a in (0, math.tau / 3, math.tau * 2 / 3)]; c.ring(4.5, 4.5, 3.8, "s4", None, None, T); c.ring(4.5, 4.5, .8, "s5", "s4"); c.save("yo_wheel")
    c = Canvas(30, 24, None, 544)        # 발틀의 무쇠 다리
    for x in (1, 27): c.rect(x, 0, 1.4, 22, "k2"); c.rect(x, 0, T, 22, "s3"); c.rect(x - 1, 22, 3.6, 1.6, "k2")
    c.line(2, 2, 14.6, 13, "k2", None, .9); c.line(28, 2, 15, 13, "k2", None, .9); c.line(2, 20, 14.6, 13, "k2", None, .9); c.line(28, 20, 15, 13, "k2", None, .9); c.ring(15, 12, 4.4, "k3", None, None, 1); c.ring(15, 12, 2, "o2", None, None, T * 2); [c.ring(a, b, 2.2, "k3", None, None, .7) for a, b in ((6, 9), (24, 9), (6, 16), (24, 16))]; c.save("yo_legs")
    c = Canvas(14, 9, "k2", 545); c.edge(0, 0, 14, 9, "s4", "k0", T); [c.rect(1.4 + (q % 4) * 3, 1.4 + (q // 4) * 2.4, 2, 1.4, None) for q in range(12)]; c.save("yo_treadle")
    c = Canvas(16, 14, None, 546); weave(c, 0, 2, 16, 12, "s3", 2); [c.rect(i * T, 0, T, 2 + 1.4 * math.sin(i * .3), None) for i in range(48)]; [c.shift(x, 2, T * 2, 12, -1) for x in (3, 7.4, 12)]; [c.rect(1 + q * 1.6, 6, .8, T, "s6") for q in range(9)]; c.save("yo_work")
    c = Canvas(12, 26, None, 547)        # 벽시계. 추는 따로 흔들린다.
    c.rect(1, 1, 10, 24, "w3"); c.edge(1, 1, 10, 24, "w5", "w1", T * 2); c.rect(0, 0, 12, 1.4, "w4"); c.rect(0, 24.6, 12, 1.4, "w4"); c.ring(6, 7, 4, "o3", "s6"); [c.rect(6 + 3.1 * math.sin(a * math.tau / 12) - T / 2, 7 - 3.1 * math.cos(a * math.tau / 12) - T / 2, T, T, "k1") for a in range(12)]; c.line(6, 7, 8, 8.6, "k0", None, T * 2); c.line(6, 7, 6.2, 4.2, "k0", None, T); c.rect(3, 13, 6, 10, "k1"); c.edge(3, 13, 6, 10, "o2", "o3", T); c.save("yo_clock")
    c = Canvas(4, 9, None, 548); c.rect(1.8, 0, T, 6, "o4"); c.ring(2, 6.8, 1.4, "o4", "o3"); c.rect(1.3, 5.9, .7, T, "o5"); c.save("yo_bob")
    for n, (w, h) in enumerate(((11, 22), (9, 26), (12, 18), (8, 24))):      # 못에 꿰어 건 누런 형지
        c = Canvas(w, h, None, 550 + n)
        for j in range(h * 3): v = j / h / 3; a = (.3 + 1.6 * math.sin(v * 3 + n)) if n != 2 else 1.4 * v; b = w - .4 - (1.8 * math.cos(v * 2.4 + n) ** 2); c.rect(a, j * T, b - a, T, "w5" if n % 2 else "w6"); c.rect(a, j * T, T, T, "w4"); c.rect(b - T, j * T, T, T, "w3")
        c.ring(w / 2, 1.8, .6, "k1", "k1"); c.line(w * .5, 5, w * .46, h - 4, "k2", None, T); c.line(w * .3, h * .7, w * .7, h * .66, "r3", None, T); c.text(("前", "後", "袖", "衿")[n], w * .56, h * .42, 3, "k2", None, "min"); c.specks(1, 1, w - 2, h - 2, 14, -1); c.save(f"yo_paper{n}")
    for n in range(2):                   # 옷본 그림 액자
        c = Canvas(14, 19, "w3", 556 + n); c.edge(0, 0, 14, 19, "w5", "w1", T * 2); c.rect(1.4, 1.4, 11.2, 16.2, "s6")
        for q in range(2 - n): x = 4.6 + q * 4.6 + n * 2.4; k = ("b", "w")[q ^ n]; c.turned(x, 3, [(0, .5), (1, .9), (1.8, .6), (2.2, 1.9), (7, 1.7), (7.4, 1.4), (13, 1.1)], k, 1.4); c.rect(x - .3, 5.2, .7, 1.8, "s6"); c.rect(x - .5, 3.2, 1.1, .9, "w5"); c.rect(x - 1, 2.8, 2.1, T * 2, "k2")
        c.save(f"yo_plate{n}")
    for n, k in enumerate(("b1", "k2", "s2", "w3", "g2")):      # 옷걸이에 건 다 지은 양복
        c = Canvas(17, 31, None, 560 + n); c.line(8.5, 2.6, 8.5, .8, "s5", None, T * 2); c.line(8.5, 2.6, 2, 5, "w5", None, .9); c.line(8.5, 2.6, 15, 5, "w5", None, .9)
        for j in range(4 * 3, 30 * 3): y = j * T; v = (y - 4) / 26; a = 8.5 - 7.6 * min(1, .35 + v * 6) + .5 * math.sin(v * 5); weave(c, a, y, (8.5 - a) * 2, T, k, 0)
        weave(c, 1.6, 6, 13.8, 24, k, (2, 1, 3, 2, 0)[n]); [c.shift(x, 9, T * 2, 21, -1) for x in (4, 12.6)]; c.line(8.5, 14, 5.6, 4.6, "k0", None, T * 2); c.line(8.5, 14, 11.4, 4.6, "k0", None, T * 2); c.rect(7.5, 4.4, 2, 6, "s6"); c.rect(8.2, 5, .7, 6, ("r2", "b3", "o2", "g3", "k3")[n]); c.rect(8.4, 14, T, 16, "k0"); [c.rect(8.9, y, T * 2, T * 2, "k0") for y in (15, 19)]; c.rect(11, 11, 2, T, "s6"); c.shift(1.6, 6, T, 24, 1); c.save(f"yo_suit{n}")
    c = Canvas(40, 34, None, 566); x = 0.     # 옷걸이대를 옆에서 본 소매들
    while x < 37: w = c.d.uniform(3., 4.4); k = c.d.choice(WOOL); y = c.d.uniform(2, 3.4); h = 34 - y - c.d.uniform(0, 5); weave(c, x, y + 1, w, h, k, c.d.choice([0, 0, 0, 1])); c.rect(x + .6, y, w - 1.4, 1.2, k); c.shift(x, y + 1, T, h, 1); c.shift(x + w - T * 3, y + 1, T * 3, h, -1); [c.rect(x + 1.2, y + h - 3 - q * 1.2, T, T, "s5") for q in range(3)]; x += w + .1
    c.save("yo_sleeves")
    c = Canvas(56, 60, None, 570)        # 거울 위의 세월: 가장자리로 번진 검은 점과 손자국
    for _ in range(420):
        s = c.d.randrange(4); d = abs(c.d.gauss(0, .8)); p = c.d.random(); x, y = ((d, p * 60), (56 - d, p * 60), (p * 56, d), (p * 56, 60 - d))[s]; c.rect(x, y, T, T * c.d.choice([1, 1, 2]), c.d.choice(["k2", "w2", "s3"]))
    c.save("yo_foxing")
    c = Canvas(12, 11, None, 571); c.rect(5.4, 0, 1.2, 1.4, "o3"); c.turned(6, 1.2, [(0, 1.3), (.8, 1.8), (1.4, 3), (6, 5.6), (6.8, 5.7)], "s", 5.4, 175); c.rect(.4, 7.6, 11.2, T * 2, "s6", 220); c.ring(6, 8.2, 1.5, "o5", "o5", 235); c.save("yo_lamp", 0)
    c = Canvas(20, 20, None, 572); c.ring(10, 10, 9.6, "w3", "w4"); [c.ring(10, 10, r, "w5", None, None, T) for r in (8, 5.4, 3)]; rub(c, 10, 10, 6, 6, 120); c.save("yo_step")
    c = Canvas(20, 3, None, 573); c.rect(0, 1, 20, T, "s6"); [c.rect(c.d.uniform(0, 19), .8 + c.d.uniform(0, .7), T, T, "s6") for _ in range(26)]; c.save("yo_chalk", 0)
    c = Canvas(34, 6, None, 574)         # 눕혀 둔 옷감 두루마리
    weave(c, 0, 0, 34, 6, "g2", 3); [c.shift(0, y, 34, T, s) for y, s in ((0, 1), (T, 1), (4.6, -1), (5, -1), (5.4, -2))]; c.rect(24, 1, 3, 4, "s6"); c.rect(24.6, 2, 1.8, T, "k1"); c.save("yo_bolt")
    c = Canvas(6, 6, None, 575); c.ring(3, 3, 2.7, "g3", "g2"); c.ring(3, 3, 1.8, "g1", None, None, T); c.ring(3, 3, .9, "w5", "w4"); c.save("yo_bolt_end")
    c = Canvas(7, 7, None, 576); c.turned(3.5, 1, [(0, .6), (.8, 1.4), (3, 1.9), (4, 2.9), (4.4, 3)], "o", 3, None, 1.6); c.rect(3.2, 5.6, .7, 1, "o1"); c.save("yo_bell")


def small():
    c = Canvas(28, 20, "w3", 580)        # 실패걸이: 색실이 층층이 꽂혀 있다
    plank(c, 0, 0, 28, 20, "w", 3, 7); c.edge(0, 0, 28, 20, "w5", "w1", T)
    for j in range(3):
        c.rect(1, 6 + j * 6.2, 26, .8, "w5"); c.rect(1, 6.8 + j * 6.2, 26, T, "w1")
        for i in range(9):
            if c.d.random() < .12: c.rect(3 + i * 2.8, 3.4 + j * 6.2, T, 2.6, "s4"); continue
            k = c.d.choice(["k2", "k3", "b1", "b3", "s5", "s6", "w4", "g3", "r2", "o3", "v2"]); x, y = 2 + i * 2.8, 2.2 + j * 6.2; c.rect(x, y, 2, 3.6, k); c.rect(x, y, T, 3.6, k); c.shift(x + T, y, T, 3.6, 1); c.shift(x + 1.6, y, T, 3.6, -1); c.rect(x - .2, y, 2.4, T, "w5"); c.rect(x - .2, y + 3.4, 2.4, T, "w4")
    c.save("yo_spools")
    c = Canvas(16, 14, None, 581)        # 자투리 천이 넘치는 광주리
    for _ in range(26): c.rect(c.d.uniform(1.4, 11), c.d.uniform(.6, 4), c.d.uniform(1.4, 4), c.d.uniform(.8, 2.2), c.d.choice(WOOL + ("s6", "w5")))
    for j in range(10 * 3):
        y = 4 + j * T; a = 1 + j * .025; [c.rect(a + i * 1.2, y, 1.2, T, "o2" if (i + j // 2) % 2 else "w3") for i in range(int((16 - a * 2) / 1.2))]
    c.rect(.6, 3.8, 14.8, .9, "o3"); c.rect(.6, 3.8, 14.8, T, "o4"); c.save("yo_basket")
    c = Canvas(12, 16, "s6", 582)        # 벽에 핀으로 꽂은 치수표
    c.edge(0, 0, 12, 16, "s6", "s3", T); c.text("寸法", 6, 2.4, 2.6, "k2", None, "min"); [c.rect(1.4, 4.6 + q * 1.5, 9.2, T, "s4") for q in range(8)]; [c.rect(5 + (q % 2) * .6, 4. + q * 1.5, c.d.uniform(1.6, 4.4), T, "b1") for q in range(7)]; c.rect(5.6, .3, .7, .7, "r3"); c.save("yo_sizes")


def across():
    """진열창 유리에 비치는 맞은편 줄. 이미 찍은 앞면들을 자리대로 이어 붙인다."""
    whole = Image.new("RGB", (786, 224), (30, 24, 26)); 
    for name, x in (("n_coin", -28.6), ("n_exchange", -20.6), ("lane", -16.1), ("n_game", -10.)):
        a = Image.open(ART / f"{name}.png").convert("RGBA"); a = a.resize((a.width // 3, a.height // 3), Image.BOX); b = Image.new("RGBA", a.size, (190, 130, 70, 255)); b.alpha_composite(a); whole.paste(b.convert("RGB"), (round((x + 28.6) * 32), 224 - a.height))
    whole.save(ART / "yo_across.png"); SIZES["yo_across"] = 32


# ---- 이 가게에만 나오는 사람과 동작. draw.py 가 people.py 의 것과 합쳐 찍는다.
def stub(f, ends, face): h = ends[1][0]; f.limb(h + V(-.02, -.03, .02), h + V(-.02, -.05, .03), .014, .012, "cloth", push=.03)
def tape(f, ends, face):        # 목에 건 줄자
    for s in (-1, 1): f.limb(face(s * .075, -.06, .02), face(s * .085, -.42, .13), .012, .012, "tapeline", push=.06); f.limb(face(s * .085, -.42, .13), face(s * .09, -.98, .15), .012, .012, "tapeline", push=.08)

def chalk(t):
    """자를 대고 초크로 죽 긋고, 몸을 세워 한 번 가늠한다"""
    u = keys(t, (0, 0), (.12, 0), (.52, 1), (.60, 1), (.72, .2), (.92, 0)); b = keys(t, (0, 1), (.56, 1), (.70, 0), (.84, 0), (.96, 1)); return dict(hip=(.03 * u, .90, -.02 * b), lean=.08 + .42 * b, nod=.26 + .10 * b, side=.05 * u, look=keys(t, (0, 0), (.66, 0), (.74, .5), (.80, -.4), (.90, 0)), hands=((-.24, .93 + .02 * (1 - b), .42 * b + .16 * (1 - b)), (-.14 + .38 * u, .93 + .12 * (1 - b), .44 * b + .24 * (1 - b))), hold=[stub, tape], blink=.72 < t < .76, pole=(.9, -.3, -.4))
def sew(t):
    """발판을 구르며 두 손으로 천을 밀어 넣는다. 가끔 멈춰 땀을 들여다본다"""
    g = t < .78; q = S_(t, 8) * g; m = 0 if g else 1; k = keys(t, (0, 0), (.76, 0), (.86, 1), (.94, 1)); return dict(sit=1, hip=(0, .50, -.04), lean=.20 + .10 * k, nod=.44 + .10 * k, feet=((-.07, .13 + .018 * q, .34), (.07, .13 - .018 * q, .30)), toe=(-.03 * q, .03 * q), hands=((-.12, .83 + .02 * m, .33 + .02 * S_(t, 3) * g), (.10 - .02 * k, .83 + .05 * k, .30 + .03 * S_(t, 3) * g)), blink=.5 < t < .53, pole=(.9, -.3, -.4))
def fit(t):
    """거울 앞에서 앞섶을 여미고, 소매를 들어 보고, 옆태를 본다"""
    a = keys(t, (0, 0), (.08, 1), (.22, 1), (.32, 0)); b = keys(t, (0, 0), (.36, 0), (.46, 1), (.58, 1), (.68, 0)); c = keys(t, (0, 0), (.70, 0), (.80, 1), (.90, 1)); return dict(hip=(.01 * S_(t), .918, 0), lean=.01, twist=.42 * c, look=.20 * c, nod=.05 + .30 * b, hands=((-.225 + .14 * a, .80 + .34 * a + .26 * b, .05 + .17 * a + .20 * b), (.235 - .15 * a - .20 * b, .80 + .34 * a + .22 * b, .04 + .18 * a + .22 * b)), feet=((-.10, .075, .02), (.11, .075, -.01)), blink=.62 < t < .66, pole=(.9, -.6, -.4))
def still(t): return dict(hip=(.008, .918 + .003 * S_(t), 0), lean=.02, nod=.02, hands=((-.225, .80, .05), (.235, .80, .04)), feet=((-.09, .075, .01), (.11, .075, -.01)), blink=.93 < t)
def dummy(yaw, kind):
    """진열창의 몸통. 하나는 다 지은 저고리, 하나는 시침질한 채다."""
    f = Figure(yaw); hip = V(0, .92, 0); chest = hip + V(0, .46, 0)
    for a in range(3): q = a * math.tau / 3 + .5; f.limb(V(0, .10, 0), V(math.cos(q) * .17, .02, math.sin(q) * .17), .014, .012, "stand")
    f.limb(V(0, .10, 0), V(0, .84, 0), .016, .016, "stand")
    prof = [(0, .150, .110), (.12, .158, .118), (.38, .142, .108), (.70, .176, .124), (.86, .172, .108), (.95, .11, .08), (1, .055, .055)]
    f.stack(hip + V(0, -.10, 0), chest + V(0, .08, 0), prof, "form", .1, 1); f.stack(chest + V(0, .06, 0), chest + V(0, .13, 0), [(0, .056, .056), (1, .050, .050)], "form"); f.limb(chest + V(0, .135, 0), chest + V(0, .165, 0), .030, .012, "stand")
    f.stack(hip + V(0, -.02, 0), chest + V(0, .075, 0), [(a, b * 1.03, c * 1.03) for a, b, c in prof], "shirt", .2, 2)
    f.limb(chest + V(0, .05, .085), chest + V(0, -.16, .135), .016, .026, "tie", push=.012)
    f.stack(hip + V(0, -.16, 0), chest + V(0, .07, 0), [(0, .186, .142), (.3, .172, .134), (.48, .160, .126), (.74, .196, .140), (.89, .194, .122), (.96, .13, .09), (1, .07, .07)], "coat", .26, 3, 0, clip=lambda x, y, z: ~((z > 0) & (np.abs(x) < np.interp(y, [0, .22, .30, .66], [.012, .006, .010, .078]))))
    for s in (-1, 1): f.limb(chest + V(s * .168, .0, 0), chest + V(s * .205, -.24, .015), .058, .050, "coat", .3, 5 + s); f.limb(chest + V(s * .205, -.24, .015), chest + V(s * .200, -.46, .06), .050, .040, "coat", .3, 8 + s); f.limb(chest + V(s * .05, .06, .085), chest + V(s * .040, -.10, .142), .012, .026, "lapel", push=.012)
    if kind:
        for x in (-.10, .10):
            for j in range(16): f.dot(hip + V(x, -.12 + j * .036, .14), ["6"], "thread", .06)
    for j in range(2): f.dot(hip + V(.022, .10 + j * .10, .14), ["22", "22"], "stand", .06)
    return f.finish({"stand": "4a3426", "form": "c8b48e", "shirt": "e4e2da", "tie": ("6e2c30", "39506e")[kind], "coat": ("3a4560", "8d8672")[kind], "lapel": ("323c54", "7f7866")[kind], "thread": "f4f0e4"})



def torso_done(yaw): return dummy(yaw, 0)
def torso_baste(yaw): return dummy(yaw, 1)


CAST = {
    "cutter": dict(colors=C("c08f6e", "6e6a68", "c9c6bc", "3c3a40", "2a2224", over="4a4650", trim="4a4650", tapeline="e0c070"), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", old=1, glasses="4a4038", tall=.96, seed=12),
    "sewer": dict(colors=C("dfae8c", "6a625e", "567a8c", "4a4650", "3a2e2c", over="6b7a78", trim="6b7a78"), top="knit", low="pants", over="apron", hair="bun", fem=True, tall=.92, glasses="6a4a3a", seed=13),
    "guest": dict(colors=C("dba582", "2a2220", "e4e6e8", "3c4048", "221c22", over="6a6458"), top="shirt", low="pants", over="jacket", hair="side", seed=14),
    "me": dict(colors=C("dba582", "221c1e", "5a5650", "3a3a40", "2a2224", over="37424c"), top="knit", low="pants", over="coat", hair="mess", seed=15),
}
# 이름: 사람(없으면 물건), 동작, 장수, 빠르기, 방향 수
CLIPS = {
    "cutter_chalk": ("cutter", chalk, 24, 7, 16), "sewer_sew": ("sewer", sew, 32, 12, 16), "guest_fit": ("guest", fit, 28, 6, 16),
    "me_walk": ("me", walk, 14, 14, 16), "me_stand": ("me", still, 12, 5, 16), "torso_done": (None, torso_done, 1, 1, 16), "torso_baste": (None, torso_baste, 1, 1, 16),
}


def draw(): front(); board(); outside(); room(); shelf(); things(); small(); across()
