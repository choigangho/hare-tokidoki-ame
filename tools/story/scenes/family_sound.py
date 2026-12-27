"""가족과 가는 낮의 소리. 때는 Family.gd 의 컷에 맞췄다. 노래는 첫날 밤 라디오와 같은 가락이다.
    python3 tools/story/scenes/family_sound.py"""
import numpy as np
from kit import *

# 1. 갓길에 닿을 때까지 한 줄로. 굴에 들어가면(10.5초) 라디오가 잡음에 묻히고 다들 숨을 참는다.
# 굴을 나오면(29초) 첫날 밤과 똑같은 마디에서 노래가 돌아오고, 아내가 끈다(31.3초).
L = 39.
IN, OUT, OFF, BEHIND = 10.54, 29., 31.3, 33.6
k = ramp(L, (0, 0), (IN - .05, 0), (IN + .12, 1), (OUT - .06, 1), (OUT + .15, 0), (L, 0))
base = noise(L, 40, 220) * (.8 + .3 * slow(L, 2, 5)) + .20 * noise(L, 220, 1100) + .36 * engine(L, 2050)
x = base + k * (cave(noise(L, 120, 900), 1.4, .8) * .42 + .08 * noise(L, 900, 3500))
knock = lambda a: np.sin(2 * np.pi * 58 * t(.16)) * fall(.16, 32) * a + band(rng.normal(0, 1, int(.16 * R)), 90, 700) * fall(.16, 60) * a * .5
at = IN
while at < OUT:
    put(x, at, knock(.36)); put(x, at + .20, knock(.36)); at += 10.5 / 13
# 신발이 나온 뒤로는 바퀴 소리도 한 겹 멀어진다.
x *= ramp(L, (0, 1), (15.6, 1), (17., .55), (OUT - .1, .55), (OUT + .1, .9), (L, .9))
x = x * .62 + radio(0., L, ramp(L, (0, .03), (IN, .05), (IN + 1.2, .9), (L, 1))) * ramp(L, (0, .95), (IN, .95), (IN + 1.4, .22), (13.5, .05), (15.5, 0), (L, 0))
back = radio(34. + 17.3 - OUT, L, ramp(L, (0, 1), (OUT - .3, .85), (OUT + .1, .12), (OUT + .8, .03), (L, .03)))
x += back * ramp(L, (0, 0), (OUT - 1., 0), (OUT - .3, .2), (OUT + .1, 1.), (OFF, 1.), (OFF + .02, 0), (L, 0))
put(x, OFF, band(rng.normal(0, 1, int(.03 * R)), 900, 5200) * fall(.03, 170) * .7)
out = .45 * (noise(L, 60, 500) + .5 * noise(L, 500, 4000) + .7 * engine(L, 2000)) + .4 * noise(L, 1200, 7000)
inn = ramp(L, (0, 1), (BEHIND - .02, 1), (BEHIND + .02, 0), (L, 0))
keep('family', 'ride', x * inn + out * (1 - inn) * .42, 78, -19)
# 2. 갓길. 다가오다 발을 한 번 떼고, 다시 밟고 지나간다. 멀어진 뒤에는 바람과 새 한 마리, 끈이 우는 소리
L = 12.6
s = 450 + 12 * t(L) - 9 * (lambda q: q * q * (3 - 2 * q))(np.clip((t(L) - .3) / 3, 0, 1))
near = 2.6 / np.hypot(s - 486, 2.6)
pull = ramp(L, (0, 1), (.3, 1), (1.4, .1), (2.4, .1), (3.6, 1.2), (6, .9), (L, .9))
x = (noise(L, 700, 7000) * near ** 1.2 + .7 * noise(L, 90, 600) * near + engine(L, ramp(L, (0, 1950), (1.8, 1450), (4.2, 2150), (L, 1950))) * near * .8 * pull) * .9
x += noise(L, 250, 1600) * .05 * (.4 + slow(L, .6, 4))
for at in (7.2, 7.52, 9.9, 10.21, 10.5):
    f = np.interp(t(.16), (0, .06, .16), (3300, 4300, 3500))
    put(x, at, np.sin(2 * np.pi * np.cumsum(f) / R) * np.interp(t(.16), (0, .03, .16), (0, 1, 0)) * .030)
flap = noise(L, 900, 5000) * np.clip(slow(L, 17, 12) - .62, 0, 1) * np.clip(slow(L, .8, 13) - .3, 0, 1)
x += flap * ramp(L, (0, 0), (5, 0), (6.5, .5), (L, .5))
keep('family', 'bay', x, 75, -17)
