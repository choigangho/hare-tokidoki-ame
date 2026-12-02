# 손으로 고른 색 + 코드로 만든 무늬(이음매 없음) 재질 굽기. 사진 재질을 대신하는 D 재질.
#   python3 tools/style/bake_proc.py [이름 ...]      # 없으면 전부 → assets/textures/gen/p_<이름>_{Color,NormalGL}.png, _ORM.jpg
# 원칙: 무늬는 조용하게(가까이서만 보이는 결), 색은 재질마다 손으로 정함. 집마다 다른 색은 정점 색(HUE)으로 곱하므로
#       칠하는 면(회벽·판벽·함석 등)은 밝은 무채색에 가깝게 굽는다. 돌·기와·녹은 제 색으로 굽는다.
# 한 장이 덮는 길이(m)는 StyleC.PBR 의 셋째 칸과 같아야 함 → 아래 SIZE 를 StyleC 가 읽지는 않으니 함께 고칠 것.
import os, sys, math, numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/gen")
N = 1024
fy = np.fft.fftfreq(N)[:, None]; fx = np.fft.fftfreq(N)[None, :]
YY, XX = np.mgrid[0:N, 0:N].astype(np.float32)


def noise(lo, hi, seed, beta=1.0, ax=1.0, ay=1.0):
    """lo~hi 주기 대역 잡음 0..1. ax>1 이면 가로로 촘촘(세로 결), ay>1 이면 세로로 촘촘(가로 결)."""
    r = np.random.default_rng(seed)
    w = np.fft.fft2(r.standard_normal((N, N)))
    F = np.sqrt((fx * ax) ** 2 + (fy * ay) ** 2) * N
    f = np.where((F >= lo) & (F <= hi), 1.0 / np.maximum(F, 1) ** beta, 0.0)
    a = np.real(np.fft.ifft2(w * f)).astype(np.float32)
    a -= a.min(); return a / (a.max() + 1e-9)


def blur(a, px):
    g = np.exp(-((fx * N) ** 2 + (fy * N) ** 2) * (math.pi * px / N) ** 2 * 2)
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g)).astype(np.float32)


def sat(x): return np.clip(x, 0, 1)
def ss(a, b, x): t = sat((x - a) / (b - a)); return t * t * (3 - 2 * t)
def rgb(c): return np.array(c, np.float32)


