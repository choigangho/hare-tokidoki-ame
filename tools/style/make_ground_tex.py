# 바닥 무늬(코드 생성, 이음매 없음): 아스팔트·자갈·포석·흙길. 색·법선(GL)·거칠기 세 장씩.
#   python3 tools/style/make_ground_tex.py assets/textures/gen
# 잡음은 주파수 공간에서 걸러 만들어 저절로 이어짐(타일 경계 없음).
import os, sys, numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/textures/gen"
os.makedirs(OUT, exist_ok=True)
N = 1024
rng = np.random.default_rng(7)
fy = np.fft.fftfreq(N)[:, None]; fx = np.fft.fftfreq(N)[None, :]
FR = np.sqrt(fx * fx + fy * fy) * N   # 한 장 안 주기 수


def noise(lo, hi, seed, beta=1.0):
    """lo~hi 주기 대역 잡음, 0..1."""
    r = np.random.default_rng(seed)
    w = np.fft.fft2(r.standard_normal((N, N)))
    f = np.where((FR >= lo) & (FR <= hi), 1.0 / np.maximum(FR, 1) ** beta, 0.0)
    a = np.real(np.fft.ifft2(w * f))
    a -= a.min(); return a / (a.max() + 1e-9)


def normal_from(h, strength):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-gx, gy, np.ones_like(h)], -1)   # GL: 초록 위
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(name, col, h, rough, ns):
    Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_Color.png")
    Image.fromarray(normal_from(h, ns)).save(f"{OUT}/{name}_NormalGL.png")
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}_Roughness.png")
    print("wrote", name)


def splat(n, rmin, rmax, seed):
    """둥근 알갱이 n개(경계 감아 돌기): 높이·알갱이 번호."""
    r = np.random.default_rng(seed)
    H = np.zeros((N, N)); ID = np.zeros((N, N), int) - 1
    for i in range(n):
        cx, cy = r.integers(0, N, 2); rad = r.uniform(rmin, rmax); ax = r.uniform(0.6, 1.0); th = r.uniform(0, np.pi)
        R_ = int(rad + 2)
        ys = (np.arange(cy - R_, cy + R_ + 1)) % N; xs = (np.arange(cx - R_, cx + R_ + 1)) % N
        yy, xx = np.mgrid[-R_:R_ + 1, -R_:R_ + 1]
        u = (xx * np.cos(th) + yy * np.sin(th)) / rad; v = (-xx * np.sin(th) + yy * np.cos(th)) / (rad * ax)
        d = 1 - (u * u + v * v)
        dome = np.sqrt(np.clip(d, 0, 1)) * rad * 0.5
        sub = H[np.ix_(ys, xs)]
        m = dome > sub
        sub[m] = dome[m]; H[np.ix_(ys, xs)] = sub
        sid = ID[np.ix_(ys, xs)]; sid[m] = i; ID[np.ix_(ys, xs)] = sid
    return H, ID


# 1) 아스팔트: 고운 골재 + 밝은 알갱이 + 큰 얼룩(기름·땜질 자국)
fine = noise(200, 512, 1, 0.3); mid = noise(20, 120, 2); big = noise(1, 6, 3, 1.5)
H, ID = splat(9000, 1.2, 3.2, 4)
chip = (H > 0.3).astype(float)
patch = np.clip((big - 0.55) / 0.2, 0, 1) ** 2
lum = 0.30 + 0.10 * fine + 0.06 * mid - 0.05 * patch + 0.10 * chip * rng.uniform(0.5, 1.0)
col = np.stack([lum, lum * 1.0, lum * 1.03], -1)
save("asphalt", col, H * 0.3 + fine * 0.6 + mid * 0.4, 0.85 - 0.12 * patch + 0.05 * fine, 2.5)

# 2) 자갈: 3~12 mm 둥근 돌이 겹쳐 깔림(한 장 = 1 m)
H, ID = splat(26000, 4, 11, 5)
pal = np.random.default_rng(6).uniform(0.45, 0.85, (26000, 3)) * np.array([1.0, 0.97, 0.92])
pal[:, :] = pal[:, :1] * np.array([1.0, 0.97, 0.92]) * np.random.default_rng(8).uniform(0.9, 1.1, (26000, 1))
c = np.where(ID[..., None] >= 0, pal[np.clip(ID, 0, None)], 0.25)
shade = 0.55 + 0.45 * np.clip(H / 5.0, 0, 1)
save("gravel", c * shade[..., None], H, 0.75 + 0.2 * (1 - np.clip(H / 5, 0, 1)), 0.25)

# 3) 포석(상점가 바닥): 30 cm 네모돌 줄눈 + 돌마다 색 차이(한 장 = 1.2 m → 4×4)
k = 4; cell = N // k
yy, xx = np.mgrid[0:N, 0:N]
row = yy // cell; colx = (xx + (row % 2) * cell // 2) // cell % k
lx = (xx + (row % 2) * cell // 2) % cell; ly = yy % cell
edge = np.minimum(np.minimum(lx, cell - 1 - lx), np.minimum(ly, cell - 1 - ly))
joint = np.clip(edge / 6.0, 0, 1)
r2 = np.random.default_rng(9).uniform(0.85, 1.12, (k, k))
tone = r2[row % k, colx]
f2 = noise(60, 400, 10, 0.5)
lum = (0.62 + 0.10 * f2) * tone
lum = lum * (0.45 + 0.55 * joint)
col = np.stack([lum * 1.03, lum, lum * 0.95], -1)
save("paving", col, joint * 0.8 + f2 * 0.3, 0.7 + 0.2 * (1 - joint), 3.0)

# 4) 흙길(둑길·산길): 고운 흙 + 작은 돌 + 바퀴 자국 같은 큰 결
H, ID = splat(3000, 2, 6, 11)
f3 = noise(30, 300, 12, 0.6); b3 = noise(2, 10, 13, 1.2)
lum = 0.48 + 0.12 * f3 + 0.08 * b3
stone = (H > 0.5)
col = np.stack([lum * 1.06, lum * 0.92, lum * 0.74], -1)
col = np.where(stone[..., None], col * 0.8 + 0.18, col)
save("dirtpath", col, f3 * 0.5 + H * 0.15, 0.92 - 0.05 * stone, 1.5)
