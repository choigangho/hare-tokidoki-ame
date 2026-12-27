"""산길에서 사람을 치는 장면의 소리를 만든다. 때는 Strike.gd 의 컷에 맞췄다. 천, 트렁크, 끄는 소리는 parking 의 것을 함께 쓴다.
    python3 tools/story/scenes/strike_sound.py"""
import numpy as np
from kit import *

def ring(sec, parts, rate):
    return sum(a * np.sin(2 * np.pi * f * t(sec) + f) * fall(sec, rate * (.7 + .3 * i)) for i, (f, a) in enumerate(parts))
IRON = ((612, 1.), (1475, .7), (2380, .5), (3710, .35), (5230, .2))

# 1. 다가와 4.6초에 곁을 스친다.
L = 6.05
gap = np.hypot(13 * (t(L) - 4.6), 3.8)
near = 3.8 / gap
hiss = noise(L, 700, 7000) * near ** 1.25 + .7 * noise(L, 90, 600) * near
save('strike', 'come', hiss + engine(L, 2050 * (1 - .036 * np.tanh((t(L) - 4.6) * 3))) * near * .8 + .015 * noise(L, 60, 400), .72)
# 2. 차 안. 눈이 감길 때마다 소리가 멀어진다. 부딪치기 직전에 뚝 돌아온다.
L = 10.85
awake = ramp(L, (0, 1), (2.0, .9), (4.0, .45), (4.45, .42), (4.6, 1.), (7, .9), (8.6, .40), (10.4, .34), (10.55, 1.), (L, 1.))
x = inside(L, 99.)
save('strike', 'doze', x * awake * .75 + band(x, 30, 260) * (1 - awake) * .8, .55)
# 3. 부딪치고 미끄러져 선다. 0.67초부터는 차 밖에서 듣는다.
L = 5.8
x = np.zeros(int(L * R))
put(x, 0, np.sin(2 * np.pi * np.cumsum(ramp(.6, (0, 92), (.12, 52), (.6, 38))) / R) * fall(.6, 9) * 1.5)
put(x, 0, band(rng.normal(0, 1, int(.35 * R)), 120, 1900) * fall(.35, 17) * 1.3)
put(x, .015, ring(.5, ((318, .5), (541, .4), (905, .3)), 14) * .7)
for i in range(46):
    at = .02 + rng.exponential(.11)
    f = rng.uniform(2600, 7600)
    put(x, at, np.sin(2 * np.pi * f * t(.08)) * fall(.08, rng.uniform(50, 110)) * rng.uniform(.02, .13))
put(x, .17, np.sin(2 * np.pi * 68 * t(.4)) * fall(.4, 13) * .7)
slide = ramp(L, (0, 0), (.06, 1), (.9, .95), (1.9, .7), (2.44, .5), (2.5, 0), (L, 0))
pitch = 2 * np.pi * np.cumsum(ramp(L, (0, 910), (1.5, 800), (2.5, 640), (L, 640)) * (1 + .03 * (slow(L, 30, 4) - .5))) / R
squeal = np.sin(pitch) + .5 * np.sin(2.01 * pitch) + .3 * np.sin(2.98 * pitch)
x += slide * (.16 * squeal * (.6 + .6 * slow(L, 45, 9)) + .55 * noise(L, 350, 3200)) * ramp(L, (0, .55), (.66, .55), (.68, 1), (L, 1))
put(x, 2.52, np.sin(2 * np.pi * 47 * t(.4)) * fall(.4, 9) * .5)
# 삽이 아스팔트를 긁으며 튀다 눕는다.
scrape = np.zeros(int(L * R))
long = 2.6
put(scrape, .68, noise(long, 1900, 6800) * np.exp(-t(long) * 1.7) * (.5 + .7 * slow(long, 28, 6)) * .5)
for k in range(8):
    a = np.exp(-k * .285 * 1.9)
    put(scrape, .70 + k * .285, ring(.7, IRON, 9) * a * .42)
put(scrape, 3.3, ring(.9, IRON, 7) * .10)
save('strike', 'hit', x + scrape, .95)
# 4. 멈춘 차의 낮은 엔진. 안과 밖
def idle(sec): return engine(sec, 760 * (1 + .012 * (slow(sec, 3, 7) - .5)))
save('strike', 'idle_in', band(idle(7.8), 25, 240) + .05 * noise(7.8, 50, 300), .22)
x = idle(76.) * .5 + .10 * noise(76., 300, 2600) * (.8 + .3 * slow(76., 6, 2))
save('strike', 'idle', x, .24)
# 5. 손에 대고 내쉬는 숨
save('strike', 'breath', noise(1.1, 500, 2400) * np.interp(t(1.1), (0, .25, .6, 1.1), (0, 1, .7, 0)), .30)
# 6. 한 번 당길 때마다 옷과 뒤꿈치가 젖은 아스팔트에 끌린다.
x = noise(.85, 260, 2800) * (.5 + .8 * slow(.85, 34, 12)) * np.interp(t(.85), (0, .12, .5, .85), (0, 1, .7, 0))
save('strike', 'pull', x + .5 * noise(.85, 70, 260) * np.interp(t(.85), (0, .1, .4, .85), (0, 1, .4, 0)), .42)
# 7. 삽을 짐칸에 놓는다.
x = ring(.8, IRON, 10) * .4
put(x, .10, ring(.6, IRON, 13) * .25)
put(x, .02, np.sin(2 * np.pi * 110 * t(.3)) * fall(.3, 22) * .7)
save('strike', 'shovel', x, .60)
# 8. 바닥의 삽을 집어 든다.
x = noise(.9, 1900, 6400) * np.interp(t(.9), (0, .05, .3, .9), (0, 1, .15, 0)) * .5
put(x, .04, ring(.8, IRON, 8) * .22)
save('strike', 'pick', x, .40)
print('소리', len(list((SCENES / 'strike/sound').glob('*.ogg'))), '개')
