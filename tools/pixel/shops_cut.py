"""다른 가게들의 세 편을 잇는다(그림만). 찍은 컷은 edit_shops.py 의 것.    python3 tools/pixel/shops_cut.py side|hand|glow 컷폴더 나올.mp4 [너비] [소리.wav]
컷폴더에는 컷이름.mp4 (cut.py 가 묶은 것) 또는 컷이름_0000.png 들."""
import glob, os, subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image
FPS = 30
ease = lambda u: (lambda u: u * u * (3 - 2 * u))(min(1., max(0., u)))


class Clip:
    """컷 하나를 통째로 읽어 둔다. loop 면 끝의 여섯 장을 처음과 풀어 이어 되풀이한다"""
    def __init__(self, d, name, w, loop=False):
        h = w * 9 // 16; bits = sorted(glob.glob(f"{d}/{name}.mp4.[0-9][0-9]")); f = f"{d}/{name}.mp4"
        if bits and not os.path.exists(f): Path(f).write_bytes(b"".join(Path(b).read_bytes() for b in bits))
        if os.path.exists(f): raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-vf", f"scale={w}:{h}:flags=area", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout; self.a = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
        else: self.a = np.stack([np.asarray(Image.open(p).convert("RGB").resize((w, h), Image.BOX)) for p in sorted(glob.glob(f"{d}/{name}_[0-9]*.png"))])
        self.loop = loop; self.n = len(self.a)

    def at(self, i):
        if not self.loop: return self.a[min(max(i, 0), self.n - 1)]
        m = self.n - 6; i %= m
        if i >= 6: return self.a[i]
        u = (i + 1) / 7; return (self.a[i] * u + self.a[m + i] * (1 - u)).astype(np.uint8)


