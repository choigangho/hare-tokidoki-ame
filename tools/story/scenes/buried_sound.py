"""구덩이에서 올려다보는 끝 장면의 소리.
    python3 tools/story/scenes/buried_sound.py"""
from kit import *

def puff(sec, low, high, a, up=.4):
    return noise(sec, low, high) * np.interp(t(sec), (0, sec * up, sec), (0, a, 0))
# 19.4초에 화면과 함께 뚝 끊긴다.
L = 19.4
x = noise(L, 45, 180) * .5 + .04 * noise(L, 300, 1200)
save('buried', 'den', x * np.interp(t(L), (0, 1, L - .004, L), (0, 1, 1, 0)), .2)
# 울음 끝의 떨리는 숨. 16초에 말을 듣고 멎는다.
x = np.zeros(int(17 * R)); at = 0.
while at < 14.4:
    a = np.interp(at, (0, 14), (1., .55))
    for k in range(3): put(x, at + k * .24, puff(.24, 900, 3600, .5 * a))
    put(x, at + .95, puff(1.3, 350, 1800, .7 * a, .2))
    at += 2.7
save('buried', 'cry', x, .5)
# 흙 속. 0초는 까매지고 5초 뒤. 숨이 갇혀서 둔하고 가깝다.
L = 37.2; END = 37.15
x = np.zeros(int(L * R))
dull = lambda sig, high: band(sig, 30, high)
at = 0.
put(x, at, puff(.9, 250, 2600, 1.3, .55))
for at, a, gap in ((1.5, .8, .9), (3.6, .9, .8), (5.5, 1., .7), (7.2, 1., .6), (8.7, 1.1, .5), (10., 1.1, .5), (11.3, 1.1, .5), (12.5, 1.2, .45), (13.7, 1.2, .45), (14.8, 1.2, .45)):
    put(x, at, puff(gap, 700, 2800, a * .8)); put(x, at + gap, puff(gap * 1.1, 200, 1300, a, .2))
# 위에서 흙이 얹힌다. 갈수록 둔하고 멀다.
up = np.zeros(int(L * R))
for k in range(8):
    at = 2.6 + k * 1.75; high = np.interp(k, (0, 7), (900, 170))
    s = np.sin(2 * np.pi * 58 * t(.6)) * fall(.6, 12) * 1.1 + noise(.6, 60, 2000) * fall(.6, 8)
    put(up, at, dull(s, high) * np.interp(k, (0, 7), (1.2, .8)))
# 손뼉 두 번, 멀어지는 발소리
for at in (19.6, 20.8): put(up, at, dull(noise(.3, 60, 900) * fall(.3, 26), 420) * .9)
for k in range(7): put(up, 23. + k * .72, dull(np.sin(2 * np.pi * 70 * t(.3)) * fall(.3, 26), 200) * .42 * .84 ** k)
# 16.2초에 크게 들이쉬고 참는다. 심장만 들린다.
put(x, 16.2, puff(1.3, 500, 3200, 1.6, .7))
at = 17.8
while at < 35.2:
    a = np.interp(at, (17.8, 24, 35), (.12, .3, .75))
    for d, b in ((0, 1.), (.17, .6)): put(x, at + d, np.sin(2 * np.pi * 47 * t(.22)) * fall(.22, 17) * a * b)
    at += np.interp(at, (17.8, 35), (.92, .55))
for at in (30.4, 32.6, 34.1, 35.1): put(x, at, puff(.16, 200, 1100, .45, .2))
# 못 참고 들이쉬는 숨. 한가운데서 끊긴다.
put(x, 36.05, puff(2.2, 450, 3800, 2.2, .62))
x = x + up
save('buried', 'under', x * (t(L)[:len(x)] < END), .7)
