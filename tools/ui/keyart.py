"""키 아트: 지학실 창 너머 여우비(天気雨) — 빗방울 맺힌 유리 + 흐린 비탈 마을.

게임 장면 사진이 아직 없어서(언리얼 Content 는 맥에만 있음) 마을을 단순한 면으로 그리고
초점 밖으로 흐림 → 그 위 유리에 빗방울(작은 렌즈: 뒤집힌 풍경)을 얹어 사진처럼 보이게 함.
맥에서 진짜 장면 사진을 찍으면 --bg 로 그 사진을 넣어 같은 유리만 얹을 수 있음.

결정적: 같은 크기·seed → 같은 그림.
    python3 tools/ui/keyart.py OUT.png W H [--seed N] [--horizon 0.42] [--sun 0.2,0.18] [--bg photo.png] [--frame 0.1]
"""
import argparse, math
import numpy as np, cv2

def lerp(a, b, t):
    return a + (b - a) * t

def hexc(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)], np.float32)

def srgb2lin(c): return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def lin2srgb(c):
    c = np.clip(c, 0, None); return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)

def fbm(h, w, rng, octaves=5, base=4):
    out = np.zeros((h, w), np.float32); amp = 1; tot = 0
    for o in range(octaves):
        n = base * 2 ** o
        g = rng.random((n + 1, int(n * w / h) + 2)).astype(np.float32)
        out += amp * cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC); tot += amp; amp *= 0.5
    return out / tot

# ───────────────────────── 마을(흐리게 될 바탕) ─────────────────────────
WALLS = ['#DAD5C8', '#CBC4B2', '#E7E3D9', '#B4B0A4', '#9A978E', '#D8CDB8', '#C3BDB2', '#EDEAE2']
ROOFS = ['#4B5661', '#3F4850', '#5A646C', '#6B4F3F', '#7B4A3A', '#56655B', '#383C41', '#6E6A63', '#4B5661', '#5A646C', '#44505A']

