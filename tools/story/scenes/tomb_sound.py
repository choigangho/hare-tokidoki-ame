"""2시 14분의 소리. 때는 Tomb.gd 와 같다. 코 고는 소리와 시계가 흙보다 먼저 있고, 흙이 창을 덮은 뒤에도 그대로 남는다.
    python3 tools/story/scenes/tomb_sound.py"""
from kit import *

L, EARTH, FULL, OUT = 47., 14.5, 27., 42.5
# 방. 창밖 벌레 소리는 흙에 덮이며 먹먹해진다.
out = np.resize(recorded('bed_woods'), int(L * R))
dull = band(out, 40, 300)
k = ramp(L, (0, 0), (EARTH, 0), (EARTH + 4, .6), (FULL, 1), (L, 1))
x = out * (1 - k) + dull * k * ramp(L, (0, .5), (FULL, .5), (FULL + .6, 0), (L, 0))
tick = np.zeros(int(L * R))
for i in range(int(L)):
    y = band(rng.normal(0, 1, int(.05 * R)), 1500, 5200) * fall(.05, 160) * (.9 if i % 2 else .7)
    put(tick, i + .3, y / np.abs(y).max() * .16)
# 코 고는 할아버지. 날숨 녹음을 낮추고 목젖이 떠는 만큼 끊는다.
snore = np.zeros(int(L * R)); at, i = 1.4, 0
while at < OUT - 2.5:
    y = np.interp(np.arange(0, len(recorded('breath_dead')), .72), np.arange(len(recorded('breath_dead'))), recorded('breath_dead'))
    n = np.arange(len(y)) / R
    y = band(y, 70, 900) * (.35 + .65 * np.clip(np.sin(2 * np.pi * (27 - 3 * n) * n), 0, 1)) * np.sin(np.pi * np.clip(n / n[-1], 0, 1)) ** .7
    put(snore, at, y * (1. if i % 3 else .75)); at += 4.3 + .4 * (i % 2); i += 1
keep('tomb', 'room', x * .5 * ramp(L, (0, 0), (1.5, 1), (L, 1)) + tick + snore * .9, 50, -27, 14)

# 흙. 멀리서 낮게 오고, 벽을 한 번 치고, 창을 긁으며 차오른다. 다 차면 뚝 끊긴다.
L = FULL - EARTH + 2.6
x = noise(L, 24, 90) * ramp(L, (0, 0), (1.1, .9), (2.4, 1.3), (7, .6), (L - 1.4, .35), (L - 1.2, 0), (L, 0))
hit = band(recorded('fall_2'), 40, 500)
put(x, 1.2, hit * 1.6)
pour = np.concatenate([recorded('soil_pour')] * 3)
n = len(x) - int(1.3 * R); pour = np.resize(pour, n)
put(x, 1.3, pour * np.interp(np.arange(n) / R, (0, .4, 3, L - 2.8, L - 2.6, L), (0, 1.2, .8, .7, 0, 0)))
# 선반과 그릇, 창틀이 떤다.
for i in range(26):
    at = 1.1 + i * .16 + .03 * (i % 3)
    put(x, at, band(recorded(f'wood_knock_{i % 6}'), 500, 6000) * .16 * np.exp(-i * .08))
for at, name in ((3.2, 'creak_2'), (6.1, 'creak_5'), (9.6, 'wood_crack_1')): put(x, at, recorded(name) * .5)
keep('tomb', 'earth', x, 28, -14, 12)
x = np.zeros(int(.4 * R)); put(x, 0, noise(.03, 1500, 7000) * fall(.03, 180)); put(x, .02, np.sin(2 * np.pi * 2400 * t(.2)) * fall(.2, 40) * .2)
keep('tomb', 'click', x, 300, -26, 14)
