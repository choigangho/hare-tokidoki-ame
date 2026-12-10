"""특별 건물 실내 표 만들기 → tools/ue/interiors_v10.json (interior_geo.py 가 읽음).
    python3 tools/ue/interiors_spec.py
손으로 정한 방·칸막이·붙박이 + 학교처럼 되풀이되는 건 코드로 펼침. 좌표 설계 m(x 동, y 북, z 위).
방(rooms): rect = 방 안쪽 [x0, y0, x1, y1], floor = 바닥 재질 칸, quixel = 퀵셀(Fab) 후보, props = 소품 표(props_v10.json rooms) 이름,
           frame = 소품 기준틀(center 바닥 가운데, theta 도, size [x, y, 높이]) — PR 6 소품 rooms 와 같은 뜻.
칸막이(walls): lv = 층 번호, a/b 끝점 또는 x/y 한 값(안쪽 벽까지 자동, from/to 로 자름), doors = [[x, y, 폭(, 높이)]], closed = 닫힌 문 판.
붙박이(fixtures): box = [x0, y0, x1, y1, 바닥에서 아래, 위] — 블록아웃 상자(엔진에서 퀵셀 모델·소품으로 바꿈).
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import school_fit as SF
H = os.path.dirname(os.path.abspath(__file__))

Q = {   # 재질 칸 → 퀵셀(Fab Megascans, 무료) 검색어 후보. 엔진에서 칸(재질) 이름으로 바꿔 끼움.
    "I_floor_wood": "quixel wooden floor / old wood planks (복도·교실 나무 마루)",
    "I_floor_school": "quixel linoleum / vinyl floor tile (학교 Pタイル, 회녹색)",
    "I_floor_tatami": "quixel tatami (없으면 straw mat·woven fabric + 초록 띠)",
    "I_floor_tile": "quixel small square ceramic tiles (목욕탕 바닥·벽)",
    "I_floor_conc": "quixel concrete floor (창고·보일러실·방공호)",
    "I_floor_terrazzo": "quixel terrazzo (역·昇降口)",
    "I_wall_plaster": "quixel plaster wall (회벽, 이미 받은 Plastered_Concrete_Wall 재사용)",
    "I_wall_school": "quixel painted plaster (학교 크림색 칠벽, 허리 아래 짙은 띠는 재질 칸 I_wainscot)",
    "I_wall_wood": "quixel wooden wall panels (板壁·腰板)",
    "I_wall_tile": "quixel ceramic wall tiles (목욕탕 흰 타일)",
    "I_wall_conc": "quixel concrete wall (방공호·보일러실)",
    "I_wall_dark": "검은 무광 칠(암실) — 단색",
    "I_ceil": "quixel ceiling tiles / gypsum board (천장판)",
    "I_stair_wood": "quixel wood planks(계단 디딤판)", "I_stair_conc": "quixel concrete stairs", "I_stair_school": "quixel terrazzo / concrete",
    "I_rail": "칠한 쇠(live/paint_metal.py 재사용)", "I_door": "quixel wooden door / 학교 미닫이(소품으로 교체)",
    "I_bath": "quixel blue mosaic tiles (욕조)", "I_counter": "quixel wood (카운터)",
}

B = {}
U = []   # 땅속 방
WALK = []


def room(name, lv, rect, floor, props=None, frame=None, light=None, note=None):
    r = dict(name=name, lv=lv, rect=[round(v, 3) for v in rect], floor=floor, quixel=Q.get(floor))
    if props: r["props"] = props
    if frame: r["frame"] = frame
    if light: r["light"] = light
    if note: r["note"] = note
    return r


# ---------------------------------------------------------------- 霧屋 (광장 데크 밑 반지하 중고카메라·커피)
B["T7"] = dict(levels=[-1.0], inner="I_wall_wood", floor="I_floor_wood", stair="I_stair_wood",
    rooms=[room("霧屋 売場(중고 카메라)", 0, [226.9, 86.85, 231.2, 89.55], "I_floor_wood", light=[1.0, 0.82, 0.6, 350],
                note="c3_09 뒷문(暗渠) 들어오는 곳·c5_03 장부. 유리 진열장·카메라 선반은 소품"),
           room("霧屋 커피 카운터·계단", 0, [231.2, 86.85, 235.1, 89.55], "I_floor_wood")],
    fixtures=[dict(lv=0, box=[226.95, 87.6, 227.45, 89.5, 0, 1.9], mat="I_shelf", what="벽 선반(카메라)"),
              dict(lv=0, box=[228.6, 86.9, 230.6, 87.45, 0, 0.95], mat="I_counter", what="유리 진열장 자리"),
              dict(lv=0, box=[231.6, 86.9, 234.9, 87.5, 0, 1.0], mat="I_counter", what="커피 카운터")],
    extras=[dict(type="rail_box", rect=[231.0, 88.15, 234.75, 89.6, 1.83], open=[[234.75, 88.15, 234.75, 89.6]])])

# ---------------------------------------------------------------- 喫茶 夕凪 (광장 1F → 안 계단 → 横丁 2F 뒷문)
B["T8"] = dict(levels=[1.8, 4.63], top=8.9, inner="I_wall_plaster", stair="I_stair_wood",
    # 고증(2026-12-10): 1F 喫茶(가게), 2F 間借り 셋방 둘(4畳半 + 流し, 風呂なし). 2F 사람은 横丁 뒷문으로 드나들고
    # 가게 안 계단(관통 길 M1_cafe)을 같이 씀 — 쇼와 店舗付き住宅 흔한 꼴. 겉 2F 세대 문 없음(골목 스레드).
    walls=[dict(lv=1, a=[215.6, 91.4], b=[215.6, 96.8]),
           dict(lv=1, a=[211.0, 96.8], b=[215.6, 96.8], doors=[[212.2, 96.8, 0.8], [214.4, 96.8, 0.8]], closed=True),
           dict(lv=1, a=[213.3, 91.4], b=[213.3, 96.8])],
    rooms=[room("喫茶 夕凪 1F 객석", 0, [211.0, 91.6, 217.2, 97.7], "I_floor_wood", light=[1.0, 0.8, 0.55, 400]),
           room("2F 201(4畳半, 잠김)", 1, [211.06, 91.66, 213.24, 96.74], "I_floor_tatami"),
           room("2F 202(4畳半, 잠김)", 1, [213.36, 91.66, 215.54, 96.74], "I_floor_tatami"),
           room("2F 복도·뒷문", 1, [211.06, 96.86, 217.14, 97.64], "I_floor_wood", light=[1.0, 0.85, 0.65, 120])],
    fixtures=[dict(lv=0, box=[211.05, 92.6, 211.6, 97.0, 0, 2.0], mat="I_shelf", what="뒤 선반(커피잔)"),
              dict(lv=0, box=[212.3, 93.4, 212.9, 96.6, 0, 1.05], mat="I_counter", what="카운터"),
              dict(lv=0, box=[213.6, 95.6, 214.6, 96.6, 0, 0.72], mat="I_counter", what="탁자"),
              SF.B(1, 211.1, 95.5, 211.65, 96.7, 0, 0.85, "I_counter", "201 流し"),
              SF.B(1, 212.35, 91.7, 213.25, 93.5, 0, 1.8, "I_fusuma", "201 押入れ"),
              SF.B(1, 214.95, 95.5, 215.5, 96.7, 0, 0.85, "I_counter", "202 流し"),
              SF.B(1, 213.4, 91.7, 214.3, 93.5, 0, 1.8, "I_fusuma", "202 押入れ")])

# ---------------------------------------------------------------- 朝霧湯 銭湯
# 일본 동네 목욕탕 배치(2026-12-10 고증): 앞 玄関·下足場(공용, 나무 열쇠 下足箱) → 男湯(동)·女湯(서) 문(暖簾) → 番台(가운데 칸막이 앞, 양쪽 脱衣所를 봄)
# → 脱衣所 → 유리 칸막이 → 浴室(カラン 줄 + 뒤 벽 湯船, 위 큰 벽화는 남녀 칸막이(2.4 m) 위로 이어짐) → 뒤 釜場(관계자 문, 잠김).
# 작은 동네 목욕탕(12 × 9.3 m, 천장 5.8 m = 湯気抜き): 한쪽 사물함 약 30·カラン 8. 관통 길 SA_yu 는 下足場만 지나 동쪽 옆문으로.
B["T1"] = dict(levels=[1.5], inner="I_wall_plaster", stair="I_stair_conc",
    walls=[dict(lv=0, y=102.15, doors=[[137.0, 102.15, 0.9], [143.0, 102.15, 0.9]]),
           dict(lv=0, a=[140.0, 103.2], b=[140.0, 108.0], h=2.4, mat="I_wall_tile", t=0.12),
           dict(lv=0, a=[134.2, 104.68], b=[145.8, 104.68], doors=[[137.0, 104.68, 0.9], [143.0, 104.68, 0.9]], mat="I_glass", h=2.4, t=0.06),
           dict(lv=0, y=108.0, doors=[[145.2, 108.0, 0.8]], closed=True, mat="I_wall_tile")],
    rooms=[room("玄関·下足場", 0, [134.2, 100.54, 145.8, 102.07], "I_floor_tile", light=[1.0, 0.9, 0.75, 300],
                note="관통 길(SA_yu): 앞문 x 140 → 동쪽 옆문 y 101.6. 下足箱 = 앞벽 양쪽"),
           room("女湯 脱衣所", 0, [134.2, 102.23, 139.94, 104.6], "I_floor_wood", light=[1.0, 0.9, 0.75, 350]),
           room("男湯 脱衣所·番台", 0, [140.06, 102.23, 145.8, 104.6], "I_floor_wood", light=[1.0, 0.9, 0.75, 350], note="番台 = 가운데 칸막이 앞(x 140), 양쪽을 봄"),
           room("女湯 浴室", 0, [134.2, 104.74, 139.94, 107.92], "I_floor_tile", light=[0.9, 0.95, 1.0, 400]),
           room("男湯 浴室", 0, [140.06, 104.74, 145.8, 107.92], "I_floor_tile", light=[0.9, 0.95, 1.0, 400],
                note="뒤 벽 위 벽화 = 지어낸 바다 그림(富士山 아님), 남녀 칸막이 위로 이어짐"),
           room("釜場(보일러·장작)", 0, [134.2, 108.08, 145.8, 109.4], "I_floor_conc", light=[1.0, 0.6, 0.3, 120])],
    fixtures=[dict(lv=0, box=[139.35, 102.25, 140.65, 103.15, 0, 1.15], mat="I_counter", what="番台"),
              dict(lv=0, box=[139.55, 102.4, 140.45, 103.0, 1.15, 1.2], mat="I_kyodan", what="番台 방석 자리"),
              dict(lv=0, box=[134.2, 104.62, 145.8, 104.74, 2.4, 5.8], mat="I_wall_plaster", what="유리 칸막이 위 벽"),
              dict(lv=0, box=[134.3, 107.9, 145.7, 107.96, 2.3, 5.0], mat="I_mural", what="벽화(지어낸 바다·섬, 남녀 칸막이 위로 이어짐)"),
              dict(lv=0, box=[136.55, 102.0, 137.45, 102.07, 1.3, 2.1], mat="I_noren_f", what="暖簾 女"),
              dict(lv=0, box=[142.55, 102.0, 143.45, 102.07, 1.3, 2.1], mat="I_noren_m", what="暖簾 男"),
              dict(lv=0, box=[134.6, 108.2, 136.4, 109.3, 0, 2.2], mat="I_boiler", what="보일러(釜)"),
              dict(lv=0, box=[137.2, 108.6, 140.2, 109.35, 0, 1.2], mat="I_fixture", what="장작 더미"),
              dict(lv=0, box=[134.6, 101.2, 135.8, 101.6, 0, 0.45], mat="I_desk", what="로비 의자")]
             + [SF.B(0, x + 0.005, 100.56, x + 0.245, 100.94, 0.05 + k * 0.3, 0.33 + k * 0.3, "I_shelf", "下足箱(나무 열쇠)" if (i == 0 and k == 0) else None)
                for x0_, x1_ in ((134.3, 139.2), (140.8, 145.0)) for i, x in enumerate([x0_ + 0.25 * j for j in range(int((x1_ - x0_) / 0.25))]) for k in range(5)]
             + SF.sento_side(-1, 134.2, 139.94, 102.23, 104.6, 104.74, 107.92, 137.0) + SF.sento_side(1, 145.8, 140.06, 102.23, 104.6, 104.74, 107.92, 143.0))

# ---------------------------------------------------------------- 参道茶屋 甘味処
B["T10"] = dict(levels=[17.0, 19.9], inner="I_wall_plaster", stair="I_stair_wood",
    skip_paths=["SC_tea2"], doors=[[144.55, 147.61, 19.9, 1.6]],      # 2F 계단을 서쪽으로 0.7 m: 계단참에서 굴로 내려가는 계단(SC_tunnel) 머리 위를 피함
    stairs=[dict(pts=[[141.0, 144.76, 18.0], [140.3, 145.0, 18.0], [140.3, 147.56, 19.9], [141.2, 147.56, 19.9], [145.3, 147.56, 19.9]], w=1.0, mat="I_stair_wood", rail=True)],
    walls=[dict(lv=0, x=143.6, doors=[[143.6, 141.6, 0.9]])],
    rooms=[room("甘味処 객석", 0, [135.7, 140.0, 143.5, 150.0], "I_floor_wood", light=[1.0, 0.85, 0.65, 350], note="c4_02·c4_03·c6_04 는 가게 앞(밖). 안은 지나가는 길"),
           room("부엌", 0, [143.7, 138.5, 145.4, 147.5], "I_floor_conc"),
           room("2F 座敷(발코니 쪽)", 1, [135.7, 140.0, 145.4, 150.0], "I_floor_tatami", light=[1.0, 0.85, 0.65, 250])],
    fixtures=[dict(lv=0, box=[142.6, 139.6, 143.45, 143.2, 0, 1.0], mat="I_counter", what="계산대·진열"),
              dict(lv=0, box=[136.6, 145.5, 137.8, 146.5, 0, 0.7], mat="I_counter", what="탁자"),
              dict(lv=0, box=[136.6, 148.0, 137.8, 149.0, 0, 0.7], mat="I_counter", what="탁자"),
              dict(lv=1, box=[137.0, 145.0, 138.4, 146.0, 0, 0.35], mat="I_counter", what="좌탁(ちゃぶ台)")])

# ---------------------------------------------------------------- 下宿屋 あさぎり荘
# 고증(2026-12-10): 쇼와 40년대 素人下宿(과부 대가 혼자, 賄い付き 아침·저녁). 2F 4畳半 두 칸 = 먼 마을에서 오는 朝霧高校 학생용.
# 2026 하숙생 1명(방 1), 방 2 는 빈 방. 욕실 없음 → 朝霧湯 다님(게시판). WC·洗面은 2F 복도 공용, 대가는 帳場 뒤에서 지냄.
B["T11"] = dict(levels=[2.0, 5.4], top=10.0, inner="I_wall_plaster", stair="I_stair_wood",
    walls=[dict(lv=0, a=[188.6, 70.5], b=[194.3, 70.5], doors=[[190.6, 70.5, 0.9]]),
           dict(lv=0, x=188.5, to=70.5, doors=[[188.5, 68.6, 0.9]]),
           dict(lv=1, a=[185.7, 68.0], b=[192.25, 68.0], doors=[[188.1, 68.0, 0.8], [190.6, 68.0, 0.8]], closed=True),
           dict(lv=1, a=[185.7, 70.75], b=[192.25, 70.75]),
           dict(lv=1, a=[189.0, 68.0], b=[189.0, 70.75]),
           dict(lv=1, a=[192.25, 68.0], b=[192.25, 70.75]),
           dict(lv=1, a=[187.0, 66.27], b=[187.0, 68.0], doors=[[187.0, 67.15, 0.7]], closed=True, mat="I_wall_tile")],
    rooms=[room("玄関·帳場", 0, [185.7, 70.56, 194.3, 73.58], "I_floor_wood", light=[1.0, 0.85, 0.65, 300],
                note="게시판: 門限 22時 · 食事 朝7時/夕6時半 · 銭湯 朝霧湯 15〜23時 · 電話는 10円. 帳場 뒤 = 대가 자리"),
           room("物置(지하 뚜껑문 → 학교 보일러실)", 0, [185.7, 66.27, 188.44, 70.44], "I_floor_conc"),
           room("食堂·台所", 0, [188.56, 66.27, 194.3, 70.44], "I_floor_wood", light=[1.0, 0.88, 0.7, 250]),
           room("下宿 방 1(4畳半, 하숙생, 잠김)", 1, [185.7, 68.06, 188.94, 70.69], "I_floor_tatami"),
           room("下宿 방 2(4畳半, 빈 방, 잠김)", 1, [189.06, 68.06, 192.19, 70.69], "I_floor_tatami"),
           room("2F 복도·洗面", 1, [187.06, 66.27, 194.3, 67.94], "I_floor_wood", light=[1.0, 0.9, 0.75, 150]),
           room("2F 共同便所", 1, [185.7, 66.27, 186.94, 67.94], "I_floor_tile")],
    fixtures=[  # 1F 玄関: 신발장(하숙생·대가·손님 12켤레), 우산꽂이, 帳場 카운터 + 분홍 전화, 우편함, 게시판
              SF.B(0, 185.76, 71.9, 186.12, 73.5, 0, 1.0, "I_shelf", "下駄箱(4단 3칸)"),
              *[SF.B(0, 185.76, y, 186.12, y + 0.02, 0.05, 0.98, "I_shelf") for y in (72.43, 72.96)],
              *[SF.B(0, 185.74, 71.9, 186.14, 73.5, z, z + 0.02, "I_frame") for z in (0.25, 0.5, 0.75)],
              *SF.kasatate(0, 189.8, 73.12, 190.25, 73.5),
              SF.B(0, 192.6, 72.6, 194.2, 73.5, 0, 1.0, "I_counter", "帳場 카운터"),
              SF.B(0, 193.55, 72.75, 193.85, 72.98, 1.0, 1.14, "I_phone", "ピンク電話(10円)"),
              SF.B(0, 194.14, 71.0, 194.28, 71.7, 1.1, 1.45, "I_metal", "우편함(방 번호 2칸)"),
              SF.B(0, 185.72, 70.7, 185.76, 71.7, 1.2, 1.8, "I_cork", "게시판(門限·食事·銭湯)"),
              # 食堂·台所: 6인 식탁 + 의자, 동쪽 벽 流し·ガス台·냉장고, 북쪽 食器棚, 작은 TV
              SF.B(0, 189.4, 67.45, 191.8, 68.35, 0.68, 0.72, "I_counter", "식탁(6인)"),
              *[SF.B(0, x, y, x + 0.06, y + 0.06, 0, 0.68, "I_counter") for x in (189.5, 191.64) for y in (67.55, 68.19)],
              *[SF.B(0, x, y0, x + 0.4, y0 + 0.38, 0, 0.44, "I_chair", "의자") for x in (189.55, 190.4, 191.25) for y0 in (66.98, 68.47)],
              SF.B(0, 193.65, 66.35, 194.25, 68.2, 0, 0.85, "I_counter", "流し台"),
              SF.B(0, 193.75, 66.6, 194.15, 67.2, 0.8, 0.86, "I_metal", "개수대"),
              SF.B(0, 193.65, 68.2, 194.25, 69.0, 0, 0.85, "I_metal", "ガス台"),
              SF.B(0, 193.6, 69.1, 194.25, 69.75, 0, 1.6, "I_porcelain", "냉장고"),
              SF.B(0, 188.7, 66.32, 189.9, 66.75, 0, 1.8, "I_shelf", "食器棚"),
              SF.B(0, 192.6, 69.9, 193.4, 70.38, 0, 0.45, "I_shelf", "TV 받침"),
              SF.B(0, 192.7, 70.0, 193.3, 70.33, 0.45, 0.9, "I_piano", "작은 TV"),
              # 物置: 서벽 선반(뚜껑문·지하 길 비킴), 북동 구석 行李
              SF.B(0, 185.75, 68.2, 186.1, 70.35, 0, 2.0, "I_shelf", "물건 선반"),
              *[SF.B(0, 185.74, 68.2, 186.12, 70.35, z, z + 0.025, "I_shelf") for z in (0.5, 1.0, 1.5)],
              SF.B(0, 187.8, 66.35, 188.4, 67.0, 0, 0.8, "I_frame", "行李·상자"),
              # 2F: 공용 便所(和式→洋式 바꾼 변기), 복도 洗面台 두 개 + 거울
              SF.B(1, 185.95, 66.4, 186.35, 66.95, 0, 0.4, "I_porcelain", "변기"),
              SF.B(1, 185.8, 66.32, 186.5, 66.52, 0.4, 0.9, "I_porcelain", "물탱크"),
              SF.B(1, 187.3, 66.32, 188.9, 66.8, 0, 0.8, "I_porcelain", "洗面台(두 개)"),
              SF.B(1, 187.4, 66.29, 188.8, 66.32, 1.0, 1.6, "I_glass", "거울"),
              # 방 1(하숙생): 서벽 押入れ, 座卓, 책장 / 방 2(빈 방): 동벽 押入れ만
              SF.B(1, 185.75, 68.1, 186.6, 69.9, 0, 1.8, "I_fusuma", "押入れ"),
              SF.B(1, 187.0, 69.1, 187.8, 69.7, 0, 0.33, "I_counter", "座卓"),
              SF.B(1, 188.5, 69.8, 188.88, 70.62, 0, 1.2, "I_shelf", "책장(참고서)"),
              SF.B(1, 186.7, 70.0, 187.3, 70.6, 0, 0.08, "I_futon", "座布団"),
              SF.B(1, 191.35, 68.1, 192.15, 69.9, 0, 1.8, "I_fusuma", "押入れ")])

# ---------------------------------------------------------------- 坂の上アパート (共用階段이 건물을 뚫고 지나감)
B["T2"] = dict(levels=[12.0, 14.9, 17.8], inner="I_wall_conc", stair="I_stair_conc", floor="I_floor_conc",
    walls=[dict(lv=lv, x=x, doors=d, closed=True) for lv in range(3) for x, d in
           ((198.8, [[198.8, 121.4, 0.85]] if lv == 0 else [[198.8, 125.8, 0.85]] if lv == 1 else []),
            (201.2, [[201.2, 121.0, 0.85]] if lv == 0 else [[201.2, 125.8, 0.85]] if lv == 1 else []))],
    rooms=[room("共用階段(관통)", 0, [198.86, 120.0, 201.14, 129.0], "I_floor_conc", light=[0.9, 1.0, 0.9, 200], note="형광등 한 개 깜빡임"),
           room("住戸(잠김)", 1, [193.7, 121.5, 198.74, 131.5], "I_floor_wood")])

# ---------------------------------------------------------------- 旧旅館 → 木造アパート 朝霧荘(文化住宅, 2026-12-10 골목 스레드와 나눔)
# 고증: 쇼와 30년대 旅館을 쇼와 50년대에 셋방으로 고친 木造 2층 アパート. 風呂なし·共同便所(2F), 집마다 流し台·押入れ → 목욕은 朝霧湯.
# 1F 101·102·103 = 아랫길(남쪽 비스듬한 면) 문, 2F 201~204 = 서쪽 윗길 문(겉 문 자리 = apart_doors.json). 가운데 共用 계단 복도(관통 길 T3, 폭 2 m).
# lv2(22.0) = 북쪽 윗길로 나가는 계단 끝 높이 — 복도 안에만 판, 세대 위는 비움(세대는 2.4 m 천장 판).
def _t3_face(x): return 140.46 - 0.832 * (x - 190.0)          # 남쪽 비스듬한 겉벽 선(안쪽 0.25 여유는 부르는 쪽)
def _t3_north(x): return 153.81 - 0.588 * (x - 190.0)
def _ceil_strips(lv, x0, x1, ylo, yhi, h, step=0.5):
    """비스듬한 겉벽에 맞춰 잘게 나눈 천장 판(사각 판이 겉벽 밖으로 삐져나오지 않게)."""
    out = []; x = x0
    while x < x1 - 1e-6:
        xe = min(x + step, x1)
        a = max(ylo(x), ylo(xe)); b = min(yhi(x), yhi(xe))
        if b - a > 0.05: out.append(SF.B(lv, x, a, xe, b, h, h + 0.05, "I_ceil"))
        x = xe
    return out
B["T3"] = dict(levels=[17.0, 19.9, 22.0], top=26.2, inner="I_wall_wood", stair="I_stair_wood",
    voids=[dict(lv=2, rect=[189.0, 130.0, 196.0, 156.0]), dict(lv=2, rect=[198.0, 130.0, 201.0, 156.0])],
    walls=[dict(lv=0, x=196.0), dict(lv=0, x=198.0),
           dict(lv=0, a=[192.3, 138.4], b=[192.3, 142.5]),
           dict(lv=0, a=[192.3, 142.5], b=[196.0, 142.5]),
           dict(lv=0, a=[190.0, 147.0], b=[196.0, 147.0], doors=[[191.0, 147.0, 0.8]], closed=True),
           dict(lv=0, a=[198.0, 141.0], b=[200.0, 141.0], doors=[[199.0, 141.0, 0.8]], closed=True),
           dict(lv=1, x=196.0), dict(lv=1, x=198.0, doors=[[198.0, 144.2, 0.8]]),
           dict(lv=2, x=196.0), dict(lv=2, x=198.0),
           *[dict(lv=1, a=[190.0, y], b=[196.0 if y < 150 else 195.2, y], h=2.4) for y in (144.4, 147.6, 150.8)],
           dict(lv=1, a=[198.0, 142.5], b=[200.0, 142.5], mat="I_wall_tile"),
           dict(lv=1, a=[198.0, 146.0], b=[200.0, 146.0], mat="I_wall_tile")],
    rooms=[room("共用 계단 복도", 0, [196.06, 134.7, 197.94, 149.6], "I_floor_wood", light=[1.0, 0.88, 0.7, 150], note="알전구 둘. 관통 길 T3"),
           room("101 玄関·台所", 0, [190.2, 140.0, 192.24, 142.44], "I_floor_wood"),
           room("101(6畳, 잠김)", 0, [190.2, 142.56, 195.94, 146.94], "I_floor_tatami"),
           room("102(4畳半, 잠김)", 0, [192.36, 136.0, 195.94, 142.44], "I_floor_tatami"),
           room("103(3畳+流し, 잠김)", 0, [198.06, 133.6, 199.8, 140.94], "I_floor_tatami"),
           room("物置(땅속, 잠김)", 0, [190.2, 147.06, 195.94, 152.6], "I_floor_conc"),
           room("물탱크·청소 도구(잠김)", 0, [198.06, 141.06, 199.8, 148.4], "I_floor_conc"),
           room("201(6畳, 잠김)", 1, [190.2, 135.6, 195.94, 144.34], "I_floor_tatami"),
           room("202(6畳, 잠김)", 1, [190.2, 144.46, 195.94, 147.54], "I_floor_tatami"),
           room("203(6畳, 잠김)", 1, [190.2, 147.66, 195.94, 150.74], "I_floor_tatami"),
           room("204(3畳, 빈 방)", 1, [190.2, 150.86, 195.0, 153.4], "I_floor_tatami"),
           room("共同便所(2F)", 1, [198.06, 142.56, 199.8, 145.94], "I_floor_tile", light=[0.9, 1.0, 0.9, 120], note="형광등. 문 열림"),
           room("계단 끝(북쪽 윗길 문)", 2, [196.06, 148.5, 197.94, 149.6], "I_floor_wood")],
    fixtures=[  # 세대마다 문 옆 流し台(0.55 × 1.2) + 押入れ(0.85 × 1.8)
              SF.B(0, 190.25, 140.9, 190.85, 142.1, 0, 0.85, "I_counter", "101 流し台"),
              SF.B(0, 192.5, 146.1, 194.3, 146.95, 0, 1.8, "I_fusuma", "101 押入れ"),
              SF.B(0, 192.7, 144.0, 193.5, 144.6, 0, 0.33, "I_counter", "101 座卓"),
              SF.B(0, 195.35, 137.5, 195.95, 138.7, 0, 0.85, "I_counter", "102 流し台"),
              SF.B(0, 192.4, 141.6, 194.2, 142.45, 0, 1.8, "I_fusuma", "102 押入れ"),
              SF.B(0, 199.4, 134.0, 199.95, 135.2, 0, 0.85, "I_counter", "103 流し台"),
              SF.B(0, 198.05, 139.2, 198.9, 140.95, 0, 1.8, "I_fusuma", "103 押入れ"),
              *[f for y0, y1, n in ((143.8, 144.35, "201"), (147.0, 147.55, "202"), (150.2, 150.75, "203"))
                for f in (SF.B(1, 190.8, y0, 192.0, y1, 0, 0.85, "I_counter", n + " 流し台"),
                          SF.B(1, 195.1, y1 - 2.35, 195.95, y1 - 0.55, 0, 1.8, "I_fusuma", n + " 押入れ"))],
              SF.B(1, 190.25, 151.0, 190.85, 151.8, 0, 0.85, "I_counter", "204 流し"),
              # 2F 共同便所: 칸 둘(문 맞은편 세면기)
              SF.B(1, 198.6, 143.58, 200.0, 143.62, 0, 2.0, "I_toilet_part", "칸막이"),
              SF.B(1, 198.6, 144.88, 200.0, 144.92, 0, 2.0, "I_toilet_part", "칸막이"),
              SF.B(1, 198.6, 142.55, 198.64, 143.58, 0, 2.0, "I_toilet_door", "칸 문"),
              SF.B(1, 198.6, 144.92, 198.64, 145.95, 0, 2.0, "I_toilet_door", "칸 문"),
              SF.B(1, 199.3, 142.8, 199.75, 143.3, 0, 0.4, "I_porcelain", "변기"),
              SF.B(1, 199.3, 145.25, 199.75, 145.75, 0, 0.4, "I_porcelain", "변기"),
              SF.B(1, 199.55, 143.9, 199.95, 144.6, 0.7, 0.85, "I_porcelain", "세면기"),
              SF.B(1, 198.0, 142.5, 200.0, 146.0, 2.4, 2.45, "I_ceil", "便所 천장"),
              # 2F 세대 천장(2.4 m) — 남·북 겉벽 따라 잘게
              *_ceil_strips(1, 190.0, 196.0, lambda x: max(_t3_face(x) + 0.1, 135.0), lambda x: min(_t3_north(x) - 0.1, 153.9), 2.4)])

# ---------------------------------------------------------------- 古書と珈琲 → コーポ 坂上(2026-12-10 골목 스레드와 나눔)
# 고증: 쇼와 60년대 철골 2층 コーポ. 1F 101·102 = 아랫길(남쪽 비스듬한 면) 문, 1K(流し台·押入れ·작은 욕실 없음 → 朝霧湯).
# 2F 201 = 북쪽 윗길 문, 집주인 가족 2DK(DK + 和室 둘). 동쪽 共用 계단 복도 = 관통 길 T4(폭 2 m).
def _t4_face(x): return 159.93 + 0.699 * (x - 155.75)
B["T4"] = dict(levels=[22.0, 26.0], top=30.2, inner="I_wall_wood", stair="I_stair_wood",
    walls=[dict(lv=0, x=161.0),
           dict(lv=0, a=[158.4, 161.6], b=[158.4, 167.5]),
           dict(lv=0, a=[155.75, 167.5], b=[161.0, 167.5], doors=[[157.0, 167.5, 0.8]], closed=True),
           dict(lv=1, x=161.0),
           dict(lv=1, a=[155.75, 167.5], b=[161.0, 167.5], doors=[[157.2, 167.5, 0.8], [159.7, 167.5, 0.8]]),
           dict(lv=1, a=[158.4, 161.6], b=[158.4, 167.5])],
    rooms=[room("共用 계단 복도", 0, [161.06, 164.0, 164.05, 174.4], "I_floor_conc", light=[0.92, 1.0, 0.95, 150], note="형광등. 관통 길 T4"),
           room("101(1K, 잠김)", 0, [155.95, 160.3, 158.34, 167.44], "I_floor_wood"),
           room("102(1K, 잠김)", 0, [158.46, 161.8, 160.94, 167.44], "I_floor_wood"),
           room("1F 뒤 창고(땅속, 잠김)", 0, [155.95, 167.56, 160.94, 173.3], "I_floor_conc"),
           room("201 DK(집주인, 잠김)", 1, [155.95, 167.56, 160.94, 173.3], "I_floor_wood"),
           room("201 和室 둘", 1, [155.95, 160.3, 160.94, 167.44], "I_floor_tatami")],
    fixtures=[SF.B(0, 155.95, 161.0, 156.55, 162.2, 0, 0.85, "I_counter", "101 流し台"),
              SF.B(0, 156.0, 166.6, 157.8, 167.45, 0, 1.8, "I_fusuma", "101 押入れ"),
              SF.B(0, 160.4, 163.6, 160.95, 164.8, 0, 0.85, "I_counter", "102 流し台"),
              SF.B(0, 158.5, 166.6, 160.3, 167.45, 0, 1.8, "I_fusuma", "102 押入れ"),
              *_ceil_strips(0, 155.75, 161.0, lambda x: _t4_face(x) + 0.1, lambda x: 173.4, 2.5),
              SF.B(1, 160.4, 169.5, 160.95, 171.3, 0, 0.85, "I_counter", "201 流し台·ガス台"),
              SF.B(1, 160.3, 168.0, 160.95, 168.65, 0, 1.6, "I_porcelain", "냉장고"),
              SF.B(1, 157.5, 170.0, 158.7, 170.8, 0.68, 0.72, "I_counter", "식탁"),
              SF.B(1, 156.0, 165.6, 157.0, 167.45, 0, 1.8, "I_fusuma", "和室 押入れ"),
              SF.B(1, 158.5, 165.6, 159.5, 167.45, 0, 1.8, "I_fusuma", "和室 押入れ")])

# ---------------------------------------------------------------- 空き家 (지하 뚜껑문 → 防空壕)
B["T9"] = dict(levels=[22.0, 24.9], top=29.1, inner="I_wall_plaster", stair="I_stair_wood",
    walls=[dict(lv=0, x=112.4, doors=[[112.4, 160.6, 0.9]]),
           dict(lv=0, a=[112.4, 161.4], b=[115.0, 161.4], doors=[[113.7, 161.4, 0.9]]),
           dict(lv=1, x=114.8, doors=[[114.8, 163.5, 0.9]])],
    rooms=[room("土間·복도(뚜껑문)", 0, [112.46, 156.3, 118.4, 161.34], "I_floor_wood", note="복도 바닥 뚜껑문 = 방공호 계단(SB_cellar)"),
           room("居間(빈 방)", 0, [109.6, 157.0, 112.34, 165.0], "I_floor_tatami"),
           room("台所", 0, [112.46, 161.46, 115.0, 164.6], "I_floor_wood"),
           room("2F 빈 방", 1, [109.6, 157.0, 114.74, 165.0], "I_floor_tatami")])

# ---------------------------------------------------------------- 柳瀬写真館
B["H_PHOTO"] = dict(levels=[2.0, 5.0], top=9.2, inner="I_wall_plaster",
    doors=[[195.0, 77.97, 2.0, 1.1]],
    stairs=[dict(pts=[[192.3, 84.15, 2.0], [197.9, 84.15, 5.0]], w=1.0, mat="I_stair_wood")],
    walls=[dict(lv=0, y=80.8, doors=[[194.0, 80.8, 1.0]])],
    rooms=[room("写真館 가게(쇼윈도·접수)", 0, [191.7, 78.17, 198.3, 80.74], "I_floor_wood", light=[1.0, 0.88, 0.7, 300], note="c4_07 쇼윈도(밖에서 봄), 액자 진열"),
           room("撮影室(배경 막·조명)", 0, [191.7, 80.86, 198.3, 84.77], "I_floor_wood"),
           room("2F 住居", 1, [191.7, 78.17, 198.3, 84.77], "I_floor_tatami")],
    fixtures=[dict(lv=0, box=[196.3, 79.6, 198.2, 80.3, 0, 1.0], mat="I_counter", what="접수대"),
              dict(lv=0, box=[192.0, 83.0, 196.0, 83.4, 0, 2.6], mat="I_fixture", what="배경 막(스크린)")])

# ---------------------------------------------------------------- 朝霧駅 駅舎(橋上)
B["STATION"] = dict(levels=[6.0, 12.0], inner="I_wall_plaster", stair="I_stair_conc", floor="I_floor_terrazzo",
    walls=[dict(lv=1, a=[250.0, 112.5], b=[254.8, 112.5], doors=[[251.5, 112.5, 0.9]], closed=True),
           dict(lv=1, a=[250.0, 112.5], b=[250.0, 117.8])],
    rooms=[room("南口 계단홀", 0, [239.2, 105.7, 254.8, 117.8], "I_floor_terrazzo", light=[0.95, 1.0, 1.0, 500]),
           room("自由通路·改札", 1, [239.2, 105.7, 250.0, 117.8], "I_floor_terrazzo", light=[0.95, 1.0, 1.0, 500]),
           room("駅務室(잠김)", 1, [250.06, 112.56, 254.8, 117.8], "I_floor_school")],
    fixtures=[dict(lv=1, box=[244.0 + i * 1.3, 108.0, 244.2 + i * 1.3, 109.4, 0, 1.0], mat="I_locker", what="改札機") for i in range(4)]
             + [dict(lv=1, box=[252.5, 106.0, 254.7, 106.6, 0, 1.6], mat="I_locker", what="券売機")])

# ---------------------------------------------------------------- 학교(1962 特別教室棟·1988 本館·管理棟·体育館·部室棟)
SCHOOL_IN = "I_wall_school"


def school_rows(lv, y_wall, rooms_x, x_lo, x_hi, north=True, skip=()):
    """복도와 방 사이 벽(y_wall) + 방 사이 칸막이. rooms_x = [(이름, x0, x1, 문 x 또는 None, 바닥, 닫힘)]."""
    walls, rooms = [], []
    xs = sorted({x for _, a, b, _, _, _ in rooms_x for x in (a, b)})
    for name, a, b, door, floor, closed in rooms_x:
        if name.startswith("-"): continue                     # 열린 곳(계단실·昇降口 홀)
        dd = [[door, y_wall, 1.0]] if door else []
        walls.append(dict(lv=lv, a=[a, y_wall], b=[b, y_wall], doors=dd, mat=SCHOOL_IN, t=0.15, closed=closed))
        yr = [y_wall + 0.075, None] if north else [None, y_wall - 0.075]
        rooms.append((name, a, b, floor))
    for x in xs:
        if x_lo + 0.3 < x < x_hi - 0.3 and x not in skip:
            walls.append(dict(lv=lv, x=x, **({"from": y_wall} if north else {"to": y_wall}), mat=SCHOOL_IN, t=0.15))
    return walls, rooms


def core(x_a, x_b, y_start, y_turn, y_land, L, dz, w=1.6, flip=False):
    """접이 계단(折り返し): x_a 쪽으로 y_start→y_turn 오르고 층참(y_land) 돌아 x_b 쪽으로 내려옴."""
    e = -0.9 if y_turn > y_start else 0.9                         # 오르기 전·내린 뒤 평지 0.9 m(층 판 위)
    return dict(pts=[[x_a, y_start + e, L], [x_a, y_start, L], [x_a, y_turn, L + dz / 2], [x_a, y_land, L + dz / 2], [x_b, y_land, L + dz / 2],
                     [x_b, y_turn, L + dz / 2], [x_b, y_start, L + dz], [x_b, y_start + e, L + dz]], w=w, mat="I_stair_school", rail=True)


# 特別教室棟(1962): 남쪽 복도 폭 2.7 m(y 50.4~53.1, 1962년 한쪽 복도 관행), 북쪽 방(깊이 9.55), 가운데 계단실 x 191~194.5 + 양 끝 계단(西·東階段).
# 방 배치는 「朝霧高校 규모 고증」(2026-12-10): 이과 4실(化学·物理·生物·地学 + 準備室)·音楽·美術·家庭科·図書室, 층마다 화장실(x 230~236, 배관 한 줄).
# 地学室·暗室 자리는 소품 기준틀 때문에 그대로(지학실은 복도 쪽으로 1.9 m 더 깊어짐 = 뒤 선반 자리).
TL = [5.6, 9.0, 12.4, 15.8]
tw, tr, tf = [], [], []
YW = 53.175
rows = {
    1: [("-stairW", 178.2, 182.0, None, "", False), ("書庫·司書室", 182.0, 191.0, 190.0, "I_floor_school", False),
        ("-core", 191.0, 194.5, None, "", False), ("図書室", 194.5, 206.0, 195.4, "I_floor_wood", False),
        ("-昇降口", 206.0, 222.0, None, "", False), ("購買", 222.0, 230.0, 223.0, "I_floor_school", False),
        ("WC 男", 230.0, 233.0, 231.0, "I_floor_tile", False), ("WC 女", 233.0, 236.0, 235.0, "I_floor_tile", False),
        ("-stairE", 236.0, 239.8, None, "", False)],
    2: [("-stairW", 178.2, 182.0, None, "", False), ("音楽室", 182.0, 191.0, 190.0, "I_floor_wood", False),
        ("-core", 191.0, 194.5, None, "", False), ("美術室", 194.5, 206.0, 195.4, "I_floor_wood", False),
        ("美術準備室", 206.0, 210.0, 207.0, "I_floor_school", True), ("物理室", 210.0, 220.0, 211.0, "I_floor_school", False),
        ("家庭科室", 220.0, 230.0, 221.0, "I_floor_school", False),
        ("WC 男", 230.0, 233.0, 231.0, "I_floor_tile", False), ("WC 女", 233.0, 236.0, 235.0, "I_floor_tile", False),
        ("-stairE", 236.0, 239.8, None, "", False)],
    3: [("-stairW", 178.2, 182.0, None, "", False), ("化学室", 182.0, 191.0, 190.0, "I_floor_school", False),
        ("-core", 191.0, 194.5, None, "", False), ("化学準備室", 194.5, 199.2, 195.4, "I_floor_school", True), ("-junbi", 199.2, 204.0, None, "", False),
        ("-地学室", 204.0, 213.075, None, "", False), ("生物室", 213.075, 224.0, 214.0, "I_floor_school", False),
        ("生物準備室", 224.0, 230.0, 225.0, "I_floor_school", True),
        ("WC 男", 230.0, 233.0, 231.0, "I_floor_tile", False), ("WC 女", 233.0, 236.0, 235.0, "I_floor_tile", False),
        ("-stairE", 236.0, 239.8, None, "", False)]}
for lv, rx in rows.items():
    w_, r_ = school_rows(lv, YW, rx, 178.2, 239.8, skip=(204.0, 213.075, 199.2) if lv == 3 else (206.0, 222.0) if lv == 1 else ())
    tw += w_
    for name, a, b, fl in r_: tr.append(room(name, lv, [a + 0.08, YW + 0.075, b - 0.08, 62.8], fl))
    tr.append(room("복도(特%dF)" % lv, lv, [178.2, 50.4, 239.8, YW - 0.075], "I_floor_school", light=[0.95, 1.0, 1.0, 300]))
    tf += [dict(lv=lv, box=[x, 50.42, x + 1.8, 50.95, 0, 0.85], mat="I_wall_tile", what="손 씻는 곳(手洗い場)") for x in (186.0, 216.0)]
    tf += [dict(lv=lv, box=[x, 50.42, x + 0.4, 50.72, 0, 3.4], mat=SCHOOL_IN, what="벽기둥") for x in (184.0, 190.0, 202.0, 214.0, 226.0, 232.0)]
    tf += SF.toilet(lv, 230.08, 232.92, YW + 0.075, 62.72, YW, "M", stalls=2, urinals=4) + SF.toilet(lv, 233.08, 235.92, YW + 0.075, 62.72, YW, "F", stalls=5)
# 昇降口(正門 쪽 북문 x 217.3): 문 → 土間(테라조) → 下足箱 양면 줄 4개(통로 1.6 m, 줄마다 4 m = 칸 16열 × 6단 × 양면 = 192칸, 합 768칸:
# 1988년 정점 540명 + 손님) → 簀の子 → 복도. 2026년엔 앞쪽 300칸쯤만 이름표. 문 옆 긴 우산꽂이 3개.
tr.append(room("昇降口(正門)", 1, [206.0, 50.4, 222.0, 62.8], "I_floor_terrazzo", light=[0.95, 1.0, 1.0, 400],
               note="下足箱 4줄 × 4 m(768칸, 2026년엔 약 300칸 사용), 簀の子 = 남쪽(복도 쪽), 우산꽂이 = 북문 옆"))
for xc in (207.25, 209.55, 211.85, 214.15):
    tf += SF.getabako(1, xc, 55.6, 59.6)
tf += SF.sunoko(1, 206.6, 215.0, 54.0, 55.25)
tf += SF.kasatate(1, 218.6, 61.9, 221.4, 62.25) + SF.kasatate(1, 218.6, 59.2, 221.4, 59.55) + SF.kasatate(1, 206.3, 61.9, 209.1, 62.25)
tf += [dict(lv=1, box=[219.2, 53.6, 221.6, 54.0, 0, 1.2], mat="I_shelf", what="손님 슬리퍼 선반"),
       dict(lv=1, box=[220.2, 56.0, 221.8, 56.5, 0, 0.8], mat="I_shelf", what="분실물 상자(우산)")]
tw += [dict(lv=1, x=206.0, **{"from": YW}, mat=SCHOOL_IN, t=0.15), dict(lv=1, x=222.0, **{"from": YW}, mat=SCHOOL_IN, t=0.15)]
# 1F 図書室·書庫, 2F 美術·音楽·物理, 3F 化学·生物 — 붙박이
tf += SF.shelves(1, 194.6, 205.9, 62.25, 62.72, h=2.1) + SF.shelves(1, 182.1, 190.9, 62.25, 62.72, h=2.1)
tf += [b_ for x in (184.0, 186.2, 188.4) for b_ in SF.shelves(1, x, x + 0.45, 55.0, 60.5, h=2.1)]
tf += [dict(lv=1, box=[x, y, x + 1.8, y + 0.9, 0, 0.72], mat="I_desk", what="열람 책상") for x in (197.0, 200.0, 203.0) for y in (56.0, 58.4)]
tf += [dict(lv=1, box=[195.0, 53.4, 197.4, 54.0, 0, 1.0], mat="I_counter", what="대출 카운터")]
for lv_, a_, b_ in ((2, 210.0, 220.0), (3, 182.0, 191.0), (3, 213.075, 224.0)):                 # 실험대(6인용 × 4~6)
    xs_ = [a_ + 1.6 + i * 2.4 for i in range(int((b_ - a_ - 2.4) / 2.4) + 1)]
    tf += [dict(lv=lv_, box=[x - 0.6, y - 0.75, x + 0.6, y + 0.75, 0, 0.82], mat="I_counter", what="실험대") for x in xs_ for y in (56.4, 59.6)]
    tf += [dict(lv=lv_, box=[a_ + 0.1, 57.0, a_ + 0.14, 61.5, 0.85, 2.05], mat="I_board", what="칠판")]
tf += [dict(lv=2, box=[x - 0.9, y - 0.45, x + 0.9, y + 0.45, 0, 0.75], mat="I_desk", what="미술 책상") for x in (197.5, 200.5, 203.5) for y in (56.5, 59.5)]
tf += [dict(lv=2, box=[183.0, 60.4, 185.6, 62.0, 0, 1.0], mat="I_piano", what="그랜드 피아노"),
       dict(lv=2, box=[182.1, 53.4, 182.5, 58.0, 0, 1.9], mat="I_shelf", what="악기장")]
tf += [dict(lv=2, box=[x - 0.6, y - 0.6, x + 0.6, y + 0.6, 0, 0.85], mat="I_counter", what="조리대") for x in (222.2, 225.0, 227.8) for y in (56.4, 59.6)]
# 3F: 준비실 = 암실(소품 틀 3.6×4.5, theta 90), 지학실(9×7.5) — 맥 스레드 interiors.json·PR 6 rooms 와 같은 자리
tw += [dict(lv=3, a=[204.0, YW], b=[204.0, 62.8], doors=[[204.0, 56.45, 0.9]], mat=SCHOOL_IN, t=0.15),
       dict(lv=3, a=[199.275, YW], b=[199.275, 62.8], doors=[[199.275, 60.6, 0.8]], mat=SCHOOL_IN, t=0.15, closed=True),
       dict(lv=3, a=[199.2, YW], b=[204.075, YW], mat=SCHOOL_IN, t=0.15),
       dict(lv=3, a=[199.2, 54.575], b=[204.075, 54.575], mat=SCHOOL_IN, t=0.15),
       dict(lv=3, a=[199.2, 58.325], b=[204.0, 58.325], mat="I_wall_dark", t=0.15),
       dict(lv=3, a=[204.075, YW], b=[213.15, YW], doors=[[211.9, YW, 1.0], [205.2, YW, 1.0]], mat=SCHOOL_IN, t=0.15),
       dict(lv=3, a=[213.075, YW], b=[213.075, 62.8], mat=SCHOOL_IN, t=0.15)]
tf += SF.shelves(3, 206.0, 211.1, 53.3, 53.75, h=1.8)                                          # 지학실 뒤(복도 쪽) 표본·암석 선반
tr += [room("地学室 ★(지학실)", 3, [204.075, YW + 0.075, 213.0, 62.8], "I_floor_wood", props="jigaku",
            frame=dict(center=[208.5, 59.05, 15.8], theta=0, size=[9.0, 7.5, 3.0]), light=[0.92, 0.96, 1.0, 700],
            note="창 = 북쪽(+y) 벽, 칠판 = 서쪽(-x). 문: 복도 쪽 x 211.9 + 앞문 x 205.2, 준비실 문 = 서쪽 벽 y 56.45. 소품 틀(y 55.3~62.8) 뒤 1.9 m = 표본 선반 자리"),
       room("準備室 = 暗室(写真部)", 3, [199.35, 54.65, 203.85, 58.25], "I_floor_dark", props="junbi",
            frame=dict(center=[201.6, 56.45, 15.8], theta=90, size=[3.6, 4.5, 3.0]), light=[1.0, 0.08, 0.04, 300],
            note="지학실에서만 들어감(문 = 소품 틀 -y 벽 가운데 = x 203.85). 벽은 검은 칠(I_wall_dark) — 실내 벽 재질은 표 walls.mat"),
       room("写真部 倉庫(잠김)", 3, [199.35, 58.4, 203.85, 62.8], "I_floor_school"),
       room("中央階段", 0, [191.0, YW + 0.075, 194.5, 62.8], "I_floor_school", note="B1 보일러실 ~ 옥상 塔屋")]
# B1(반지하): 보일러실·배관 통로·옛 기록 창고. 문 = 계단실, 북쪽 굴(SD_cellar: 下宿 지하 → 보일러실)
tw += [dict(lv=0, a=[186.0, YW], b=[226.0, YW], mat="I_wall_conc", t=0.15), dict(lv=0, x=186.0, **{"from": YW}, mat="I_wall_conc"),
       dict(lv=0, x=226.0, **{"from": YW}, mat="I_wall_conc"), dict(lv=0, x=204.0, **{"from": YW}, doors=[[204.0, 59.0, 0.9]], mat="I_wall_conc"),
       dict(lv=0, x=214.0, **{"from": YW}, doors=[[214.0, 59.0, 0.9]], mat="I_wall_conc")]
tr += [room("ボイラー室", 0, [186.1, YW + 0.075, 203.9, 62.8], "I_floor_conc", light=[1.0, 0.62, 0.3, 150], note="SD_cellar 굴이 북쪽 벽으로 들어옴"),
       room("配管通路", 0, [204.1, YW + 0.075, 213.9, 62.8], "I_floor_conc"), room("旧校史資料倉庫", 0, [214.1, YW + 0.075, 225.9, 62.8], "I_floor_conc")]
tf += [dict(lv=0, box=[187.0, 58.5, 190.5, 61.5, 0, 2.6], mat="I_boiler", what="보일러"),
       dict(lv=0, box=[200.0, 61.8, 201.4, 62.55, 0, 0.6], mat="I_fixture", what="창 밑 낡은 작업대(SD_window 디딤)")]
B["SCH_TOKU"] = dict(levels=TL, roof_z=19.2, inner=SCHOOL_IN, floor="I_floor_school", stair="I_stair_school", tower=True,
    skip_paths=["SCH:特2F-管理棟", "SD_window", "SD_window_in"], doors=[[240.0, 52.0, 12.4, 2.4], [200.7, 63.0, 6.35, 1.6, 2.1]],   # 둘째 = 보일러실 반지하 띠창 한 칸(세로살 사이 1.6 m)을 열어 둠, 창턱 = 뒤뜰 땅 +0.35(한 걸음)(SD_window 넘어 들어감)
    stairs=[core(191.9, 193.6, 57.4, 61.0, 61.75, L, 3.4) for L in TL]
           + [core(179.0, 181.0, 57.4, 61.0, 61.75, L, 3.4) for L in TL[1:3]] + [core(236.95, 238.95, 57.4, 61.0, 61.75, L, 3.4) for L in TL[1:3]],
    walls=tw, rooms=tr, fixtures=tf,
    extras=[dict(type="tower", rect=[190.8, 55.1, 194.7, 63.0], z=19.2, h=2.7, door=[193.6, 55.1, 1.2]),
            # 반지하 띠창 앞 콘크리트 디딤(뒤뜰 땅 6.0 → 창턱 6.35): 벽과 땅 사이 틈(지형 구멍 칸)에 발이 빠지지 않게
            dict(type="box", box=[199.8, 62.95, 201.6, 63.75, 5.3, 6.12], mat="R_conc_stair", outside=True)])

# 本館(1988): 건물 y 24.4~36(zone.py), 북쪽 복도 폭 2.7 m(y 33.1~35.8), 남쪽 교실 깊이 8.35(y 24.6~32.95) + 바깥 남쪽 발코니 1.5 m(2F~4F).
# 층마다: 西階段 | 교실 A(7.5 m) | WC 男 2.0·女 2.6 m | 中央階段 | 교실 B·C(8 m) | 教材室(4 m) | 東階段. 교실 3 × 4층 = 12(1988년 정점 학년 4반),
# 2026년엔 9반 + 保健室·視聴覚室·빈 교실. 칠판 = 서쪽 벽(남쪽 창이 학생 왼쪽), 사물함 = 동쪽 벽.
HL = [12.0, 15.6, 19.2, 22.8]
hw, hr, hf = [], [], []
YH = 33.025
HY0, HY1 = 24.6, YH - 0.075
hrows = {0: ["保健室", "1-1", "1-2"], 1: ["1-3", "2-1", "2-2"], 2: ["2-3", "3-1", "3-2"], 3: ["視聴覚室", "3-3", "空き教室(신사 정면 창)"]}
for lv, (nA, nB, nC) in hrows.items():
    bays = [(nA, 184.0, 191.5), ("WC 男", 191.5, 193.5), ("WC 女", 193.5, 196.075), (nB, 199.925, 207.925), (nC, 207.925, 215.925), ("教材室", 215.925, 220.0)]
    for name, a, b in bays:
        cls = b - a > 7
        doors = [[a + 1.0, YH, 1.0], [b - 1.0, YH, 1.0]] if cls else [[(a + b) / 2, YH, 0.8]]
        hw.append(dict(lv=lv, a=[a, YH], b=[b, YH], doors=doors, mat=SCHOOL_IN, t=0.15, closed=(name == "教材室")))
        fl = "I_floor_tile" if name.startswith("WC") else "I_floor_school" if ("室" in name and "教室" not in name) else "I_floor_wood"
        hr.append(room(name, lv, [a + 0.08, HY0, b - 0.08, HY1], fl, light=[0.95, 1.0, 1.0, 400]))
        if name == "保健室": hf.extend(SF.hoken(lv, a + 0.08, b - 0.08, HY0, HY1))
        elif name.startswith("空き"): hf.extend(SF.classroom(lv, a + 0.08, b - 0.08, HY0, HY1, stacked=True))
        elif cls: hf.extend(SF.classroom(lv, a + 0.08, b - 0.08, HY0, HY1, seats=36 if name == "視聴覚室" else 34 if lv < 3 else 30))
        elif name == "WC 男": hf.extend(SF.toilet(lv, a + 0.08, b - 0.08, HY0, HY1, YH, "M", stalls=2, urinals=4))
        elif name == "WC 女": hf.extend(SF.toilet(lv, a + 0.08, b - 0.08, HY0, HY1, YH, "F", stalls=5))
        elif name == "教材室": hf.extend(SF.shelves(lv, a + 0.1, b - 0.1, HY0 + 0.05, HY0 + 0.5) + SF.shelves(lv, a + 0.1, a + 0.55, HY0 + 0.8, HY1 - 1.0))
    for x in (184.0, 191.5, 193.5, 196.075, 199.925, 207.925, 215.925, 220.0):
        hw.append(dict(lv=lv, x=x, to=YH, mat=SCHOOL_IN, t=0.15))
    hw.append(dict(lv=lv, a=[196.075, 25.3], b=[199.925, 25.3], mat=SCHOOL_IN, t=0.15))
    hr.append(room("복도(本%dF)" % (lv + 1), lv, [180.2, YH + 0.075, 223.8, 35.8], "I_floor_school", light=[0.95, 1.0, 1.0, 300]))
hr[0]["note"] = "c1_07·c1_08 본관 1층(현관 홀 = 계단실 앞 복도)"
hf += [dict(lv=lv, box=[x, 35.25, x + 1.8, 35.78, 0, 0.85], mat="I_wall_tile", what="손 씻는 곳") for lv in range(4) for x in (201.0, 210.0)]
B["SCH_HON"] = dict(levels=HL, inner=SCHOOL_IN, floor="I_floor_school", stair="I_stair_school",
    stairs=[core(197.05, 198.95, 30.6, 26.95, 26.2, L, 3.6) for L in HL[:-1]]
           + [core(181.0, 183.0, 30.6, 26.95, 26.2, L, 3.6) for L in HL[:-1]] + [core(220.95, 222.95, 30.6, 26.95, 26.2, L, 3.6) for L in HL[:-1]],
    walls=hw, rooms=hr, fixtures=hf,
    extras=[e for z in HL[1:] for e in (dict(type="box", box=[180.0, 22.9, 224.0, 24.45, z - 0.18, z], mat="R_conc_stair", outside=True),
                                         dict(type="box", box=[180.0, 22.9, 224.0, 23.02, z, z + 1.05], mat="R_conc_stair", outside=True))]
           + [dict(type="box", box=[x, 22.9, x + 0.12, 24.45, z, z + 1.05], mat="R_conc_stair", outside=True) for z in HL[1:] for x in (180.0, 223.88)])

# 管理棟: 남쪽 복도, 서쪽 끝 계단실 x 248.2~251.9, 特2F 과 2층에서 渡り. 교직원 약 30명(「朝霧高校 규모 고증」).
# 층마다 동쪽 끝 WC(x 278~281.8, 남 1.9·여 1.9 m, 배관 한 줄). 1F 玄関(교직원·손님 출입구) = 교직원 下足箱·슬리퍼 선반·우산꽂이·簀の子.
KL = [9.0, 12.4, 15.8]
kw, kr, kf = [], [], []
YK = 53.1
KY0, KY1 = YK + 0.075, 61.8
krows = {0: [("-core", 248.2, 251.9, None), ("事務室", 251.9, 260.0, 252.8), ("校長室", 260.0, 270.0, 261.0), ("-玄関", 270.0, 278.0, None),
             ("WC 男", 278.0, 279.9, 279.0), ("WC 女", 279.9, 281.8, 280.85)],
         1: [("-core", 248.2, 251.9, None), ("職員室", 251.9, 274.0, 252.8), ("印刷室", 274.0, 278.0, 275.0),
             ("WC 男", 278.0, 279.9, 279.0), ("WC 女", 279.9, 281.8, 280.85)],
         2: [("-core", 248.2, 251.9, None), ("放送室 ★", 251.9, 260.0, 252.8), ("会議室", 260.0, 274.0, 261.0), ("進路指導室", 274.0, 278.0, 275.0),
             ("WC 男", 278.0, 279.9, 279.0), ("WC 女", 279.9, 281.8, 280.85)]}
for lv, rx in krows.items():
    for name, a, b, door in rx:
        if name.startswith("-"):
            continue
        dd = [[door, YK, 1.0]] + ([[b - 1.0, YK, 1.0]] if name == "職員室" else [])
        kw.append(dict(lv=lv, a=[a, YK], b=[b, YK], doors=dd, mat=SCHOOL_IN, t=0.15))
        kr.append(room(name, lv, [a + 0.08, KY0, b - 0.08, KY1], "I_floor_tile" if name.startswith("WC") else "I_floor_school", light=[0.95, 1.0, 1.0, 400]))
        if name == "WC 男": kf.extend(SF.toilet(lv, a + 0.08, b - 0.08, KY0, KY1, YK, "M", stalls=1, urinals=2, sinks=1))
        if name == "WC 女": kf.extend(SF.toilet(lv, a + 0.08, b - 0.08, KY0, KY1, YK, "F", stalls=3, sinks=1))
    for x in sorted({v for _, a, b, _ in rx for v in (a, b)}):
        if 248.5 < x < 281.5: kw.append(dict(lv=lv, x=x, **{"from": YK}, mat=SCHOOL_IN, t=0.15))
    kr.append(room("복도(管%dF)" % (lv + 1), lv, [248.2, 50.2, 281.8, YK - 0.075], "I_floor_school"))
kr.append(room("玄関", 0, [270.0, KY0, 278.0, KY1], "I_floor_terrazzo", note="교직원·손님 출입구(남쪽 문 x 276). 교직원 下足箱 48칸·손님 슬리퍼"))
# 1F 玄関
kf += SF.getabako(0, 270.45, 56.0, 60.0, depth=0.35, tiers=6) + SF.sunoko(0, 270.9, 277.6, 53.4, 54.6)
kf += SF.kasatate(0, 276.8, 58.2, 277.15, 60.6)
kf += [SF.B(0, 274.6, 61.3, 277.4, 61.7, 0.0, 1.2, "I_shelf", "손님 슬리퍼 선반"), SF.B(0, 271.0, 61.35, 273.8, 61.72, 1.1, 1.75, "I_cork", "행사 게시판")]
# 1F 事務室: 복도 쪽 접수 창구 카운터 + 책상 3 + 캐비닛
kf += [SF.B(0, 253.0, KY0 + 0.05, 258.8, KY0 + 0.6, 0.0, 1.0, "I_counter", "접수 카운터")]
kf += [b_ for x in (253.2, 255.4) for b_ in (SF.B(0, x, 57.0, x + 1.2, 57.7, 0.70, 0.73, "I_desk", "사무 책상"), SF.B(0, x + 0.7, 57.05, x + 1.15, 57.65, 0.0, 0.68, "I_metal"))]
kf += SF.steel_lockers(0, 252.0, 259.9, 61.3, 61.72, 6, h=1.8, mat="I_shelf")
# 1F 校長室: 큰 책상 + 응접 소파(맞은편 둘 + 낮은 탁자) + 歴代校長 액자 줄
kf += [SF.B(0, 266.8, 58.6, 268.6, 59.5, 0.0, 0.74, "I_desk", "校長 책상"), SF.B(0, 267.5, 59.9, 268.0, 60.4, 0.0, 1.05, "I_chair"),
       SF.B(0, 261.0, 55.0, 263.0, 55.8, 0.0, 0.42, "I_sofa", "응접 소파"), SF.B(0, 261.0, 57.6, 263.0, 58.4, 0.0, 0.42, "I_sofa"),
       SF.B(0, 261.3, 56.1, 262.7, 57.3, 0.0, 0.38, "I_desk", "낮은 탁자"), SF.B(0, 269.5, 54.0, 269.92, 57.5, 0.0, 1.8, "I_shelf", "트로피 진열장")]
kf += [SF.B(0, 260.6 + i * 1.05, 61.7, 261.4 + i * 1.05, 61.72, 2.0, 2.65, "I_frame", "歴代校長 사진" if i == 0 else None) for i in range(8)]
# 2F 職員室: 島型 책상 4섬 × 8 = 32석(교사 30 + 강사), 교감 책상(창 앞 서쪽 끝), 予定黒板, 캐비닛, 우편함
for x0_ in (255.0, 261.0):
    kf += SF.staff_island(1, x0_, 55.9) + SF.staff_island(1, x0_, 59.6)
kf += [SF.B(1, 270.0, 57.2, 271.4, 58.0, 0.70, 0.74, "I_desk", "教頭 책상"), SF.B(1, 270.6, 58.2, 271.0, 58.6, 0.0, 1.0, "I_chair"),
       SF.B(1, 252.0, 54.5, 252.05, 60.5, 0.85, 2.0, "I_board", "予定黒板(행사·출장)")]
kf += SF.steel_lockers(1, 260.0, 273.9, 61.3, 61.72, 12, h=1.8, mat="I_shelf") + SF.shelves(1, 273.4, 273.9, 54.0, 57.0, h=1.6, tiers=8, mat="I_locker")
kf += [SF.B(1, 268.2, 59.0, 271.8, 60.6, 0.70, 0.74, "I_desk", "회의 탁자(학년 모임)")]
# 2F 印刷室: 인쇄기 2·종이 선반
kf += [SF.B(1, 274.4, 56.0, 275.6, 56.8, 0.0, 1.1, "I_machine", "인쇄기(輪転機)"), SF.B(1, 274.4, 58.0, 275.6, 58.8, 0.0, 1.1, "I_machine", "복사기")]
kf += SF.shelves(1, 277.4, 277.9, 54.0, 61.5, h=1.8, tiers=6)
# 3F 放送室: 조정 책상·기기 선반·마이크 / 会議室: 긴 탁자 / 進路指導室: 자료 선반 + 상담 탁자
kf += [SF.B(2, 252.2, 58.8, 255.8, 59.6, 0.0, 0.85, "I_machine", "방송 조정 책상"), SF.B(2, 256.2, 61.2, 259.8, 61.72, 0.0, 1.9, "I_machine", "기기 선반"),
       SF.B(2, 253.5, 57.3, 255.0, 58.0, 0.70, 0.74, "I_desk")]
kf += [SF.B(2, 262.0, 56.6, 272.0, 58.4, 0.70, 0.74, "I_desk", "회의 탁자")] + [SF.B(2, x, y, x + 0.45, y + 0.45, 0.0, 0.45, "I_chair") for x in range(262, 272) for y in (55.9, 58.6)]
kf += SF.shelves(2, 274.1, 277.9, 61.25, 61.72, h=2.0) + [SF.B(2, 275.0, 56.5, 277.0, 57.7, 0.70, 0.74, "I_desk", "상담 탁자")]
B["SCH_KAN"] = dict(levels=KL, roof_z=19.2, inner=SCHOOL_IN, floor="I_floor_school", stair="I_stair_school",
    skip_paths=["SCH:特2F-管理棟"], doors=[[248.0, 51.8, 12.4, 2.2], [276.0, 50.0, 9.0, 1.8]],
    stairs=[core(249.1, 251.0, 53.9, 57.55, 58.3, L, 3.4, w=1.6) for L in KL[:-1]], walls=kw, rooms=kr, fixtures=kf)

# 体育館: 아레나(바닥 12, 지붕 높임), 동쪽 무대, 북쪽 2층 관람석(16.5) + 동쪽 벽 계단
B["SCH_GYM"] = dict(levels=[12.0], top=23.0, inner="I_wall_wood", floor="I_floor_wood",
    stairs=[dict(pts=[[282.9, 25.6, 12.0], [282.9, 33.0, 16.5], [282.9, 34.8, 16.5]], w=1.4, mat="I_stair_wood", rail=True)],
    # 작고 낡은 체육관(사용자 2026-12-10): 농구 코트 한 면(28×15, 가운데 x 258.4). 동쪽 끝 무대 옆에 男·女 更衣室(높이 2.8 단층, 천장 판).
    walls=[dict(lv=0, a=[276.5, 25.15], b=[276.5, 33.65], doors=[[276.5, 27.3, 0.9], [276.5, 31.5, 0.9]], mat="I_wall_wood", t=0.12, h=2.8),
           dict(lv=0, a=[276.44, 25.15], b=[282.1, 25.15], mat="I_wall_wood", t=0.12, h=2.8),
           dict(lv=0, a=[276.5, 29.4], b=[282.1, 29.4], mat="I_wall_wood", t=0.12, h=2.8),
           dict(lv=0, a=[276.44, 33.65], b=[282.1, 33.65], mat="I_wall_wood", t=0.12, h=2.8),
           dict(lv=0, a=[282.1, 25.09], b=[282.1, 33.71], mat="I_wall_wood", t=0.12, h=2.8)],
    rooms=[room("アリーナ", 0, [240.4, 18.4, 276.4, 35.6], "I_floor_wood", light=[1.0, 0.98, 0.92, 900], note="c6_01 분실물 우산은 무대 옆 상자. 농구 코트 한 면"),
           room("観覧席(2F 16.5)", 0, [242.0, 33.8, 283.6, 35.6], "I_floor_wood", note="운동장·불꽃 방향 창"),
           room("男子更衣室", 0, [276.56, 25.21, 282.04, 29.34], "I_floor_wood", light=[1.0, 0.98, 0.92, 200]),
           room("女子更衣室", 0, [276.56, 29.46, 282.04, 33.59], "I_floor_wood", light=[1.0, 0.98, 0.92, 200])],
    fixtures=[dict(lv=0, box=[277.0, 18.4, 283.6, 25.0, 0, 1.0], mat="I_stage", what="무대"),
              dict(lv=0, box=[242.0, 33.8, 282.2, 35.6, 4.3, 4.5], mat="I_floor_wood", what="관람석 바닥"),
              dict(lv=0, box=[276.44, 25.09, 282.16, 33.71, 2.8, 2.9], mat="I_ceil", what="更衣室 천장")]
             + [b_ for y0_, y1_ in ((25.25, 29.3), (29.5, 33.55)) for b_ in SF.shelves(0, 281.5, 282.0, y0_ + 0.2, y1_ - 0.2, h=1.8, tiers=3, mat="I_locker")]
             + [dict(lv=0, box=[x, 26.1, x + 0.4, 27.9, 0.0, 0.42], mat="I_desk", what="긴 의자") for x in (278.6,)]
             + [dict(lv=0, box=[x, 30.3, x + 0.4, 32.1, 0.0, 0.42], mat="I_desk", what="긴 의자") for x in (278.6,)]
             + [b_ for x_, d_ in ((244.6, 1), (272.2, -1)) for b_ in (dict(lv=0, box=[x_ - 0.03, 26.1, x_ + 0.03, 27.9, 2.9, 3.95], mat="I_glass", what="농구 백보드"),
                                                                         dict(lv=0, box=[x_ - d_ * 1.6 - 0.05, 26.95, x_ + 0.05, 27.05, 3.9, 3.98], mat="I_metal"))],
    extras=[dict(type="rail_box", rect=[242.0, 33.8, 282.2, 35.7, 16.5], open=[[282.2, 33.8, 282.2, 35.7], [242.0, 35.7, 242.0, 33.8],
                                                                                  [282.2, 35.7, 242.0, 35.7]])])

# 部室棟: 남쪽 복도, 서쪽 끝 계단. 1F = 운동부 다섯 칸(칸 2.65 × 7.8 m: 철 사물함 + 긴 의자 + 공 바구니), 2F = 写真部·天文部 + 빈 部室(옛 山岳部) + 文化祭 도구 창고.
# 2026년 전교 290명 → 운동부 6~8개 중 다섯이 여기(나머지는 체육관 器具庫). 문패는 엔진 소품.
BL = [12.0, 15.4]
BU1 = ["野球部", "サッカー部", "陸上部", "バスケ部", "テニス部"]
bw = [dict(lv=lv, a=[162.55, 37.975], b=[175.8, 37.975], doors=[[x + 1.3, 37.975, 0.9] for x in (162.55, 165.2, 167.85, 170.5, 173.15)] if lv == 0
           else [[163.5, 37.975, 0.9], [166.9, 37.975, 0.9], [169.5, 37.975, 0.9]], mat=SCHOOL_IN, t=0.15) for lv in (0, 1)]
bw += [dict(lv=0, x=x, **{"from": 37.975}, mat=SCHOOL_IN) for x in (165.2, 167.85, 170.5, 173.15)] + [dict(lv=1, x=x, **{"from": 37.975}, mat=SCHOOL_IN) for x in (165.5, 168.4)]
bw += [dict(lv=lv, x=162.55, **{"from": 37.975}, mat=SCHOOL_IN) for lv in (0, 1)]
bf = []
for i, (a_, b_) in enumerate(zip((162.55, 165.2, 167.85, 170.5, 173.15), (165.2, 167.85, 170.5, 173.15, 175.8))):
    bf += SF.steel_lockers(0, a_ + 0.1, b_ - 0.1, 45.3, 45.75, 4) + [SF.B(0, a_ + 0.2, 41.0, a_ + 0.55, 44.0, 0.0, 0.42, "I_desk", "긴 의자")]
    bf += SF.shelves(0, b_ - 0.5, b_ - 0.08, 39.0, 42.5, h=1.8, tiers=4)
    if i in (0, 1, 3): bf.append(SF.B(0, a_ + 1.0, 42.2, a_ + 1.8, 43.0, 0.0, 0.8, "I_metal", "공 바구니"))
bf += SF.shelves(1, 162.7, 165.3, 45.3, 45.72, h=1.8) + [SF.B(1, 165.8, 44.0, 168.2, 45.7, 0.0, 1.2, "I_fixture", "文化祭 도구(간판·천막 묶음)")]
bf += SF.steel_lockers(1, 162.7, 165.3, 38.2, 38.6, 3) 
B["SCH_BU"] = dict(levels=BL, roof_z=19.0, inner=SCHOOL_IN, floor="I_floor_school", stair="I_stair_school",
    stairs=[core(160.85, 161.95, 38.3, 42.05, 42.55, 12.0, 3.4, w=1.0)], walls=bw, fixtures=bf,
    rooms=[room(n_, 0, [a_ + 0.08, 38.05, b_ - 0.08, 45.8], "I_floor_school", note="c3_03 우산 하나 = 1층 복도" if i == 0 else None)
           for i, (n_, a_, b_) in enumerate(zip(BU1, (162.55, 165.2, 167.85, 170.5, 173.15), (165.2, 167.85, 170.5, 173.15, 175.8)))]
          + [room("복도(部1F)", 0, [160.2, 36.2, 175.8, 37.9], "I_floor_school"),
             room("写真部·天文部 部室 ★", 1, [168.46, 38.05, 175.8, 45.8], "I_floor_wood", light=[1.0, 0.9, 0.75, 300]),
             room("空き部室(옛 山岳部)", 1, [162.6, 38.05, 165.44, 45.8], "I_floor_school"),
             room("倉庫(文化祭 도구)", 1, [165.56, 38.05, 168.34, 45.8], "I_floor_school")])

# 학교 渡り廊下(건물 밖 토막): 지붕·옆벽. 바닥은 make_meshes 의 R_school_bridge(다리) 또는 여기서(floor=True)
EXTRA_SCHOOL = [
    dict(type="walkway", pts=[[200.0, 50.0, 12.4], [200.0, 36.0, 12.0]], w=2.4, roof=2.6, sides="posts"),             # ① 지붕 덮인 渡り
    dict(type="walkway", pts=[[207.24, 50.0, 15.8], [202.4, 36.0, 15.6]], w=2.4, roof=2.7, sides="glass"),            # ② 실내 구름다리(c3_02)
    dict(type="walkway", pts=[[200.0, 50.0, 19.2], [200.0, 36.0, 19.2]], w=2.4, roof=2.6, sides="fence"),            # ③ 옥상 철망
    dict(type="walkway", pts=[[240.0, 52.0, 12.4], [248.0, 51.8, 12.4]], w=2.4, roof=2.6, sides="glass", floor=True),  # 管理棟 연결(2층)
    dict(type="walkway", pts=[[224.0, 34.4, 12.0], [240.0, 34.4, 12.0]], w=2.4, roof=2.6, sides="posts", floor=True, floor_mat="I_floor_conc"),
    dict(type="walkway", pts=[[180.0, 35.0, 12.0], [176.0, 37.05, 12.0]], w=1.6, roof=2.6, sides="posts"),
    dict(type="walkway", pts=[[213.85, 65.15, 7.6], [214.3, 64.8, 7.6], [217.3, 63.9, 9.0], [217.3, 63.0, 9.0]], w=2.2, roof=2.8, sides="posts", floor=True, floor_mat="R_conc_stair")]
B["SCH_TOKU"]["extras"] += EXTRA_SCHOOL

# ---------------------------------------------------------------- 땅속: 방공호 창고(SB:kura) — PR 6 소품 bunker 틀 3×5
U.append(dict(name="防空壕 倉庫(天文部·写真部)", rect=[110.0, 146.2, 113.0, 151.2], z=17.4, h=2.2, door=[111.5, 146.2, 1.1], door_depth=0.45,
              floor="I_floor_conc", wall="I_wall_conc", props="bunker", frame=dict(center=[111.5, 148.7, 17.4], theta=0, size=[3.0, 5.0, 2.2]),
              light=[1.0, 0.62, 0.3, 140], quixel=Q["I_wall_conc"], note="철문 = 남쪽 벽 가운데(SB_kura 굴 옆벽에 문), c1_09·c3_12·c6_08",
              walk=[[[111.5, 145.0, 17.4], [111.5, 147.5, 17.4], [111.5, 150.4, 17.4]]]))

# 학교 걷기 검사 길: 층·건물 사이는 world 의 SCH 길(tools/plan10/school_routes.py, 복도·계단실·구름다리)이 맡음. 여기는 방 안 동선만
WALK += [dict(id="SCH_walk_jigaku", bld="SCH_TOKU", w=1.0, pts=[[193.6, 56.5, 15.8], [193.6, 53.0, 15.8], [211.9, 53.0, 15.8], [211.9, 57.5, 15.8],
                                                               [205.0, 56.45, 15.8], [202.6, 56.45, 15.8]])]

SPEC = {"_": __doc__.strip().split("\n")[0] + " (자동 생성: interiors_spec.py — 이 파일을 고치지 말고 스크립트를 고칠 것)",
        "buildings": B, "underground": U, "walk": WALK, "quixel": Q,
        "cut_ribbons": [[231.0, 88.15, 234.75, 89.6]], "cut_terrain": [],
        "tunnel_doors": [[111.5, 145.9, 17.4, 0.6]]}
json.dump(SPEC, open(os.path.join(H, "interiors_v10.json"), "w"), ensure_ascii=False, indent=1)
print("buildings", len(B), "rooms", sum(len(b.get("rooms", [])) for b in B.values()) + len(U), "walls", sum(len(b.get("walls", [])) for b in B.values()))