def paint_town(W, H, rng, horizon=0.42, sun=(0.2, 0.18), hill_x=0.78):
    img = np.zeros((H, W, 3), np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    hy = horizon * H
    # 하늘: 위 비구름(회청) → 수평선 밝은 안개, 해 쪽 따뜻하게
    t = np.clip(yy / hy, 0, 1)[..., None]
    top, mid, low = hexc('#7F8E9A'), hexc('#B9C3C8'), hexc('#ECE8DD')
    sky = np.where(t < 0.55, lerp(top, mid, t / 0.55), lerp(mid, low, (t - 0.55) / 0.45))
    sx, sy = sun[0] * W, sun[1] * H
    d = np.sqrt((xx - sx) ** 2 + (yy - sy) ** 2) / W
    sky = sky + (np.exp(-d * 6)[..., None] * hexc('#FFE9C4') * 0.55) + (np.exp(-d * 30)[..., None] * 0.6)
    # 비구름: 오른쪽 위로 어둡게
    cl = fbm(H, W, rng, 5, 3)
    cloud = np.clip((cl - 0.45) * 3, 0, 1) * np.clip(1.2 - yy / hy, 0, 1) * np.clip((xx / W - 0.25) * 1.6, 0, 1)
    sky = lerp(sky, hexc('#5E6870')[None, None], (cloud * 0.6)[..., None])
    img[:] = sky
    # 먼 능선(안개)
    def ridge(base, amp, freq, col, haze, seed_off):
        xs = np.arange(W, dtype=np.float32) / W
        r = np.random.default_rng(seed_off)
        ph = r.random(4) * 6.28
        prof = base + amp * (0.5 * np.sin(xs * freq + ph[0]) + 0.3 * np.sin(xs * freq * 2.3 + ph[1]) + 0.2 * np.sin(xs * freq * 5.1 + ph[2]))
        m = yy > (prof * H)[None, :]
        c = lerp(col, hexc('#D9DDD9'), haze)
        img[m] = c
        return prof
    ridge(horizon - 0.05, 0.03, 5, hexc('#6F8580'), 0.55, 11)
    ridge(horizon - 0.01, 0.04, 3.5, hexc('#4E6657'), 0.35, 12)
    # 신사 숲(오른쪽 언덕) — 짙은 초록 덩어리 + 도리이 작은 주홍
    hill = fbm(H, W, rng, 4, 6)
    hx = (xx / W - hill_x) / 0.30; hyv = (yy - (horizon + 0.02) * H) / (0.16 * H)
    bump = fbm(H, W, rng, 6, 24)
    blob = (hx ** 2 + (hyv + 0.2) ** 2 * 0.7 + (hill - 0.5) * 0.8 + (bump - 0.5) * 0.35) < 1
    tree = lerp(hexc('#26342C'), hexc('#4F6253'), (bump[blob] * 0.6 + hill[blob] * 0.4)[:, None])
    img[blob] = lerp(tree, hexc('#B8C0BC'), 0.18)
    tx, ty = int((hill_x - 0.04) * W), int((horizon + 0.07) * H); s = max(2, W // 900)
    cv2.rectangle(img, (tx - 5 * s, ty - 6 * s), (tx + 5 * s, ty - 5 * s), hexc('#B5452F').tolist(), -1)
    cv2.rectangle(img, (tx - 4 * s, ty - 5 * s), (tx - 3 * s, ty + 3 * s), hexc('#B5452F').tolist(), -1)
    cv2.rectangle(img, (tx + 3 * s, ty - 5 * s), (tx + 4 * s, ty + 3 * s), hexc('#B5452F').tolist(), -1)
    # 비탈 마을: 줄마다 집. 아래로 올수록 크고, 왼쪽 위 → 오른쪽 아래로 내려가는 비탈
    hi = []   # 젖은 지붕 반짝임(나중에 보케)
    rows = 14
    for r in range(rows):
        f = r / (rows - 1)
        y0 = lerp(horizon + 0.035, 1.08, f ** 1.35) * H
        scale = lerp(0.016, 0.105, f ** 1.5) * W
        x = -rng.random() * scale
        while x < W * 1.05:
            # 신사 숲 앞쪽 먼 줄은 비움
            if f < 0.25 and x > (hill_x - 0.23) * W:
                x += scale; continue
            wdt = scale * lerp(0.8, 1.5, rng.random()); hgt = scale * lerp(0.55, 0.9, rng.random())
            slope = (x / W - 0.5) * 0.05 * H * (1 - f)
            yb = y0 + slope + rng.normal(0, scale * 0.08)
            wall = hexc(WALLS[rng.integers(len(WALLS))]) * lerp(0.85, 1.05, rng.random())
            roof = hexc(ROOFS[rng.integers(len(ROOFS))])
            haze = (1 - f) ** 2 * 0.55
            wall = lerp(wall, hexc('#D6DAD6'), haze); roof = lerp(roof, hexc('#C9CFCF'), haze)
            x0, x1, yt = int(x), int(x + wdt), int(yb - hgt)
            cv2.rectangle(img, (x0, yt), (x1, int(yb + scale)), wall.tolist(), -1)
            # 그늘 면(오른쪽)
            side = int(wdt * lerp(0.2, 0.4, rng.random()))
            cv2.rectangle(img, (x1 - side, yt), (x1, int(yb + scale)), (wall * 0.72).tolist(), -1)
            # 창
            nwin = rng.integers(1, 4)
            for k in range(nwin):
                wx = x0 + (k + 0.5) * (wdt - side) / nwin; wy = yt + hgt * lerp(0.25, 0.55, rng.random())
                ww, wh = wdt * 0.12, hgt * 0.22
                lit = rng.random() < 0.08
                c = hexc('#F2D9A0') * 0.95 if lit else lerp(hexc('#2B3238'), hexc('#6C7880'), rng.random() * 0.5)
                c = lerp(c, hexc('#C9CFCF'), haze)
                cv2.rectangle(img, (int(wx - ww / 2), int(wy)), (int(wx + ww / 2), int(wy + wh)), c.tolist(), -1)
            # 지붕(박공 또는 모임지붕 단면)
            ov = wdt * 0.08; rh = hgt * lerp(0.28, 0.45, rng.random())
            kind = rng.random()
            if kind < 0.6:
                pts = np.array([[x0 - ov, yt], [x1 + ov, yt], [x1 - wdt * 0.25, yt - rh], [x0 + wdt * 0.25, yt - rh]], np.int32)
            elif kind < 0.85:
                pts = np.array([[x0 - ov, yt], [x1 + ov, yt], [x0 + wdt * 0.5, yt - rh]], np.int32)
            else:  # 평지붕(아파트·가게)
                pts = np.array([[x0 - ov * 0.3, yt], [x1 + ov * 0.3, yt], [x1 + ov * 0.3, yt - rh * 0.25], [x0 - ov * 0.3, yt - rh * 0.25]], np.int32)
            cv2.fillPoly(img, [pts], roof.tolist())
            # 젖은 지붕 반짝임(해 쪽 면)
            if rng.random() < 0.3:
                hi.append((x0 + wdt * lerp(0.2, 0.6, rng.random()), yt - rh * 0.4, scale * 0.02 + 1, lerp(0.6, 1.6, rng.random()) * (0.4 + f)))
            x += wdt * lerp(0.95, 1.25, rng.random())
    # 전봇대·전선(가까이, 흐려도 실루엣으로 남음)
    for px, lean in ((0.33, 0.004), (0.9, -0.006)):
        X = px * W; top = (horizon - 0.12) * H
        cv2.line(img, (int(X), H), (int(X + lean * W), int(top)), hexc('#3A3D40').tolist(), max(3, W // 260))
        for k in range(3):
            cv2.line(img, (int(X + lean * W - W * 0.02), int(top + k * W * 0.012)), (int(X + lean * W + W * 0.02), int(top + k * W * 0.012)), hexc('#3A3D40').tolist(), max(2, W // 500))
    pts = []
    for k in range(4):
        a = (int(0.33 * W + 0.004 * W - W * 0.018 + k * W * 0.012), int((horizon - 0.12) * H + W * 0.002))
        b = (int(0.9 * W - 0.006 * W - W * 0.018 + k * W * 0.012), int((horizon - 0.12) * H + W * 0.002))
        xs = np.linspace(-0.3, 1.3, 60); ptsl = []
        for t_ in xs:
            X = lerp(a[0], b[0], t_); Y = lerp(a[1], b[1], t_) + math.sin(math.pi * min(max(t_, 0), 1)) * H * 0.03 + (t_ < 0) * t_ * -H * 0.05
            ptsl.append((int(X), int(Y)))
        cv2.polylines(img, [np.array(ptsl, np.int32)], False, hexc('#2E3134').tolist(), max(1, W // 1400), cv2.LINE_AA)
    return np.clip(img, 0, 1.5), hi

def bokeh_kernel(r):
    r = max(1, int(r)); k = np.zeros((2 * r + 1, 2 * r + 1), np.float32)
    cv2.circle(k, (r, r), r, 1.0, -1, cv2.LINE_AA)
    k[r - r // 2:, :] *= 1.0
    return k / k.sum()

def defocus(lin, W, hi, amount=1.0):
    sig = W * 0.0065 * amount
    far = cv2.GaussianBlur(lin, (0, 0), sig)
    # 보케: 반짝임 점을 원판으로
    pts = np.zeros(lin.shape[:2], np.float32)
    for x, y, r, s in hi:
        if 0 <= x < W and 0 <= y < lin.shape[0]:
            pts[int(y), int(x)] += s * 45
    bk = cv2.filter2D(pts, -1, bokeh_kernel(W * 0.007 * amount))
    far = far + bk[..., None] * srgb2lin(hexc('#FFF1D6'))
    return far

# ───────────────────────── 유리 위 빗방울 ─────────────────────────
def rain_glass(bg_blur, bg_sharp, rng, density=1.0, clear=None, scale=None):
    """bg_* : 선형 색 HxWx3. clear = (x0,y0,x1,y1) 비율 — 글자 자리라 큰 방울을 적게."""
    H, W = bg_blur.shape[:2]
    hmap = np.zeros((H, W), np.float32)
    out = bg_blur.copy()
    S = scale if scale else W / 1920
    area = (W * H) / (1920 * 1080 * S * S)   # 화면 넓이(1080p 기준 몇 장)
    # 작은 안개 방울
    n_small = int(9000 * density * area)
    xs = rng.random(n_small) * W; ys = rng.random(n_small) * H
    rs = (rng.power(0.35, n_small) * 2.2 + 0.6) * S
    drops = [(x, y, r, 1.0) for x, y, r in zip(xs, ys, rs)]
    # 큰 방울(일부는 아래로 길쭉 + 흐른 자국)
    n_big = int(650 * density * area)
    trails = []
    for i in range(n_big):
        x, y = rng.random() * W, rng.random() * H
        r = (rng.power(0.28) * 20 + 2.5) * S
        if clear is not None:
            cx0, cy0, cx1, cy1 = clear
            if cx0 * W < x < cx1 * W and cy0 * H < y < cy1 * H and r > 6 * S and rng.random() < 0.8:
                r *= 0.35
        el = 1.0 + (rng.random() < 0.3) * rng.random() * 0.6
        drops.append((x, y, r, el))
        if r > 9 * S and rng.random() < 0.35:
            trails.append((x, y, r))
    # 흐른 자국: 방울 위쪽으로 가는 맑은 띠(작은 방울이 쓸려 나감) + 띠 위 작은 구슬
    trail_mask = np.zeros((H, W), np.float32)
    for x, y, r in trails:
        L = r * lerp(6, 22, rng.random())
        pts = []
        xx = x
        for k in range(30):
            yy = y - L * k / 29; xx += rng.normal(0, r * 0.06)
            pts.append((int(xx), int(yy)))
        cv2.polylines(trail_mask, [np.array(pts, np.int32)], False, 1.0, max(1, int(r * 0.9)), cv2.LINE_AA)
        for k in range(int(L / (r * 1.8))):
            p = pts[rng.integers(len(pts))]
            drops.append((p[0] + rng.normal(0, r * 0.1), p[1], r * lerp(0.15, 0.35, rng.random()), 1.0))
    trail_mask = cv2.GaussianBlur(trail_mask, (0, 0), 1.5 * S)
    # 흐른 자리는 작은 방울이 없어 조금 더 또렷(얇은 물막)
    out = lerp(out, cv2.GaussianBlur(bg_sharp, (0, 0), 3 * S), (trail_mask * 0.5)[..., None])
    # 방울마다: 높이(구면 캡), 굴절(뒤집힌 풍경), 가장자리 어둡게, 하이라이트
    for (x, y, r, el) in sorted(drops, key=lambda d: d[2]):
        if r < 0.5: continue
        rx, ry = r, r * el
        x0, x1 = int(max(0, x - rx - 2)), int(min(W, x + rx + 3)); y0, y1 = int(max(0, y - ry - 2)), int(min(H, y + ry * 1.0 + 3))
        if x1 <= x0 or y1 <= y0: continue
        gy, gx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        dx = (gx - x) / rx; dy = (gy - y) / ry
        # 아래쪽이 무거운 물방울(아래 반은 더 둥글고 위는 살짝 뾰족)
        dy = np.where(dy < 0, dy * 1.12, dy)
        th = np.arctan2(dy, dx); ph = (x * 0.731 + y * 0.317) % 6.283
        pert = 1 + 0.05 * np.cos(2 * th + ph) + 0.035 * np.cos(3 * th + ph * 1.7) + 0.015 * np.cos(5 * th - ph)
        d2 = (dx * dx + dy * dy) / (pert * pert)
        m = np.clip((1 - d2) * r * 0.8, 0, 1)   # 안티에일리어스 마스크
        if m.max() <= 0: continue
        h = np.sqrt(np.clip(1 - d2, 0, 1))
        # 굴절: 방울 = 작은 렌즈 → 넓은 화각을 뒤집어 보여 줌
        mag = lerp(6.0, 12.0, min(1, r / (18 * S)))
        sx = np.clip(x - dx * rx * mag, 0, W - 1).astype(np.int32)
        sy = np.clip(y - dy * ry * mag * 0.9 - H * 0.10, 0, H - 1).astype(np.int32)
        src = bg_sharp if r > 3 * S else bg_blur
        refr = src[sy, sx]
        # 가장자리 어둡게(전반사) + 위쪽 밝은 테
        edge = np.clip(1 - h, 0, 1) ** 2
        col = refr * (1 - 0.75 * edge[..., None]) + 0.02
        # 하이라이트(왼쪽 위, 해 방향)
        hl = np.exp(-(((dx + 0.35) ** 2 + (dy + 0.45) ** 2) / 0.02)) * 1.6
        hl2 = np.exp(-(((dx - 0.25) ** 2 + (dy - 0.55) ** 2) / 0.05)) * 0.25  # 아래 반사광(캐스틱)
        col = col + (hl + hl2)[..., None] * (0.8 if r > 2 * S else 0.3)
        # 그림자 띠(방울 아래 오른쪽에 어두운 반달 — 유리 너머 빛 굴절)
        mm = m[..., None]
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - mm) + col * mm
        hmap[y0:y1, x0:x1] = np.maximum(hmap[y0:y1, x0:x1], h * m)
    return out

def window_frame(lin, rng, frame):
    """학교 알루미늄 새시 세로대 하나(frame = x 비율, 0 이면 없음)."""
    if not frame: return lin
    H, W = lin.shape[:2]
    X = int(frame * W); w = int(W * 0.028)
    yy = np.arange(H, dtype=np.float32)
    bar = np.zeros((H, w, 3), np.float32)
    prof = np.linspace(0, 1, w)
    shade = 0.10 + 0.25 * np.exp(-((prof - 0.25) ** 2) / 0.01) + 0.05 * prof
    bar[:] = (shade[None, :, None] * srgb2lin(hexc('#B8BDC0'))) 
    bar *= (0.75 + 0.25 * (1 - yy / H))[:, None, None]
    out = lin.copy()
    x0 = max(0, X - w // 2); x1 = min(W, x0 + w)
    out[:, x0:x1] = bar[:, :x1 - x0]
    # 고무 패킹(어두운 선)
    out[:, max(0, x1):min(W, x1 + max(2, w // 10))] *= 0.25
    return out

def grade(lin, rng, grain=0.024, vignette=0.35, warm=0.04):
    H, W = lin.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    v = 1 - vignette * (((xx / W - 0.5) ** 2 + (yy / H - 0.5) ** 2) * 2) ** 1.2
    lin = lin * v[..., None]
    # 필름풍 톤: 그늘 살짝 청록, 밝은 곳 살짝 노랑, 어깨 부드럽게
    lin = lin * 1.12
    lin = lin / (1 + lin * 0.30)
    s = lin2srgb(lin)
    s = s + np.array([warm * 0.5, warm * 0.2, -warm], np.float32) * s - np.array([0.01, -0.005, -0.012], np.float32) * (1 - s)
    s = 0.035 + s * 0.95   # 검정 들뜸(필름)
    g = rng.normal(0, 1, (H, W)).astype(np.float32)
    g = cv2.GaussianBlur(g, (0, 0), 0.6) * grain
    s = s + g[..., None] * (0.5 + 0.5 * (1 - np.abs(s - 0.5) * 2))
    return np.clip(s, 0, 1)

def render(W, H, seed=7, horizon=0.42, sun=(0.2, 0.18), bg=None, frame=0.0, density=1.0, clear=None, defocus_amt=1.0, cx=0.5, cy=0.5, hill=0.78):
    """마을은 늘 16:9 캔버스(출력을 덮는 크기)에 그리고 (cx, cy) 를 중심으로 잘라 냄
    → 세로·아주 넓은 그림도 집 크기·흐림이 같은 비율. horizon·sun 은 캔버스 기준."""
    rng = np.random.default_rng(seed)
    if W / H > 16 / 9: Wc, Hc = W, int(round(W * 9 / 16))
    else: Wc, Hc = int(round(H * 16 / 9)), H
    ox = int(round((Wc - W) * cx)); oy = int(round((Hc - H) * cy))
    if bg:
        im = cv2.imread(bg, cv2.IMREAD_COLOR)[..., ::-1].astype(np.float32) / 255
        h, w = im.shape[:2]; a = Wc / Hc
        if w / h > a: nw = int(h * a); im = im[:, (w - nw) // 2:(w - nw) // 2 + nw]
        else: nh = int(w / a); im = im[(h - nh) // 2:(h - nh) // 2 + nh]
        lin = srgb2lin(cv2.resize(im, (Wc, Hc), interpolation=cv2.INTER_AREA)); hi = []
    else:
        s, hi = paint_town(Wc, Hc, rng, horizon, sun, hill); lin = srgb2lin(np.clip(s, 0, 1)) * (1 + np.clip(s - 1, 0, None))
    sharp = cv2.GaussianBlur(lin, (0, 0), Wc * 0.0045)
    blur = defocus(lin, Wc, hi, defocus_amt)
    sharp = sharp[oy:oy + H, ox:ox + W]; blur = blur[oy:oy + H, ox:ox + W]
    out = rain_glass(blur, sharp, rng, density, clear, scale=Hc / 1080)
    out = window_frame(out, rng, frame)
    return grade(out, rng)

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('out'); ap.add_argument('W', type=int); ap.add_argument('H', type=int)
    ap.add_argument('--seed', type=int, default=7); ap.add_argument('--horizon', type=float, default=0.42)
    ap.add_argument('--sun', default='0.2,0.18'); ap.add_argument('--bg'); ap.add_argument('--frame', type=float, default=0)
    ap.add_argument('--density', type=float, default=1.0); ap.add_argument('--clear', default=None)
    a = ap.parse_args()
    img = render(a.W, a.H, a.seed, a.horizon, tuple(map(float, a.sun.split(','))), a.bg, a.frame, a.density,
                 tuple(map(float, a.clear.split(','))) if a.clear else None)
    cv2.imwrite(a.out, (img[..., ::-1] * 255 + 0.5).astype(np.uint8))
    print('WROTE', a.out)
