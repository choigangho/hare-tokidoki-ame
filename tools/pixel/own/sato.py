"""오노미치 상점가 사진(2026-12-29 21:29 사용자)을 본뜬 세모지붕의 그림. RoofSato.gd 가 입힌다. 이름은 모두 ar_ 로 시작한다.
현수막의 글귀와 골목 이름은 모두 지어냈다."""
import numpy as np
from PIL import Image
from brush import ART, Canvas, HUSH, STEP
from ramen import T

for n, how in (("ar_pave", (.12, .98, .95)), ("ar_glass", (.3, .75, .95)), ("ar_corr", (.35, .7, .9)), ("ar_slat", (.35, .7, .9)), ("ar_beam", (.35, .8, .9)), ("ar_web", (.35, .8, .9)), ("ar_wing", (.35, .8, .9)), ("ar_clear", (.3, .75, .95)), ("ar_band", (.35, .8, .9)), ("ar_bell", (.3, .82, .95)), ("ar_outer", (.4, .75, .9))): HUSH[n] = how


def draw():
    c = Canvas(177, 60, "s6", 7801); d = c.d      # 세월 먹은 투명 골판. 위에서 아래로 가는 골, 가운데 겹친 이음에 낀 때
    for i in range(6):
        x = i * 29.5; k, g = d.choice([("s6", 158), ("s6", 172), ("b5", 146), ("s6", 150), ("s5", 118)]); c.rect(x, 0, 29.5, 60, k, g)
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, T, 60, "s5", g - 26)
        e = 28 + d.uniform(-2, 2); c.rect(x, e, 29.5, .6, "s4", 60); [c.rect(x + d.uniform(0, 28), e - abs(d.gauss(0, 1.6)), d.uniform(.6, 3), d.uniform(.4, 1.1), d.choice(["w5", "w4", "s3", "t3"]), 24) for _ in range(14)]
        for _ in range(9): c.rect(x + d.uniform(0, 28), 59 - abs(d.gauss(0, 3)), d.uniform(.6, 3), d.uniform(.4, 1.2), d.choice(["w4", "s3", "o1"]), 16)
        for _ in range(3): c.shift(x + d.uniform(1, 26), d.uniform(0, 20), d.uniform(.8, 2.4), d.uniform(12, 36), -1)
    c.save("ar_glass", .6)
    c = Canvas(96, 24, "v4", 7802); d = c.d      # 지붕 높이가 바뀌는 자리를 막은 잿빛 골판. 골은 옆으로 눕고 아래 자락이 들떠 있다
    for y in np.arange(0, 24, 1.5): c.rect(0, y, 96, .6, "s5", 60); c.rect(0, y + .9, 96, T, "v3")
    for y in (8, 16): c.rect(0, y, 96, .6, "v2"); [c.rect(d.uniform(0, 92), y + d.uniform(-1, 1), d.uniform(1, 6), .6, d.choice(["w4", "s2"])) for _ in range(9)]
    c.save("ar_corr", .6)
    c = Canvas(118, 90, "s4", 7803); d = c.d      # 옆의 휜 천장: 길 쪽으로 달리는 가는 널, 이음마다 물때
    for y in np.arange(0, 90, 2.6): c.rect(0, y, 118, .5, "s2"); c.rect(0, y + .5, 118, .5, "s5")
    for x in (0, 59): c.rect(x, 0, .6, 90, "s2"); [c.shift(x + d.uniform(-3, 6), d.uniform(0, 20), d.uniform(.8, 4), d.uniform(12, 60), -1) for _ in range(5)]
    for _ in range(26): c.rect(d.uniform(0, 114), d.uniform(50, 88), d.uniform(1, 6), .6, d.choice(["w4", "w5", "s3"]))
    c.fade(0, 66, 118, 24, -1, 0., .8); [c.light(0, y, 118, 1, int(34 - 22 * y / 90)) for y in range(90)]; c.save("ar_slat", .5)
    c = Canvas(118, 13, "w6", 7804); d = c.d      # 세워 댄 철판 보의 옆면. 크림색 칠, 위 모서리의 녹
    c.rect(0, 0, 118, .7, "w4"); c.rect(0, .7, 118, .6, "s6"); c.rect(0, 9, 118, 4, "w5"); c.rect(0, 8.6, 118, T, "s6"); c.specks(0, 1, 118, 11, 60, -1, 2)
    for _ in range(14): x = d.uniform(0, 112); w = d.uniform(1, 7); c.rect(x, .4, w, .6, d.choice(["o1", "o2", "r2"])); c.rect(x + w * .4, 1, .6, d.uniform(1, 4), "o2")
    c.g[:] = 12; c.save("ar_beam", .5)
    c = Canvas(118, 9, "w6", 7813); d = c.d      # H형강의 웹: 위 날개 밑의 그늘, 아래 날개에 앉은 먼지와 녹물
    c.rect(0, 0, 118, 1.3, "w4"); c.rect(0, 1.3, 118, .7, "w5"); c.rect(0, 7.6, 118, 1.4, "w5"); c.specks(0, 2, 118, 6, 44, -1, 2)
    for _ in range(9): x = d.uniform(0, 112); w = d.uniform(1, 6); c.rect(x, 8.2, w, .6, d.choice(["o1", "o2", "r2"])); c.rect(x + w * .4, 5.6, .6, d.uniform(1, 2.6), "w4")
    c.g[:] = 12; c.save("ar_web", .5)
    c = Canvas(118, 4, "w5", 7814); c.rect(0, 0, 118, .5, "w6"); c.rect(0, 1.8, 118, .5, "w4"); c.rect(0, 3.5, 118, .5, "w6"); c.g[:] = 6; c.save("ar_wing", .5)      # 날개의 밑면은 늘 그늘
    c = Canvas(118, 116, "s6", 7815); d = c.d      # 낮은 집 위의 새 투명판. 밝고 골이 옅다
    for i in range(4):
        x = i * 29.5; k, g = d.choice([("s6", 128), ("b5", 120), ("s6", 112), ("s5", 104)]); c.rect(x, 0, 29.5, 116, k, g)
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, T, 116, "s5", g - 22)
        c.rect(x, 0, .7, 116, "s4", 60); c.rect(x, 57, 29.5, .6, "s4", 60)
        for _ in range(5): c.shift(x + d.uniform(1, 26), d.uniform(0, 40), d.uniform(.8, 2.4), d.uniform(20, 60), -1)
        for _ in range(26): c.rect(x + d.uniform(0, 28), 115 - abs(d.gauss(0, 9)), d.uniform(.6, 3), d.uniform(.4, 1.2), d.choice(["w4", "s3", "t3"]), 24)
    c.save("ar_clear", .6)
    c = Canvas(64, 13, "w6", 7805); d = c.d      # 유리 자리를 두른 골진 띠
    for x in np.arange(0, 64, 1.6): c.rect(x, 0, .5, 13, "w5"); c.rect(x + .5, 0, T, 13, "s6")
    c.rect(0, 0, 64, .8, "s6"); c.rect(0, 12, 64, 1, "s4"); c.drips(0, 1, 64, 18, 8); c.g[:] = 10; c.save("ar_band", .5)
    c = Canvas(12, 26, "s6", 7806); [c.rect(x, 0, .6, 26, "s5") for x in np.arange(0, 12, 2)]; c.rect(0, 0, 12, 1, "s4"); c.rect(0, 24.6, 12, 1.4, "s5"); c.specks(0, 0, 12, 26, 9); c.g[:] = 26; c.save("ar_bell", .4)      # 종 모양 등갓
    c = Canvas(16, 16, "o5", 7807); c.g[:] = 220; c.save("ar_bulb", .1)
    c = Canvas(16, 12, "w4", 7808); c.edge(0, 0, 16, 12, "w5", "w2", .6); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / c.s; r = np.hypot(xx - 7.9, yy - 5.9)      # 천장에서 내려온 확성기 상자
    c.a[r < 4.3] = STEP["w2"]; c.a[(r < 3.9)] = STEP["k2"]; c.a[(r < 3.9) & ((xx % 1.) < .34) & ((yy % 1.) < .34)] = STEP["w3"]; [c.rect(x, y, .6, .6, "s5") for x in (1.2, 14.2) for y in (1.2, 10.2)]; c.drips(1, 10, 14, 4, 2); c.save("ar_speaker", .5)
    c = Canvas(8, 12, "w3", 7809); c.edge(0, 0, 8, 12, "w4", "w1", .6); c.save("ar_side")
    c = Canvas(18, 10, None, 7810); d = c.d; [c.line(9 + d.gauss(0, 3.6), 3 + abs(d.gauss(0, 2)), 9 + d.gauss(0, 4), 3 + abs(d.gauss(0, 2.4)), d.choice(["w2", "w3", "w1", "w4"]), None, .5) for _ in range(70)]; c.save("ar_nest")      # 보 위의 새 둥지
    c = Canvas(118, 60, "s4", 7811); d = c.d      # 위에서 본 골판
    for i in range(4):
        x = i * 29.5; c.rect(x, 0, 29.5, 60, d.choice(["s4", "s4", "b4", "s5"]))
        for n in np.arange(0, 29.4, 1.5): c.rect(x + n, 0, .5, 60, "s3")
        [c.shift(x + d.uniform(0, 26), d.uniform(0, 26), d.uniform(1, 4), d.uniform(16, 50), -1) for _ in range(4)]
    c.rect(0, 29, 118, .8, "s2"); c.save("ar_outer", .5)
    pave()
    banners()
    far()


