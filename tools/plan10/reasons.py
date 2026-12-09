"""이유물(features) — 길이 꺾이는 '이유'를 땅 위에 세운다(2026-12-09, 사용자: "이유 없이 혼자 꺾이지 말고, 이유를 만들어 줘라").
등고선 골목의 휨은 땅(능선·골짜기)이 이유라 그대로 두고, 그 밖의 길(골목 크랭크·연결 계단·지름길·샛길)이
갈림길도 집 모서리도 아닌 곳에서 꺾이면, 꺾인 안쪽에 그 길이 비켜 간 까닭이 되는 것을 둔다:
  big_tree(묵은 큰 나무: 楠·榎·銀杏 — 베지 않고 길이 돌아감) · hokora(작은 사당·地蔵 — 옮기면 안 됨) ·
  well(옛 우물·물 긷는 자리) · rock(파내지 못한 큰 바위, 비탈의 露岩) · kaki(뒤뜰 감나무)
결정적(같은 입력 → 같은 출력). 언리얼에선 Fab 나무·바위·사당 소품으로 바꿔 낄 자리(features[].type).
"""
import math
import numpy as np
from matplotlib.path import Path

KINDS = {   # 종류: (발밑 반지름 r, 높이 h, 설명)
    "big_tree": (0.6, 11.0, "묵은 큰 나무(楠·榎) — 길이 뿌리를 피해 돌아감, 그늘 쉼터"),
    "kaki": (0.35, 5.5, "뒤뜰 감나무 — 골목이 담 모서리와 나무 사이로 꺾임"),
    "hokora": (0.7, 1.6, "작은 사당·地蔵堂 — 옮기면 안 되는 것, 길이 비켜 감"),
    "well": (0.75, 1.0, "옛 공동 우물(井戸) — 물 긷던 자리가 골목 가운데 남음"),
    "rock": (0.9, 1.4, "파내지 못한 큰 바위(露岩) — 비탈 길이 바위를 감아 돎"),
}
SKIP_KINDS = ("indoor", "tunnel", "ustair", "through", "bridge", "station")


def _resample(q, step=0.5):
    out = [q[0]]
    for a, b in zip(q, q[1:]):
        n = max(1, int(np.linalg.norm(b[:2] - a[:2]) / step))
        for t in np.linspace(0, 1, n + 1)[1:]: out.append(a + (b - a) * t)
    return np.array(out)


def _seg_d(p, a, b):
    d = b - a; L2 = float(d @ d) or 1e-9; t = min(1.0, max(0.0, float((p - a) @ d) / L2))
    return float(np.linalg.norm(p - a - d * t))


