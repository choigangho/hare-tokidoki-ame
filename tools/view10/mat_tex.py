"""재질 계획 미리보기용 대역 텍스처(절차 생성, 브라우저 3D 전용 — 언리얼엔 안 들어감).

    python3 tools/view10/mat_tex.py <출력 폴더>      → <폴더>/<가족>.png (512², 이음매 없이 반복)
- 퀵셀 스캔을 클라우드에서 못 받으므로, **실제 크기(줄눈·판자 폭·기와 줄)만 맞춘 흉내 무늬**로 "크기·색·리듬"을 미리 봄.
- 한 장이 덮는 실제 크기는 FAM[가족][0] m. 밝기는 "평균 1 인 무늬" × 0.5(선형) 로 저장 → view.html 이 목표색 × 2 를 곱해 평균 = 목표색.
- 축: 가로 u = 벽·처마 따라 수평, 세로 v = 높이·경사 따라(PR 13 면 맞춤 UV). 결정적(같은 입력 → 같은 그림).
"""
import os, sys, json
import numpy as np
from PIL import Image

N = 512
rng = lambda s: np.random.default_rng(s)
Y, X = np.mgrid[0:N, 0:N] / N                      # 0..1 (한 장)


def noise(scale_px, seed, n=N):
    """주기적(이음매 없는) 흐린 잡음, 평균 0·표준편차 1."""
    w = rng(seed).standard_normal((n, n))
    f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None, :] ** 2
    g = np.real(np.fft.ifft2(np.fft.fft2(w) * np.exp(-f * (np.pi * scale_px) ** 2 / 2)))
    return (g - g.mean()) / (g.std() + 1e-9)


def fbm(seed, scales=(64, 16, 4), amps=(0.6, 0.3, 0.15)):
    return sum(a * noise(s, seed + i) for i, (s, a) in enumerate(zip(scales, amps)))


def cellv(ix, iy, seed):
    """칸마다 고정된 난수(-1..1)."""
    h = (ix.astype(np.int64) * 73856093 ^ iy.astype(np.int64) * 19349663 ^ seed * 83492791) & 0xFFFFFF
    return h / 0x7FFFFF - 1.0


def groove(t, width):
    """주기 1 의 줄눈: t 의 소수부가 0 근처면 0(어두움), 아니면 1."""
    d = np.minimum(t % 1.0, 1 - t % 1.0)
    return np.clip(d / width, 0, 1)


def tint(L, rgbvar=(0, 0, 0), seed=0):
    """밝기 무늬 L(평균 1 근처) → RGB, 채널마다 약간 다른 얼룩."""
    out = np.stack([L * (1 + v * noise(48, seed + k)) for k, v in enumerate(rgbvar)], -1)
    return out


# ---- 가족별 무늬: (한 장 크기 m, 함수) ---------------------------------------------------------
def kawara(m=2.0):          # 기와(いぶし瓦): 폭 0.3 m 골이 경사 따라, 0.25 m 마다 겹침 그림자
    u, v = X * m, Y * m
    lane = (u / 0.2857) % 1.0                       # 7 골 / 2 m
    shade = 0.82 + 0.28 * np.sin(np.pi * lane)      # 둥근 골
    course = (v / 0.25 + 0.5 * (np.floor(u / 0.2857) % 2) * 0) % 1.0
    lap = 0.55 + 0.45 * np.clip(course / 0.12, 0, 1)    # 윗장 밑 그림자
    per = 1 + 0.06 * cellv(np.floor(u / 0.2857), np.floor(v / 0.25), 3)
    return tint(shade * lap * per * (1 + 0.05 * fbm(1)), (0.01, 0.01, 0.015), 10)


def slate(m=2.0):           # 슬레이트(コロニアル): 0.18 m 줄, 0.91 m 마다 엇갈린 이음, 판마다 얼룩
    u, v = X * m, Y * m
    row = np.floor(v / 0.2)
    uu = u / 0.5 + 0.5 * (row % 2)
    L = 0.55 + 0.45 * groove(v / 0.2, 0.06) * (0.6 + 0.4 * groove(uu, 0.02))
    L *= 1 + 0.08 * cellv(np.floor(uu), row, 5) + 0.05 * fbm(2)
    return tint(L, (0.01, 0.01, 0.01), 20)


def corrugated(m=2.0):      # 골함석·골판(波板): 76 mm 골이 세로로, 0.9 m 마다 겹침 줄, 빗물 녹 줄
    u, v = X * m, Y * m
    L = 0.78 + 0.22 * np.sin(2 * np.pi * u / 0.0769)
    L *= 0.8 + 0.2 * groove(v / 1.0, 0.03)
    streak = noise(3, 7)[:, :] * 0.0 + np.repeat(noise(2, 8)[0:1, :], N, 0) * 0.06
    return tint(L * (1 + streak + 0.06 * fbm(3)), (0.03, 0.0, -0.02), 30)


