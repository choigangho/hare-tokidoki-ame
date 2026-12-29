"""동상의 머리카락 올. 점토 칸(2mm)으로는 못 빚는 뾰족한 끝을 얇은 띠로 따로 세운다.
올마다 색이 하나라 점으로 찍어도 끝까지 한 줄로 읽힌다."""
import numpy as np
from clay import A, smooth


def threads(lines, wide, out, tone, kind):
    """lines (올, 마디, 3) 를 양 끝이 뾰족한 세모 대롱으로 세운다. out 은 겉을 보는 쪽, tone 은 올마다의 (그늘, 볼록함)"""
    K, N = lines.shape[:2]; d = np.gradient(lines, axis=1); d /= np.maximum(np.linalg.norm(d, axis=2, keepdims=True), 1e-9); out = out - d * (out * d).sum(2, keepdims=True); out /= np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-9); side = np.cross(d, out); w = wide[..., None]
    at = np.stack([lines + side * w, lines + out * w * .9, lines - side * w], 2).reshape(-1, 3); nrm = np.stack([out + side * .5, out, out - side * .5], 2).reshape(-1, 3); nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    n = np.arange(K * N * 3).reshape(K, N, 3); faces = []
    for a, b in ((0, 1), (1, 2), (2, 0)):
        p, q, r, s = n[:, :-1, a], n[:, :-1, b], n[:, 1:, b], n[:, 1:, a]; faces += [np.stack([p, q, r], -1).reshape(-1, 3), np.stack([p, r, s], -1).reshape(-1, 3)]
    col = np.empty((K, N, 3, 3)); col[..., 0] = tone[:, None, None, 0]; col[..., 1] = tone[:, None, None, 1]; col[..., 2] = kind / 255.
    faces = np.concatenate(faces); x = at[faces]; flip = (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * nrm[faces].sum(1)).sum(1) > 0
    return at.astype(np.float32), nrm.astype(np.float32), np.where(flip[:, None], faces[:, ::-1], faces), col.reshape(-1, 3)


class Comb:
    """머리 겉면을 따라 올을 빗는다. far 는 겉면까지의 거리, way 는 머릿결의 흐름, turn 은 얼굴의 자리와 방향"""
    def __init__(self, far, way, face, kind):
        self.far, self.way, (self.c, self.t), self.kind, self.dice = far, way, face, kind, np.random.default_rng(7)

    def out(self, p, h=.0025):
        e = np.eye(3) * h; g = np.stack([self.far(p + e[k]) - self.far(p - e[k]) for k in range(3)], 1); return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    def sit(self, p, high):
        for _ in range(3): p = p - self.out(p) * np.clip(self.far(p) - high, -.006, .006)[:, None]
        return p

    def flow(self, p):
        """겉면에서 올이 뻗는 쪽(가르마에서 쪽머리로)"""
        def read(q): q = (q - self.c) @ self.t; r = self.way([q[:, 0], q[:, 1], q[:, 2]]); return r[1], r[2]
        e = np.eye(3) * .002; g = [[a - b for a, b in zip(read(p + e[k]), read(p - e[k]))] for k in range(3)]; rho = np.stack([a[0] for a in g], 1); v = np.stack([a[1] for a in g], 1); d = np.cross(self.out(p), v); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); return d * -np.sign((d * rho).sum(1, keepdims=True))

    def comb(self, seeds, length, wide, lift, bed, N=22):
        """seeds 에서 흐름을 따라 length 만큼. 처음과 끝은 겉면에 붙고 가운데만 lift 만큼 뜬다. bed(머리카락까지의 거리)에서 벗어나 살 위로 흐르거나 허공으로 튄 올은 버린다"""
        p = self.sit(seeds, .0003); line, out = [p], [self.out(p)]; go = self.flow(p)
        for i in range(1, N):
            d = self.flow(p); d = np.where((d * go).sum(1, keepdims=True) < 0, -d, d); go = go * .45 + d * .55; go /= np.linalg.norm(go, axis=1, keepdims=True); u = i / (N - 1); p = self.sit(p + go * (length / (N - 1))[:, None], lift * np.sin(np.pi * u ** .7) - .0008 * u ** 3); line.append(p); out.append(self.out(p))
        line, out = np.stack(line, 1), np.stack(out, 1); K = len(line); off = np.abs(bed(line.reshape(-1, 3)).reshape(K, N)); bend = np.diff(line, axis=1); bend /= np.maximum(np.linalg.norm(bend, axis=2, keepdims=True), 1e-9); bend = (bend[:, 1:] * bend[:, :-1]).sum(2).min(1)
        ok = (off[:, N // 3:].max(1) < .0032) & (bend > .72); line, out, wide = line[ok], out[ok], wide[ok]
        u = np.linspace(0, 1, N); r = wide[:, None] * np.minimum(u / .30, 1) ** .9 * np.clip((1 - u) / .35, 0, 1) ** .8; K = len(line); tone = np.stack([self.dice.uniform(.50, .84, K), self.dice.uniform(.34, .74, K)], 1)
        return threads(line, r + .00005, out, tone, self.kind)

    def lock(self, pts, count, wide, spread, out):
        """한 자리에서 모여 나와 끝에서 갈라지는 잔머리 한 다발. 자리는 얼굴 기준"""
        base = np.array(smooth(pts, 26)); u = np.linspace(0, 1, 26); lines, r = [], []
        for k in range(count):
            q = self.dice.normal(size=3) * spread * (.35 + .65 * np.sin(np.pi * np.clip(u, 0, .5)))[:, None] * u[:, None] ** .6 * 1.6; s = self.dice.uniform(.70, 1.); x = np.stack([np.interp(u * s, u, base[:, j]) for j in range(3)], 1) + q; x += np.sin(u * 5 + self.dice.uniform(0, 6))[:, None] * u[:, None] * spread * .7 * A(1, 0, .4); lines.append(self.c + x @ self.t.T); r.append(wide * self.dice.uniform(.7, 1.1) * np.minimum(u / .12, 1) * (1 - u) ** .75 + .00005)
        tone = np.stack([self.dice.uniform(.55, .86, count), self.dice.uniform(.38, .72, count)], 1); return threads(np.array(lines), np.array(r), np.broadcast_to(self.t @ A(*out), (count, 26, 3)).copy(), tone, self.kind)