def place(D, ground):
    """D = world dict(paths, buildings, approaches, retaining, tunnels). ground(x, y) = 조성 뒤 땅 높이. 돌려줌 features[]."""
    paths = [P for P in D["paths"] if P["kind"] not in SKIP_KINDS and not P.get("host")]
    ends = np.array([np.asarray(P["pts"][e][:2], float) for P in D["paths"] for e in (0, -1)])
    BP = [Path(np.asarray(b["poly"], float)) for b in D["buildings"]]
    bpolys = [np.asarray(b["poly"], float) for b in D["buildings"]]
    segs = []   # 막힘 검사용 (a, b, 반폭)
    for P in D["paths"]:
        if P["kind"] in ("indoor", "tunnel", "ustair"): continue
        q = [np.asarray(p[:2], float) for p in P["pts"]]
        segs += [(a, b, P["w"] / 2) for a, b in zip(q, q[1:])]
    for a in D.get("approaches", []):
        for sg in a.get("segs") or []:
            segs.append((np.asarray(sg["a"][:2], float), np.asarray(sg["b"][:2], float), sg["w"] / 2))
        g = a.get("garage")
        if g: c = np.asarray(g["c"]); segs.append((c, c + np.asarray(g["dir"]) * g["d"], g["w"] / 2))
        g = a.get("gate")
        if g: segs.append((np.asarray(g["a"][:2], float), np.asarray(g["b"][:2], float), 0.2))
    for w in D.get("retaining", []):
        q = [np.asarray(p[:2], float) for p in w["pts"]]
        segs += [(a, b, 0.4) for a, b in zip(q, q[1:])]
    for t in D.get("tunnels", []):
        for p in t["portals"]:
            c = np.asarray(p["at"]); segs.append((c - np.asarray(p["dir"]) * 1.0, c + np.asarray(p["dir"]) * 3.0, t["w"] / 2 + 0.3))

    def free(c, r):
        if any(bp.contains_point(c) for bp in BP): return False
        for poly in bpolys:
            if np.abs(poly.mean(0) - c).max() > 25: continue
            if min(_seg_d(c, a, b) for a, b in zip(poly, np.roll(poly, -1, 0))) < r + 0.25: return False
        for a, b, hw in segs:
            if min(abs(a[0] - c[0]), abs(b[0] - c[0])) > 30 and (a[0] - c[0]) * (b[0] - c[0]) > 0: continue
            if _seg_d(c, a, b) < hw + r + 0.2: return False
        return True

    feats = []
    for P in paths:
        q = _resample(np.asarray([p[:3] for p in P["pts"]], float))
        if len(q) < 9: continue
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :2], axis=0), axis=1))])
        hd = np.arctan2(*(np.gradient(q[:, 1]), np.gradient(q[:, 0])))
        last = -1e9
        for i in range(len(q)):
            if s[i] < 2.5 or s[-1] - s[i] < 2.5 or s[i] - last < 6: continue
            a = np.searchsorted(s, s[i] - 2.5); b = min(len(q) - 1, np.searchsorted(s, s[i] + 2.5))
            turn = (hd[b] - hd[a] + math.pi) % (2 * math.pi) - math.pi
            if abs(math.degrees(turn)) < 30: continue
            # 이 구간에서 가장 많이 꺾이는 점(꼭지)만
            win = [(abs(((hd[min(len(q) - 1, j + 3)] - hd[max(0, j - 3)] + math.pi) % (2 * math.pi)) - math.pi), j) for j in range(a, b + 1)]
            j = max(win)[1]; p = q[j, :2]
            if len(ends) and np.min(np.linalg.norm(ends - p, axis=1)) < 3.5: continue          # 갈림길 = 꺾일 이유 있음
            # 집 모서리를 도는 꺾임 = 이유 있음(안쪽 3 m 안에 집 변)
            t_ = np.array([math.cos(hd[j]), math.sin(hd[j])]); nin = np.array([-t_[1], t_[0]]) * (1 if turn > 0 else -1)
            probe = p + nin * (P["w"] / 2 + 1.2)
            if any(bp.contains_point(probe) or bp.contains_point(p + nin * (P["w"] / 2 + 2.5)) for bp in BP): continue
            z = float(ground(*p))
            h = sum(map(ord, P["id"])) + j
            pref = ["rock", "big_tree"] if P["src"] in ("XP",) or P["kind"] in ("stair", "informal") and z > 20 else \
                   ["well", "kaki", "hokora"] if (P.get("purpose") == "roji" or P["id"].startswith("ROJI")) else \
                   ["big_tree", "hokora", "rock"]
            pref = pref[h % len(pref):] + pref[:h % len(pref)]
            for kind in pref:
                r = KINDS[kind][0]
                for extra in (0.25, 0.6, 1.0):
                    c = p + nin * (P["w"] / 2 + r + extra)
                    if free(c, r):
                        fid = f"F{len(feats):02d}"
                        feats.append(dict(id=fid, type=kind, at=[round(float(c[0]), 2), round(float(c[1]), 2), round(float(ground(*c)), 2)],
                                          r=r, h=KINDS[kind][1], why=f"{P['id']} 꺾임({abs(math.degrees(turn)):.0f}°)의 이유: {KINDS[kind][2]}", path=P["id"]))
                        segs.append((c, c, r))
                        last = s[j]; break
                else: continue
                break
    return feats