def planks(m=2.0):          # 下見板(가로 판자) 0.2 m, 판 끝 이음 엇갈림, 판마다 색
    u, v = X * m, Y * m
    row = np.floor(v / 0.2)
    lap = 0.55 + 0.45 * np.clip(((v / 0.2) % 1.0) / 0.15, 0, 1)
    seg = np.floor(u / 1.0 + 0.37 * row)
    grain = 1 + 0.07 * noise(2, 9) * 0 + 0.08 * np.repeat(noise(1.5, 11), 1, 0)
    L = lap * (1 + 0.12 * cellv(seg, row, 7)) * (0.85 + 0.15 * groove(u / 1.0 + 0.37 * row, 0.004)) * grain
    return tint(L, (0.02, 0.0, -0.02), 40)


def boards_v(m=2.0):        # 세로 판자(板塀·문) 0.18 m
    u, v = X * m, Y * m
    col = np.floor(u / 0.1818)
    L = (0.6 + 0.4 * groove(u / 0.1818, 0.05)) * (1 + 0.12 * cellv(col, col * 0, 9)) * (1 + 0.08 * noise(1.5, 13))
    return tint(L, (0.02, 0.0, -0.02), 50)


def siding(m=2.0):          # 窯業系サイディング: 0.455 m 가로 이음 + 돌·벽돌 엠보스
    u, v = X * m, Y * m
    L = 0.6 + 0.4 * groove(v / 0.455, 0.02)
    row = np.floor(v / 0.0758)
    L *= 0.9 + 0.1 * groove(v / 0.0758, 0.05) * groove(u / 0.2273 + 0.5 * (row % 2), 0.03)
    return tint(L * (1 + 0.04 * fbm(4)), (0.0, 0.0, 0.0), 60)


def mortar(m=2.0):          # 모르타르(리신 뿜칠): 고운 결 + 큰 얼룩 + 실금
    L = 1 + 0.05 * noise(1.2, 15) + 0.07 * noise(40, 16) + 0.04 * noise(8, 17)
    crack = np.exp(-(noise(60, 18) * 14) ** 2) * (noise(90, 19) > 1.1)
    return tint(L * (1 - 0.15 * crack), (0.01, 0.0, -0.01), 70)


def tile(m=2.0):            # 二丁掛 타일 0.227×0.06 m, 막힌 줄눈
    u, v = X * m, Y * m
    row = np.floor(v / 0.0667)
    uu = u / 0.2353 + 0.5 * (row % 2)
    L = 0.65 + 0.35 * groove(v / 0.0667, 0.12) * groove(uu, 0.035)
    L *= 1 + 0.10 * cellv(np.floor(uu), row, 11)
    return tint(L, (0.03, 0.0, -0.03), 80)


def block(m=2.0):           # 콘크리트 블록 0.4×0.2 m(엇갈림), 줄눈 1 cm
    u, v = X * m, Y * m
    row = np.floor(v / 0.2)
    uu = u / 0.4 + 0.5 * (row % 2)
    L = 0.62 + 0.38 * groove(v / 0.2, 0.05) * groove(uu, 0.025)
    L *= (1 + 0.06 * cellv(np.floor(uu), row, 13)) * (1 + 0.06 * noise(1, 21) + 0.05 * noise(30, 22))
    return tint(L, (0.0, 0.0, 0.0), 90)


def ishizumi(m=4.0, n=90, seed=23):     # 野面·玉石 석축: 0.3~0.6 m 막돌, 굵은 그림자 줄눈
    r = rng(seed); P = r.random((n, 2))
    pts = np.stack([X.ravel(), Y.ravel()], 1)
    d1 = np.full(len(pts), 9.0); d2 = np.full(len(pts), 9.0); id1 = np.zeros(len(pts), int)
    for k, p in enumerate(P):
        dd = np.abs(pts - p); dd = np.minimum(dd, 1 - dd); d = np.hypot(dd[:, 0], dd[:, 1] * 1.25)
        m2 = d < d1
        d2 = np.where(m2, d1, np.minimum(d2, d)); id1 = np.where(m2, k, id1); d1 = np.minimum(d1, d)
    edge = ((d2 - d1) * m).reshape(N, N)
    stone = np.clip(edge / 0.05, 0, 1) ** 0.6
    per = (r.random(n) - 0.5)[id1].reshape(N, N)
    L = (0.35 + 0.65 * stone) * (1 + 0.25 * per) * (1 + 0.07 * noise(2, 24))
    moss = np.clip(noise(20, 25) - 0.6, 0, 1) * (1 - stone) + np.clip(noise(25, 26) - 1.2, 0, 1)
    out = tint(L, (0.01, 0.0, -0.01), 100)
    out[..., 0] *= 1 - 0.15 * moss; out[..., 2] *= 1 - 0.25 * moss
    return out


