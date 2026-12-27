"""밤 운전 장면의 소리를 만든다. 녹음 없이 계산으로만 만들어 출처 표시가 필요 없다. 때는 Drive.gd 의 컷에 맞췄다.
    python3 tools/story/scenes/drive_sound.py"""
import numpy as np
from kit import *

# 1. 젖은 산길을 올라와 곁을 스쳐 간다. 4.9초에 가장 가깝다.
L = 6.6
gap = np.hypot(13 * (t(L) - 4.95), 3.6)
near = 3.6 / gap
hiss = noise(L, 700, 7000) * near ** 1.25 + .7 * noise(L, 90, 600) * near
hum = engine(L, 2050 * (1 + .036 * -np.tanh((t(L) - 4.95) * 3))) * near * .8
save('drive', 'pass', hiss + hum + .015 * noise(L, 60, 400), .75)
# 2. 차 안. 3.08초에 터널로 들어간다.
save('drive', 'cabin', inside(9.5, 3.08), .62)
# 3. 인도에서 듣는다. 1.27초에 곁을 지나고 차 소리가 굴 속으로 멀어지고 등의 웅 소리와 물방울만 남는다.
L = 3.3
far = 1 / (1 + np.abs(13 * (t(L) - 1.27)) / 7)
x = cave((noise(L, 90, 1800) + .5 * engine(L, 2050)) * far ** 1.2, 2.6, 1.3)
x += .020 * sum(a * np.sin(2 * np.pi * f * t(L)) for f, a in ((100, 1), (200, .5), (300, .25), (700, .06)))
for at, f in ((2.7, 1500),):
    drop = np.zeros(int(1.2 * R)); put(drop, 0, np.sin(2 * np.pi * f * t(.07) * (1 + 5 * t(.07))) * fall(.07, 60) * .10)
    put(x, at, cave(drop, 1.1, .8))
save('drive', 'left', x, .70)
# 4. 차 뒤를 따라간다. 2.6초에 굴을 벗어나 소리가 훅 트인다.
L = 5.5
k = ramp(L, (0, 1), (2.45, 1), (2.75, 0), (L, 0))
base = noise(L, 60, 500) + .5 * noise(L, 500, 4000) + .7 * engine(L, 2050)
save('drive', 'chase', k * cave(base, 1.8, 1.0) + (1 - k) * (.45 * base + .5 * noise(L, 1200, 7000)), .62)
# 5. 다시 차 안. 짐칸에서 무언가 한 번 구른다.
x = inside(5.0, 9.) * .8
save('drive', 'dark', x, .42)
x = np.zeros(int(1.2 * R))
for at, a in ((0, 1.), (.17, .42), (.52, .18)):
    put(x, at, a * (np.sin(2 * np.pi * 64 * t(.35)) * fall(.35, 15) + .5 * band(rng.normal(0, 1, int(.35 * R)), 70, 420) * fall(.35, 22)))
save('drive', 'trunk', x, .85)
# 6. 갓길에 선다: 다가오는 바퀴, 자갈, 손잡이, 시동을 끈 뒤 식는 쇠
L = 11.5
speed = np.clip(1 - t(L) / 5.6, 0, 1)
x = noise(L, 500, 5000) * speed ** 1.4 * ramp(L, (0, .16), (4, .6), (5.6, .5), (L, .5))
idle = engine(L, ramp(L, (0, 1900), (4.5, 850), (7.05, 830), (7.35, 200), (L, 200)))
x += .42 * idle * ramp(L, (0, .25), (4.5, .9), (7.05, .9), (7.35, 0), (L, 0))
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
