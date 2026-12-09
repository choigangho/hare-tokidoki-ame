"""마감용 작은 그림(game10/finish/tex/, 커밋함, 합쳐 수 MB 안):
  데칼  moss_band(벽 밑 이끼·흙 띠) · stain(물빼기 구멍 밑 물때) · dirt_edge(연석·벽 밑 흙때) · moss_wall(이끼 얼룩, 벽면·계단 위)
  덩굴  tuft_ivy(담쟁이 커튼, 벽 위에서 늘어지는 카드)
  풀    grass·fern·moss 포기(알파 카드, 한 장 = 아틀라스 아님)
  대체 표면(클라우드처럼 Fab 이 없을 때만 Mats10 이 씀): <fam>_B/N/ORM.png — 화강석·아스팔트·막돌·콘크리트·흙·풀
    python3 tools/finish/make_tex.py
결정적(씨앗 고정). 이어지는 무늬(주기 잡음)라 타일해도 이음매 없음.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game10/finish/tex")
R = np.random.default_rng(20261209)


def pnoise(n, scales=(4, 8, 16, 32, 64), amp=0.55, seed=0):
    """주기 잡음(타일됨): 낮은 주파수 격자를 FFT 로 늘려 더함. 0~1."""
    rg = np.random.default_rng(seed)
    out = np.zeros((n, n)); a = 1.0; tot = 0
    for s in scales:
        g = rg.random((s, s))
        F = np.fft.fft2(g); P = np.zeros((n, n), complex)
        h = s // 2
        P[:h, :h] = F[:h, :h]; P[:h, -h:] = F[:h, -h:]; P[-h:, :h] = F[-h:, :h]; P[-h:, -h:] = F[-h:, -h:]
        v = np.real(np.fft.ifft2(P)) * (n * n) / (s * s)
        v = (v - v.min()) / (np.ptp(v) + 1e-9)
        out += a * v; tot += a; a *= amp
    return out / tot


def save(name, arr, mode="RGB"):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8), mode).save(os.path.join(OUT, name + ".png"), optimize=True)


def normal_from(h, k=4.0):
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    n = np.dstack([-gx * k, gy * k, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def surfaces():
    n = 512
    specs = {   # fam: (밝기 평균, 색, 거칠기, 잡음 세기, 알갱이)
        "pave": ((0.56, 0.55, 0.52), 0.12, 0.05, 1.0),
        "asphalt": ((0.30, 0.30, 0.31), 0.18, 0.02, 2.0),
        "ishizumi": ((0.50, 0.49, 0.45), 0.18, 0.08, 0.6),
        "kenchi": ((0.55, 0.54, 0.51), 0.14, 0.06, 0.8),
        "concrete": ((0.58, 0.57, 0.54), 0.10, 0.03, 1.2),
        "block": ((0.60, 0.59, 0.56), 0.10, 0.03, 1.5),
        "rc": ((0.58, 0.57, 0.54), 0.10, 0.03, 1.2),
        "gravel": ((0.52, 0.50, 0.46), 0.25, 0.10, 3.0),
        "dirt": ((0.42, 0.37, 0.30), 0.2, 0.08, 1.0),
        "grass": ((0.36, 0.40, 0.25), 0.25, 0.12, 2.0),
        "oya": ((0.60, 0.58, 0.47), 0.16, 0.07, 2.6),          # 大谷石: 누런 회녹색, 갈색 구멍(ミソ) 박힘
    }
    for k, (fam, (col, var, mac, grain)) in enumerate(specs.items()):
        lo = pnoise(n, (4, 8, 16), 0.6, seed=k * 7 + 1)
        hi = pnoise(n, (64, 128, 256), 0.7, seed=k * 7 + 2)
        mid = pnoise(n, (16, 32), 0.6, seed=k * 7 + 3)
        h = lo * 0.3 + mid * 0.5 + hi * 0.2 * min(grain, 1.5) / 1.5
        speck = (R.random((n, n)) < 0.02 * grain) * R.uniform(-0.25, 0.25, (n, n))
        v = 1 + (lo - 0.5) * var * 2 + (mid - 0.5) * var * 1.2 + (hi - 0.5) * var * min(grain, 1.5) * 0.35 + speck * 0.3
        if fam == "grass":
            blades = pnoise(n, (128, 256), 0.8, seed=99)
            v *= 0.85 + 0.3 * blades
        if fam in ("pave", "kenchi", "ishizumi", "asphalt", "gravel", "oya"):
            # 알갱이(화강석 결정·골재): 밝고 어두운 점
            g = R.random((n, n))
            dots = np.where(g < 0.06, -0.22, np.where(g > 0.95, 0.18, 0.0))
            dots = np.array(Image.fromarray(((dots + 0.5) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))) / 255.0 - 0.5
            v = v + dots * (1.4 if fam == "asphalt" else 0.9)
        B = np.clip(np.dstack([v * c for c in col]), 0, 1)
        save(fam + "_B", B)
        save(fam + "_N", normal_from(h, 1.2 + 0.4 * grain))
        rough = np.clip(0.8 + (hi - 0.5) * 0.2, 0, 1)
        ao = np.clip(0.75 + lo * 0.25, 0, 1)
        save(fam + "_ORM", np.dstack([ao, rough, np.zeros_like(ao)]))


def decals():
    n = 256
    # 이끼·흙 띠: 아래(이미지 아래 = 땅) 진하고 위로 갈수록 흐려짐, 가장자리 잡음
    u = np.linspace(0, 1, n)[None, :].repeat(n, 0); v = np.linspace(0, 1, n)[:, None].repeat(n, 1)
    nz = pnoise(n, (4, 8, 16, 32), 0.6, seed=11); nz2 = pnoise(n, (16, 32, 64), 0.6, seed=12)
    fall = np.clip((v - 0.35 - (nz - 0.5) * 0.5) / 0.55, 0, 1) ** 1.4
    side = np.clip(np.minimum(u, 1 - u) / 0.12, 0, 1)
    a = np.clip(fall * side * (0.45 + 0.5 * nz2), 0, 0.7)
    moss = np.array([0.26, 0.31, 0.17]); soil = np.array([0.24, 0.21, 0.16])
    mix = np.clip(nz2 * 1.4 - 0.2, 0, 1)[..., None]
    col = moss * mix + soil * (1 - mix)
    save("moss_band", np.dstack([col[..., 0] + 0 * a, col[..., 1], col[..., 2], a]), "RGBA")
    # 물때: 가운데 세로줄 여러 가닥, 위(구멍) 진하고 아래로 흐려짐
    a = np.zeros((n, n))
    for _ in range(9):
        x0 = 0.5 + R.normal(0, 0.09); w = R.uniform(0.02, 0.07); L = R.uniform(0.5, 1.0)
        wig = (pnoise(n, (4, 8), 0.5, seed=int(R.integers(1e6)))[:, :1] - 0.5) * 0.06
        prof = np.exp(-((u - x0 - wig) / w) ** 2)
        fade = np.clip(1 - v / L, 0, 1) ** 0.8
        a = np.maximum(a, prof * fade * R.uniform(0.4, 0.9))
    a *= np.clip(v / 0.04, 0, 1)
    save("stain", np.dstack([np.full((n, n), 0.17), np.full((n, n), 0.17), np.full((n, n), 0.15), a * 0.85]), "RGBA")
    # 흙때(위에서 내려 찍음): 가장자리 흐린 얼룩
    r = np.hypot((u - 0.5) * 1.0, (v - 0.5) * 2.2)
    a = np.clip((0.5 - r) / 0.25, 0, 1) * (0.35 + 0.65 * nz) * np.clip(np.minimum(u, 1 - u) / 0.1, 0, 1)
    save("dirt_edge", np.dstack([np.full((n, n), 0.30), np.full((n, n), 0.26), np.full((n, n), 0.20), np.clip(a, 0, 0.75)]), "RGBA")
    # 이끼 얼룩(벽면·디딤돌 위): 가장자리 흐린 덩어리 여럿, 진한 초록 + 마른 노란 이끼 섞임
    n2 = 512
    u2 = np.linspace(0, 1, n2)[None, :].repeat(n2, 0); v2 = np.linspace(0, 1, n2)[:, None].repeat(n2, 1)
    big = pnoise(n2, (3, 6, 12), 0.6, seed=21); fine = pnoise(n2, (32, 64, 128), 0.7, seed=22)
    edge = np.clip(np.minimum(np.minimum(u2, 1 - u2), np.minimum(v2, 1 - v2)) / 0.18, 0, 1) ** 0.8
    a = np.clip((big * 0.75 + fine * 0.45 - 0.52) * 3.2, 0, 1) * edge
    mix = np.clip(pnoise(n2, (5, 10, 20), 0.6, seed=23) * 1.8 - 0.5, 0, 1)[..., None]
    dark = np.array([0.27, 0.34, 0.14]); dry = np.array([0.42, 0.44, 0.22])
    col = dark * mix + dry * (1 - mix)
    col = col * (0.8 + 0.4 * fine[..., None])
    save("moss_wall", np.dstack([col, np.clip(a, 0, 0.92)]), "RGBA")


def ivy():
    """담쟁이 커튼(알파 카드, 위 = 매달린 곳): 덩굴 줄기 여러 가닥이 위에서 아래로, 잎(오각 하트꼴)이 줄기 따라, 아래 끝 들쭉날쭉."""
    W, H = 512, 512
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rg = np.random.default_rng(77)
    cols = [(52, 74, 30), (66, 88, 36), (44, 62, 26), (78, 96, 42), (58, 70, 30)]
    for _ in range(26):
        x = rg.uniform(10, W - 10); L = rg.uniform(0.35, 1.0) * H; sway = rg.normal(0, 30)
        pts = [(x + sway * np.sin(t * 3.0 + rg.random()) * t, 4 + L * t) for t in np.linspace(0, 1, 24)]
        d.line(pts, fill=(60, 52, 34, 255), width=2)
        for k, (px, py) in enumerate(pts):
            for _j in range(3):
                r = rg.uniform(7, 15) * (1 - 0.35 * k / 24)
                cx, cy = px + rg.normal(0, 9), py + rg.normal(0, 6)
                ang = rg.uniform(0, 2 * np.pi)
                poly = [(cx + r * (0.6 + 0.4 * abs(np.cos(2.5 * t_))) * np.cos(t_ + ang), cy + r * (0.6 + 0.4 * abs(np.cos(2.5 * t_))) * np.sin(t_ + ang))
                        for t_ in np.linspace(0, 2 * np.pi, 11)[:-1]]
                c = cols[rg.integers(len(cols))]; sh = rg.uniform(0.8, 1.15)
                d.polygon(poly, fill=(int(c[0] * sh), int(c[1] * sh), int(c[2] * sh), 255))
    im.save(os.path.join(OUT, "tuft_ivy.png"), optimize=True)


def tufts():
    W, H = 256, 256
    for name, cols, nb, curl, lw in (("grass", [(88, 104, 52), (110, 122, 64), (72, 86, 44), (124, 120, 70)], 46, 0.35, 3),
                                    ("fern", [(64, 92, 44), (80, 108, 52), (56, 78, 38)], 9, 0.8, 2),
                                    ("moss", [(70, 90, 40), (92, 108, 52), (60, 76, 36)], 0, 0, 0)):
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        rg = np.random.default_rng(len(name))
        if name == "moss":
            for _ in range(900):
                x = W / 2 + rg.normal(0, 40); y = H - 8 - abs(rg.normal(0, 18))
                r = rg.uniform(2, 5); c = cols[rg.integers(len(cols))]
                d.ellipse([x - r, y - r, x + r, y + r], fill=(*c, 255))
        elif name == "fern":
            for _ in range(nb):
                ang = rg.uniform(-1.2, 1.2); L = rg.uniform(90, 200); c = cols[rg.integers(len(cols))]
                x, y = W / 2 + rg.normal(0, 6), H - 2.0
                pts = []
                for t in np.linspace(0, 1, 20):
                    a_ = ang * (0.4 + t * curl)
                    pts.append((x + np.sin(a_) * L * t, y - np.cos(a_) * L * t * (1 - 0.3 * t * t)))
                d.line(pts, fill=(*c, 255), width=2)
                for k, (px, py) in enumerate(pts[2:-1]):
                    s_ = (1 - k / 18) * 22
                    for sg in (-1, 1):
                        d.line([(px, py), (px + sg * s_, py - s_ * 0.35)], fill=(*c, 255), width=2)
        else:
            for _ in range(nb):
                x = W / 2 + rg.normal(0, 22); L = rg.uniform(70, 230); bend = rg.normal(0, 40)
                c = cols[rg.integers(len(cols))]
                pts = [(x + bend * t * t, H - 1 - L * t) for t in np.linspace(0, 1, 10)]
                for k in range(len(pts) - 1):
                    d.line([pts[k], pts[k + 1]], fill=(*c, 255), width=max(1, int(lw * (1 - k / 10)) + 1))
        im = im.filter(ImageFilter.SMOOTH)
        im.save(os.path.join(OUT, "tuft_%s.png" % name), optimize=True)


if __name__ == "__main__":
    surfaces(); decals(); tufts(); ivy()
    print("[tex]", sorted(os.listdir(OUT)))
