# 사이딩·금속·나무판 바깥벽(무늬만, 색은 StyleC 색 곱으로 판마다 한 색)
#   python3 tools/style/bake_siding.py [이름 ...]  → assets/textures/gen/p_<이름>_{Color,NormalGL,ORM}
# 조사 요약:
#   窯業系 사이딩: 판 455 mm 높이 × 3,030 mm, 가로로 붙이고 판 끝 세로 이음에 실링(고무) 줄. 무늬는 찍어 낸 것:
#     타일조(작은 타일 줄), 가로줄(横ライン), 세로줄(縦ライン·리브), 무지(줄 없음), 돌쌓기, 미장조(塗り壁調), 나무결.
#     색은 흰색·베이지·회색·짙은 갈색·검정이 대부분. 헤이세이(1990~) 주택의 가장 흔한 바깥벽.
#   금속: 갈바륨 각골(角波)·세로 스펀드럴(폭 약 100 mm 평판 이음), 칠한 골함석(빨강·파랑·녹색·크림)이 바래고 벗겨짐.
#   나무: 目板張り(세로 판 + 이음 위 쫄대), 칠한 下見板 색 바꾸기, 해와 비에 바랜 판.
import os, sys, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake_proc import N, XX, YY, noise, blur, sat, ss, rgb, save, grid, per_id, shade   # noqa: E402

BASE = rgb((0.90, 0.90, 0.89))          # 거의 흰 바탕 → 색은 StyleC 에서 곱함


def _panel(S, seed):
    """S m 판: 455 mm 가로 이음(약간 깊은 홈) + 왼끝 세로 실링 줄(약 1 cm). 돌려줌: 이음 1, 실링 1, 판 안 세로 위치 0..1."""
    rows = S / 0.455
    pv = (YY / N * rows) % 1.0
    pj = 1 - ss(0.0, 0.012 * rows, np.minimum(pv, 1 - pv))
    cx = np.minimum(XX, N - XX); caulk = 1 - ss(0.005 / S * N, 0.008 / S * N, cx)
    return pj, caulk, pv


def _finish(name, k, h, S, seed, rough=0.8, ns=3.0):
    pj, caulk, _ = _panel(S, seed)
    fine = noise(200, 512, seed + 90, 0.3)
    k = k * (0.97 + 0.04 * fine) * (1 - 0.25 * pj)
    h = h * (1 - 0.5 * pj) - 0.2 * pj
    col = shade(BASE, k)
    col = col * (1 - caulk[..., None]) + rgb((0.70, 0.70, 0.68)) * caulk[..., None]
    h = h * (1 - caulk) + 0.3 * caulk
    save(name, col, h, rough, ns=ns, ao_k=1.2)


def sd_tile():           # 타일조(1.82 m): 판 안에 소구치 크기 줄(가로 227 mm × 세로 약 75 mm), 반장 엇갈림, 얕은 줄눈
    S = 1.82; E, ID, row, U, v = grid(24, 8, 4, seed=500)
    tone = per_id(ID, 501, 0.96, 1.03)
    face = ss(0, 4, E)
    _finish("sd_tile", (0.92 + 0.08 * face) * tone, face * 0.6, S, 500)


def sd_hline():          # 가로줄(1.82 m): 판 안에 가는 가로 홈 3줄(약 15 cm 간격)
    S = 1.82; v = (YY / N * S / 0.455 * 3) % 1.0
    g = 1 - ss(0.0, 0.05, np.minimum(v, 1 - v))
    _finish("sd_hline", 1 - 0.25 * g, 1 - 0.6 * g, S, 510)


def sd_vline():          # 세로줄(1.82 m): 세로 리브 약 45 mm 간격, 둥근 등
    S = 1.82; p = (XX / N * S / 0.045) % 1.0
    h = np.sin(np.pi * p) ** 0.6
    _finish("sd_vline", 0.86 + 0.14 * h, h * 0.8, S, 520, ns=4.0)


def sd_plain():          # 무지(1.82 m): 아주 고운 모래 질감만, 판 이음·실링 줄로만 나뉨
    S = 1.82; g = noise(120, 512, 530, 0.4)
    _finish("sd_plain", 0.97 + 0.04 * g, g * 0.2, S, 530, rough=0.7, ns=1.5)


def sd_stucco():         # 미장조(1.82 m): 흙손으로 바른 듯한 부채꼴 결 + 오톨도톨
    S = 1.82; sw = noise(8, 60, 540, 0.9); bump = noise(60, 300, 541, 0.6)
    fan = np.abs(np.sin((XX * 0.7 + YY) / N * 40 + sw * 6))
    h = 0.4 * bump + 0.3 * ss(0.6, 1.0, fan) * sw
    _finish("sd_stucco", 0.9 + 0.1 * h, h, S, 540, rough=0.9, ns=3.5)


def sd_stone():          # 돌쌓기(1.82 m): 크기 다른 돌판, 돌마다 밝기 조금, 얕은 줄눈
    S = 1.82; E, ID, row, U, v = grid(12, 6, 3, jitter_w=0.4, seed=550)
    bump = noise(60, 300, 551, 0.6); tone = per_id(ID, 552, 0.94, 1.04)
    j = ss(0, 3, E)
    _finish("sd_stone", (0.86 + 0.1 * bump) * tone * (0.92 + 0.08 * j), j * (0.4 + 0.3 * bump), S, 550)


