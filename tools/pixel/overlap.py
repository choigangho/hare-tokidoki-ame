"""같은 자리에 겹쳐 번쩍거리는 면을 찾는다. python3 tools/pixel/overlap.py [가게이름 …]
거리의 모든 세모를 적어 내게 한 뒤(overlap.gd), 같은 평면(0.6mm 안)에 서로 덮인 짝을 넓이 순으로 적는다. 15초쯤."""
import struct, subprocess, sys, tempfile
from collections import defaultdict
from pathlib import Path
import numpy as np
from shoot import GAME, ROOT, godot

NEAR = .0006


def load():
    f = Path(tempfile.gettempdir()) / "overlap.bin"
    subprocess.run([godot(), "--headless", "--path", str(GAME), "--script", str(ROOT / "tools/pixel/overlap.gd"), "--", str(f)], capture_output=True, timeout=120)
    raw = f.read_bytes(); names = Path(f"{f}.names").read_text().split("\n"); at = 0; ids, tris = [], []
    while at < len(raw):
        i, n = struct.unpack_from("<II", raw, at); at += 8
        t = np.frombuffer(raw, "<f4", n * 3, at).reshape(-1, 3, 3); at += n * 12; tris.append(t); ids.append(np.full(len(t), i))
    return names, np.concatenate(ids), np.concatenate(tris).astype(float)


def middle(p, q, t, n, axes):
    """겹친 데의 가운데 자리"""
    lo, hi = np.maximum(p.min(0), q.min(0)), np.minimum(p.max(0), q.max(0)); c = (lo + hi) / 2
    inside = lambda v, k: len({(k[(i + 1) % 3][0] - k[i][0]) * (v[1] - k[i][1]) > (k[(i + 1) % 3][1] - k[i][1]) * (v[0] - k[i][0]) for i in range(3)}) == 1
    for f in (.5, .3, .7, .2, .8, .1, .9):
        for h in (.5, .3, .7, .2, .8, .1, .9):
            v = lo + (hi - lo) * (f, h)
            if inside(v, p) and inside(v, q): c = v; break
        else: continue
        break
    at = np.zeros(3); at[axes] = c; k = ({0, 1, 2} - set(axes)).pop(); at[k] = (n @ t[0] - at @ n) / n[k]; return at


def common(p, q):
    """두 세모가 겹친 넓이"""
    s = lambda a: a if (a[1][0] - a[0][0]) * (a[2][1] - a[0][1]) - (a[1][1] - a[0][1]) * (a[2][0] - a[0][0]) > 0 else a[::-1]
    out = [tuple(v) for v in s(p)]; q = s(q)
    for i in range(3):
        a, b = q[i], q[(i + 1) % 3]; side = lambda v: (b[0] - a[0]) * (v[1] - a[1]) - (b[1] - a[1]) * (v[0] - a[0]); new = []
        for j, v in enumerate(out):
            u = out[j - 1]; su, sv = side(u), side(v)
            if su * sv < 0: k = su / (su - sv); new.append((u[0] + (v[0] - u[0]) * k, u[1] + (v[1] - u[1]) * k))
            if sv >= 0: new.append(v)
        out = new
        if len(out) < 3: return 0.
    x, y = np.array(out).T; return abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1))) / 2


RAYS = np.array([(np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), np.cos(b)) for b, n in ((.25, 3), (.7, 5), (1.15, 6)) for a in np.arange(n) * 2 * np.pi / n + b])


def cells(t, far=1.):
    """1m 칸마다 그 둘레의 세모들"""
    lo, hi = np.floor(t[:, :, 0].min(1) - far).astype(int), np.floor(t[:, :, 0].max(1) + far).astype(int); return {x: t[(lo <= x) & (hi >= x)] for x in range(-60, 70)}


def seen(grid, at, n, far=1.):
    """그 자리를 어느 쪽에서든 볼 수 있나. 맞닿은 상자의 밑면처럼 속에 갇힌 면은 번쩍거려도 안 보인다"""
    t = grid.get(int(np.floor(at[0])), grid[0]); near = t[((t.min(1) < at + far) & (t.max(1) > at - far)).all(1)]; x = np.cross(n, (0, 1, 0) if abs(n[1]) < .9 else (1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(n, x); a, e, f = near[:, 0], near[:, 1] - near[:, 0], near[:, 2] - near[:, 0]
    for way in (1, -1):
        o = at + n * way * .004
        for r in RAYS:
            d = x * r[0] + y * r[1] + n * way * r[2]; h = np.cross(d, f); q = (e * h).sum(1); k = np.abs(q) > 1e-9; v = o - a; u = np.divide((v * h).sum(1), q, where=k, out=np.full(len(q), 9.)); c = np.cross(v, e); w = np.divide((c * d).sum(1), q, where=k, out=np.full(len(q), 9.)); z = np.divide((c * f).sum(1), q, where=k, out=np.full(len(q), 9.))
            if not ((u >= 0) & (w >= 0) & (u + w <= 1) & (z > 0) & (z < far)).any(): return way
    return 0


def pairs(ids, t):
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); l = np.linalg.norm(n, axis=1); ok = l > .0008; ids, t, n = ids[ok], t[ok], n[ok] / l[ok, None]
    k = np.abs(n).argmax(1); n *= np.sign(n[np.arange(len(n)), k])[:, None]; d = (n * t[:, 0]).sum(1); found = defaultdict(list)
    groups = defaultdict(list)
    for i, key in enumerate(map(tuple, np.round(n * 200).astype(int))): groups[key].append(i)
    for key, g in groups.items():
        g = np.array(g); g = g[np.argsort(d[g])]; axes = [a for a in range(3) if a != np.abs(key).argmax()]; p = t[g][:, :, axes]; lo, hi, dd = p.min(1) + .002, p.max(1) - .002, d[g]
        for i in range(len(g)):
            j = np.arange(i + 1, np.searchsorted(dd, dd[i] + NEAR))
            for m in j[(lo[j] < hi[i]).all(1) & (hi[j] > lo[i]).all(1)] if len(j) else ():
                a = common(p[i], p[m])
                if a > .0004: found[tuple(sorted((ids[g[i]], ids[g[m]])))].append((a, middle(p[i], p[m], t[g[i]], n[g[i]], axes), n[g[i]]))
    return found


if __name__ == "__main__":
    names, ids, t = load(); found = pairs(ids, t); grid = cells(t); want = [w.lower() for w in sys.argv[1:]]; rows = []
    for (a, b), all_ in found.items():
        if want and not any(w in (names[a] + names[b]).lower() for w in want): continue
        all_.sort(key=lambda v: -v[0]); show = [v for v in all_[:6] if v[0] > .0008 and seen(grid, v[1], v[2])]
        if show: rows.append((sum(v[0] for v in show), names[a], names[b], len(show), np.round(show[0][1], 2).tolist(), np.round(show[0][2]).astype(int).tolist()))
    for r in sorted(rows, key=lambda r: -r[0]): print("%7.3f㎡ %-28s %-28s %3d곳 %s 면 %s" % r)
    print(f"보이는 자리에서 겹친 짝 {len(rows)} (모두 {len(found)})")
