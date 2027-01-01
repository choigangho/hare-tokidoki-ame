"""학교 앞 구멍가게와 교문까지 오르는 길(QuietSchool.gd)의 그림. 문구와 빵과 과자를 같이 파는 집이라, 밤색 널의 시장 과자 가게와 달리 하늘색 널과 노란 간판으로 간다."""
import math
import numpy as np
from brush import CLEAR, Canvas
from own.bag import pack
from own.family import poly, S
from own.plot import lit
from people import C, V, S_, keys


# --- 집의 겉 ----------------------------------------------------------------
def shell():
    c = Canvas(96, 48, "b4", 1101, scale=S); d = c.d      # 하늘색으로 칠한 비늘판. 아래쪽은 벗겨져 나무가 비친다
    for y in range(0, 48, 6):
        c.rect(0, y, 96, .5, "b5"); c.rect(0, y + 5.4, 96, .6, "b2"); [c.rect(d.uniform(0, 88), y + d.uniform(1, 4.5), d.uniform(3, 12), .35, "b3") for _ in range(4)]
        x = d.uniform(8, 60); c.rect(x, y + .5, .4, 5, "b3"); c.rect(x + 40, y + .5, .4, 5, "b3")
    for _ in range(16): x, y = d.uniform(0, 92), 6 * d.randint(0, 7) + 4.2; c.rect(x, y, d.uniform(1, 3.4), 1., "w4"); c.rect(x, y, d.uniform(.6, 1.4), .4, "w5")
    c.save("gk_lap", .2)
    c = Canvas(48, 16, "s5", 1102, scale=S); c.rect(0, 0, 48, .5, "s6"); [c.rect(d.uniform(0, 44), d.uniform(1, 15), d.uniform(2, 7), .35, "s4") for _ in range(14)]; c.save("gk_white", .2)      # 흰 칠을 한 창틀
    c = Canvas(96, 64, "s5", 1108, scale=S); [c.rect(d.uniform(0, 92), d.uniform(0, 63), d.uniform(1, 4), .4, "s6") for _ in range(50)]; [c.rect(d.uniform(0, 92), d.uniform(50, 63), d.uniform(1, 5), .4, "s4") for _ in range(20)]; c.save("gk_cream", .2)      # 가게 안의 벽
    c = Canvas(64, 32, None, 1103, scale=S)      # 노랑과 흰 줄의 천막. 끝은 물결로 늘어진다
    for i in range(8): k = "o4" if i % 2 else "s6"; c.rect(i * 8, 0, 8, 27, k); c.rect(i * 8, 0, .4, 27, "s4"); poly(c, [(i * 8, 27), (i * 8 + 8, 27), (i * 8 + 7.4, 30), (i * 8 + 4, 31.6), (i * 8 + .6, 30)], "o3" if i % 2 else "s5")
    c.rect(0, 26.6, 64, .5, "o2"); c.rect(0, 0, 64, 1.2, "s4"); c.save("gk_awn", .2)
    c = Canvas(208, 32, "o4", 1104, scale=S); c.edge(0, 0, 208, 32, "o5", "o2", 1); c.rect(3, 3, 202, .5, "b1"); c.rect(3, 28.5, 202, .5, "b1")      # 간판
    c.text("ひばり文具店", 112, 14.6, 17, "b0", None, "go", bold=1); c.rect(8, 8, 27, 16, "r3"); c.text("パン", 21.5, 16, 9.5, "s6", None, "go", bold=1); c.text("ノート・えんぴつ・おかし", 112, 25.4, 4, "b1")
    poly(c, [(184, 19), (191, 11), (195, 10), (199, 12), (195, 14), (193, 20), (186, 22)], "b1"); poly(c, [(188, 15), (180, 7), (194, 12)], "b2"); c.ring(195.8, 11.6, .5, "s6", "s6"); [c.rect(d.uniform(4, 200), d.uniform(4, 28), .4, d.uniform(1, 4), "o3") for _ in range(30)]; c.save("gk_sign", .1)
    c = Canvas(14, 44, "b1", 1105, scale=S); c.edge(0, 0, 14, 44, "s6", "s4", .8); c.text("文具とパン", 7, 22, 7, "o5", 80, "go", down=True); c.save("gk_side", .1)      # 벽에 내단 세로 간판
    c = Canvas(26, 60, "b3", 1106, scale=S)      # 알루미늄 미닫이 한 짝
    c.rect(0, 0, 26, 60, "s4"); c.rect(1.6, 2, 22.8, 34, "b2", 40); c.rect(1.6, 39, 22.8, 18.6, "b4"); c.line(4, 32, 16, 6, "b4", None, 1.2); c.line(8, 34, 21, 8, "b3", None, .8); c.text("文具", 13, 26, 5, "o5", 70); c.edge(0, 0, 26, 60, "s5", "s2", .6); c.save("gk_door", .1)