def sd_wood():           # 나무결(1.82 m): 15 cm 결판, 이음 엇갈림 없음, 찍어 낸 결
    S = 1.82; rows = 12; v = (YY / N * rows) % 1.0; row = (YY / N * rows).astype(int)
    grain = noise(30, 400, 561, 0.6, ax=20.0, ay=1.0) * 0.7 + noise(3, 30, 562, 0.8, ax=10.0, ay=1.0) * 0.3
    groove = 1 - ss(0.0, 0.025, np.minimum(v, 1 - v))
    tone = per_id(row, 563, 0.95, 1.04)
    _finish("sd_wood", (0.78 + 0.25 * grain) * tone * (1 - 0.3 * groove), 1 - 0.5 * groove + 0.05 * grain, S, 560, rough=0.75)


def spandrel():          # 세로 스펀드럴(1 m): 폭 약 100 mm 평판, 이음에 좁은 홈, 가운데 얕은 줄 1개
    p = (XX / N * 10) % 1.0
    joint = 1 - ss(0.0, 0.03, np.minimum(p, 1 - p))
    mid = 1 - ss(0.0, 0.01, np.abs(p - 0.5))
    h = 1 - 0.7 * joint - 0.15 * mid
    k = (0.92 - 0.3 * joint - 0.05 * mid) * (0.97 + 0.04 * noise(2, 10, 571, 1.0))
    save("spandrel", shade(BASE, k), h, 0.4, metal=0.5, ns=6.0, ao_k=1.2)


def tin_peel():          # 칠한 골함석(1 m, 13골): 칠은 바랜 흰 바탕(색은 곱), 골 등에서 칠이 벗겨져 회색 아연·녹, 못 자리 녹물 줄
    p = XX / N * 13 * 2 * math.pi
    h = 0.5 + 0.5 * np.cos(p)
    fade = noise(2, 10, 580, 1.2); chalk = noise(150, 512, 581, 0.3)
    wear = sat((noise(4, 60, 582, 1.0) * 0.9 + h * 0.2 - 0.80) * 5)                 # 골 등부터 벗겨짐
    nail = np.zeros((N, N), np.float32); rr = np.random.default_rng(584)
    for i in range(13):
        for yy in (0.15, 0.65):
            q = rr.random(); wgt = (q - 0.7) / 0.3 if q > 0.7 else 0.0                     # 녹스는 못은 몇 개뿐
            d = np.hypot(XX - (i + 0.0) * N / 13, YY - yy * N); nail += wgt * np.exp(-(d / 5) ** 2)
    run = sat(blur(nail, 3) * 2)
    for _ in range(60): run = np.maximum(run, np.roll(run, 3, axis=0) * 0.99)       # 아래로 흐른 녹물
    run = run * (0.4 + 0.6 * noise(20, 200, 583, 0.6, ax=1.0, ay=20.0))
    paint = shade(BASE, 0.9 + 0.08 * (fade - 0.5) + 0.04 * chalk + 0.05 * h)
    zinc = rgb((0.58, 0.58, 0.56)) * (0.9 + 0.2 * chalk)[..., None]
    rust = rgb((0.42, 0.25, 0.14))
    col = paint * (1 - wear[..., None]) + zinc * wear[..., None]
    col = col * (1 - 0.6 * run[..., None]) + rust * 0.6 * run[..., None]
    save("tin_peel", col, h + 0.05 * wear, 0.55 + 0.3 * wear, metal=0.25, ns=10.0, ao_k=1.2)


def meita():             # 目板張り(1.82 m): 세로 판 약 18 cm + 이음 위 쫄대(4 cm), 비바람에 바랜 회갈색, 판마다 밝기 조금
    n = 10; u = (XX / N * n) % 1.0; col_id = (XX / N * n).astype(int)
    grain = noise(30, 400, 590, 0.6, ax=1.0, ay=20.0)
    bx = np.minimum(u, 1 - u) * (1.82 / n) * 1000                                     # 이음까지 mm
    bat = 1 - ss(18, 22, bx); batsh = 0.78 + 0.22 * ss(22, 40, bx)
    tone = per_id(col_id, 591, 0.9, 1.08)
    weather = noise(2, 10, 592, 1.2); bottom = ss(0.85, 1.0, YY / N) * 0.15
    k = (0.70 + 0.22 * grain) * np.where(bat > 0.5, 1.04, tone * batsh) * (0.93 + 0.1 * weather) - bottom
    h = 0.5 + 0.12 * grain + 0.5 * bat
    save("meita", shade(rgb((0.66, 0.60, 0.53)), k), h, 0.88, ns=5.0, ao_k=1.5)


def wood_fade():         # 바랜 가로 판(1.82 m, 10장): 칠이 해에 바래 얼룩지고 판 끝·아래가 회색으로 닳음
    E, ID, row, U, v = grid(10, 2, 0, seed=600, jitter_w=0.3)
    grain = noise(30, 400, 601, 0.6, ax=20.0, ay=1.0)
    sh = 1 - 0.5 * ss(0.85, 1.0, v)
    bleach = noise(3, 25, 602, 1.0); worn = sat((noise(8, 80, 603, 0.9) - 0.6) * 3)
    tone = per_id(ID, 604, 0.88, 1.08)
    base = rgb((0.62, 0.48, 0.36)) * (1 + 0.25 * (bleach - 0.5))[..., None]
    grey = rgb((0.60, 0.58, 0.54))
    k = (0.75 + 0.25 * grain) * sh * tone
    col = (base * (1 - worn[..., None]) + grey * worn[..., None]) * k[..., None]
    save("wood_fade", col, (1 - v) * 0.5 + grain * 0.15 + ss(0, 3, E) * 0.2, 0.88, ns=5.0, ao_k=1.5)


ALL = [sd_tile, sd_hline, sd_vline, sd_plain, sd_stucco, sd_stone, sd_wood, spandrel, tin_peel, meita, wood_fade]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want: f()
