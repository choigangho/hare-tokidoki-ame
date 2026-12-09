"""비 텍스처 굽기(블렌더·언리얼 없이 numpy + PIL, 결정적). 결과는 assets/rain_v10/*.png → 맥에서 tools/ue/live/wet_import.py 로 가져옴.

    python3 tools/ue/make_rain_tex.py [출력 폴더] [--sheet]

만드는 것(모두 가로세로 반복 이음매 없음):
- T_RainRipple_N.png   빗방울 파문 노멀 플립북 8×8 = 64장(장당 128 px, 1024²). 한 바퀴 돌면 처음과 이어짐(64장 = 1초 권장).
- T_GlassDrops_N.png   유리창 붙은 물방울 노멀(1024², 큰 방울 + 잔 방울).
- T_GlassDrops_M.png   유리 마스크(R = 붙은 방울, G = 흘러내린 줄 자국(세로로 흘려 씀), B = 잔 김서림 얼룩).
- T_PuddleMask.png     웅덩이 분포 마스크(흑백 1024², 흰 = 고임). MF_Wet 이 높이/AO 와 곱해 씀.
- T_RainStreak.png     빗줄기 낱장(Niagara 스프라이트, 64×512, 흰색 + 알파).
- T_Splash.png         바닥 튀는 물방울 왕관 4×4 플립북(장당 64 px, 256²).
노멀 맵은 OpenGL/DirectX 차이 → 언리얼(DirectX, 초록 반전)로 구움.
"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = next((a for a in sys.argv[1:] if not a.startswith("--")), os.path.join(ROOT, "assets", "rain_v10"))
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(20261209)


def save(name, a, mode=None):
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), mode).save(os.path.join(OUT, name), optimize=True)
    print("wrote", name, a.shape)


def normal_from_height(h, strength):
    """반복 타일 높이 → 노멀(DirectX: +Y 아래). 경계는 감아서(np.roll) 이음매 없음."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
    n = np.stack([-dx, dy, np.ones_like(h)], -1)          # 이미지 아래 = +y → DirectX 초록
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def wrapped_d(X, Y, cx, cy, S):
    dx = (X - cx + S / 2) % S - S / 2; dy = (Y - cy + S / 2) % S - S / 2
    return np.sqrt(dx * dx + dy * dy)


# ------------------------------------------------------------------ 1. 빗방울 파문 플립북
def ripples(F=64, T=128, drops=26):
    Y, X = np.mgrid[0:T, 0:T].astype(float)
    cx = RNG.uniform(0, T, drops); cy = RNG.uniform(0, T, drops)
    t0 = RNG.uniform(0, 1, drops); size = RNG.uniform(0.6, 1.0, drops)
    atlas = np.zeros((8 * T, 8 * T, 3))
    for f in range(F):
        t = f / F; h = np.zeros((T, T))
        for i in range(drops):
            a = (t - t0[i]) % 1.0                        # 이 방울이 떨어진 뒤 지난 시간(0~1, 감아서 고리 이음)
            life = 0.55
            if a > life: continue
            k = a / life
            r = (2 + 30 * k) * size[i]                   # 고리 반지름(픽셀)
            d = wrapped_d(X, Y, cx[i], cy[i], T)
            ring = np.exp(-((d - r) / (1.2 + 2.5 * k)) ** 2) * np.cos((d - r) * 0.9)
            h += ring * (1 - k) ** 1.6 * size[i]
        n = normal_from_height(h, 3.0)
        r_, c_ = divmod(f, 8)
        atlas[r_ * T:(r_ + 1) * T, c_ * T:(c_ + 1) * T] = n
    save("T_RainRipple_N.png", atlas)
    return atlas


# ------------------------------------------------------------------ 2. 유리 물방울
def glass(S=1024):
    Y, X = np.mgrid[0:S, 0:S].astype(float)
    h = np.zeros((S, S)); m_drop = np.zeros((S, S))
    def blob(n, rmin, rmax, squash):
        nonlocal h, m_drop
        for _ in range(n):
            cx, cy = RNG.uniform(0, S, 2); r = RNG.uniform(rmin, rmax)
            sq = 1 + RNG.uniform(0, squash)              # 큰 방울은 아래로 처짐(세로로 늘고 아래가 무거움)
            R = int(np.ceil(r * sq)) + 2                  # 방울 둘레 작은 창만 계산(감아서 이음매 없음)
            ix = (np.arange(int(cx) - R, int(cx) + R + 1)) % S; iy = (np.arange(int(cy) - R, int(cy) + R + 1)) % S
            dx = (np.arange(int(cx) - R, int(cx) + R + 1) - cx)[None, :]; dy = (np.arange(int(cy) - R, int(cy) + R + 1) - cy)[:, None]
            dyy = np.where(dy > 0, dy / sq, dy / (1 + (sq - 1) * 0.3))
            q = 1 - (dx * dx + dyy * dyy) / (r * r)
            dome = np.sqrt(np.clip(q, 0, 1)) * r
            sub = np.ix_(iy, ix)
            h[sub] = np.maximum(h[sub], dome); m_drop[sub] = np.maximum(m_drop[sub], (q > 0).astype(float))
    blob(60, 9, 22, 0.6); blob(500, 2.5, 7, 0.2); blob(3500, 0.8, 2.2, 0.0)
    save("T_GlassDrops_N.png", normal_from_height(h, 0.35))
    # 흘러내린 줄 자국(세로, 가로로 살짝 흔들림) — 재질에서 V 로 흘려 씀
    streak = np.zeros((S, S))
    for _ in range(40):
        x0 = RNG.uniform(0, S); w = RNG.uniform(1.2, 3.5); wob = RNG.uniform(2, 8); ph = RNG.uniform(0, 6.28)
        y = np.arange(S); xs = x0 + wob * np.sin(y / RNG.uniform(40, 120) + ph)
        dx = (X - xs[:, None] + S / 2) % S - S / 2
        streak = np.maximum(streak, np.exp(-(dx / w) ** 2) * RNG.uniform(0.4, 1.0))
    # 잔 김서림 얼룩: 부드러운 잡음
    fog = fbm(S, 5, 0.55)
    save("T_GlassDrops_M.png", np.stack([m_drop, streak, fog], -1))


