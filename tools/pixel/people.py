"""사람 도트. 뼈대를 세워 동작마다, 보는 방향마다 한 점씩 따로 찍는다(1 m 에 96점).
색은 일곱 단으로만 칠하고, 점마다 면이 보는 방향도 함께 남겨(.norm) 게임 속 등불이 몸의 굴곡을 따라 닿게 한다."""
import os, colorsys, json, math
from multiprocessing import Pool
import numpy as np
from PIL import Image
from brush import ART

PPM = 96
W, H, FOOT = 116, 188, 6      # 한 칸의 크기, 발바닥 아래 남기는 점
SUN = np.array([-.5, .72, .55]); SUN = SUN / np.linalg.norm(SUN)
V = lambda *a: np.array(a, float)
N_ = np.random.default_rng(3).random((64, 64))


def noise(x, y):
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi; fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    g = lambda i, j: N_[(yi + j) % 64, (xi + i) % 64]
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy


def ramp(hexed):
    """바탕색 하나에서 일곱 단을 뽑는다. 그늘은 자줏빛 쪽, 볕은 노란 쪽으로 조금씩 돈다."""
    r, g, b = (int(hexed[i:i + 2], 16) / 255 for i in (0, 2, 4))
    m = .3 * r + .55 * g + .15 * b; r, g, b = ((m + (q - m) * .74) * w for q, w in ((r, .97), (g, .91), (b, .80)))      # 물 빠지고 볕에 익은 색
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    out = []
    for k in range(7):
        t = (k - 4) / 4.
        c = np.array(colorsys.hsv_to_rgb(h, min(1, s * (1 - .22 * t)), min(1, v * (1 + (.78 if t < 0 else .62) * t))))
        c = c * (1 - .20 * max(0, -t)) + np.array([.17, .09, .13]) * .20 * max(0, -t) * (.4 + v)
        out.append(c + np.array([.05, .03, -.01]) * max(0, t))
    return (np.clip(out, 0, 1) * 255).astype(np.uint8)


