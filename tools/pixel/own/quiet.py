"""한적한 자리(Quiet.gd)의 그림: 감나무 잎 다발, 떨어진 잎 한 장씩, 감, 잔풀"""
import numpy as np
from PIL import Image
from brush import ART, COLORS, STEP, SIZES

LEAF = ["..#..", ".###.", "#####", "#####", ".###.", ".###.", "..#.."]


def leaf(size, a, tall):
    """한 장: 끝이 뾰족한 달걀꼴. 잎맥 한 줄이 밝다. 값은 0 빔, 1 어두운 쪽, 2 밝은 쪽, 3 잎맥"""
    y, x = np.mgrid[-size:size + 1, -size:size + 1].astype(float)
    u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a)
    t = (u / size + 1) / 2
    wide = tall * np.sin(np.pi * np.clip(t, 0, 1) ** .75)
    m = np.zeros(x.shape, int); on = (np.abs(v) < wide) & (t > 0) & (t < 1)
    m[on & (v >= 0)] = 1; m[on & (v < 0)] = 2; m[on & (np.abs(v) < .5) & (t > .1)] = 3
    return m


def save(name, a, glow=None, ppm=96):
    h, w = a.shape; im = np.zeros((h, w, 4), np.uint8); on = a >= 0
    im[on, :3] = COLORS[a[on]]; im[on, 3] = 255
    # 빈 데의 색도 잎 색으로 채워, 멀리서 가장자리가 검게 번지지 않게
    im[~on, :3] = COLORS[a[on]].mean(0)
    Image.fromarray(im).save(ART / f"{name}.png"); SIZES[name] = ppm
    if glow is not None: Image.fromarray(np.where(on, glow, 0).astype(np.uint8)).save(ART / f"{name}.glow.png")


def draw():
    kinds = [("g0", "g1", "g2"), ("g1", "g2", "g3"), ("g2", "g3", "g4"), ("g3", "g4", "o4"), ("w2", "w3", "o3")]      # 유월의 잎: 짙은 속잎부터 볕에 비친 겉잎까지, 떨어져 마른 잎
    for n, odds in enumerate([(.5, .4, .1, .0, .0), (.15, .45, .35, .05, .0), (.0, .2, .5, .3, .0)]):
        R = np.random.default_rng(810 + n); a = np.full((56, 56), -1)
        for _ in range(26):
            m = leaf(int(R.integers(4, 7)), R.uniform(0, 6.28), R.uniform(3.2, 4.6)); s = m.shape[0]
            q, r = R.uniform(0, 6.28), 19 * R.random() ** .6; y, x = int(28 + np.sin(q) * r - s / 2), int(28 + np.cos(q) * r - s / 2)
            c = kinds[R.choice(5, p=odds)]
            for j, i in zip(*np.nonzero(m)):
                if 0 <= y + j < 56 and 0 <= x + i < 56: a[y + j, x + i] = STEP[c[m[j, i] - 1]]
        save(f"qt_leaf{n}", a, 230)
    for n, c in enumerate([kinds[4], kinds[2], kinds[4], kinds[3]]):
        m = leaf(5, .5, 3.4); a = np.full(m.shape, -1); on = m > 0; a[on] = [STEP[c[v - 1]] for v in m[on]]; save(f"qt_fall{n}", a, 90)
