"""땅속 신사의 소리. 숨은 그의 것이고 Shrine.gd 의 때에 맞춘다. 아내와 눈이 마주치는 동안(37.4~46.8초) 멎는다.
    python3 tools/story/scenes/shrine_sound.py"""
import numpy as np
from kit import *

L = 32
x = np.resize(recorded('bed_deep'), L * R)
keep('shrine', 'den', x * ramp(L, (0, 0), (.8, 1), (L - .8, 1), (L, 0)), 60, -34)
# 숨. 들숨과 날숨을 번갈아, 아내가 뛰어나온 뒤로는 짧고 크게
L = 74.
x = np.zeros(int(L * R)); dice = np.random.default_rng(21)
at, k = 1.2, 0
while at < L - 1.6:
    if 36.6 < at < 46.8: at = 46.8
    fast = np.interp(at, (0, 9.8, 12, 19, 25, 27, 36, 46.8, 50, 57, 66, 74), (.2, .2, .7, .3, .3, 1, .8, 1, .7, .5, .35, .3))
    for name, wait, much in ((f'breath_in_{k % 5}', 1.25 - .75 * fast, .5 + .6 * fast), (f'breath_out_{k % 6}', 2.3 - 1.7 * fast, .6 + .6 * fast)):
        y = recorded(name)
        n = min(len(y), int(max(wait, .55) * R)); y = y[:n] * np.interp(np.arange(n), (0, n * .8, n), (1, 1, 0))
        put(x, at, y * much); at += wait * dice.uniform(.9, 1.15)
    k += 1
keep('shrine', 'breath', x, 120, -20, 12)
# 불이 꺼지고 나서야 터지는 숨
x = np.zeros(int(4.4 * R))
for at, name, much in ((0, 'breath_out_2', 1.), (.55, 'breath_in_1', 1.1), (1.5, 'breath_out_4', 1.), (2.1, 'breath_in_3', .9), (2.9, 'breath_out_0', .8)): put(x, at, recorded(name) * much)
keep('shrine', 'burst', x, 120, -16, 12)
def lay(name, sec, loud, *parts):
    x = np.zeros(int(sec * R))
    for at, much, what in parts: put(x, at, recorded(what) * much)
    keep('shrine', name, cave(x, 1.1, .3), 70, loud, 12)
lay('pull', 2.6, -21, (0, 1, 'cloth_2'), (.5, .7, 'soil_fall_1'), (.75, 1, 'cloth_5'), (1.4, 1, 'cloth_9'), (1.7, .6, 'crumbs_1'))
lay('drop', 1.4, -18, (0, 1, 'fall_0'), (.1, .4, 'soil_fall_2'))
lay('shoe', .8, -25, (0, 1, 'cloth_soft_0'))
lay('soil0', 1.5, -17, (0, 1, 'soil_fall_0'), (.4, .4, 'crumbs_0'))
lay('soil1', 1.5, -17, (0, 1, 'soil_fall_3'), (.4, .4, 'crumbs_2'))
lay('stab0', 1.3, -18, (0, 1, 'dig_in_2'), (.4, .5, 'dig_lift_1'))
lay('stab1', 1.3, -18, (0, 1, 'dig_in_5'), (.4, .5, 'dig_lift_3'))
# 작업등 스위치
x = np.zeros(int(1.2 * R)); put(x, 0, np.sin(2 * np.pi * 210 * t(.2)) * fall(.2, 40) + noise(.2, 800, 5000) * fall(.2, 70))
keep('shrine', 'off', cave(x, 1.4, .5), 90, -18)
