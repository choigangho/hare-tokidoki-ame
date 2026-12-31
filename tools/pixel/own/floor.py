"""상점가 바닥에 놓인 것: 가는 배수구 덮개, 집수구와 맨홀 뚜껑, 횡단보도와 멈춤 줄. Floor.gd 가 깐다. 이름은 모두 fl_ 로 시작한다.
자리와 크기는 원본 거리 사진(N297·N277·N269·N265·N252·N242)을 바닥으로 펴서 쟀다."""
import numpy as np
from PIL import Image
from brush import ART, Canvas as Brush, STEP, CLEAR, mottle


def Canvas(w, h, fill=None, seed=1, scale=6): return Brush(w, h, fill, seed, scale)
def stone(c, k="s4"):
    """길바닥과 같은 잔돌"""
    H, W = c.a.shape; q = np.random.default_rng(c.seed).random((H, W)); big = mottle(H, W, .33, .31, c.seed % 50) * .7 + q * .3; n = int(k[1]); c.a[:] = STEP[k]
    c.a[(q > .93) | (big > .80)] = STEP[f"s{n + 1}"]; c.a[(q < .10) | (big < .17)] = STEP[f"s{n - 1}"]
def done(c, name, shine, grain=.5):
    """그림과, 빛이 비치는 정도(어두운 틈은 비치지 않는다)"""
    c.save(name, grain); m = np.full(c.a.shape, shine, np.float32); m[np.isin(c.a, [STEP[k] for k in ("k0", "k1", "k2", "k3", "s1", "s2")])] *= .3; Image.fromarray(m.astype(np.uint8)).save(ART / f"{name}_wet.png")
def frame(c, x, y, w, h, t, k): c.rect(x, y, w, t, k); c.rect(x, y + h - t, w, t, k); c.rect(x, y, t, h, k); c.rect(x + w - t, y, t, h, k)
def worn(c, seed, bare=.68, thin=.56):
    """밟혀 벗겨진 칠: 돌이 드러난 자리와 얇아진 자리"""
    H, W = c.a.shape; v = mottle(H, W, .035, .03, seed) * .5 + mottle(H, W, .26, .24, seed + 5) * .3 + np.random.default_rng(seed).random((H, W)) * .2; on = c.a != CLEAR
    c.a[on & (v > thin)] = STEP["s5"]; c.a[on & (v > bare)] = CLEAR


def drain():
    """폭 9cm 의 틈새 배수구. 길을 따라 가는 쇠살 넷, 한 뼘마다 가로대, 1m 마다 이음"""
    c = Canvas(96, 3, "k0", 8901, 12); d = c.d
    for y, k in ((0, "s3"), (.17, "s4"), (.33, "k1"), (.75, "b2"), (.92, "b3"), (1.34, "b2"), (1.5, "b3"), (1.92, "b2"), (2.08, "b3"), (2.5, "k1"), (2.67, "s4"), (2.83, "s2")): c.rect(0, y, 96, .17, k)
    for x in np.arange(0, 96, 3.2): c.rect(x, .42, .25, 2.1, "b2"); c.rect(x, .42, .09, 2.1, "b3")
    for x in np.arange(0, 96, 32): c.rect(x, 0, .25, 3, "k0"); c.rect(x + .25, .1, .5, 2.8, "s3"); c.rect(x + 31.5, .1, .5, 2.8, "s2")
    for _ in range(26): c.rect(d.uniform(0, 94), d.uniform(.3, 2.3), d.uniform(.4, 2.2), d.choice([.17, .25, .42]), d.choice(["o1", "s2", "s1", "o0"]))      # 낀 흙과 녹
    done(c, "fl_drain", 190, .3); c = Canvas(96, 1, "k1", 8902); c.specks(0, 0, 96, 1, 60, 1, 3); c.save("fl_lip")


def lids():
    # 배수구 가운데 낀 집수구: 바닥 돌을 채운 뚜껑. 둘레에 쇠테와 틈
    for name, w in (("fl_pit", 16), ("fl_pit_s", 12)):
        c = Canvas(w, w, "s4", 8903 + w); stone(c, "s3"); frame(c, 0, 0, w, w, .5, "s2"); frame(c, .5, .5, w - 1, w - 1, .34, "k2"); frame(c, .84, .84, w - 1.68, w - 1.68, .34, "b3"); c.rect(1.2, w / 2, w - 2.4, .17, "s2")
        for x in (3, w - 4.2): c.rect(x, w / 2 - .6, 1.2, 1.2, "k2"); c.rect(x + .2, w / 2 - .1, .8, .34, "b3")
        done(c, name, 110)
    # 흰 테를 칠한 맨홀. 안은 길바닥 돌 그대로
    for name, w in (("fl_white", 22), ("fl_white_s", 14)):
        c = Canvas(w, w, "s4", 8921 + w); stone(c); bed = c.a.copy(); c.a[:] = CLEAR; frame(c, .2, .2, w - .4, w - .4, 1.8, "s6"); worn(c, 8 + w, .76, .62); c.a = np.where(c.a == CLEAR, bed, c.a); c.rect(2.4, w / 2, w - 4.8, .34, "s2"); frame(c, 2.2, 2.2, w - 4.4, w - 4.4, .34, "s2")
        for x, y in ((w / 2 - .8, 3.1), (w / 2 - .8, w - 4.3)): c.rect(x, y, 1.6, .9, "b3"); c.rect(x + .3, y + .3, 1., .34, "k1")
        done(c, name, 130)
    c = Canvas(48, 29, "b2", 8911); yy, xx = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / 6.      # 줄무늬 쇠판
    for a, b in ((xx + yy, xx - yy), (xx - yy, xx + yy)): m = (a % 3.2 < .45) & (b % 3.2 < 1.7); c.a[m] = STEP["b3"]
    c.specks(0, 0, 48, 29, 420, -1, 4); c.fade(0, 20, 48, 9, -1, 0, .3); frame(c, 0, 0, 48, 29, .34, "k1"); frame(c, .34, .34, 47.3, 28.3, .34, "b3"); [c.rect(x, y, .9, .9, "k1") for x in (2, 45) for y in (2, 26)]; done(c, "fl_plate", 150)
    c = Canvas(9, 9, None, 8912); c.ring(4.5, 4.5, 4., "k2", "b2", None, .5); c.ring(4.5, 4.5, 3.2, "b3", None, None, .4); c.rect(2.6, 4.2, 3.8, .5, "b3"); c.rect(3.2, 3., 2.6, .4, "b3"); c.rect(3.2, 5.5, 2.6, .4, "b3"); done(c, "fl_valve", 120)      # 작은 제수변 뚜껑
    c = Canvas(24, 32, "s5", 8913); stone(c, "s5"); frame(c, 0, 0, 24, 32, .34, "s2"); done(c, "fl_new", 200)      # 갈아 끼워 색이 밝은 판


def paint():
    for k, seed in enumerate((31, 32, 33)):      # 횡단보도의 흰 줄. 4m × 45cm
        c = Canvas(128, 14.5, "s6", 8930 + k); worn(c, seed, .73, .60); [c.rect(x, 0, .34, 14.5, "s3") for x in np.arange(11 + k, 128, 24)]; done(c, f"fl_zebra{k}", 150)
    c = Canvas(17, 88, "s6", 8935); worn(c, 35, .72, .60); [c.rect(0, y, 17, .34, "s3") for y in (22, 54, 86)]; done(c, "fl_stop", 150)      # 멈춤 줄


def draw(): drain(); lids(); paint()
