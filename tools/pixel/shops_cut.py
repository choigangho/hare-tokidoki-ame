"""다른 가게들의 세 편을 잇는다(그림만). 찍은 컷은 edit_shops.py 의 것이고, 세 편 모두 최종본의 시장 전경(edit.py 의 b01, 컷폴더의 b01.mp4)으로 시작해 그리로 돌아온다.    python3 tools/pixel/shops_cut.py side|hand|glow 컷폴더 나올.mp4 [너비] [소리.wav]
컷폴더에는 컷이름.mp4 (cut.py 가 묶은 것) 또는 컷이름_0000.png 들."""
import glob, itertools, json, os, subprocess, sys
from pathlib import Path
import numpy as np
from PIL import Image
FPS = 30
ease = lambda u: (lambda u: u * u * (3 - 2 * u))(min(1., max(0., u)))


class Clip:
    """컷 하나를 통째로 읽어 둔다. loop 면 끝의 여섯 장을 처음과 풀어 이어 되풀이한다"""
    def __init__(self, d, name, w, loop=False, most=None):
        h = w * 9 // 16; bits = sorted(glob.glob(f"{d}/{name}.mp4.[0-9][0-9]")); f = f"{d}/{name}.mp4"
        if bits and not os.path.exists(f): Path(f).write_bytes(b"".join(Path(b).read_bytes() for b in bits))
        if os.path.exists(f): raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-vf", f"scale={w}:{h}:flags=area", *(["-frames:v", str(most)] if most else []), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout; self.a = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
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
PAN_SIDE = 158      # 시장 전경이 왼쪽으로 돌기 시작하는 때에 홱 돌아 그 벽(북쪽 줄)으로 이어진다
def side(d, w):
    row = [(Clip(d, "b01", w, most=PAN_SIDE), -1), (Clip(d, "sideN4", w), 1), (Clip(d, "sideS3", w), 1)]      # 뒤의 수는 나갈 때 그림이 밀리는 쪽(왼쪽으로 돌면 그림은 오른쪽으로)
    for j, (me, go) in enumerate(row):
        came = row[j - 1][1]
        for i in range(me.n):
            im = me.at(i); q = me.n - 1 - i; u = max(0., 1 - i / WHIP) if i < WHIP else max(0., 1 - q / WHIP); v = u * u
            if v > .01:
                push = int(w * .42 * v); left = (go if q < WHIP else -came) > 0; im = slide(im, push) if left else slide(im[:, ::-1], push)[:, ::-1]; im = smear(im, w * .30 * v)
            yield im


# ── 손일: 칸이 하나씩 늘며 자리를 비킨다. 칸마다 [왼, 위, 너비, 높이] (0~1). 컷 안에서 볼 곳은 EYE(가로, 세로)
ALL = "tai ske pre clo bil but pha go sho ode bar sak".split()
NEW = dict(tai="2", pre="2", bil="2", sho="2", clo="2", bar="2", go="2")      # 자리를 바꿔 다시 찍은 컷
EYE = dict(tai=(.42, .55), ske=(.42, .5), pre=(.43, .5), clo=(.5, .5), bil=(.4, .5), but=(.5, .45), pha=(.42, .5), pan=(.5, .5), go=(.5, .5), sho=(.68, .5), ode=(.5, .5), bar=(.45, .45), sak=(.55, .5))
def rows(*lines):
    """줄마다 (높이, [(이름, 너비)…])"""
    out = {}; y = 0.
    for h, line in lines:
        x = 0.; tot = sum(q[1] for q in line)
        for n, k in line: out[n] = (x, y, k / tot, h); x += k / tot
        y += h
    return out
