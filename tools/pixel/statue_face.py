"""동상 얼굴의 높낮이 그림. 얼굴 앞에서 본 자리 (y 위, z 옆)마다 앞으로 얼마나 나왔는지를 0.5mm 칸으로 그린다.
눈 높이가 y 0, 턱 끝이 y -.12 쯤. 비율은 참고 사진 여러 장에서 쟀다: 갸름한 턱, 내리깐 눈, 가는 콧등, 작은 입."""
import numpy as np

STEP = .0005; YS = np.arange(-.150, .125, STEP); ZS = np.arange(-.110, .1101, STEP)


def curve(keys, n=36):
    """(자리, 값) 을 매끄럽게 잇는다"""
    k = np.array(sorted(keys)); y = np.interp(YS, k[:, 0], k[:, 1]); w = np.hanning(2 * n + 3)[1:-1]; w /= w.sum()
    return np.convolve(np.pad(y, n, mode="edge"), w, "valid")[:, None]


def relief():
    """높낮이 X 와 먹의 진하기 INK"""
    y, z = YS[:, None], ZS[None]; w = np.abs(z); g = lambda y0, z0, sy, sz: np.exp(-((y - y0) / sy) ** 2 - ((w - z0) / sz) ** 2); on = lambda v, s: 1 / (1 + np.exp(-v / s))
    # 바탕: 가운데 앞선, 옆 너비
    mid = curve([(.125, .066), (.105, .083), (.085, .0965), (.060, .1065), (.034, .1100), (.014, .1075), (-.004, .1075), (-.030, .1125), (-.053, .1180), (-.075, .1205), (-.096, .1195), (-.113, .1190), (-.122, .1140), (-.128, .1030), (-.134, .0850), (-.150, .0100)])
    wide = curve([(.125, .072), (.090, .081), (.050, .086), (.015, .0860), (-.015, .0845), (-.040, .0815), (-.062, .0755), (-.082, .0675), (-.098, .0580), (-.112, .0470), (-.124, .0350), (-.134, .0250), (-.150, .02)])
    q = np.clip(w / wide, 0, .999); X = mid - .094 * (1 - (1 - q ** 2.35) ** (1 / 2.0)); X = np.where(w < wide, X, mid - .094 - (w - wide) * 4)
    X = X + .0042 * g(-.030, .048, .022, .020) - .0024 * g(-.066, .046, .018, .016)      # 광대 아래 도톰한 뺨과 입가의 살짝 꺼진 자리
    X = X + .0026 * g(-.114, 0, .010, .014) - .0030 * g(-.0975, 0, .0045, .016)      # 작은 턱 끝과 아랫입술 밑
    X = X + .0022 * g(.031, .036, .0070, .024) - .0050 * g(.0055, .0290, .0125, .0170) - .0030 * g(.004, .0160, .0140, .0065)      # 눈썹뼈와 눈자리
    # 코: 가는 콧등이 곧게 내려와 작은 코끝에서 끝난다
    tall = curve([(.030, 0), (.016, .0012), (.004, .0058), (-.014, .0148), (-.030, .0235), (-.0385, .0302), (-.0430, .0306), (-.0468, .0240), (-.0505, .0095), (-.0540, .0010), (-.058, 0)], 9); thin = curve([(.030, .0120), (.010, .0072), (-.010, .0074), (-.028, .0088), (-.040, .0112), (-.050, .0112), (-.058, .010)], 10)
    X = X + tall * np.exp(-(w / thin) ** 2.0) + .0088 * g(-.0445, .0150, .0060, .0052) - .0016 * g(-.0445, .0212, .0070, .0026) - .0022 * g(-.0500, .0072, .0020, .0036)
    # 눈: 살짝 내리깐 눈. u 는 안쪽 눈구석 -1 에서 바깥 눈꼬리 +1
    u = (w - .0350) / .0178; a = np.clip(np.abs(u), 0, 1); up = .0050 * (1 - a ** 2.3) + .0011 * u; low = -.0056 * (1 - a ** 2.6) + .0011 * u; inside = on(up - y, .00045) * on(y - low, .00045) * on(1 - np.abs(u), .03)
    ball = .0070 * np.exp(-((y + .001) / .0135) ** 2 - (u / 1.02) ** 2); X = X + ball - .0021 * inside      # 눈알의 둥근 볼록함 위에 눈꺼풀이 얹힌다
    near = np.exp(-np.abs(u / 1.08) ** 6); X = X + near * (.0009 * np.exp(-((y - up - .0015) / .0013) ** 2) - .0013 * np.exp(-((y - .0066 + .0040 * u * u - up * .55) / .0010) ** 2) + .0006 * np.exp(-((y - low + .0013) / .0012) ** 2))
    iris = np.exp(-(((w - .0345) / .0050) ** 2 + ((y - .0004) / .0050) ** 2) ** 2) * inside; X = X - .0009 * iris
    bend = .0300 - .0052 * ((w - .031) / .022) ** 2 + .0012 * (w - .031) / .022; brow = np.exp(-((y - bend) / .0019) ** 2) * np.exp(-np.abs((w - .0350) / .0215) ** 5); X = X + .0007 * brow
    # 입: 작고 도톰하다. 입꼬리가 아주 조금 올라간다
    m = w / .0232; seam = -.0808 - .0009 * np.exp(-(w / .0050) ** 2) + .0010 * np.exp(-((w - .0085) / .006) ** 2) + .0010 * np.clip(m, 0, 1.2) ** 3; full = np.clip(1 - m ** 2.2, 0, 1); t1 = .0060 * full ** .75 * (1 - .20 * np.exp(-(w / .0034) ** 2)) + .0002; t2 = .0082 * full ** .85 + .0002
    v1, v2 = (y - seam) / t1, (seam - y) / t2; X = X + .0030 * full ** .6 * (np.where((v1 >= 0) & (v1 <= 1.4), np.clip(np.sin(np.clip(v1 * .86 + .10, 0, 1) * np.pi), 0, 1) ** .8, 0)) + .0036 * full ** .6 * (np.where((v2 > 0) & (v2 <= 1.3), np.clip(np.sin(np.clip(v2 * .88 + .10, 0, 1) * np.pi), 0, 1) ** .8, 0))
    line = np.exp(-((y - seam) / .0011) ** 2) * np.exp(-np.abs(m / 1.04) ** 7); X = X - .0024 * line - .0012 * g(-.0650, 0, .0075, .0026) + .0006 * g(-.0650, .0042, .0075, .0020) - .0012 * g(-.0800, .0245, .0045, .0035)
    lash = np.exp(-((y - up + .0002) / (.0011 + .0004 * np.clip(u, -1, 1))) ** 2) * np.exp(-np.abs((u - .03) / 1.10) ** 9)
    ink = np.maximum.reduce([.95 * lash, .80 * iris, .92 * line, .24 * brow, .55 * g(-.0512, .0074, .0016, .0036), .16 * np.exp(-((y - low) / .0009) ** 2) * near])
    for _ in range(2): X = (np.roll(X, 1, 0) + np.roll(X, -1, 0) + np.roll(X, 1, 1) + np.roll(X, -1, 1) + 4 * X) / 8
    return X.astype(np.float32), ink.astype(np.float32)


