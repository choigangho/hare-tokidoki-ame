"""가게 앞에서 제자리로 도는 GIF. python3 tools/pixel/gif.py 그림폴더 나올.gif 컷      (그림은 초당 15장, 컷에 hop 2)
끝과 처음을 녹여 잇되, 사람은 녹이면 둘로 겹쳐 보이므로 PART 에 적은 네모는 제 되풀이에 맞춘다. 색은 장마다 따로 255 가지(ffmpeg 은 모두가 한 벌을 나눠 써서 색이 바랜다)"""
import sys, glob
from pathlib import Path
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageFilter
FADE = 8; SKIP = 7; LONG = 60      # SKIP: 밝기가 자리 잡기 전의 첫 장들은 버린다(남은 차이는 고르게 맞춘다). LONG: 한 바퀴 60장(4초)
# 네모(x, y, x, y)와 그 사람의 되풀이 장 수. None 은 재서 찾고(안 적은 것도 스스로 찾아 재 본다), 0 은 등과 풍경처럼 흔들리는 것이라 갔다가 그대로 되돌아온다
PART = dict(h_tai=[((254, 738, 356, 880), None)],
    h_ram=[((352, 836, 452, 960), None), ((450, 836, 500, 930), None), ((240, 372, 298, 420), None), ((398, 372, 538, 420), None), ((238, 714, 326, 806), 0), ((596, 712, 628, 772), 0)])
PART["h_gol"] = [(b, 0) for b in ((30, 490, 124, 612), (124, 500, 222, 622), (222, 510, 332, 640), (864, 480, 952, 605), (952, 500, 1042, 625))]
PART["h_tai1"] = []
PART["h_gol1"] = [(b, 0) for b in ((8, 90, 126, 234), (122, 110, 248, 260), (250, 120, 372, 280), (1046, 100, 1152, 236), (1152, 110, 1274, 260))]
PART["h_umb"] = [((98, 655, 470, 932), 0), ((60, 190, 604, 528), 0)]
PART["h_ode"] = [((346, 660, 434, 790), 0)]
PART["h_pre"] = [((84, 248, 650, 418), 0)]
PART["h_stu"] = [((695, 618, 830, 1020), 0)]
PART["h_sak"] = [((538, 486, 652, 616), 0)]
PART["h_dag"] = [(b, 0) for b in ((206, 478, 290, 632), (500, 522, 754, 612), (350, 530, 480, 645), (1186, 480, 1272, 632))]
PART["h_bar"] = [(b, 0) for b in ((393, 654, 596, 914), (246, 656, 356, 1034), (182, 226, 792, 418))]
PART["h_ske"] = [((379, 282, 516, 518), 0)]
PART["h_clo"] = [((270, 656, 398, 850), 0)]
PART["h_bag"] = [((288, 718, 393, 854), 0)]
PART["h_toy"] = [((358, 680, 812, 750), 0), ((362, 344, 562, 386), -1)]      # -1: 녹이지 않고 그대로(기차가 없는 때에 이어지므로)
LONGER = dict(h_toy=74)      # 기차가 다 지나갈 만큼 더 길게
CROP = dict(h_tlr=(30, 0, 670, 1080), h_tea=(36, 0, 910, 1080), h_ram=(8, 0, 912, 1080), h_tai=(0, 0, 668, 1080), h_gol=(24, 0, 1060, 1080))      # 옆에 걸친 표지판과 이웃집은 잘라 낸다
def best(c, w, n=255):
    """무게 둔 색들을 n 개로: 멀리 떨어진 색부터 골라 시작하고 무게 둔 평균으로 다듬는다"""
    if len(c) <= n: return np.concatenate([c, np.repeat(c[:1], n - len(c), 0)])
    far = np.full(len(c), 1e9, np.float32); K = [c[np.argmax(w)]]
    while len(K) < n: far = np.minimum(far, ((c - K[-1]) ** 2).sum(1)); K.append(c[np.argmax(far * w ** .5)])
    K = np.array(K)
    for _ in range(8):
        k = near(c, K); s = np.bincount(k, w, n); K = np.stack([np.where(s > 0, np.bincount(k, w * c[:, j], n) / np.maximum(s, 1e-6), K[:, j]) for j in range(3)], 1).astype(np.float32)
    return K