def grid(rows, cols, gap, stagger=0.5, jitter_w=0.0, seed=0, rowh=None):
    """줄쌓기 배치(감아 돌기). 돌려줌: 가장자리까지 거리(px), 돌 번호, 줄 번호, 줄 안 위치 u(0..1), v(0..1)."""
    r = np.random.default_rng(seed)
    rh = N / rows
    row = (YY // rh).astype(int); v = (YY - row * rh) / rh
    ID = np.zeros((N, N), int); E = np.zeros((N, N), np.float32); U = np.zeros((N, N), np.float32)
    for i in range(rows):
        m = row == i
        if jitter_w > 0:    # 줄마다 돌 길이 들쭉날쭉: 끊는 점을 정해 감아 돌기
            cuts = np.cumsum(r.uniform(1 - jitter_w, 1 + jitter_w, cols)); cuts = cuts / cuts[-1] * N
            off = r.uniform(0, N)
            x = (XX[m] + off) % N
            k = np.searchsorted(cuts, x, side="right"); k = np.minimum(k, cols - 1)
            a = np.where(k > 0, cuts[np.maximum(k - 1, 0)], 0.0); b = cuts[k]
        else:
            cw = N / cols; off = (i % 2) * stagger * cw
            x = (XX[m] + off) % N; k = (x // cw).astype(int); a = k * cw; b = a + cw
        ex = np.minimum(x - a, b - x); ey = np.minimum(v[m], 1 - v[m]) * rh
        E[m] = np.minimum(ex, ey) - gap / 2; ID[m] = i * 1000 + k; U[m] = (x - a) / (b - a)
    return E, ID, row, U, v


def vor(n, seed, sx=1.0, sy=1.0):
    """감아 도는 보로노이: d1, d2(px), 칸 번호. sx·sy 로 칸을 늘임."""
    r = np.random.default_rng(seed)
    P = []
    while len(P) < n:   # 너무 가까운 점은 버림(가는 조각 방지)
        q = r.uniform(0, N, 2)
        if all(min(abs(q[0] - p[0]), N - abs(q[0] - p[0])) ** 2 + min(abs(q[1] - p[1]), N - abs(q[1] - p[1])) ** 2 > (0.55 * N / math.sqrt(n)) ** 2 for p in P): P.append(q)
    d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy(); ID = np.zeros((N, N), int)
    for i, (px, py) in enumerate(P):
        dx = np.abs(XX - px); dx = np.minimum(dx, N - dx) / sx
        dy = np.abs(YY - py); dy = np.minimum(dy, N - dy) / sy
        d = np.sqrt(dx * dx + dy * dy)
        m = d < d1
        d2 = np.where(m, d1, np.minimum(d2, d)); ID = np.where(m, i, ID); d1 = np.where(m, d, d1)
    return d1, d2, ID


def per_id(ID, seed, lo, hi):
    r = np.random.default_rng(seed); u = np.unique(ID)
    lut = dict(zip(u, r.uniform(lo, hi, len(u))))
    return np.vectorize(lut.get, otypes=[np.float32])(ID)


def cracks(n, seed, length=300, wob=0.06, a0=None, turn=0.015):
    """잔금: 마구 걷기 선 n 줄 → 0..1 가림."""
    r = np.random.default_rng(seed); m = np.zeros((N, N), np.float32)
    for _ in range(n):
        x, y = r.uniform(0, N, 2); a = r.uniform(0, 2 * math.pi) if a0 is None else a0 + r.normal(0, 0.15)
        for _ in range(int(r.uniform(0.4, 1.0) * length)):
            a += r.normal(0, wob); x = (x + math.cos(a)) % N; y = (y + math.sin(a)) % N
            m[int(y), int(x)] = 1
            if r.random() < turn: a += r.choice([-1, 1]) * r.uniform(0.3, 0.9)
    return sat(blur(m, 0.7) * 3)


def normal_from(h, s):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(name, col, h, rough, metal=0.0, ns=4.0, ao_k=6.0):
    os.makedirs(OUT, exist_ok=True)
    h = h.astype(np.float32)
    ao = sat(1 - np.maximum(blur(h, 6) - h, 0) * ao_k)
    Image.fromarray((sat(col) * 255).astype(np.uint8)).save(f"{OUT}/p_{name}_Color.png")
    Image.fromarray(normal_from(h, ns)).save(f"{OUT}/p_{name}_NormalGL.png")
    metal = np.broadcast_to(np.float32(metal), h.shape) if np.isscalar(metal) else metal
    orm = np.dstack([sat(ao), sat(np.broadcast_to(rough, h.shape)), sat(metal)])
    Image.fromarray((orm * 255).astype(np.uint8)).save(f"{OUT}/p_{name}_ORM.jpg", quality=92)
    print("p_" + name)


def shade(c, k): return c[None, None, :] * k[..., None]


R = {}
def mat(f): R[f.__name__] = f; return f


# ================================================================== 벽: 칠하는 면(밝은 무채색, 집마다 정점 색을 곱함)
@mat
def mortar_spray():      # 리신 뿜칠 모르타르(1 m): 고운 오돌토돌 + 큰 얼룩 약간
    g = noise(250, 512, 1, 0.2); m = noise(3, 20, 2, 1.2)
    h = g * 0.8 + m * 0.3
    k = 0.86 + 0.06 * g + 0.05 * (m - 0.5)
    save("mortar_spray", shade(rgb((0.95, 0.94, 0.91)), k), h, 0.92, ns=3.0)

@mat
def mortar_trowel():     # 흙손 자국(2 m): 부채꼴로 겹친 얇은 결
    r = np.random.default_rng(3); h = np.zeros((N, N), np.float32)
    for _ in range(420):
        cx, cy = r.uniform(0, N, 2); rad = r.uniform(40, 110); a0 = r.uniform(0, 2 * math.pi)
        d = np.sqrt(((XX - cx + N / 2) % N - N / 2) ** 2 + ((YY - cy + N / 2) % N - N / 2) ** 2)
        ring = np.exp(-((d - rad) / 7.0) ** 2) * (d < rad + 8)
        ang = (np.arctan2(((YY - cy + N / 2) % N - N / 2), ((XX - cx + N / 2) % N - N / 2)) - a0) % (2 * math.pi)
        h += ring * (ang < r.uniform(0.8, 1.6)) * r.uniform(0.15, 0.45)
    h = sat(h * 0.6) + noise(200, 512, 4, 0.3) * 0.25
    k = 0.88 + 0.05 * noise(2, 12, 5) - 0.015 * sat(h)
    save("mortar_trowel", shade(rgb((0.94, 0.93, 0.90)), k), h, 0.88, ns=1.0)

@mat
def mortar_old():        # 낡은 모르타르(2 m): 옅은 짧은 금(노멀 위주) + 다시 바른 자리 + 창 아래 빗물 줄 + 아래 흙튀김
    g = noise(200, 512, 6, 0.3); m = noise(2, 10, 7, 1.3)
    c = cracks(7, 8, 200)                                         # 금은 적고 짧게, 색은 바탕보다 조금만 어둡게
    pt = ss(0.55, 0.80, noise(4, 14, 9, 1.0))     # 다시 바른 자리(가장자리 부드럽게)
    rain = noise(25, 160, 10, 0.8, ax=1.0, ay=25.0) * noise(2, 8, 11, 1.2)   # 세로 빗물 줄
    rs = sat((rain - 0.32) * 2.5)
    dirt = ss(0.80, 1.0, YY / N) * (0.6 + 0.4 * noise(20, 200, 12, 0.6))    # 아래 흙튀김(2 m 판 아래쪽)
    h = g * 0.5 - c * 0.15 + pt * 0.04
    k = 0.84 + 0.04 * g + 0.04 * (m - 0.5) - 0.06 * c + 0.012 * pt - 0.08 * rs - 0.08 * dirt
    save("mortar_old", shade(rgb((0.93, 0.91, 0.87)), k), h, 0.93, ns=2.5, ao_k=0.8)

@mat
def plaster_smooth():    # 회반죽(しっくい, 2 m): 거의 매끈, 아주 큰 얼룩만
    m = noise(2, 8, 10, 1.4); g = noise(150, 512, 11, 0.4)
    save("plaster_smooth", shade(rgb((0.97, 0.96, 0.93)), 0.92 + 0.05 * (m - 0.5) + 0.02 * g), g * 0.2, 0.75, ns=1.5)

@mat
def wood_lap():          # ペンキ塗り下見板(1.82 m): 가로 판 10장(18 cm) 아래 겹침 그늘 + 押縁 2줄 + 칠 바램. 색은 정점 색
    E, ID, row, U, v = grid(10, 1, 0, seed=12)
    grain = noise(30, 400, 13, 0.6, ax=0.08, ay=1.0)
    sh = 1 - 0.6 * ss(0.82, 1.0, v)            # 아래 겹침 그늘
    tone = per_id(ID, 14, 0.92, 1.05)
    bx = np.minimum(np.abs(XX - N * 0.25), np.abs(XX - N * 0.75)); bat = 1 - ss(11, 14, bx)
    peel = sat((noise(3, 30, 15, 1.1) - 0.72) * 5) * sat((noise(40, 200, 17, 0.5) - 0.3) * 3) * (1 - bat)                # 칠 벗겨져 회색 나무가 드러남
    weather = noise(2, 10, 16, 1.2)
    h = ((1 - v) * 0.5 + grain * 0.12) * (1 - bat) + bat * 1.0 - peel * 0.05
    k = (0.74 + 0.18 * grain) * np.where(bat > 0.5, 1.03, sh * tone * np.where(bx < 30, ss(14, 22, bx) * 0.25 + 0.75, 1.0)) * (0.92 + 0.1 * weather)
    col = shade(rgb((0.96, 0.92, 0.86)), k)
    save("wood_lap", col, h, 0.85, ns=6.0, ao_k=1.5)

@mat
def wood_vertical():     # 縦板張り(2 m): 세로 판 18 cm + 덧대 쫄대
    E, ID, row, U, v = grid(1, 11, 0, seed=15)
    grain = noise(30, 400, 16, 0.6, ax=1.0, ay=0.08)
    gap = 1 - 0.8 * (1 - ss(0, 4, np.minimum(U, 1 - U) * N / 11))
    bat = ss(0.42, 0.45, np.abs(U - 0.0) % 1) * 0  # 쫄대는 형상으로(dress)
    tone = per_id(ID, 17, 0.88, 1.08)
    k = (0.68 + 0.26 * grain) * gap * tone
    save("wood_vertical", shade(rgb((0.98, 0.93, 0.86)), k), gap * 0.7 + grain * 0.15, 0.86, ns=5.0)

@mat
def wood_grey():         # 비바람에 바랜 회색 판(2 m, 가로 13장): 갈라짐·옹이
    E, ID, row, U, v = grid(13, 1, 0, seed=18)
    grain = noise(40, 512, 19, 0.5, ax=0.05, ay=1.0)
    c = cracks(25, 20, 160, 0.02, a0=0.0, turn=0.0)
    knot = ss(0.86, 0.9, noise(6, 20, 21, 1.0))
    edge = 1 - 0.6 * (1 - ss(0, 3, np.minimum(v, 1 - v) * N / 13))
    tone = per_id(ID, 22, 0.85, 1.1)
    k = (0.55 + 0.35 * grain - 0.3 * c - 0.25 * knot) * edge * tone
    save("wood_grey", shade(rgb((0.72, 0.70, 0.66)), k), grain * 0.3 + edge * 0.5 - c * 0.4, 0.9, ns=5.0)

@mat
def yakisugi():          # 焼杉(2 m, 세로 11장): 검게 탄 결 + 악어가죽 갈라짐
    E, ID, row, U, v = grid(1, 11, 0, seed=23)
    d1, d2, _ = vor(900, 24, sx=1.0, sy=2.2)
    cr = 1 - ss(0, 2.5, d2 - d1)
    gap = 1 - 0.85 * (1 - ss(0, 3, np.minimum(U, 1 - U) * N / 11))
    k = (0.11 + 0.05 * noise(100, 400, 25, 0.5, ay=0.1) - 0.06 * cr) * gap
    col = shade(rgb((1.0, 0.95, 0.9)), k)
    save("yakisugi", col, gap * 0.6 + (1 - cr) * 0.3, 0.95 - 0.15 * (1 - cr), ns=6.0)

@mat
def siding_stone():      # 窯業系 사이딩 돌무늬(1.82 m): 작은 돌판(15 cm 줄) 대비 약하게 + 455 mm 판 이음 + 세로 실링 줄(1.82 m마다)
    E, ID, row, U, v = grid(12, 6, 3, jitter_w=0.4, seed=26)
    bump = noise(60, 300, 27, 0.6); tone = per_id(ID, 28, 0.95, 1.03)
    j = ss(0, 3, E)
    pj = np.abs(((YY / N * 4) % 1.0) - 0.5) * 2                     # 455 mm 판 이음: 1 = 이음 자리
    pjl = ss(0.985, 1.0, pj)
    cx = np.minimum(XX, N - XX); caulk = 1 - ss(3, 5, cx)            # 세로 실링(고무) 줄 약 1 cm
    h = j * (0.4 + 0.3 * bump) * (1 - 0.6 * pjl) * (1 - caulk) + caulk * 0.25
    k = (0.82 + 0.08 * bump) * tone * (0.93 + 0.07 * j) * (1 - 0.15 * pjl)
    col = shade(rgb((0.92, 0.88, 0.80)), k)
    col = col * (1 - caulk[..., None]) + rgb((0.62, 0.61, 0.58)) * caulk[..., None]
    save("siding_stone", col, h, 0.85, ns=2.5, ao_k=1.2)

@mat
def siding_brick():      # 窯業系 사이딩 벽돌무늬(2 m)
    E, ID, row, U, v = grid(26, 9, 5, seed=29)
    bump = noise(80, 400, 30, 0.5); tone = per_id(ID, 31, 0.78, 1.1)
    j = ss(0, 2.5, E)
    k = np.where(j > 0.5, (0.72 + 0.2 * bump) * tone, 0.85)
    col = shade(rgb((0.80, 0.55, 0.42)), k) * j[..., None] + rgb((0.80, 0.78, 0.74)) * (1 - j[..., None])
    save("siding_brick", col, j * (0.6 + 0.2 * bump), 0.85, ns=5.0)

@mat
def siding_rib():        # 갈바 각골 금속 사이딩(1 m): 세로 골 25 mm 간격
    p = (XX / N * 40) % 1
    h = ss(0.0, 0.15, p) * (1 - ss(0.35, 0.5, p))
    k = 0.86 + 0.08 * h + 0.03 * noise(2, 12, 32)
    save("siding_rib", shade(rgb((0.93, 0.93, 0.93)), k), h, 0.45, metal=0.55, ns=8.0)

@mat
def tin_wave():          # 함석 波板(1 m): 76 mm 골 → 13골, 못 줄
    p = XX / N * 13 * 2 * math.pi
    h = 0.5 + 0.5 * np.cos(p)
    nail = np.zeros((N, N), np.float32)
    for yy in (0.25, 0.75):
        for i in range(13):
            d = np.hypot(XX - (i + 0.0) * N / 13, YY - yy * N); nail += np.exp(-(d / 3) ** 2)
    k = 0.80 + 0.12 * h + 0.03 * noise(2, 10, 33) - 0.2 * nail
    save("tin_wave", shade(rgb((0.95, 0.95, 0.95)), k), h - nail * 0.3, 0.5, metal=0.4, ns=10.0)

@mat
def tin_rust():          # 녹슨 함석(2 m, 26골): 못 자국에서 흘러내린 녹 줄 + 녹 얼룩
    p = XX / N * 26 * 2 * math.pi
    h = 0.5 + 0.5 * np.cos(p)
    streak = noise(1, 40, 34, 0.8, ax=1.0, ay=0.06)
    rmask = sat((streak - 0.5) * 2.5) * (0.3 + 0.7 * noise(2, 8, 35)) * (0.5 + 0.5 * (1 - YY / N)) + 0.5 * ss(0.72, 0.8, noise(4, 20, 36, 1.0))
    rmask = sat(rmask)
    paint = rgb((0.55, 0.60, 0.62)) * (0.85 + 0.12 * h)[..., None]
    rust = rgb((0.40, 0.25, 0.15)) * (0.7 + 0.5 * noise(100, 400, 37, 0.5))[..., None]
    col = paint * (1 - rmask[..., None]) + rust * rmask[..., None]
    save("tin_rust", col, h + rmask * 0.1, 0.55 + 0.35 * rmask, metal=0.4 * (1 - rmask), ns=10.0)

@mat
def tile_mosaic():       # 二丁掛 타일(1 m): 45×95 mm, 줄눈 5 mm. 줄마다 엇갈림, 장마다 색 차
    E, ID, row, U, v = grid(20, 10, 7, seed=38)
    tone = per_id(ID, 39, 0.85, 1.12); j = ss(0, 2.0, E)
    glaze = noise(100, 500, 40, 0.4)
    col = shade(rgb((0.84, 0.80, 0.72)), tone * (0.9 + 0.1 * glaze)) * j[..., None] + rgb((0.62, 0.60, 0.56)) * (1 - j[..., None])
    save("tile_mosaic", col, j * 0.7, 0.35 + 0.5 * (1 - j), ns=4.0)

@mat
def tile_square():       # 흰 100 mm 정사각 타일(1 m)
    E, ID, row, U, v = grid(10, 10, 6, stagger=0.0, seed=41)
    tone = per_id(ID, 42, 0.95, 1.03); j = ss(0, 2.0, E)
    col = shade(rgb((0.93, 0.93, 0.91)), tone) * j[..., None] + rgb((0.70, 0.69, 0.66)) * (1 - j[..., None])
    save("tile_square", col, j * 0.6, 0.2 + 0.7 * (1 - j), ns=4.0)

@mat
def conc_form():         # 打ち放し(3.6 m): 900×1800 판 4×2, 판 이음, 세퍼 구멍, 판마다 톤 차
    E, ID, row, U, v = grid(2, 4, 3, stagger=0.0, seed=43)
    tone = per_id(ID, 44, 0.92, 1.06)
    g = noise(150, 512, 45, 0.3); m = noise(2, 10, 46, 1.2)
    holes = np.zeros((N, N), np.float32)
    for i in range(8):
        for j_ in range(4):
            d = np.hypot(XX - (i + 0.5) * N / 8, YY - (j_ + 0.5) * N / 4); holes += 1 - ss(5, 8, d)
    seam = 1 - ss(0, 2, E + 1.5)
    k = (0.80 + 0.08 * g + 0.06 * (m - 0.5)) * tone - 0.35 * holes - 0.12 * seam
    save("conc_form", shade(rgb((0.80, 0.80, 0.78)), k), g * 0.3 - holes * 0.6 - seam * 0.3, 0.82, ns=3.0)

@mat
def conc_rough():        # 거친 콘크리트(2 m): 기포 구멍 + 얼룩. 옹벽·담·기초
    g = noise(150, 512, 47, 0.3); m = noise(2, 12, 48, 1.2)
    pits = np.random.default_rng(49).random((N, N)) < 0.0012
    pits = sat(blur(pits.astype(np.float32), 0.7) * 5)
    k = 0.78 + 0.07 * g + 0.10 * (m - 0.5) - 0.15 * pits
    save("conc_rough", shade(rgb((0.78, 0.78, 0.75)), k), g * 0.4 - pits * 0.8, 0.9, ns=3.0)

@mat
def block_cmu():         # 콘크리트 블록 담(2 m): 390×190 + 줄눈 10 mm → 5×10
    E, ID, row, U, v = grid(10, 5, 5, seed=50)
    g = noise(150, 512, 51, 0.3); tone = per_id(ID, 52, 0.88, 1.08); j = ss(0, 2.5, E)
    chip = ss(0.8, 0.85, noise(20, 80, 53)) * (1 - ss(2, 10, E))
    k = (0.74 + 0.1 * g) * tone * (0.6 + 0.4 * j) - 0.15 * chip
    save("block_cmu", shade(rgb((0.80, 0.79, 0.76)), k), j * 0.6 + g * 0.2 - chip * 0.4, 0.9, ns=4.0)

@mat
def shutter():           # 셔터(1 m): 가로 살 75 mm
    v = (YY / N * 13.33) % 1
    h = np.sin(v * math.pi) ** 0.5
    k = 0.75 + 0.2 * h + 0.03 * noise(2, 12, 54)
    save("shutter", shade(rgb((0.86, 0.86, 0.84)), k), h, 0.45, metal=0.5, ns=6.0)

@mat
def paint_metal():       # 칠한 쇠(1 m): 붓자국 + 벗겨져 녹 보이는 점
    g = noise(60, 400, 55, 0.5, ax=0.3)
    peel = ss(0.78, 0.8, noise(8, 60, 56, 0.8))
    paint = rgb((0.92, 0.92, 0.90)) * (0.85 + 0.1 * g)[..., None]
    rust = rgb((0.42, 0.25, 0.15)) * (0.7 + 0.4 * noise(150, 500, 57))[..., None]
    col = paint * (1 - peel[..., None]) + rust * peel[..., None]
    save("paint_metal", col, g * 0.2 - peel * 0.3, 0.5 + 0.4 * peel, metal=0.2, ns=3.0)


# ================================================================== 돌·축대(제 색)
@mat
def stone_kenchi():      # 間知石 쌓기(2 m): 볼록한 사각 돌 + 깊은 줄눈, 이끼 낀 아래쪽
    E, ID, row, U, v = grid(6, 5, 10, jitter_w=0.45, seed=60)
    pil = sat(E / 40) ** 0.5
    bump = noise(20, 200, 61, 0.8)
    tone = per_id(ID, 62, 0.8, 1.12)
    moss = ss(0.55, 0.8, noise(3, 20, 63, 1.0)) * (1 - pil * 0.6)
    j = ss(0, 4, E)
    base = rgb((0.66, 0.64, 0.60)) * ((0.75 + 0.25 * bump) * tone)[..., None]
    col = base * (1 - moss[..., None] * 0.6) + rgb((0.30, 0.34, 0.22)) * (moss[..., None] * 0.6)
    col = col * (0.5 + 0.5 * j)[..., None]
    save("stone_kenchi", col, pil * 0.8 + bump * 0.25, 0.85, ns=6.0, ao_k=4)

@mat
def stone_rubble():      # 野面積み(2 m): 둥근 막돌(보로노이) + 흙 줄눈
    d1, d2, ID = vor(70, 64)
    e = d2 - d1
    pil = sat(e / 30) ** 0.6
    bump = noise(20, 250, 65, 0.8)
    tone = per_id(ID, 66, 0.75, 1.15)
    hue = per_id(ID, 67, -0.04, 0.04)
    j = ss(1, 5, e)
    base = np.stack([0.62 + hue, 0.60 + hue * 0.5, 0.55 - hue], -1) * ((0.7 + 0.3 * bump) * tone)[..., None]
    soil = rgb((0.26, 0.23, 0.18))
    col = base * j[..., None] + soil * (1 - j[..., None])
    save("stone_rubble", col, pil * 0.9 + bump * 0.2, 0.88, ns=7.0, ao_k=4)

@mat
def stone_ashlar():      # 切石積み 화강암(2 m): 600×300 + 가는 줄눈, 점박이
    E, ID, row, U, v = grid(7, 3, 4, jitter_w=0.2, seed=68)
    sp = noise(300, 512, 69, 0.1); sp2 = (np.random.default_rng(70).random((N, N)) < 0.04).astype(np.float32)
    tone = per_id(ID, 71, 0.88, 1.08); j = ss(0, 2.5, E)
    k = (0.62 + 0.18 * sp - 0.25 * sp2) * tone
    col = shade(rgb((0.80, 0.78, 0.75)), k) * j[..., None] + rgb((0.45, 0.44, 0.41)) * (1 - j[..., None])
    save("stone_ashlar", col, j * 0.7 + sp * 0.1, 0.75, ns=4.0)

@mat
def granite_tread():     # 계단 디딤돌 화강암(1 m): 점박이 + 가운데 닳아 매끈·밝음(상자 UV라 무늬로는 고르게)
    sp = noise(300, 512, 72, 0.1); sp2 = (np.random.default_rng(73).random((N, N)) < 0.05).astype(np.float32)
    m = noise(2, 10, 74, 1.2)
    k = 0.60 + 0.2 * sp - 0.25 * sp2 + 0.08 * (m - 0.5)
    save("granite_tread", shade(rgb((0.80, 0.78, 0.74)), k), sp * 0.2, 0.7, ns=2.0)

@mat
def stone_riser():       # 계단 챌판: 어둡고 이끼·물때
    g = noise(60, 400, 75, 0.5); moss = ss(0.5, 0.75, noise(4, 30, 76))
    streak = noise(1, 30, 77, 0.8, ay=0.06)
    base = rgb((0.50, 0.49, 0.46)) * (0.75 + 0.25 * g - 0.15 * streak)[..., None]
    col = base * (1 - 0.5 * moss[..., None]) + rgb((0.26, 0.31, 0.19)) * (0.5 * moss[..., None])
    save("stone_riser", col, g * 0.4, 0.9, ns=3.0)


# ================================================================== 지붕(제 색에 가깝게, 정점 색으로 약간)
@mat
def kawara_ibushi():     # いぶし J형 기와(2 m): 8줄, 줄마다 7물결, 줄 아래 겹침 그늘, 은회색 광
    rows = 8; cols = 7
    v = (YY / N * rows) % 1; row = (YY / N * rows).astype(int)
    u = (XX / N * cols + (row % 2) * 0.0) % 1
    wave = np.cos(u * 2 * math.pi) * 0.5 + 0.5
    h = wave * 0.8 + (1 - v) * 0.3
    sh = 1 - 0.6 * ss(0.88, 1.0, v)
    tone = per_id(row * 100 + (XX / N * cols).astype(int), 78, 0.85, 1.1)
    k = (0.40 + 0.22 * wave) * sh * tone
    save("kawara_ibushi", shade(rgb((0.72, 0.74, 0.78)), k), h, 0.45, metal=0.15, ns=8.0)

@mat
def kawara_glaze():      # 釉薬 기와(2 m): 같은 모양, 매끈·광택, 밝은 바탕(정점 색으로 갈색·청색)
    rows = 8; cols = 7
    v = (YY / N * rows) % 1; row = (YY / N * rows).astype(int); u = (XX / N * cols) % 1
    wave = np.cos(u * 2 * math.pi) * 0.5 + 0.5
    sh = 1 - 0.6 * ss(0.88, 1.0, v)
    tone = per_id(row * 100 + (XX / N * cols).astype(int), 79, 0.9, 1.08)
    k = (0.55 + 0.3 * wave) * sh * tone
    save("kawara_glaze", shade(rgb((0.85, 0.85, 0.85)), k), wave * 0.8 + (1 - v) * 0.3, 0.25, ns=8.0)

@mat
def roof_slate():        # 컬러 슬레이트(2 m): 18 cm 줄, 줄마다 엇갈린 이음, 이끼 조금
    E, ID, row, U, v = grid(11, 5, 4, seed=80)
    tone = per_id(ID, 81, 0.85, 1.1); g = noise(100, 500, 82, 0.4)
    sh = 1 - 0.5 * ss(0.85, 1.0, v); moss = ss(0.7, 0.85, noise(5, 40, 83)) * 0.5
    k = (0.75 + 0.1 * g) * tone * sh * (0.6 + 0.4 * ss(0, 2, E))
    col = shade(rgb((0.85, 0.85, 0.85)), k) * (1 - moss[..., None]) + rgb((0.3, 0.33, 0.22)) * moss[..., None]
    save("roof_slate", col, (1 - v) * 0.4 + g * 0.1, 0.7, ns=5.0)

@mat
def roof_seam():         # 瓦棒葺き 함석 지붕(2 m): 45 cm 간격 솟은 줄
    p = (XX / N * 4.44) % 1
    h = ss(0.0, 0.03, p) * (1 - ss(0.05, 0.08, p))
    m = noise(2, 12, 84, 1.2); st = noise(1, 30, 85, 0.8, ay=0.06)
    k = 0.85 + 0.1 * h - 0.08 * st + 0.04 * (m - 0.5)
    save("roof_seam", shade(rgb((0.9, 0.9, 0.9)), k), h, 0.5, metal=0.4, ns=8.0)


# ================================================================== 바닥
def _asphalt(seed):
    fine = noise(200, 512, seed, 0.3); mid = noise(20, 120, seed + 1)
    chip = (np.random.default_rng(seed + 2).random((N, N)) < 0.06).astype(np.float32)
    chip = blur(chip, 0.8) * 2
    return fine, mid, sat(chip)

@mat
def asphalt_fine():      # 아스팔트(4 m)
    fine, mid, chip = _asphalt(90); big = noise(1, 6, 93, 1.5)
    lum = 0.30 + 0.08 * fine + 0.05 * mid + 0.10 * chip - 0.05 * ss(0.55, 0.75, big)
    save("asphalt_fine", shade(rgb((1, 1, 1.02)), lum), fine * 0.5 + chip * 0.3, 0.88, ns=2.5)

@mat
def asphalt_patched():   # 땜질·실금 아스팔트(4 m): 네모 땜질 자리(색 다름) + 검은 실링 줄
    fine, mid, chip = _asphalt(94)
    r = np.random.default_rng(97); patch = np.zeros((N, N), np.float32)
    for _ in range(5):
        x0, y0 = r.integers(0, N, 2); w, h_ = r.integers(80, 300, 2)
        xs = (XX - x0) % N; ys = (YY - y0) % N
        patch = np.maximum(patch, ((xs < w) & (ys < h_)).astype(np.float32) * r.uniform(0.6, 1.0))
    seal = cracks(10, 98, 900, 0.05, turn=0.01); seal = sat(blur(seal, 1.5) * 2)
    lum = 0.30 + 0.08 * fine + 0.05 * mid + 0.10 * chip - 0.07 * patch - 0.16 * seal
    rough = 0.88 - 0.35 * seal
    save("asphalt_patched", shade(rgb((1, 1, 1.02)), lum), fine * 0.5 + chip * 0.3 + seal * 0.3 - patch * 0.05, rough, ns=2.5)

@mat
def conc_ring():         # 비탈 콘크리트 미끄럼막이 동그라미(1.2 m): 10 cm 고리 10×10
    u = (XX / N * 10) % 1 - 0.5; v = (YY / N * 10) % 1 - 0.5
    d = np.sqrt(u * u + v * v)
    ring = np.exp(-((d - 0.33) / 0.04) ** 2)
    g = noise(150, 512, 99, 0.3); m = noise(2, 8, 100, 1.2)
    k = 0.70 + 0.08 * g + 0.08 * (m - 0.5) - 0.25 * ring
    save("conc_ring", shade(rgb((0.80, 0.80, 0.78)), k), g * 0.3 - ring * 0.8, 0.9, ns=5.0)

@mat
def conc_broom():        # 빗자루 결 콘크리트 바닥(2 m): 가로 결 + 2 m 줄눈
    g = noise(80, 512, 101, 0.4, ax=0.03, ay=1.0); m = noise(2, 10, 102, 1.2)
    edge = 1 - ss(0, 3, np.minimum(np.minimum(XX, N - XX), np.minimum(YY, N - YY)))
    k = 0.72 + 0.10 * g + 0.08 * (m - 0.5) - 0.3 * edge
    save("conc_broom", shade(rgb((0.80, 0.79, 0.76)), k), g * 0.5 - edge * 0.8, 0.9, ns=3.0)

@mat
def soil_weedy():        # 길가 맨흙 + 잔돌 + 마른 풀 부스러기(2 m)
    g = noise(100, 512, 103, 0.4); m = noise(3, 20, 104, 1.1)
    st = (np.random.default_rng(105).random((N, N)) < 0.01).astype(np.float32); st = sat(blur(st, 2) * 6)
    straw = sat((noise(200, 512, 106, 0.2, ax=0.2) - 0.75) * 6)
    col = rgb((0.42, 0.36, 0.28)) * (0.7 + 0.3 * g + 0.2 * (m - 0.5))[..., None]
    col = col * (1 - st[..., None]) + rgb((0.6, 0.58, 0.54)) * st[..., None]
    col = col * (1 - straw[..., None] * 0.5) + rgb((0.62, 0.55, 0.36)) * (straw[..., None] * 0.5)
    save("soil_weedy", col, g * 0.4 + st * 0.5, 0.95, ns=4.0)


# ================================================================== 일본 집 바깥벽(조사 반영): 리신·뿜칠 타일·주라쿠·회벽·시타미·가쿠나미
@mat
def lithin():            # リシン 뿜칠(2 m): 모래 알갱이 무광 + 위에서 흐른 물때 줄(옅게) + 모서리 사선 잔금 몇 줄
    g = noise(300, 512, 201, 0.15); m = noise(3, 16, 202, 1.2)
    sand = (np.random.default_rng(203).random((N, N)) < 0.06).astype(np.float32); sand = blur(sand, 0.8)
    r4 = np.random.default_rng(204); streak = np.zeros((N, N), np.float32)
    for _ in range(14):                                   # 물때: 띄엄띄엄, 위에서 시작해 아래로 옅어지는 줄
        x = r4.uniform(0, N); w = r4.uniform(6, 30); y0 = r4.uniform(0, N); L = r4.uniform(150, 600)
        dy = (YY - y0) % N
        streak += np.exp(-(((XX - x + N / 2) % N - N / 2) / w) ** 2) * (dy < L) * (1 - dy / L) * ss(0, 40, dy) * r4.uniform(0.3, 0.8)
    streak = sat(blur(streak, 3)) * (0.7 + 0.3 * noise(20, 200, 205, 0.5, ax=0.1))
    c = cracks(3, 206, 160, wob=0.03, a0=-0.9, turn=0.01)
    h = g * 0.6 + sand * 0.8 + m * 0.2 - c * 0.4
    k = (0.88 + 0.05 * g - 0.04 * sand + 0.04 * (m - 0.5)) * (1 - 0.10 * streak) * (1 - 0.25 * c)
    col = shade(rgb((0.95, 0.93, 0.89)), k)
    col = col * (1 - 0.06 * streak[..., None]) + rgb((0.55, 0.52, 0.45)) * (0.06 * streak[..., None])
    save("lithin", col, h, 0.95, ns=3.5, ao_k=1.5)

@mat
def fukitsuke():         # 吹付タイル 玉吹き(1 m): 둥근 알갱이 4~12 mm 빽빽 + 살짝 윤기
    r = np.random.default_rng(210); h = np.zeros((N, N), np.float32)
    for _ in range(5200):
        x, y = r.uniform(0, N, 2); rad = r.uniform(4, 11)
        x0, x1, y0, y1 = int(x - rad * 2), int(x + rad * 2), int(y - rad * 2), int(y + rad * 2)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.hypot(xx - x, yy - y) / rad
        b = np.clip(1 - d * d, 0, 1) ** 0.6 * r.uniform(0.6, 1.0)
        h[yy % N, xx % N] = np.maximum(h[yy % N, xx % N], b)
    h = blur(h, 1.2) + noise(200, 512, 211, 0.2) * 0.1
    k = 0.90 + 0.03 * sat(h) + 0.03 * noise(2, 12, 212, 1.2)
    save("fukitsuke", shade(rgb((0.96, 0.95, 0.92)), k), blur(h, 1.5), 0.8, ns=1.6, ao_k=0.8)

@mat
def juraku():            # 聚楽·흙벽(2 m): 고운 흙모래 + 짚 부스러기 + 흐린 얼룩. 제 색(갈색 흙)
    g = noise(260, 512, 220, 0.1); m = noise(2, 14, 221, 1.3)
    sand = blur((np.random.default_rng(224).random((N, N)) < 0.08).astype(np.float32), 0.7)
    straw = sat((noise(150, 512, 222, 0.1, ax=0.3, ay=1.0) - 0.8) * 8) + sat((noise(150, 512, 223, 0.1, ax=1.0, ay=0.3) - 0.8) * 8)
    k = 0.82 + 0.10 * g + 0.10 * (m - 0.5) - 0.12 * sand
    col = shade(rgb((0.70, 0.58, 0.43)), k)
    col = col * (1 - 0.35 * straw[..., None]) + rgb((0.80, 0.70, 0.48)) * (0.35 * straw[..., None])
    save("juraku", col, g * 0.6 + straw * 0.3, 0.95, ns=3.0, ao_k=1.5)

@mat
def shikkui():           # 漆喰 회벽(2 m): 아주 매끈 + 흙손 결 넓게 + 아래쪽 때
    g = noise(2, 24, 230, 1.4); f = noise(100, 400, 231, 0.4)
    dirt = ss(0.55, 1.0, YY / N) * 0 + 0
    k = 0.93 + 0.03 * (g - 0.5) + 0.015 * f
    save("shikkui", shade(rgb((0.97, 0.96, 0.93)), k), g * 0.25 + f * 0.05, 0.8, ns=1.5, ao_k=1.5)

@mat
def shitami():           # ささら子下見板(1.82 m): 가로 판 10장(18 cm, 아래 겹침) + 세로 押縁 2줄(91 cm 간격). 짙은 기름칠 갈색
    E, ID, row, U, v = grid(10, 1, 0, seed=240)
    grain = noise(30, 400, 241, 0.6, ax=0.08, ay=1.0)
    lap = (1 - v) * 0.5 + grain * 0.12
    sh = 1 - 0.6 * ss(0.82, 1.0, v)
    tone = per_id(ID, 242, 0.85, 1.12)
    bx = np.minimum(np.abs(XX - N * 0.25), np.abs(XX - N * 0.75))
    bat = 1 - ss(11, 14, bx)                                          # 押縁 4.5 cm
    batsh = ss(14, 22, bx) * 0.25 + 0.75                              # 押縁 옆 그늘
    teeth = bat * (0.5 + 0.5 * np.cos(v * 2 * math.pi)) * 0.15          # 판 겹침 따라 깎은 이
    h = lap * (1 - bat) + (1.0 + teeth) * bat
    k = (0.62 + 0.28 * grain) * np.where(bat > 0.5, 1.05, sh * tone * np.where(bx < 30, batsh, 1.0))
    save("shitami", shade(rgb((0.46, 0.35, 0.27)), k), h, 0.8, ns=6.0, ao_k=1.5)

@mat
def kakunami():          # 角波 함석(1 m): 사다리꼴 골 8개 + 칠 바램 + 못 자리 녹 점
    x = (XX / N * 8) % 1
    h = ss(0.0, 0.12, x) * (1 - ss(0.38, 0.5, x))
    fade = noise(2, 12, 250, 1.3); chalk = noise(150, 512, 251, 0.3)
    nail = np.zeros((N, N), np.float32); r = np.random.default_rng(252)
    for yy in (0.2, 0.7):
        for i in range(8):
            d = np.hypot(XX - (i + 0.06) * N / 8, YY - yy * N); nail += np.exp(-(d / 4) ** 2)
    rust = sat(blur(nail, 6) * 2) * (0.5 + 0.5 * noise(20, 200, 253, 0.6))
    k = 0.84 + 0.05 * h + 0.08 * (fade - 0.5) + 0.04 * chalk
    col = shade(rgb((0.92, 0.92, 0.90)), k)
    col = col * (1 - 0.7 * rust[..., None]) + rgb((0.45, 0.25, 0.13)) * (0.7 * rust[..., None])
    save("kakunami", col, h - nail * 0.2, 0.6, metal=0.3, ns=8.0, ao_k=1.5)


# ================================================================== 참고 사진 반영 2차: 타일·미장·전통벽·판재
def _tiles(E, ID, base, seed, palette=None, lo=0.85, hi=1.12, joint=(0.60, 0.59, 0.56), jw=2.0):
    j = ss(0, jw, E); tone = per_id(ID, seed, lo, hi)
    if palette is None: c = shade(rgb(base), tone)
    else:
        pid = per_id(ID, seed + 1, 0, len(palette) - 0.001).astype(int); P = np.array(palette, np.float32)
        c = P[pid] * tone[..., None]
    return c * j[..., None] + rgb(joint) * (1 - j[..., None]), j

@mat
def tile_border():       # ボーダータイル(1 m): 227×60 mm 길고 가는 장, 줄눈 8 mm, 회색·베이지 섞임(아파트·작은 빌딩)
    E, ID, row, U, v = grid(15, 4, 7, seed=300, jitter_w=0.25)
    col, j = _tiles(E, ID, None, 301, palette=[(0.62, 0.60, 0.56), (0.70, 0.67, 0.61), (0.52, 0.50, 0.47), (0.66, 0.60, 0.52), (0.46, 0.44, 0.42)], lo=0.9, hi=1.08)
    g = noise(150, 512, 302, 0.3)
    save("tile_border", col * (0.94 + 0.06 * g)[..., None], j * 0.6 + g * 0.05, 0.55 + 0.4 * (1 - j), ns=4.0, ao_k=1.5)

@mat
def tile_scratch():      # スクラッチタイル(1 m): 갈색 장마다 세로 긁힌 홈, 쇼와 초 상가·관공서
    E, ID, row, U, v = grid(15, 4, 8, seed=310)
    col, j = _tiles(E, ID, (0.50, 0.33, 0.22), 311, lo=0.78, hi=1.15, joint=(0.55, 0.53, 0.50))
    sc = noise(40, 512, 312, 0.2, ax=0.05, ay=1.0)                        # 세로 결
    groove = sat((sc - 0.45) * 4)
    h = j * (0.6 - 0.25 * groove)
    save("tile_scratch", col * (1 - 0.25 * groove * j)[..., None], h, 0.85, ns=6.0, ao_k=1.5)

@mat
def tile_kahen():        # 窯変 25 mm 모자이크(1 m): 주황·갈색·크림이 장마다 섞임, 줄눈 3 mm(쇼와 40~50년대 아파트)
    E, ID, row, U, v = grid(40, 40, 4, stagger=0.0, seed=320)
    col, j = _tiles(E, ID, None, 321, palette=[(0.78, 0.48, 0.25), (0.66, 0.38, 0.20), (0.84, 0.62, 0.38), (0.55, 0.32, 0.20), (0.88, 0.76, 0.58), (0.72, 0.42, 0.28)], lo=0.85, hi=1.1, joint=(0.68, 0.66, 0.62), jw=1.2)
    save("tile_kahen", col, j * 0.5, 0.3 + 0.6 * (1 - j), ns=4.0, ao_k=1.5)

@mat
def tile_shop():         # 세로 직사각 유약 타일(1 m): 50×100 mm 통줄눈, 분홍빛 갈색 유약 + 윤기 얼룩(쇼와 상가 정면)
    E, ID, row, U, v = grid(10, 20, 5, stagger=0.0, seed=330)
    col, j = _tiles(E, ID, None, 331, palette=[(0.66, 0.40, 0.34), (0.60, 0.34, 0.30), (0.72, 0.48, 0.40), (0.55, 0.36, 0.33)], lo=0.88, hi=1.1, joint=(0.72, 0.70, 0.66), jw=1.5)
    gl = noise(20, 120, 332, 0.6)
    save("tile_shop", col * (0.92 + 0.12 * gl)[..., None], j * 0.6 + (U * (1 - U)) * 0.4 * j, 0.15 + 0.7 * (1 - j), ns=4.0, ao_k=1.5)

@mat
def kakiotoshi():        # 掻き落とし(1 m): 굵은 잔돌이 박힌 거친 면, 그늘진 오목 자리 많음
    g = noise(150, 512, 340, 0.1); m = noise(3, 14, 341, 1.2)
    r = np.random.default_rng(342); pit = blur((r.random((N, N)) < 0.03).astype(np.float32), 1.5)
    grit = blur((r.random((N, N)) < 0.05).astype(np.float32), 0.6)
    h = g * 0.7 + grit * 0.5 - pit * 1.2
    k = 0.84 + 0.08 * g + 0.04 * (m - 0.5) - 0.2 * sat(pit * 2) + 0.05 * grit
    save("kakiotoshi", shade(rgb((0.90, 0.88, 0.83)), k), blur(h, 1.0), 0.97, ns=2.0, ao_k=1.5)

@mat
def araidashi():         # 洗い出し(0.35 m 판): 5~10 mm 잔자갈 촘촘히, 회색·회갈색 한 계열 — 기초·담 아랫단·현관
    d1, d2, ID = vor(700, 350)
    e = d2 - d1; peb = ss(1.5, 4.0, e) * ss(0.0, 0.35, 1 - d1 / 30)
    tone = per_id(ID, 351, 0.75, 1.15); hue = per_id(ID, 352, -0.04, 0.04)
    pc = np.stack([0.56 * tone + hue, 0.54 * tone, 0.50 * tone - hue], -1)
    col = pc * peb[..., None] + rgb((0.62, 0.61, 0.58)) * (1 - peb[..., None])
    save("araidashi", col, peb * sat(1 - d1 / 30) ** 0.5, 0.6 + 0.3 * (1 - peb), ns=4.0, ao_k=1.2)

@mat
def kushibiki():         # 櫛引き(1 m): 빗으로 그은 가로 물결 홈, 미장 마감
    w = noise(2, 8, 360, 1.5) * 30
    y = (YY + w) / N * 40
    h = 0.5 + 0.5 * np.cos(y * 2 * math.pi)
    h = h * (0.85 + 0.15 * noise(100, 400, 361, 0.4))
    k = 0.88 + 0.05 * h + 0.03 * noise(2, 12, 362, 1.2)
    save("kushibiki", shade(rgb((0.92, 0.90, 0.85)), k), h, 0.9, ns=4.0, ao_k=1.5)

@mat
def namako():            # なまこ壁(1 m): 짙은 회색 평기와(한 변 약 24 cm)를 마름모로, 흰 회반죽 줄눈은 넓고 반원으로 돋움
    P = N / 3
    u = (XX + YY) % P; w = (XX - YY) % P
    du = np.minimum(u, P - u) / math.sqrt(2); dw = np.minimum(w, P - w) / math.sqrt(2)
    d = np.minimum(du, dw)
    jw = 24                                                           # 줄눈 반폭(px) ≈ 판 폭의 1/5
    joint = 1 - ss(jw - 4, jw, d)
    cell = ((XX + YY) // P).astype(int) * 100 + ((XX - YY) // P).astype(int)
    tone = per_id(cell, 370, 0.85, 1.12)
    mott = noise(20, 300, 371, 0.6); lime = sat((noise(6, 80, 372, 0.9) - 0.7) * 4)   # 얼룩 + 흘러내린 회반죽 자국
    tile = shade(rgb((0.27, 0.27, 0.28)), tone * (0.88 + 0.22 * mott))
    tile = tile * (1 - 0.35 * lime[..., None]) + rgb((0.70, 0.69, 0.66)) * 0.35 * lime[..., None]
    jc = shade(rgb((0.92, 0.91, 0.87)), 0.95 + 0.08 * noise(60, 400, 373, 0.5))
    col = tile * (1 - joint[..., None]) + jc * joint[..., None]
    h = 0.3 * (1 - joint) + joint * (0.3 + 0.7 * np.sqrt(sat(1 - (d / jw) ** 2)))
    save("namako", col, h, 0.55 + 0.35 * joint, ns=8.0, ao_k=1.5)

@mat
def alc():               # ALC 판(1.2 m): 600 mm 세로 판 이음(실링 줄) + 얕은 결무늬 칠
    x = XX % (N / 2); ex = np.minimum(x, N / 2 - x)
    seam = 1 - ss(3, 6, ex)
    t = noise(60, 300, 380, 0.4); m = noise(2, 10, 381, 1.2)
    k = (0.90 + 0.03 * t + 0.03 * (m - 0.5)) * (1 - 0.25 * seam)
    save("alc", shade(rgb((0.90, 0.89, 0.86)), k), t * 0.3 - seam * 0.8, 0.85, ns=4.0, ao_k=1.5)

@mat
def split_block():       # 割肌 블록(2 m): 390×190 깨진 면, 장마다 톤 — 옹벽·담
    E, ID, row, U, v = grid(10, 5, 10, seed=390)
    face = noise(40, 300, 391, 0.6) + 0.4 * noise(5, 40, 392, 1.0)
    col, j = _tiles(E, ID, (0.66, 0.64, 0.60), 393, lo=0.82, hi=1.1, joint=(0.50, 0.49, 0.47), jw=4.0)
    col = col * (0.7 + 0.5 * face)[..., None]
    save("split_block", col, j * (0.5 + 0.6 * face), 0.95, ns=6.0, ao_k=1.5)

@mat
def siding_wood():       # 窯業 사이딩 나무결(1.82 m): 455 mm 판마다 가로 홈 2줄(15 cm 결판), 이음 엇갈림 없음 + 세로 실링 줄
    rows = 12; v = (YY / N * rows) % 1.0; row = (YY / N * rows).astype(int)
    grain = noise(30, 400, 401, 0.6, ax=0.05, ay=1.0) * 0.7 + noise(3, 30, 404, 0.8, ax=0.1, ay=1.0) * 0.3
    groove = 1 - ss(0.0, 0.025, np.minimum(v, 1 - v))                # 결판 사이 얕은 홈
    panel = (row % 3 == 0) & (v < 0.03)                               # 판 이음은 조금 더 깊게
    cx = np.minimum(XX, N - XX); caulk = 1 - ss(3, 5, cx)
    tone = per_id(row, 402, 0.96, 1.03)
    h = (1 - groove * 0.5 - panel * 0.3) * (1 - caulk) + caulk * 0.4 + grain * 0.05
    k = (0.80 + 0.22 * grain) * tone * (1 - 0.35 * groove)
    col = shade(rgb((0.70, 0.60, 0.49)), k)
    col = col * (1 - caulk[..., None]) + rgb((0.58, 0.56, 0.52)) * caulk[..., None]
    save("siding_wood", col, h, 0.75, ns=3.0, ao_k=1.2)


if __name__ == "__main__":
    for n in (sys.argv[1:] or list(R)):
        R[n]()
