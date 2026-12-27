"""땅속 신사의 소리. 그의 숨은 20초쯤부터 얕아지고 노인이 앉을 때(33.6초) 멎는다.
    python3 tools/story/scenes/shrine_sound.py"""
from kit import *

def puff(sec, low, high, a, up=.4):
    return noise(sec, low, high) * np.interp(t(sec), (0, sec * up, sec), (0, a, 0))
L = 32
x = noise(L, 45, 180) * .5 + .04 * noise(L, 300, 1200)
for k in range(9):
    at = 2 + k * 3.3 + rng.uniform(-1, 1)
    f = rng.uniform(700, 1000)
    put(x, at, np.sin(2 * np.pi * np.cumsum(f * (1 + t(.1))) / R) * fall(.1, 42) * .10)
save('shrine', 'den', cave(x, 1.6, .5), .20)
# 가까운 숨. 코로 들이쉬고 입으로 내쉰다.
L = 84
x = np.zeros(int(L * R)); at = .6
while at < 33.:
    deep = np.interp(at, (0, 13, 14.5, 17, 24, 33), (.7, .7, 1.3, 1., .7, .35))
    put(x, at, puff(1.0, 900, 3800, deep * .55)); put(x, at + 1.15, puff(1.3, 350, 1900, deep * .8, .25))
    if 14 < at < 18: put(x, at + .5, puff(.18, 1200, 4500, 1.1))
    at += np.interp(at, (0, 14, 18, 33), (2.68, 1.9, 2.1, 3.0))
# 참는 동안에는 새어 나오는 숨 몇 번뿐이다.
for at in (44.2, 51., 57.2, 63.8, 69.6): put(x, at, puff(.7, 900, 3600, .16)); put(x, at + .9, puff(.8, 400, 1700, .16))
save('shrine', 'breath', x, .5)
x = puff(1.6, 700, 4200, 1.3, .3); y = np.zeros(int(4.6 * R)); put(y, 0, puff(.9, 350, 2400, 1.5, .12)); put(y, .8, x); put(y, 2.2, puff(1.0, 350, 2000, 1.2, .2)); put(y, 3.1, puff(.9, 800, 4200, 1.2))
save('shrine', 'burst', y, .72)
save('shrine', 'pull', noise(2.4, 200, 2200) * (.3 + slow(2.4, 6, 4)) * np.interp(t(2.4), (0, .2, 2.1, 2.4), (0, 1, .9, 0)), .35)
thud = lambda f, r, sec=.6: np.sin(2 * np.pi * f * t(sec)) * fall(sec, r) + noise(sec, 120, 1100) * fall(sec, r * 1.6)
save('shrine', 'drop', cave(thud(62, 13), 1., .4), .5)
save('shrine', 'shoe', cave(thud(170, 40, .3), .8, .4), .3)
for k in range(2):
    x = np.zeros(int(1. * R)); put(x, 0, noise(.35, 900, 6500) * fall(.35, 13) * 1.2); put(x, 0, np.sin(2 * np.pi * (830 + 90 * k) * t(.4)) * fall(.4, 22) * .10); put(x, .30, noise(.5, 300, 2600) * np.interp(t(.5), (0, .2, .5), (0, .35, 0)))
    save('shrine', f'stab{k}', cave(x, 1.1, .3), .5)
    x = np.zeros(int(1.1 * R)); put(x, 0, thud(80 + 9 * k, 18, .5) * .8)
    for _ in range(26): put(x, rng.exponential(.12), noise(.05, 500, 3600) * fall(.05, 80) * rng.uniform(.2, .9))
    save('shrine', f'soil{k}', cave(x, 1.1, .35), .5)
save('shrine', 'pat', cave(thud(95, 24, .5), 1., .35), .5)
save('shrine', 'clap', cave(band(rng.normal(0, 1, int(1.2 * R)), 600, 5200) * fall(1.2, 70), 1.9, .9), .7)
x = np.zeros(int(1.2 * R)); put(x, 0, np.sin(2 * np.pi * 210 * t(.2)) * fall(.2, 40) + noise(.2, 800, 5000) * fall(.2, 70))
save('shrine', 'off', cave(x, 1.4, .5), .5)
