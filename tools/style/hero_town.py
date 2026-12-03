# 주택가·고가 아래 구역 (hero_shops.py 가 exec 로 읽음, 같은 전역 공유).
# 1) 朝霧湯 (銭湯 -82.0, -40.0): 쇼와 30년대 궁조리(宮造り) 목욕탕 + 16m 벽돌 굴뚝 + 'ゆ' 포렴 + 자전거·자판기.
# 2) 高架下 (都市高速 교각 #3 -74,-100 / #9 -92,-39): 고가 아래 창고(高架下倉庫)·선술집/라멘(あさぎり軒)·자전거 거치대·주차장·위험 띠·나트륨등.
# 3) 火の見櫓 (-2.0, 44.0) + 防火水槽 (22.0, 42.0): 철골 화재 망루(반쇼·사이렌·사다리) + 소화전함 + 마을 게시판 + 방화수조.
# 4) あさぎり公園 (踊り場 65.7, 97.0): 동네 작은 공원(2인 그네·모래터·식수대 WaterTap·벤치·공원등·게시판).
# 5) 地蔵堂 (-6.0, -8.0) & 祠(枡形 30.0, 6.0): 빨간 턱받이 지장보살 + 길모퉁이 작은 사당.
# 6) 주택가 골목 생활 소품: 커브미러·가상 음료 자판기·우체통·쓰레기장·마을 게시판.


def _vending(x, z, y, yaw=0.0, body_col=(0.92, 0.93, 0.94)):
    """가상 음료 자판기(실존 브랜드 없음, 아틀라스 35[1] 가상 캔 진열)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    fb(F, "car_paint", 0, y + 0.92, 0, 1.02, 1.84, 0.68, body_col)
    fb(F, "metal_dark", 0, y + 0.04, 0, 1.00, 0.08, 0.64, (0.20, 0.21, 0.22))
    fb(F, "metal_dark", 0, y + 0.34, 0.345, 0.72, 0.26, 0.03, (0.14, 0.15, 0.16))                # 꺼내는 입구
    dsub(F.P(0, y + 1.24, 0.346), 0.88, 0.88, F.r, 35, 1)                                       # 가상 캔 3단 진열창
    fb(F, "lamp", 0, y + 1.72, 0.345, 0.84, 0.10, 0.02, (0.95, 0.97, 1.0))                      # 위 형광 띠
    hcol(F, -0.54, 0.54, -0.36, 0.36, y - 0.1, y + 1.86)
    HERO_LIGHTS.append(dict(pos=list(F.P(0, y + 1.35, 0.55)), color="#e8f3ff", range=3.5, energy=0.45, shadow=False))


def _curve_mirror(x, z, y, yaw=0.0):
    """길모퉁이 커브미러(주황색 테두리 + 볼록 거울 + 철제 기둥)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    cyl("metal_light", (x, y - 0.2, z), (0, 1, 0), 3.15, 0.045, n=8, col=(0.76, 0.77, 0.78))
    cyl("paint_metal", (x, y + 1.15, z), (0, 1, 0), 0.55, 0.052, n=8, col=(0.94, 0.82, 0.14))   # 노란 주의 띠
    cyl("car_paint", F.P(0, y + 2.88, 0.08), (F.n[0], 0, F.n[1]), 0.10, 0.42, n=14, col=(0.92, 0.42, 0.12))  # 주황 갓
    cyl("glass", F.P(0, y + 2.88, 0.18), (F.n[0], 0, F.n[1]), 0.03, 0.36, n=14, col=(0.82, 0.88, 0.92))      # 거울면
    scol(x - 0.10, x + 0.10, y - 0.1, y + 3.0, z - 0.10, z + 0.10)


def _notice_board(x, z, y, yaw=0.0):
    """동네 나무 게시판(朝霧町内会, 아틀라스 34)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    for su in (-0.82, 0.82): fb(F, "wood_dark", su, y + 1.02, 0, 0.09, 2.04, 0.09)
    fb(F, "wood_dark", 0, y + 1.35, 0, 1.76, 0.76, 0.07)
    decal("hero", F.P(0, y + 1.35, 0.042), 1.64, 0.44, F.r, 34)
    fb(F, "tin", 0, y + 1.88, 0.02, 1.98, 0.06, 0.48, (0.36, 0.40, 0.44), rx=-0.22)
    hcol(F, -0.92, 0.92, -0.18, 0.18, y - 0.1, y + 1.95)


def _postbox(x, z, y, yaw=0.0):
    """빨간 둥근/사각 우체통."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    cyl("metal_dark", (x, y, z), (0, 1, 0), 0.78, 0.06, n=8)
    fb(F, "mail_red", 0, y + 1.12, 0, 0.44, 0.66, 0.38)
    fb(F, "metal_dark", 0, y + 1.28, 0.195, 0.28, 0.05, 0.02)
    hcol(F, -0.25, 0.25, -0.24, 0.24, y - 0.1, y + 1.48)