def far():
    """촬영용으로 늘린 거리(Longer.gd)의 끝에 세우는 한 장. 지붕이 끝난 뒤 트인 저녁 거리: 밝은 노을 하늘, 양옆의 집, 전봇대와 전선, 불 켜진 창"""
    w, h = 384, 288; c = Canvas(w, h, "o5", 7830, 3); d = c.d
    for y in range(h): c.rect(0, y, w, 1, ["s6", "o5", "o5", "s6"][min(3, y * 4 // h)], int(96 + 50 * y / h))
    for _ in range(26): x, y = d.uniform(-40, w), d.uniform(10, 150); c.rect(x, y, d.uniform(30, 110), d.uniform(1.5, 5), d.choice(["s5", "w6", "b5"]), 70)      # 구름
    c.rect(0, 236, w, 52, "s4", 26); [c.rect(0, y, w, .7, "s3", 20) for y in np.arange(240, 288, 7)]
    for side in (0, 1):
        x, top = 0., 60.
        while x < 150:
            g = d.uniform(26, 40); t = top + d.uniform(-12, 14); q = x if side == 0 else w - x - g; k = d.choice(["w4", "w3", "s3", "w4"])
            c.rect(q, t, g, 244 - t, k, 30); c.rect(q - 2, t - 3, g + 4, 3.4, "w2", 20)
            for wy in np.arange(t + 12, 206, 26):
                for wx in (q + g * .16, q + g * .58): c.rect(wx, wy, g * .26, 13, d.choice(["o5", "w2", "o5", "s2"]), d.choice([150, 30, 170]))
            c.rect(q + 2, 212, g - 4, 26, "o5", 165); c.rect(q, 208, g, 4, d.choice(["r2", "t3", "w5"]), 40)
            x += g; top += 27
    for x in (132, 250): c.rect(x, 74, 2.4, 166, "w2", 10); c.rect(x - 11, 84, 24, 1.8, "w2", 10); c.rect(x - 8, 92, 18, 1.4, "w2", 10)
    for y in (84, 90, 97): c.line(0, y - 26, 132, y, "w2", None, .7); c.line(132, y, 250, y + 1, "w2", None, .7); c.line(250, y, w, y - 24, "w2", None, .7)
    c.save("ar_far", .5)


def pave():
    """물기 없는 고른 색 돌바닥. 두 자 길이 돌을 한 줄씩 반 칸 엇갈려 깔아, 길 쪽 줄눈이 끊어져 보인다. 양 가에 빗물받이 홈"""
    w, h = 384, 236; c = Canvas(w, h, "s4", 7812, 3); d = c.d; n = 0
    for y in np.arange(0, h, 11.8):
        for x in range(-(n % 2) * 12, w, 24):
            if d.random() < .22: c.shift(x, y, 24, 11.8, 0); c.specks(max(x, 0), y, 22, 11, 26, d.choice([-1, 1]), 1)
            c.rect(x, y, T, 11.8, "s3"); c.rect(x + 2, y, 16 + d.uniform(-3, 4), T, "s2")
        n += 1
    c.specks(0, 0, w, h, 2600, -1, 1); c.specks(0, 0, w, h, 1500, 1, 1)
    for _ in range(9): x, y = d.uniform(0, w - 30), d.uniform(20, h - 30); c.rect(x, y, d.uniform(8, 26), .6, "s3")      # 파고 다시 메운 자국
    for y in (7, h - 12): c.rect(0, y, w, 5, "s3"); c.rect(0, y, w, .6, "s2"); c.rect(0, y + 4.4, w, .6, "s2"); [c.rect(x, y + 1.2, 1, 2.6, "k2") for x in np.arange(0, w, 2.4)]
    q = np.mgrid[0:c.a.shape[0], 0:c.a.shape[1]] / c.s; r = np.hypot(q[1] - 250, q[0] - 150); c.a[r < 10] = STEP["s3"]; c.a[(r < 9) & (((q[1] // 2) + (q[0] // 2)) % 2 == 0)] = STEP["s2"]; c.a[(r < 10) & (r > 9.2)] = STEP["s1"]
    c.fade(0, 0, w, 7, -1, .8, .1); c.fade(0, h - 7, w, 7, -1, .1, .8); c.save("ar_pave", .5)
    # 비치는 정도: 밟아서 닳은 가운데가 가장 반들거리고 줄눈과 홈, 벽 쪽은 비치지 않는다
    H, W = c.a.shape; m = 90 + 110 * np.exp(-((np.arange(H) / c.s - h / 2) / 74.) ** 4)[:, None] * np.ones((1, W)); m[np.isin(c.a, [STEP["s3"], STEP["s2"], STEP["s1"], STEP["k2"]])] *= .35
    Image.fromarray(m.astype(np.uint8)).save(ART / "ar_pave_wet.png")


# 큰 글 석 줄, 작은 글 두 줄, 서쪽 면의 두 칸, 동쪽 면의 두 칸
WORDS = {"in": (("雨の日も", "この道は", "傘いらず。"), ("軒をつなげて六十年。朝の市から夜の一杯まで、", "屋根の下でお待ちしています。"), ("↖ 山手小径", "浜の裏道 ↗"), ("↖ 浜の裏道", "山手小径 ↗")),
         "mid": (("この通りは", "この町の", "居間です。"), ("買いものがなくても、どうぞ寄っていってください。", "長椅子とお茶があります。"), ("汐見本通り振興会", "屋根を守る会"), ("汐見本通り振興会", "屋根を守る会")),
         "alley": (("角を曲がると", "もう一軒", "あります。"), ("細い道の奥にも灯りがついています。", "足もとに気をつけて、ごゆっくり。"), ("↖ 金魚小路", "石畳小路 ↗"), ("↖ 石畳小路", "金魚小路 ↗")),
         "far": (("おかえり", "なさい。", "いい匂い。"), ("晩ごはんの支度は、いつもの店で。", "今日も一日おつかれさまでした。"), ("↖ 写真小路", "東口"), ("↖ ひろば", "西口"))}


def banners():
    w, h = 92, 54
    for i, (k, (big, small, west, east)) in enumerate(WORDS.items()):
        for side, pills in (("w", west), ("e", east)):
            c = Canvas(w, h, "t3", 7820 + i); H, W = c.a.shape; yy, xx = np.mgrid[0:H, 0:W] / c.s
            for n, t in enumerate(big): c.text(t, w / 2, 8.2 + n * 9.6, 8.6, "s6", 60, "min", bold=1, gap=.6)
            for n, t in enumerate(small): c.text(t, w / 2, 36.2 + n * 3.6, 2.7, "s6", 40, "go")
            c.rect(4, 47.4, w - 8, T, "s5")
            for t, x in zip(pills, (w * .29, w * .71)): c.rect(x - 16.5, 44.6, 33, 5.8, "s6", 30); c.rect(x - 17.5, 45.6, 35, 3.8, "s6", 30); c.text(t, x, 47.4, 3.9 if len(t) < 8 else 3.4, "t1", None, "go")
            # 네 귀를 당겨 생긴 주름: 모서리에서 가운데로 뻗고 위 가장자리에서 늘어진다
            for cx, cy, s in ((0, 0, 1), (w, 0, -1), (0, h, 1), (w, h, -1)):
                a = np.arctan2(np.abs(yy - cy), np.abs(xx - cx)); r = np.hypot(xx - cx, yy - cy); f = np.sin(a * 17 + i) * np.exp(-r / 26.)
                c.move((slice(0, H), slice(0, W)), 1, (f > .34)); c.move((slice(0, H), slice(0, W)), -1, (f < -.34))
            sag = np.sin(xx * .34 + i) * np.exp(-yy / 9.); c.move((slice(0, H), slice(0, W)), -1, sag > .42)
            c.rect(0, 0, w, .8, "t4"); c.rect(0, h - .8, w, .8, "t2"); [c.rect(x, y, 1.2, 1.2, "s5") for x in (1, w / 3, w * 2 / 3, w - 2.2) for y in (.8, h - 2)]
            c.save(f"ar_flag_{k}_{side}", .5)