def kenchi(m=2.0):          # 間知石 谷積み: 마름모(45°) 0.35 m 돌, 가운데 볼록
    u, v = X * m, Y * m
    a, b = (u + v) / 0.25, (u - v) / 0.25
    ia, ib = np.floor(a), np.floor(b)
    fa, fb = a % 1.0, b % 1.0
    face = np.minimum(np.minimum(fa, 1 - fa), np.minimum(fb, 1 - fb))
    L = (0.45 + 0.55 * np.clip(face / 0.08, 0, 1)) * (0.9 + 0.1 * np.clip(face / 0.4, 0, 1))
    L *= (1 + 0.12 * cellv(ia, ib, 17)) * (1 + 0.06 * noise(1.5, 27))
    return tint(L, (0.0, 0.0, 0.01), 110)


def rc(m=3.6):              # 打放し 콘크리트: 0.9×1.8 m 거푸집 판, 세퍼 구멍 0.45 m, 흘러내린 얼룩
    u, v = X * m, Y * m
    L = (0.88 + 0.12 * groove(u / 0.9, 0.006)) * (0.9 + 0.1 * groove(v / 1.8, 0.004))
    L *= 1 + 0.05 * cellv(np.floor(u / 0.9), np.floor(v / 1.8), 19)
    hx = (u / 0.45) % 1.0 - 0.5; hy = ((v / 0.45) % 1.0) - 0.5
    L *= 1 - 0.45 * (np.hypot(hx, hy) < 0.035)
    streak = np.repeat(noise(4, 28)[0:1, :], N, 0) * (0.5 + 0.5 * Y) * 0.06
    return tint(L * (1 - streak + 0.05 * noise(30, 29) + 0.03 * noise(1, 30)), (0, 0, 0), 120)


def asphalt(m=2.0):
    L = 1 + 0.12 * noise(0.8, 31) + 0.06 * noise(6, 32) + 0.08 * noise(50, 33)
    return tint(L, (0, 0, 0), 130)


def concrete(m=2.0):        # 바닥 콘크리트(빗자루 결) + 2 m 줄눈
    u, v = X * m, Y * m
    L = (1 + 0.05 * np.repeat(noise(1, 34)[:, 0:1], N, 1) + 0.04 * noise(1, 35) + 0.07 * noise(40, 36)) * (0.75 + 0.25 * groove(u / 2.0, 0.004))
    return tint(L, (0, 0, 0), 140)


def pave(m=2.0):            # 돌 포장·돌계단·참도(0.3×0.6 m 엇갈림)
    u, v = X * m, Y * m
    row = np.floor(v / 0.3333)
    uu = u / 0.6667 + 0.5 * (row % 2)
    L = 0.5 + 0.5 * groove(v / 0.3333, 0.04) * groove(uu, 0.02)
    L *= (1 + 0.12 * cellv(np.floor(uu), row, 21)) * (1 + 0.06 * noise(1.2, 37))
    return tint(L, (0.0, 0.0, 0.0), 150)


def gravel(m=1.0):
    L = 1 + 0.25 * noise(1.5, 38) + 0.1 * noise(0.7, 39) + 0.05 * noise(30, 40)
    return tint(L, (0.02, 0.0, -0.02), 160)


def grass(m=2.0):
    L = 1 + 0.22 * noise(1.2, 41) + 0.15 * noise(20, 42)
    return tint(L, (0.03, 0.02, 0.03), 170)


def dirt(m=2.0):
    L = 1 + 0.12 * noise(1.5, 43) + 0.12 * noise(25, 44)
    return tint(L, (0.02, 0.02, 0.02), 180)


FAM = {"kawara": (2.0, kawara), "slate": (2.0, slate), "corrugated": (2.0, corrugated), "planks": (2.0, planks),
       "boards_v": (2.0, boards_v), "siding": (2.0, siding), "mortar": (2.0, mortar), "tile": (2.0, tile),
       "block": (2.0, block), "ishizumi": (4.0, ishizumi), "kenchi": (2.0, kenchi), "rc": (3.6, rc),
       "asphalt": (2.0, asphalt), "concrete": (2.0, concrete), "pave": (2.0, pave), "gravel": (1.0, gravel),
       "grass": (2.0, grass), "dirt": (2.0, dirt)}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/mats/tex"
    os.makedirs(out, exist_ok=True)
    meta = {}
    for k, (m, fn) in FAM.items():
        D = fn(m)
        D = D / D.reshape(-1, 3).mean(0)                           # 평균 1
        lin = np.clip(D * 0.5, 0, 1)
        srgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)
        Image.fromarray((srgb * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, k + ".png"))
        meta[k] = {"m": m}
    json.dump(meta, open(os.path.join(out, "fam.json"), "w"))
    print("wrote", len(meta), "textures to", out)