# --- 파는 것 ----------------------------------------------------------------
def bread():
    c = Canvas(64, 42, "w1", 1110, scale=S); d = c.d      # 빵 진열장의 앞. 안에서 불이 비친다
    for r in range(3):
        y = 2 + r * 13; c.rect(1, y, 62, 12, "o1", 90); c.rect(1, y + 10.4, 62, 1.6, "s5", 120)
        for i in range(8):
            x = 5 + i * 7.7 + d.uniform(-.3, .3); b = y + 10.2; k = (r * 3 + i // 2) % 5
            if k == 0: poly(c, [(x - 3, b), (x - 3.2, b - 2.4), (x - 1.6, b - 4.4), (x + 1.6, b - 4.4), (x + 3.2, b - 2.4), (x + 3, b)], "o2"); c.rect(x - 1.4, b - 4, 2.6, .5, "o4"); [c.rect(x - .8 + q * .7, b - 3.4, .4, .4, "w1") for q in range(3)]      # 팥빵
            elif k == 1: poly(c, [(x - 3, b), (x - 3.2, b - 2.6), (x - 1.4, b - 4.8), (x + 1.4, b - 4.8), (x + 3.2, b - 2.6), (x + 3, b)], "o4"); [(c.line(x - 2.4 + q * 1.6, b - .4, x - 1.6 + q * 1.6, b - 4.4, "g5", None, .35), c.line(x - 1 + q * 1.4, b - .4, x - 2 + q * 1.4, b - 4.2, "o3", None, .35)) for q in range(3)]      # 멜론빵
            elif k == 2: c.rect(x - 3.2, b - 3, 6.4, 3, "o2"); c.rect(x - 3, b - 3.4, 6, .8, "o3"); c.rect(x - 2.7, b - 2.9, 5.4, .9, "r3"); c.rect(x - 2.4, b - 2.6, 4.8, .3, "o4")      # 소시지빵
            elif k == 3: c.rect(x - 2.6, b - 5, 5.2, 5, "s6"); c.rect(x - 2.2, b - 4.4, 1.7, 4, "r2"); c.rect(x - .4, b - 4.4, 2.6, 4, "o5"); c.edge(x - 2.6, b - 5, 5.2, 5, "s6", "o2", .3)      # 잼 바른 식빵
            else: [c.ring(x - 1.8 + q * 1.8, b - 1.8, 1.5, "o3", "o2", None, .5) for q in range(3)]; c.rect(x - 2.6, b - 3, 5, .4, "o5")      # 꽈배기
        for i in range(4): c.rect(3 + i * 15.4, y + 10.3, 5, 1.8, "s6", 100); c.rect(3.6 + i * 15.4, y + 11, 3.4, .4, "r3")
    c.edge(0, 0, 64, 42, "s5", "s3", 1); c.line(8, 38, 26, 4, "o3", None, .4); c.line(11, 38, 29, 4, "o2", None, .3); c.save("gk_bread", .1)


def shelves():
    cols = ("r3", "b3", "g4", "o4", "p2", "v3", "s6", "b2")
    c = Canvas(88, 62, "w3", 1111, scale=S); d = c.d      # 벽 가득한 문구 선반
    for r in range(5):
        y = r * 12; c.rect(1, y + 1, 86, 10.4, "w1", 40); x = 2
        while x < 84:
            k = d.choice(cols); hi = k[0] + str(min(int(k[1]) + 1, 5 if k[0] != "p" else 2)); m = (r + int(x / 16)) % 5
            if m == 0:      # 등을 보이고 꽂힌 공책
                for q in range(7): kk = d.choice(cols); h = d.uniform(7.4, 9); c.rect(x + q * .9, y + 11 - h, .8, h, kk, 70); c.rect(x + q * .9, y + 11 - h, .25, h, "s6")
                x += 7
            elif m == 1: c.rect(x, y + 3, 6, 8, k, 80); c.edge(x, y + 3, 6, 8, hi, "k2", .3); c.rect(x + 1, y + 4.4, 4, 2.4, "s6", 80); c.rect(x + 1.6, y + 5.3, 2.8, .4, "k3"); x += 6.6      # 얼굴을 보인 공책
            elif m == 2: c.rect(x, y + 6, 5, 5, hi, 70); c.rect(x, y + 6, 5, .5, "s6"); [c.rect(x + .4 + q * .9, y + 1.8 + d.uniform(0, 1.4), .5, 5, d.choice(cols), 70) for q in range(5)]; x += 5.8      # 연필통
            elif m == 3: [(c.rect(x, y + 9.2 - q * 2, 7, 1.8, d.choice(cols), 70), c.rect(x + 1, y + 9.8 - q * 2, 3, .5, "s6")) for q in range(4)]; x += 7.8      # 쌓은 크레파스와 필통
            else: [(c.ring(x + 1.6 + q * 2.8, y + 8.8, 1.3, d.choice(cols), d.choice(cols), 70), ) for q in range(2)]; c.rect(x, y + 10, 6, 1, "s5"); x += 6.4      # 테이프
        c.rect(0, y + 11.3, 88, .9, "w5"); [c.rect(x, y + 11.3, 3, .9, "s6") for x in range(4, 84, 12)]
    c.edge(0, 0, 88, 62, "w5", "w2", .8); c.save("gk_shelf", .1)
    c = Canvas(48, 62, "s5", 1112, scale=S)      # 천장에서 늘어뜨린 것: 실내화, 체육 모자, 줄넘기, 잠자리채
    c.rect(0, 0, 48, 62, "b4"); [c.rect(0, y, 48, .4, "b3") for y in range(0, 62, 4)]
    for i in range(4):
        x = 3 + i * 11; c.rect(x, 3, 8, 11, "s6", 60); c.edge(x, 3, 8, 11, "s6", "b3", .3); [(c.rect(x + 1 + q * 3.2, 6, 2.6, 6.4, "s5"), c.rect(x + 1 + q * 3.2, 10, 2.6, 2.4, "r3" if i < 2 else "b2")) for q in (0, 1)]
        c.ring(x + 4, 22, 3.6, "r3" if i % 2 else "s6", "r3" if i % 2 else "s6", 60); c.rect(x - .4, 22.6, 8.8, 3.4, "b4"); c.rect(x, 22.4, 8.4, .8, "r2" if i % 2 else "s4")
        k = ("o4", "p2", "g4", "b2")[i]; c.ring(x + 4, 36, 3.4, k, None, 60, .8); c.ring(x + 4, 36, 2, k, None, 60, .8); c.rect(x + 1, 39, 1, 5, "o3"); c.rect(x + 6, 39, 1, 5, "o3")
        c.rect(x, 48, 8, 11, k, 60); c.edge(x, 48, 8, 11, "s6", "k3", .3); c.rect(x + 1, 50, 6, 3, "s6"); c.rect(x + 2, 51, 4, .5, "k3")
    c.save("gk_hang", .1)
    c = Canvas(56, 10, "w2", 1113, scale=S)      # 공책과 지우개를 늘어놓은 낮은 진열대의 위
    for r in range(2):
        for i in range(9): k = cols[(i * 3 + r * 5) % 8]; x = 1.4 + i * 6.1; c.rect(x, .8 + r * 4.6, 5.4, 3.9, k, 70); c.rect(x + .5, 1.4 + r * 4.6, 2.8, 1.2, "s6", 70); c.rect(x + 3.8, 1.4 + r * 4.6, .8, 2.6, "s6" if i % 2 else "o5")
    c.edge(0, 0, 56, 10, "w5", "w4", .5); c.save("gk_top", .1)


def sweets():
    for n, ks in enumerate((("r3", "r4", "p2"), ("o4", "o5", "s6"), ("g4", "g5", "b4"), ("s6", "p2", "b4"), ("o2", "w3", "o3"), ("r3", "s6", "o4"))):      # 단지 속의 사탕. 유리에 빛이 한 줄 선다
        c = Canvas(24, 9, "w2", 1120 + n, scale=S); d = c.d
        for j in range(7):
            for i in range(15): k = ks[d.randint(0, 2)]; x, y = i * 1.7 + (j % 2) * .85, .9 + j * 1.35; c.ring(x, y, .8, k, k, 40); c.rect(x - .4, y - .5, .4, .3, "s6")
        for x in (3, 15): c.rect(x, 0, .8, 9, "s6"); c.rect(x + 1.4, 0, .3, 9, "s6")
        c.save("gk_jar%d" % n, .1)
    c = Canvas(20, 26, "s6", 1128, scale=S); c.edge(0, 0, 20, 26, "s6", "r3", .8); c.rect(1, 1, 18, 5, "r3"); c.text("くじびき", 10, 3.6, 4, "o5"); d = c.d      # 뽑기판: 딱지와 매단 상품
    for r in range(4):
        for i in range(5): x, y = 2.4 + i * 3.2, 7.4 + r * 3; gone = (r * 5 + i) % 7 == 2; c.rect(x, y, 2.6, 2.4, "w4" if gone else ("p2", "b4", "o4", "g4")[(i + r) % 4], None if gone else 60); (c.text(str(r * 5 + i + 1), x + 1.3, y + 1.2, 1.5, "k1") if not gone else None)
    for i, k in enumerate(("r3", "b2", "o3", "g3")): c.ring(3.4 + i * 4.4, 22.4, 1.7, k, k, 60); c.rect(2.8 + i * 4.4, 21.6, .7, .5, "s6")
    c.save("gk_lots", .1)
    for n, (k, h) in enumerate((("r3", "r4"), ("b2", "b3"))):      # 돌려 뽑는 기계 앞. 위는 알이 가득한 통
        c = Canvas(12, 18, k, 1130 + n, scale=S); d = c.d; c.edge(0, 0, 12, 18, h, "k2", .4); c.rect(1, 1, 10, 8.4, "b4", 50)
        for j in range(5):
            for i in range(6): kk = d.choice(("r3", "o4", "g4", "b2", "p2", "s6")); x, y = 1.9 + i * 1.65, 2.6 + j * 1.55; c.ring(x, y, .8, kk, kk, 60); c.rect(x - .7, y - .1, 1.4, .8, "s6", 60)
        c.rect(1.6, 1, .5, 8.4, "s6"); c.rect(1.4, 10.4, 5.4, 3.4, "s6"); c.text("50円", 4.1, 12.1, 2.2, "r2"); c.ring(9, 12.2, 1.7, "s4", "s5"); c.rect(7.8, 11.9, 2.4, .6, "s3"); c.rect(3.4, 14.8, 5, 2.4, "k1"); c.save("gk_gacha%d" % n, .1)
    c = Canvas(44, 26, "s6", 1134, scale=S); c.edge(0, 0, 44, 26, "s6", "b3", .6); c.rect(0, 17, 44, 4, "b3"); c.rect(0, 21.4, 44, 1, "r3")      # 얼음과자 통
    c.text("氷菓", 13, 9, 10, "b2", None, "go", bold=1); c.text("つめたい", 31, 5.6, 3.6, "r3"); [c.line(31 + 4 * math.cos(q * math.pi / 3), 12 + 4 * math.sin(q * math.pi / 3), 31 - 4 * math.cos(q * math.pi / 3), 12 - 4 * math.sin(q * math.pi / 3), "b3", None, .5) for q in range(3)]; c.rect(3, 23.4, 9, 1.6, "k3"); c.save("gk_ice", .1)
    c = Canvas(44, 20, "b5", 1135, scale=S); d = c.d      # 통의 미닫이 유리 너머로 보이는 얼음과자
    for r in range(3):
        for i in range(9): k = d.choice(("b3", "p2", "o4", "g4", "s6", "r3")); x, y = 2 + i * 4.5, 2.4 + r * 5.4; c.rect(x, y, 3.8, 4.6, k, 80); c.rect(x + .6, y + 1, 2.4, 1.4, "s6", 80); c.rect(x + .6, y + 3.2, 1.8, .4, "s6")
    c.edge(0, 0, 44, 20, "s5", "s3", 1); c.rect(21.4, 0, 1.2, 20, "s4"); c.line(6, 18, 15, 2, "s6", None, .4); c.line(28, 18, 37, 2, "s6", None, .4); c.save("gk_icetop", .1)


def papers():
    c = Canvas(20, 28, "s6", 1140, scale=S); c.edge(0, 0, 20, 28, "s6", "s4", .5); c.rect(2, 2, 16, 11, "b4", 40); c.ring(10, 8, 3.4, "o4", "o5"); c.text("プール", 10, 16.6, 4.6, "b2"); c.text("びらき", 10, 21.2, 4.6, "b2"); c.text("七月一日", 10, 25.6, 2.4, "r3"); c.save("gk_paper0", .1)
    c = Canvas(20, 28, "o5", 1141, scale=S); c.edge(0, 0, 20, 28, "s6", "o3", .5); c.text("やきそばパン", 14.6, 14, 3.4, "r2", None, "go", down=True); c.text("土曜は昼まで", 6, 14, 3.4, "k2", None, "go", down=True); c.save("gk_paper1", .1)
    c = Canvas(20, 28, "r3", 1142, scale=S); c.edge(0, 0, 20, 28, "r4", "r1", .5); c.rect(2, 8, 16, 12, "s6"); c.text("うわばき", 10, 4.8, 3.8, "s6"); c.text("名前", 10, 12, 4, "k1"); c.text("かきます", 10, 16.6, 3.4, "k1"); c.save("gk_paper2", .1)
    c = Canvas(60, 34, "g3", 1143, scale=S); d = c.d; c.edge(0, 0, 60, 34, "w5", "w3", 1.6)      # 교문 옆 게시판
    for i, (x, y, w, h, k) in enumerate(((4, 4, 13, 18, "s6"), (19, 5, 17, 12, "o5"), (39, 4, 16, 22, "s6"), (20, 20, 15, 10, "p2"), (5, 24, 11, 7, "b5"))):
        c.rect(x, y, w, h, k); c.rect(x + w / 2 - .4, y + .3, .8, .8, "r3"); [c.rect(x + 1.4, y + 4 + q * 1.8, w - 3 - d.uniform(0, 3), .5, "s3") for q in range(int((h - 5) / 1.8))]
    c.text("学校だより", 10.5, 6.6, 2.4, "k1"); c.text("水泳教室", 47, 7, 3, "b1"); c.save("gk_notice", .1)
    c = Canvas(12, 48, "s6", 1144, scale=S); c.edge(0, 0, 12, 48, "s6", "s3", .7); c.text("汐の坂小学校", 6, 24, 6.4, "k0", None, "min", down=True); c.save("gk_plate", .1)      # 문패. 지어낸 이름
    c = Canvas(20, 20, None, 1145, scale=S); poly(c, [(10, .4), (19.6, 10), (10, 19.6), (.4, 10)], "k1"); poly(c, [(10, 1.4), (18.6, 10), (10, 18.6), (1.4, 10)], "o4"); [(c.ring(x, 7, 1.2, "k1", "k1"), poly(c, [(x - 1.4, 8.6), (x + 1.4, 8.6), (x + 1.8, 12), (x + 1, 15), (x - 1, 15), (x - 1.8, 12)], "k1")) for x in (7.8, 12.4)]; c.save("gk_warn", .1)
    c = Canvas(64, 26, None, 1146, scale=S); c.text("通学路", 32, 13, 21, "s6", None, "go", bold=1); d = c.d      # 길바닥의 흰 글씨. 군데군데 닳았다
    for _ in range(260): c.rect(d.uniform(0, 64), d.uniform(0, 26), d.uniform(.4, 1.8), d.uniform(.3, .8), None)
    c.save("gk_road", .1)
    c = Canvas(64, 4, "s5", 1147, scale=S); d = c.d; [c.rect(d.uniform(0, 64), d.uniform(0, 4), d.uniform(.4, 2.2), .5, None) for _ in range(46)]; c.save("gk_line", .1)
    c = Canvas(48, 48, None, 1148, scale=S); c.ring(24, 24, 23, "s4", "s6", 60, 2.); [c.line(24 + 17 * math.cos(q * math.pi / 6), 24 + 17 * math.sin(q * math.pi / 6), 24 + 21 * math.cos(q * math.pi / 6), 24 + 21 * math.sin(q * math.pi / 6), "k1", None, 1.6 if q % 3 == 0 else .7) for q in range(12)]; c.line(24, 24, 16, 34, "k1", None, 2.2); c.line(24, 24, 40, 20, "k1", None, 1.4); c.ring(24, 24, 1.4, "k1", "k1"); c.save("gk_clock", .1)
    c = Canvas(96, 48, "s5", 1149, scale=S); d = c.d      # 학교 담: 연한 회를 바르고 갓돌을 얹었다. 밑은 물때
    [c.rect(d.uniform(0, 90), d.uniform(3, 44), d.uniform(2, 9), .4, d.choice(["s4", "s6"])) for _ in range(60)]; [c.rect(d.uniform(0, 95), 0, .5, d.uniform(5, 22), "s4") for _ in range(16)]; [c.rect(x, d.uniform(38, 44), 3, 10, "s4") for x in range(0, 96, 3)]; c.rect(0, 46, 96, 2, "g3"); c.save("gk_wall", .3)


def turf():
    c = Canvas(96, 96, "g3", 1200, scale=S); d = c.d      # 비탈의 풀밭. 짧은 풀이 촘촘하고 군데군데 토끼풀과 마른 잎
    for _ in range(700): x, y, l = d.uniform(-2, 96), d.uniform(-2, 96), d.uniform(2, 4.5); c.line(x, y + l, x + d.uniform(-1.2, 1.2), y, d.choice(["g2", "g4", "g4", "g4"]), None, .7)
    for _ in range(40): x, y = d.uniform(0, 95), d.uniform(0, 95); [c.ring(x + q, y + r, .6, "g4", "g4") for q, r in ((0, 0), (1.1, .2), (.5, -.9))]
    for _ in range(7): x, y = d.uniform(0, 95), d.uniform(0, 95); c.ring(x, y, .7, "s6", "s6")
    c.g[:] = 60; c.save("gk_turf", .3)


def child():
    """아이들이 그린 것: 담에 붙인 타일 여덟 장과 길바닥의 분필"""
    for n in range(8):
        bg = ("s6", "b4", "o5", "b5", "s6", "g5", "p2", "b3")[n]; c = Canvas(12, 12, bg, 1180 + n, scale=S); d = c.d
        if n == 0: c.ring(6, 6, 2.6, "r4", "o4"); [c.line(6 + 3.4 * math.cos(a), 6 + 3.4 * math.sin(a), 6 + 4.9 * math.cos(a), 6 + 4.9 * math.sin(a), "r4", None, .6) for a in np.linspace(0, 5.5, 8)]; c.rect(5, 5.4, .6, .6, "k1"); c.rect(6.6, 5.4, .6, .6, "k1"); c.rect(5.2, 7, 1.8, .4, "k1")
        elif n == 1: poly(c, [(2, 6), (5, 3.6), (8, 6), (10.4, 4), (10.4, 8), (8, 6.2), (5, 8.6)], "r3"); c.ring(4, 5.6, .5, "s6", "k1"); [c.rect(2 + i * 3, 10, 1.6, .5, "s6") for i in range(3)]
        elif n == 2: c.ring(6, 7, 3, "k3", "w4"); poly(c, [(3.4, 5), (3.4, 2), (5.4, 4.2)], "w4"); poly(c, [(8.6, 5), (8.6, 2), (6.6, 4.2)], "w4"); c.rect(4.6, 6, .7, .7, "k0"); c.rect(6.8, 6, .7, .7, "k0"); c.line(1.6, 7.6, 4, 7.8, "k1", None, .3); c.line(10.4, 7.6, 8, 7.8, "k1", None, .3)
        elif n == 3: poly(c, [(1.6, 7), (10.4, 7), (8.8, 9.6), (3.2, 9.6)], "r3"); c.rect(5.8, 2, .5, 5, "w2"); poly(c, [(6.6, 2.2), (9.6, 6.2), (6.6, 6.2)], "s6"); c.rect(1, 10, 10, .6, "b2")
        elif n == 4: [c.ring(6 + 2 * math.cos(a), 4.6 + 2 * math.sin(a), 1.3, "p2", "p2") for a in np.linspace(0, 5.1, 5)]; c.ring(6, 4.6, 1.1, "o4", "o4"); c.rect(5.8, 7, .6, 4.4, "g3"); poly(c, [(6.2, 10), (8.8, 8), (8.4, 10)], "g4")
        elif n == 5: poly(c, [(2.4, 6), (6, 2.4), (9.6, 6)], "r3"); c.rect(3.2, 6, 5.6, 4.6, "s6"); c.rect(5.2, 7.6, 1.6, 3, "w3"); c.rect(7.2, 7, 1, 1, "b3"); c.rect(0, 10.6, 12, 1.4, "g3")
        elif n == 6: c.ring(6, 6.4, 2.9, "o4", "o4"); poly(c, [(5, 3.6), (8.4, 1.4), (7.4, 4)], "g3"); c.rect(4.6, 5.2, .9, .9, "s6")
        else: c.rect(1.6, 4, 8.8, 4.4, "o4"); [c.rect(2.4 + i * 2.7, 5, 1.8, 1.6, "s6") for i in range(3)]; [c.ring(3.6 + i * 4.6, 9, .9, "k1", "k2") for i in range(2)]; c.rect(0, 10, 12, .5, "k3")
        c.edge(0, 0, 12, 12, "s6", "s3", .5); c.save("gk_tile%d" % n, .1)
    chalk = lambda c, n: [c.rect(c.d.uniform(0, c.w), c.d.uniform(0, c.h), c.d.uniform(.3, .9), .4, None) for _ in range(n)]
    c = Canvas(32, 88, None, 1190, scale=S)      # 사방치기. 아래에서 뛰어 오른다
    sq = lambda x, y, t: (c.rect(x, y, 13, .8, "s6"), c.rect(x, y + 12.4, 13, .8, "s6"), c.rect(x, y, .8, 13, "s6"), c.rect(x + 12.4, y, .8, 13, "s6"), c.text(t, x + 6.5, y + 6.8, 8, "s6"))
    for y, t in ((74, "1"), (61, "2"), (35, "5"), (9, "8")): sq(9.4, y, t)
    for y, a, b in ((48, "3", "4"), (22, "6", "7")): sq(3, y, a); sq(15.6, y, b)
    c.ring(16, 9, 8, "s6", None, None, .8); chalk(c, 420); c.save("gk_hop", .1)
    c = Canvas(56, 40, None, 1191, scale=S)      # 고양이와 해와 꽃
    c.ring(14, 24, 8, "s6", None, None, .8); c.line(8, 18, 8, 11, "s6", None, .8); c.line(8, 11, 12, 16, "s6", None, .8); c.line(20, 18, 20, 11, "s6", None, .8); c.line(20, 11, 16, 16, "s6", None, .8); c.ring(11, 23, .9, "s6", "s6"); c.ring(17, 23, .9, "s6", "s6"); c.line(12, 27, 16, 27, "s6", None, .7)
    [c.line(x, 26, x + s * 6, 25 + q * 2, "s6", None, .5) for x, s in ((10, -1), (18, 1)) for q in (0, 1)]
    c.ring(42, 10, 5, "o5", None, None, .9); [c.line(42 + 6.4 * math.cos(a), 10 + 6.4 * math.sin(a), 42 + 9 * math.cos(a), 10 + 9 * math.sin(a), "o5", None, .8) for a in np.linspace(0, 5.5, 8)]
    for x, k in ((34, "p2"), (44, "b5"), (52, "p2")): [c.ring(x + 2 * math.cos(a), 28 + 2 * math.sin(a), 1.5, k, None, None, .7) for a in np.linspace(0, 5.1, 5)]; c.line(x, 31, x, 38, "g5", None, .8)
    chalk(c, 330); c.save("gk_doodle", .1)


def green():
    c = Canvas(18, 44, None, 1150, scale=S); d = c.d      # 아이들이 화분에 심은 나팔꽃. 세 대에 감아 올렸다
    for x in (4, 9, 14): c.line(x, 44, 9 + (x - 9) * .7, 2, "o3", None, .6)
    for y in (12, 24, 35): c.ring(9, y, 5.4 - (35 - y) * .05, "o2", None, None, .4)
    for i in range(26):
        x, y = 9 + d.uniform(-6.5, 6.5), d.uniform(4, 42); r = d.uniform(1.8, 2.8); poly(c, [(x, y + r), (x - r, y - .2 * r), (x - r * .7, y - r), (x, y - r * .5), (x + r * .7, y - r), (x + r, y - .2 * r)], ("g3", "g4", "g3", "t3")[i % 4]); c.line(x, y - r * .5, x, y + r * .7, "g5", None, .25)
    for i in range(7): x, y = 9 + d.uniform(-6, 6), 5 + i * 5.2; k = ("p2", "b3", "v4", "r3")[i % 4]; c.ring(x, y, 2., k, k); c.ring(x, y, .8, "s6", "s6")
    lit(c, "gk_vine")
    for n, k in enumerate(("b3", "o4", "p1", "g4")): c = Canvas(24, 8, k, 1155 + n, scale=S); c.rect(0, 0, 24, 1.2, k[0] + str(min(int(k[1]) + 1, 5 if k[0] != "p" else 2))); c.rect(8, 2.6, 6, 3, "s6"); c.rect(9, 3.8, 4, .5, "k2"); c.save("gk_tub%d" % n, .1)
    for n, k in enumerate(("r3", "b2", "o4", "s3")): c = Canvas(8, 8, k, 1160 + n, scale=S); c.rect(0, 0, 8, 2, k[0] + str(int(k[1]) + 1)); c.save("gk_paint%d" % n, .1)      # 자전거와 가방의 칠
    c = Canvas(12, 12, "o4", 1165, scale=S); c.edge(0, 0, 12, 12, "o5", "o2", .5); c.rect(1, 1, 10, 6, "o5"); c.rect(5, 6.4, 2, 1.6, "s5"); c.save("gk_bag", .2)


# --- 사람 ---------------------------------------------------------------------
def cap(c, X):
    f = X.face; c.part("hat2"); c.loft(f(0, .775, .0), f(0, 1.05, -.03), [(0, .104, .122, 0), (.6, .098, .112, 0), (1, .035, .045, 0)], X.fwd, "cap", amp=.002, freq=5); c.loft(f(0, .775, .085), f(0, .80, .09), [(0, .078, .085, 0), (1, .070, .075, 0)], X.fwd, "cap", amp=.0, freq=4)


def pop(f, ends, face): p = ends[1][0]; f.limb(p + V(0, -.03, .01), p + V(0, .03, .015), .006, .006, "stick", push=.03); f.stack(p + V(0, .03, .02), p + V(0, .13, .025), [(0, .026, .012), (.9, .026, .012), (1, .018, .009)], "ice", push=.03)
def pop_sit(t):
    """긴 의자에 앉아 발을 흔들며 얼음과자를 먹는다. 녹아 흐르는 것을 고개 돌려 핥는다"""
    g = keys(t, (0, 0), (.12, 0), (.20, 1), (.36, 1), (.44, 0), (.62, 0), (.70, 1), (.88, 1), (.96, 0)); w = S_(t, 5)
    return dict(sit=1, hip=(0, .43, -.06), feet=((-.08, .12 + .03 * w, .24 + .06 * w), (.08, .12 - .03 * w, .24 - .06 * w)), lean=.06 + .05 * g, nod=.10 + .06 * g, look=.22 * (1 - g) * S_(t), tilt=.10 * g, hands=((-.12, .50, .10), (.09 - .06 * g, .60 + .17 * g, .22 - .03 * g)), hold=[pop], mouth=2 if g > .8 and int(t * 28) % 2 else 0, blink=.50 < t < .53)
def pick(t):
    """책가방을 멘 채 까치발로 과자 단지를 들여다보고, 하나를 가리켰다가 손에 쥔 동전을 센다"""
    u = keys(t, (0, 0), (.08, 1), (.40, 1), (.50, 0), (.90, 0)); k = keys(t, (0, 0), (.50, 0), (.58, 1), (.82, 1), (.92, 0))
    return dict(hip=(0, .90 + .02 * u, .02 * u), lean=.08 + .08 * u, nod=.10 + .24 * k, look=.22 * S_(t, 2) * u, hands=((-.09 + .04 * k, .72 + .06 * k, .16 + .04 * k), (.10 - .06 * k, .78 + .22 * u + .02 * k, .18 + .20 * u)), feet=((-.07, .07 + .015 * u, .0), (.08, .07 + .015 * u, -.02)), hold=[pack(0)], blink=.44 < t < .47 or .70 < t < .72, mouth=1 if .24 < t < .34 else 0, pole=(.9, -.6, -.3))
def turn_(t):
    """쪼그려 앉아 뽑기 기계의 손잡이를 드르륵 돌리고, 나온 알을 꺼내 저녁 볕에 비춰 본다"""
    a = keys(t, (0, 1), (.36, 1), (.44, 0), (.94, 0), (1, 1)); o = keys(t, (0, 0), (.44, 0), (.52, 1), (.60, 1), (.64, 0)); s = keys(t, (0, 0), (.60, 0), (.70, 1), (.88, 1), (.96, 0)); q = math.tau * t * 5
    def egg(f, ends, face):
        if .54 < t < .93: h = ends[1][0]; f.limb(h + V(0, .035, .03), h + V(0, .036, .032), .032, .032, "egg", push=.03)
    return dict(sit=1, hip=(0, .32, -.10), feet=((-.12, .06, .10), (.12, .06, -.01)), lean=.26 - .10 * s, nod=.10 + .14 * o - .26 * s, hands=((-.13, .48, .20), (.08 + .025 * math.cos(q) * a, .52 + .025 * math.sin(q) * a - .20 * o + .28 * s, .34 - .10 * s)), hold=[egg], mouth=1 if .70 < t < .80 else 0, blink=.40 < t < .43, pole=(1., -.5, .1))
def mind(t):
    """계산대 뒤의 주인. 빵을 종이봉투에 담아 접어 두고, 아이들 쪽을 보고 웃으며 고개를 끄덕인다"""
    w = keys(t, (0, 1), (.42, 1), (.50, 0), (.92, 0), (1, 1)); n = keys(t, (0, 0), (.56, 0), (.62, 1), (.68, .2), (.74, 1), (.82, 0)); q = S_(t, 4) * w
    def sack(f, ends, face): m = V(-.02, 1.0, .30); f.stack(m, m + V(0, .20 - .05 * (1 - w), .0), [(0, .065, .042), (.8, .062, .038), (1, .058, .012 + .02 * w)], "sack", push=.01)
    return dict(hip=(.01 * S_(t), .91, 0), lean=.10 + .03 * w, nod=.10 + .22 * w + .12 * n, look=.40 * (1 - w), hands=((-.10, 1.10, .28), (.08 + .05 * q, 1.12 + .05 * max(0, q), .28)), hold=[sack], mouth=2 if .58 < t < .80 else 0, blink=.46 < t < .49 or .86 < t < .88, pole=(.9, -.6, -.3))


KIT = dict(cap="c23c30", stick="d8b880", ice="8cc4cc", egg="d8a030", sack="c8a878", pack="8a2c26")
CAST = {
    "gk_owner": dict(colors=C("d8a686", "4a3c38", "e4ddcc", "4c5260", "3a3230", over="3f6f86", trim="35606f", **KIT), top="shirt", low="pants", over="apron", hair="bun", fem=True, sleeve="roll", face="round", glasses="4a3a34", tall=.94, fat=1.05, seed=1170),
    "gk_boy": dict(colors=C("d8a07a", "2a2220", "e9e4d6", "3f5570", "c8c4ba", **KIT), top="tee", low="pants", hair="short", sleeve="short", tall=.74, fat=.92, head=1.06, seed=1171),
    "gk_girl": dict(colors=C("e6b494", "2e2422", "d8b04a", "44506a", "8a3a34", sock="ece6da", **KIT), top="tee", low="pants", hair="bob", fem=True, face="soft", sleeve="short", tall=.70, fat=.88, head=1.06, seed=1172),
    "gk_small": dict(colors=C("dca884", "2c2220", "7fa39a", "57503f", "3f5a78", **KIT), top="tee", low="pants", hair="short", sleeve="short", wear=cap, tall=.67, fat=.92, head=1.08, seed=1173),
}
CLIPS = {"gk_owner_pack": ("gk_owner", mind, 48, 6, 16), "gk_boy_ice": ("gk_boy", pop_sit, 40, 6, 16), "gk_girl_pick": ("gk_girl", pick, 40, 6, 16), "gk_small_turn": ("gk_small", turn_, 44, 7, 16)}


def draw(): shell(); bread(); shelves(); sweets(); papers(); turf(); child(); green()
