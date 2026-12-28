"""시계방 時雨時計店 의 그림. 씻은돌로 앞을 꾸민 폭 좁고 천장 높은 집이고, 문 위에 비치는 큰 시계가 박혀 있다.
꾸밈은 시계방의 정석(벽을 메운 추시계, 유리 진열대의 손목시계, 안쪽 고치는 책상, 키 큰 괘종시계)이고
색은 해묵은 남빛 회벽과 호두나무와 놋쇠다. 벽지·부조 판벽·석고 천장처럼 유럽 가게로 읽히는 것은 덜었다(12-28 사용자). 바늘과 추는 그림에 없고 tick.gdshader 가 점으로 얹는다(자리는 Clock.gd 의 WORKS)."""
import math

import numpy as np
from PIL import Image, ImageDraw
from brush import CLEAR, STEP, Canvas, HUSH
from people import C, S_, V, keys
from ramen import T, plank
from uta import rub

for names, how in (("front", (.45, 1.25, .9)), ("inner", (.5, 1.0, .9)), ("stone", (.45, 1.15, .85)), ("paper", (.5, 1.0, .9)), ("dado", (.4, 1.0, .9)), ("wood", (.4, 1.0, .95)), ("floor", (.55, .95, .8)), ("ceil", (.5, .95, .9)), ("drawers", (.25, 1., .95)), ("name", (0, 1.15, 1.))):
    HUSH["ck_" + names] = how

W, TOP = 128, 224
def up(h): return TOP - h * 32


def shape(c, pts):
    """다각형 안쪽만 참인 판"""
    im = Image.new("1", (c.a.shape[1], c.a.shape[0])); ImageDraw.Draw(im).polygon([(x * c.s, y * c.s) for x, y in pts], fill=1); return np.array(im)
def keep(c, pts): c.a[~shape(c, pts)] = CLEAR
def cut(c, pts): m = shape(c, pts); c.a[m] = CLEAR; c.g[m] = 0
def disc(cx, cy, r, n=14, a0=None): a0 = math.pi / n if a0 is None else a0; return [(cx + r * math.sin(a0 + i * math.tau / n), cy - r * math.cos(a0 + i * math.tau / n)) for i in range(n)]
def arch(x, y, w, h, n=10): return [(x, y + h), (x, y + w / 2)] + [(x + w / 2 - math.cos(i * math.pi / n) * w / 2, y + w / 2 - math.sin(i * math.pi / n) * w / 2) for i in range(1, n)] + [(x + w, y + w / 2), (x + w, y + h)]


def ashlar(c, x, y, w, h, k="s", lo=3, tall=11, long=26):
    """잔돌을 섞어 바르고 씻어 낸 벽. 돌을 쌓은 것처럼 줄을 그었다"""
    j = 0; row = 0
    while j < h - .01:
        hh = min(tall, h - j); i = -(row % 2) * long / 2
        while i < w:
            a, b = max(0, i), min(w, i + long)
            if b > a:
                c.rect(x + a, y + j, b - a, hh, f"{k}{lo + c.d.choice([0, 0, 0, 1, -1]) * (c.d.random() < .6)}"); c.rect(x + a, y + j, b - a, T, f"{k}{lo + 2}"); c.rect(x + a, y + j, T, hh, f"{k}{lo + 1}"); c.rect(x + a, y + j + hh - T, b - a, T, "k3"); c.rect(x + b - T, y + j, T, hh, "k3")
            i += long
        j += tall; row += 1
    c.specks(x, y, w, h, int(w * h / 14), -1, 2); c.specks(x, y, w, h, int(w * h / 22), 1, 2)


