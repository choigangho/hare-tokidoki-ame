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
    # 코밑을 짧게: 입과 턱을 조금 끌어 올린 자리에서 그린다
    y, z = np.interp(YS, [-.150, -.1130, -.0680, -.0450, -.012, .125], [-.165, -.1265, -.0808, -.052, -.012, .125])[:, None], ZS[None]; w = np.abs(z); g = lambda y0, z0, sy, sz: np.exp(-((y - y0) / sy) ** 2 - ((w - z0) / sz) ** 2); on = lambda v, s: 1 / (1 + np.exp(-v / s))
    # 바탕: 가운데 앞선, 옆 너비
    mid = curve([(.125, .066), (.105, .087), (.085, .1000), (.060, .1085), (.034, .1108), (.014, .1075), (-.004, .1070), (-.030, .1108), (-.053, .1140), (-.075, .1158), (-.096, .1132), (-.113, .1130), (-.122, .1085), (-.128, .0980), (-.134, .0800), (-.150, .0100)])
    wide = curve([(.125, .070), (.090, .078), (.050, .083), (.015, .0832), (-.015, .0818), (-.040, .0785), (-.062, .0715), (-.082, .0615), (-.098, .0500), (-.112, .0378), (-.124, .0260), (-.134, .0200), (-.150, .015)])
    q = np.clip(w / wide, 0, .999); X = mid - .094 * (1 - (1 - q ** 2.35) ** (1 / 2.0)); X = np.where(w < wide, X, mid - .094 - (w - wide) * 4)
    X = X + .0042 * g(-.030, .048, .022, .020) - .0024 * g(-.066, .046, .018, .016)      # 광대 아래 도톰한 뺨과 입가의 살짝 꺼진 자리
    X = X + .0026 * g(-.114, 0, .010, .014) - .0018 * g(-.0975, 0, .0055, .017)      # 작은 턱 끝과 아랫입술 밑
    X = X + .0022 * g(.031, .036, .0070, .024) - .0050 * g(.0055, .0290, .0125, .0170) - .0030 * g(.004, .0160, .0140, .0065)      # 눈썹뼈와 눈자리
    # 코: 가는 콧등이 곧게 내려와 작은 코끝에서 끝난다
    tall = curve([(.030, 0), (.016, .0010), (.004, .0050), (-.014, .0125), (-.028, .0184), (-.0365, .0226), (-.0410, .0230), (-.0455, .0172), (-.0500, .0060), (-.0535, .0004), (-.058, 0)], 11); thin = curve([(.030, .0120), (.010, .0084), (-.010, .0086), (-.028, .0096), (-.040, .0100), (-.050, .0094), (-.058, .010)], 10)
    X = X + tall * np.exp(-(w / thin) ** 2.0) + .0050 * g(-.0445, .0118, .0060, .0052) - .0010 * g(-.0445, .0212, .0070, .0026) - .0022 * g(-.0500, .0072, .0020, .0036)
    # 눈: 살짝 내리깐 눈. u 는 안쪽 눈구석 -1 에서 바깥 눈꼬리 +1
    u = (w - .0350) / .0196; a = np.clip(np.abs(u), 0, 1); up = .0064 * (1 - a ** 2.4) + .0016 * u; low = -.0059 * (1 - a ** 2.6) + .0016 * u; inside = on(up - y, .00045) * on(y - low, .00045) * on(1 - np.abs(u), .03)
    ball = .0070 * np.exp(-((y + .001) / .0135) ** 2 - (u / 1.02) ** 2); X = X + ball - .0021 * inside      # 눈알의 둥근 볼록함 위에 눈꺼풀이 얹힌다
    near = np.exp(-np.abs(u / 1.08) ** 6); X = X + near * (.0009 * np.exp(-((y - up - .0015) / .0013) ** 2) - .0013 * np.exp(-((y - .0066 + .0040 * u * u - up * .55) / .0010) ** 2) + .0006 * np.exp(-((y - low + .0013) / .0012) ** 2))
    iris = np.exp(-(((w - .0345) / .0054) ** 2 + ((y - .0016) / .0056) ** 2) ** 2) * inside; X = X - .0009 * iris
    bend = .0300 - .0052 * ((w - .031) / .022) ** 2 + .0012 * (w - .031) / .022; brow = np.exp(-((y - bend) / .0019) ** 2) * np.exp(-np.abs((w - .0350) / .0215) ** 5); X = X + .0007 * brow
    # 입: 작고 도톰하다. 입꼬리가 아주 조금 올라간다
    m = w / .0204; seam = -.0808 - .0009 * np.exp(-(w / .0050) ** 2) + .0010 * np.exp(-((w - .0085) / .006) ** 2) + .0017 * np.clip(m, 0, 1.2) ** 3; full = np.clip(1 - m ** 2.2, 0, 1); t1 = .0064 * full ** .75 * (1 - .20 * np.exp(-(w / .0034) ** 2)) + .0002; t2 = .0090 * full ** .85 + .0002
    v1, v2 = (y - seam) / t1, (seam - y) / t2; X = X + .0024 * full ** .8 * (np.where((v1 >= 0) & (v1 <= 1.4), np.clip(np.sin(np.clip(v1 * .86 + .10, 0, 1) * np.pi), 0, 1) ** .8, 0)) + .0032 * full ** .8 * (np.where((v2 > 0) & (v2 <= 1.3), np.clip(np.sin(np.clip(v2 * .88 + .10, 0, 1) * np.pi), 0, 1) ** .8, 0))
    line = np.exp(-((y - seam) / .0011) ** 2) * np.exp(-np.abs(m / 1.04) ** 7); X = X - .0024 * line - .0003 * g(-.0650, 0, .0075, .0032) - .0006 * g(-.0800, .0235, .0045, .0035)
    lash = np.exp(-((y - up + .0002) / (.0011 + .0005 * np.clip(u, -1, 1))) ** 2) * np.exp(-np.abs((u - .03) / 1.10) ** 9)
    ink = np.maximum.reduce([.95 * lash, .66 * iris, .80 * line * (.6 + .4 * np.clip(m, 0, 1)), .30 * brow, .26 * g(-.0500, .0074, .0015, .0034), .17 * ((v1 >= 0) & (v1 < 1) | (v2 > 0) & (v2 < 1)) * full ** .3, .16 * np.exp(-((y - low) / .0009) ** 2) * near])
    for _ in range(2): X = (np.roll(X, 1, 0) + np.roll(X, -1, 0) + np.roll(X, 1, 1) + np.roll(X, -1, 1) + 4 * X) / 8
    return X.astype(np.float32), ink.astype(np.float32)


