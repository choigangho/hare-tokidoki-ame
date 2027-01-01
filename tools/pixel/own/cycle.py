"""주차장 서쪽의 자전거 맡기는 집(QuietCycle.gd)의 그림과 사람. 비탈은 자전거로 못 오르니 아침에 찾아 타고 저녁에 맡긴다.
맡긴 자전거마다 나무 번호표를 달고, 짝이 되는 표는 벽의 못에 건다. 집 이름과 값은 지어냈다. 이름은 cy_ 로 시작한다. 한 눈금이 1/32 m."""
import numpy as np
from people import C, S_, V, keys
from brush import CLEAR, Canvas, STEP
from own.family import poly, S


def house():
    c = Canvas(64, 32, "s2", 1700, scale=S); d = c.d      # 비에 씻긴 널벽. 한 장이 20 cm
    for j in range(5):
        y = j * 6.4; c.rect(0, y, 64, 6.4, ("s3", "s2", "s3", "s2", "s3")[j]); c.rect(0, y, 64, .35, "s4"); c.rect(0, y + 5.9, 64, .5, "k3")
        for _ in range(26): c.shift(d.uniform(0, 58), y + d.uniform(.6, 5.4), d.uniform(3, 14), .25, d.choice([-1, 1, -1]))
        for _ in range(3): c.rect(d.uniform(0, 63), y + 2.8, .4, .4, "w4")
        x = d.uniform(8, 56); c.rect(x, y + .3, .3, 5.8, "k3")
    c.save("cy_lap", .8)
    c = Canvas(146, 21, "s6", 1701, scale=S); d = c.d; c.edge(0, 0, 146, 21, "w5", "w3", .8)      # 볕에 바랜 간판
    for _ in range(40): c.shift(d.uniform(0, 140), d.uniform(1, 20), d.uniform(3, 16), d.uniform(.3, 1), -1)
    yy = 10.5; [c.ring(x, yy + 1.5, 5, "g2", None, None, .7) for x in (12, 25)]; [c.line(*q, "g2", None, .7) for q in ((12, 12, 16, 6.5), (16, 6.5, 22.6, 6.5), (22.6, 6.5, 17.6, 12), (17.6, 12, 12, 12), (16, 6.5, 17.6, 12), (25, 12, 22.2, 4.6), (22.2, 4.6, 24.4, 4), (15, 5.4, 17.4, 5.4))]
    c.text("自転車 おあずかり", 73, 11, 9.4, "g2"); c.rect(119, 4, 23, 13, "r3"); c.text("パンク", 130.5, 7.6, 4.2, "s6"); c.text("なおします", 130.5, 13, 3.6, "s6"); c.drips(0, 1, 146, 26, 12, -1); c.save("cy_sign", .5)
    c = Canvas(24, 32, "w3", 1702, scale=S); c.edge(0, 0, 24, 32, "w4", "w1", .6); c.rect(1.4, 1.4, 21.2, 29.2, "s6")
    for i, (a, b) in enumerate((("一日", "百円"), ("ひと月", "千五百円"), ("学生さん", "千円"))): c.text(a, 7.4, 6.2 + i * 6, 2.7, "k2"); c.text(b, 17, 6.2 + i * 6, 2.7, "r3"); c.rect(2.6, 9 + i * 6, 18.8, .25, "s4")
    c.text("朝五時半から 夜九時まで", 12, 24, 1.65, "k2"); c.text("札をなくさないでね", 12, 27.6, 1.7, "g2"); c.save("cy_price", .3)
    # 번호표를 거는 판: 자전거가 나가 있으면 표가 걸려 있고, 맡긴 것은 비어 못만 보인다
    c = Canvas(58, 30, "w4", 1703, scale=S); d = c.d; c.edge(0, 0, 58, 30, "w5", "w2", .7); [c.shift(d.uniform(0, 50), d.uniform(0, 29), d.uniform(4, 14), .3, d.choice([-1, 1])) for _ in range(30)]; num = "一二三四五六七八九十"
    for i in range(24):
        x, y = 4.8 + (i % 8) * 6.9, 3 + (i // 8) * 9; c.rect(x - .25, y, .5, .5, "s5")
        if i in (1, 4, 6, 9, 13, 14, 18, 21, 23): c.rect(x - .12, y, .24, 1.2, "s4"); c.slab(x - 1.7, y + 1, 3.4, 5.4, "w6", "s6", "w3"); n = i + 1; w = num[n - 1] if n < 11 else ("十" if n < 20 else "廿") + (num[n % 10 - 1] if n % 10 else ""); [c.text(q, x, y + (3.8 if len(w) == 1 else 2.6 + k * 2.3), 2.1, "k1") for k, q in enumerate(w)]
        else: c.text(str(i + 1), x, y + 3.4, 1.3, "w2")
    c.save("cy_tags", .5)
    c = Canvas(52, 30, "w2", 1704, scale=S); c.edge(0, 0, 52, 30, "w3", "w1", .7)      # 연장판
    for x, h in ((4, 9), (7.5, 11), (11.2, 13), (15, 15)): c.rect(x, 5, 1.1, h, "s4"); c.rect(x, 5, .35, h, "s6"); c.ring(x + .5, 5, 1.5, "s4", "k2", None, .7); c.ring(x + .5, 5 + h, 1.3, "s4", "k2", None, .6)
    for x, k in ((20, "r3"), (23, "o3"), (26, "g3")): c.rect(x, 4, 1.6, 5, k); c.rect(x + .5, 9, .6, 7, "s5")
    c.line(31, 4, 33.6, 12, "s4", None, 1); c.line(35.4, 4, 33, 12, "s4", None, 1); c.line(33.6, 12, 31.4, 20, "r3", None, 1.3); c.line(33, 12, 35.4, 20, "r3", None, 1.3)
    for x in (40, 46.5): c.ring(x, 10, 4.6, "k1", None, None, 1.1); c.ring(x, 11.4, 4.5, "k3", None, None, .7)      # 걸어 둔 튜브
    for i in range(4): c.slab(3 + i * 7, 23, 5.8, 5, ("b3", "o4", "r3", "s5")[i], "s6", "w1"); c.rect(4 + i * 7, 24.6, 3.8, 1.5, "s6")
    for i in range(3): c.slab(32 + i * 6, 23, 5, 5, "s3", "s5", "s1"); [c.rect(32.6 + i * 6 + q, 23.6, .5, .5, "s6") for q in (.2, 1.5, 2.8)]
    c.save("cy_tools", .5)
    # 계산대: 유리창 낀 좁은 칸막이. 아래는 널, 위는 안의 불빛
    c = Canvas(44, 62, "w3", 1705, scale=S); c.edge(0, 0, 44, 62, "w4", "w1", .7); c.rect(0, 30, 44, 2.4, "w5"); c.rect(0, 32.4, 44, .6, "w1"); [c.rect(x, 33, .4, 29, "w1") for x in range(0, 44, 6)]
    for x in (2.4, 23): c.rect(x, 3, 18.6, 25.6, "o4", 120); c.fade(x, 3, 18.6, 12, 1, .8, 0)
    c.rect(2.4, 20, 18.6, 8.6, "w3", 20); c.slab(4, 16, 7.4, 5, "w5", "w6", "w2"); c.ring(6, 18.5, 1.5, "k2", "s4"); c.rect(8.4, 17.3, 2.2, 1.6, "o5", 160); c.rect(13, 18.4, 6.4, 1.2, "s6"); c.rect(13, 19.6, 6.4, 1.1, "b3"); c.rect(14, 13, .5, 5.4, "g2"); c.rect(12.6, 11.6, 5, 1.8, "g3"); c.rect(13, 13.4, 4.2, .4, "o5", 200)
    c.rect(23, 20, 18.6, 8.6, "w3", 20); c.ring(31, 9.4, 3.3, "w2", "s6", 90); c.line(31, 9.4, 31, 7.4, "k2", None, .4); c.line(31, 9.4, 32.6, 10.2, "k2", None, .4); c.slab(25, 15.4, 4, 5, "b3", "b4", "b1"); [c.line(26 + i, 15.4, 25.6 + i * 1.3, 12.6, k, None, .4) for i, k in enumerate(("r3", "k2", "o4"))]; c.slab(33, 17, 6, 3.4, "r3", "r4", "r1")
    for x in (2.4, 23): c.edge(x, 3, 18.6, 25.6, "w2", "w4", .6); c.line(x + 4, 27, x + 12, 4, "o5", 110, .5)
    c.slab(13.6, 26, 9, 3.2, "w4", "w5", "w2"); c.save("cy_desk", .4)
    c = Canvas(16, 9, "s6", 1706, scale=S); c.edge(0, 0, 16, 9, "s5", "s2", .4); c.text("木村", 8, 4.7, 4.4, "k2"); c.save("cy_name", .3)
    c = Canvas(21, 21, None, 1707, scale=S); c.ring(10.5, 10.5, 9.8, "k2", None, None, 1.5); c.ring(10.5, 10.5, 8.5, "k1", None, None, .5); [c.ring(10.5 + 9.2 * np.cos(a), 10.5 + 9.2 * np.sin(a), .35, "k3", "k3") for a in np.arange(0, 6.28, .2)]; c.save("cy_tyre", .5)
    c = Canvas(4, 6, "w6", 1708, scale=S); c.edge(0, 0, 4, 6, "s6", "w3", .4); c.text("七", 2, 3.4, 2.4, "k1"); c.save("cy_tag", .2)
    for i, k in enumerate(("b2", "r2", "s5", "g2", "k2")): c = Canvas(16, 8, k, 1710 + i, scale=S); c.rect(0, 2, 16, 1, f"{k[0]}{int(k[1]) + 1}"); c.specks(0, 0, 16, 8, 20, -1); c.save(f"cy_paint{i}", .5)
    c = Canvas(20, 20, None, 1716, scale=S); c.ring(10, 10, 9.7, "s3", "b4"); c.ring(10, 10, 8.8, "b3", "b2"); [c.ring(x, y, r, "b5", None, None, .3) for x, y, r in ((8, 9, 1), (9.6, 7.6, .6), (11, 10.4, .8), (7.4, 11, .5))]; c.line(4, 7, 9, 4, "v4", None, .7); c.save("cy_water", .3)


def face():
    """건물 얼굴: 콩알 타일, 쇠 간판, 바퀴 창고의 뒷벽, 진열창, 서랍 벽"""
    c = Canvas(48, 50, "k1", 1730, scale=S); d = c.d      # 지름 2.6 cm 둥근 타일을 벌집처럼 붙인 허리벽
    for j in range(20):
        for i in range(-1, 18):
            x = i * 3 + (j % 2) * 1.5 + 1; y = j * 2.5 + 1; k = d.choice(("b2", "b2", "b3", "b2", "b1", "t2", "b3"))
            c.ring(x, y, 1.02, k, k); c.rect(x - .6, y - .7, .6, .4, f"{k[0]}{min(5, int(k[1]) + 2)}")
    for _ in range(14): c.shift(d.uniform(0, 46), d.uniform(0, 46), d.uniform(.8, 2), d.uniform(2, 9), -1)
    c.save("cy_dot", .3)
    c = Canvas(136, 22, "b1", 1731, scale=S); d = c.d      # 처마 위에 비스듬히 세운 쇠 간판. 짙은 남빛 바탕에 크림 글자
    c.fade(0, 0, 136, 22, 1, .5, 0); c.edge(0, 0, 136, 22, "b3", "k0", .8); c.edge(1.6, 1.6, 132.8, 18.8, "o3", "o2", .5)
    c.text("木村自転車", 47, 11.4, 13.4, "k0"); c.text("木村自転車", 46.4, 10.8, 13.4, "s6", 60)
    c.rect(91, 3.6, 41.4, 14.8, "r3"); c.edge(91, 3.6, 41.4, 14.8, "r4", "r1", .5); c.text("お あ ず か り", 111.7, 8.2, 5.2, "s6", 50); c.text("パンク なおします", 111.7, 14.5, 4, "o5", 40)
    for x in (4, 132.4):
        for y in (4, 18): c.ring(x, y, .6, "s5", "s4")
    c.drips(0, 2, 136, 18, 12, -1)
    for _ in range(9): x = d.choice((d.uniform(0, 12), d.uniform(120, 134))); c.specks(x, d.choice((0, 18)), 4, 4, 3, -1)
    c.save("cy_big", .4)
    c = Canvas(17, 62, "s6", 1732, scale=S); d = c.d; c.edge(0, 0, 17, 62, "w4", "w1", 1); c.edge(1.4, 1.4, 14.2, 59.2, "b2", "b2", .5)      # 옆벽의 세로 간판
    for i, q in enumerate("自転車"): c.text(q, 8.5, 9.6 + i * 13.6, 11.6, "b1")
    c.ring(8.5, 51.5, 5.4, "r3", "r3"); c.text("輪", 8.5, 51.6, 7, "s6"); c.drips(1, 1, 15, 8, 20, -1); c.save("cy_vert", .4)
    c = Canvas(20, 20, None, 1733, scale=S); c.ring(10, 10, 9.7, "b1", "b1"); c.ring(10, 10, 8.4, "o3", "s6", 30); c.text("輪", 10, 10.3, 12, "b1"); c.save("cy_disc", .2)
    c = Canvas(30, 46, "s6", 1737, scale=S); d = c.d; c.rect(0, 0, 30, 30, "o4"); c.edge(0, 0, 30, 46, "s6", "k2", .8)      # 골목 어귀 벽의 법랑 간판: 이 안쪽에 자전거집
    c.ring(9, 20, 5.2, "b1", None, None, 1); c.ring(21.4, 20, 5.2, "b1", None, None, 1); [c.line(*q, "r2", None, 1) for q in ((9, 20, 12.6, 12), (12.6, 12, 19, 12), (19, 12, 14.6, 20), (14.6, 20, 9, 20), (12.6, 12, 14.6, 20), (21.4, 20, 18.4, 10), (18.4, 10, 20.8, 9), (11.2, 10.6, 14.4, 10.6))]
    c.text("自転車", 15, 5, 6, "b1"); c.text("おあずかり", 15, 34, 4.8, "b1"); c.text("この奥", 11, 40.8, 4.4, "r3"); c.line(18, 41, 26, 41, "r3", None, 1); c.line(23.4, 38.6, 26.2, 41, "r3", None, 1); c.line(23.4, 43.4, 26.2, 41, "r3", None, 1)
    for x, y in ((0, 0), (27, 43), (26, 1), (1, 42)): c.specks(x, y, 3, 3, 4, -1)
    for x, y, r in ((1.6, 29, 1.1), (28.2, 14, .9), (15, 1.4, .7)): c.ring(x, y, r, "w2", "w1"); c.drips(x - .5, y, 1, 2, 7, -1)
    c.save("cy_way", .3)
    # 2층 바퀴 창고의 뒷벽: 널벽, 선반 두 단에 상자와 안장, 테
    c = Canvas(104, 56, "w4", 1734, scale=S); d = c.d
    for x in range(0, 104, 6): c.rect(x, 0, 6, 56, d.choice(("w4", "w4", "w5"))); c.rect(x, 0, .4, 56, "w2")
    for _ in range(50): c.shift(d.uniform(0, 100), d.uniform(0, 50), .4, d.uniform(3, 14), d.choice((-1, 1)))
    for y in (22, 40):
        x = 1.5
        while x < 100:
            w = d.uniform(5, 10); h = d.uniform(6, 12.5); k = d.choice(("r3", "b2", "o3", "s5", "g3", "w5", "b3", "s5")); t = f"{k[0]}{min(5, int(k[1]) + 1)}"
            if d.random() < .22:
                for n in range(3): c.ring(x + 4 + n * .9, y - 5, 4.8, "k1", None, None, .8)
                x += 12; continue
            c.slab(x, y - h, w, h, k, t, f"{k[0]}{max(0, int(k[1]) - 2)}"); c.rect(x + .8, y - h * .66, w - 1.6, h * .34, "s6"); c.text(d.choice(("26", "24", "27", "虫ゴム", "球", "鈴", "泥除")), x + w / 2, y - h * .48, min(2.6, w * .34), "k2"); x += w + d.uniform(.2, 1.4)
        c.rect(0, y, 104, 1.5, "w5"); c.rect(0, y + 1.5, 104, .9, "w1"); c.fade(0, y + 2.4, 104, 5, -1, .7, 0)
    c.save("cy_loft", .4)
    # 아래층 진열창의 뒤: 종, 등, 반사판, 기름통을 판에 박아 걸었다
    c = Canvas(44, 42, "r1", 1735, scale=S); d = c.d; c.fade(0, 0, 44, 42, 1, .5, 0)
    for i in range(5): x = 5 + i * 8.4; c.ring(x, 7, 2.9, "s5", "s4"); c.ring(x - .6, 6.2, 1.1, "s6", "s6"); c.rect(x + 2, 9, 2.4, .7, "s3"); c.rect(x - 2, 11, 4, 1.5, "s6")
    for i in range(6): x = 4.4 + i * 7; c.ring(x, 18, 2.2, ("r3", "o3", "r3", "o4", "r3", "o3")[i], ("r4", "o4", "r4", "o5", "r4", "o4")[i], 50); c.rect(x - 2, 21, 4, 1.3, "s6")
    for i in range(5): x = 3 + i * 8.4; c.slab(x, 26, 5, 8, ("g3", "b3", "r3", "o3", "b2")[i], "s5", "k2"); c.rect(x + .5, 28.4, 4, 3, "s6"); c.text(("油", "糊", "布", "球", "油")[i], x + 2.5, 30, 2.4, "k1"); c.rect(x + 1.6, 24.4, 1.8, 1.6, "s4")
    c.rect(0, 34.2, 44, 1.2, "w5"); c.rect(0, 35.4, 44, 6.6, "w2"); c.text("ベル 二百八十円より", 22, 38.8, 2.9, "o5"); c.save("cy_show", .3)
    # 안쪽 벽을 메운 부품 서랍. 손때 묻은 놋쇠 고리와 이름표
    c = Canvas(64, 32, "w2", 1736, scale=S); d = c.d; num = ("球", "虫", "座", "輪", "爪", "鈴", "弁", "線", "釘", "軸", "環", "止")
    for j in range(5):
        for i in range(8):
            x, y = i * 8, j * 6.4; c.slab(x + .3, y + .3, 7.4, 5.8, d.choice(("w4", "w4", "w3", "w5")), "w5", "w1"); c.rect(x + 2, y + 1.2, 4, 2, "s6"); c.text(d.choice(num), x + 4, y + 2.2, 1.9, "k1"); c.ring(x + 4, y + 4.5, .7, "o4", "o3")
            if d.random() < .12: c.rect(x + .3, y + .3, 7.4, .9, "k0"); c.rect(x + 1.4, y + .2, 4, .8, "s4")
    c.save("cy_draw", .4)


# --- 사람
KIT = dict(tube="1c1a20", tag="d8c39a", cord="a23f2b", bag="2c3a52", bagl="c8c2b0")
def patch_(t):
    """낮은 걸상에 앉아 튜브를 대야 물에 조금씩 돌려 담그며 새는 곳을 찾는다. 찾으면 들어 올려 들여다본다"""
    u = keys(t, (0, 0), (.58, 0), (.68, 1), (.88, 1), (.97, 0)); s = S_(t, 4) * (1 - u); y = .30 + .32 * u
    def tube(f, ends, face):
        a, b = ends[0][0], ends[1][0]; m = (a + b) / 2; n = 12; r = max(.14, np.linalg.norm(b - a) / 2)
        ring = [m + V(r * 1.15 * np.cos(q), .015 * np.sin(q * 3 + t * 12), .0) + V(0, -.16 * np.sin(q) - .05, .10 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, n + 1)]
        for p, q in zip(ring, ring[1:]): f.limb(p, q, .017, .017, "tube")
    return dict(sit=1, hip=(0, .27, -.12), feet=((-.20, .07, .14), (.20, .07, .18)), lean=.52 - .26 * u, nod=.26 - .16 * u, look=.06 * s, hands=((-.16 + .05 * s, y + .02 * s, .44 - .10 * u), (.16 + .05 * s, y - .02 * s, .44 - .10 * u)), hold=[tube], pole=(.8, -.6, .1), blink=.24 < t < .27 or .76 < t < .79, mouth=1 if .70 < t < .76 else 0)
def wait_(t):
    """책가방을 메고 서서 번호표 끈을 손가락에 걸고 돌린다. 이따금 고치는 손을 들여다본다"""
    g = keys(t, (0, 0), (.40, 0), (.50, 1), (.78, 1), (.90, 0)); q = S_(t, 2); w = (1 - g)
    def tag(f, ends, face):
        h = ends[1][0]; a = t * 2 * np.pi * 9; e = h + V(.07 * np.cos(a) * w, -.10 + .03 * np.sin(a) * w, .06 * np.sin(a) * w); f.limb(h, e, .004, .004, "cord"); f.stack(e - V(0, .085, 0), e, [(0, .024, .006), (1, .024, .006)], "tag", .0, 4, push=.0)
    def bag(f, ends, face): f.stack(V(-.20, .70, -.02), V(-.20, .98, -.02), [(0, .07, .155), (.1, .075, .165), (.9, .07, .16), (1, .05, .15)], "bag", .0, 4, push=.0); f.limb(V(-.17, .97, .05), V(.08, 1.34, .03), .012, .012, "bagl")
    return dict(hip=(.02 * q, .895, 0), lean=.03 + .16 * g, nod=.05 + .18 * g, look=.10 * q * w, tilt=.06 * g, feet=((-.09, .075, .05), (.10, .075, -.03)), hands=((-.19, .96 - .03 * g, .10), (.20 - .04 * g, 1.02 - .06 * g, .25)), hold=[tag, bag], blink=.16 < t < .19 or .60 < t < .63, mouth=1 if .54 < t < .62 else 0)
CAST = {
    "cy_owner": dict(colors=C("c08a66", "a8a29a", "7c8a78", "3c4048", "2e2a28", over="4c5a66", trim="3c4854", hat="5a5648", **KIT), top="tee", low="pants", over="apron", hat="cap", hair="short", old=1, tall=.96, fat=1.05, sleeve="roll", glasses="3a3230", seed=1720),
    "cy_girl": dict(colors=C("e2b292", "2c2224", "eeeae0", "2c3650", "3a2c28", **KIT), top="tee", low="pants", hair="bob", fem=True, face="soft", tall=.93, fat=.95, sleeve="short", seed=1721)}
CLIPS = {"cy_owner_patch": ("cy_owner", patch_, 48, 6, 16), "cy_girl_wait": ("cy_girl", wait_, 48, 7, 16)}


def draw():
    house()
    face()