class Figure:
    def __init__(self, yaw):
        self.c, self.s = math.cos(yaw), math.sin(yaw)
        self.z = np.full((H, W), -9.); self.n = np.zeros((H, W, 3)); self.m = np.full((H, W), -1)
        self.f = np.zeros((H, W)); self.kept = []; self.mats = []; self.part = np.full((H, W), -1); self.k = 0
        self.uv = np.zeros((H, W, 3))

    def view(self, p): return V(p[0] * self.c + p[2] * self.s, p[1], -p[0] * self.s + p[2] * self.c)

    def spot(self, p):
        q = self.view(p); return W / 2 + q[0] * PPM, H - FOOT - q[1] * PPM, q[2]

    def mat(self, name):
        if name not in self.mats: self.mats.append(name)
        return self.mats.index(name)

    def grid(self, x0, x1, y0, y1):
        a, b = max(0, int(W / 2 + x0 * PPM) - 1), min(W, int(W / 2 + x1 * PPM) + 2)
        c, d = max(0, int(H - FOOT - y1 * PPM) - 1), min(H, int(H - FOOT - y0 * PPM) + 2)
        if a >= b or c >= d: return None
        x = (np.arange(a, b) + .5 - W / 2) / PPM; y = (H - FOOT - np.arange(c, d) - .5) / PPM
        return (slice(c, d), slice(a, b)), *np.meshgrid(x, y)

    def put(self, box, hit, z, n, mat, fold, uv=None):
        hit = hit & (z > self.z[box])
        self.z[box][hit] = z[hit]; self.m[box][hit] = self.mat(mat); self.part[box][hit] = self.k
        for i in range(3): self.n[box][..., i][hit] = n[i][hit]
        self.f[box][hit] = fold[hit] if fold is not None else 0
        if uv is not None:
            for i in range(3): self.uv[box][..., i][hit] = uv[i][hit]
        self.k += 1

    def limb(self, a, b, ra, rb, mat, fold=0., seed=0, push=0.):
        A, B = self.view(a), self.view(b); r = max(ra, rb)
        g = self.grid(min(A[0], B[0]) - r, max(A[0], B[0]) + r, min(A[1], B[1]) - r, max(A[1], B[1]) + r)
        if not g: return
        box, x, y = g; d = B - A; l2 = d[0] ** 2 + d[1] ** 2
        t0 = np.clip(((x - A[0]) * d[0] + (y - A[1]) * d[1]) / max(l2, 1e-6), 0, 1)
        best = np.full(x.shape, -9.); nn = [np.zeros(x.shape) for _ in range(3)]
        for t in ([t0, t0 * 0, t0 * 0 + 1] if l2 < (d[2] ** 2) * 2 else [t0]):
            rr = ra + (rb - ra) * t; cx, cy, cz = A[0] + d[0] * t, A[1] + d[1] * t, A[2] + d[2] * t
            q = rr ** 2 - (x - cx) ** 2 - (y - cy) ** 2; h = np.sqrt(np.maximum(q, 0)); z = np.where(q > 0, cz + h, -9.)
            up = z > best; best = np.where(up, z, best)
            for i, v in enumerate([(x - cx) / rr, (y - cy) / rr, h / rr]): nn[i] = np.where(up, v, nn[i])
        f = None
        if fold:
            L = math.sqrt(l2) + 1e-4; u = ((x - A[0]) * d[0] + (y - A[1]) * d[1]) / L; w = ((x - A[0]) * -d[1] + (y - A[1]) * d[0]) / L
            f = (noise(u * 26 + seed * 7.3 + w * 14, w * 16 + seed * 3.1 + 9) - .5) * fold
        self.put(box, best > -8, best + push, nn, mat, f)

    def stack(self, a, b, prof, mat, fold=0., seed=0, turn=0., clip=None, push=0.):
        """배·머리처럼 가로로 자르면 타원인 몸. prof 는 [(높이 비율, 옆 반지름, 앞뒤 반지름)]"""
        A, B = self.view(a), self.view(b); R = max(max(p[1], p[2]) for p in prof)
        g = self.grid(min(A[0], B[0]) - R, max(A[0], B[0]) + R, A[1], B[1])
        if not g: return
        box, x, y = g; t = np.clip((y - A[1]) / (B[1] - A[1]), 0, 1)
        ts = [p[0] for p in prof]; rx = np.interp(t, ts, [p[1] for p in prof]); rz = np.interp(t, ts, [p[2] for p in prof])
        c = self.c * math.cos(turn) - self.s * math.sin(turn); s = self.s * math.cos(turn) + self.c * math.sin(turn)      # 얼굴과 어깨가 도는 쪽과 같게. 거꾸로 돌아서 고개를 크게 돌리면 머리카락이 얼굴을 덮었다
        sx = x - A[0] - (B[0] - A[0]) * t; cz = A[2] + (B[2] - A[2]) * t
        aa = (s / rx) ** 2 + (c / rz) ** 2; bb = sx * (-c * s / rx ** 2 + s * c / rz ** 2); cc = (sx * c / rx) ** 2 + (sx * s / rz) ** 2 - 1
        q = bb * bb - aa * cc; root = np.sqrt(np.maximum(q, 0))
        hit = (q > 0) & (y >= A[1]) & (y <= B[1])
        res = None
        for sign in ([1, -1] if clip else [1]):
            z = (-bb + sign * root) / aa; px, pz = sx * c - z * s, sx * s + z * c
            nx, nz = px / rx ** 2, pz / rz ** 2
            vx, vz = nx * c + nz * s, -nx * s + nz * c
            dr = np.gradient((rx + rz) / 2, axis=0) * PPM if len(prof) > 1 and x.shape[0] > 1 else 0 * x
            L = np.sqrt(vx ** 2 + vz ** 2) + 1e-6; vy = np.clip(dr, -1.5, 1.5); M_ = np.sqrt(1 + vy ** 2)
            h2 = hit & (clip(px, y - A[1], pz) if clip else True)
            f = (noise(px * 22 + seed * 5 + t * 3, t * 5 + pz * 9 + seed) - .5) * fold if fold else None
            self.put(box, h2, cz + z + push, [vx / L / M_ * sign, vy / M_, np.abs(vz) / L / M_], mat, f, (px, y - A[1], pz))

    def dot(self, p, pattern, mat_or_rgb, near=.05, dx=0, dy=0):
        """얼굴이나 단추처럼 정해진 자리에 점을 놓는다. 몸 뒤로 넘어가면 찍지 않는다."""
        x, y, z = self.spot(p); self.kept.append((round(x) + dx, round(y) + dy, z, pattern, mat_or_rgb, near))

    def finish(self, colors, dither=0.):
        on = self.m >= 0
        lum = np.clip((self.n * SUN).sum(-1), -1, 1) * .5 + .5
        # 앞에 있는 팔·머리카락·앞치마가 뒤쪽에 드리우는 그늘
        for dx, dy, k in ((1, 2, .16), (2, 4, .12), (0, 1, .08), (-1, 3, .06)):
            dx, dy = round(dx * PPM / 96), round(dy * PPM / 96)
            s = np.full_like(self.z, -9.); s[dy:, max(dx, 0):W + min(dx, 0)] = self.z[:H - dy, max(-dx, 0):W - max(dx, 0)]
            lum -= k * ((s > self.z + .022) & on)
        lum += self.f - .12 * (self.n[..., 2] < .34)
        if getattr(self, "soft", None) is not None: q, k = self.soft; lum[q] = np.where(lum[q] < .66, .66 - (.66 - lum[q]) * k, lum[q])      # 얼굴의 그늘은 옷보다 옅게
        yy = np.arange(H)[:, None]; lum -= .10 * np.clip((yy - H * .62) / (H * .4), 0, 1)
        if dither:      # 두 단 사이를 점무늬로 잇는다. 벽과 간판을 찍은 결과 같게
            grid = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 15. - .5; g = np.tile(grid, (H // 4 + 1, W // 4 + 1))[:H, :W]; g = np.where(self.soft[0], g * .35, g) if getattr(self, "soft", None) is not None and H < 1000 else g; lum = lum + g * dither / 6.6
        step = np.clip(np.round(lum * 6.6 - .5), 0, 6).astype(int)
        e = np.zeros_like(on); e[1:] |= ~on[:-1]; e[:-1] |= ~on[1:]; e[:, 1:] |= ~on[:, :-1]; e[:, :-1] |= ~on[:, 1:]
        right = np.zeros_like(on); right[:, :-1] = ~on[:, 1:]; right[:-1] |= ~on[1:]
        step = np.where(right & on, np.maximum(step - 2, 0), np.where(e & on, np.maximum(step - 1, 0), step))
        rgb = np.zeros((H, W, 4), np.uint8)
        for i, name in enumerate(self.mats):
            k = self.m == i; c = colors[name]
            rgb[k, :3] = (c if isinstance(c, np.ndarray) else ramp(c))[step[k]]
        rgb[on, 3] = 255
        for x, y, z, pattern, col, near in self.kept:
            for j, row in enumerate(pattern):
                for i, ch in enumerate(row):
                    X, Y = x + i - len(row) // 2, y + j - len(pattern) // 2
                    if ch == "." or not (0 <= X < W and 0 <= Y < H) or not on[Y, X] or self.z[Y, X] > z + near: continue
                    c = colors[col] if isinstance(col, str) else col[ch]
                    c = ramp(c) if isinstance(c, str) else c
                    rgb[Y, X, :3] = c[min(6, max(0, step[Y, X] + (int(ch) - 4 if ch.isdigit() else 0)))]
        norm = np.zeros((H, W, 3), np.uint8); norm[...] = (128, 128, 255)
        norm[on] = np.clip(self.n[on] * 127 + 128, 0, 255)
        return rgb, norm


def bend(a, b, l1, l2, pole):
    """어깨에서 손, 엉덩이에서 발까지 두 마디를 잇는 팔꿈치·무릎 자리"""
    d = b - a; L = min(np.linalg.norm(d), (l1 + l2) * .999); u = d / (np.linalg.norm(d) + 1e-9)
    b = a + u * L; k = (l1 ** 2 - l2 ** 2 + L ** 2) / (2 * L); h = math.sqrt(max(l1 ** 2 - k ** 2, 0))
    p = pole - u * np.dot(pole, u); p = p / (np.linalg.norm(p) + 1e-9)
    return a + u * k + p * h, b


S_ = lambda t, k=1, o=0.: math.sin(math.tau * (t * k + o))
def ease(t): t = min(1, max(0, t)); return t * t * (3 - 2 * t)
def keys(t, *ks):
    """(시각, 값) 사이를 부드럽게 잇고 한 바퀴 돈다"""
    ks = sorted(ks) + [(1 + min(ks)[0], min(ks)[1])]
    if t < ks[0][0]: t += 1
    for (a, u), (b, v) in zip(ks, ks[1:]):
        if a <= t <= b: return u + (v - u) * ease((t - a) / max(b - a, 1e-6))
    return ks[-1][1]


def body(yaw, t, who, pose):
    """who: 몸과 옷, pose(t) 가 돌려주는 값: 엉덩이 높이·기울기·고개·손과 발의 자리"""
    f = Figure(yaw); k = who.get("tall", 1.); fat = who.get("fat", 1.); fem = who.get("fem", False)
    p = pose(t); hip = V(*p.get("hip", (0, .90, 0))); hip = hip * V(1, k, 1) if not p.get("sit") else hip
    lean = p.get("lean", 0.); side = p.get("side", 0.); twist = p.get("twist", 0.)
    chest = hip + V(math.sin(side) * .46, .46 * math.cos(lean), math.sin(lean) * .46) * V(k, k, k)
    c, s = math.cos(twist), math.sin(twist)
    out = lambda x, y, z: V(x * c + z * s, y, -x * s + z * c)
    sw = (.185 if not fem else .158) * (.5 + .5 * fat)
    neck = chest + V(0, .075 * k, .01 + .02 * math.sin(lean))
    nod = p.get("nod", 0.); look = p.get("look", 0.) + twist
    chin = neck + V(0, .02, .012) + V(math.sin(look), 0, math.cos(look)) * (.03 * max(0, nod) + .012)
    crown = chin + V(math.sin(look) * math.sin(nod) * .22 + p.get("tilt", 0) * .22, .232 * math.cos(nod * .8), math.cos(look) * math.sin(nod) * .22)
    top, low = who["top"], who["low"]
    # 다리
    for i, sx in enumerate((-1, 1)):
        hj = hip + V(sx * .085 * fat, -.02, 0); ft = V(*p["feet"][i]) if "feet" in p else V(sx * .10, .075, 0)
        kn, ft = bend(hj, ft, .43 * k, .42 * k, V(sx * .12, .1, 1.))
        rr = (.083 if not fem else .074) * (.4 + .6 * fat); bare = low == "skirt"
        m = "sock" if bare else "low"
        f.limb(hj, kn, rr, rr * .74, m, .0 if bare else .30, 3 + i); f.limb(kn, ft + V(0, .015, 0), rr * .72, rr * (.5 if bare else .66), m, .0 if bare else .34, 5 + i)
        toe = p.get("toe", (0, 0))[i]; tw = p.get("splay", .12) * sx
        f.limb(ft + V(0, -.03 , -.035), ft + V(tw * .15, -.042 + toe, .125), .040, .034, "shoe")
        f.limb(ft + V(0, -.062, -.04), ft + V(tw * .15, -.066 + toe, .13), .014, .012, "sole", push=.003)
    if low == "skirt":
        kz = .10 if p.get("sit") else 0
        f.stack(hip + V(0, -.36 if not p.get("sit") else -.10, kz), hip + V(0, .06, 0), [(0, .20, .17 + kz * 1.6), (.6, .165, .13 + kz), (1, .125, .10)], "low", .34, 2)
    # 몸통
    w = (.158 if not fem else .132) * fat; d = .105 * (.3 + .7 * fat); belly = who.get("belly", 0.)
    long = {"coat": .40, "jacket": .10, "apron": .07}.get(who.get("over", ""), .05)
    if p.get("sit"): long = min(long, .05)
    base = hip + V(0, -long, 0); span = long + .46 * k
    at = lambda y: (y + long) / (span + .055)
    prof = [(0, w * (1.22 if long > .2 else 1.03), d * (1.75 if long > .2 else 1.12) + belly * .5), (at(.0), w * 1.03, d * 1.1 + belly), (at(.16 * k), w * (.98 if not fem else .86), d + belly), (at(.34 * k), w * 1.12, d * 1.12 + belly * .3), (at(.43 * k), sw * .94, d * .98), (at(.485 * k), sw * .62, d * .75), (1, .06, .06)]
    f.stack(base, chest + V(0, .055, 0) if False else chest + (chest - hip) * (.055 / .46), prof, "top", .30, who.get("seed", 1), twist)
    chestfront = lambda x, y, z=0.: hip + (chest - hip) * ((y - .0) / .46) + out(x, 0, d * 1.05 + belly * (1 if y < .25 else .4) + z)
    if who.get("over") in ("coat", "jacket"):
        # 벌어진 앞섶: 안에 받쳐 입은 옷이 보인다
        f.stack(base, chest + (chest - hip) * (.055 / .46), [(q[0], q[1] * 1.10 + .008, q[2] * 1.12 + .01) for q in prof[:-1]] + [(1, .075, .07)], "over", .36, 8, twist,
                clip=lambda x, y, z: ~((z > 0) & (np.abs(x) < np.interp(y / span, [0, .45, .62, .96], [.010, .012, .02, .085]))))
        for j in range(3): f.dot(chestfront(.022, .02 + j * .12, .03), ["2"], "over", .06)
    if who.get("over") == "apron":
        f.stack(hip + V(0, -.36 if not p.get("sit") else -.08, .012), hip + V(0, .13, .012), [(0, w * 1.12, d * 1.55), (.7, w * 1.07, d * 1.3 + belly), (1, w * 1.03, d * 1.15 + belly)], "over", .26, 4, twist, clip=lambda x, y, z: z > -.02)
        f.stack(hip + V(0, .10, .01), hip + (chest - hip) * .78 + V(0, 0, .01), [(0, w * 1.02, d * 1.2 + belly), (1, w * 1.10, d * 1.2 + belly * .4)], "over", .18, 4, twist, clip=lambda x, y, z: (z > .02) & (np.abs(x) < .105))
        f.stack(hip + V(0, .085, .012), hip + V(0, .125, .012), [(0, w * 1.07, d * 1.24 + belly), (1, w * 1.07, d * 1.24 + belly)], "trim", 0, 0, twist)
        for sx in (-1, 1): f.limb(chestfront(sx * .09, .34, .012), chest + out(sx * .07, .04, .02), .012, .012, "trim", push=.02)
    if who.get("scarf"): f.stack(neck + V(0, -.035, 0), neck + V(0, .045, 0), [(0, .085, .085), (.5, .092, .092), (1, .07, .07)], "scarf", .5, 3, look)
    # 목과 머리
    f.limb(chest + V(0, .02, 0), chin + V(0, .05, -.015), .054 if not fem else .044, .050 if not fem else .042, "skin")
    hw = .080 if not fem else .075
    f.stack(chin + V(0, -.012, 0), crown, [(0, .026, .030), (.06, .045, .055), (.18, .062, .080), (.38, hw * .95, .094), (.62, hw, .100), (.84, hw * .86, .088), (.95, hw * .55, .058), (1, .02, .02)], "skin", 0, 0, look)
    cl, sl = math.cos(look), math.sin(look)
    face = lambda x, y, z: chin + (crown - chin) * y + V(x * cl + z * sl, 0, -x * sl + z * cl)
    for sx in (-1, 1): f.limb(face(sx * (hw + .002), .40, -.008), face(sx * (hw + .002), .52, -.014), .013, .017, "skin")
    f.limb(face(0, .47, .090), face(0, .365, .101), .008, .013, "skin", push=.004)
    hair(f, who.get("hair", "short"), chin, crown, look, hw, face, p)
    if "hat" in who: hat(f, who["hat"], chin, crown, look, hw, face)
    shut = p.get("blink", False); eye = {"d": "1a1420", "w": "e8e2da", "b": who["colors"]["hair"] if isinstance(who["colors"]["hair"], str) else "2a2028", "m": "9a4a44", "l": "7a3a3a"}
    if who.get("old"): eye["b"] = "a8a4a0"
    for sx in (-1, 1):
        q = face(sx * .033, .475, .088)
        f.dot(q, ["bbb", "...", "..."] , eye, .02, 0, -2); f.dot(q, ["ddd"] if shut else (["ddd", "wdd" if sx > 0 else "ddw"] if fem else ["ddd", ".d."]), eye, .018)
        if who.get("glasses"): f.dot(q, ["ggggg", "g...g", "g...g", "ggggg"], {"g": who["glasses"]}, .02, 0, 0)
    mouth = p.get("mouth", 0)
    f.dot(face(0, .235, .092), [["mmm"], ["mmmm", "mddm"], ["mmmm", "dddd", "mmmm"]][mouth], eye, .022)
    if who.get("beard"): f.stack(chin + V(0, -.018, 0), chin + (crown - chin) * .30, [(0, .03, .036), (.3, .05, .064), (1, hw, .097)], "hair", .3, 2, look, clip=lambda x, y, z: (z > .0) & (y < .046))
    # 팔
    hands = p.get("hands", ((-.24, .78 * k, .06), (.24, .78 * k, .06)))
    sleeve = who.get("sleeve", "long"); up = "over" if who.get("over") in ("coat", "jacket") else "top"
    ends = []
    for i, sx in enumerate((-1, 1)):
        sh = chest + out(sx * sw * (.91 if not fem else .88), -.035, 0) + V(0, p.get("shrug", 0), 0)
        pole = V(sx * .55, -.6, -.55) if "pole" not in p else V(sx * p["pole"][0], p["pole"][1], p["pole"][2])
        el, hd = bend(sh, V(*hands[i]), .285 * k, .25 * k, pole)
        ru = .056 if not fem else .044
        if who.get("over") in ("coat", "jacket"): ru *= 1.22
        f.limb(sh, el, ru * (1.04 if not fem else .96), ru * .84, up, .34, 11 + i, .004)
        if sleeve == "roll":
            m = el + (hd - el) * .22; f.limb(el, m, ru * .9, ru * .9, up, .3, 2); f.limb(m, hd, .040, .029, "skin")
        else: f.limb(el, el + (hd - el) * .9, ru * .84, ru * .64, up, .36, 14 + i, .004)
        u = (hd - el) / (np.linalg.norm(hd - el) + 1e-9)
        f.limb(hd - u * .015, hd + u * .035, .030, .036, "skin", push=.004); f.limb(hd + u * .03, hd + u * .075 + V(0, -.012, .012), .031, .020, "skin", push=.004)
        ends.append((hd + u * .04, u))
    for thing in p.get("hold", []): thing(f, ends, face)
    if who.get("bag"):
        a = chest + out(-.12, .02, 0); b = hip + out(.22, -.02, .02)
        for s0 in (1, -1): f.limb(a + V(0, .02, s0 * .06), b + V(0, .1, s0 * .05), .010, .010, "bag", push=.02)
        f.stack(b + V(0, -.17, 0), b + V(0, .06, 0), [(0, .062, .125), (.9, .062, .13), (1, .05, .12)], "bag", .15, 3)
    colors = {"sole": "2a2630", "trim": "e8dcc4", "sock": who["colors"].get("sock", who["colors"]["skin"]), **THINGS, **who["colors"]}
    return f.finish(colors)


def hair(f, style, chin, crown, look, hw, face, p):
    if style == "bald": return
    up = (crown - chin); L = np.linalg.norm(up)
    base = [(0, .03, .04), (.25, hw + .004, .096), (.55, hw + .013, .112), (.8, hw + .008, .108), (.93, hw * .82, .082), (1, .025, .025)]
    line = {"short": .66, "side": .62, "bob": .60, "long": .60, "bun": .68, "buzz": .70, "mess": .60}[style]
    def clip(x, y, z):
        v = y / (L + .02); front = z > .010
        saw = .035 * np.sin(x * 210 + 1.) * (style in ("mess", "bob", "long", "short"))
        fringe = line + saw + (.9 * x if style == "side" else 0) - 2.2 * np.maximum(np.abs(x) - .05, 0) * (style != "buzz")
        back = {"short": .24, "side": .22, "buzz": .30, "mess": .18, "bun": .26, "bob": .02, "long": .02}[style]
        return np.where(front, v > fringe, v > back + np.where(z > -.03, .16 if style not in ("bob", "long") else 0, 0))
    big = 1.0 if style != "buzz" else .93
    f.stack(chin + V(0, -.012, 0), crown + V(0, .018, 0), [(a, b * big, c * big) for a, b, c in base], "hair", .55 if style != "buzz" else .15, 6, look, clip)
    if style in ("bob", "long"):
        drop = -.03 if style == "bob" else -.20
        f.stack(chin + V(0, drop, 0) + face(0, 0, -.028) - chin, chin + up * .62 + face(0, 0, -.022) - chin, [(0, hw * .96, .070), (.3, hw + .020, .086), (1, hw + .013, .092)], "hair", .6, 9, look, lambda x, y, z: z < .035)
    if style == "bun": f.limb(face(0, .80, -.115), face(0, .84, -.125), .042, .038, "hair", .5, 2)
    if style == "mess":
        for i in range(6): a = i * 1.05; f.limb(face(math.cos(a) * .05, .95, math.sin(a) * .06), face(math.cos(a) * .075, 1.02 + .03 * (i % 2), math.sin(a) * .09), .026, .008, "hair")


def hat(f, kind, chin, crown, look, hw, face):
    up = crown - chin
    if kind == "towel":     # 이마에 두른 수건
        f.stack(chin + up * .66, chin + up * .82, [(0, hw + .016, .117), (.5, hw + .020, .121), (1, hw + .010, .110)], "hat", .4, 5, look)
        f.limb(face(0, .74, -.115), face(.03, .60, -.16), .022, .014, "hat", .3); f.limb(face(0, .74, -.115), face(-.035, .58, -.15), .022, .014, "hat", .3)
    if kind == "cap":
        f.stack(chin + up * .68, crown + V(0, .024, 0), [(0, hw + .016, .116), (.5, hw + .010, .108), (.85, hw * .75, .08), (1, .02, .02)], "hat", .15, 5, look)
        f.limb(face(-.045, .70, .13), face(.045, .70, .13), .022, .022, "hat"); f.limb(face(0, .70, .10), face(0, .69, .175), .05, .03, "hat")
    if kind == "beanie": f.stack(chin + up * .60, crown + V(0, .04, 0), [(0, hw + .022, .122), (.22, hw + .024, .124), (.24, hw + .014, .114), (.7, hw + .004, .104), (1, .03, .03)], "hat", .4, 5, look)


THINGS = {"steel": "9aa0aa", "stick": "8a4a2c", "noodle": "e8cf8c", "bowl": "c8453a", "bowlw": "e4ddd0", "phone": "22222c", "glow": np.array([[190, 220, 255]] * 7, np.uint8), "um": "39506e", "cloth": "dfe4e2", "paper": "e6ddc6", "bag": "6a4632", "board": "b98a58", "green": "6f9a48"}

# ---- 손에 든 것
def sticks(up):
    def go(f, ends, face):
        h = ends[1][0]
        tip = h + V(-.09, -.07 + .06 * up, .05)
        for o in (0., .014): f.limb(h + V(.03, .07, -.03), tip + V(o, o * .6, 0), .0055, .0045, "stick", push=.05)
        if up > .15:      # 젓가락에 걸린 면
            for i in range(4): f.limb(tip + V(-.012 + i * .009, 0, 0), V(tip[0] * .85 - .01 + i * .009, .86 + .01 * (i % 2), tip[2] + .0), .0058, .005, "noodle", push=.045)
    return go
def bowl(at, mat="bowl"):
    def go(f, ends, face):
        a = V(*at); f.stack(a, a + V(0, .072, 0), [(0, .045, .045), (.35, .075, .075), (1, .098, .098)], mat, 0, 0); f.stack(a + V(0, .058, 0), a + V(0, .074, 0), [(0, .101, .101), (1, .102, .102)], "bowlw")
    return go
def phone(f, ends, face):
    h = ends[1][0] + V(-.03, .045, .02); f.limb(h + V(0, -.05, .012), h + V(0, .05, -.012), .030, .030, "phone"); f.limb(h + V(0, -.035, -.02), h + V(0, .035, -.045), .024, .024, "glow")
def basket(f, ends, face):       # 면 터는 긴 채
    h, u = ends[1]; tip = h + V(-.02, -.05, .30); f.limb(h + V(0, .0, -.07), tip, .010, .008, "stick")
    f.stack(tip + V(0, -.17, .03), tip + V(0, .012, .03), [(0, .030, .030), (.5, .055, .055), (1, .066, .066)], "steel", .8, 3); f.stack(tip + V(0, -.02, .03), tip + V(0, .03, .03), [(0, .052, .052), (1, .03, .03)], "noodle", .9, 3)
def ladle(f, ends, face):
    h, u = ends[1]; tip = h + V(-.04, -.24, .16); f.limb(h + V(.01, .06, -.03), tip, .009, .007, "steel"); f.stack(tip + V(0, -.05, .02), tip + V(0, .01, .02), [(0, .025, .025), (1, .058, .058)], "steel")
def cup(f, ends, face): h = ends[1][0]; f.stack(h + V(-.02, .0, .03), h + V(-.02, .06, .03), [(0, .024, .024), (1, .036, .036)], "paper", .2, 4)
def rag(f, ends, face): h = ends[1][0]; f.limb(h + V(-.05, -.03, .02), h + V(.05, -.03, .03), .030, .026, "cloth", .7, 2)
def furled(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .10, 0), h + V(0, .02, 0), .012, .012, "stick"); m = h + V(0, -.16, .03); f.limb(h, m, .012, .034, "um", .7, 4); f.limb(m, h + V(.0, -.66, .12), .034, .008, "um", .7, 4)
def shopbag(f, ends, face):
    h = ends[0][0]; f.limb(h, h + V(0, -.12, .05), .006, .006, "paper"); f.limb(h, h + V(0, -.12, -.05), .006, .006, "paper"); f.stack(h + V(0, -.40, 0), h + V(0, -.11, 0), [(0, .055, .13), (1, .06, .14)], "paper", .2, 4)
def book(f, ends, face):
    a, b = ends[0][0], ends[1][0]; m = (a + b) / 2 + V(0, .05, .03)
    for sx in (-1, 1): f.limb(m + V(sx * .03, -.06, .0), m + V(sx * .03, .06, .02), .032, .032, "paper"); f.limb(m + V(sx * .036, -.06, .035), m + V(sx * .036, .06, .05), .034, .034, "bag")

def pad(f, ends, face):         # 주문을 받아 적는 쪽지 묶음과 연필
    a, b = ends[0][0], ends[1][0]; f.limb(a + V(.03, .0, .03), a + V(.03, .07, .05), .034, .034, "paper", push=.02); f.limb(b + V(0, -.05, .03), b + V(.02, .07, -.02), .006, .006, "stick", push=.04)
def slip(f, ends, face): h = ends[1][0]; f.limb(h + V(0, .0, .02), h + V(0, -.12, .03), .026, .028, "paper", .3, 3, push=.03)

# ---- 동작
def idle(t): b = S_(t) * .004; return dict(hip=(.012, .918 + b, 0), side=.02, lean=.02 + b, blink=.90 < t < .97, look=.25 * keys(t, (0, 0), (.4, 0), (.5, 1), (.8, 1), (.9, 0)), hands=((-.225, .80 + b, .05), (.235, .80 + b, .04)), feet=((-.09, .075, .02), (.13, .075, -.02)))
def walk(t, hold=(), swing=1.):
    def foot(u):
        u %= 1
        if u < .58: q = u / .58; return (.30 - .60 * q, .075 + (.05 * ease((q - .72) / .28)), -.0 if q < .72 else -.05 * (q - .72) / .28)
        q = (u - .58) / .42; return (-.30 + .60 * ease(q), .075 + .05 * (1 - q) + .045 * math.sin(math.pi * q), .06 * q)
    a, b = foot(t), foot(t + .5); s = S_(t, 1, .25)
    lift = abs(S_(t, 1, .02)) * .026
    return dict(hip=(.012 * S_(t, 1, .0), .900 + lift, 0), lean=.055, twist=-.13 * s, nod=.05, feet=((-.075, a[1], a[0]), (.075, b[1], b[0])), toe=(a[2], b[2]), splay=.05,
                hands=((-.24, .84 + .04 * abs(s), .03 - .24 * s * swing), (.24, .84 + .04 * abs(s), .03 + .24 * s * (swing if furled not in hold and phone not in hold else .25))), hold=list(hold))
def walk_um(t): return walk(t, (furled,))
def walk_bag(t): return walk(t, (shopbag,), .6)
def walk_phone(t):
    p = walk(t, (phone,), .8); p["hands"] = (p["hands"][0], (.10, 1.16 + .008 * S_(t, 2), .30)); p["nod"] = .42; return p
def eat(t):
    """국물 위에서 면을 집어 → 올려 → 후루룩 → 씹기"""
    up = keys(t, (0, 0), (.12, 0), (.34, 1), (.60, .85), (.70, .1), (.95, 0)); down = keys(t, (0, .4), (.3, .55), (.42, 1), (.62, 1), (.74, .3))
    chew = .72 < t and int(t * 28) % 2
    return dict(sit=1, hip=(0, .52, -.02), lean=.16 + .20 * down, nod=.22 + .34 * down, feet=((-.10, .24, .30), (.12, .22, .26)), hands=((-.14, .93, .33), (.12 - .02 * up, .97 + .13 * up, .34 - .05 * up)), mouth=2 if .36 < t < .64 else (1 if chew else 0), blink=.4 < t < .62,
                hold=[bowl((0, .82, .37)), sticks(up)], pole=(.30, -.95, -.05))
def drink(t):
    """그릇째 들고 국물을 마신다"""
    u = keys(t, (0, 0), (.2, 0), (.38, 1), (.66, 1), (.82, 0)); y = .84 + .27 * u
    return dict(sit=1, hip=(0, .52, -.02), lean=.18 - .12 * u, nod=.22 - .45 * u, feet=((-.12, .24, .28), (.12, .22, .22)), hands=((-.105, y, .37 - .13 * u), (.105, y, .37 - .13 * u)), hold=[bowl((0, y - .01, .37 - .13 * u), "bowlw")], blink=.4 < t < .7, mouth=0, pole=(.34, -.93, -.05))
def sit_phone(t): return dict(sit=1, hip=(0, .52, -.02), lean=.10, nod=.42 + .02 * S_(t), look=-.1, feet=((-.10, .24, .30), (.12, .22, .26)), hands=((-.10, .83, .28), (.06, .96 + .006 * S_(t, 2), .30)), hold=[phone], blink=.6 < t < .66)
def sit_talk(t):
    g = max(0, S_(t, 1)); return dict(sit=1, hip=(0, .52, -.02), lean=.08, nod=.08 * S_(t, 2), look=.75, feet=((-.10, .24, .30), (.12, .22, .26)), hands=((-.14, .83, .28), (.20, .84 + .22 * g, .30 + .05 * S_(t, 3) * g)), mouth=[0, 1, 2, 1][int(t * 16) % 4] if t < .6 else 0, blink=.7 < t < .76)
def toss(t):
    """끓는 물에서 면을 건져 → 높이 들고 → 두 번 털기"""
    y = keys(t, (0, .0), (.16, 0), (.36, 1), (.44, 1.05), (.52, .55), (.62, 1.05), (.70, .5), (.80, .9), (.96, .05))
    return dict(hip=(0, .915 - .02 * (1 - y), 0), lean=.16 - .14 * min(1, y), nod=.36 - .22 * y, twist=.10 * y, look=.0, hands=((-.20, .98, .20), (.10, 1.10 + .24 * y, .24)), hold=[basket], blink=.24 < t < .28, mouth=1 if .5 < t < .72 else 0, pole=(.8, -.6, -.3))
def stir(t): return dict(hip=(.01 * S_(t), .915, 0), lean=.13, nod=.38 + .03 * S_(t), hands=((-.20, .96, .16), (.10 + .055 * S_(t), 1.13 + .012 * S_(t, 2), .22 + .05 * S_(t, 1, .25))), hold=[ladle], blink=.5 < t < .55, look=keys(t, (0, 0), (.55, 0), (.66, -.6), (.84, -.6), (.95, 0)))
def note(t):
    """손님 쪽으로 몸을 기울여 듣고 받아 적는다"""
    w = S_(t, 5) * (.15 < t < .8); return dict(hip=(.01 * S_(t), .905, 0), lean=.12, nod=.42 - .30 * keys(t, (0, 1), (.12, 0), (.8, 0), (.92, 1)), look=.25 * keys(t, (0, 1), (.15, 0), (.8, 0), (.92, 1)), hands=((-.05, 1.10, .27), (.03 + .018 * w, 1.15 + .010 * S_(t, 7), .27)), hold=[pad], blink=.44 < t < .49, mouth=1 if .86 < t < .96 else 0, pole=(.8, -.8, -.1))
def pin(t):
    """주문표를 뜯어 머리 위 줄에 집고 톡 튕긴다"""
    u = keys(t, (0, 0), (.12, 0), (.36, 1), (.66, 1), (.86, 0)); q = keys(t, (0, 0), (.50, 0), (.60, 1), (.74, 0))
    return dict(hip=(.0, .905 + .03 * u, .02 * u), lean=.10 - .06 * u, nod=.35 - .62 * u, twist=-.12 * u + .22 * q, hands=((-.06, 1.08 - .10 * u, .24), (.06 + .10 * q, 1.12 + .52 * u, .26 + .10 * u)), hold=[slip] if t < .54 else [], blink=.9 < t < .95, mouth=1 if .5 < t < .7 else 0, pole=(.8, -.6, -.1))
def pluck(t):
    """줄 끝까지 미끄러져 온 주문표를 떼어 들여다보고 고개를 끄덕인다"""
    u = keys(t, (0, 0), (.10, 0), (.28, 1), (.36, 1), (.52, .25), (.84, .25), (.96, 0))
    return dict(hip=(0, .915, 0), lean=.06, nod=.10 - .45 * u * (t < .42) + .30 * keys(t, (0, 0), (.42, 0), (.54, 1), (.86, 1), (.98, 0)) + .12 * max(0, S_(t, 5)) * (.62 < t < .8), hands=((-.22, .86, .14), (.05, 1.06 + .56 * u, .22 + .10 * u)), hold=[slip] if .30 < t < .9 else [], mouth=1 if .62 < t < .8 else 0, blink=.56 < t < .6, pole=(.8, -.6, -.1))
def listen(t):
    """음악다방 의자에 깊이 기대 눈을 감고 듣는다. 고개와 한 손가락만 박자를 탄다"""
    b = abs(S_(t, 4)); return dict(sit=1, hip=(0, .50, -.04), lean=-.10, nod=.16 + .05 * b, look=.06 * S_(t), feet=((-.12, .075, .40), (.13, .075, .30)), hands=((-.17, .60, .22), (.17, .60 + .012 * b, .24)), blink=True, mouth=0, pole=(.6, -.8, -.1))
def sip(t):
    """높은 의자에 앉아 잔을 들어 한 모금 마시고 내려놓는다"""
    u = keys(t, (0, 0), (.30, 0), (.44, 1), (.60, 1), (.74, 0)); return dict(sit=1, hip=(0, .52, -.02), lean=.12 - .05 * u, nod=.14 - .16 * u, feet=((-.10, .24, .30), (.12, .22, .26)), hands=((-.15, .83, .28), (.13 - .10 * u, .86 + .27 * u, .32 - .13 * u)), hold=[cup], blink=.42 < t < .62, mouth=0, pole=(.8, -.6, -.2))
def page(t):
    """앉아서 책을 읽다가 가끔 창밖을 본다"""
    g = keys(t, (0, 0), (.55, 0), (.66, 1), (.86, 1), (.96, 0)); return dict(sit=1, hip=(0, .50, -.04), lean=.02, nod=.42 - .34 * g, look=.75 * g, feet=((-.10, .075, .36), (.12, .075, .30)), hands=((-.08, .86, .27), (.08, .86, .27)), hold=[book], blink=.3 < t < .34, pole=(.7, -.8, -.1))
def wipe(t): return dict(hip=(.03 * S_(t), .89, 0), lean=.26, nod=.34, side=.05 * S_(t), hands=((-.16, .90, .28), (.10 + .13 * S_(t), .925, .36 + .03 * S_(t, 2))), hold=[rag], blink=.4 < t < .46)
def browse(t): h = keys(t, (0, 0), (.3, 0), (.45, 1), (.7, 1), (.85, 0)); return dict(hip=(.015 * S_(t), .918, 0), lean=.05 + .05 * h, nod=.20 + .10 * h, look=.35 * S_(t), hands=((-.225, .80, .05), (.18, .82 + .34 * h, .06 + .26 * h)), feet=((-.10, .075, .02), (.12, .075, -.03)), blink=.2 < t < .25)
def read(t): return dict(hip=(.0, .918 + .003 * S_(t), 0), lean=.03, nod=.40, look=.12 * S_(t), hands=((-.08, 1.12, .27), (.08, 1.12, .27)), hold=[book], feet=((-.09, .075, .02), (.13, .075, -.02)), blink=.5 < t < .56, pole=(.7, -.8, -.1))
def bow(t): b = keys(t, (0, 0), (.25, 0), (.42, 1), (.6, 1), (.8, 0)); return dict(hip=(0, .918, -.03 * b), lean=.03 + .42 * b, nod=.06 + .30 * b, hands=((-.05, .86 - .06 * b, .17 + .12 * b), (.05, .87 - .06 * b, .18 + .12 * b)), mouth=1 if .2 < t < .4 else 0, blink=.44 < t < .6, pole=(.9, -.6, -.2))

C = lambda skin="dca684", hair="241c28", top="8a8f9a", low="33384e", shoe="3a2a2c", **k: dict(skin=skin, hair=hair, top=top, low=low, shoe=shoe, **k)
class summer:
    """장마철 윗옷: 허리 밑으로 넉넉히 내어 입는다. 엉덩이가 옷 밖으로 비어져 나오지 않게 아래옷의 윗부분도 덧댄다(passers.py 의 옷). 여러 갈래로 나눠 찍을 때 넘겨야 해서 함수 대신 이렇게 둔다"""
    def __init__(self, low): self.low = low
    def __call__(self, c, X):
        import passers as P
        if not X.sit: P.seat(c, X)
        P.loose(self.low, .016, .010)(c, X); P.bust(c, X)


CAST = {
    "chef": dict(colors=C("c98d68", "2a2226", "eae6dc", "2c3040", "e0ddd4", over="27406b", hat="f0eadc", trim="e8dcc4"), top="tee", low="pants", over="apron", hat="towel", hair="short", sleeve="roll", fat=1.12, belly=.03, beard=1, seed=2),
    "mate": dict(colors=C("e2b08c", "4a2e24", "a3382e", "2c3040", "2a2630", over="2a2a34", hat="a3382e", trim="c9a67e"), top="tee", low="pants", over="apron", hat="towel", hair="bun", sleeve="roll", fem=True, tall=.93, seed=4),
    "clerk": dict(colors=C("d9a27e", "3a2a22", "c9ac86", "6a4a3a", "3a2a2c", over="3f6a4c", trim="d8c8a0"), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", seed=6, glasses="30303c"),
    "master": dict(colors=C("cfa283", "8d8a88", "3c4448", "26282e", "1c1c20", over="1e2228", trim="d8d4c8"), top="shirt", low="pants", over="apron", hair="side", sleeve="roll", seed=6, glasses="30303c"),
    "suit": dict(colors=C("dba582", "1e1a22", "e4e6e8", "3a4056", "221c22", over="4a5272"), top="shirt", low="pants", over="jacket", hair="side", seed=1),
    "worker": dict(colors=C("bd835e", "2a2024", "6c7a86", "6a6250", "4a3a30", hat="d9a23c"), top="tee", low="pants", hat="cap", hair="buzz", sleeve="roll", fat=1.08, seed=3),
    "girl": dict(colors=C("eab896", "5a3428", "e6dcc8", "3b4668", "7a3a34", sock="2a2c40"), top="tee", low="skirt", sleeve="short", hair="bob", fem=True, tall=.92, wear=summer(0.05), seed=5),
    "aunt": dict(colors=C("dfa988", "3a2a30", "9a7a92", "4a4452", "4a3438", bag="7a4a34"), top="shirt", low="pants", sleeve="short", hair="long", fem=True, tall=.95, fat=1.05, bag=1, wear=summer(0.1), seed=7),
    "grandpa": dict(colors=C("cf9a78", "c4c0bc", "8a7a58", "4e4a4a", "3a2e2a", over="5a6a5a", hat="6a5a48"), top="knit", low="pants", over="jacket", hat="cap", hair="short", old=1, tall=.92, glasses="4a4038", seed=8),
    "student": dict(colors=C("e0ac88", "221a20", "d8dade", "2e3650", "e4e2de", over="3a6a7c", bag="d0a040"), top="tee", low="pants", over="jacket", hair="mess", bag=1, fat=.92, tall=.98, seed=9),
    "reader": dict(colors=C("e0ac88", "221a20", "d8dade", "2e3650", "3a3034", over="3a6a7c", bag="5a2f2a"), top="tee", low="pants", over="jacket", hair="mess", bag=1, fat=.92, tall=.98, seed=9),
    "coat": dict(colors=C("e2ae8c", "2e2028", "d8d4c2", "56657a", "5a4436"), top="shirt", low="pants", sleeve="short", hair="long", fem=True, wear=summer(0.1), seed=10),      # 이름만 옛것이다. 장마철이라 외투와 목도리를 벗고 마 셔츠를 입었다
}
# 이름: 사람, 동작, 장수, 빠르기, 방향 수
CLIPS = {
    "chef_toss": ("chef", toss, 20, 12, 16), "chef_stir": ("chef", stir, 16, 9, 16), "mate_wipe": ("mate", wipe, 12, 11, 16),
    "mate_note": ("mate", note, 20, 10, 16), "mate_pin": ("mate", pin, 20, 12, 16), "chef_pluck": ("chef", pluck, 24, 11, 16),
    "mate_bow": ("mate", bow, 16, 10, 16), "suit_eat": ("suit", eat, 20, 9, 16), "worker_drink": ("worker", drink, 16, 7, 16), "girl_eat": ("girl", eat, 20, 8, 16), "grandpa_sit": ("grandpa", sit_phone, 8, 5, 16), "student_talk": ("student", sit_talk, 16, 9, 16), "aunt_talk": ("aunt", sit_talk, 16, 7, 16),
    "suit_walk": ("suit", walk_um, 14, 14, 8), "aunt_walk": ("aunt", walk_bag, 14, 13, 8), "student_walk": ("student", walk_phone, 14, 13, 8), "coat_walk": ("coat", walk_um, 14, 14, 8), "worker_walk": ("worker", walk, 14, 14, 8), "girl_walk": ("girl", walk, 14, 15, 8), "grandpa_walk": ("grandpa", walk_um, 14, 10, 8),
    "coat_listen": ("coat", listen, 16, 6, 16), "grandpa_listen": ("grandpa", listen, 16, 5, 16), "suit_sip": ("suit", sip, 24, 5, 16), "reader_page": ("reader", page, 20, 5, 16), "master_polish": ("master", wipe, 12, 7, 16),
    "girl_browse": ("girl", browse, 12, 6, 16), "coat_browse": ("coat", browse, 12, 5, 16), "grandpa_read": ("grandpa", read, 10, 4, 16), "student_read": ("student", read, 10, 4, 16), "clerk_idle": ("clerk", idle, 12, 6, 16), "clerk_bow": ("clerk", bow, 16, 9, 16), "aunt_browse": ("aunt", browse, 12, 5, 16), "worker_idle": ("worker", idle, 12, 6, 16), "suit_idle": ("suit", idle, 12, 6, 16),
}


def clip(job):
    """job 끝에 너비(점)를 더 주면 그 동작만 넓은 칸에 그린다. 팔을 멀리 뻗어 옆이 잘리는 동작에 쓴다"""
    global W
    name, who, pose, n, fps, dirs, *wide = job; usual = W; W = wide[0] if wide else W; out = usual - W
    try: return shot(name, who, pose, n, fps, dirs, out // 2)
    finally: W = usual


SPREAD = False; ROW = None


def row_of(d): return ROW(d)


def shot(name, who, pose, n, fps, dirs, out):
    A = np.zeros((H * dirs, W * n, 4), np.uint8); B = np.zeros((H * dirs, W * n, 3), np.uint8)
    want = dict(q.split(":") for q in os.environ.get("ROWS", "").split(",") if q).get(name); want = [r for q in want.split("+") for r in range(int(q.split("-")[0]), int(q.split("-")[1]) + 1)] if want else range(dirs)      # 영상에 나오는 방향만 급히 그릴 때: ROWS=동작:처음-끝+처음-끝
    global ROW
    ROW = lambda d: [body(math.tau * d / dirs, i / n, who, pose) if who else pose(math.tau * d / dirs) for i in range(n)]
    pool = Pool() if SPREAD else None      # 갈라진 일꾼은 ROW 를 물려받는다
    for d, row in zip(want, (pool.imap if pool else map)(row_of, want)):
        for i, (a, b) in enumerate(row): A[d * H:d * H + H, i * W:i * W + W] = a; B[d * H:d * H + H, i * W:i * W + W] = b
    if pool: pool.close(); pool.join()
    # 어느 장에서도 비는 테두리는 잘라 낸다. 그대로 두면 그림 메모리의 절반이 빈칸이다.
    on = A[..., 3].reshape(dirs, H, n, W).any((0, 2)); ys, xs = np.where(on.any(1))[0], np.where(on.any(0))[0]
    x0, y0, x1, y1 = max(xs[0] - 2, 0), max(ys[0] - 2, 0), min(xs[-1] + 3, W), min(ys[-1] + 3, H)
    A, B = (np.ascontiguousarray(k.reshape(dirs, H, n, W, -1)[:, y0:y1, :, x0:x1].reshape(dirs * (y1 - y0), n * (x1 - x0), -1)) for k in (A, B))
    Image.fromarray(A).save(ART / f"p_{name}.png"); Image.fromarray(B).save(ART / f"p_{name}.norm.png")
    return name, [n, dirs, fps, *map(int, (x0 + out, y0, x1 - x0, y1 - y0))]


def one(job):
    import figure
    return figure.shot(job) if job[0] in figure.FINE and job[1] else clip(job)


def all_people(clips, cast):
    """동작마다 한 장씩 찍고 목록을 돌려준다. 사람 자리가 None 이면 pose(yaw) 가 그림을 바로 준다(몸통 마네킹 같은 물건)."""
    import figure
    figure.lib()
    global SPREAD
    jobs = [(k, cast[c[0]] if c[0] else None, *c[1:]) for k, c in clips.items()]
    if len(jobs) < 2 * (os.cpu_count() or 1):      # 몇 개만 다시 그릴 때는 동작을 차례로, 방향마다 나눠 모든 코어를 쓴다
        SPREAD = True
        try: return dict(map(one, jobs))
        finally: SPREAD = False
    with Pool() as pool: return dict(pool.map(one, jobs, 1))