# ── 옆으로 한 바퀴: 두 줄을 홱 도는 자리에서 잇는다. 도는 동안은 옆으로 번진 그림이 빠르게 밀려 나간다
WHIP = 7
def smear(im, px):
    if px < 2: return im
    k = int(px); a = np.concatenate([im[:, :1].repeat(k, 1), im, im[:, -1:].repeat(k, 1)], 1).astype(np.float32); s = np.cumsum(a, 1); return ((s[:, k:k + im.shape[1]] * 0 + s[:, k + k // 2:k + k // 2 + im.shape[1]] - s[:, k - (k - k // 2):k - (k - k // 2) + im.shape[1]]) / k).astype(np.uint8)
def slide(im, dx):
    dx = int(dx); w = im.shape[1]; return np.concatenate([im[:, dx:], im[:, ::-1][:, :dx]], 1) if dx else im      # 밀려난 자리는 거울로 메운다(번져서 안 보임)
def side(d, w):
    a, b = Clip(d, "sideS3", w), Clip(d, "sideN4", w); out = []
    for me in (a, b):
        for i in range(me.n):
            im = me.at(i); q = me.n - 1 - i; u = max(0., 1 - i / WHIP) if i < WHIP else max(0., 1 - q / WHIP); v = u * u
            if v > .01:
                push = int(w * .42 * v); im = slide(im, push) if q < WHIP else slide(im[:, ::-1], push)[:, ::-1]; im = smear(im, w * .30 * v)
            out.append(im)
    return out


# ── 손일: 칸이 하나씩 늘며 자리를 비킨다. 칸마다 [왼, 위, 너비, 높이] (0~1). 컷 안에서 볼 곳은 EYE(가로, 세로)
ALL = "tai ske pre clo bil but pha go sho ode bar sak".split()
NEW = dict(tai="2", pre="2", bil="2", sho="2", clo="2", bar="2", go="2")      # 자리를 바꿔 다시 찍은 컷
EYE = dict(tai=(.42, .55), ske=(.42, .5), pre=(.58, .5), clo=(.5, .5), bil=(.4, .5), but=(.5, .45), pha=(.42, .5), go=(.5, .5), sho=(.68, .5), ode=(.5, .5), bar=(.45, .45), sak=(.55, .5))
def rows(*lines):
    """줄마다 (높이, [(이름, 너비)…])"""
    out = {}; y = 0.
    for h, line in lines:
        x = 0.; tot = sum(q[1] for q in line)
        for n, k in line: out[n] = (x, y, k / tot, h); x += k / tot
        y += h
    return out
GRID = rows((1 / 3, [("tai", 1), ("clo", 1), ("bil", 1), ("ske", 1)]), (1 / 3, [("pre", 1), ("go", 1), ("ode", 1), ("pha", 1)]), (1 / 3, [("sho", 1), ("but", 1), ("sak", 1), ("bar", 1)]))
BALL = 10.8      # 당구만 화면을 채우는 때
# [때, 칸들, 새로 드는 칸이 들어오는 쪽]
PLAN = [(0., GRID), (1.6, rows((1., [("tai", 1)]))), (3.6, rows((1., [("tai", 3), ("pre", 2)]))), (5.4, rows((.58, [("tai", 3), ("pre", 2)]), (.42, [("clo", 1)]))), (7.2, rows((.55, [("clo", 1), ("pre", 1), ("sho", 1)]), (.45, [("tai", 3), ("ske", 2)]))),
        (9.0, rows((.4, [("clo", 1), ("pre", 1), ("sho", 1)]), (.6, [("tai", 1), ("but", 1.5), ("ske", 1)]))), (BALL, rows((1., [("bil", 1)]))), (13.2, rows((.5, [("bil", 3), ("go", 2)]), (.5, [("tai", 1), ("but", 1), ("ske", 1)]))),
        (14.9, rows((.36, [("clo", 1), ("pre", 1), ("bil", 1.3)]), (.64, [("sak", 1), ("go", 1), ("ode", 1.2)]))), (16.3, rows((1 / 3, [("tai", 1), ("clo", 1), ("bil", 1)]), (1 / 3, [("pre", 1), ("go", 1), ("ode", 1)]), (1 / 3, [("sho", 1), ("but", 1), ("sak", 1)]))), (17.6, GRID)]
END = 20.; MOVE = 9
def hand(d, w):
    clips = {n: Clip(d, "h_" + n + NEW.get(n, ""), w, n != "bil") for n in ALL}; h = w * 9 // 16; g = max(2, round(w / 320)); out = []; born = {}      # born: 칸이 이번에 처음 뜬 때(당구는 치기 직전부터)
    def off(r, t): cx = r[0] + r[2] / 2 - .5; cy = r[1] + r[3] / 2 - .5; return (r[0] + (1.1 if cx > .01 else -1.1 if cx < -.01 else 0) * (abs(cx) >= abs(cy)), r[1] + (1.1 if cy >= 0 else -1.1) * (abs(cx) < abs(cy)), r[2], r[3])
    for f in range(round(END * FPS)):
        k = max(j for j, q in enumerate(PLAN) if round(q[0] * FPS) <= f); now = PLAN[k][1]; was = PLAN[k - 1][1] if k else GRID; since = f - round(PLAN[k][0] * FPS); u = 1. if k == 0 else 1 - (1 - min(1., since / MOVE)) ** 3; im = np.full((h, w, 3), (14, 11, 10), np.uint8); draw = []
        for n in {**was, **now}:
            if n in was and n not in now:
                if u >= 1: continue
                a, b = was[n], was[n]      # 나가는 칸은 제자리에서 덮인다
            elif n in now and n not in was: a, b = off(now[n], 0), now[n]
            else: a, b = was[n], now[n]
            if u < 1 and n in was: draw.append((-1, n, was[n]))      # 옛 자리를 어둡게 깔아 검은 틈이 안 보이게
            draw.append((n in now, n, [a[i] + (b[i] - a[i]) * u for i in range(4)]))
        for lay, n, r in sorted(draw, key=lambda q: (q[0], q[1])):
            x0, y0, x1, y1 = [round(v) for v in (r[0] * w + g / 2, r[1] * h + g / 2, (r[0] + r[2]) * w - g / 2, (r[1] + r[3]) * h - g / 2)]; pw, ph = x1 - x0, y1 - y0
            if pw < 4 or ph < 4 or x1 <= 0 or y1 <= 0 or x0 >= w or y0 >= h: continue
            i = f - round(BALL * FPS) + 9 if n == "bil" and f >= (BALL - 1) * FPS else 999 if n == "bil" else f + (round(END * FPS) if f < PLAN[1][0] * FPS + MOVE and n not in PLAN[1][1] else 0);      # 첫 전경은 끝의 전경에서 그대로 이어진다
            src = clips[n].at(i); s = max(pw / w, ph / h); cw, ch = min(w, pw / s), min(h, ph / s); ex, ey = EYE[n]; cx = max(min(ex * w - cw / 2, w - cw), 0); cy = max(min(ey * h - ch / 2, h - ch), 0)
            t = np.asarray(Image.fromarray(src).resize((pw, ph), Image.BILINEAR if s < 1 else Image.NEAREST, box=(cx, cy, cx + cw, cy + ch), reducing_gap=2.)); t = (t * (.75 - .4 * u)).astype(np.uint8) if lay < 1 else t; X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h); im[Y0:Y1, X0:X1] = t[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
        out.append(im)
    return out


# ── 저녁볕: 다음 가게의 밝은 곳부터 스며들며 넘어간다
GLOW = ["g_sun", "g_dag2", "g_sak", "g_flo2", "g_gol2", "g_clo2", "g_tea", "g_cur"]; SOAK = 36
def glow(d, w):
    clips = [Clip(d, n, w) for n in GLOW]; out = []
    def soak(a, b, u):
        L = (np.asarray(Image.fromarray(b).convert("L").resize((w // 8, w * 9 // 128)).resize((w, w * 9 // 16), Image.BICUBIC)) / 255.) ** .7; m = np.clip((u * 1.9 - (1 - L) * .9), 0, 1); m = (m * m * (3 - 2 * m))[..., None]; return (a * (1 - m) + b * m).astype(np.uint8)
    for j, me in enumerate(clips):
        before = clips[j - 1]
        for i in range(me.n - SOAK): out.append(soak(before.at(before.n - SOAK + i), me.at(i), (i + 1) / (SOAK + 1)) if i < SOAK else me.at(i))
    return out


if __name__ == "__main__":
    kind, d, path = sys.argv[1:4]; w = int(sys.argv[4]) if len(sys.argv) > 4 else 1280; wav = sys.argv[5:6]; fr = {"side": side, "hand": hand, "glow": glow}[kind](d, w)
    r = dict(side=400, hand=0, glow=SOAK)[kind]; fr = fr[r:] + fr[:r]      # 고리를 돌려 가장 또렷하고 꽉 찬 장을 첫 장(썸네일)으로
    if r and wav:
        q = subprocess.run(["ffmpeg", "-v", "error", "-i", wav[0], "-f", "s16le", "-ac", "2", "-ar", "48000", "-"], capture_output=True).stdout; y = np.frombuffer(q, np.int16).reshape(-1, 2)[:round(len(fr) / FPS * 48000)]; y = np.roll(y, -round(r / FPS * 48000), 0); wav = ["/tmp/_roll.wav"]
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ac", "2", "-ar", "48000", "-i", "-", wav[0]], input=y.tobytes())
    q = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{w * 9 // 16}", "-r", "30", "-i", "-", *(["-i", wav[0], "-af", "volume=%.1fdB,alimiter=limit=0.84:level=0" % dict(side=1.5, hand=0, glow=2.5)[kind], "-c:a", "aac", "-b:a", "256k", "-shortest"] if wav else []), "-c:v", "libx264", "-crf", "17", "-preset", "medium", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", path], stdin=subprocess.PIPE)
    for im in fr: q.stdin.write(np.ascontiguousarray(im).tobytes())
    q.stdin.close(); print(kind, len(fr), "장", "%.2f초" % (len(fr) / FPS), "ffmpeg", q.wait())
