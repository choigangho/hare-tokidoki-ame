"""가게 앞 GIF 묶기. python3 tools/pixel/gif.py 그림폴더 나올이름(확장자 없이) 컷 [뒤에 붙일 컷]
컷 하나면 가장 비슷한 두 장을 찾아 끝과 처음을 녹여 잇고, 둘이면 그냥 바꿔 끊는다. GIF 는 초당 15장, 같은 그림의 소리 없는 mp4 는 30장"""
import sys, glob, subprocess, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
d, out, *cuts = sys.argv[1:]; FADE = 16; SKIP = 14      # SKIP: 밝기가 자리 잡기 전의 첫 장들은 버린다(남은 차이는 고르게 맞춘다)
L = [[np.asarray(Image.open(f).convert("RGB")) for f in sorted(glob.glob(f"{d}/{c}_*.png"))[SKIP:]] for c in cuts]
LOOP = dict(g_ram=120, g_tai=120)      # 한가운데 사람의 동작이 되풀이되는 장 수. 없으면 비슷한 곳을 찾는다
# 되풀이가 다른 사람: 네모(x, y, x, y), 그 사람의 되풀이 장 수, 한 바퀴에 몇 번. 녹이면 몸이 둘로 보이므로 그 자리만 빠르기를 조금 바꿔 딱 맞춘다
PART = dict(g_tai=[((388, 272, 472, 384), 94, 1)], g_ram=[((380, 342, 460, 440), 68, 2), ((274, 228, 350, 308), 0, 0), ((588, 230, 618, 280), 0, 0)])      # 0 은 등과 풍경처럼 흔들리는 것: 갔다가 그대로 되돌아온다
def level(l):
    m = [f.mean() for f in l]; to = np.median(m); return [np.uint8((f * (to / k)).clip(0, 255) + .5) if abs(to / k - 1) > .001 else f for f, k in zip(l, m)]
L = [level(l) for l in L]
if len(L) == 1:
    F = L[0]; S = [np.asarray(Image.fromarray(f).resize((240, 135), 3)).astype(np.float32) for f in F]; best = None
    for n in [LOOP[cuts[0]]] if cuts[0] in LOOP else range(90, len(F) - FADE + 1, 2):      # 15장으로 솎아도 맞게 짝수
        for a in range(0, len(F) - FADE - n + 1):
            e = np.mean([np.abs(S[a + k] - S[a + n + k]).mean() for k in range(0, FADE, 3)]) * (1 + 6 / n)
            if best is None or e < best[0]: best = (e, a, n)
    e, a, n = best; print("처음 %d장부터 %d장, 이음새 차이 %.2f, 이웃한 장 차이 %.2f" % (a, n, e, np.mean([np.abs(x - y).mean() for x, y in zip(S, S[1:])])))
    G = [F[a + k] if k >= FADE else np.uint8(F[a + n + k] * (1 - (u := (k + 1) / (FADE + 1))) + F[a + k] * u + .5) for k in range(n)]
    for (x, y, X, Y), long, times in PART.get(cuts[0], []):
        m = np.zeros(F[0].shape[:2], np.uint8); m[y + 3:Y - 3, x + 3:X - 3] = 255; m = np.asarray(Image.fromarray(m).filter(ImageFilter.BoxBlur(3)))[y:Y, x:X, None] / 255.; R = [f[y:Y, x:X] for f in F]
        if not long:
            v = [np.abs(a.astype(int) - c).mean() for a, c in zip(R, R[1:])]; h = n // 2; b = min(range(1, len(v) - h), key=lambda k: max(v[k - 1], v[k], v[k + h - 1], v[k + h])); W = [b + h - abs(k - h) for k in range(n)]
        else: b = min(range(len(F) - long), key=lambda k: np.abs(R[k].astype(int) - R[k + long]).mean())
        if long: W = [b + int(k * long * times / n) % long for k in range(n)]
        for k in range(n): g = G[k].copy(); g[y:Y, x:X] = np.uint8(g[y:Y, x:X] * (1 - m) + R[W[k]] * m + .5); G[k] = g
else: G = [f for l in L for f in l]; n = [len(l) for l in L]
def palette(G, to):
    """흔한 갈색이 256 색을 다 차지해 작은 간판·화분·우산의 색이 바래지 않게, 드문 색도 제 몫을 준다"""
    A = np.stack(G[::6])[:, ::2, ::2].reshape(-1, 3); q = A.astype(int) >> 2; u, n = np.unique(q[:, 0] << 12 | q[:, 1] << 6 | q[:, 2], return_counts=True)
    c = (np.stack([u >> 12, u >> 6 & 63, u & 63], 1) * 4 + 2).astype(np.float32)[n > 2]; w = n[n > 2].astype(np.float32) ** .5
    far = np.full(len(c), 1e9, np.float32); K = [c[np.argmax(w)]]      # 멀리 떨어진 색부터 골라 시작하고, 무게 둔 평균으로 다듬는다
    while len(K) < 255: far = np.minimum(far, ((c - K[-1]) ** 2).sum(1)); K.append(c[np.argmax(far * w ** .5)])
    K = np.array(K)
    for _ in range(12):
        k = np.argmin((c ** 2).sum(1)[:, None] - 2 * c @ K.T + (K ** 2).sum(1), 1); s = np.bincount(k, w, 255)
        K = np.stack([np.where(s > 0, np.bincount(k, w * c[:, j], 255) / np.maximum(s, 1e-6), K[:, j]) for j in range(3)], 1).astype(np.float32)
    P = np.uint8(np.concatenate([K, K[:1]]).round().clip(0, 255)).reshape(16, 16, 3)
    Image.fromarray(P).save(to)
def calm(G):
    """GIF 는 안 바뀐 점을 건너뛰어 작아진다. 눈에 안 보이는 잔떨림만 있는 점은 가운데 값으로 붙박는다"""
    A = np.stack(G); r = (A.max(0).astype(int) - A.min(0)).max(-1); big = Image.fromarray(np.uint8(r > 16) * 255)
    m = np.asarray(big.filter(ImageFilter.BoxBlur(2))) > 60; m = np.asarray(Image.fromarray(np.uint8(m) * 255).filter(ImageFilter.MaxFilter(5))) > 0
    still = np.median(A[::3], 0).astype(np.uint8); print("움직이는 곳 %.0f%%" % (m.mean() * 100)); return [np.where(m[..., None], f, still) for f in A]
with tempfile.TemporaryDirectory() as t:
    for i, f in enumerate(G): Image.fromarray(f).save(f"{t}/{i:04d}.png", compress_level=1)
    C = calm(G[::2]) if len(L) == 1 else [f for l in L for f in calm(l[::2])]
    for i, f in enumerate(C): Image.fromarray(f).save(f"{t}/c{i:04d}.png", compress_level=1)
    palette(C, f"{t}/pal.png"); i = ["ffmpeg", "-v", "error", "-y", "-framerate", "30", "-i", f"{t}/%04d.png"]
    P = [subprocess.Popen(i + ["-c:v", "libx264", "-crf", "15", "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out + ".mp4"]),
        subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-framerate", "15", "-i", f"{t}/c%04d.png", "-i", f"{t}/pal.png", "-filter_complex", "[0][1]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle", "-loop", "0", out + ".gif"])]
    assert not any(p.wait() for p in P)
for x in (".gif", ".mp4"): print(Path(out + x).name, "%.1fMB" % (Path(out + x).stat().st_size / 1e6), len(G) / 30, "초")
