"""묻고 돌아온 새벽의 소리. 물은 벽 너머에서 들리듯 높은 소리를 깎는다.
    python3 tools/story/scenes/home_sound.py"""
import numpy as np
from kit import *

def tick(f, rate, sec=.2): return np.sin(2 * np.pi * f * t(sec)) * fall(sec, rate)
def knock(low, rate, sec=.4): return np.sin(2 * np.pi * low * t(sec)) * fall(sec, rate) + band(rng.normal(0, 1, int(sec * R)), 200, 2200) * fall(sec, rate * 3) * .5
# 냉장고와 벽시계만 있는 집
L = 32
x = .35 * np.sin(2 * np.pi * 50 * t(L)) * (.8 + .2 * slow(L, .5, 2)) + .22 * np.sin(2 * np.pi * 100 * t(L) + 1) + .05 * noise(L, 60, 500)
for k in range(L):
    put(x, k + .3, tick(2900 if k % 2 else 2500, 190, .06) * .30)
save('home', 'room', x, .30)
# 열쇠를 조용히 꽂아 돌린다.
x = np.zeros(int(1.3 * R))
for at, f in ((0, 5200), (.07, 6100), (.15, 4700), (.34, 5600), (.41, 4300)):
    put(x, at, tick(f, 70, .05) * .3 + band(rng.normal(0, 1, int(.05 * R)), 2500, 9000) * fall(.05, 90) * .2)
put(x, .95, knock(240, 40, .3))
save('home', 'key', x, .45)
hinge = lambda sec, f: np.sin(2 * np.pi * np.cumsum(f * (1 + .25 * slow(sec, 7, 3)) * np.ones(int(sec * R))) / R) * slow(sec, 11, 8) ** 2
x = noise(1.2, 100, 900) * np.interp(t(1.2), (0, .2, 1.2), (0, .5, 0)); put(x, .1, hinge(1., 410) * .12); put(x, 0, knock(130, 25) * .5)
save('home', 'door', x, .40)
x = np.zeros(int(1.2 * R)); put(x, 0, hinge(.5, 370) * .10); put(x, .40, knock(82, 16, .7)); put(x, .56, tick(1900, 60) * .3)
save('home', 'shut', x, .45)
save('home', 'cloth', noise(1.8, 400, 3000) * slow(1.8, 6, 4) ** 2, .22)
x = np.zeros(int(.2 * R)); put(x, 0, tick(1500, 90, .1) + band(rng.normal(0, 1, int(.1 * R)), 1000, 5000) * fall(.1, 120))
save('home', 'click', x, .40)
# 물. 손이 드나들 때마다 결이 바뀌고, 아이가 부른 뒤(10.7초)에는 고르게만 흐른다. 13.3초에 잠근다.
L = 13.6
rub = slow(L, 5, 6) * np.interp(t(L), (0, .5, 10.7, 10.8, L), (0, 1, 1, 0, 0))
x = noise(L, 250, 1500) * (.55 + .75 * rub) + noise(L, 90, 300) * (.4 + .6 * rub) + .15 * noise(L, 1500, 4200)
x *= np.interp(t(L), (0, .25, 13.05, 13.4, L), (0, 1, 1, 0, 0))
save('home', 'water', x, .42)
# 잠근 뒤 떨어지는 물방울. 점점 뜸해진다.
L = 28
x = np.zeros(int(L * R)); at, gap = .5, .8
while at < L - 1:
    f = rng.uniform(850, 1150)
    put(x, at, np.sin(2 * np.pi * np.cumsum(f * (1 + 1.2 * t(.12))) / R) * fall(.12, 38))
    at += gap; gap = min(gap * 1.22, 3.4)
save('home', 'drip', cave(x, .5, .35), .32)
