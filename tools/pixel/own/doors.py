"""골목 쪽 입구의 그림. Doors.gd 가 단다. 이름은 모두 dr_ 로 시작한다."""
import numpy as np
from brush import Canvas, STEP
from ramen import T, plank


def leaf(c, x, y, w, h, k="w", lo=2, pane="o4", glow=130, bars=5, cross=1, skirt=.3):
    """미닫이 한 짝: 살 뒤에 흐린 유리, 아래는 널"""
    c.rect(x, y, w, h, f"{k}{lo}"); c.edge(x, y, w, h, f"{k}{lo + 1}", "k0", .5); a, b, gw, gh = x + 1.8, y + 2, w - 3.6, h * (1 - skirt) - 2.6
    c.rect(a, b, gw, gh, pane, glow or None)
    if glow:
        for i in range(4): c.light(a, b + gh * i / 4, gw, gh / 4 + T, glow - 22 * i)
        c.fade(a, b + gh * .55, gw, gh * .45, -1, 0., .7)
    else: c.fade(a, b, gw, gh, 1, .7, 0.); c.line(a + gw * .1, b + gh * .5, a + gw * .7, b + 2, "b3")
    for i in range(1, bars): c.rect(a + gw * i / bars - .3, b, .7, gh, f"{k}{lo - 1}", 0); c.rect(a + gw * i / bars - .3, b, T, gh, f"{k}{lo + 1}", 0)
    for i in range(1, cross + 1): c.rect(a, b + gh * i / (cross + 1) - .4, gw, .9, f"{k}{lo - 1}", 0)
    s = y + h * (1 - skirt); plank(c, a, s, gw, h * skirt - 2, k, lo, 4); c.edge(a, s, gw, h * skirt - 2, "k0", f"{k}{lo + 1}", T); c.rect(x, y + h - 1.4, w, 1.4, "k1")


def slides():
    c = Canvas(54, 66, "k1", 7301); leaf(c, 26, 1, 27, 65); leaf(c, 1, 1, 28, 65); c.rect(26.4, 34, 1.1, 4, "k0"); c.rect(29.8, 34, 1.1, 4, "k0"); c.save("dr_slide", .6)      # 불 켜진 살문
    c = Canvas(54, 66, "k1", 7302); leaf(c, 26, 1, 27, 65, "w", 1, "b1", 0, 7, 2, .24); leaf(c, 1, 1, 28, 65, "w", 1, "b1", 0, 7, 2, .24); c.rect(26.4, 34, 1.1, 4, "o1"); c.save("dr_dark", .6)
    c = Canvas(84, 66, "k1", 7303)      # 유리 미닫이 네 짝. 안에 흰 가리개를 쳤다
    for i in (1, 3, 0, 2): leaf(c, 1 + i * 20.6, 1, 21.4, 65, "w", 1, "s5" if i != 2 else "o4", 74 if i != 2 else 120, 2, 2, .22)
    for i in (0, 1, 3): [c.shift(3 + i * 20.6 + x, 3, T, 46, -1) for x in np.arange(1, 17, 2.4)]
    c.save("dr_glass", .6)


def singles():
    c = Canvas(28, 64, "s3", 7304); c.edge(0, 0, 28, 64, "s4", "k1", .7); c.edge(3, 4, 22, 24, "s2", "s4", T); c.edge(3, 32, 22, 26, "s2", "s4", T)      # 칠한 쇠 뒷문
    c.rect(22, 31, 2.4, 2.4, "s5"); c.rect(22, 34, 1.2, 3, "k1"); c.rect(8, 9, 12, 5, "s5"); c.text("勝手口", 14, 11.6, 3.6, "k1"); c.drips(0, 0, 28, 6, 26)
    for _ in range(46): c.rect(c.d.uniform(0, 27), 63 - abs(c.d.gauss(0, 6)), c.d.uniform(.4, 2), c.d.uniform(.4, 1.6), c.d.choice(["r1", "o1", "r2"]))
    c.save("dr_iron", .7)
    c = Canvas(28, 64, "w2", 7305); plank(c, 0, 0, 28, 64, "w", 2, 4.6); c.edge(0, 0, 28, 64, "w4", "k0", .7)      # 널문. 작은 창에 불이 비친다
    for y in (6, 40, 56): c.rect(1, y, 26, 2.4, "w1"); c.rect(1, y, 26, T, "w3")
    c.rect(8, 13, 12, 14, "w1"); c.rect(9, 14, 10, 12, "o4", 130); c.light(9, 21, 10, 5, 90); c.rect(13.6, 14, .8, 12, "w1", 0); c.rect(9, 19.6, 10, .8, "w1", 0); c.rect(23, 33, 1.6, 5, "o2"); c.save("dr_wood", .7)
    c = Canvas(29, 64, "r1", 7306); plank(c, 0, 0, 29, 64, "w", 2, 7.2); c.edge(0, 0, 29, 64, "w4", "k0", .8)      # 술집 문: 둥근 창과 놋쇠 손잡이
    c.ring(14.5, 17, 6.4, "o2", "o4", 150, 1.2); c.rect(14.1, 11, .8, 12, "w1", 0); c.rect(3, 48, 23, 11, "o1"); c.edge(3, 48, 23, 11, "o3", "o0", T); c.rect(4.4, 28, 1.3, 15, "o3"); c.rect(4.4, 28, T, 15, "o5"); c.save("dr_bar", .7)


