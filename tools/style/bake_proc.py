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
def mortar_old():        # 낡은 모르타르(2 m): 잔금 + 땜질 얼룩 + 흐린 물때
    g = noise(200, 512, 6, 0.3); m = noise(2, 10, 7, 1.3)
    c = cracks(18, 8, 380)
    pt = ss(0.62, 0.66, noise(4, 14, 9, 1.0))     # 다시 바른 자리
    h = g * 0.5 - c * 0.8 + pt * 0.3
    k = 0.82 + 0.05 * g + 0.08 * (m - 0.5) - 0.22 * c + 0.025 * pt
    save("mortar_old", shade(rgb((0.93, 0.91, 0.87)), k), h, 0.93, ns=3.0)

@mat
def plaster_smooth():    # 회반죽(しっくい, 2 m): 거의 매끈, 아주 큰 얼룩만
    m = noise(2, 8, 10, 1.4); g = noise(150, 512, 11, 0.4)
    save("plaster_smooth", shade(rgb((0.97, 0.96, 0.93)), 0.92 + 0.05 * (m - 0.5) + 0.02 * g), g * 0.2, 0.75, ns=1.5)

@mat
def wood_lap():          # 下見板(2 m = 11장): 가로 판, 아래 끝이 겹쳐 그늘. 밝게 → 칠/나무 색은 정점 색
    E, ID, row, U, v = grid(11, 1, 0, seed=12)
    grain = noise(30, 400, 13, 0.6, ax=0.08, ay=1.0)
    h = (1 - v) * 0.6 + grain * 0.15
    sh = 1 - 0.55 * ss(0.85, 1.0, v)            # 아래 겹침 그늘
    tone = per_id(ID, 14, 0.9, 1.06)
    k = (0.70 + 0.25 * grain) * sh * tone
    save("wood_lap", shade(rgb((0.98, 0.94, 0.88)), k), h, 0.85, ns=6.0)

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
def siding_stone():      # 窯業系 사이딩 돌무늬(2 m): 크기 다른 돌판 + 얕은 줄눈. 밝은 베이지
    E, ID, row, U, v = grid(8, 5, 6, jitter_w=0.5, seed=26)
    bump = noise(60, 300, 27, 0.6); tone = per_id(ID, 28, 0.82, 1.08)
    j = ss(0, 3, E)
    h = j * (0.6 + 0.3 * bump)
    k = (0.78 + 0.12 * bump) * (1 + (tone - 1) * 0.5) * (0.9 + 0.1 * j)
    save("siding_stone", shade(rgb((0.95, 0.90, 0.82)), k), h, 0.85, ns=3.0)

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


if __name__ == "__main__":
    for n in (sys.argv[1:] or list(R)):
        R[n]()
