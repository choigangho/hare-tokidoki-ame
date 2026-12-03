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
    seam_h = 1 - ss(0.0, 0.025, v)                                                  # 위 이음(접힘, 도드라짐)
    lip = ss(0.82, 1.0, v)                                                          # 아래 끝 살짝 들림
    seam_v = 1 - ss(0.0, 0.012, np.minimum(u, 1 - u))                               # 세로 이음(얕음)
    tone = per_id(ID, 701, 0.975, 1.025)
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
    save("doban", col, h, rough, metal=metal, ns=3.0, ao_k=0.8)


def tile100():           # 가게 안벽 흰 타일(1 m): 100 mm 정사각(한 줄 10장), 통줄눈 2 mm 옅은 회색, 장마다 아주 조금 다른 흰색
    n = 10; u = (XX / N * n) % 1.0; v = (YY / N * n) % 1.0
    ID = (YY / N * n).astype(int) * n + (XX / N * n).astype(int)
    e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) * 100                 # 줄눈까지 mm
    face = ss(0.6, 1.4, e); bev = ss(0.6, 3.0, e)
    tone = per_id(ID, 711, 0.975, 1.02)
    glaze = noise(3, 20, 712, 1.0)                                                      # 유약 물결(아주 약하게)
    tcol = rgb((0.93, 0.93, 0.91)) * (tone * (0.985 + 0.03 * glaze))[..., None]
    jcol = rgb((0.80, 0.80, 0.77))
    col = jcol * (1 - face[..., None]) + tcol * face[..., None]
    save("tile100", col, 0.3 + 0.7 * bev, 0.32 + 0.5 * (1 - face), ns=3.0, ao_k=2.0)


def hero_signs():        # 손으로 지은 집 간판 그림판(2 × 4 칸, 칸 512×128). 칸 번호는 hero_shops.py 에서 씀
    from PIL import Image, ImageDraw
    import bake_signs as BS
    cw, ch, cols, rows = 512, 128, 2, 4
    A = Image.new("RGB", (cw * cols, ch * rows), (40, 30, 22))
    r = np.random.default_rng(720)
    def board(txt, bg, fg, frame, font):              # 나무결 판 + 테두리 + 글씨
        a = np.ones((ch, cw, 3), np.float32) * np.array(bg, np.float32)
        g = np.sin(np.linspace(0, 60, cw)[None, :] + r.normal(0, 0.4, (ch, 1)).cumsum(0) * 0.2) * 0.06
        a *= (1 + g)[..., None]
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
        if frame: d.rectangle([6, 6, cw - 7, ch - 7], outline=tuple(int(c * 255) for c in frame), width=5)
        BS.fit_text(d, txt, (26, 14, cw - 26, ch - 14), font, fg)
        return BS.age(im, 0.35)
    cells = [board("松尾茶舗", (0.20, 0.13, 0.08), (0.98, 0.84, 0.50), (0.70, 0.55, 0.30), BS.MIN),     # 0 지붕 간판
             board("御 茶", (0.12, 0.16, 0.30), (0.93, 0.92, 0.88), None, BS.MIN),                      # 1 쪽빛 포렴
             board("宇治 煎茶 玉露", (0.90, 0.86, 0.76), (0.15, 0.12, 0.10), (0.4, 0.3, 0.2), BS.MIN)]  # 2 작은 차림표
    # 3 品書き 나무패 다섯(세로 글씨), 4 벽 달력(十二月)
    im = Image.new("RGB", (cw, ch), (60, 42, 28)); d = ImageDraw.Draw(im)
    for i, t in enumerate(["玉露", "煎茶", "番茶", "焙じ茶", "抹茶"]):
        x0 = 8 + i * 100; d.rectangle([x0, 4, x0 + 90, ch - 4], fill=(222, 204, 168), outline=(90, 64, 40), width=3)
        BS.fit_text(d, t, (x0 + 12, 12, x0 + 78, ch - 12), BS.MIN, (0.12, 0.09, 0.06), vertical=True)
    cells.append(BS.age(im, 0.3))
    im = Image.new("RGB", (cw, ch), (236, 232, 222)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 150, ch], fill=(150, 40, 36))
    BS.fit_text(d, "十二月", (10, 14, 140, ch - 14), BS.MIN, (0.96, 0.93, 0.88))
    for rr in range(5):
        for cc in range(7):
            x = 170 + cc * 48; y = 10 + rr * 23
            d.text((x, y), str(rr * 7 + cc + 1) if rr * 7 + cc < 31 else "", fill=(150, 40, 36) if cc == 0 else (40, 36, 32), font=BS.font(BS.GOTH[2], 17))
    cells.append(BS.age(im, 0.25))
    # 5 사진관 간판(지어낸 이름), 6 작은 차림 판, 7 진열창 사진 넷(세피아 인물 실루엣 — 실제 사진 아님)
    cells.append(board("柳瀬写真館", (0.88, 0.85, 0.76), (0.12, 0.22, 0.18), (0.25, 0.35, 0.3), BS.MIN))
    cells.append(board("記念撮影 肖像 七五三", (0.14, 0.22, 0.18), (0.95, 0.92, 0.84), None, BS.MIN))
    im = Image.new("RGB", (cw, ch), (52, 40, 30)); d = ImageDraw.Draw(im)
    for i in range(4):
        x0 = 10 + i * 126; d.rectangle([x0, 6, x0 + 112, ch - 6], fill=(214, 196, 160), outline=(30, 24, 18), width=4)   # 액자 + 매트
        d.rectangle([x0 + 14, 16, x0 + 98, ch - 16], fill=(170, 140, 100))                                              # 세피아
        n = 1 if i % 2 == 0 else (2 if i == 1 else 3)
        for k in range(n):
            cx_ = x0 + 56 + (k - (n - 1) / 2) * 24; sc = 1.0 if n == 1 else 0.75
            d.ellipse([cx_ - 11 * sc, 34, cx_ + 11 * sc, 34 + 24 * sc], fill=(70, 52, 36))                          # 머리
            d.pieslice([cx_ - 26 * sc, 58 + (1 - sc) * 10, cx_ + 26 * sc, 140], 180, 360, fill=(60, 45, 32))       # 어깨
    cells.append(BS.age(im, 0.4))
    for i, im in enumerate(cells):
        A.paste(im, ((i % cols) * cw, (i // cols) * ch))
    A.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/gen/p_atlas_hero_Color.png"))
    print("p_atlas_hero")


ALL = [doban, tile100, hero_signs]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want: f()