def fbm(S, octaves, persist, base=8):
    """반복 타일 값 잡음(주기 격자 + 코사인 보간)."""
    out = np.zeros((S, S)); amp = 1.0; tot = 0.0
    for o in range(octaves):
        g = base * 2 ** o
        grid = RNG.uniform(0, 1, (g, g))
        u = np.linspace(0, g, S, endpoint=False); i0 = np.floor(u).astype(int); f = u - i0
        f = (1 - np.cos(f * np.pi)) / 2; i1 = (i0 + 1) % g
        a = grid[i0][:, i0] * (1 - f)[None, :] + grid[i0][:, i1] * f[None, :]
        b = grid[i1][:, i0] * (1 - f)[None, :] + grid[i1][:, i1] * f[None, :]
        out += (a * (1 - f)[:, None] + b * f[:, None]) * amp; tot += amp; amp *= persist
    out /= tot
    return (out - out.min()) / (out.max() - out.min())


# ------------------------------------------------------------------ 3. 웅덩이 분포
def puddle(S=1024):
    n = fbm(S, 6, 0.55, base=8)                          # 한 장 ≈ 8 m 로 깔면 웅덩이 지름 0.5~2 m
    lo, hi = np.quantile(n, [0.72, 0.82])                # 고이는 곳 약 23 %, 가장자리는 부드럽게
    m = np.clip((n - lo) / (hi - lo), 0, 1)
    save("T_PuddleMask.png", m)


# ------------------------------------------------------------------ 4. 빗줄기·튀는 물방울
def streak_sprite(W=64, H=512):
    Y, X = np.mgrid[0:H, 0:W].astype(float)
    a = np.exp(-((X - W / 2) / (W * 0.08)) ** 2) * np.sin(np.pi * Y / H) ** 0.6
    a *= 0.75 + 0.25 * np.sin(Y / H * np.pi * 3)
    save("T_RainStreak.png", np.stack([np.ones_like(a)] * 3 + [a], -1), "RGBA")


def splash(T=64):
    Y, X = np.mgrid[0:T, 0:T].astype(float)
    at = np.zeros((4 * T, 4 * T, 4)); at[..., :3] = 1
    rr = np.random.default_rng(7); ang = rr.uniform(0, 2 * np.pi, 9); sp = rr.uniform(0.7, 1.0, 9)
    for f in range(16):
        k = f / 15; a = np.zeros((T, T)); cx = T / 2; base = T * 0.82
        # 왕관 고리(옆에서 본 반원) + 튀어 오르는 방울들
        r = 4 + 22 * k; hgt = 18 * np.sin(np.pi * min(k * 1.4, 1))
        cyy = base - hgt                                  # 왕관: 위가 벌어진 컵(∪) — 타원 아래 반 + 바닥에서 올라오는 벽
        d = np.abs(np.hypot((X - cx) / max(r, 1), (Y - cyy) / max(hgt * 0.3 + 1, 1)) - 1)
        a += np.exp(-(d / 0.12) ** 2) * (Y >= cyy) * (1 - k)
        for sx in (-1, 1):
            wx = cx + sx * r * (0.45 + 0.55 * np.clip((base - Y) / max(hgt, 1), 0, 1))
            a += np.exp(-((X - wx) / 0.9) ** 2) * (Y > cyy) * (Y < base) * (1 - k) * 0.5
        for j in range(9):
            px = cx + np.cos(ang[j]) * r * 1.1; py = base - hgt * sp[j] * 1.4 + 30 * k * k
            a = np.maximum(a, np.exp(-((X - px) ** 2 + (Y - py) ** 2) / 3.0) * (1 - k) * (k > 0.1))
        r_, c_ = divmod(f, 4)
        at[r_ * T:(r_ + 1) * T, c_ * T:(c_ + 1) * T, 3] = np.clip(a, 0, 1)
    save("T_Splash.png", at, "RGBA")


ripples(); glass(); puddle(); streak_sprite(); splash()

if "--sheet" in sys.argv:                                 # 눈으로 보는 확인 그림(저장소 밖에 둘 것)
    ims = [Image.open(os.path.join(OUT, n)).convert("RGB").resize((384, 384)) for n in
           ("T_RainRipple_N.png", "T_GlassDrops_N.png", "T_GlassDrops_M.png", "T_PuddleMask.png")]
    sh = Image.new("RGB", (768, 768))
    for i, im in enumerate(ims): sh.paste(im, ((i % 2) * 384, (i // 2) * 384))
    sh.save("/tmp/rain_sheet.png"); print("sheet /tmp/rain_sheet.png")
