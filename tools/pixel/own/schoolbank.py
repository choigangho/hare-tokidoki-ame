"""학교 밑 축대(QuietBank.gd)에 박힌 타일: 졸업하는 아이들이 그려 구웠다. 이름은 sbw_ 로 시작한다."""
import math
from brush import Canvas
from own.family import poly, S


def draw():
    def tile(n, bg, art):
        c = Canvas(14.7, 14.7, "s6", 1700 + n, scale=S); c.rect(.5, .5, 13.7, 13.7, bg); art(c, c.d); [c.rect(c.d.uniform(0, 14), c.d.uniform(0, 14), .8, .3, "s6") for _ in range(6)]; c.edge(0, 0, 14.7, 14.7, "s6", "s4", .6); c.save(f"sbw_tile{n}", .5)
    def fish(k, j):
        def f(c, d): c.ring(6.4, 7.4, 3.3, k, k); c.ring(8, 7.4, 2.7, k, k); poly(c, [(9.6, 7.4), (13, 4.6), (13, 10.2)], k); c.ring(5, 6.6, .8, "s6", "s6"); c.ring(4.8, 6.6, .35, "k0", "k0"); [c.rect(6.6 + i * 1.3, 5.8 + i % 2, .5, 2.6, j) for i in range(3)]; [c.ring(2, 3.6 - i * 1.1, .5, "s6", "s6") for i in range(2)]
        return f
    def boat(c, d): c.rect(.5, 9.6, 13.7, 4.6, "b3"); poly(c, [(2.4, 8.6), (12.4, 8.6), (10.6, 11.4), (4.2, 11.4)], "r3"); c.rect(7, 2.2, .6, 6.6, "w2"); poly(c, [(7.8, 2.4), (11.8, 7.6), (7.8, 7.6)], "s6"); [c.line(x, 12.6, x + 1.6, 12.6, "s6", None, .4) for x in (1.6, 6, 10.4)]
    def sun(c, d): c.ring(7.3, 7.3, 3, "o4", "r4"); [c.line(7.3 + math.cos(a) * 4, 7.3 + math.sin(a) * 4, 7.3 + math.cos(a) * 5.8, 7.3 + math.sin(a) * 5.8, "r4", None, .8) for a in [i * math.pi / 4 for i in range(8)]]; c.ring(6.2, 6.9, .4, "k1", "k1"); c.ring(8.4, 6.9, .4, "k1", "k1"); c.line(6.3, 8.4, 8.3, 8.4, "k1", None, .4)
    def cat(c, d): c.ring(7.3, 8.2, 3.9, "k2", "k2"); poly(c, [(3.8, 6.6), (3.9, 2.4), (6.8, 4.8)], "k2"); poly(c, [(10.8, 6.6), (10.7, 2.4), (7.8, 4.8)], "k2"); c.ring(5.8, 7.6, .8, "o5", "o5"); c.ring(8.9, 7.6, .8, "o5", "o5"); c.rect(7, 9.2, .8, .6, "r4"); [c.line(x, y, x2, y + .4, "s6", None, .3) for x, x2 in ((1, 4), (10.6, 13.6)) for y in (8.8, 10.2)]
    def lemon(c, d): c.ring(6.4, 7.8, 3.2, "o5", "o5"); c.ring(8.4, 7.8, 2.7, "o5", "o5"); c.rect(11, 7.3, 1.4, 1, "o5"); poly(c, [(4.4, 4.8), (7.4, 1.8), (9.6, 3.2), (6.6, 5)], "g3"); c.rect(5, 6.4, 1.8, .6, "s6")
    def train(c, d): c.rect(1.4, 4.4, 12, 6.6, "o4"); c.rect(1.4, 8.6, 12, 1, "g2"); [c.rect(2.4 + i * 2.8, 5.4, 2, 2.2, "b4") for i in range(4)]; [c.ring(x, 11.4, 1, "k1", "k1") for x in (3.6, 6, 9, 11.4)]; c.rect(.5, 12.4, 13.7, .6, "w2"); c.line(7.4, 4.4, 9, 2.2, "k1", None, .4)
    def flower(c, d): [c.ring(7.3 + math.cos(a) * 2.5, 5.9 + math.sin(a) * 2.5, 1.5, "r4", "r4") for a in [i * math.pi * 2 / 5 for i in range(5)]]; c.ring(7.3, 5.9, 1.2, "o5", "o5"); c.rect(7, 8.6, .7, 5, "g2"); poly(c, [(7.4, 11.6), (11, 9.4), (10, 12)], "g3")
    def tree(c, d): c.rect(.5, 11.6, 13.7, 2.6, "g4"); c.rect(6.3, 7, 2, 5.4, "w2"); [c.ring(x, y, 2.5, "g2", "g3") for x, y in ((4.6, 5.8), (10, 5.8), (7.3, 3.8))]; [c.ring(x, y, .5, "r4", "r4") for x, y in ((4.4, 5.4), (8, 3.4), (10.4, 6.4))]
    def hills(c, d): c.ring(10.4, 3.8, 1.5, "o4", "o4"); poly(c, [(.5, 9), (4, 4.6), (8, 9)], "g3"); poly(c, [(5, 9), (10, 5.8), (14.2, 9)], "g4"); c.rect(.5, 9, 13.7, 5.2, "b3"); poly(c, [(3, 10.6), (6, 10.6), (5.4, 11.8), (3.6, 11.8)], "s6"); [c.rect(x, 7.2, 1.3, 1.3, "s6") or c.rect(x - .1, 6.6, 1.5, .7, "r3") for x in (3.4, 8.8)]
    def gull(c, d): [(c.line(x - 2.4, y - 1.2, x, y, "s6", None, .9), c.line(x, y, x + 2.4, y - 1.2, "s6", None, .9)) for x, y in ((4.6, 4.6), (9.8, 7), (5.6, 10.4))]
    def hand(c, d): c.ring(7.3, 9, 2.9, "r3", "r3"); [c.line(x0, 8, x1, y1, "r3", None, 1.3) for x0, x1, y1 in ((5, 3.4, 4.2), (6.6, 6, 2.8), (8, 8.2, 2.6), (9.4, 10.4, 3.8), (10, 12.6, 7.4))]
    for n, (bg, art) in enumerate((("b4", fish("r3", "o4")), ("s5", sun), ("b5", boat), ("o5", cat), ("s5", flower), ("b4", gull), ("g5", lemon), ("s5", train), ("o5", tree), ("b3", fish("o4", "r3")), ("s5", hand), ("b5", hills), ("g4", flower), ("s5", fish("b2", "b4")))): tile(n, bg, art)
    c = Canvas(35.2, 13.1, "s6", 1720, scale=S); c.edge(0, 0, 35.2, 13.1, "b2", "b2", .7); c.text("汐の坂小学校", 17.6, 4.3, 4.6, "b1", None, "min"); c.text("卒業制作　わたしのまち", 17.6, 9.3, 2.7, "k1"); c.save("sbw_name", .5)
