#!/usr/bin/env python3
"""손가락 글씨(김 서린 유리에 쓰는 메뉴 글자) 만들기 — 「직접 그린 한 줄 획 글꼴」.

글자 모양은 고운바탕(한글)·시포리 명조(일본어)의 뼈대(가운데 선)를 따고, 그 위에 손가락 획처럼:
  · 획 순서(위→아래, 왼→오른) · 획 방향(시작점 = 위/왼쪽 끝) · 손 떨림(낮은 주파수 흔들림) · 획 끝 살짝 빠짐
을 입혀 「한 줄로 이어 쓰는 획 목록」으로 저장. 굵기는 그리는 쪽(손가락 너비)이 정하므로 모양은 고급 명조, 느낌은 손글씨.
글꼴 파일이 아니라 문장별 획 데이터(JSON) — 메뉴·제목처럼 정해진 몇 줄만 씀(언어마다 다시 뽑음). OFL 글꼴을 바꾼 결과물이라
이름은 원 글꼴과 다르게(「유리 손글씨」) 부르고 OFL 고지를 크레딧에 남김.

    python3 tools/ui/finger_font.py [출력 json = tools/ui/web/finger_strokes.json]

출력: {문장: {"w": 폭(em), "strokes": [[[x,y],...], ...]}}  좌표 단위 = em(글자 높이 1), y 아래로.
"""
import os, sys, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
FD = os.path.join(ROOT, "game", "assets", "fonts")
KO = os.path.join(FD, "GowunBatang-Regular.ttf"); JA = os.path.join(FD, "ShipporiMincho-Regular-JIS.ttf")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "game", "modules", "story", "ui", "strokes", "finger_strokes.json")
TEXTS = ["맑음, 때때로 비", "晴れ、ときどき雨", "이어 걷기", "처음부터", "장 고르기", "설정", "만든 사람들", "끝내기",
         "계속 걷기", "노트 보기", "사진 보기", "이 장 처음부터", "시작 화면으로",
         # 일본어판 메뉴(UI_TITLE_* 번역과 같은 글자여야 손가락 글씨로 나옴, 아니면 글꼴로 대신 씀)
         "つづきから", "はじめから", "章をえらぶ", "設定", "つくった人", "おわる",
         "つづける", "ノート", "この章をはじめから", "タイトルへ"]
S = 320                     # 글자 그림 크기(px)


def thin(b):
    """Zhang-Suen 세선화(뼈대) — numpy."""
    b = b.copy().astype(np.uint8)
    while True:
        changed = False
        for step in (0, 1):
            P = np.pad(b, 1)
            p2, p3, p4, p5 = P[:-2, 1:-1], P[:-2, 2:], P[1:-1, 2:], P[2:, 2:]
            p6, p7, p8, p9 = P[2:, 1:-1], P[2:, :-2], P[1:-1, :-2], P[:-2, :-2]
            nb = [p2, p3, p4, p5, p6, p7, p8, p9]
            B = sum(x.astype(int) for x in nb)
            A = sum(((nb[i] == 0) & (nb[(i + 1) % 8] == 1)).astype(int) for i in range(8))
            if step == 0: c = (p2 * p4 * p6 == 0) & (p4 * p6 * p8 == 0)
            else: c = (p2 * p4 * p8 == 0) & (p2 * p6 * p8 == 0)
            m = (b == 1) & (B >= 2) & (B <= 6) & (A == 1) & c
            if m.any(): b[m] = 0; changed = True
        if not changed: return b


N8 = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]


def trace(sk):
    """뼈대 화소 → 선 목록(끝점·갈림점 사이 경로)."""
    pts = set(zip(*np.nonzero(sk)))
    deg = {p: sum((p[0] + dy, p[1] + dx) in pts for dy, dx in N8) for p in pts}
    nodes = {p for p, d in deg.items() if d != 2}
    seen = set(); paths = []
    def walk(a, b):
        path = [a, b]; prev, cur = a, b
        while cur not in nodes:
            nxt = [(cur[0] + dy, cur[1] + dx) for dy, dx in N8 if (cur[0] + dy, cur[1] + dx) in pts and (cur[0] + dy, cur[1] + dx) != prev]
            nxt = [q for q in nxt if frozenset((cur, q)) not in seen] or nxt
            if not nxt: break
            q = min(nxt, key=lambda q: abs(q[0] - cur[0]) + abs(q[1] - cur[1]))
            seen.add(frozenset((cur, q))); prev, cur = cur, q; path.append(cur)
            if len(path) > 4000: break
        return path
    for n in nodes:
        for dy, dx in N8:
            q = (n[0] + dy, n[1] + dx)
            if q in pts and frozenset((n, q)) not in seen:
                seen.add(frozenset((n, q))); paths.append(walk(n, q))
    left = pts - {p for path in paths for p in path}          # 고리(ㅇ·ㅁ 같은 닫힌 선)
    while left:
        s = left.pop(); path = [s]; cur = s
        while True:
            nxt = [(cur[0] + dy, cur[1] + dx) for dy, dx in N8 if (cur[0] + dy, cur[1] + dx) in left]
            if not nxt: break
            cur = nxt[0]; left.discard(cur); path.append(cur)
        path.append(s); paths.append(path)
    return paths


