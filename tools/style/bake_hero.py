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


def hero_signs():        # 손으로 지은 집 간판 그림판(2 × 30 칸, 칸 512×128). 칸 번호는 hero_shops.py~hero_alleys.py 에서 씀
    from PIL import Image, ImageDraw
    import bake_signs as BS
    cw, ch, cols, rows = 512, 128, 2, 30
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
    # 8~19 길 표지(hero_transit.py): 버스·택시·주차·자전거. 버스 회사·주차 회사 이름은 넣지 않음(지어낸 것도 생략)
    def squares(items):                                  # 칸을 정사각 넷(128×128)으로: (글, 바탕, 글색, 테두리|None, 세로?)
        im = Image.new("RGB", (cw, ch), (230, 230, 225)); d = ImageDraw.Draw(im)
        for k, (t, bg, fg, fr, vt) in enumerate(items):
            x0 = k * 128; d.rectangle([x0, 0, x0 + 127, 127], fill=tuple(int(c * 255) for c in bg))
            if fr: d.rectangle([x0 + 5, 5, x0 + 122, 122], outline=tuple(int(c * 255) for c in fr), width=5)
            if t: BS.fit_text(d, t, (x0 + 16, 16, x0 + 112, 112), BS.GOTH[2], fg, vertical=vt)
        return im
    def plain(txt, bg, fg, frame=None, sub=None):        # 칠한 쇠판(나뭇결 없음)
        im = Image.new("RGB", (cw, ch), tuple(int(c * 255) for c in bg)); d = ImageDraw.Draw(im)
        if frame: d.rectangle([5, 5, cw - 6, ch - 6], outline=tuple(int(c * 255) for c in frame), width=6)
        if sub:
            BS.fit_text(d, txt, (24, 10, cw - 24, 82), BS.GOTH[2], fg); BS.fit_text(d, sub, (40, 84, cw - 40, ch - 10), BS.GOTH[2], fg)
        else: BS.fit_text(d, txt, (28, 14, cw - 28, ch - 14), BS.GOTH[2], fg)
        return BS.age(im, 0.15)
    im = Image.new("RGB", (cw, ch), (200, 200, 196)); d = ImageDraw.Draw(im)          # 8 버스 정류장 둥근 판 넷(원 안만 씀)
    for k, nm in enumerate(["駅前", "駅入口", "本陣前", "東町"]):
        cx_, cy_ = k * 128 + 64, 64
        d.ellipse([cx_ - 62, 2, cx_ + 62, 126], fill=(198, 40, 40)); d.ellipse([cx_ - 50, 14, cx_ + 50, 114], fill=(250, 248, 240))
        d.rectangle([cx_ - 50, 52, cx_ + 50, 56], fill=(198, 40, 40))
        BS.fit_text(d, "バス停", (cx_ - 34, 22, cx_ + 34, 50), BS.GOTH[2], (0.75, 0.15, 0.15))
        BS.fit_text(d, nm, (cx_ - 44, 60, cx_ + 44, 104), BS.GOTH[2], (0.1, 0.1, 0.1))
    cells.append(BS.age(im, 0.2))
    im = squares([(None, (0.96, 0.96, 0.93), None, None, False), ("P", (0.12, 0.3, 0.7), (1, 1, 1), (1, 1, 1), False),
                  ("TAXI", (0.98, 0.85, 0.2), (0.1, 0.1, 0.1), None, False), ("空車", (0.1, 0.1, 0.1), (1.0, 0.25, 0.2), None, False)])
    d = ImageDraw.Draw(im); BS.fit_text(d, "時刻表", (14, 4, 114, 24), BS.GOTH[2], (0.1, 0.1, 0.1))  # 9: [0] 時刻表(줄·숫자)
    for rr_ in range(9):
        y = 30 + rr_ * 10; d.line([(6, y - 2), (122, y - 2)], fill=(170, 170, 165))
        d.text((8, y), f"{6 + rr_ * 2:2d}", fill=(30, 30, 30), font=BS.font(BS.GOTH[2], 9))
        for c_ in range(r.integers(2, 6)): d.text((28 + c_ * 18, y), f"{r.integers(0, 6)}{r.integers(0, 10)}", fill=(40, 40, 40), font=BS.font(BS.GOTH[2], 9))
    cells.append(im)
    cells.append(plain("タクシーのりば", (0.1, 0.22, 0.5), (1, 1, 1), (0.9, 0.9, 0.9)))                       # 10
    cells.append(plain("月極駐車場", (0.97, 0.96, 0.92), (0.12, 0.2, 0.55), (0.12, 0.2, 0.55), "空車あり  契約者以外駐車禁止"))   # 11
    cells.append(plain("駐車場", (0.98, 0.84, 0.15), (0.1, 0.1, 0.1), None, "30分 100円  24時間"))              # 12
    cells.append(plain("駐輪場", (0.15, 0.45, 0.25), (1, 1, 1), (0.9, 0.9, 0.9), "自転車・原付  整理して止めて下さい"))  # 13
    cells.append(plain("自転車置場", (0.16, 0.3, 0.22), (0.97, 0.97, 0.92), None))                            # 14
    im = Image.new("RGB", (cw, ch), (12, 12, 12)); d = ImageDraw.Draw(im)                                       # 15 버스 앞 행선판(검은 바탕 주황 글)
    BS.fit_text(d, "2", (14, 14, 100, ch - 14), BS.GOTH[2], (1.0, 0.6, 0.15)); BS.fit_text(d, "駅前", (130, 12, cw - 20, ch - 12), BS.GOTH[2], (1.0, 0.6, 0.15))
    cells.append(im)
    cells.append(squares([(t, (0.97, 0.97, 0.93), (0.1, 0.25, 0.15), (0.16, 0.3, 0.22), False) for t in ("1年", "2年", "3年", "職員")]))  # 16
    cells.append(plain("一般車 乗降場", (0.97, 0.97, 0.94), (0.1, 0.1, 0.1), (0.2, 0.2, 0.2)))                   # 17
    cells.append(plain("バスのりば", (0.1, 0.22, 0.5), (1, 1, 1), (0.9, 0.9, 0.9), "駅前 → 本陣前・西町  /  東町"))  # 18
    cells.append(plain("公衆電話", (0.2, 0.55, 0.35), (1, 1, 1), None))                                          # 19
    # 20~27 학교(hero_school.py): 県立朝霧高等学校(지어낸 이름)
    cells.append(plain("県立 朝霧高等学校", (0.93, 0.92, 0.88), (0.18, 0.20, 0.22), None))                       # 20 본관 교명판
    cells.append(squares([("朝霧高校", (0.48, 0.42, 0.32), (0.14, 0.11, 0.08), (0.28, 0.24, 0.18), True),        # 21 [0] 정문 동판(세로)
                          ("昇降口", (0.94, 0.94, 0.90), (0.15, 0.20, 0.18), (0.22, 0.32, 0.26), False),         #    [1] 昇降口
                          ("体育館", (0.94, 0.94, 0.90), (0.15, 0.20, 0.18), (0.22, 0.32, 0.26), False),         #    [2] 体育館
                          ("写真部", (0.96, 0.94, 0.88), (0.14, 0.14, 0.16), (0.25, 0.25, 0.28), False)]))       #    [3] 写真部
    cells.append(squares([(t, (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False)                 # 22 교실명 패 넷
                          for t in ("地学室", "準備室", "標本室", "職員室")]))
    im = Image.new("RGB", (cw, ch), (24, 58, 38)); d = ImageDraw.Draw(im)                                        # 23 지학실 칠판 글씨
    d.rectangle([4, 4, cw - 5, ch - 5], outline=(90, 68, 42), width=4)
    BS.fit_text(d, "明日 現像当番: 関根", (24, 14, 330, 56), BS.MIN, (0.92, 0.92, 0.86))
    BS.fit_text(d, "定着液 交換済 / 暗室使用中注意", (24, 66, 350, 108), BS.MIN, (0.86, 0.88, 0.80))
    for k_, (y0_, c_) in enumerate(((26, (210, 195, 150)), (48, (180, 165, 130)), (70, (220, 210, 180)), (92, (160, 155, 140)))):
        d.line([(375, y0_), (430, y0_ - 6), (434, y0_ + 10), (488, y0_ + 4)], fill=c_, width=4)                  # 지층·단층 스케치
    cells.append(BS.age(im, 0.15))
    im = Image.new("RGB", (cw, ch), (168, 128, 82)); d = ImageDraw.Draw(im)                                      # 24 복도 게시판(모집·공지)
    d.rectangle([14, 10, 236, 118], fill=(244, 240, 226), outline=(50, 48, 45), width=3)
    BS.fit_text(d, "写真部 部員募集", (24, 18, 226, 58), BS.GOTH[2], (0.12, 0.16, 0.28))
    BS.fit_text(d, "3F 地学室  見学歓迎", (24, 68, 226, 106), BS.GOTH[2], (0.25, 0.22, 0.20))
    d.rectangle([258, 14, 378, 114], fill=(238, 244, 234), outline=(48, 82, 56), width=3)
    BS.fit_text(d, "文化祭", (268, 22, 368, 66), BS.MIN, (0.15, 0.35, 0.22))
    BS.fit_text(d, "展示案内", (268, 72, 368, 104), BS.MIN, (0.2, 0.25, 0.22))
    d.rectangle([394, 16, 498, 112], fill=(248, 236, 224), outline=(140, 45, 36), width=3)
    BS.fit_text(d, "進路", (404, 24, 488, 64), BS.GOTH[2], (0.65, 0.15, 0.12))
    BS.fit_text(d, "だより", (404, 68, 488, 102), BS.GOTH[2], (0.2, 0.18, 0.18))
    cells.append(BS.age(im, 0.2))
    im = Image.new("RGB", (cw, ch), (160, 124, 82)); d = ImageDraw.Draw(im)                                      # 25 사진부 핀보드(흑백 인화 사진들)
    for i_ in range(5):
        x0_ = 10 + i_ * 100; y0_ = 10 + (i_ % 2) * 8
        d.rectangle([x0_, y0_, x0_ + 88, y0_ + 104], fill=(242, 240, 234), outline=(45, 42, 38), width=2)
        d.rectangle([x0_ + 7, y0_ + 8, x0_ + 81, y0_ + 90], fill=(165 - i_ * 14, 164 - i_ * 13, 160 - i_ * 12))
        d.polygon([(x0_ + 7, y0_ + 90), (x0_ + 32, y0_ + 46 + i_ * 4), (x0_ + 58, y0_ + 62), (x0_ + 81, y0_ + 38), (x0_ + 81, y0_ + 90)],
                  fill=(55 + i_ * 8, 55 + i_ * 8, 58 + i_ * 7))                                                  # 산·지붕 흑백 풍경
        d.ellipse([x0_ + 40, y0_ + 2, x0_ + 48, y0_ + 10], fill=(195, 45, 40))                                    # 압정
    cells.append(BS.age(im, 0.25))
    cells.append(squares([("暗室中", (0.14, 0.12, 0.12), (0.96, 0.22, 0.16), (0.85, 0.18, 0.14), False),          # 26 [0] 암실 경고
                          ("1F", (0.95, 0.95, 0.92), (0.15, 0.26, 0.48), (0.15, 0.26, 0.48), False),             #    [1] 1F
                          ("2F", (0.95, 0.95, 0.92), (0.15, 0.26, 0.48), (0.15, 0.26, 0.48), False),             #    [2] 2F
                          ("3F", (0.95, 0.95, 0.92), (0.15, 0.26, 0.48), (0.15, 0.26, 0.48), False)]))           #    [3] 3F
    im = squares([(None, (0.95, 0.95, 0.92), None, None, False),                                                 # 27 [0] 학교 시계(원형)
                  ("朝", (0.18, 0.26, 0.22), (0.92, 0.84, 0.56), (0.92, 0.84, 0.56), False),                     #    [1] 교장(校章)
                  ("屋上", (0.95, 0.92, 0.22), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False),                   #    [2] 屋上/주의
                  ("消火栓", (0.76, 0.14, 0.12), (1, 1, 1), (0.95, 0.95, 0.95), False)])                         #    [3] 소화전
    d = ImageDraw.Draw(im)
    d.ellipse([4, 4, 124, 124], fill=(248, 248, 244), outline=(36, 40, 44), width=6)
    for k_ in range(12):
        a_ = k_ * np.pi / 6.0; r0_ = 42 if k_ % 3 == 0 else 48
        d.line([(64 + np.sin(a_) * r0_, 64 - np.cos(a_) * r0_), (64 + np.sin(a_) * 55, 64 - np.cos(a_) * 55)],
               fill=(28, 30, 32), width=4 if k_ % 3 == 0 else 2)
    d.line([(64, 64), (64 + 28, 64 + 12)], fill=(20, 20, 22), width=5)                                           # 시침 (3:40 방과후)
    d.line([(64, 64), (64 - 38, 64 + 22)], fill=(20, 20, 22), width=3)                                           # 분침
    d.ellipse([59, 59, 69, 69], fill=(28, 30, 32))
    cells.append(im)
    # 28~31 신사·사찰(hero_shrine.py): 朝霧神社·水神·朝霧寺(지어낸 이름)
    cells.append(board("朝霧神社", (0.10, 0.08, 0.07), (0.94, 0.80, 0.42), (0.68, 0.54, 0.24), BS.MIN))           # 28 신사 현판(배전·도리이)
    cells.append(squares([("朝霧神社", (0.76, 0.74, 0.70), (0.16, 0.15, 0.14), None, True),                      # 29 [0] 사호표(세로 돌비석)
                          ("奉納", (0.94, 0.90, 0.78), (0.14, 0.10, 0.08), (0.55, 0.20, 0.14), True),            #    [1] 봉납
                          ("おみくじ", (0.95, 0.93, 0.86), (0.68, 0.14, 0.10), (0.68, 0.14, 0.10), False),       #    [2] 오미쿠지
                          ("手水舎", (0.24, 0.18, 0.13), (0.94, 0.90, 0.80), (0.52, 0.42, 0.28), False)]))       #    [3] 데미즈야
    im = Image.new("RGB", (cw, ch), (218, 198, 162)); d = ImageDraw.Draw(im)                                     # 30 신사 유래·안내 나무판
    d.rectangle([6, 6, cw - 7, ch - 7], outline=(72, 52, 34), width=5)
    BS.fit_text(d, "朝霧神社  由緒・参拝案内", (24, 12, cw - 24, 58), BS.MIN, (0.14, 0.10, 0.08))
    BS.fit_text(d, "例大祭 十月  二拝二拍手一拝", (34, 66, cw - 34, 112), BS.MIN, (0.24, 0.18, 0.14))
    cells.append(BS.age(im, 0.35))
    cells.append(squares([("授与所", (0.95, 0.92, 0.84), (0.16, 0.12, 0.10), (0.35, 0.24, 0.16), False),         # 31 [0] 수여소(사무소)
                          ("絵馬", (0.86, 0.74, 0.52), (0.18, 0.12, 0.08), (0.55, 0.38, 0.20), False),           #    [1] 에마
                          ("水神", (0.76, 0.75, 0.71), (0.14, 0.14, 0.14), None, True),                          #    [2] 수신 비석
                          ("朝霧寺", (0.14, 0.11, 0.09), (0.92, 0.82, 0.52), (0.62, 0.50, 0.26), False)]))       #    [3] 아사기리 절 현판
    # 32~35 주택가·고가 아래(hero_town.py): 朝霧湯·あさぎり軒·防火水槽·朝霧町内会·あさぎり公園(모두 지어낸 이름)
    cells.append(board("朝霧湯  天然湧水風呂", (0.12, 0.20, 0.34), (0.97, 0.94, 0.84), (0.86, 0.78, 0.54), BS.MIN))  # 32 목욕탕 간판
    cells.append(squares([("ゆ", (0.14, 0.22, 0.42), (0.97, 0.96, 0.92), (0.94, 0.92, 0.86), False),             # 33 [0] 목욕탕 포렴 'ゆ'
                          ("防火水槽", (0.82, 0.14, 0.12), (0.98, 0.96, 0.88), (0.96, 0.84, 0.18), False),       #    [1] 방화수조 표지
                          ("あさぎり軒", (0.86, 0.22, 0.16), (0.98, 0.95, 0.86), (0.18, 0.12, 0.10), False),     #    [2] 고가 아래 선술집
                          ("高架下倉庫", (0.94, 0.80, 0.16), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False)]))   #    [3] 고가 아래 창고 표지
    im = Image.new("RGB", (cw, ch), (196, 174, 138)); d = ImageDraw.Draw(im)                                     # 34 동네 게시판
    d.rectangle([5, 5, cw - 6, ch - 6], outline=(62, 46, 30), width=5)
    d.rectangle([16, 14, 170, 112], fill=(246, 244, 236), outline=(70, 68, 62), width=2)
    BS.fit_text(d, "朝霧町内会", (22, 20, 164, 58), BS.GOTH[2], (0.16, 0.26, 0.46))
    BS.fit_text(d, "回覧・清掃", (24, 64, 162, 102), BS.GOTH[2], (0.24, 0.22, 0.20))
    d.rectangle([184, 14, 344, 112], fill=(252, 242, 212), outline=(140, 75, 35), width=2)
    BS.fit_text(d, "火の用心", (194, 22, 334, 68), BS.GOTH[2], (0.78, 0.14, 0.12))
    BS.fit_text(d, "消防団", (204, 72, 324, 106), BS.GOTH[2], (0.25, 0.18, 0.14))
    d.rectangle([358, 14, 496, 112], fill=(232, 244, 232), outline=(45, 95, 55), width=2)
    BS.fit_text(d, "ごみ分別", (366, 24, 488, 66), BS.GOTH[2], (0.14, 0.40, 0.22))
    BS.fit_text(d, "火・金曜", (372, 70, 482, 104), BS.GOTH[2], (0.22, 0.24, 0.22))
    cells.append(BS.age(im, 0.30))
    im = squares([("あさぎり公園", (0.20, 0.46, 0.28), (0.96, 0.96, 0.92), (0.90, 0.92, 0.86), False),            # 35 [0] 동네 공원 표지
                  (None, (0.94, 0.95, 0.96), None, None, False),                                                 #    [1] 자판기 진열창(가상 음료)
                  ("消火栓", (0.78, 0.14, 0.12), (0.98, 0.98, 0.96), (0.96, 0.96, 0.94), False),                 #    [2] 소화전 호스함
                  ("頭上注意", (0.96, 0.82, 0.14), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False)])              #    [3] 고가 아래 머리조심
    d = ImageDraw.Draw(im)
    # 35 [1] 자판기 내부 3단 가상 캔 진열(실존 브랜드 없음)
    can_cols = [(210, 62, 58), (60, 142, 206), (78, 166, 92), (228, 178, 56), (138, 92, 62), (234, 232, 224)]
    for row_ in range(3):
        yy = 12 + row_ * 38
        d.rectangle([134, yy + 22, 250, yy + 30], fill=(70, 118, 192) if row_ < 2 else (196, 66, 54))            # つめたい / あたたかい 띠
        for c_ in range(6):
            cx_ = 138 + c_ * 18
            d.rectangle([cx_, yy + 4, cx_ + 13, yy + 21], fill=can_cols[(row_ * 2 + c_) % len(can_cols)], outline=(50, 50, 52))
    cells.append(im)
    # 36~39 아사기리역(hero_station.py): 朝霧駅·駅名標·홈/개찰구 표지·LED 발차표(모두 가상 노선 朝霧線)
    im = Image.new("RGB", (cw, ch), (24, 62, 52)); d = ImageDraw.Draw(im)                                        # 36 朝霧駅 정면 역명판
    d.rectangle([6, 6, cw - 7, ch - 7], outline=(232, 236, 232), width=4)
    BS.fit_text(d, "朝 霧 駅", (40, 12, cw - 40, 82), BS.GOTH[2], (0.97, 0.98, 0.96))
    BS.fit_text(d, "ASAGIRI STATION  朝霧線", (70, 84, cw - 70, 118), BS.GOTH[2], (0.82, 0.92, 0.86))
    cells.append(BS.age(im, 0.15))
    im = Image.new("RGB", (cw, ch), (244, 245, 242)); d = ImageDraw.Draw(im)                                     # 37 승강장 역명표(駅名標)
    d.rectangle([0, 74, cw, 92], fill=(28, 108, 66))
    d.rectangle([232, 74, 280, 92], fill=(224, 152, 34))
    BS.fit_text(d, "あさぎり", (140, 6, 372, 54), BS.GOTH[2], (0.10, 0.12, 0.11))
    BS.fit_text(d, "朝 霧", (196, 50, 316, 74), BS.GOTH[2], (0.22, 0.24, 0.23))
    BS.fit_text(d, "← にしがはら", (14, 94, 190, 122), BS.GOTH[2], (0.18, 0.20, 0.18))
    BS.fit_text(d, "しおみ →", (322, 94, 498, 122), BS.GOTH[2], (0.18, 0.20, 0.18))
    cells.append(BS.age(im, 0.12))
    cells.append(squares([("1番線\n西ヶ原", (0.14, 0.44, 0.26), (0.98, 0.98, 0.96), (0.92, 0.96, 0.94), False),  # 38 [0] 1번 승강장
                          ("2番線\n汐見", (0.14, 0.34, 0.56), (0.98, 0.98, 0.96), (0.92, 0.95, 0.98), False),    #    [1] 2번 승강장
                          ("きっぷ\nうりば", (0.16, 0.32, 0.46), (0.98, 0.98, 0.96), (0.90, 0.92, 0.94), False), #    [2] 매표소
                          ("改札口", (0.92, 0.78, 0.16), (0.12, 0.12, 0.12), (0.14, 0.14, 0.14), False)]))       #    [3] 개찰구
    im = Image.new("RGB", (cw, ch), (20, 22, 24)); d = ImageDraw.Draw(im)                                        # 39 LED 발차 안내판(発車標)
    d.rectangle([5, 5, cw - 6, ch - 6], outline=(88, 92, 96), width=4)
    d.line([(12, 64), (cw - 12, 64)], fill=(54, 58, 62), width=2)
    BS.fit_text(d, "1番線  15:42  普通  西ヶ原", (20, 14, cw - 20, 56), BS.GOTH[2], (0.98, 0.70, 0.24))
    BS.fit_text(d, "2番線  15:48  普通  汐  見", (20, 72, cw - 20, 114), BS.GOTH[2], (0.46, 0.92, 0.52))
    cells.append(im)
    # 40~41 도로·신호·횡단보도(hero_roads.py·hero_transit.py)
    im = squares([(None, (0.84, 0.85, 0.84), None, None, False),                                                 # 40 [0] 止まれ 역삼각 표지
                  ("押しボタン\n信号", (0.96, 0.97, 0.98), (0.08, 0.24, 0.56), (0.08, 0.24, 0.56), False),       #    [1] 보행자 버튼 신호
                  ("通学路\n注意", (0.97, 0.94, 0.24), (0.12, 0.14, 0.12), (0.14, 0.46, 0.24), False),           #    [2] 스쿨존 주의
                  ("バス\n専用", (0.08, 0.24, 0.56), (0.98, 0.98, 0.96), (0.96, 0.96, 0.94), False)])            #    [3] 버스 전용
    d = ImageDraw.Draw(im)
    d.polygon([(8, 12), (120, 12), (64, 118)], fill=(208, 36, 32), outline=(248, 248, 246))
    d.polygon([(16, 18), (112, 18), (64, 108)], fill=(208, 36, 32), outline=(248, 248, 246), width=3)
    BS.fit_text(d, "止まれ", (26, 24, 102, 62), BS.GOTH[2], (0.98, 0.98, 0.96))
    cells.append(BS.age(im, 0.12))
    cells.append(plain("朝霧駅東口", (0.08, 0.24, 0.56), (0.98, 0.98, 0.96), (0.95, 0.96, 0.98), "Asagiri-eki Higashiguchi"))  # 41 교차로 지명판
    # 42~45 학교 보강(hero_school.py·hero_transit.py): 교실명판·암실 경고·현상 공정표·체육관 현수막
    cells.append(squares([(t, (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False)                 # 42 교실명 패 넷
                          for t in ("1-1", "2-1", "3-1", "図書室")]))
    cells.append(squares([("音楽室", (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False),         # 43 [0] 음악실
                          ("保健室", (0.96, 0.96, 0.93), (0.14, 0.44, 0.24), (0.14, 0.44, 0.24), False),         #    [1] 보건실
                          ("使用中は\n開けない", (0.98, 0.96, 0.92), (0.80, 0.12, 0.10), (0.80, 0.12, 0.10), False),  # [2] 암실 경고
                          ("職員\n駐車場", (0.96, 0.96, 0.92), (0.14, 0.22, 0.36), (0.14, 0.22, 0.36), False)])) #    [3] 교직원 주차장
    im = Image.new("RGB", (cw, ch), (236, 232, 218)); d = ImageDraw.Draw(im)                                     # 44 암실 현상 공정표
    d.rectangle([5, 5, cw - 6, ch - 6], outline=(52, 48, 44), width=4)
    BS.fit_text(d, "暗室作業  現像 → 停止 → 定着 → 水洗", (20, 12, cw - 20, 62), BS.GOTH[2], (0.14, 0.12, 0.12))
    BS.fit_text(d, "20℃基準 :  1分半  /  30秒  /  5分  /  水洗20分", (24, 68, cw - 24, 114), BS.GOTH[2], (0.28, 0.16, 0.14))
    cells.append(BS.age(im, 0.25))
    im = Image.new("RGB", (cw, ch), (242, 240, 232)); d = ImageDraw.Draw(im)                                     # 45 체육관 축하 현수막
    d.rectangle([6, 6, cw - 7, ch - 7], outline=(176, 36, 32), width=5)
    BS.fit_text(d, "祝", (20, 14, 108, ch - 14), BS.MIN, (0.76, 0.14, 0.12))
    BS.fit_text(d, "陸上部  県大会出場", (118, 16, cw - 20, ch - 16), BS.MIN, (0.12, 0.12, 0.14))
    cells.append(BS.age(im, 0.20))
    # 46~47 틈새 골목 비밀 공간(hero_alleys.py): 반지하 카메라·커피 + 2층 고서·찻집(모두 지어낸 이름)
    cells.append(board("地下珈琲・中古カメラ  霧屋", (0.16, 0.11, 0.08), (0.94, 0.82, 0.56), (0.72, 0.56, 0.30), BS.MIN))  # 46 비밀 반지하
    cells.append(board("古書と珈琲  あさぎり二階", (0.93, 0.90, 0.82), (0.14, 0.20, 0.32), (0.24, 0.30, 0.42), BS.MIN))    # 47 비밀 2층 가게
    # 48~49 뒷산 비밀 공간·고속도로 터널(hero_mountain.py)
    cells.append(BS.age(squares([("立入禁止", (0.92, 0.90, 0.85), (0.76, 0.12, 0.10), (0.76, 0.12, 0.10), True),          # 48 [0] 금족지 출입금지
                                 ("危険\n落石注意", (0.94, 0.80, 0.16), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False),   #    [1] 동굴 낙석주의
                                 ("第3\n観測室", (0.36, 0.38, 0.36), (0.92, 0.90, 0.82), (0.20, 0.22, 0.20), False),      #    [2] 지하 방공호/관측실
                                 ("朝霧山\n遊歩道", (0.86, 0.78, 0.62), (0.16, 0.12, 0.08), (0.36, 0.26, 0.16), False)]), 0.35))
    cells.append(plain("朝霧トンネル", (0.10, 0.34, 0.20), (0.98, 0.98, 0.96), (0.94, 0.96, 0.94), "延長 840m  ASAGIRI TUNNEL"))  # 49 고속도로 터널 명판
    # 50~51 고가 하부 관리자 통로 · 뒷산 추가 명소 · 학교 추가 교실명판
    cells.append(BS.age(squares([("関係者以外\n立入禁止", (0.95, 0.80, 0.14), (0.78, 0.10, 0.08), (0.12, 0.12, 0.12), False),  # 50 [0] 고가 관리통로 경고
                                 ("朝霧無線\n中継所", (0.92, 0.93, 0.90), (0.14, 0.24, 0.38), (0.18, 0.28, 0.42), False),     #    [1] 서쪽 능선 중계철탑
                                 ("山林監視所\n火気厳禁", (0.94, 0.92, 0.84), (0.76, 0.14, 0.10), (0.28, 0.22, 0.14), False), #    [2] 남쪽 산림 감시탑
                                 ("旧朝霧配水池\n明治41年", (0.88, 0.85, 0.76), (0.24, 0.18, 0.14), (0.44, 0.28, 0.20), False)]), 0.25))  # [3] 메이지 배수지
    cells.append(squares([("1-2", (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False),                         # 51 [0] 1-2 교실
                          ("2-2", (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False),                         #    [1] 2-2 교실
                          ("美術室", (0.96, 0.96, 0.93), (0.16, 0.26, 0.42), (0.16, 0.26, 0.42), False),                      #    [2] 미술실
                          ("食堂", (0.96, 0.94, 0.88), (0.64, 0.24, 0.12), (0.64, 0.24, 0.12), False)]))                      #    [3] 식당
    # 52~53 수도고속도로(首都高) 하부 교각 번호판 · 높이제한 · 방재창고 · 고가교 명판(hero_mountain.py)
    cells.append(BS.age(squares([("朝霧線\nP-4", (0.94, 0.96, 0.98), (0.10, 0.26, 0.54), (0.10, 0.26, 0.54), False),         # 52 [0] 교각 번호판
                                 ("高さ制限\n4.2m", (0.96, 0.82, 0.14), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False),      #    [1] 높이제한 4.2m
                                 ("防災倉庫\n朝霧町", (0.96, 0.96, 0.94), (0.78, 0.14, 0.12), (0.78, 0.14, 0.12), False),    #    [2] 방재창고
                                 ("高架下\n管理区", (0.14, 0.42, 0.24), (0.96, 0.98, 0.96), (0.92, 0.96, 0.94), False)]), 0.18))  # [3] 고가하 관리구
    cells.append(plain("朝霧高架橋", (0.10, 0.28, 0.52), (0.98, 0.98, 0.96), (0.92, 0.95, 0.98), "ASAGIRI VIADUCT  P-1〜P-10"))  # 53 고가교 명판
    # 54~56 학교 전 층 특별실·지하 공간 표지(hero_school.py)
    cells.append(squares([(t, (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False)                             # 54 [0..3] 특별실 A
                          for t in ("家庭科室", "化学室", "生物室", "視聴覚室")]))
    cells.append(squares([(t, (0.96, 0.96, 0.93), (0.12, 0.14, 0.16), (0.22, 0.32, 0.26), False)                             # 55 [0..3] 특별실 B
                          for t in ("生徒会室", "書道室", "会議室", "放送室")]))
    cells.append(BS.age(squares([("地下\nボイラー室", (0.94, 0.80, 0.16), (0.12, 0.12, 0.12), (0.12, 0.12, 0.12), False),    # 56 [0] 지하 보일러실
                                 ("旧校史\n資料倉庫", (0.90, 0.86, 0.78), (0.22, 0.16, 0.12), (0.34, 0.26, 0.18), False),    #    [1] 옛 학교 기록창고
                                 ("進路\n資料室", (0.96, 0.96, 0.93), (0.14, 0.24, 0.38), (0.14, 0.24, 0.38), False),        #    [2] 진로자료실
                                 ("火気厳禁", (0.82, 0.14, 0.12), (0.98, 0.98, 0.96), (0.96, 0.96, 0.94), False)]), 0.20))   #    [3] 화기엄금
    # 57~59 아사기리역 내부 정밀 간판(hero_station.py): 매점·운임표·승차위치/시각표/역무실
    cells.append(plain("あさぎり売店", (0.12, 0.44, 0.28), (0.98, 0.96, 0.88), (0.94, 0.88, 0.40), "KIOSK  新聞・飲料・おみやげ"))   # 57 역 매점
    im = Image.new("RGB", (cw, ch), (242, 244, 240)); d = ImageDraw.Draw(im)                                                  # 58 朝霧線 운임표
    d.rectangle([5, 5, cw - 6, ch - 6], outline=(24, 62, 52), width=4)
    d.rectangle([5, 5, cw - 6, 42], fill=(24, 62, 52))
    BS.fit_text(d, "朝霧線  運賃表  FARE MAP", (20, 8, cw - 20, 38), BS.GOTH[2], (0.97, 0.98, 0.96))
    BS.fit_text(d, "西ヶ原 ¥160   ←   [朝 霧]   →   汐見 ¥160   →   浜町 ¥210", (16, 54, cw - 16, 114), BS.GOTH[2], (0.12, 0.14, 0.14))
    cells.append(BS.age(im, 0.10))
    cells.append(squares([("乗車位置\n1両目", (0.14, 0.46, 0.28), (0.98, 0.98, 0.96), (0.94, 0.96, 0.94), False),            # 59 [0] 승차위치 1량
                          ("乗車位置\n2両目", (0.14, 0.34, 0.56), (0.98, 0.98, 0.96), (0.94, 0.96, 0.98), False),            #    [1] 승차위치 2량
                          ("時刻表\n朝霧線", (0.96, 0.96, 0.93), (0.12, 0.22, 0.36), (0.18, 0.30, 0.46), False),             #    [2] 시각표
                          ("駅務室", (0.16, 0.32, 0.46), (0.98, 0.98, 0.96), (0.90, 0.94, 0.96), False)]))                   #    [3] 역무실
    for i, im in enumerate(cells):
        A.paste(im, ((i % cols) * cw, (i // cols) * ch))
    A.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/gen/p_atlas_hero_Color.png"))
    print("p_atlas_hero")


ALL = [doban, tile100, hero_signs]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want: f()
