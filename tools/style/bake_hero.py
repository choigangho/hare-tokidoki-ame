# 집 한 채씩 손볼 때 그 집에 필요한 재질(hero_shops.py 와 짝)
#   python3 tools/style/bake_hero.py [이름 ...]  → assets/textures/gen/p_<이름>_{Color,NormalGL,ORM}
# 조사 요약(간판건축, 1923년 이후 ~ 쇼와 30년대 상점가):
#   가게 정면 2층을 평평한 판으로 막아 지붕을 가림. 판은 동판(一文字葺き: 가로로 긴 동판을 반 장씩 어긋나게,
#   가로 이음은 접어 넣어 도드라짐) · 모르타르 · 타일. 동판은 해와 비로 청록 녹(緑青)이 덮이고,
#   이음 아래로 빗물 줄이 지며 처마 밑·이음 그늘에는 갈색 구리가 남음.
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake_proc import N, XX, YY, noise, blur, sat, ss, rgb, save, per_id   # noqa: E402


def doban():             # 동판 一文字葺き(0.9 m): 가로 15 cm × 세로 줄 6, 한 줄에 판 3장(30 cm), 반 장 어긋남
    rows, cols = 6, 3
    rh = N / rows; row = (YY // rh).astype(int); v = (YY - row * rh) / rh          # v: 줄 안 0(위)..1(아래)
    uu = (XX / N * cols + 0.5 * (row % 2)) % cols; col_i = uu.astype(int); u = uu - col_i
    ID = row * cols + col_i
    seam_h = 1 - ss(0.0, 0.035, v)                                                  # 위 이음(접힘, 도드라짐)
    lip = ss(0.82, 1.0, v)                                                          # 아래 끝 살짝 들림
    seam_v = 1 - ss(0.0, 0.012, np.minimum(u, 1 - u))                               # 세로 이음(얕음)
    tone = per_id(ID, 701, 0.93, 1.06)
    big = noise(2, 8, 702, 1.2); mid = noise(10, 60, 703, 0.9); fine = noise(150, 512, 704, 0.3)
    rain = noise(8, 70, 705, 0.9, ax=1.0, ay=12.0)                                # 세로로 흐른 빗물 줄
    under = ss(0.0, 0.45, v) * (1 - ss(0.45, 1.0, v))                               # 이음 바로 아래 고인 물때
    # 녹청(緑青) 덮인 정도: 대부분 덮였고 이음 그늘·아래 끝 쪽은 갈색 구리가 남음
    pat = sat(0.70 + 0.35 * (big - 0.5) + 0.15 * (blur(mid, 3) - 0.5) + 0.2 * (rain - 0.5) - 0.25 * seam_h - 0.1 * lip)
    pat = ss(0.25, 0.75, pat)
    green = rgb((0.42, 0.56, 0.50)) * (0.92 + 0.12 * fine)[..., None]
    pale = rgb((0.60, 0.70, 0.66))                                                  # 빗물에 씻겨 하얗게 된 녹청
    brown = rgb((0.30, 0.24, 0.18)) * (0.9 + 0.2 * mid)[..., None]
    wash = sat((rain - 0.6) * 2.5) * 0.45
    gcol = green * (1 - wash[..., None]) + pale * wash[..., None]
    col = brown * (1 - pat[..., None]) + gcol * pat[..., None]
    k = tone * (1 - 0.10 * under * (1 - wash)) * (1 - 0.05 * seam_v) * (0.96 + 0.06 * fine)
    col = col * k[..., None]
    h = 0.5 + 0.5 * seam_h - 0.04 * seam_v + 0.15 * lip + 0.03 * fine
    rough = 0.55 + 0.3 * pat
    metal = 0.6 * (1 - pat)
    save("doban", col, h, rough, metal=metal, ns=5.0, ao_k=1.5)


ALL = [doban]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want: f()
