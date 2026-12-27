"""로비의 소리. 넓은 돌바닥 방의 울림과 슬리퍼.
    python3 tools/story/scenes/boss_sound.py"""
from kit import *
L = 26
x = noise(L, 70, 420) * .5 + .08 * noise(L, 400, 1800) + .10 * np.sin(2 * np.pi * 120 * t(L))
save('boss', 'hall', x, .22)
for k in range(3):
    # 뒤꿈치가 닿고, 밑창이 끌리고, 떨어질 때 찰싹 붙는다.
    x = np.zeros(int(1.6 * R))
    put(x, .02, np.sin(2 * np.pi * (150 + 12 * k) * t(.1)) * fall(.1, 60) * .7 + band(rng.normal(0, 1, int(.1 * R)), 300, 2400) * fall(.1, 70) * .8)
    put(x, .10, noise(.24, 900, 4200) * np.interp(t(.24), (0, .05, .24), (0, .5, 0)))
    put(x, .47, band(rng.normal(0, 1, int(.06 * R)), 700, 3800) * fall(.06, 95) * .7)
    save('boss', f'slip{k}', cave(x, 1.1, .55), .5)
L = 3.
rub = np.abs(np.sin(2 * np.pi * .73 * t(L))) ** .7
save('boss', 'wipe', cave(noise(L, 500, 3600) * rub * np.interp(t(L), (0, .1, 2.8, L), (0, 1, .8, 0)), .9, .3), .32)
save('boss', 'fold', noise(.8, 600, 4000) * slow(.8, 9, 3) ** 2, .2)
