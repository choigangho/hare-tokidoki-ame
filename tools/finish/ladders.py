"""녹슨 쇠 사다리(지름길) — 지붕 지름길이 지붕 끝에서 수직으로 내려가는 곳(R_roof·M2_roof 등)에 사다리를 세우고,
게임이 오르내릴 수 있게 자리표(ladders.json)를 씀. 사용자 2026-12-09 핵심 놀이 = "비 그친 사이 지름길로 먼저 가기".

  - 지름길(kind shortcut) 점 사이에서 높이가 1.28 m(턱오르기 한도) 넘게 바뀌고 수평 4 m 안이면 = 사다리 자리.
    벽(지붕 끝) 자리는 host 건물 다각형과 그 토막이 만나는 점(없으면 토막 가운데).
  - 사다리: 기둥 두 개(간격 44 cm) + 가로대 28 cm 마다 + 위 끝은 지붕 위로 0.9 m 솟았다 지붕 쪽으로 꺾임(손잡이) + 벽 받침쇠.
  - world 의 climbs(높이 1 m 넘는 곳, make_meshes 가 이미 사다리를 세움)도 자리표에만 넣음.
ladders.json: [{id, foot:[x,y,z], land:[x,y,z], at:[x,y], d:[dx,dy]}] — 설계 좌표. foot = 사다리 앞 땅, land = 위에 올라선 자리,
at = 사다리 가로대 가운데(평면), d = 사다리에서 위쪽 디딜 곳 방향(수평 단위). Player10 이 오르내림.
"""
import math
import hashlib
import numpy as np
from kit import tube

LIMIT = 1.28          # 턱오르기 한도(이보다 높으면 사다리)
STEP = 0.28


def _rng(*k):
    return np.random.default_rng(int(hashlib.md5(("lad:" + ":".join(map(str, k))).encode()).hexdigest()[:8], 16))


def _cross(a, b, P):
    """토막 a→b 가 다각형 P 의 변과 만나는 첫 점의 비율 t(없으면 None)."""
    best = None
    for i in range(len(P)):
        p, q = np.asarray(P[i], float), np.asarray(P[(i + 1) % len(P)], float)
        d1, d2 = b - a, q - p
        den = d1[0] * d2[1] - d1[1] * d2[0]
        if abs(den) < 1e-9: continue
        t = ((p[0] - a[0]) * d2[1] - (p[1] - a[1]) * d2[0]) / den
        u = ((p[0] - a[0]) * d1[1] - (p[1] - a[1]) * d1[0]) / den
        if 0 <= t <= 1 and 0 <= u <= 1 and (best is None or t < best): best = t
    return best


def _mesh(m, at, d, zlo, zhi, rg):
    """at = 사다리 평면 자리(벽 바깥 15 cm), d = 벽 쪽(위쪽 디딤) 방향."""
    t = np.array([-d[1], d[0]])
    rust = lambda: (lambda r: (0.30 + 0.12 * r, 0.22 + 0.04 * r, 0.17, 1.0))(rg.random())
    top = zhi + 0.9
    for s in (-0.22, 0.22):
        q = at + t * s
        tube(m, "X_ladder~v", np.r_[q, zlo - 0.05], np.r_[q, top], 0.021, 6, rust())
        q2 = q + d * 0.32                                                   # 위 끝: 지붕 쪽으로 꺾여 지붕에 박힘
        tube(m, "X_ladder~v", np.r_[q, top], np.r_[q2, top], 0.021, 6, rust())
        tube(m, "X_ladder~v", np.r_[q2, top], np.r_[q2, zhi - 0.02], 0.021, 6, rust())
        z = zlo + 1.0
        while z < zhi - 0.2:                                                # 벽 받침쇠
            tube(m, "X_ladder~v", np.r_[q, z], np.r_[q + d * 0.16, z], 0.012, 5, rust())
            z += 1.5
    z = zlo + 0.25
    while z < zhi + 0.75:
        tube(m, "X_ladder~v", np.r_[at - t * 0.22, z], np.r_[at + t * 0.22, z], 0.014, 6, rust())
        z += STEP


_DOORS = []


