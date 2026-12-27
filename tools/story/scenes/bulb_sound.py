"""구근 심는 정원의 소리. 먼 물놀이와 바다, 가까운 새. 흙과 토닥임은 소리 창고의 것을 쓴다.
    python3 tools/story/scenes/bulb_sound.py"""
import numpy as np
from kit import *

L = 30
x = band(np.resize(recorded('bed_pool'), L * R), 200, 1500) * .5 + np.resize(recorded('bed_sea'), L * R) * .35 + noise(L, 300, 2400) * .03 * (.3 + slow(L, .5, 4))
for at in (2.2, 2.5, 7.4, 13.6, 13.9, 14.2, 21.8, 26.3, 26.6):
    f = np.interp(t(.13), (0, .05, .13), (3600, 4600, 3900))
    put(x, at, np.sin(2 * np.pi * np.cumsum(f) / R) * np.interp(t(.13), (0, .03, .13), (0, 1, 0)) * .035)
keep('bulb', 'garden', x * ramp(L, (0, 0), (.5, 1), (L - .5, 1), (L, 0)), 120, -26)
