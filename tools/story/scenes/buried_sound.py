"""끝 장면의 소리. 까만 동안은 이것만으로 끌고 간다. 때는 Buried.gd 와 같다.
    python3 tools/story/scenes/buried_sound.py"""
from kit import *

LAST, CUT = 31., 48.
near = lambda name, much, high: band(recorded(name), 60, high) * much
def one(x, at, k, way, much, high=9000, stretch=1.):
    y = near(f'breath_{way}_{k % (5 if way == "in" else 6)}', much, high)
    if stretch != 1.: y = np.interp(np.arange(0, len(y), 1 / stretch), np.arange(len(y)), y)
    put(x, at, y); return len(y) / R

# 판자 밑. 두드리기 전에 이것까지 멎는다.
x = np.resize(recorded('bed_deep'), int(46 * R))
keep('buried', 'den', x * ramp(46, (0, 0), (1.5, 1), (41, 1), (43.5, 0), (46, 0)), 60, -36)

# 불빛이 있는 동안: 내 숨은 가깝고 가쁘다. 말을 주고받는 동안에는 낮춘다.
L = LAST - .2
x = np.zeros(int(L * R)); at, k = .4, 0
while at < L - 1.4:
    calm = float(np.interp(at, (0, 6, 10, 18, 27, 31), (.3, .2, .1, .75, .8, .6)))
    much = np.interp(calm, (0, 1), (1.1, .42))
    at += max(one(x, at, k, 'in', much), .5) + .12 + .3 * calm
    at += max(one(x, at, k + 2, 'out', much), .5) + .25 + 1.2 * calm
    k += 1
# 아들이 크게 들이마신다. 그 뒤로 내쉬는 소리가 없다.
put(x, 27.9, near('breath_in_3', 1.5, 9000))
keep('buried', 'breath', x, 110, -19, 12)

# 까맣다. 아내의 숨은 점점 뜸하고 길어지다 멎는다. 내 숨은 그것을 들으려고 참는다.
L = CUT - LAST - .6
x = np.zeros(int(L * R))
for i, (at, gap, much, long) in enumerate(((.6, .75, .62, 1.), (3., .85, .58, 1.1), (5.7, 1., .52, 1.25), (8.9, 1.2, .42, 1.5))):
    one(x, at, i, 'in', much * .8, 3400, long); one(x, at + gap, i + 3, 'out', much, 3000, long)
for i, (at, much) in enumerate(((1.9, .7), (4.5, .55), (7.4, .4))):
    one(x, at, i + 1, 'in', much, 9000); one(x, at + .55, i, 'out', much, 9000)
# 다 멎은 뒤의 내 숨 하나
one(x, 14.2, 4, 'in', .8)
keep('buried', 'last', x, 110, -20, 12)

# 위에 얹히는 흙. 판자를 때리고 부스러기가 구른다.
for i, (a, b) in enumerate((('soil_fall_1', 'wood_knock_1'), ('soil_fall_4', 'wood_knock_4'))):
    x = np.zeros(int(1.8 * R)); put(x, 0, recorded(a)); put(x, .01, band(recorded(b), 60, 700) * .7); put(x, .5, recorded('crumbs_%d' % (i + 1)) * .4)
    keep('buried', f'soil{i}', x, 60, -17, 11)

# 두드림. 첫 번은 판자 밑에서, 두 번째는 자른 뒤 대리석 밑에서 들린다. knock_lid 의 두 박자는 .7초 사이
x = recorded('knock_lid'); n = int(.69 * R)
keep('buried', 'knock', x[:n], 45, -13, 11)
y = np.zeros(int(1.2 * R)); put(y, 0, band(x[int(.7 * R):], 45, 420))
keep('buried', 'through', cave(y, .5, .15), 40, -22, 11)
x = recorded('bed_lobby'); long = 31.2
keep('buried', 'lobby', np.resize(x, int(long * R)) * ramp(long, (0, .5), (.6, 1), (30.6, 1), (long, 0)), 70, -26)
