"""가족과 가는 낮의 소리. 굴에 들어가면 숨을 참듯 높은 소리가 사라지고, 나오면 한꺼번에 돌아온다.
    python3 tools/story/scenes/family_sound.py"""
from kit import *

save('family', 'cabin', inside(18.6, 14 + 26 / 13), .34)
# 굴 속. 숨을 참는 동안 엔진과 바퀴만, 등 밑을 지날 때마다 조금 눌린다.
L = 16.4
x = band(inside(L, 0), 30, 230) * np.interp(t(L), (0, 1.5, 8, L), (1, .8, .75, .55))
# 끝으로 갈수록 귀에 제 맥이 들린다.
at = 8.
while at < L - .3:
    for d, a in ((0, 1.), (.17, .6)):
        put(x, at + d, np.sin(2 * np.pi * 48 * t(.18)) * fall(.18, 26) * a * .9 * (at - 7) / 8)
    at += .86
save('family', 'hold', x, .34)
L = 6.2
x = inside(L, 99) + .25 * noise(L, 1200, 6000) * np.interp(t(L), (0, .1, 1.5, L), (0, 1.4, .4, .3))
put(x, 0, noise(.5, 200, 3000) * np.interp(t(.5), (0, .05, .5), (0, 1.4, 0)))
save('family', 'out', x, .36)
# 갓길: 다가와 지나가고, 멀어진 뒤에는 바람과 새 한 마리만 남는다.
L = 12.6
gap = np.hypot(12 * (t(L) - 2.75), 2.6); near = 2.6 / gap
x = (noise(L, 700, 7000) * near ** 1.25 + .7 * noise(L, 90, 600) * near + engine(L, 1950 * (1 - .034 * np.tanh((t(L) - 2.75) * 3))) * near * .8) * .9
x += noise(L, 250, 1600) * .035 * (.4 + slow(L, .6, 4))
for at in (6.3, 6.62, 9.4, 9.71, 10.0):
    f = np.interp(t(.16), (0, .06, .16), (3300, 4300, 3500))
    put(x, at, np.sin(2 * np.pi * np.cumsum(f) / R) * np.interp(t(.16), (0, .03, .16), (0, 1, 0)) * .030)
save('family', 'bay', x, .62)
