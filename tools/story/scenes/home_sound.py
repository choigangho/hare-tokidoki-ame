"""묻고 돌아온 새벽, 세면실의 소리. 물과 방 소리는 소리 창고의 녹음을 길이만 맞춰 쓴다.
    python3 tools/story/scenes/home_sound.py"""
import numpy as np
from kit import *

def tick(f, rate, sec=.2): return np.sin(2 * np.pi * f * t(sec)) * fall(sec, rate)
def hiss(low, high, rate, sec=.05): return band(rng.normal(0, 1, int(sec * R)), low, high) * fall(sec, rate)

L = 32
keep('home', 'room', np.resize(recorded('bed_room'), L * R) * ramp(L, (0, 0), (1.5, 1), (L - 1.5, 1), (L, 0)), 60, -36)
# 틀어 놓은 물. 11초에 잠그면 가늘어지다 끊긴다.
L = 11.3
keep('home', 'water', np.resize(recorded('basin'), int(L * R)) * ramp(L, (0, 0), (.4, 1), (10.7, 1), (11., .25), (11.2, 0), (L, 0)), 90, -20)
# 손잡이가 멈추는 소리
x = np.zeros(int(.4 * R)); put(x, 0, hiss(900, 4000, 60) * .5); put(x, .09, tick(620, 60) + tick(1710, 90) * .5 + hiss(500, 3000, 140, .2))
keep('home', 'tap', x, 150, -22)
# 이가 사기그릇에 닿는다. 한 번 딱, 또르르
x = np.zeros(int(.9 * R))
for k, at in enumerate((0, .16, .25, .31, .35, .38)):
    put(x, at, (tick(3900, 90, .06) + tick(6100, 130, .06) * .6 + hiss(3000, 9000, 260, .06) * .4) * .62 ** k)
keep('home', 'tooth', x, 600, -24, 16)
x = np.zeros(int(.2 * R)); put(x, 0, tick(1500, 90, .1) + hiss(1000, 5000, 120, .1))
keep('home', 'click', x, 200, -22)
