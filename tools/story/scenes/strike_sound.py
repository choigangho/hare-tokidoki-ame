"""산길에서 사람을 치는 장면의 소리를 만든다. 때는 Strike.gd 의 컷에 맞췄다. 천, 트렁크, 끄는 소리는 parking 의 것을 함께 쓴다.
    python3 tools/story/scenes/strike_sound.py"""
import numpy as np
from kit import *

def ring(sec, parts, rate):
    return sum(a * np.sin(2 * np.pi * f * t(sec) + f) * fall(sec, rate * (.7 + .3 * i)) for i, (f, a) in enumerate(parts))
IRON = ((612, 1.), (1475, .7), (2380, .5), (3710, .35), (5230, .2))

HIT = 26.
def muffle(x, high): return band(x, 25, high)
# 1. 부딪치기 전까지 한 줄로. 밖에서 스치고(0~6.5), 차 안에서 라디오가 터널에 묻히고, 휴대폰을 누르면 라디오가 꺼진다.
L = HIT
out = np.zeros(int(L * R))
n = int(6.5 * R)
gap = np.hypot(13 * (t(6.5) - 6.25), 3.6)
near = 3.6 / gap
song_ = radio(0, L)
out[:n] = ((noise(6.5, 700, 7000) * near ** 1.25 + .7 * noise(6.5, 90, 600) * near) + engine(6.5, 2050) * near * .8 + muffle(song_[:n], 700) * near ** .8 * 1.6 + .015 * noise(6.5, 60, 400)) * .9
rest = L - 6.5
# 눈이 감길 때마다 바깥소리가 멀어진다. 음성 메시지만 또렷하다.
awake = ramp(rest, (0, 1), (6., .9), (8.3, .45), (9.2, .40), (9.35, 1.), (10.5, .9), (13., .40), (rest, .30))
x = inside(rest, .25)
leave = ramp(rest, (0, 0), (18.55, 0), (18.75, 1), (rest, 1))
x = x * (1 - .35 * leave)
x = x * awake * .75 + muffle(x, 260) * (1 - awake) * .9
lost = ramp(rest, (0, .05), (.25, .3), (1.2, .75), (2.2, 1.), (rest, 1.))
off = ramp(rest, (0, 1), (2.88, 1), (2.93, 0), (rest, 0))
x += radio(6.5, rest, lost) * off * .75
out[n:] = x[:len(out) - n] * .62
keep('strike', 'ride', out, 78, -19)
# 2. 휴대폰을 누르는 소리
x = np.zeros(int(.12 * R)); put(x, 0, np.sin(2 * np.pi * 1250 * t(.05)) * fall(.05, 90)); put(x, .004, band(rng.normal(0, 1, int(.03 * R)), 800, 4000) * fall(.03, 200) * .5)
keep('strike', 'tap', x, 200, -26)
# 3. 부딪치고 미끄러져 선다. 끝까지 차 안에서 듣는다. 밖에서 삽이 아스팔트를 긁다 눕는다.
L = 6.4
x = np.zeros(int(L * R))
put(x, 0, np.sin(2 * np.pi * np.cumsum(ramp(.6, (0, 92), (.12, 52), (.6, 38))) / R) * fall(.6, 9) * 1.7)
put(x, 0, band(rng.normal(0, 1, int(.35 * R)), 120, 1900) * fall(.35, 17) * 1.3)
put(x, .015, ring(.5, ((318, .5), (541, .4), (905, .3)), 14) * .7)
for i in range(46):
    put(x, .02 + rng.exponential(.11), np.sin(2 * np.pi * rng.uniform(2600, 7600) * t(.08)) * fall(.08, rng.uniform(50, 110)) * rng.uniform(.02, .13))
# 앞유리와 지붕을 한 번 더 구른다.
put(x, .17, np.sin(2 * np.pi * 68 * t(.4)) * fall(.4, 13) * 1.0)
put(x, .36, np.sin(2 * np.pi * 83 * t(.3)) * fall(.3, 18) * .6)
slide = ramp(L, (0, 0), (.06, 1), (.9, .95), (1.9, .7), (2.44, .5), (2.5, 0), (L, 0))
pitch = 2 * np.pi * np.cumsum(ramp(L, (0, 910), (1.5, 800), (2.5, 640), (L, 640)) * (1 + .03 * (slow(L, 30, 4) - .5))) / R
squeal = np.sin(pitch) + .5 * np.sin(2.01 * pitch) + .3 * np.sin(2.98 * pitch)
x += muffle(slide * (.16 * squeal * (.6 + .6 * slow(L, 45, 9)) + .55 * noise(L, 350, 3200)), 1500) * .75
put(x, 1.27, np.sin(2 * np.pi * 57 * t(.4)) * fall(.4, 14) * .55)
put(x, 2.52, np.sin(2 * np.pi * 47 * t(.4)) * fall(.4, 9) * .5)
scrape = np.zeros(int(L * R))
long = 2.9
put(scrape, .68, noise(long, 1900, 6800) * np.exp(-t(long) * 1.5) * (.5 + .7 * slow(long, 28, 6)) * .5)
for k in range(9):
    put(scrape, .70 + k * .285, ring(.7, IRON, 9) * np.exp(-k * .285 * 1.7) * .42)