X, INK = relief()
def soft(T, n):
    k = np.hanning(n + 2)[1:-1]; k /= k.sum(); f = lambda v: np.convolve(np.pad(v, n // 2, mode="edge"), k, "valid"); return np.apply_along_axis(f, 1, np.apply_along_axis(f, 0, T))


BUMP = np.clip(.52 + 60 * (X - soft(X, 21)) + np.maximum(9 * (X - soft(X, 71)), -.03), .12, .95).astype(np.float32)      # 도드라진 데와 꺼진 데
BUMP = np.where((YS[:, None] > .0095) & (INK < .05), np.maximum(BUMP, .50), BUMP).astype(np.float32)      # 눈썹과 눈 사이에 얼룩이 지지 않게
DY, DZ = np.gradient(X, STEP); LEAN = (1 / np.sqrt(1 + DY ** 2 + DZ ** 2)).astype(np.float32)


def read(T, y, z):
    a = np.clip((y - YS[0]) / STEP, 0, len(YS) - 1.001); b = np.clip((z - ZS[0]) / STEP, 0, len(ZS) - 1.001); i, j = a.astype(int), b.astype(int); s, t = a - i, b - j
    return T[i, j] * (1 - s) * (1 - t) + T[i + 1, j] * s * (1 - t) + T[i, j + 1] * (1 - s) * t + T[i + 1, j + 1] * s * t


def shape(c, t, sink=0.):
    """세상 자리에서 얼굴 겉면까지의 거리. sink 만큼 안으로 들인다"""
    def fn(x, y, z):
        p = [t[0, i] * (x - c[0]) + t[1, i] * (y - c[1]) + t[2, i] * (z - c[2]) for i in range(3)]; p = np.broadcast_arrays(*p)
        d = (p[0] - read(X, p[1], p[2])) * read(LEAN, p[1], p[2]); r = .012
        d = d + .012 * np.clip((.050 - p[0]) / .034, 0, 1) ** 2      # 턱뼈 뒤는 목으로 스러진다
        # 턱뼈: 턱 끝에서 뒤로 완만하게 올라가다 귀 밑 턱모서리에서 꺾여 귓불로 선다. 턱 밑살은 뼈보다 조금 들어간다
        back = .106 - p[0]; turn = np.logaddexp(0, (back - .066) / .009) * .009; jaw = (-.1130 + back * .27 + turn * 1.5 + .010 * np.clip(back / .035, 0, 1) * np.exp(-(p[2] / .030) ** 2) - p[1]) * np.where(back > .070, .62, .95); r = .012 + .010 * np.clip(back / .05, 0, 1)
        d = np.where((d > -r) & (jaw > -r), np.hypot(np.maximum(d + r, 0), np.maximum(jaw + r, 0)) - r, np.maximum(d, jaw)); return np.maximum(d + sink, .016 - p[0])
    return fn
