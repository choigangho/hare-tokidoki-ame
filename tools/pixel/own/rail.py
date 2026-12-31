"""철길과 흰 육교의 재료. Rail.gd 와 Lanes.gd 가 쓴다. 이름은 rl_ 로 시작한다."""
import numpy as np
from own.outer import Canvas, grid, noise, ink


def draw():
    c = Canvas(64, 16, "w1", 9301); f = noise(c, .3, .5, 3); ink(c, f > .60, "w2"); ink(c, f > .80, "o1"); ink(c, f < .28, "k2"); c.save("rl_steel", .6)
    c = Canvas(64, 4, "s4", 9302); c.rect(0, 1, 64, 1, "s6"); c.save("rl_crown", .3)
    c = Canvas(66, 8, "s2", 9303); f = noise(c, .2, .8, 4); ink(c, f > .6, "s3"); ink(c, f < .3, "k3"); [c.rect(x, 0, 5, 8, "w1") for x in (14, 47)]; c.save("rl_tie", .6)
    # 육교의 흰 칠: 이음마다 녹물이 내려온다
    c = Canvas(128, 48, "s6", 9304); y, x = grid(c); n = noise(c, .04, .03, 4); ink(c, n < .30, "s5"); [c.rect(q, 0, .34, 48, "s4") for q in range(0, 128, 42)]
    for q in range(0, 128, 42):
        for e in (3, 39): c.rect(q + e, 3, .8, .8, "s3"); c.rect(q + e, 3.8, .34, c.d.uniform(4, 13), "w4")
    r = noise(c, .4, .01, 8); ink(c, (y > 40) & (r > .62), "w5"); ink(c, (y > 44) & (r > .70), "w3"); c.save("rl_white", .4)
    c = Canvas(64, 5, None, 9305); f = noise(c, .5, .7, 6); ink(c, f > .20, "o4"); ink(c, f > .74, "o5"); c.save("rl_yellow", .5)