put(scrape, 3.7, ring(.9, IRON, 6) * .16)
keep('strike', 'hit', x + muffle(scrape, 2600) * .7, 60, -10)
# 와이퍼: 피가 묻어 뻑뻑하게 갔다가 돌아온다.
L = 1.9
x = np.zeros(int(L * R))
for at, up in ((0., 1), (.80, -1)):
    long = .72
    f = ramp(long, (0, 300), (.5, 380 + 60 * up), (long, 250)) * (1 + .05 * slow(long, 40, 5))
    rub = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * .10 + noise(long, 300, 2200) * .9
    put(x, at, band(rub, 200, 2400) * np.interp(t(long), (0, .08, .6, long), (0, 1, .7, 0)) * (.5 + .7 * slow(long, 18, 3)))
    put(x, at + .72, np.sin(2 * np.pi * 95 * t(.12)) * fall(.12, 40) * .5)
keep('strike', 'wiper', x, 90, -20)
# 4. 멈춘 차의 낮은 엔진. 안과 밖
def idle(sec): return engine(sec, 760 * (1 + .012 * (slow(sec, 3, 7) - .5)))
keep('strike', 'idle_in', band(idle(15.4), 25, 240) + .05 * noise(15.4, 50, 300), 45, -26)
# 차를 돌리기 직전까지
x = idle(64.4) * .5 + .05 * noise(64.4, 200, 1200) * (.8 + .3 * slow(64.4, 6, 2))
keep('strike', 'idle', x, 45, -26)
# 7. 삽을 짐칸에 놓는다.
x = ring(.8, IRON, 10) * .4
put(x, .10, ring(.6, IRON, 13) * .25)
put(x, .02, np.sin(2 * np.pi * 110 * t(.3)) * fall(.3, 22) * .7)
keep('strike', 'shovel', x, 90, -18)
# 8. 바닥의 삽을 집어 든다.
x = noise(.9, 1900, 6400) * np.interp(t(.9), (0, .05, .3, .9), (0, 1, .15, 0)) * .5
put(x, .04, ring(.8, IRON, 8) * .22)
keep('strike', 'pick', x, 90, -20)
# 9. 작은 병에서 차를 붓는다. 세면대 물 녹음을 얇게 깎고, 병이 꿀럭이는 만큼 흔든다.
L = 8.2
w = recorded('basin')
x = band(np.resize(w, int(L * R)), 700, 7000) * ramp(L, (0, 0), (.1, 1), (4.5, .8), (5.9, .15), (6.0, 0), (L, 0)) * (.55 + .45 * np.sin(2 * np.pi * np.cumsum(ramp(L, (0, 6), (5.5, 3.2), (L, 3))) / R))
for k, at in enumerate((6.3, 6.55, 6.95, 7.5)):
    put(x, at, recorded(f'drip_{k}')[:int(.4 * R)] * .5)
keep('strike', 'pour', x, 200, -24)
# 10. 좁은 길에서 차를 돌린다. 때는 Strike.gd 의 ROUND. 13초에 터널로 들어가 울리며 멀어진다.
L = 16.
rpm = ramp(L, (0, 760), (.8, 900), (2., 1500), (3.5, 800), (4.3, 820), (5.5, 1400), (6.8, 800), (7.6, 850), (9., 1700), (10.6, 1500), (11.2, 2300), (13., 2700), (L, 2500))
far = ramp(L, (0, .55), (9., .7), (10.5, .75), (11.6, .5), (13.2, .28), (L, .10))
base = engine(L, rpm) * .9 + .5 * noise(L, 200, 2600) * ramp(L, (0, 0), (.8, .1), (2.2, .5), (3.6, 0), (4.3, 0), (5.6, .5), (6.9, 0), (7.6, 0), (9, .6), (L, 1.))
k = ramp(L, (0, 0), (12.6, 0), (13.4, 1), (L, 1))
x = base * far * (1 - .5 * k) + cave(base * far * k, 2.4, 1.2)
for at in (3.6, 6.95):
    put(x, at, np.sin(2 * np.pi * 70 * t(.2)) * fall(.2, 24) * .3)
x *= ramp(L, (0, 0), (.05, 1), (L - .8, .8), (L, 0))
keep('strike', 'turn', x, 60, -20)
print('소리', len(list((SCENES / 'strike/sound').glob('*.ogg'))), '개')
