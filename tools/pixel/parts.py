"""벽, 셔터, 창, 간판처럼 여러 가게가 나눠 쓰는 도트 부품. 32점이 1m."""
from brush import Canvas

H = 224


def tin(c, x, y, w, h, k="s", lo=1):
    """골함석: 네 점마다 밝은 골과 어두운 골"""
    c.rect(x, y, w, h, f"{k}{lo}")
    for i in range(0, w, 4):
        c.rect(x + i, y, 1, h, f"{k}{lo+1}"); c.shift(x + i + 2, y, 1, h, -1)
    for j in range(y + 58, y + h, 58):
        c.shift(x, j, w, 1, -1); c.shift(x, j + 1, w, 1, 1)
        for i in range(2, w, 16): c.px(x + i, j - 2, f"{k}{lo+2}")
    c.drips(x, y, w, w // 9, 50)


def boards(c, x, y, w, h, k="w", lo=2, pitch=6):
    """가로 널. 널마다 이음 자리와 결이 다르다."""
    for n, j in enumerate(range(0, h, pitch)):
        hh = min(pitch, h - j)
        c.rect(x, y + j, w, hh, f"{k}{lo}")
        c.rect(x, y + j, w, 1, f"{k}{lo+1}"); c.shift(x, y + j + hh - 1, w, 1, -2)
        at = c.d.randrange(10, 60)
        while at < w:
            c.shift(x + at, y + j, 1, hh, -2)
            if c.d.random() < .45: c.shift(x + at + 1, y + j, min(c.d.randint(14, 40), w - at - 1), hh - 1, c.d.choice([-1, 1, -1]))
            at += c.d.randint(28, 70)
        for _ in range(w // 18):
            a = c.d.randrange(w); c.shift(x + a, y + j + c.d.randint(1, max(1, hh - 2)), min(c.d.randint(3, 9), w - a), 1, -1)


def uprights(c, x, y, w, h, k="w", lo=4, pitch=9):
    for i in range(0, w, pitch):
        ww = min(pitch, w - i)
        c.rect(x + i, y, ww, h, f"{k}{lo}")
        if c.d.random() < .3: c.shift(x + i, y, ww, h, -1)
        c.shift(x + i, y, 1, h, 1); c.shift(x + i + ww - 1, y, 1, h, -2)
        for _ in range(h // 22): c.shift(x + i + c.d.randint(1, max(1, ww - 3)), y + c.d.randrange(h), 1, c.d.randint(3, 10), -1)


def mortar(c, x, y, w, h, k="w", lo=5):
    c.rect(x, y, w, h, f"{k}{lo}")
    c.specks(x, y, w, h, w * h // 150, -1, 4); c.specks(x, y, w, h, w * h // 260, 1, 3)
    c.drips(x, y, w, w // 8, 34)
    for _ in range(w // 70):
        a, b = x + c.d.randrange(w), y + c.d.randrange(h // 2)
        for _ in range(c.d.randint(12, 34)):
            if a < x + w and b < y + h: c.shift(a, b, 1, 1, -2)
            b += 1; a += c.d.choice([-1, 0, 0, 1])


def tiles(c, x, y, w, h, k="t", lo=2, tw=8, th=8):
    for j in range(0, h, th):
        for i in range(0, w, tw):
            ww, hh = min(tw, w - i), min(th, h - j)
            n = lo + (c.d.random() < .18) - (c.d.random() < .18)
            c.rect(x + i, y + j, ww, hh, f"{k}{n}")
            c.shift(x + i, y + j, ww, 1, 1); c.shift(x + i, y + j, 1, hh, 1)
            c.shift(x + i, y + j + hh - 1, ww, 1, -2); c.shift(x + i + ww - 1, y + j, 1, hh, -2)


def bricks(c, x, y, w, h, k="r", lo=2):
    c.rect(x, y, w, h, "w2")
    for n, j in enumerate(range(0, h, 4)):
        for i in range(-4 if n % 2 else 0, w, 8):
            a, b = max(i, 0), min(i + 7, w)
            if b <= a: continue
            v = c.d.random()
            c.rect(x + a, y + j, b - a, min(3, h - j), f"{k}{lo - (v < .3)}" if v < .85 else "w3")
            c.shift(x + a, y + j, b - a, 1, 1)


def shutter(c, x, y, w, h, k="s", lo=3, rust=True, paint=None):
    """살마다 윗줄은 밝고 아랫줄은 어둡다."""
    c.rect(x - 2, y - 7, w + 4, h + 7, "k1")
    c.slab(x - 2, y - 8, w + 4, 8, f"{k}{lo-1}", f"{k}{lo+1}", f"{k}{max(lo-2,0)}")
    for j in range(0, h, 4):
        c.rect(x, y + j, w, 4, f"{k}{lo}")
        c.shift(x, y + j, w, 1, 1); c.shift(x, y + j + 3, w, 1, -2)
    c.fade(x, y, w, 26, -1, 1.1, 0.)
    if paint: paint(c, x, y, w, h)
    if rust:
        for _ in range(w // 12):
            a = c.d.randrange(w - 2); b = c.d.randint(4, 16)
            c.rect(x + a, y + h - b, 1, b, c.d.choice(["o1", "o0", "w3"]))
        c.fade(x, y + h - 18, w, 18, -1, 0., .7)
    c.rect(x, y + h - 4, w, 4, f"{k}{lo-1}"); c.rect(x, y + h - 4, w, 1, f"{k}{lo+1}")
    m = x + w // 2
    c.rect(m - 4, y + h - 9, 8, 3, "k1"); c.rect(m - 3, y + h - 9, 6, 1, f"{k}{lo+1}")
    c.rect(x - 2, y, 2, h, f"{k}{lo+1}"); c.rect(x + w, y, 2, h, f"{k}{max(lo-2,0)}")


def window(c, x, y, w, h, panes=4, lit=None, frame="s4", kind="curtain", seed=0):
    """lit 는 불 켜진 색 묶음(o, r, b…). 없으면 어두운 유리에 비침 두 줄"""
    c.rect(x - 2, y - 2, w + 4, h + 4, "k0"); c.rect(x - 1, y - 1, w + 2, h + 2, frame)
    pw = w / panes
    for i in range(panes):
        a, b = x + round(i * pw), x + round((i + 1) * pw) - 1
        ww = b - a
        if lit:
            c.rect(a, y, ww, h, f"{lit}3", 190)
            if kind == "curtain":
                for s in range(0, ww, 3): c.shift(a + s, y, 1, h, -1)
                c.shift(a, y, ww, 2, -1); c.fade(a, y + h // 2, ww, h - h // 2, 1, 0., .7)
            elif kind == "blind":
                for s in range(0, h, 3): c.shift(a, y + s, ww, 1, -1)
                c.fade(a, y, ww, h, 1, .6, 0.)
            else:
                c.fade(a, y, ww, h, 1, .9, 0.)
        else:
            c.rect(a, y, ww, h, "k2")
            c.fade(a, y, ww, h, 1, .5, 0.)
            for s in (ww // 3, ww // 3 + 3):
                for j in range(min(h - 2, ww)):
                    q = a + s + 5 - j // 2
                    if a <= q < a + ww: c.px(q, y + 1 + j, "b1" if s % 2 else "b2")
        c.rect(b, y, 1, h, frame); c.shift(b, y, 1, h, -1)
    c.rect(x - 3, y + h + 1, w + 6, 2, frame); c.shift(x - 3, y + h + 2, w + 6, 1, -2)
    c.fade(x - 3, y + h + 3, w + 6, 7, -1, .9, 0.)


def awning_shade(c, x, y, w, h=16):
    c.fade(x, y, w, h, -1, 1.1, .1); c.fade(x, y, w, h // 2, -1, .9, 0.)


def foot(c, w):
    """바닥에 닿는 자리의 물때"""
    c.fade(0, H - 14, w, 14, -1, 0., .8); c.rect(0, H - 2, w, 2, "k1")
    for _ in range(w // 14):
        a = c.d.randrange(w); c.rect(a, H - c.d.randint(3, 5), c.d.randint(1, 3), 2, "g2" if c.d.random() < .6 else "g1")


def inside(c, x, y, w, h, k="o", goods=True):
    """불 켜진 가게 안. 뒤 선반과 물건, 앞쪽 바닥"""
    c.rect(x, y, w, h, f"{k}3", 170)
    c.fade(x, y, w, h // 2, 1, .95, 0.)
    c.rect(x, y + h - 10, w, 10, f"{k}2", 120)
    if not goods: return
    for j in range(y + 14, y + h - 16, 13):
        c.rect(x, j + 9, w, 2, "o1", 60)
        i = x + 1
        while i < x + w - 4:
            ww, hh = c.d.randint(2, 5), c.d.randint(4, 8)
            col = c.d.choice(["r3", "g3", "b3", "o2", "w4", "t3", "s5", "r2", "p1", "o5"])
            if c.d.random() < .85:
                c.rect(i, j + 9 - hh, ww, hh, col, 90); c.rect(i, j + 9 - hh, ww, 1, "s6", 120)
            i += ww + c.d.randint(1, 2)


def counter(c, x, y, w, h):
    """긴 탁자와 등받이 없는 걸상, 매단 등, 벽의 차림표"""
    inside(c, x, y, w, h, "o", False)
    for i in range(x + 6, x + w - 8, 11): c.rect(i, y + 6, 7, 14, "s6", 150); c.rect(i + 2, y + 8, 2, 9, "r2", 90)
    c.rect(x, y + 24, w, 2, "o1", 60)
    for i in range(x + 3, x + w - 4, 6): c.rect(i, y + 19 if i % 4 else y + 18, 3, 6, c.d.choice(["g3", "w3", "b3", "r3", "s5"]), 90)
    for i in range(x + 12, x + w, 26): c.rect(i, y, 1, 10, "k1"); c.rect(i - 3, y + 10, 7, 3, "r3", 200); c.rect(i - 2, y + 13, 5, 2, "o5", 255)
    c.rect(x, y + 48, w, 4, "w4", 60); c.rect(x, y + 48, w, 1, "w6", 120); c.rect(x, y + 52, w, h - 62, "w2", 30)
    for i in range(x + 10, x + w - 6, 18): c.rect(i, y + 54, 9, 3, "r2", 40); c.rect(i + 4, y + 57, 2, h - 62, "s1")
    for i in range(x + 22, x + w - 12, 34):
        c.rect(i, y + 32, 8, 8, "w0", 20); c.rect(i - 3, y + 40, 14, 14, c.d.choice(["b1", "k3", "g1"]), 20); c.rect(i, y + 32, 3, 1, "w2")


def arcade_room(c, x, y, w, h):
    """오락기가 늘어선 방"""
    inside(c, x, y, w, h, "v", False); c.shift(x, y, w, h, -1); c.g[y:y + h, x:x + w] = 90
    for i in range(x + 4, x + w, 22): c.rect(i, y + 4, 12, 2, "p2", 255)
    for n, i in enumerate(range(x + 4, x + w - 18, 21)):
        k = "brgp"[n % 4]; k = "b" if k == "p" else k
        c.rect(i, y + 26, 17, h - 28, "k1", 0); c.rect(i, y + 26, 17, 6, f"{k}4", 230); c.rect(i + 2, y + 34, 13, 12, "k0", 0)
        for _ in range(9): c.px(i + 3 + c.d.randrange(11), y + 35 + c.d.randrange(10), c.d.choice(["g5", "p2", "o4", "b5"]), 255)
        c.rect(i + 4, y + 43, 5, 2, "g4", 255); c.rect(i, y + 48, 17, 4, f"{k}2", 30); c.px(i + 4, y + 47, "r4", 200); c.px(i + 10, y + 49, "o4", 200); c.px(i + 13, y + 49, "g4", 200)
        c.rect(i, y + 26, 1, h - 28, f"{k}2")


def salon(c, x, y, w, h):
    """이발소: 거울과 빨간 의자"""
    inside(c, x, y, w, h, "b", False); c.fade(x, y, w, h, 1, .8, .2)
    for i in range(x + 6, x + w - 24, 32):
        c.rect(i, y + 12, 22, 26, "b5", 200); c.edge(i, y + 12, 22, 26, "s6", "s3"); c.line(i + 5, y + 30, i + 13, y + 16, "s6", 230); c.rect(i - 2, y + 41, 26, 3, "s5", 100)
        for q in range(3): c.rect(i + 3 + q * 5, y + 37, 3, 4, ["r3", "g3", "o4"][q], 100)
        c.rect(i + 5, y + 44, 13, 14, "r2", 40); c.rect(i + 5, y + 44, 13, 2, "r3", 60); c.rect(i + 3, y + 57, 17, 5, "r3", 40); c.rect(i + 10, y + 62, 3, 10, "s4", 40); c.rect(i + 6, y + 71, 11, 2, "s3")


def doors(c, x, y, w, h, n=2, frame="w3", glass="o"):
    pw = w / n
    for i in range(n):
        a = x + round(i * pw); ww = round(pw)
        c.rect(a, y, 2, h, frame); c.rect(a + ww - 2, y, 2, h, frame); c.shift(a + ww - 1, y, 1, h, -1)
        c.rect(a, y, ww, 3, frame); c.rect(a, y + h - 14, ww, 14, frame)
        c.shift(a, y + h - 14, ww, 1, 1); c.shift(a + 3, y + h - 11, ww - 6, 8, -1)
        c.rect(a, y + h // 2, ww, 1, frame)
        for j in range(8): c.px(a + 6 + j // 2, y + h // 2 - 6 - j, f"{glass}5", 200)
        c.rect(a + (ww - 5 if i % 2 == 0 else 3), y + h // 2 + 6, 1, 6, "k1")


def noren(c, x, y, w, h, k="r", words="", lo=2):
    n = max(2, w // 18)
    for i in range(n):
        a, b = x + i * w // n, x + (i + 1) * w // n - 1
        c.rect(a, y, b - a, h - (i % 2), f"{k}{lo}")
        c.shift(a, y, 1, h, 1); c.shift(b - 2, y, 1, h - 1, -1); c.shift(a, y, b - a, 2, -1)
        if i < len(words): c.text(words[i], (a + b) // 2, y + h // 2 + 1, 12, "s6")
    c.rect(x - 2, y - 2, w + 4, 2, "w4")


def sign(w, h, face, words, size, ink, edge="k1", glow=None, inkglow=None, sub=None, font="go", down=False, seed=3, under=None, bold=0, trim=None):
    """상자 간판 한 장"""
    c = Canvas(w, h, face, seed)
    if glow:
        c.g[:] = glow
        c.fade(0, 0, w, h // 3, -1, .5, 0.); c.fade(0, h - h // 3, w, h // 3, -1, 0., .5)
    else:
        c.specks(0, 0, w, h, w * h // 120, -1); c.drips(0, 0, w, w // 12, h // 2)
    if trim: c.edge(3, 3, w - 6, h - 6, trim, trim)
    y = h // 2 - (sub[1] // 2 if sub and not down else 0)
    c.text(words, w // 2, y, size, ink, inkglow, font, down=down, under=under, bold=bold)
    if sub: c.text(sub[0], w // 2, h - sub[1] // 2 - 5, sub[1], sub[2], inkglow)
    c.rect(0, 0, w, 2, edge, 0); c.rect(0, h - 2, w, 2, edge, 0); c.rect(0, 0, 2, h, edge, 0); c.rect(w - 2, 0, 2, h, edge, 0)
    c.shift(0, 0, w, 1, 1)
    return c


def neon(w, h, words, size, k, back="k1", down=False, border=None, seed=5, font="go", bold=0):
    """어두운 판에 불 들어온 유리관 글자"""
    c = Canvas(w, h, back, seed)
    c.edge(0, 0, w, h, "s2", "k0")
    hot = {"p": ("p2", "p0"), "b": ("b5", "b1"), "t": ("t5", "t1"), "o": ("o4", "o0"), "r": ("r4", "r1"), "g": ("g5", "g1"), "v": ("v5", "v1")}
    a, z = hot[k]
    c.text(words, w // 2 + 1, h // 2 + 1, size, z, None, font, down=down, bold=bold)
    c.text(words, w // 2, h // 2, size, a, 255, font, down=down, bold=bold)
    if border:
        q = hot[border][0]
        for x0, y0, x1, y1 in ((4, 3, w - 5, 3), (4, h - 4, w - 5, h - 4), (3, 4, 3, h - 5), (w - 4, 4, w - 4, h - 5)):
            c.line(x0, y0, x1, y1, q, 230)
    return c