def rdp(P, eps):
    P = np.asarray(P, float)
    if len(P) < 3: return P
    a, b = P[0], P[-1]; ab = b - a; L = np.hypot(*ab) + 1e-9
    d = np.abs(ab[0] * (P[:, 1] - a[1]) - ab[1] * (P[:, 0] - a[0])) / L
    i = int(np.argmax(d))
    if d[i] > eps: return np.vstack([rdp(P[:i + 1], eps)[:-1], rdp(P[i:], eps)])
    return np.vstack([a, b])


def chaikin(P, k=2):
    P = np.asarray(P, float)
    for _ in range(k):
        Q = [P[0]]
        for a, b in zip(P[:-1], P[1:]): Q += [0.75 * a + 0.25 * b, 0.25 * a + 0.75 * b]
        Q.append(P[-1]); P = np.array(Q)
    return P


def merge(paths, deg, ang_max=40):
    """갈림점에서 방향이 이어지는 두 선을 한 획으로 붙임(ㅡ 와 ㅣ 가 만나도 끊기지 않게)."""
    paths = [list(p) for p in paths]
    def dirv(p, at_end):
        a, b = (p[-1], p[max(0, len(p) - 8)]) if at_end else (p[0], p[min(len(p) - 1, 7)])
        v = np.array([a[0] - b[0], a[1] - b[1]], float); return v / (np.hypot(*v) + 1e-9)   # 바깥쪽(끝으로 나가는) 방향
    changed = True
    while changed:
        changed = False
        ends = {}
        for i, p in enumerate(paths):
            for e, node in ((0, p[0]), (1, p[-1])):
                if deg.get(node, 0) >= 3: ends.setdefault(node, []).append((i, e))
        for node, lst in ends.items():
            best = None
            for x in range(len(lst)):
                for y in range(x + 1, len(lst)):
                    (i, ei), (j, ej) = lst[x], lst[y]
                    if i == j: continue
                    c = float(np.dot(dirv(paths[i], ei == 1), dirv(paths[j], ej == 1)))   # 마주보면 -1(곧게 이어짐)
                    if c < -math.cos(math.radians(ang_max)) and (best is None or c < best[0]): best = (c, i, ei, j, ej)
            if best:
                _, i, ei, j, ej = best
                a = paths[i] if ei == 1 else paths[i][::-1]; b = paths[j] if ej == 0 else paths[j][::-1]
                paths[i] = a + b[1:]; paths.pop(j); changed = True; break
    return paths


def glyph(ch, seed):
    f = ImageFont.truetype(JA if ord(ch) > 0x3000 and not (0xAC00 <= ord(ch) <= 0xD7A3) else KO, int(S * 0.82))
    im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im)
    d.text((S * 0.08, S * 0.02), ch, font=f, fill=255)
    adv = f.getlength(ch) / S
    im = im.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.2))   # 가는 가로획이 끊기지 않게 살짝 굵힘
    b = (np.asarray(im) > 70).astype(np.uint8)
    if b.sum() == 0: return adv, []
    sk = thin(b)
    pts = set(zip(*np.nonzero(sk)))
    deg = {p: sum((p[0] + dy, p[1] + dx) in pts for dy, dx in N8) for p in pts}
    paths = trace(sk)
    # 잔가지(한쪽 끝이 막다른 짧은 선 — 명조 세리프·삐침 끝)만 버림. 갈림점 사이 짧은 선은 남김
    keep = []
    for p in paths:
        dead = (deg.get(p[0], 0) == 1) != (deg.get(p[-1], 0) == 1)
        if dead and len(p) < S * 0.055: continue
        if len(p) < 3: continue
        keep.append(p)
    paths = merge(keep, deg)
    rng = np.random.default_rng(seed)
    out = []
    for p in paths:
        P = np.array([(x, y) for (y, x) in p], float)
        if (P[0, 1] * 1.4 + P[0, 0]) > (P[-1, 1] * 1.4 + P[-1, 0]) and not np.allclose(P[0], P[-1]): P = P[::-1]
        P = chaikin(rdp(P, 1.6), 3)
        t = np.linspace(0, 1, len(P))[:, None]
        P = P + (np.sin(t * rng.uniform(1.5, 3.5) * math.pi + rng.uniform(0, 6)) * rng.normal(0, 1.6, 2))
        out.append(P / S)
    out.sort(key=lambda P: (round(P[:, 1].min() * 6) / 6 + 0.25 * P[:, 0].min(), P[:, 0].min()))
    return adv, out


def line(text, seed=1):
    x = 0.0; strokes = []
    for i, ch in enumerate(text):
        if ch == " ": x += 0.30; continue
        adv, st = glyph(ch, seed * 100 + i)
        tilt = np.random.default_rng(seed * 31 + i).normal(0, 0.012)       # 글자마다 살짝 위아래
        for P in st: strokes.append([[round(float(px + x - 0.06), 4), round(float(py + tilt), 4)] for px, py in P])
        x += adv * 0.97
    return dict(w=round(x, 3), strokes=strokes)


if __name__ == "__main__":
    data = {t: line(t, k + 1) for k, t in enumerate(TEXTS)}
    json.dump(data, open(OUT, "w"), ensure_ascii=False, separators=(",", ":"))
    print("WROTE", OUT, os.path.getsize(OUT) // 1024, "KB", {t: len(v["strokes"]) for t, v in data.items()})
