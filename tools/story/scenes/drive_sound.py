"""밤 운전 장면의 소리를 만든다. 녹음 없이 계산으로만 만들어 출처 표시가 필요 없다. 때는 Drive.gd 의 컷에 맞췄다.
    python3 tools/story/scenes/drive_sound.py"""
import numpy as np
from kit import *

# 1. 갓길에 들어설 때까지 한 줄로: 차 안(0~5.5), 인도(5.5~8.8), 차 안(8.8~18.2, 17.3초에 굴을 나온다), 차 뒤(18.2~20.5)
L = 20.5
OUT = 17.3
AGAIN = 34.
k = ramp(L, (0, 1), (OUT - .06, 1), (OUT + .15, 0), (L, 0))
base = noise(L, 40, 220) * (.9 + .3 * slow(L, 2, 5)) + .22 * noise(L, 220, 1100) + .42 * engine(L, 2050)
cabin = base + k * (cave(noise(L, 120, 900), 1.4, .8) * .5 + .10 * noise(L, 900, 3500))
knock = lambda a: np.sin(2 * np.pi * 58 * t(.16)) * fall(.16, 32) * a + band(rng.normal(0, 1, int(.16 * R)), 90, 700) * fall(.16, 60) * a * .5
at = .3
while at < OUT:
    put(cabin, at, knock(.40)); put(cabin, at + .20, knock(.40)); at += 10.5 / 13
# 굴에서는 잡음뿐이다가 나오자마자 같은 노래로 돌아온다.
noisy = ramp(L, (0, 1), (OUT - 1.2, 1), (OUT - .3, .85), (OUT + .1, .12), (OUT + .8, .04), (L, .04))
tune = radio(AGAIN, L, noisy)
cabin = cabin * .8 + tune * ramp(L, (0, .28), (OUT - .4, .28), (OUT + .1, .85), (L, .85))
far = 1 / (1 + np.abs(13 * (t(L) - 5.5 - 1.27)) / 7)
walk = cave((noise(L, 90, 1800) + .5 * engine(L, 2050)) * far ** 1.2, 2.6, 1.3) + .020 * sum(a * np.sin(2 * np.pi * f * t(L)) for f, a in ((100, 1), (200, .5), (300, .25), (700, .06)))
drop = np.zeros(int(1.2 * R)); put(drop, 0, np.sin(2 * np.pi * 1500 * t(.07) * (1 + 5 * t(.07))) * fall(.07, 60) * .10)
put(walk, 5.5 + 2.7, cave(drop, 1.1, .8))
behind = .45 * (noise(L, 60, 500) + .5 * noise(L, 500, 4000) + .7 * engine(L, 2050)) + .5 * noise(L, 1200, 7000) + band(tune, 60, 900) * .9
def between(a, b): return ramp(L, (0, float(a == 0)), (max(a - .03, 0), float(a == 0)), (a + .03, 1), (b - .03, 1), (min(b + .03, L), float(b == L)), (L, float(b == L)))
save('drive', 'ride', cabin * (between(0, 5.5) + between(8.8, OUT + .9)) + walk * between(5.5, 8.8) * 1.1 + behind * between(OUT + .9, L) * .8, .66)
# 2. 쿵, 쿵. 짐칸 안에서 두 번 두드린다.
x = np.zeros(int(1.5 * R))
for at, a in ((0, 1.), (.62, .92)):
    put(x, at, a * (np.sin(2 * np.pi * 61 * t(.4)) * fall(.4, 15) + .6 * band(rng.normal(0, 1, int(.4 * R)), 70, 420) * fall(.4, 24) + .10 * np.sin(2 * np.pi * 214 * t(.4)) * fall(.4, 18)))
save('drive', 'trunk', x, .90)
# 6. 갓길에 선다: 다가오는 바퀴, 자갈, 손잡이, 시동을 끈 뒤 식는 쇠
L = 13.9
speed = np.clip(1 - t(L) / 5.6, 0, 1)
x = noise(L, 500, 5000) * speed ** 1.4 * ramp(L, (0, .16), (4, .6), (5.6, .5), (L, .5))
idle = engine(L, ramp(L, (0, 1900), (4.5, 850), (7.05, 830), (7.35, 200), (L, 200)))
x += .42 * idle * ramp(L, (0, .25), (4.5, .9), (7.05, .9), (7.35, 0), (L, 0))
# 시동을 끄면 라디오도 함께 끊긴다.
x += band(radio(AGAIN + 20.5, L, .04), 60, 1000) * ramp(L, (0, .10), (5.6, .34), (7.12, .34), (7.16, 0), (L, 0))
grit = np.zeros(int(L * R))
for at in np.sort(rng.uniform(2.3, 5.65, 520)):
    a = rng.uniform(.05, .5) * (.35 + .65 * np.clip(1 - at / 5.8, 0, 1) * 1.6)
    put(grit, at, band(rng.normal(0, 1, int(.02 * R)), rng.uniform(500, 1500), rng.uniform(2600, 7000)) * fall(.02, 220) * a)
x += grit * .9
for i in range(6):
    put(x, 6.15 + i * .055, band(rng.normal(0, 1, int(.03 * R)), 900, 5200) * fall(.03, 170) * .5)
put(x, 7.05, np.sin(2 * np.pi * 95 * t(.2)) * fall(.2, 25) * .4)
for at, f in ((8.1, 2900), (8.75, 3400), (9.7, 2700), (10.9, 3150)):
    put(x, at, np.sin(2 * np.pi * f * t(.05)) * fall(.05, 120) * .07)
x += .030 * noise(L, 60, 500) * (.6 + .6 * slow(L, .5, 8))
save('drive', 'stop', x, .66)
print('소리', len(list((SCENES / 'drive/sound').glob('*.ogg'))), '개')