def outside():
    c = Canvas(W, TOP, "s3", 1401); ashlar(c, 0, 0, W, TOP)
    for x in (0, 118): c.rect(x, 0, 10, TOP, "s4"); ashlar(c, x, 0, 10, TOP, "s", 4, 14, 10); c.rect(x, 0, T * 2, TOP, "s5"); c.rect(x + 10 - T, 0, T, TOP, "k2")
    for y, h in ((up(5.45), 5), (up(6.92), 7), (up(4.40) - 2, 0)):
        if h: c.rect(0, y, W, h, "s4"); c.edge(0, y, W, h, "s6", "s2", T * 2); c.rect(0, y + h * .5, W, T, "s3"); c.fade(0, y + h, W, 6, -2, 1, 0); [c.rect(x, y + h, 2, 1.6, "s4") for x in range(1, W, 5)]
    for x in (19, 52, 85):                                                                # 위층: 좁고 긴 창 셋. 불은 꺼져 있다
        cut_ = arch(x, up(6.55), 24, 30); m = shape(c, arch(x - 2.4, up(6.55) - 2.4, 28.8, 34)); c.a[m] = STEP["s4"]; m = shape(c, cut_); c.a[m] = STEP["b0"]
        c.rect(x + 1.4, up(6.55) + 12, 9.6, 17, "b1"); c.rect(x + 12.8, up(6.55) + 12, 9.6, 17, "b1"); c.rect(x + 11.4, up(6.55), 1.2, 30, "w3"); c.rect(x, up(6.55) + 11, 24, 1.2, "w3"); c.rect(x + 2, up(6.55) + 13, 3, 14, "s2"); c.rect(x - 3, up(6.55) + 30, 30, 2.4, "s5"); c.rect(x - 3, up(6.55) + 32.4, 30, T, "k2"); c.fade(x - 2, up(6.55) + 33, 28, 9, -1, .8, 0); c.drips(x - 3, up(6.55) + 33, 30, 5, 12)
    c.ring(64, up(3.52), 31, "s5", "s4"); c.ring(64, up(3.52), 31, "s6", None, None, .8); c.ring(64, up(3.52), 28.6, "k3", None, None, .7); c.ring(64, up(3.52), 27.4, "s3", None, None, 2.2); [c.rect(64 + math.sin(a) * 29.4 - .7, up(3.52) - math.cos(a) * 29.4 - .7, 1.6, 1.6, "s6") for a in np.arange(0, math.tau, math.tau / 24)]
    cut(c, disc(64, up(3.52), 24.6, 40))
    c.fade(10, up(3.52) + 26, 108, 10, -1, .7, 0)
    for x in (13, 85):                                                                    # 둥근 머리 진열창 두 칸
        m = shape(c, arch(x - 2.6, up(2.52) - 2.6, 35.2, 60)); c.a[m] = STEP["s4"]; m = shape(c, arch(x - .9, up(2.52) - .9, 31.8, 58)); c.a[m] = STEP["w2"]; cut(c, arch(x, up(2.52), 30, 56.4)); c.rect(x + 12.6, up(2.52) - 3.6, 4.8, 5.4, "s5"); c.edge(x + 12.6, up(2.52) - 3.6, 4.8, 5.4, "s6", "s2", T)
        c.rect(x - 3.4, up(.76), 36.8, 3, "s5"); c.edge(x - 3.4, up(.76), 36.8, 3, "s6", "k3", T); c.fade(x - 3, up(.76) + 3, 36, 8, -1, .9, 0)
        c.rect(x + 1, up(.56), 28, 14, "s2"); c.edge(x + 1, up(.56), 28, 14, "k3", "s4", T)
    c.rect(46.6, up(2.52) - 2, 34.8, TOP, "w2"); plank(c, 46.6, up(2.52) - 2, 34.8, TOP, "w", 2, 6); c.rect(46.6, up(2.52) - 2, 34.8, T, "w4"); c.rect(49, up(2.44), 30, TOP, None)
    c.rect(0, TOP - 5, W, 5, "s2"); c.fade(0, up(.5), W, 16, -1, 0, .9); c.rect(49, up(2.44), 30, TOP, None); c.save("ck_front")
    c = Canvas(64, 64, "s3", 1402); ashlar(c, 0, 0, 64, 64); c.save("ck_stone")
    c = Canvas(84, 13, None, 1403)                                                        # 돌벽에 박은 놋쇠 글자
    for i, w in enumerate("時雨時計店"): c.text(w, 10 + i * 16, 6.5, 11.5, "o3", None, "min", under="k1", bold=0)
    c.save("ck_name")
    # 문 위의 큰 시계: 쇠테와 로마 숫자만 남기고 비웠다. 볕이 지나면 이 모양 그대로 바닥에 떨어진다
    c = Canvas(51, 51, None, 1404); c.ring(25, 25, 24.6, "k2", None, None, 2.2); c.ring(25, 25, 24.6, "o1", None, None, T); c.ring(25, 25, 16.4, "k2", None, None, .9)
    for i in range(60): a = i * math.tau / 60; r0 = 21.4 if i % 5 else 20.8; c.line(25 + math.sin(a) * r0, 25 - math.cos(a) * r0, 25 + math.sin(a) * 23, 25 - math.cos(a) * 23, "k2", None, T if i % 5 else 1.)
    big = np.array(c.a)
    for i, w in enumerate(("XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        q = Canvas(12, 12, None, 1); q.text(w, 6, 6, 4.4, "k2", None, "min", bold=1); a = i * math.tau / 12
        im = Image.fromarray((q.a != CLEAR).astype(np.uint8) * 255).rotate(-math.degrees(a), Image.NEAREST); m = np.array(im) > 0; X, Y = round((25 + math.sin(a) * 18.9 - 6) * 3), round((25 - math.cos(a) * 18.9 - 6) * 3); big[Y:Y + 36, X:X + 36][m] = STEP["k2"]
    c.a = big; [c.line(25 + math.sin(a) * 5, 25 - math.cos(a) * 5, 25 + math.sin(a) * 16, 25 - math.cos(a) * 16, "k2", None, T) for a in np.arange(math.pi / 4, math.tau, math.pi / 2)]; c.ring(25, 25, 5.4, "k2", None, None, .8); c.save("ck_dial", .3)
    for name, w, h, wide in (("hour", 3.4, 15, 1.5), ("minute", 2.6, 23, 1.), ("second", 1.6, 24, .4)):
        c = Canvas(w, h, None, 1405); c.rect(w / 2 - wide / 2, 0, wide, h, "k1" if name != "second" else "r2"); (c.ring(w / 2 - .2, h * .42, w / 2 - .3, "k1", None, None, .7) if name != "second" else c.rect(0, h - 5, w, 3, "r2")); keep(c, [(w / 2, 0), (w, 3), (w, h), (0, h), (0, 3)]); c.save("ck_" + name, .2)
    # 길로 내민 양면 시계
    c = Canvas(24, 24, None, 1406); c.ring(11.8, 11.8, 11.4, "k2", "s6", 90, 1.8); face(c, 11.8, 11.8, 9.4, "s6", 5, 90); c.save("ck_hang")


def number(c, text, x, y, color, big=1):
    """세 점 폭의 숫자. x, y 는 한가운데"""
    w = len(text) * 4 - 1; X, Y = round(x * 3 - w * big / 2), round(y * 3 - 2.5 * big)
    for i, q in enumerate(text):
        g = GLYPH[q]
        for j in range(5):
            for k in range(3):
                if g[j] >> (2 - k) & 1: c.rect((X + (i * 4 + k) * big) * T, (Y + j * big) * T, T * big, T * big, color)


GLYPH = {"0": (7, 5, 5, 5, 7), "1": (2, 6, 2, 2, 7), "2": (7, 1, 7, 4, 7), "3": (7, 1, 3, 1, 7), "4": (5, 5, 7, 1, 1), "5": (7, 4, 7, 1, 7), "6": (7, 4, 7, 5, 7), "7": (7, 1, 2, 2, 2), "8": (7, 5, 7, 5, 7), "9": (7, 5, 7, 1, 7)}


def plate(c, x, y, r, ground, ink, style, rim=None):
    """시계마다 다른 글자판: num 숫자 열둘, four 숫자 넷과 눈금, dot 점, bar 굵은 막대, kan 한자"""
    c.ring(x, y, r, rim or ground, ground, 60 if ground[0] == "s" else None, .9 if rim else T)
    for i in range(12):
        a = i * math.tau / 12; s, q = math.sin(a), math.cos(a); big = i % 3 == 0
        if style == "num" or style == "four" and big: number(c, str(i or 12), x + s * (r - 2.1), y - q * (r - 2.1), ink)
        elif style == "kan" and big: c.text("子卯午酉"[i // 3], x + s * (r - 1.9), y - q * (r - 1.9), 2.6, ink, None, "min")
        elif style == "dot": (w := T * 2 if big else T, c.rect(x + s * (r - 1.3) - w / 2, y - q * (r - 1.3) - w / 2, w, w, ink))
        else: c.line(x + s * (r - (2.6 if big else 1.9)), y - q * (r - (2.6 if big else 1.9)), x + s * (r - .9), y - q * (r - .9), ink, None, T * 2 if big and style == "bar" else T)
    if r > 6: [c.rect(x + math.sin(i * math.tau / 60) * (r - .6) - T / 2, y - math.cos(i * math.tau / 60) * (r - .6) - T / 2, T, T, ink) for i in range(60)]


def face(c, x, y, r, ground="s6", marks=1, glow=None):
    """바늘 없는 글자판"""
    c.ring(x, y, r, "o3", ground, glow, .9); c.ring(x, y, r - .9, "w3", None, None, T)
    for i in range(0, 12, 1 if r > 3.2 else 3):
        a = i * math.tau / 12; big = i % 3 == 0; r1 = r - 1.3; r0 = r1 - (r * .24 if big else r * .14)
        c.line(x + math.sin(a) * r0, y - math.cos(a) * r0, x + math.sin(a) * r1, y - math.cos(a) * r1, "k1", None, T * 2 if big and r > 3.2 else T)
    if r > 4: [c.rect(x + math.sin(i * math.tau / 60) * (r - 1.2), y - math.cos(i * math.tau / 60) * (r - 1.2), T, T, "k2") for i in range(60)]
    m = c.box(x - r, y - r, r * 2, r * 2); c.fade(x - r * .7, y + r * .2, r * 1.4, r * .6, -1, 0, .35)


def pit(c, x, y, w, h):
    """추가 흔들리는 유리창 안쪽"""
    c.rect(x - .8, y - .8, w + 1.6, h + 1.6, "o2"); c.edge(x - .8, y - .8, w + 1.6, h + 1.6, "o4", "o0", T); c.rect(x, y, w, h, "w1"); plank(c, x, y, w, h, "w", 1, 3); c.fade(x, y, w, h * .5, -2, 1, 0); c.rect(x, y, w, T, "k0")


def clocks():
    def case(name, w, h, pts, seed, lo=2, k="w"):
        c = Canvas(w, h, f"{k}{lo}", seed); plank(c, 0, 0, w, h, k, lo, 4); c.fade(0, h * .6, w, h * .4, -1, 0, .6); q = c.a.copy(); keep(c, pts); m = c.a != CLEAR
        rim = m & ~(np.roll(m, 2, 0) & np.roll(m, 2, 1)); c.a[rim] = STEP[f"{k}{lo + 2}"]; rim = m & ~(np.roll(m, -2, 0) & np.roll(m, -2, 1)); c.a[rim] = STEP["k1"]; return c, name
    c, n = case("ck_a", 15, 24, OUT["a"], 1410, 3); face(c, 7.5, 7.5, 5.4); pit(c, 4.4, 15.6, 6.2, 5.6); c.text("8", 7.5, 11, 1.4, "r2"); c.save(n)      # 팔각 머리 교실 시계
    c, n = case("ck_b", 12, 27, OUT["b"], 1411, 2); face(c, 6, 9, 4.4, "s6"); pit(c, 2.6, 15.6, 6.8, 9); c.rect(2, 2.4, 8, 1, "w4"); c.turned(6, .2, [(0, .3), (.8, .9), (2, .5)], "o", 3); [c.rect(x, 3.6, .8, 21, "w4") for x in (.8, 10.4)]; c.save(n)      # 긴 기둥 시계
    c, n = case("ck_c", 13, 21, OUT["c"], 1412, 2, "w"); face(c, 6.5, 6.5, 4.8, "s5"); pit(c, 4, 13.8, 5, 4.6); c.ring(6.5, 16.2, 4.1, "w4", None, None, T); c.save(n)      # 동그라미 둘을 이은 시계
    c, n = case("ck_d", 11, 11, OUT["d"], 1413, 3); c.ring(5.4, 5.4, 5.2, "w4", None, None, .6); face(c, 5.4, 5.4, 4.4, "s6"); c.save(n)      # 둥근 벽시계
    c, n = case("ck_e", 13, 17, OUT["e"], 1414, 2)                                                                                          # 뻐꾸기 시계
    c.line(0, 6.4, 6.5, .6, "w4", None, 1.); c.line(13, 6.4, 6.5, .6, "w4", None, 1.); face(c, 6.5, 10.4, 3.3, "w5"); c.rect(5.1, 3.4, 2.8, 2.8, "w4"); c.rect(5.5, 3.8, 2, 2.4, "k1"); [c.ring(x, y, 1, "t2", "t3") for x, y in ((1.8, 8), (11.2, 8), (2.4, 14.4), (10.6, 14.4))]; c.save(n)
    c, n = case("ck_g", 17, 68, OUT["g"], 1415, 2)                                                                                          # 키 큰 괘종시계
    face(c, 8.5, 11, 6, "s6"); c.rect(1, 5, 15, T, "w4"); c.rect(0, 19, 17, 1.6, "w4"); c.rect(0, 20.6, 17, T * 2, "k0"); pit(c, 4, 23, 9, 28); c.rect(0, 53.4, 17, 1.6, "w4"); c.rect(0, 55, 17, T * 2, "k0"); c.edge(2.4, 57.4, 12.2, 7, "k1", "w4", T * 2); c.rect(0, 65.6, 17, 2.4, "w3"); c.rect(0, 65.6, 17, T, "w5"); [c.rect(x, 19, .8, 34, "w4") for x in (.6, 15.6)]; c.turned(8.5, 0, [(0, .3), (.9, 1.1), (2, .5)], "o", 3.4); c.save(n)
    c, n = case("ck_m", 18, 9, OUT["m"], 1416, 3); face(c, 9, 4.7, 3.7, "s6"); c.rect(0, 7.8, 18, 1.2, "w2"); c.rect(0, 7.8, 18, T, "w5"); c.save(n)      # 낮은 탁상시계
    c, n = case("ck_t", 7, 9, OUT["t"], 1417, 3, "o"); face(c, 3.5, 5, 2.5, "s6"); c.rect(1.6, .2, 3.8, T * 2, "o4"); c.rect(1.4, .2, T, 1.6, "o3"); c.rect(5.2, .2, T, 1.6, "o3"); c.rect(.4, 8.2, 6.2, .8, "o1"); c.save(n)      # 놋쇠 여행 시계
    c = Canvas(7, 8, None, 1418); c.ring(1.9, 1.7, 1.5, "o3", "o4"); c.ring(4.9, 1.7, 1.5, "o3", "o4"); c.rect(3.1, .3, .7, 1.6, "o2"); c.line(1.6, 6.4, .9, 7.8, "o2", None, .7); c.line(5.2, 6.4, 5.9, 7.8, "o2", None, .7); face(c, 3.4, 4.5, 3, "s6"); c.ring(3.4, 4.5, 3, "t2", None, None, .7); c.save("ck_bell")
    # 여기부터는 갈래를 넓힌 것들
    c, n = case("ck_r", 13, 23, OUT["r"], 1460, 1); plate(c, 6.5, 6.2, 4.7, "s6", "k1", "four", "o3"); pit(c, 4.2, 14.6, 4.6, 5)            # 동그라미를 이은 다루마 시계
    c.ring(6.5, 17, 3.9, "w4", None, None, T); [c.ring(x, 12.4, 1.5, "w4", "w2", None, T) or c.ring(x, 12.4, .6, "o3", "o2") for x in (2.2, 10.8)]; c.save(n)
    c, n = case("ck_k", 10, 34, OUT["k"], 1461, 4); plate(c, 5, 5.2, 4.2, "s6", "k1", "bar", "w2"); pit(c, 1.6, 11.4, 6.8, 19.6); c.text("30日巻", 5, 32.6, 1.7, "k1", None, "min"); c.save(n)      # 밝은 나무의 길쭉한 기둥시계
    c, n = case("ck_s", 24, 24, OUT["s"], 1462, 3, "o"); [c.line(12, 12, 12 + math.sin(a) * 11.6, 12 - math.cos(a) * 11.6, "o5", None, T) for a in np.arange(0, math.tau, math.tau / 16)]; plate(c, 12, 12, 5.2, "w1", "o5", "bar", "o4"); c.save(n)      # 햇살 모양 놋쇠 시계
    c, n = case("ck_q", 12, 12, OUT["q"], 1463, 4, "t"); c.rect(0, 0, 12, 12, "t4"); keep(c, OUT["q"]); plate(c, 6, 6, 5, "s6", "k1", "four", "s4"); c.save(n)      # 박하색 부엌 시계
    c, n = case("ck_p", 17, 17, OUT["p"], 1464, 1, "k"); plate(c, 8.5, 8.5, 7.4, "s6", "k0", "num"); c.ring(8.5, 8.5, 8.3, "k1", None, None, 1.); c.ring(8.5, 8.5, 8.4, "k3", None, None, T); c.text("時雨", 8.5, 5.6, 1.8, "r2", None, "min"); c.save(n)      # 역이나 학교에 걸던 둥근 시계
    c, n = case("ck_o", 14, 14, OUT["o"], 1465, 3, "o"); c.ring(7, 7, 6.6, "o5", None, None, T * 2); [c.ring(7 + math.sin(a) * 5.7, 7 - math.cos(a) * 5.7, .5, "o1", "o4") for a in np.arange(math.pi / 8, math.tau, math.pi / 4)]; plate(c, 7, 7, 4.8, "b0", "s6", "four", "o1"); c.save(n)      # 배에서 떼어 온 놋쇠 시계
    c, n = case("ck_v", 11, 11, OUT["v"], 1466, 3, "r"); c.rect(0, 0, 11, 11, "o2"); c.rect(0, 0, 11, 1, "o4"); c.rect(0, 10, 11, 1, "o1"); keep(c, OUT["v"]); plate(c, 5.5, 5.5, 4.2, "s6", "r2", "dot", "o4"); c.save(n)      # 주황 플라스틱
    c, n = case("ck_w", 12, 44, OUT["w"], 1467, 2, "r"); [(c.rect(2.7, y, T, 1, "s5"), c.rect(9, y, T, 1, "s5")) for y in np.arange(1, 43, 2)]; [c.ring(6, y, .5, "k0", "k0") for y in range(32, 42, 2)]; c.rect(2, 0, 8, 2.4, "o3"); c.edge(2, 0, 8, 2.4, "o5", "o1", T)      # 손목시계 모양의 선전용 벽시계
    c.ring(6, 20, 5.8, "o2", "o3", None, 1.); c.ring(6, 20, 5.7, "o5", None, None, T); plate(c, 6, 20, 4.7, "s6", "k1", "four", "o1"); c.rect(11.2, 19.2, .8, 1.6, "o4"); c.save(n)
    c, n = case("ck_n", 18, 9, OUT["n"], 1468, 3); plate(c, 9, 4.6, 3.6, "s6", "k1", "bar", "o3"); [c.rect(x, 1.4, T, 6.2, "w5") for x in (3, 14.8)]; c.rect(0, 0, 18, .8, "w5"); c.rect(0, 7.9, 18, 1.1, "w1"); c.rect(0, 7.9, 18, T, "w5"); c.save(n)      # 네모난 탁상시계
    c, n = case("ck_y", 20, 56, OUT["y"], 1469, 2); d = c.d                                # 야구라시계: 사다리꼴 받침 위의 놋쇠 상자, 꼭대기의 종
    c.rect(4, 6, 12, 18, "o2"); c.edge(4, 6, 12, 18, "o4", "o0", T * 2); [c.line(5 + d.uniform(0, 9), 7.4 + d.uniform(0, 14), 5 + d.uniform(0, 9), 7.4 + d.uniform(0, 14), "o3", None, T) for _ in range(12)]; plate(c, 10, 14, 5.4, "o3", "k0", "kan", "o1"); [c.rect(x, 21, 3, 1.8, "s6") or c.text(q, x + 1.5, 21.9, 1.7, "k1", None, "min") for x, q in ((6.4, "六"), (10.6, "酉"))]
    c.turned(10, .4, [(0, .6), (.8, .8), (1.2, 2.4), (3, 4), (5, 4.4)], "o", 3.4); c.rect(3, 24, 14, 1.4, "w4"); c.rect(3, 25.4, 14, T, "k0"); c.line(3.6, 26, .8, 55, "w4", None, T); c.line(16.4, 26, 19.2, 55, "w4", None, T); c.edge(5.4, 30, 9.2, 20, "k1", "w4", T); c.ring(10, 38, 2.6, "o3", "o1"); c.text("時雨", 10, 38, 2.2, "o5", None, "min"); c.rect(0, 53.6, 20, 2.4, "w3"); c.rect(0, 53.6, 20, T, "w5"); c.save(n)
    c, n = case("ck_f", 15, 8, OUT["f"], 1470, 2, "o"); c.rect(0, 0, 15, 8, "o2"); c.rect(0, 0, 15, .8, "o4"); c.rect(1.2, 1.4, 12.6, 5, "k0"); c.rect(0, 7.2, 15, .8, "k1"); c.save(n)      # 숫자판이 한 장씩 넘어가는 시계
    for i in range(10): c = Canvas(2.7, 4.4, "k1", 1471); c.rect(0, 0, 2.7, 2.2, "k2"); number(c, str(i), 1.35, 2.2, "s6", 2); c.rect(0, 2.2, 2.7, T, "k0"); c.save(f"ck_n{i}", .3)
    for n, k in (("mint", "t3"), ("orange", "o1")): c = Canvas(16, 16, k, 1480); c.specks(0, 0, 16, 16, 10, 1); c.save("ck_" + n, .3)
    c = Canvas(48, 48, "w2", 1420); plank(c, 0, 0, 48, 48, "w", 2, 5); c.save("ck_case"); c = Canvas(16, 16, "k2", 1422); c.specks(0, 0, 16, 16, 20, 1); c.save("ck_iron"); c = Canvas(16, 16, "o2", 1421); [c.shift(0, y * T, 16, T, c.d.choice([0, 0, 1, -1])) for y in range(48)]; c.save("ck_brass")


OUT = {      # 겉모양(눈금). Clock.gd 의 WORKS 와 같은 순서로 두께를 세운다
    "r": [(4, 0), (9, 0), (12.6, 3.6), (12.6, 8.8), (11, 10.8), (13, 12.4), (11, 14.2), (10.6, 18.6), (8.4, 21), (4.6, 21), (2.4, 18.6), (2, 14.2), (0, 12.4), (2, 10.8), (0.4, 8.8), (0.4, 3.6)],
    "k": [(0, 0), (10, 0), (10, 34), (0, 34)],
    "s": [(12, 0.1), (13.1, 6.3), (15.6, 3.3), (15.2, 7.2), (20.4, 3.6), (16.8, 8.8), (20.7, 8.4), (17.7, 10.9), (23.9, 12), (17.7, 13.1), (20.7, 15.6), (16.8, 15.2), (20.4, 20.4), (15.2, 16.8), (15.6, 20.7), (13.1, 17.7), (12, 23.9), (10.9, 17.7), (8.4, 20.7), (8.8, 16.8), (3.6, 20.4), (7.2, 15.2), (3.3, 15.6), (6.3, 13.1), (0.1, 12), (6.3, 10.9), (3.3, 8.4), (7.2, 8.8), (3.6, 3.6), (8.8, 7.2), (8.4, 3.3), (10.9, 6.3)],
    "q": [(2.4, 0), (9.6, 0), (11.3, 0.7), (12, 2.4), (12, 9.6), (11.3, 11.3), (9.6, 12), (2.4, 12), (0.7, 11.3), (0, 9.6), (0, 2.4), (0.7, 0.7)],
    "p": [(9.8, 0.1), (12.4, 0.9), (14.5, 2.5), (16.1, 4.6), (16.9, 7.2), (16.9, 9.8), (16.1, 12.4), (14.5, 14.5), (12.4, 16.1), (9.8, 16.9), (7.2, 16.9), (4.6, 16.1), (2.5, 14.5), (0.9, 12.4), (0.1, 9.8), (0.1, 7.2), (0.9, 4.6), (2.5, 2.5), (4.6, 0.9), (7.2, 0.1)],
    "o": [(8.4, 0.1), (10.9, 1.2), (12.8, 3.1), (13.9, 5.6), (13.9, 8.4), (12.8, 10.9), (10.9, 12.8), (8.4, 13.9), (5.6, 13.9), (3.1, 12.8), (1.2, 10.9), (0.1, 8.4), (0.1, 5.6), (1.2, 3.1), (3.1, 1.2), (5.6, 0.1)],
    "v": [(3.6, 0), (7.4, 0), (9.9, 1.1), (11, 3.6), (11, 7.4), (9.9, 9.9), (7.4, 11), (3.6, 11), (1.1, 9.9), (0, 7.4), (0, 3.6), (1.1, 1.1)],
    "w": [(2, 0), (10, 0), (10, 14.6), (12, 18), (12, 22), (10, 25.4), (10, 42), (8, 44), (4, 44), (2, 42), (2, 25.4), (0, 22), (0, 18), (2, 14.6)],
    "n": [(0, 0), (18, 0), (18, 9), (0, 9)],
    "f": [(1, 0), (14, 0), (14.7, 0.3), (15, 1), (15, 7), (14.7, 7.7), (14, 8), (1, 8), (0.3, 7.7), (0, 7), (0, 1), (0.3, 0.3)],
    "y": [(9, 0.4), (11, 0.4), (14.4, 5), (16, 6), (16, 24), (17, 24), (17, 26), (20, 54), (20, 56), (0, 56), (0, 54), (3, 26), (3, 24), (4, 24), (4, 6), (5.6, 5)],
    "a": [(4.4, 0), (10.6, 0), (15, 4.4), (15, 10.6), (11.8, 14), (11.8, 22), (10, 24), (5, 24), (3.2, 22), (3.2, 14), (0, 10.6), (0, 4.4)],
    "b": [(6, 0), (12, 3), (12, 24.6), (10, 27), (2, 27), (0, 24.6), (0, 3)],
    "c": [(4, 0), (9, 0), (13, 4), (13, 9), (10.6, 12.4), (11, 17), (8.6, 20.6), (4.4, 20.6), (2, 17), (2.4, 12.4), (0, 9), (0, 4)],
    "d": [(3.2, 0), (7.8, 0), (11, 3.2), (11, 7.8), (7.8, 11), (3.2, 11), (0, 7.8), (0, 3.2)],
    "e": [(6.5, 0), (13, 5.8), (12, 7.6), (12, 15), (6.5, 17), (1, 15), (1, 7.6), (0, 5.8)],
    "g": [(5, 1.4), (8.5, 0), (12, 1.4), (17, 5), (17, 68), (0, 68), (0, 5)],
    "m": [(6, 1), (9, 0), (12, 1), (14, 5.4), (18, 7.6), (18, 9), (0, 9), (0, 7.6), (4, 5.4)],
    "t": [(1, 1.2), (6, 1.2), (6.6, 2), (6.6, 8.2), (7, 9), (0, 9), (.4, 8.2), (.4, 2)],
}


def shell():
    c = Canvas(96, 96, "b2", 1430)                                                        # 해묵은 남빛 회벽. 짚과 모래가 비친다
    for _ in range(14): c.fade(c.d.uniform(-10, 80), c.d.uniform(0, 80), c.d.uniform(20, 44), c.d.uniform(16, 40), c.d.choice([1, -1, -1]), .5, .1)
    [c.px(c.d.uniform(0, 95), c.d.uniform(0, 95), c.d.choice(["b1", "b1", "b3", "b1"])) for _ in range(1500)]; [c.shift(c.d.uniform(0, 92), c.d.uniform(0, 95), c.d.uniform(1, 3.4), T, 1) for _ in range(90)]
    c.drips(0, 0, 96, 16, 60); c.save("ck_paper"); paper = c
    c = Canvas(96, 32, "w2", 1431); plank(c, 0, 0, 96, 32, "w", 2, 6)                      # 허리 아래의 세로 널
    for x in range(0, 96, 6): c.rect(x, 0, T * 2, 32, "k0"); c.rect(x + T * 2, 0, T, 32, "w4")
    c.rect(0, 0, 96, 2, "w4"); c.rect(0, 0, 96, T, "w5"); c.rect(0, 2, 96, T, "k0"); c.rect(0, 29.4, 96, 2.6, "w1"); c.rect(0, 29.4, 96, T, "w4"); c.fade(0, 18, 96, 14, -1, 0, .7); [c.shift(c.d.uniform(0, 92), c.d.uniform(20, 31), c.d.uniform(2, 7), T, 1) for _ in range(40)]; c.save("ck_dado")
    c = Canvas(W, 148, "b1", 1438)                                             # 앞벽의 안쪽. 큰 시계와 창과 문 자리를 비웠다
    for x in range(0, W, 96):
        for y in range(0, 148, 96): c.stamp(paper, x, y)
    y0 = 148 - 112.6; c.ring(64, y0, 27.6, "w3", None, None, 3.4); c.ring(64, y0, 27.6, "w5", None, None, T * 2); c.ring(64, y0, 25, "k0", None, None, T); cut(c, disc(64, y0, 24.6, 40))
    for x in (13, 85): m = shape(c, arch(x - 2.4, 148 - 82.6, 34.8, 59)); c.a[m] = STEP["w3"]; cut(c, arch(x, 148 - 80.6, 30, 56.4)); c.rect(x - 3, 148 - 24.4, 36, 24.4, "w2"); plank(c, x - 3, 148 - 24.4, 36, 24.4, "w", 2, 9); c.edge(x - 3, 148 - 24.4, 36, 24.4, "w4", "k0", T)
    c.rect(46, 148 - 81, 36, 81, "w3"); plank(c, 46, 148 - 81, 36, 81, "w", 3, 3); c.rect(49, 148 - 78, 30, 78, None); c.fade(0, 0, W, 20, -1, .8, 0); c.save("ck_inner")
    c = Canvas(96, 96, "s3", 1432)                                                        # 바랜 두 빛깔 돌바닥
    for j in range(8):
        for i in range(8):
            d = (i + j) % 2; c.rect(i * 12, j * 12, 12, 12, "s4" if d else "b2"); c.specks(i * 12, j * 12, 12, 12, 8, c.d.choice([1, -1])); c.edge(i * 12, j * 12, 12, 12, "s5" if d else "b3", "k2", T)
            if c.d.random() < .2: c.line(i * 12 + c.d.uniform(1, 5), j * 12 + 1, i * 12 + c.d.uniform(6, 11), j * 12 + 11, "k3", None, T)
    c.save("ck_floor")
    c = Canvas(64, 64, "w4", 1433); plank(c, 0, 0, 64, 64, "w", 4, 16)                     # 가는 대를 지른 널 천장
    for y in range(0, 64, 16): c.rect(0, y, 64, 1.6, "w3"); c.rect(0, y, 64, T, "w6"); c.rect(0, y + 1.6, 64, T, "k0"); c.fade(0, y + 1.6, 64, 4, -1, .8, 0)
    c.save("ck_ceil")
    c = Canvas(96, 48, "w3", 1434); plank(c, 0, 0, 96, 48, "w", 3, 12, False); c.save("ck_wood")
    c = Canvas(30, 78, "w2", 1435); plank(c, 0, 0, 30, 78, "w", 2, 6)                      # 유리문
    c.edge(0, 0, 30, 78, "w4", "k0", T * 2); c.rect(4.4, 5, 21.2, 44, None); c.edge(4.4 - 1, 4, 23.2, 46, "k0", "w4", 1); c.rect(4.4, 5, 21.2, 44, None); c.edge(4.4, 54, 21.2, 18, "k0", "w4", T * 2); c.edge(6.4, 56, 17.2, 14, "w4", "k0", T); c.rect(26.4, 42, 1.8, 9, "o3"); c.edge(26.4, 42, 1.8, 9, "o5", "o1", T); c.rect(4.4, 73.6, 21.2, 2.6, "o2"); c.edge(4.4, 73.6, 21.2, 2.6, "o3", "o0", T); rub(c, 26, 47, 3, 7, 60, 1); c.save("ck_door")
    c = Canvas(112, 72, "w2", 1436); plank(c, 0, 0, 112, 72, "w", 1, 8)                    # 부속 서랍장
    for j in range(9):
        for i in range(14):
            x, y = 1 + i * 7.9, 1 + j * 7.8; c.rect(x, y, 7.2, 7.1, f"w{3 + (c.d.random() < .25) - (c.d.random() < .2)}"); c.edge(x, y, 7.2, 7.1, "w5", "k0", T); c.rect(x + 1.6, y + 1.4, 4, 2.2, "s5" if c.d.random() < .85 else "s4"); c.rect(x + 2.1, y + 2.2, c.d.uniform(1, 2.8), T, "k2"); c.ring(x + 3.4, y + 5.2, .7, "o2", "o4")
    c.save("ck_drawers")
    c = Canvas(52, 15, "b1", 1437)                                                        # 진열대 안: 짙은 우단 위의 손목시계와 회중시계
    c.specks(0, 0, 52, 15, 90, -1); c.specks(0, 0, 52, 15, 40, 1)
    for i in range(9):
        x = 3.4 + i * 5.6; k = c.d.choice(["w3", "k2", "r1", "w2"])
        if i % 3 == 2: c.ring(x, 8.6, 2.1, "o3", "s6"); c.rect(x - .4, 5.6, .9, .9, "o4"); [c.px(x + math.sin(a) * 3.2 - .5, 5 - abs(math.sin(a * 2)) * 2.4, "o3") for a in np.arange(-1.4, 1.4, .3)]
        else: c.rect(x - .8, 1.6, 1.7, 11.8, k); c.rect(x - .8, 1.6, T, 11.8, "w5"); c.ring(x, 7.4, 1.8, "o4" if i % 2 else "s5", "s6")
        c.line(x, 7.4 + (i % 3 == 2) * 1.2, x + 1, 6.6 + (i % 3 == 2) * 1.2, "k0", None, T); c.rect(x - 1.4, 13.6, 2.8, .9, "s6")
    c.save("ck_tray")


def goods():
    c = Canvas(30, 18, "t1", 1440); c.specks(0, 0, 30, 18, 60, 1); c.edge(0, 0, 30, 18, "t3", "k1", T)          # 고치는 자리: 깔개 위에 뜯어 놓은 속
    for x, y, r in ((9, 8, 3.2), (15, 11, 1.6), (18, 6, 2.2), (13.4, 4, 1.1)): c.ring(x, y, r, "o3", "o2", None, T * 2); c.ring(x, y, r * .3, "o5", "o1"); [c.px(x + math.sin(a) * (r + .3) - .3, y - math.cos(a) * (r + .3) - .3, "o4") for a in np.arange(0, 6.2, .55)]
    for i in range(6): c.line(22 + i * 1.2, 3, 22.6 + i * 1.2, 14, ("s5", "s4", "o3")[i % 3], None, T * 1.5); c.rect(22.4 + i * 1.2, 11, .9, 3.6, ("r2", "k1", "b3")[i % 3])
    [c.px(c.d.uniform(4, 20), c.d.uniform(2, 16), c.d.choice(["o4", "s6", "o3"])) for _ in range(16)]; c.save("ck_mat", .5)
    c = Canvas(12, 15, None, 1441); c.line(2, 14, 4, 6, "o2", None, .9); c.line(4, 6, 8, 2.4, "o2", None, .9); c.rect(0, 13.8, 6, 1.2, "o1"); c.turned(8.4, 1, [(0, .8), (1, 1.4), (3.6, 3.2), (4, 3.3)], "s", 3.4); c.rect(6, 4.6, 5, .8, "o5", 220); c.save("ck_arm")      # 책상 등
    c = Canvas(16, 13, "s5", 1443); c.edge(0, 0, 16, 13, "o3", "w2", T * 2); c.text("修理", 8, 4.6, 5, "k1", None, "min"); c.text("承ります", 8, 9.4, 3, "k1", None, "min"); c.save("ck_card")
    c = Canvas(14, 9, None, 1444); c.turned(7, 0, [(0, .6), (1.2, .8), (1.4, 1.8), (2.8, 5.6), (4, 6.6), (4.6, 6.8)], "s", 5.2); c.ring(7, 6, 2., "o5", "o5", 235); c.save("ck_lamp", .3)      # 우윳빛 유리 갓
    c = Canvas(18, 13, "w3", 1445); plank(c, 0, 0, 18, 13, "w", 3, 13, False); c.edge(0, 0, 18, 13, "w5", "k0", T); c.rect(6, 3, 6, 2.4, "k1"); c.save("ck_stool")

    c = Canvas(3.4, 30, "w1", 1449); c.rect(0, 0, 3.4, 30, "w1"); c.edge(0, 0, 3.4, 30, "w4", "k0", T); c.ring(1.6, 2.4, 1.3, "o4", "o2")      # 자시계: 추가 내려가며 눈금을 가리킨다
    c.rect(.7, 5, 2, 24, "w2"); c.rect(1.5, 5, T, 24, "k0"); [(c.rect(.5, 6 + i * 1.9, .8, .9, "o4"), c.px(.7, 6.3 + i * 1.9, "k1")) for i in range(12)]; c.save("ck_shaku")
    c = Canvas(2.4, 1.4, "o4", 1450); c.edge(0, 0, 2.4, 1.4, "o5", "o1", T); c.save("ck_weight")
    c = Canvas(16, 24, "s6", 1451); c.rect(0, 0, 16, 1.6, "k2"); c.rect(1, 2.4, 14, 8.6, "b3"); c.fade(1, 2.4, 14, 8.6, 1, 0, 1); c.line(1, 9, 6, 5.6, "b1", None, 1); c.line(6, 5.6, 11, 8.6, "b1", None, 1); c.rect(1, 8.6, 14, 2.4, "t2"); c.text("十二月", 8, 13, 2.6, "k1", None, "min")      # 달력
    [c.rect(1.4 + (i % 7) * 2, 15.4 + (i // 7) * 1.7, 1, .8, "r3" if i % 7 == 0 else ("b2" if i % 7 == 6 else "k2")) for i in range(2, 33)]; c.save("ck_calendar")
    for n, (a, b) in enumerate((("電池交換", "すぐできます"), ("時計修理", "掛時計・腕時計"), ("ベルト", "各種"))): c = Canvas(18, 12, "s6", 1452 + n); c.text(a, 9, 4.4, 4, ("r2", "k1", "b2")[n], None, "min"); c.text(b, 9, 9, 2.3, "k1", None, "min"); c.fade(0, 0, 18, 12, -1, .1, .4); [c.rect(x, 0, 1.6, .8, "o4") for x in (1, 15)]; c.save(f"ck_note{n}")


# ---- 사람
def gear(f, ends, face):
    """왼손에 쥔 회중시계와 오른손의 핀셋"""
    a, b = ends[0][0] + V(.02, .015, .03), ends[1][0]; f.limb(a, a + V(0, .006, .012), .026, .022, "brass", push=.03); f.limb(b, a + V(.004, .02, .02), .004, .003, "steel", push=.05)
def fob(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .02, .02), h + V(-.014, .024, .02), .027, .027, "brass", push=.03); f.limb(h + V(0, -.02, .02), V(.05, .98, .13), .004, .004, "brass", push=.04)
def key(turn):
    def go(f, ends, face): h = ends[1][0]; f.limb(h, h + V(0, 0, .05), .005, .005, "brass", push=.05); f.limb(h + V(-.02 * math.cos(turn), -.02 * math.sin(turn), .01), h + V(.02 * math.cos(turn), .02 * math.sin(turn), .01), .007, .007, "brass", push=.05)
    return go


def loupe(t):
    """눈에 확대경을 끼고 톱니 하나를 집어 제자리에 놓는다. 다 되면 귀에 대고 소리를 듣는다"""
    e = keys(t, (0, 0), (.58, 0), (.68, 1), (.82, 1), (.92, 0)); r = keys(t, (0, 0), (.06, 0), (.12, 1), (.18, 1), (.26, 0), (.32, 0), (.38, 1), (.44, 1), (.52, 0)); q = S_(t, 14) * .003 * (1 - r) * (1 - e)
    return dict(sit=1, hip=(0, .52, -.04), lean=.34 - .20 * e, nod=.50 - .34 * e, look=-.30 * e, feet=((-.13, .075, .28), (.13, .075, .24)), hands=((-.05 - .06 * e, .90 + .30 * e, .32 - .18 * e), (.05 + .13 * r + .03 * e, .915 + q + .03 * r - .02 * e, .31 + .01 * r)), hold=[gear], blink=e > .8 or .20 < t < .22, tilt=-.22 * e, pole=(.9, -.5, -.3))
def wind(t):
    """받침에 올라서서 벽시계의 태엽을 감는다. 손목을 돌리고, 열쇠를 고쳐 쥐고, 또 돌린다"""
    n = keys(t, (0, 1), (.62, 1), (.72, 0), (.92, 0)); a = (t * 8) % 1; tw = (a / .6 if a < .6 else 1 - (a - .6) / .4) * 2.4 * n; back = 1 - n
    return dict(hip=(.008 * S_(t), .925, 0), lean=.02 - .05 * back, nod=-.10 - .02 * back, look=.06 * back, hands=((-.13, 1.36 - .10 * back, .30 - .03 * back), (.03 + .012 * math.cos(tw), 1.42 + .012 * math.sin(tw) - .28 * back, .33 - .06 * back)), hold=[key(tw)], feet=((-.08, .075, 0), (.08, .075, .02)), blink=.40 < t < .43 or .80 < t < .84, pole=(.9, -.7, -.1))
def listen_(t):
    """고친 회중시계를 귀에 대고 눈을 감는다. 고개를 끄덕이고 내려서 시각을 맞춰 본다"""
    u = keys(t, (0, 0), (.10, 0), (.24, 1), (.62, 1), (.76, 0)); n = .06 * max(0, S_(t, 5)) * (.36 < t < .58)
    return dict(hip=(.008 * S_(t), .91, 0), lean=.05 - .02 * u, nod=.36 - .22 * u + n, look=.20 * u, tilt=.20 * u, hands=((-.12, .97, .16), (.10 + .07 * u, 1.10 + .36 * u, .26 - .16 * u)), hold=[fob], feet=((-.09, .075, .03), (.12, .075, -.03)), blink=.28 < t < .60 or .90 < t < .93, mouth=1 if .60 < t < .66 else 0, pole=(.9, -.5, -.2))


GEAR = dict(brass="c8963c", steel="b8bcbc")
CAST = {
    "horologist": dict(colors=C("cf9d7c", "a8a49c", "cfc8b8", "33343e", "2a2220", over="2e3c46", trim="b89a5c", **GEAR), top="shirt", low="pants", over="apron", hair="side", old=1, sleeve="roll", glasses="2a2624", beard=1, seed=81),
    "winder": dict(colors=C("e0ae8c", "2c2422", "c0a884", "3a3e50", "3c2a26", over="5a3a40", **GEAR), top="knit", low="skirt", over="jacket", hair="bun", fem=True, tall=.96, seed=82),
    "pensioner": dict(colors=C("cc977a", "c4beb6", "9a8c74", "44424a", "2e2624", over="54483a", hat="4a4238", scarf="7a3c34", **GEAR), top="knit", low="pants", over="coat", hair="short", hat="cap", old=1, tall=.93, scarf=1, seed=83),
}
CLIPS = {"horologist_loupe": ("horologist", loupe, 64, 8, 16), "winder_key": ("winder", wind, 48, 8, 16), "pensioner_ear": ("pensioner", listen_, 48, 7, 16)}


def draw(): outside(); clocks(); shell(); goods()
