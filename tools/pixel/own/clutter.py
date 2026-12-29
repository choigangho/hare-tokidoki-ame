"""골목 양옆을 채우는 살림살이의 그림. Clutter.gd 가 놓는다. 이름은 모두 cl_ 로 시작한다."""
import numpy as np
from brush import Canvas, HUSH, STEP
from ramen import T

HUSH["cl_tin"] = (.45, .95, .8); HUSH["cl_ditch"] = (.4, .9, .75)


def small():
    # 도랑과 그 뚜껑. 콘크리트 뚜껑 셋에 쇠살 하나씩
    c = Canvas(11, 96, "s2", 7201); d = c.d
    for i, y in enumerate(range(0, 96, 16)):
        if i % 4 == 2:
            c.rect(0, y, 11, 16, "k0"); [c.rect(.8, y + k, 9.4, .7, "s3") or c.rect(.8, y + k + .7, 9.4, T, "k1") for k in np.arange(.8, 16, 1.9)]; c.rect(0, y, .8, 16, "r1"); c.rect(10.2, y, .8, 16, "r1")
        else:
            c.edge(0, y, 11, 16, "s4", "k2", .5); c.rect(3.6, y + .5, 3.6, 1, "k0"); c.specks(0, y, 11, 16, 14, -1, 2)
            for _ in range(3): c.rect(d.uniform(0, 9), y + d.uniform(1, 14), d.uniform(.6, 2), .6, d.choice(["g2", "g1", "g2"]))
    c.save("cl_ditch")
    c = Canvas(3, 96, "s3", 7202); c.rect(0, 0, .7, 96, "s5"); c.rect(2, 0, 1, 96, "s2"); [c.rect(0, y, 3, 2, "s2") or c.rect(0, y, 3, T, "s5") for y in (10, 58)]; c.specks(0, 0, 3, 96, 8, -1, 2); c.save("cl_pipe")
    # 골함석 차양: 위와 밑이 같은 그림
    c = Canvas(96, 26, "w2", 7203); d = c.d
    for x in range(0, 96, 4): c.rect(x, 0, 1.3, 26, "w3"); c.rect(x + 2.7, 0, 1.3, 26, "w1")
    for _ in range(12): x = d.uniform(0, 90); c.rect(x, d.uniform(6, 20), d.uniform(1, 5), d.uniform(2, 7), d.choice(["r1", "r2", "o1"]))
    c.fade(0, 20, 96, 6, -1, 0., .8); c.rect(0, 0, 96, T, "w4"); c.save("cl_tin")
    # 양동이와 비
    c = Canvas(20, 38, None, 7204); c.line(13, 1, 10.5, 25, "w4", t=1.); c.line(13.6, 1, 11.1, 25, "w2", t=.5)
    for k in range(-6, 7): c.line(10.6, 24, 10 + k * .75, 36.5, d.choice(["o2", "o1", "w4", "o3"]), t=.6)
    c.rect(7.6, 26, 5.6, .8, "r2")
    for y in np.arange(26, 37, T): q = 5.6 - (y - 26) * .13; c.rect(1.2 + 5.6 - q, y, q * 2 - .4, T, "b3"); c.rect(1.2 + 5.6 - q, y, 1.2, T, "b4"); c.rect(10.2, y, 1.6, T, "b2")
    c.rect(1., 25.6, 11.4, 1., "b4"); c.rect(1., 26.6, 11.4, T, "b1"); c.save("cl_pail", .5)
    # 쌓은 빈 병 상자 (이름 없음)
    c = Canvas(16, 27, "k1", 7205)
    for j, k in enumerate(("r", "g", "r")):
        y = j * 9; c.rect(0, y, 16, 9, f"{k}2"); c.edge(0, y, 16, 9, f"{k}3", f"{k}0", .6); [c.rect(x, y + 3, 2.7, 4, "k0") for x in (1.4, 5, 8.6, 12.2)]; [c.rect(x + .7, y + 3.4, 1.3, 3.6, "o1") for x in (1.4, 5, 12.2)]; c.rect(5.4, y + 1, 5.2, 1.2, "k0")
    c.save("cl_cases", .7)


def signs():
    """벽에서 내민 작은 간판. 골목에 흔한 말만 쓰고 이름은 쓰지 않는다"""
    for n, (word, w, h, bg, ink, g, size) in enumerate((("たばこ", 13, 36, "r2", "s6", 90, 8.5), ("貸間", 12, 26, "s5", "k1", 0, 9), ("お食事", 13, 38, "o5", "r1", 150, 9), ("質", 14, 16, "g1", "o4", 70, 10.5))):
        c = Canvas(w, h, bg, 7210 + n); c.edge(0, 0, w, h, "k2", "k0", 1.); c.rect(1, 1, w - 2, T, "s4"); c.text(word, w / 2, h / 2, size, ink, g or None, "min", down=len(word) > 1, bold=1)
        if g: c.light(1.2, 1.2, w - 2.4, h - 2.4, g)
        c.drips(1, 1, w - 2, 5, h // 2); c.save(f"cl_sign{n}", .6)


def wash():
    """장대에 넌 빨래. 옷과 수건은 색이 바랬다"""
    for n in range(2):
        c = Canvas(76, 34, None, 7220 + n); d = c.d; x = 5
        while x < 66:
            k, w, h = d.choice([("s5", 9, 15), ("s6", 13, 19), ("b4", 12, 18), ("v4", 9, 13), ("s4", 14, 20), ("t4", 9, 16), ("o4", 8, 12)]); w = min(w, 72 - x); sh = h > 15 and w > 11
            if sh:      # 소매 달린 웃옷
                c.rect(x + 2.5, 2, w - 5, h, k); [c.rect(x + i * .5, 2 + i * .7, 3.2, 3.4, k) or c.rect(x + w - 3.2 - i * .5, 2 + i * .7, 3.2, 3.4, k) for i in range(0, 5)]; c.rect(x + w / 2 - 1.5, 2, 3, 1.2, "k2"); c.shift(x + w / 2, 3, T, h - 3, -1)
            else: c.rect(x, 2, w, h, k); c.rect(x, h - 2, w, 1, d.choice(["b3", "r3", "v3"]))
            for _ in range(3): c.shift(x + d.uniform(2, max(w - 3, 2.1)), 4, d.uniform(.5, 1.5), h - 3, -1)
            c.shift(x, h - 1, w, 3, -1)
            for q in (x + 2.6, x + w - 3.4): c.rect(q, 1, .8, 2.4, "o2")
            x += w + d.uniform(1.4, 4)
        c.rect(0, 1.2, 76, 1.1, "w4"); c.rect(0, 2, 76, T, "w2"); c.save(f"cl_wash{n}", .7)


def draw(): small(); signs(); wash()