def near(c, K): return np.concatenate([np.argmin(-2 * q @ K.T + (K ** 2).sum(1), 1) for q in np.array_split(c.astype(np.float32), len(c) // 20000 + 1)])
def tally(px, bits=2):
    q = px.astype(np.int64) >> bits; u, k = np.unique(q[:, 0] << 16 | q[:, 1] << 8 | q[:, 2], return_counts=True)
    c = (np.stack([u >> 16, u >> 8 & 255, u & 255], 1) * 2 ** bits + 2 ** bits / 2 - .5).astype(np.float32); f = k > 1 if (k > 1).sum() > 255 else k > 0; return c[f], k[f].astype(np.float32) ** .5
B = np.array([[0,32,8,40,2,34,10,42],[48,16,56,24,50,18,58,26],[12,44,4,36,14,46,6,38],[60,28,52,20,62,30,54,22],[3,35,11,43,1,33,9,41],[51,19,59,27,49,17,57,25],[15,47,7,39,13,45,5,37],[63,31,55,23,61,29,53,21]]) / 64. - .5
def one(job):
    """한 장: 바뀐 네모만, 그 장만의 색 255 가지로. 안 바뀐 점은 비운다"""
    f, was, amp = job; h, w = f.shape[:2]; m = np.ones((h, w), bool) if was is None else (f != was).any(-1)
    if not m.any(): m[0, 0] = True
    ys, xs = np.where(m.any(1))[0], np.where(m.any(0))[0]; y, Y, x, X = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1; m = m[y:Y, x:X]; px = f[y:Y, x:X][m]
    K = best(*tally(px)).round().clip(0, 255); d = np.tile(B, (h // 8 + 1, w // 8 + 1))[y:Y, x:X][m]
    q = np.clip(px + d[:, None] * amp, 0, 255).astype(np.uint8); u, back = np.unique(q.astype(np.int64) @ [65536, 256, 1], return_inverse=True)
    k = near(np.stack([u >> 16, u >> 8 & 255, u & 255], 1), K)[back.ravel()]
    a = np.full(m.shape, 255, np.uint8); a[m] = k; im = Image.fromarray(a, "P"); im.putpalette(np.uint8(np.concatenate([K, [[0, 0, 0]]])).tobytes())
    return im, (int(x), int(y))
def write_gif(C, to, amp=5., cs=(7, 7, 6)):
    from PIL import GifImagePlugin as gp; from multiprocessing import Pool
    h, w = C[0].shape[:2]
    with Pool(3) as p: I = p.map(one, [(f, C[i - 1] if i else None, amp) for i, f in enumerate(C)], 1)
    with open(to, "wb") as o:
        o.write(b"GIF89a" + w.to_bytes(2, "little") + h.to_bytes(2, "little") + b"\x70\0\0" + b"\x21\xff\x0bNETSCAPE2.0\x03\x01\0\0\0")
        for i, (im, at) in enumerate(I):
            o.write(b"\x21\xf9\x04" + bytes([1 << 2 | (1 if i else 0)]) + cs[i % len(cs)].to_bytes(2, "little") + b"\xff\0")
            for b in gp.getdata(im, at, include_color_table=True): o.write(b)
        o.write(b";")
def level(l):
    m = [f.mean() for f in l]; to = np.median(m); return [np.uint8((f * (to / k)).clip(0, 255) + .5) if abs(to / k - 1) > .001 else f for f, k in zip(l, m)]
gap = lambda a, b: np.abs(a.astype(np.int16) - b).mean()
def blobs(F, a, n, big=34):
    """이음새에서 서로 많이 다른 자리들을 네모로. 사람이면 제 되풀이가 있고, 김이면 없다"""
    d = np.max([np.abs(F[a + k].astype(np.int16) - F[a + n + k]).max(-1) for k in range(0, FADE, 2)], 0); h, w = (v // 4 for v in d.shape); d = d[:h * 4, :w * 4].reshape(h, 4, w, 4).mean((1, 3)) > big
    d = np.asarray(Image.fromarray(np.uint8(d) * 255).filter(ImageFilter.MaxFilter(5))) > 0; seen = np.zeros_like(d); o = []
    for y, x in zip(*np.where(d)):
        if seen[y, x]: continue
        st = [(y, x)]; seen[y, x] = 1; P = []
        while st:
            v, u = st.pop(); P.append((v, u))
            for q, r in ((v + 1, u), (v - 1, u), (v, u + 1), (v, u - 1)):
                if 0 <= q < h and 0 <= r < w and d[q, r] and not seen[q, r]: seen[q, r] = 1; st.append((q, r))
        v, u = np.array(P).T
        if len(P) > 40: o.append((max(0, int(u.min()) * 4 - 14), max(0, int(v.min()) * 4 - 14), min(w * 4, int(u.max()) * 4 + 18), min(h * 4, int(v.max()) * 4 + 18)))
    return o
def loop(F, parts, n=LONG):
    S = [np.asarray(Image.fromarray(f).resize((240, 240), 3)) for f in F]; a = min(range(len(F) - FADE - n + 1), key=lambda a: sum(gap(S[a + k], S[a + n + k]) for k in range(0, FADE, 2)))
    print("처음 %d장, 이음새 차이 %.2f, 이웃한 장 차이 %.2f" % (a, gap(S[a], S[a + n]), np.mean([gap(x, y) for x, y in zip(S, S[1:])])))
    G = [F[a + k].copy() if k >= FADE else np.uint8(F[a + n + k] * (1 - (u := (k + 1) / (FADE + 1))) + F[a + k] * u + .5) for k in range(n)]
    parts = [(b, None) for b in blobs(F, a, n) if not any(b[0] < q[2] and q[0] < b[2] and b[1] < q[3] and q[1] < b[3] for q, _ in parts)] + list(parts)
    for (x, y, X, Y), long in parts:
        m = np.zeros(F[0].shape[:2], np.uint8); m[y + 3:Y - 3, x + 3:X - 3] = 255; m = np.asarray(Image.fromarray(m).filter(ImageFilter.BoxBlur(3)))[y:Y, x:X, None] / 255.; R = [f[y:Y, x:X] for f in F]
        v = [gap(p, q) for p, q in zip(R, R[1:])]; step = np.mean(v)
        if long is None:
            e = {k: np.mean([gap(R[i], R[i + k]) for i in range(0, len(R) - k)]) for k in range(20, 66)}; long = min(e, key=e.get); ok = e[long] < step * 1.9; print((x, y, X, Y), "되풀이 %d장 차이 %.2f 이웃 %.2f" % (long, e[long], step), "" if ok else "-> 녹인 채로 둠")
            if not ok or long == n: continue      # 한 바퀴와 같으면 녹여도 몸이 겹치지 않고 김도 안 튄다
        if long == -1: W = list(range(n))
        elif not long: h = n // 2; b = min(range(1, len(v) - h), key=lambda k: max(v[k - 1], v[k], v[k + h - 1], v[k + h])); W = [b + h - abs(k - h) for k in range(n)]
        else: b = min(range(len(F) - long), key=lambda k: gap(R[k], R[k + long])); c = max(1, round(n / long)); W = [b + int(k * long * c / n) % long for k in range(n)]
        for k in range(n): G[k][y:Y, x:X] = np.uint8(G[k][y:Y, x:X] * (1 - m) + R[W[k]] * m + .5)
    return G
def calm(G, tiny=5):
    """GIF 는 안 바뀐 점을 건너뛰어 작아진다. 눈에 안 보이는 잔떨림만 있는 점은 붙박고, 움직이는 곳도 거의 안 바뀐 점은 앞 장 그대로 둔다"""
    A = np.stack(G); r = (A.max(0).astype(int) - A.min(0)).max(-1); big = Image.fromarray(np.uint8(r > 16) * 255)
    m = np.asarray(big.filter(ImageFilter.BoxBlur(2))) > 60; m = np.asarray(Image.fromarray(np.uint8(m) * 255).filter(ImageFilter.MaxFilter(5))) > 0
    still = np.median(A[::2], 0).astype(np.uint8); print("움직이는 곳 %.0f%%" % (m.mean() * 100)); o = []
    for f in A: f = np.where(m[..., None], f, still); o.append(f if not o else np.where((np.abs(f.astype(np.int16) - o[-1]).max(-1) > tiny)[..., None], f, o[-1]))
    return o
if __name__ == "__main__":
    d, out, cut = sys.argv[1:]; F = level([np.asarray(Image.open(f).convert("RGB")) for f in sorted(glob.glob(f"{d}/{cut}_*.png"))[SKIP:]]); x, y, X, Y = CROP.get(cut, (0, 0, *F[0].shape[1::-1])); C = calm([f[y:Y, x:X] for f in loop(F, PART.get(cut, []), LONGER.get(cut, LONG))])
    write_gif(C, out); print(Path(out).name, "%.1fMB" % (Path(out).stat().st_size / 1e6), len(C) / 15, "초", C[0].shape[1::-1])
