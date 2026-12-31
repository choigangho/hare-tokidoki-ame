"""길가에 서는 것들: 정지 표지, 버스 정류장 표지, 벤치, 글자 없는 흰 판. Kit.gd 의 halt·busstop·bench·board 가 쓴다. 이름은 wy_ 로 시작한다."""
import numpy as np
from brush import STEP, HUSH
from own.outer import Canvas, grid, noise, ink


def draw():
    # 역삼각형 정지 표지. 귀가 둥글고 흰 테가 둘린다. 볕에 바래고 나사 자리에서 녹이 흐른다
    c = Canvas(26, 23, None, 9501); y, x = grid(c); n = noise(c, .12, .05, 3)
    tri = lambda o: (np.abs(x - 13) + (y - o * 0) * .575 < 13.6 - o * 1.16) & (y > .4 + o) & (y < 22.2 - o * 1.6)
    ink(c, tri(0), "s5"); ink(c, tri(.9), "r2"); ink(c, tri(.9) & (n > .86), "r3")
    for o in (0, .12, .24): c.text("止まれ", 13, 6.6 + o, 5.6, "s6")
    [c.rect(13 - .4, v, .8, .8, "s3") for v in (3.2, 14.6)]; c.rect(12.8, 15.4, .3, 3, "w3"); c.save("wy_halt", .3)
    # 버스 정류장: 위는 붉은 바탕의 둥근 머리, 아래는 흰 판. 회사 이름은 비운다
    c = Canvas(16, 12, None, 9502); y, x = grid(c); m = np.hypot(x - 8, (y - 8) * 1.0) < 7.8; m |= (np.abs(x - 8) < 7.8) & (y > 8); ink(c, m, "r2")
    c.rect(3, 4.6, 10, 4.4, "s6"); c.rect(3.8, 5.3, 6.2, 1.7, "b2"); c.rect(10.6, 5.3, 1.7, 1.7, "b2"); [c.rect(q, 8.6, 1.5, 1.2, "k1") for q in (4.4, 9.8)]; c.save("wy_bus", .3)
    c = Canvas(16, 34, "s6", 9503); c.edge(0, 0, 16, 34, "s6", "s3", .3); c.rect(2, 2, 12, 2.4, "b2"); c.rect(1.4, 6, 13.2, 14.5, "s5"); d = c.d
    for i in range(9): c.rect(2, 6.8 + i * 1.5, 1.4, .8, "k3"); [c.rect(4.2 + j * 1.6, 6.9 + i * 1.5, 1, .55, "k4" if d.random() < .7 else "s5") for j in range(d.randint(2, 6))]
    c.rect(1.4, 22.5, 13.2, 7, "o5"); c.rect(1.4, 22.5, 13.2, 1.2, "r2"); [c.rect(2.4, 25 + i * 1.3, d.uniform(6, 11), .4, "k4") for i in range(3)]; f = noise(c, .4, .03, 6); y, x = grid(c); ink(c, (y > 32) & (f > .75), "w5"); c.save("wy_times", .3)
    # 글자 없는 흰 판
    c = Canvas(26, 21, "s6", 9504); y, x = grid(c); f = noise(c, .35, .02, 5); ink(c, (y > 18) & (f > .8), "w5"); c.edge(0, 0, 26, 21, "s6", "s3", .35); [(c.ring(u, v, .5, "s3", "s2"), c.rect(u - .15, v + .5, .3, 2.4, "w4")) for u in (2, 24) for v in (2, 18)]; c.save("wy_board", .4)
    # 바랜 분홍 널
    c = Canvas(58, 4, "p3", 9505); f = noise(c, .02, .9, 7); g = noise(c, .3, .5, 9); ink(c, f > .62, "p4"); ink(c, f < .3, "p2"); ink(c, g > .82, "w4"); c.rect(0, 3.6, 58, .4, "w2"); HUSH["wy_pink"] = (.4, 1.05, .5); c.save("wy_pink", .4)