def _trash_cage(x, z, y, yaw=0.0):
    """동네 쓰레기 집적장(접이식 철망 + 흰/파란 봉투)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    for su in (-0.75, 0.75):
        fb(F, "metal_light", su, y + 0.48, 0, 0.04, 0.96, 0.92, (0.48, 0.62, 0.78))
    fb(F, "metal_light", 0, y + 0.48, -0.46, 1.50, 0.96, 0.04, (0.48, 0.62, 0.78))
    fb(F, "metal_light", 0, y + 0.96, 0, 1.52, 0.04, 0.92, (0.48, 0.62, 0.78))
    for k_, col_ in enumerate(((0.94, 0.94, 0.92), (0.86, 0.92, 0.96), (0.94, 0.92, 0.84))):
        blob("plastic", F.P(-0.36 + k_ * 0.36, y + 0.24, 0.0), (0.20, 0.22, 0.20), sub=1, rough=0.22, seed=x + k_, col=col_)
    hcol(F, -0.78, 0.78, -0.48, 0.48, y - 0.1, y + 1.0)


def _bike_simple(x, z, y, yaw=0.0, col=(0.24, 0.42, 0.62)):
    """간결한 동네 자전거(바퀴 2 + 프레임 + 핸들 + 바구니)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    for su in (-0.52, 0.52):
        cyl("metal_dark", F.P(su, y + 0.32, 0), (F.n[0], 0, F.n[1]), 0.05, 0.31, n=10, col=(0.12, 0.12, 0.13))
    fb(F, "car_paint", 0, y + 0.54, 0, 0.92, 0.05, 0.04, col)
    fb(F, "car_paint", -0.35, y + 0.68, 0, 0.05, 0.42, 0.04, col)
    fb(F, "car_paint", 0.38, y + 0.76, 0, 0.05, 0.56, 0.04, col)
    fb(F, "metal_dark", -0.35, y + 0.90, 0, 0.22, 0.06, 0.14)                                  # 안장
    fb(F, "metal_light", 0.38, y + 1.02, 0, 0.04, 0.04, 0.50)                                   # 핸들바
    fb(F, "metal_dark", 0.56, y + 0.86, 0, 0.24, 0.22, 0.30, (0.30, 0.32, 0.34))                # 앞 바구니


def _kei_car(x, z, y, yaw=0.0, col=(0.88, 0.86, 0.80)):
    """소형 경차(고가 아래 주차장용)."""
    F = mkface((x, z), (math.sin(yaw), math.cos(yaw)), 1.0)
    fb(F, "car_paint", 0, y + 0.56, 0, 3.25, 0.68, 1.44, col)
    fb(F, "car_paint", -0.18, y + 1.12, 0, 1.95, 0.56, 1.32, col)
    fb(F, "glass", -0.18, y + 1.14, 0, 1.84, 0.42, 1.35)
    for su in (-1.05, 1.05):
        for so in (-0.68, 0.68):
            cyl("metal_dark", F.P(su, y + 0.26, so), (F.n[0], 0, F.n[1]), 0.16, 0.26, n=10, col=(0.12, 0.12, 0.13))
    hcol(F, -1.65, 1.65, -0.76, 0.76, y - 0.1, y + 1.45)


