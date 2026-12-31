"""Reel.gd 가 찍은 장을 마무리한다: 넓은 빛 번짐, 불빛 둘레의 붉은 물, 어두운 곳은 푸르게 밝은 곳은 따뜻하게, 가장자리 어둡게.
    python3 tools/pixel/reel.py 받을폴더 그림.png …"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image


def box(a, n, axis):
    """이웃 2n+1 칸의 평균. 가장자리는 끝 칸을 늘려 쓴다."""
    pad = [(0, 0)] * 3; pad[axis] = (n + 1, n); c = np.cumsum(np.pad(a, pad, "edge"), axis, dtype=np.float64); k = 2 * n + 1
    return ((c[k:] - c[:-k]) if axis == 0 else (c[:, k:] - c[:, :-k])).astype(np.float32) / k


def blur(a, r):
    """크게 흐릴 때는 줄여서 흐리고 다시 키운다."""
    h, w, _ = a.shape; k = max(1, int(r / 5)); small = a[:h // k * k, :w // k * k].reshape(h // k, k, w // k, k, 3).mean((1, 3)); n = max(1, round(r / k * .6))
    for _ in range(3): small = box(box(small, n, 0), n, 1)
    return np.stack([np.asarray(Image.fromarray(small[..., c]).resize((w, h), Image.BICUBIC)) for c in range(3)], -1)


def finish(a):
    x = (a.astype(np.float32) / 255) ** 2.2; h, w, _ = x.shape; s = w / 1920
    l = x.max(-1, keepdims=True); hot = x * np.clip((l - .34) / .6, 0, 1)
    x = x + blur(hot, 10 * s) * .16 + blur(hot, 46 * s) * .20 + blur(hot, 150 * s) * .24 * np.array([1.15, .82, .62], np.float32)
    x = x * 1.16; x = x * (1 + x / 2.6) / (1 + x)       # 밝은 곳이 하얗게 뭉개지지 않게 눌러 준다
    y = np.clip(x * 1.28, 0, 1) ** (1 / 2.2); l = (y @ np.array([.3, .59, .11], np.float32))[..., None]
    y = y + (1 - np.clip(l / .42, 0, 1)) * np.array([-.010, .001, .022], np.float32) + np.clip((l - .4) / .6, 0, 1) * np.array([.022, .006, -.022], np.float32)
    y = l + (y - l) * 1.12; y = y + (y - .40) * .12
    v, u = np.mgrid[0:h, 0:w].astype(np.float32); e = ((u / w - .5) ** 2 * 1.1 + (v / h - .5) ** 2)[..., None]
    return (np.clip(y * (1 - np.clip(e - .16, 0, 1) * .55), 0, 1) * 255 + .5).astype(np.uint8)


def one(j): Image.fromarray(finish(np.asarray(Image.open(j[0]).convert("RGB")))).save(j[1]); return j[1]


if __name__ == "__main__":
    out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
    with Pool(4) as p: [print(k) for k in p.imap(one, [(f, str(out / Path(f).name)) for f in sys.argv[2:]])]