def bits():
    c = Canvas(11, 9, "r2", 7307); c.edge(0, 0, 11, 9, "r3", "r0", .5); c.rect(1.6, 2, 7.8, 1.2, "k0"); c.rect(1.6, 3.2, 7.8, T, "r4"); c.text("〒", 5.5, 6, 3.6, "s5"); c.save("dr_post", .5)
    for i, name in enumerate(("藤江", "佐伯", "真鍋")): c = Canvas(4.4, 9, "w4", 7308 + i, scale=6); c.edge(0, 0, 4.4, 9, "w6", "w1", T); c.text(name, 2.2, 4.4, 3.4, "k1", None, "min", down=True); c.save(f"dr_name{i}", .4)
    c = Canvas(3, 4.4, "s5", 7311, scale=6); c.edge(0, 0, 3, 4.4, "s6", "s2", T); c.ring(1.5, 2.6, .8, "s3", "r3"); c.save("dr_bell", .3)
    c = Canvas(9, 11, None, 7312); c.rect(1, 1, 7, 1.4, "k1"); c.rect(1.4, 2.4, 6.2, 7, "o5", 200); c.rect(2.8, 2.4, 3.2, 7, "s6", 230); [c.rect(x, 2.4, T * 2, 7, "k1", 0) for x in (1.2, 7.3)]; c.rect(1.4, 9.2, 6.2, .8, "k1", 0); c.save("dr_lamp", .3)
    # 포렴: 갈라진 자락, 글자는 바탕을 비워 물들인 흰색
    for name, k, word, w in (("sweet", "b", "しるこ", 48), ("bar", "r", "小料理", 34), ("meal", "b", "御食事", 50)):
        c = Canvas(w, 19, None, 7313); n = 3; p = w / n; c.rect(0, 0, w, 1.2, "w4")
        for i, ch in enumerate(word):
            x = i * p; c.rect(x + .3, 1.2, p - .6, 16.6 + (i % 2) * .5, f"{k}1"); c.shift(x + p * .2, 2, 1.2, 15, 1); c.shift(x + p * .7, 2, 1.6, 15, -1); c.rect(x + .3, 17., p - .6, .6, f"{k}2"); c.text(ch, x + p / 2, 9.4, min(9.5, p - 2), "s5", None, "min", bold=1)
        c.save(f"dr_noren_{name}", .7)
    for i, (word, bg, ink, h) in enumerate((("珠算教室", "s6", "b1", 46), ("はりきゅう", "s6", "g1", 48), ("小料理", "w1", "o4", 34), ("月見食堂", "s6", "r1", 46), ("汐路たたみ店", "w4", "k1", 58))):
        c = Canvas(12, h, bg, 7320 + i); c.edge(0, 0, 12, h, "w3", "k0", .9); c.text(word, 6, h / 2, 8., ink, None, "min", down=True, bold=1); c.drips(1, 1, 10, 6, h // 2); c.save(f"dr_board{i}", .7)

    c = Canvas(29, 58, "g4", 7330)      # 기대어 둔 다다미: 골풀 결과 검푸른 선단
    for y in np.arange(0, 58, 1.1): c.rect(0, y, 29, T, c.d.choice(["g3", "g5", "o2"]), 0)
    for x in (0, 26.4): c.rect(x, 0, 2.6, 58, "b1"); c.rect(x + 1.1, 0, T, 58, "b2")
    c.fade(0, 34, 29, 24, 1, 0., .8); c.save("dr_mat", .5)
    c = Canvas(8, 58, "o2", 7331); [c.rect(x, 0, T, 58, "o1") for x in np.arange(1, 8, 1.4)]; c.save("dr_mat_edge", .4)


def draw(): slides(); singles(); bits()