# ------------------------------------------------------------------ 1. 朝霧湯 (銭湯 -82.0, -40.0)
def sento_bathhouse(b):
    """쇼와 30년대 목욕탕(朝霧湯): 서쪽(谷の道·고가 아래 방향)을 보고 선 궁조리(宮造り) 입구 + 16m 벽돌 굴뚝 + 'ゆ' 포렴."""
    G = _hero_frame(b); f = min(G["F"], key=lambda x: x.n[0])                                   # 서쪽(x-) 정면!
    HERO_POLY.append(_grow(b["p"], 0.15))
    L = f.L; alongU = abs(f.n[0] * G["U"][0] + f.n[1] * G["U"][1]) > 0.7
    D_ = 2 * G["hu"] if alongU else 2 * G["hv"]
    y0 = b["y"]; DEP = 1.6                                                                      # 앞마당 1.6m 들임(도로 여유 확보)
    ye = y0 + 4.4
    # 본관 덩어리(회벽 + 아래쪽 검정 焼杉 판벽 + 높은 환기창)
    fb(f, "shikkui", 0, (y0 + ye) / 2, -(DEP + D_) / 2, L - 0.4, ye - y0, D_ - DEP, (0.93, 0.91, 0.86))
    fb(f, "wood_dark", 0, y0 + 0.85, -(DEP + D_) / 2, L - 0.34, 1.7, D_ - DEP + 0.06)
    hcol(f, -L / 2 + 0.15, L / 2 - 0.15, -D_, -DEP + 0.05, y0 - 0.4, ye)
    # 앞마당 포석 바닥(접근 가능)
    fb(f, "stone_cut", 0, y0 + 0.02, -DEP / 2, L - 0.4, 0.08, DEP + 0.2, (0.74, 0.73, 0.70))
    # 중앙 궁조리 현관 포치(破風 지붕 + 나무 기둥 + 유리 미닫이 + 'ゆ' 남색 포렴 + '朝霧湯' 간판!)
    pw = 3.8; pye = y0 + 3.15
    for su in (-pw / 2, pw / 2):
        fb(f, "wood_dark", su, (y0 + pye) / 2, -0.35, 0.18, pye - y0, 0.18)
        hcol(f, su - 0.12, su + 0.12, -0.5, -0.2, y0, pye)
    fb(f, "wood_dark", 0, y0 + 2.55, -DEP + 0.06, 2.8, 0.12, 0.10)                              # 출입구 상인방
    fb(f, "glass", 0, y0 + 1.25, -DEP + 0.04, 2.6, 2.45, 0.05)                                  # 유리 미닫이
    for su in (-0.85, 0.0, 0.85): fb(f, "wood_dark", su, y0 + 1.25, -DEP + 0.07, 0.06, 2.45, 0.06)
    # 남색 'ゆ' 포렴(4폭)
    for k_ in range(4):
        u_ = -1.05 + k_ * 0.70
        fb(f, "cloth", u_, y0 + 2.02, -DEP + 0.22, 0.62, 0.82, 0.025, (0.14, 0.22, 0.42))
    dsub(f.P(-0.35, y0 + 2.04, -DEP + 0.24), 0.56, 0.56, f.r, 33, 0)                            # 'ゆ'
    dsub(f.P(0.35, y0 + 2.04, -DEP + 0.24), 0.56, 0.56, f.r, 33, 0)                             # 'ゆ'
    # 현관 위 '朝霧湯  天然湧水風呂' 큰 간판 + 따뜻한 처마등
    fb(f, "wood_dark", 0, pye + 0.18, -0.24, 3.2, 0.62, 0.08)
    decal("hero", f.P(0, pye + 0.18, -0.19), 3.0, 0.52, f.r, 32)                                # 朝霧湯 간판
    for su in (-1.35, 1.35):
        cyl("lamp", f.P(su, pye - 0.42, -0.55), (0, 1, 0), 0.34, 0.11, n=10, col=(1.0, 0.88, 0.64))
    HERO_LIGHTS.append(dict(pos=list(f.P(0, y0 + 2.5, -0.75)), color="#ffd492", range=7.0, energy=1.1, shadow=False))
    # 앞마당 좌우: 나무 벤치(남쪽) + 음료 자판기(북쪽) + 자전거 2대
    fb(f, "wood", -3.4, y0 + 0.44, -DEP + 0.35, 1.6, 0.07, 0.42, (0.58, 0.44, 0.30))
    for du in (-0.65, 0.65): fb(f, "wood_dark", -3.4 + du, y0 + 0.22, -DEP + 0.35, 0.08, 0.44, 0.36)
    vp = f.P(3.4, y0, -DEP + 0.42)
    _vending(vp[0], vp[2], y0, yaw=f.yaw, body_col=(0.94, 0.90, 0.82))
    bp1 = f.P(-4.6, y0, -DEP + 0.55); _bike_simple(bp1[0], bp1[2], y0, yaw=f.yaw + 0.25, col=(0.24, 0.44, 0.62))
    bp2 = f.P(-3.9, y0, -DEP + 0.95); _bike_simple(bp2[0], bp2[2], y0, yaw=f.yaw - 0.15, col=(0.68, 0.26, 0.24))
    # 본관 깊은 맞배 기와지붕 + 현관 박공 지붕(破風)
    hc = f.P(0, 0, -(DEP + D_) / 2)
    roof_gable(hc[0], hc[2], (D_ - DEP) / 2 + 0.3, L / 2 + 0.2, ye, 0.48, 0.8, 0.5, f.yaw + math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    pc = f.P(0, 0, -(DEP + 0.2) / 2)
    roof_gable(pc[0], pc[2], pw / 2 + 0.3, DEP / 2 + 0.3, pye, 0.46, 0.45, 0.35, f.yaw, "tile", rafters=False, gutter=False, wave_seg=0)
    # 16 m 벽돌 굴뚝(煙突, 뒷편 남동 구석 — 동네 어디서나 보이는 랜드마크!)
    chp = f.P(-L / 2 + 1.5, y0, -D_ + 1.4)
    box("stone_cut", (chp[0], y0 + 1.1, chp[2]), (1.65, 2.2, 1.65), None, (0.64, 0.63, 0.60))
    cyl("brick", (chp[0], y0 + 2.1, chp[2]), (0, 1, 0), 14.2, 0.62, 0.34, n=12, col=(0.76, 0.44, 0.34))
    for ry in (5.0, 9.0, 13.0, 16.0):
        cyl("metal_dark", (chp[0], y0 + ry, chp[2]), (0, 1, 0), 0.14, 0.64 - (ry - 2.0) * 0.019, n=12)
    print("[town] sento Asagiri-yu + 16m chimney built")


# ------------------------------------------------------------------ 2. 고가 아래(高架下) 생활 공간
def under_viaduct():
    """都市高速 교각 #3(-74, -100, 평지) & 교각 #9(-91.8, -38.8, 문형) 아래 채우기:
    창고(高架下倉庫)·포장마차/선술집(あさぎり軒)·자전거 거치대·주차장·위험 띠·나트륨등."""
    # ---- A. 교각 #3 (-74.0, -100.1, y = 0.60, 평지) 일대
    y3 = hg(-74.0, -100.1)
    # 교각 #3 하단 노랑/검정 위험 띠 + '頭上注意' (실제 교각 1.6m 바깥으로 감쌈)
    for k_ in range(4):
        c_ = (0.94, 0.80, 0.14) if k_ % 2 == 0 else (0.14, 0.14, 0.15)
        box("car_paint", (-74.0, y3 + 0.35 + k_ * 0.32, -100.1), (1.82, 0.30, 1.82), rot(-1.43), c_)
    dsub((-74.0, y3 + 1.98, -99.16), 0.58, 0.58, rot(0.0), 35, 3)                               # 頭上注意
    # 고가 아래 함석 창고 2동(교각 #3 서쪽 -77.6, -98.8 / 동쪽 -70.6, -99.2)
    for sx, sz, tag_s in ((-77.6, -98.8, True), (-70.6, -99.2, False)):
        ys = hg(sx, sz)
        sbox("tin", sx - 2.1, sx + 2.1, ys - 0.1, ys + 2.65, sz - 1.7, sz + 1.7, (0.64, 0.66, 0.68))
        sbox("metal_dark", sx - 1.5, sx + 1.5, ys + 0.05, ys + 2.15, sz + 1.68, sz + 1.74, (0.42, 0.45, 0.48))  # 셔터
        for ry in np.linspace(ys + 0.25, ys + 2.0, 9):
            sbox("metal_light", sx - 1.48, sx + 1.48, ry - 0.015, ry + 0.015, sz + 1.73, sz + 1.76)
        sbox("tin", sx - 2.3, sx + 2.3, ys + 2.65, ys + 2.80, sz - 1.9, sz + 1.9, (0.48, 0.50, 0.52))
        scol(sx - 2.15, sx + 2.15, ys - 0.1, ys + 2.8, sz - 1.75, sz + 1.75)
        if tag_s:
            dsub((sx, ys + 2.38, sz + 1.76), 0.54, 0.54, rot(0.0), 33, 3)                       # 高架下倉庫
    # 창고 앞 플라스틱 상자(맥주/음료 궤짝) + 팔레트 + 라바콘
    for k_, col_ in enumerate(((0.18, 0.36, 0.68), (0.76, 0.22, 0.18), (0.90, 0.72, 0.16))):
        sbox("plastic", -79.4 + k_ * 0.45, -79.02 + k_ * 0.45, y3, y3 + 0.34, -96.8, -96.4, col_)
        sbox("plastic", -79.4 + k_ * 0.45, -79.02 + k_ * 0.45, y3 + 0.34, y3 + 0.68, -96.8, -96.4, col_)
    for cx_ in (-75.2, -72.8):
        cyl("car_paint", (cx_, y3, -98.2), (0, 1, 0), 0.68, 0.16, 0.04, n=8, col=(0.94, 0.34, 0.12))  # 안전콘
    # 고가 아래 포장마차·선술집 'あさぎり軒' (-74.6, -94.0, 남쪽 線路際の道 를 봄!)
    ix, iz = -74.6, -94.0; yi = hg(ix, iz)
    sbox("wood_dark", ix - 2.2, ix + 2.2, yi - 0.1, yi + 2.45, iz - 1.4, iz + 0.8, (0.34, 0.25, 0.18))
    sbox("plaster", ix - 2.0, ix + 2.0, yi + 0.05, yi + 2.35, iz - 1.3, iz + 0.65, (0.86, 0.80, 0.68))  # 따뜻한 내부 벽
    sbox("wood", ix - 2.1, ix + 2.1, yi + 0.82, yi + 0.90, iz + 0.55, iz + 1.15, (0.64, 0.46, 0.28))   # 카운터
    sbox("tin", ix - 2.5, ix + 2.5, yi + 2.45, yi + 2.58, iz - 1.6, iz + 1.45, (0.44, 0.46, 0.48))     # 함석 차양 지붕
    for sx in (-2.2, 2.2):
        cyl("wood_dark", (ix + sx, yi, iz + 1.25), (0, 1, 0), 2.45, 0.06, n=6)
    for k_ in range(4):                                                                         # 빨간 4폭 포렴 + 의자 4개
        ux = ix - 1.5 + k_ * 1.0
        sbox("cloth", ux - 0.42, ux + 0.42, yi + 1.68, yi + 2.38, iz + 1.24, iz + 1.28, (0.76, 0.18, 0.16))
        cyl("wood", (ux, yi, iz + 1.52), (0, 1, 0), 0.52, 0.15, n=8, col=(0.56, 0.40, 0.24))
    # 빨간 등롱(赤提灯) 2개 + 'あさぎり軒' 간판 + 따뜻한 실내 불빛
    for sx in (-1.95, 1.95):
        cyl("lamp", (ix + sx, yi + 1.65, iz + 1.42), (0, 1, 0), 0.44, 0.14, n=10, col=(0.98, 0.28, 0.18))
    dsub((ix, yi + 2.75, iz + 1.48), 0.72, 0.72, rot(0.0), 33, 2)                               # あさぎり軒
    scol(ix - 2.25, ix + 2.25, yi - 0.1, yi + 2.6, iz - 1.45, iz + 1.20)
    HERO_LIGHTS.append(dict(pos=[ix, yi + 1.85, iz + 0.95], color="#ffb86c", range=8.5, energy=1.35, shadow=False))
    # 선술집 옆 자판기 + 자전거 거치대(4대)
    _vending(-71.2, -94.2, hg(-71.2, -94.2), yaw=0.0, body_col=(0.88, 0.92, 0.94))
    for k_ in range(4):
        bx_ = -69.5 + k_ * 0.92
        _bike_simple(bx_, -94.5, hg(bx_, -94.5), yaw=math.pi / 2, col=[(0.22, 0.40, 0.62), (0.72, 0.24, 0.22), (0.34, 0.54, 0.36), (0.82, 0.78, 0.70)][k_])

    # ---- B. 교각 #9 (-91.8, -38.8, y = 2.5, 문형 교각, 목욕탕 앞!) + 고가 아래 주차장·나트륨등
    for lx, lz in ((-90.8, -44.0), (-92.4, -36.0), (-95.2, -26.5)):
        ly = hg(lx, lz)
        HERO_LIGHTS.append(dict(pos=[lx, ly + 5.8, lz], color="#ffc878", range=11.0, energy=1.15, shadow=False))
        box("lamp", (lx, ly + 6.0, lz), (0.65, 0.12, 0.24), None, (1.0, 0.84, 0.56))
    # 서쪽 고가 아래 자갈 주차 베이(-95.8, -38.5) + 경차 2대 + 저울타리 + 쓰레기장
    yp9 = hg(-95.8, -38.5)
    sbox("gravel", -98.4, -93.6, yp9 - 0.15, yp9 + 0.03, -42.5, -34.5, (0.74, 0.72, 0.68))
    _kei_car(-96.2, -40.5, hg(-96.2, -40.5), yaw=0.15, col=(0.90, 0.89, 0.85))
    _kei_car(-95.8, -36.5, hg(-95.8, -36.5), yaw=0.15, col=(0.56, 0.66, 0.74))
    _trash_cage(-93.8, -34.2, hg(-93.8, -34.2), yaw=math.pi / 2)
    _curve_mirror(-92.8, -32.2, hg(-92.8, -32.2), yaw=math.pi / 3)
    _block([(-80.5, -102.0), (-67.5, -102.0), (-67.5, -92.0), (-80.5, -92.0)])
    print("[town] under-viaduct sheds, izakaya, bikes, parking built")


# ------------------------------------------------------------------ 3. 火の見櫓(-2, 44) & 防火水槽(22, 42)
def fire_watchtower():
    """쇼와 주택가 철골 화재 망루(火の見櫓, 12.5m) + 소화전함 + 동네 게시판 + 防火水槽."""
    tx, tz = -2.0, 44.0; y0 = hg(tx, tz)
    H_ = 9.4; b0 = 1.45; b1 = 0.72                                                              # 바닥 반폭 1.45m → 꼭대기 0.72m
    # 콘크리트 기초 4개 + 4모서리 경사 철골 다리 + 4단 X자 가새
    for sx in (-1, 1):
        for sz in (-1, 1):
            box("concrete", (tx + sx * b0, y0 + 0.25, tz + sz * b0), (0.48, 0.7, 0.48))
            p0 = Vector((tx + sx * b0, y0 + 0.4, tz + sz * b0))
            p1 = Vector((tx + sx * b1, y0 + H_, tz + sz * b1))
            cyl("metal_dark", p0, p1 - p0, (p1 - p0).length, 0.055, n=6, col=(0.24, 0.26, 0.28))
    tiers = 4
    for ti in range(tiers):
        f0 = ti / tiers; f1 = (ti + 1) / tiers
        y_a = y0 + 0.5 + (H_ - 0.5) * f0; y_b = y0 + 0.5 + (H_ - 0.5) * f1
        r_a = b0 + (b1 - b0) * f0; r_b = b0 + (b1 - b0) * f1
        corners_a = [(tx - r_a, y_a, tz - r_a), (tx + r_a, y_a, tz - r_a), (tx + r_a, y_a, tz + r_a), (tx - r_a, y_a, tz + r_a)]
        corners_b = [(tx - r_b, y_b, tz - r_b), (tx + r_b, y_b, tz - r_b), (tx + r_b, y_b, tz + r_b), (tx - r_b, y_b, tz + r_b)]
        for k_ in range(4):
            a0, a1 = Vector(corners_a[k_]), Vector(corners_a[(k_ + 1) % 4])
            c0, c1 = Vector(corners_b[k_]), Vector(corners_b[(k_ + 1) % 4])
            cyl("metal_dark", c0, c1 - c0, (c1 - c0).length, 0.032, n=5, col=(0.26, 0.28, 0.30))
            cyl("metal_dark", a0, c1 - a0, (c1 - a0).length, 0.022, n=4, col=(0.28, 0.30, 0.32))
            cyl("metal_dark", a1, c0 - a1, (c0 - a1).length, 0.022, n=4, col=(0.28, 0.30, 0.32))
    # 북쪽 철제 사다리
    for dx in (-0.22, 0.22):
        p0 = Vector((tx + dx, y0 + 0.4, tz - b0 - 0.08)); p1 = Vector((tx + dx, y0 + H_, tz - b1 - 0.08))
        cyl("metal_dark", p0, p1 - p0, (p1 - p0).length, 0.024, n=5)
    for k_ in range(22):
        f_ = k_ / 21.0; yy = y0 + 0.6 + (H_ - 0.8) * f_; zz = tz - (b0 + (b1 - b0) * f_) - 0.08
        cyl("metal_dark", (tx - 0.22, yy, zz), (1, 0, 0), 0.44, 0.014, n=4)
    # 꼭대기 전망대 난간 + 6각 지붕 + 半鐘(화재 종) + 사이렌
    sbox("metal_dark", tx - 0.92, tx + 0.92, y0 + H_ - 0.08, y0 + H_, tz - 0.92, tz + 0.92, (0.24, 0.26, 0.28))
    for k_ in range(4):
        sx = -0.88 if k_ in (0, 3) else 0.88; sz = -0.88 if k_ in (0, 1) else 0.88
        cyl("metal_dark", (tx + sx, y0 + H_, tz + sz), (0, 1, 0), 2.25, 0.035, n=6)
    for hy in (y0 + H_ + 0.55, y0 + H_ + 1.02):
        for a_, b_ in (((tx - 0.88, hy, tz - 0.88), (tx + 0.88, hy, tz - 0.88)),
                       ((tx + 0.88, hy, tz - 0.88), (tx + 0.88, hy, tz + 0.88)),
                       ((tx + 0.88, hy, tz + 0.88), (tx - 0.88, hy, tz + 0.88)),
                       ((tx - 0.88, hy, tz + 0.88), (tx - 0.88, hy, tz - 0.88))):
            a_, b_ = Vector(a_), Vector(b_); cyl("metal_dark", a_, b_ - a_, (b_ - a_).length, 0.025, n=5)
    cyl("tin", (tx, y0 + H_ + 2.22, tz), (0, 1, 0), 0.78, 1.32, 0.08, n=6, col=(0.36, 0.40, 0.42))   # 6각 지붕
    cyl("metal_light", (tx, y0 + H_ + 1.55, tz), (0, 1, 0), 0.42, 0.22, 0.14, n=10, col=(0.76, 0.62, 0.26))  # 半鐘(놋쇠 종)
    cyl("metal_light", (tx + 0.55, y0 + H_ + 2.15, tz - 0.55), (0.6, 0.1, -0.6), 0.45, 0.08, 0.18, n=8)      # 사이렌
    scol(tx - 1.6, tx + 1.6, y0 - 0.2, y0 + 3.0, tz - 1.6, tz + 1.6)
    # 망루 옆 빨간 소화전 호스함 + 동네 게시판
    sbox("mail_red", tx + 1.9, tx + 2.55, y0, y0 + 1.35, tz - 0.25, tz + 0.25)
    dsub((tx + 2.22, y0 + 1.02, tz - 0.26), 0.36, 0.36, rot(math.pi), 35, 2)                    # 消火栓
    scol(tx + 1.85, tx + 2.6, y0, y0 + 1.4, tz - 0.3, tz + 0.3)
    _notice_board(tx - 2.6, tz - 0.4, hg(tx - 2.6, tz - 0.4), yaw=math.pi)

    # ---- 防火水槽 (22.0, 42.0, y = 12.90)
    wx, wz = 22.0, 42.0; yw = hg(wx, wz)
    sbox("concrete", wx - 2.2, wx + 2.2, yw - 0.3, yw + 0.26, wz - 2.2, wz + 2.2, (0.72, 0.71, 0.68))
    cyl("metal_dark", (wx, yw + 0.26, wz), (0, 1, 0), 0.05, 0.44, n=12, col=(0.30, 0.30, 0.32)) # 철제 뚜껑
    cyl("metal_light", (wx - 1.8, yw, wz - 1.8), (0, 1, 0), 2.2, 0.04, n=8)
    dsub((wx - 1.8, yw + 1.85, wz - 1.85), 0.54, 0.54, rot(math.pi), 33, 1)                     # 防火水槽 표지
    scol(wx - 2.25, wx + 2.25, yw - 0.2, yw + 0.3, wz - 2.25, wz + 2.25)
    _block([(tx - 4.0, tz - 3.0), (tx + 3.5, tz - 3.0), (tx + 3.5, tz + 3.0), (tx - 4.0, tz + 3.0)])
    print("[town] Hinomi-yagura watchtower + fire cistern built")


# ------------------------------------------------------------------ 4. あさぎり公園 (공민관·방화수조 남쪽 평지 22.0, 48.5)
def pocket_park():
    """동네 작은 쉼터 공원(あさぎり公園): 그네(ブランコ)·모래터(砂場)·식수대(WaterTap)·벤치 2·공원등·게시판."""
    cx, cz = 22.0, 48.5; y0 = hg(cx, cz)
    # 자갈/흙 마당 + 낮은 돌 경계
    sbox("gravel", cx - 4.0, cx + 4.0, y0 - 0.25, y0 + 0.04, cz - 4.2, cz + 4.2, (0.82, 0.78, 0.70))
    # 2인용 철제 그네(ブランコ, 동쪽 cx+1.3, cz-1.0)
    sx, sz = cx + 1.3, cz - 1.1; sh = 2.45
    for dz in (-1.35, 1.35):
        for dx in (-0.85, 0.85):
            p0 = Vector((sx + dx, y0, sz + dz)); p1 = Vector((sx, y0 + sh, sz + dz))
            cyl("car_paint", p0, p1 - p0, (p1 - p0).length, 0.04, n=8, col=(0.24, 0.56, 0.34))
    cyl("car_paint", (sx, y0 + sh, sz - 1.45), (0, 0, 1), 2.9, 0.045, n=8, col=(0.90, 0.74, 0.16))
    for k_, oz_ in enumerate((-0.52, 0.52)):                                                    # 그네 줄 + 나무 좌석 2개
        for d_ in (-0.22, 0.22):
            cyl("wire", (sx, y0 + 0.55, sz + oz_ + d_), (0, 1, 0), sh - 0.55, 0.010, n=4)
        sbox("wood", sx - 0.14, sx + 0.14, y0 + 0.50, y0 + 0.55, sz + oz_ - 0.26, sz + oz_ + 0.26, (0.64, 0.46, 0.28))
    scol(sx - 0.9, sx + 0.9, y0, y0 + 2.5, sz - 1.45, sz - 1.25)
    scol(sx - 0.9, sx + 0.9, y0, y0 + 2.5, sz + 1.25, sz + 1.45)
    # 모래터(砂場, 서쪽 cx-1.5, cz+1.3) + 장난감 양동이
    bx, bz = cx - 1.5, cz + 1.3
    sbox("wood", bx - 1.45, bx + 1.45, y0, y0 + 0.22, bz - 1.15, bz + 1.15, (0.58, 0.44, 0.30))
    sbox("gravel", bx - 1.28, bx + 1.28, y0 + 0.14, y0 + 0.19, bz - 0.98, bz + 0.98, (0.88, 0.82, 0.66))
    cyl("plastic", (bx - 0.4, y0 + 0.19, bz + 0.2), (0, 1, 0), 0.20, 0.10, 0.13, n=8, col=(0.90, 0.28, 0.24))
    cyl("plastic", (bx + 0.5, y0 + 0.19, bz - 0.3), (0, 1, 0), 0.18, 0.09, 0.12, n=8, col=(0.24, 0.56, 0.88))
    # 콘크리트 식수대(水飲み場) + WaterTap (동남쪽 cx+2.4, cz+2.2)
    fx, fz = cx + 2.4, cz + 2.2
    cyl("concrete", (fx, y0, fz), (0, 1, 0), 0.82, 0.28, 0.32, n=10, col=(0.74, 0.73, 0.70))
    cyl("metal_light", (fx, y0 + 0.82, fz), (0, 1, 0), 0.10, 0.03, n=6)
    scol(fx - 0.34, fx + 0.34, y0, y0 + 0.88, fz - 0.34, fz + 0.34)
    _suse("tap", "park_tap", (fx, y0 + 0.92, fz), 1.0, 0.0, fall=0.14, state=False)
    # 공원 벤치 2개 + 둥근 공원등 + 'あさぎり公園' 표지 + 동네 게시판
    for bx_, bz_, yaw_ in ((cx - 2.6, cz - 2.4, 0.0), (cx + 1.8, cz + 3.4, math.pi)):
        F = mkface((bx_, bz_), (math.sin(yaw_), math.cos(yaw_)), 1.0)
        fb(F, "wood", 0, y0 + 0.42, 0, 1.55, 0.06, 0.42, (0.62, 0.46, 0.30))
        fb(F, "wood", 0, y0 + 0.76, -0.18, 1.55, 0.34, 0.05, (0.62, 0.46, 0.30))
        for su in (-0.62, 0.62): fb(F, "metal_dark", su, y0 + 0.22, 0, 0.06, 0.44, 0.38)
        hcol(F, -0.8, 0.8, -0.25, 0.25, y0, y0 + 0.92)
    # 공원등
    lx, lz = cx - 3.2, cz - 0.2
    cyl("metal_dark", (lx, y0, lz), (0, 1, 0), 3.35, 0.055, n=8)
    blob("lamp", (lx, y0 + 3.48, lz), (0.22, 0.22, 0.22), sub=1, rough=0.02, col=(1.0, 0.92, 0.72))
    HERO_LIGHTS.append(dict(pos=[lx, y0 + 3.4, lz], color="#ffdca0", range=10.5, energy=1.1, shadow=False))
    # 표지판('あさぎり公園') + 게시판
    cyl("wood_dark", (cx - 3.2, y0, cz - 3.4), (0, 1, 0), 1.85, 0.05, n=6)
    dsub((cx - 3.2, y0 + 1.55, cz - 3.46), 0.62, 0.62, rot(math.pi), 35, 0)                     # あさぎり公園
    _notice_board(cx + 3.3, cz - 3.4, hg(cx + 3.3, cz - 3.4), yaw=math.pi)
    _block([(cx - 4.5, cz - 4.5), (cx + 4.5, cz - 4.5), (cx + 4.5, cz + 4.5), (cx - 4.5, cz + 4.5)])
    print("[town] Asagiri pocket park built")


# ------------------------------------------------------------------ 5. 地蔵堂(-6, -8) & 祠(枡形 30, 6)
def wayside_shrines():
    """길모퉁이 지장보살(地蔵堂, 빨간 턱받이) + 마스가타 사당(祠)."""
    # ---- 地蔵堂 (-6.0, -8.0, 남쪽 旧街道 방향을 봄)
    jx, jz = -6.0, -8.0; yj = hg(jx, jz)
    sbox("stone_cut", jx - 0.85, jx + 0.85, yj - 0.2, yj + 0.45, jz - 0.72, jz + 0.72, (0.72, 0.71, 0.67))
    for dx in (-0.72, 0.72):
        for dz in (-0.58, 0.58):
            cyl("wood_dark", (jx + dx, yj + 0.45, jz + dz), (0, 1, 0), 1.42, 0.055, n=6)
    roof_gable(jx, jz, 0.75, 0.88, yj + 1.85, 0.48, 0.28, 0.22, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    # 지장보살 석상 + 빨간 천 턱받이(赤い前掛け) + 꽃병 2개
    cyl("stone_cut", (jx, yj + 0.45, jz - 0.05), (0, 1, 0), 0.72, 0.20, 0.16, n=10, col=(0.76, 0.75, 0.71))
    blob("stone_cut", (jx, yj + 1.28, jz - 0.05), (0.14, 0.16, 0.14), sub=1, rough=0.08, col=(0.78, 0.77, 0.73))
    box("cloth", (jx, yj + 0.96, jz + 0.13), (0.28, 0.30, 0.04), None, (0.84, 0.16, 0.14))      # 빨간 턱받이
    for sx in (-0.38, 0.38):
        cyl("stone_cut", (jx + sx, yj + 0.45, jz + 0.28), (0, 1, 0), 0.22, 0.045, n=6)
        blob("leaf", (jx + sx, yj + 0.74, jz + 0.28), (0.10, 0.10, 0.10), sub=1, rough=0.2, col=(0.30, 0.54, 0.28))
    HERO_LIGHTS.append(dict(pos=[jx, yj + 1.25, jz + 0.35], color="#ffd28a", range=3.5, energy=0.55, shadow=False))
    scol(jx - 0.88, jx + 0.88, yj - 0.1, yj + 2.0, jz - 0.75, jz + 0.75)

    # ---- 祠(枡形 30.0, 6.0)
    hx, hz = 30.0, 6.0; yh = hg(hx, hz)
    sbox("stone_cut", hx - 0.78, hx + 0.78, yh - 0.25, yh + 0.58, hz - 0.72, hz + 0.72, (0.72, 0.70, 0.66))
    sbox("wood_dark", hx - 0.46, hx + 0.46, yh + 0.58, yh + 1.48, hz - 0.40, hz + 0.40)
    roof_gable(hx, hz, 0.55, 0.65, yh + 1.48, 0.52, 0.25, 0.2, math.pi / 2, "tile", rafters=False, gutter=False, wave_seg=0)
    _torii(hx, hz - 1.35, hg(hx, hz - 1.35), yaw=math.pi, w=1.4, h=1.8, stone=False, tablet=False)
    scol(hx - 0.82, hx + 0.82, yh - 0.1, yh + 1.8, hz - 0.75, hz + 0.75)
    print("[town] Jizo shrine + Masugata hokora built")


# ------------------------------------------------------------------ 6. 주택가 골목 생활 소품(안전 자리 자동 배치)
def alley_life_props():
    """주택가 주요 길가·모퉁이에 커브미러·자판기·우체통·게시판·쓰레기장 배치(길·집과 겹치면 자동 건너뜀)."""
    placed = 0
    items = [
        ("mirror", -81.5, 29.0, 0.4),
        ("mirror", -76.5, 58.0, 0.8),
        ("mirror", -26.5, 32.5, -0.5),
        ("mirror", 6.5, 34.0, 2.2),
        ("mirror", -10.5, 26.5, 1.4),
        ("mirror", 136.5, 50.0, -1.6),
        ("vend", -82.5, 43.0, math.pi / 2, (0.92, 0.94, 0.95)),
        ("vend", -28.0, 34.5, 0.0, (0.94, 0.90, 0.84)),
        ("vend", 135.5, 42.0, -math.pi / 2, (0.86, 0.92, 0.94)),
        ("vend", -65.0, -94.0, 0.0, (0.94, 0.94, 0.92)),
        ("post", -5.0, 26.5, math.pi / 2),
        ("post", -76.2, 42.0, -math.pi / 2),
        ("board", -15.5, 42.5, math.pi / 2),
        ("board", -77.2, 16.0, math.pi / 2),
        ("trash", -23.0, 39.5, math.pi),
        ("trash", 2.5, 39.0, 0.0),
    ]
    for it in items:
        kind, x, z, yw = it[0], it[1], it[2], it[3]
        if in_bldg(x, z, pad=0.7) or road_dist(x, z) < 0.65:
            continue
        yy = hg(x, z)
        if kind == "mirror": _curve_mirror(x, z, yy, yw)
        elif kind == "vend": _vending(x, z, yy, yw, it[4])
        elif kind == "post": _postbox(x, z, yy, yw)
        elif kind == "board": _notice_board(x, z, yy, yw)
        elif kind == "trash": _trash_cage(x, z, yy, yw)
        placed += 1
    print(f"[town] alley life props placed: {placed}/{len(items)}")


def town_build():
    for fn in (under_viaduct, fire_watchtower, pocket_park, wayside_shrines, alley_life_props):
        try:
            fn()
        except Exception as ex:
            import traceback; traceback.print_exc(); print("[town] fail", fn.__name__, ex)