def doors(mesh_dir):
    """집·건물 문(H_door·B_door) 가운데 점들(설계 좌표) — 사다리가 문 앞을 가로막지 않게."""
    import os, sys
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plan10"))
    import walk
    out = []
    for nm in ("SM_Houses", "SM_Buildings"):
        p = os.path.join(mesh_dir, nm + ".glb")
        if not os.path.exists(p): continue
        for mat, T in walk.read_glb(p):
            ml = mat.lower()
            if "door" in ml or "glass" in ml or "sash" in ml: out.append(T.mean(1))     # 문·창(유리·새시)
    _DOORS[:] = [np.concatenate(out)] if out else []
    return _DOORS


def dodge(E, d, lo, hi=None):
    """문·창이 사다리 자리(벽 따라 ±0.8 m, 땅 ~ 사다리 위 끝)에 있으면 벽 따라 옮김(0.6 m 씩 3 m 까지, 가까운 쪽 먼저)."""
    if not _DOORS: return E
    C = _DOORS[0]; t = np.array([-d[1], d[0]])
    def hit(e):
        v = C[:, :2] - e
        return bool(((np.abs(v @ d) < 0.6) & (np.abs(v @ t) < 0.75) & (C[:, 2] > lo - 0.5) & (C[:, 2] < top)).any())
    top = (hi if hi is not None else lo + 2.0) + 0.5
    if not hit(E): return E
    for k in (0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.4, -2.4, 3.0, -3.0):
        if not hit(E + t * k): return E + t * k
    return E


def build(W, m, log=print):
    B = {b["id"]: b for b in W["buildings"]}
    out = []
    for P in W["paths"]:
        if P["kind"] != "shortcut": continue
        Q = np.asarray([p[:3] for p in P["pts"]], float)
        for k in range(len(Q) - 1):
            a, b = Q[k], Q[k + 1]
            dz = b[2] - a[2]; L = float(np.hypot(*(b[:2] - a[:2])))
            if abs(dz) <= LIMIT or L > 4.0 or L < 0.05 or abs(dz) < L: continue          # 수직에 가까운 곳만(비탈은 계단·흙길 몫)
            hi, lo = (a, b) if dz < 0 else (b, a)
            d = (hi[:2] - lo[:2]) / L                                       # 아래 → 위(벽 쪽)
            host = B.get(P.get("host") or "")
            t_ = _cross(lo[:2], hi[:2], host["poly"]) if host else None
            E = dodge(lo[:2] + (hi[:2] - lo[:2]) * (t_ if t_ is not None else 0.5), d, float(lo[2]), float(hi[2]))
            at = E - d * 0.15
            _mesh(m, at, d, float(lo[2]), float(hi[2]), _rng(P["id"], k))
            out.append(dict(id="%s#%d" % (P["id"], k), foot=[*map(float, E - d * 0.6), float(lo[2])],
                            land=[*map(float, E + d * 0.45), float(hi[2])], at=[float(at[0]), float(at[1])], d=[float(d[0]), float(d[1])]))
            log("[ladder] %s 높이 %.1f m @ (%.1f, %.1f)" % (out[-1]["id"], hi[2] - lo[2], E[0], E[1]))
    # world climbs(높이 1 m 넘음, 사다리 메시는 make_meshes): 길 방향 따라 위쪽 찾기
    PP = {P["id"]: np.asarray([p[:3] for p in P["pts"]], float) for P in W["paths"]}
    for i, cl in enumerate(W.get("climbs", [])):
        if cl["h"] < 1.0: continue
        x, y, z = cl["at"]; h = cl["h"]; Q = PP.get(cl["path"])
        if Q is None or len(Q) < 2: continue
        k = int(np.argmin(np.hypot(Q[:, 0] - x, Q[:, 1] - y)))
        a, b = Q[max(k - 1, 0)], Q[min(k + 1, len(Q) - 1)]
        t = (b[:2] - a[:2]); t = t / max(np.linalg.norm(t), 1e-9)
        if b[2] < a[2]: t = -t                                              # 길이 높아지는 쪽 = 위
        c = np.array([x, y])
        out.append(dict(id="climb%d:%s" % (i, cl["path"]), foot=[*map(float, c - t * 0.5), float(z)],
                        land=[*map(float, c + t * 0.5), float(z + h)], at=[float(x), float(y)], d=[float(t[0]), float(t[1])]))
    return out