GRID = rows((1 / 3, [("tai", 1), ("clo", 1), ("bil", 1), ("ske", 1)]), (1 / 3, [("pre", 1), ("go", 1), ("ode", 1), ("pha", 1)]), (1 / 3, [("sho", 1), ("but", 1), ("sak", 1), ("bar", 1)]))
# 시장 전경(pan)이 가운데로 물러나며 둘레에 가게들이 들어서고, 끝에서는 열두 칸 한가운데에서 다시 자라 화면을 채운다
AROUND = rows((.3, [("clo", 1), ("bil", 1), ("go", 1), ("sho", 1)]), (.4, [("tai", 1), ("pan", 2), ("but", 1)]), (.3, [("pre", 1), ("ske", 1), ("sak", 1), ("ode", 1)]))
BALL = 12.6      # 당구만 화면을 채우는 때
# [때, 칸들, 새로 드는 칸이 들어오는 쪽]
PLAN = [(0., rows((1., [("pan", 1)]))), (2.1, AROUND), (3.7, rows((1., [("tai", 1)]))), (5.5, rows((1., [("tai", 3), ("pre", 2)]))), (7.2, rows((.58, [("tai", 3), ("pre", 2)]), (.42, [("clo", 1)]))), (9.0, rows((.55, [("clo", 1), ("pre", 1), ("sho", 1)]), (.45, [("tai", 3), ("ske", 2)]))),
        (10.8, rows((.4, [("clo", 1), ("pre", 1), ("sho", 1)]), (.6, [("tai", 1), ("but", 1.5), ("ske", 1)]))), (BALL, rows((1., [("bil", 1)]))), (15.0, rows((.5, [("bil", 3), ("go", 2)]), (.5, [("tai", 1), ("but", 1), ("ske", 1)]))),
        (16.7, rows((.36, [("clo", 1), ("pre", 1), ("bil", 1.3)]), (.64, [("sak", 1), ("go", 1), ("ode", 1.2)]))), (18.1, rows((1 / 3, [("tai", 1), ("clo", 1), ("bil", 1)]), (1 / 3, [("pre", 1), ("go", 1), ("ode", 1)]), (1 / 3, [("sho", 1), ("but", 1), ("sak", 1)]))), (19.4, GRID)]