X, INK = relief()
def soft(T, n):
    k = np.hanning(n + 2)[1:-1]; k /= k.sum(); f = lambda v: np.convolve(np.pad(v, n // 2, mode="edge"), k, "valid"); return np.apply_along_axis(f, 1, np.apply_along_axis(f, 0, T))


BUMP = np.clip(.52 + 60 * (X - soft(X, 21)) + 9 * (X - soft(X, 71)), .12, .95).astype(np.float32)      # 도드라진 데와 꺼진 데
DY, DZ = np.gradient(X, STEP); LEAN = (1 / np.sqrt(1 + DY ** 2 + DZ ** 2)).astype(np.float32)


def read(T, y, z):
    a = np.clip((y - YS[0]) / STEP, 0, len(YS) - 1.001); b = np.clip((z - ZS[0]) / STEP, 0, len(ZS) - 1.001); i, j = a.astype(int), b.astype(int); s, t = a - i, b - j
    return T[i, j] * (1 - s) * (1 - t) + T[i + 1, j] * s * (1 - t) + T[i, j + 1] * (1 - s) * t + T[i + 1, j + 1] * s * t


def shape(c, t, sink=0.):
    """세상 자리에서 얼굴 겉면까지의 거리. sink 만큼 안으로 들인다"""
    def fn(x, y, z):
        p = [t[0, i] * (x - c[0]) + t[1, i] * (y - c[1]) + t[2, i] * (z - c[2]) for i in range(3)]; p = np.broadcast_arrays(*p)
        d = (p[0] - read(X, p[1], p[2])) * read(LEAN, p[1], p[2]); r = .012
        jaw = (-.1265 + (.112 - p[0]) * .36 - p[1]) * .941      # 턱 밑은 턱 끝에서 귀 쪽으로 비스듬히 올라간다
        d = np.where((d > -r) & (jaw > -r), np.hypot(np.maximum(d + r, 0), np.maximum(jaw + r, 0)) - r, np.maximum(d, jaw)); return np.maximum(d + sink, .016 - p[0])
    return fn
