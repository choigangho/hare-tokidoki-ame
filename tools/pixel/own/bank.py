"""신용금고 안의 재료. Bank.gd 가 창 너머에 세운다. 이름은 bk_ 로 시작한다. 상호는 지어냈다."""
import numpy as np
from brush import HUSH
from own.outer import Canvas, grid, noise, ink, PAPER


def draw():
    HUSH["bk_wall"] = HUSH["bk_ceil"] = (.5, .95, .8)
    c = Canvas(64, 64, "s5", 9201); c.specks(0, 0, 64, 64, 40); c.save("bk_wall", .3)
    c = Canvas(64, 64, "s5", 9202); [c.rect(q, 0, .34, 64, "s4") or c.rect(0, q, 64, .34, "s4") for q in range(0, 64, 16)]; c.save("bk_ceil", .3)
    c = Canvas(64, 64, "s3", 9203); [c.rect(q, 0, .34, 64, "s2") or c.rect(0, q, 64, .34, "s2") for q in range(0, 64, 16)]; c.specks(0, 0, 64, 64, 90, 1); c.save("bk_floor", .4)
    c = Canvas(16, 16, "s6", 9204); [c.rect(0, q, 16, .17, "s4") for q in np.arange(0, 16, .8)]; c.save("bk_paper", .2)
    c = Canvas(32, 74, "s5", 9205); [c.rect(q, 0, .34, 74, "s6") for q in np.arange(0, 32, 3.2)]; c.save("bk_blind", .3)
    # 뒷벽: 서랍장, 달력, 시계
    w, h = 210, 101; c = Canvas(w, h, "s5", 9206); d = c.d; c.rect(0, 56, w, 45, "s4"); c.rect(0, 55, w, 1, "w4")
    for x in range(6, 200, 26):
        c.rect(x, 48, 22, 53, "s3"); c.edge(x, 48, 22, 53, "s5", "s1", .4)
        for y in range(50, 100, 9): c.rect(x + 1, y, 20, 8, "s4"); c.edge(x + 1, y, 20, 8, "s5", "s2", .3); c.rect(x + 8, y + 3, 6, .8, "s2"); c.rect(x + 3, y + 2.4, 3, 2, "s6")
        if (x // 26) % 3: q = x + 2; [c.rect(x + 2 + i * 2.6, 48 - b, 2.2, b, k) for i, (b, k) in enumerate(zip([8, 9, 8.4, 7.6, 9, 8], d.sample(["b3", "t3", "r2", "s6", "g3", "w4", "b2"], 6)))]
    c.ring(60, 22, 6, "w2", "s6"); c.rect(59.8, 18, .5, 4.4, "k1"); c.rect(60, 21.8, 3.4, .5, "k1"); c.rect(112, 14, 16, 20, "s6"); c.rect(112, 14, 16, 9, "b3"); [c.rect(113.5 + i * 2, 25 + j * 2, 1.1, 1, "k3") for i in range(7) for j in range(4)]; c.rect(24, 12, 20, 15, "w2"); c.rect(25.4, 13.4, 17.2, 12.2, "t3"); c.rect(25.4, 20, 17.2, 5.6, "b2"); c.save("bk_back", .3)
    for i in range(6): c = Canvas(18, 7, "k1", 9210 + i); c.text(("ご案内", "預金", "両替", "融資", "年金", "相談")[i], 9, 3.5, 4.4, "o5", 130, "go", bold=1); c.save(f"bk_no{i}", .1)
    w, h = 210, 60; c = Canvas(w, h, "s5", 9207); d = c.d
    for X in range(4, 200, 34):
        c.rect(X, 6, 28, 54, "s2"); [c.rect(X, y + 12, 28, 1, "s4") for y in (7, 20, 33, 46)]
        for y in (7, 20, 33, 46):
            q = X + .8
            while q < X + 25: a, b = d.uniform(1.6, 3), d.uniform(8, 11); k = d.choice(["b3", "s5", "t3", "s4", "r2", "g3", "w4"]); c.rect(q, y + 12 - b, a, b, k); c.rect(q + .3, y + 13.4 - b, a - .6, 2, PAPER); q += a + .15
    c.save("bk_files", .3)