BIG = ("tai", "pre", "clo", "bil")      # 화면을 가득 채우는 때가 있는 칸. 나머지는 너비의 3분의 2 를 넘지 않아 작게 읽는다(램)
END = 22.; MOVE = 9; GROW = 30      # GROW: 끝에서 전경이 자라 화면을 채우는 장수
def hand(d, w):
    clips = {n: Clip(d, "h_" + n + NEW.get(n, ""), w if n in BIG else w * 2 // 3, n != "bil") for n in ALL}; clips["pan"] = Clip(d, "b01", w, most=170); last = round(END * FPS); h = w * 9 // 16; g = max(2, round(w / 320)); 
    def off(r, t): cx = r[0] + r[2] / 2 - .5; cy = r[1] + r[3] / 2 - .5; return (r[0] + (1.1 if cx > .01 else -1.1 if cx < -.01 else 0) * (abs(cx) >= abs(cy)), r[1] + (1.1 if cy >= 0 else -1.1) * (abs(cx) < abs(cy)), r[2], r[3])
    for f in range(round(END * FPS)):
        k = max(j for j, q in enumerate(PLAN) if round(q[0] * FPS) <= f); now = PLAN[k][1]; was = PLAN[k - 1][1] if k else now; since = f - round(PLAN[k][0] * FPS); slow = k == 1; u = 1. if k == 0 else ease(since / 22) if slow else 1 - (1 - min(1., since / MOVE)) ** 3; im = np.full((h, w, 3), (14, 11, 10), np.uint8); draw = []
        for n in {**was, **now}:
            if n in was and n not in now:
                if u >= 1: continue
                a, b = was[n], was[n]      # 나가는 칸은 제자리에서 덮인다
            elif n in now and n not in was: a, b = now[n] if slow else off(now[n], 0), now[n]      # 전경이 물러날 때는 둘레의 가게가 이미 깔려 있다
            else: a, b = was[n], now[n]
            if u < 1 and n in was and n != "pan": draw.append((-1, n, was[n]))      # 옛 자리를 어둡게 깔아 검은 틈이 안 보이게
            draw.append(((n in now) + (n == "pan"), n, [a[i] + (b[i] - a[i]) * u for i in range(4)]))
        grow = f - (last - GROW)
        if grow >= 0: v = ease((grow + 1) / (GROW + 1)) ** 1.35; draw.append((3, "pan", (.5 - v / 2, .5 - v / 2, v, v)))
        for lay, n, r in sorted(draw, key=lambda q: (q[0], q[1])):
            x0, y0, x1, y1 = [round(v) for v in (r[0] * w + g / 2, r[1] * h + g / 2, (r[0] + r[2]) * w - g / 2, (r[1] + r[3]) * h - g / 2)]; pw, ph = x1 - x0, y1 - y0
            if pw < 4 or ph < 4 or x1 <= 0 or y1 <= 0 or x0 >= w or y0 >= h: continue
            i = f - round(BALL * FPS) + 9 if n == "bil" and f >= (BALL - 1) * FPS else 999 if n == "bil" else (grow if lay == 3 else f + GROW) if n == "pan" else f      # 전경은 끝에서 자라기 시작한 장부터 처음까지 끊기지 않고 흐른다
            src = clips[n].at(i); h0, w0 = src.shape[:2]; s = max(pw / w0, ph / h0); cw, ch = min(w0, pw / s), min(h0, ph / s); ex, ey = EYE[n]; cx = max(min(ex * w0 - cw / 2, w0 - cw), 0); cy = max(min(ey * h0 - ch / 2, h0 - ch), 0)
            t = np.asarray(Image.fromarray(src).resize((pw, ph), Image.BILINEAR if s < 1 else Image.NEAREST, box=(cx, cy, cx + cw, cy + ch), reducing_gap=2.)); t = (t * (.75 - .4 * u)).astype(np.uint8) if lay < 1 else t; X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h); im[Y0:Y1, X0:X1] = t[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
        yield im


# ── 저녁볕: 다음 가게의 밝은 곳부터 스며들며 넘어간다
GLOW = ["g_sun", "g_dag2", "g_sak", "g_flo3", "g_gol2", "g_clo2", "g_tea", "g_cur"]; SOAK = 36
PAN_GLOW = 132
def sunset(im, u):
    """전경의 불빛을 저녁볕 쪽으로 물들인다"""
    if u <= 0: return im
    x = im.astype(np.float32) / 255; L = x.mean(2, keepdims=True); warm = np.clip(x * (1.07, .96, .82) + L * L * np.float32((.07, .03, 0.)), 0, 1); return ((x * (1 - u) + warm * u) * 255).astype(np.uint8)
def glow(d, w):
    clips = [Clip(d, "b01", w, most=PAN_GLOW)] + [Clip(d, n, w) for n in GLOW]; pan = clips[0]; tone = lambda c, i: sunset(c.at(i), ease((i - 50) / 70)) if c is pan else c.at(i)
    def soak(a, b, u):
        L = (np.asarray(Image.fromarray(b).convert("L").resize((w // 8, w * 9 // 128)).resize((w, w * 9 // 16), Image.BICUBIC)) / 255.) ** .7; m = np.clip((u * 1.9 - (1 - L) * .9), 0, 1); m = (m * m * (3 - 2 * m))[..., None]; return (a * (1 - m) + b * m).astype(np.uint8)
    for j, me in enumerate(clips):
        before = clips[j - 1]
        for i in range(me.n - SOAK):
            if i >= SOAK: yield tone(me, i); continue
            yield soak(before.at(before.n - SOAK + i) if me is pan else tone(before, before.n - SOAK + i), pan.at(i) if me is pan else tone(me, i), (i + 1) / (SOAK + 1))


if __name__ == "__main__":
    kind, d, path = sys.argv[1:4]; w = int(sys.argv[4]) if len(sys.argv) > 4 else 1280; wav = sys.argv[5:6]; fr = {"side": side, "hand": hand, "glow": glow}[kind](d, w)
    V = json.loads((Path(__file__).resolve().parents[2] / "game/pixel/edit_shops.json").read_text())["shoot"]; LONG = dict(side=PAN_SIDE / FPS + V["sideN4"] + V["sideS3"], hand=END, glow=sum(round(V[n] * FPS) - SOAK for n in GLOW) / FPS + (PAN_GLOW - SOAK) / FPS)
    r = dict(side=WHIP, hand=0, glow=SOAK)[kind]; first = [next(fr) for _ in range(r)]      # 고리를 돌려 가장 또렷하고 꽉 찬 장을 첫 장(썸네일)으로
    if r and wav:
        q = subprocess.run(["ffmpeg", "-v", "error", "-i", wav[0], "-f", "s16le", "-ac", "2", "-ar", "48000", "-"], capture_output=True).stdout; y = np.frombuffer(q, np.int16).reshape(-1, 2)[:round(LONG[kind] * 48000)]; y = np.roll(y, -round(r / FPS * 48000), 0); wav = [path + ".wav"]
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ac", "2", "-ar", "48000", "-i", "-", wav[0]], input=y.tobytes())
    q = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{w * 9 // 16}", "-r", "30", "-i", "-", *(["-i", wav[0], "-af", "volume=%.1fdB,alimiter=limit=0.68:level=0" % dict(side=1.5, hand=0, glow=2.5)[kind], "-c:a", "aac", "-b:a", "256k", "-shortest"] if wav else []), "-c:v", "libx264", "-crf", "12" if w > 1300 else "17", "-preset", "medium", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", path], stdin=subprocess.PIPE)
    n = 0
    for im in itertools.chain(fr, first): q.stdin.write(np.ascontiguousarray(im).tobytes()); n += 1
    q.stdin.close(); print(kind, n, "장", "%.2f초" % (n / FPS), "맞음" if n == round(LONG[kind] * FPS) else "길이가 다름", "ffmpeg", q.wait())
