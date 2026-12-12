"""이음 자리(소켓) — 땅 층이 미리 비워 두는 '끼울 자리' 표.

레고 홈처럼, 서로 다른 층의 물건이 만나는 곳은 겹쳐서 통과시키지 않고 반듯한 평평한 판을 먼저 둠:
  - 계단 이음판(landing): 계단이 골목에 닿는 끝. 골목 높이, 계단 폭 + 0.3 m 양옆, 골목 띠 밖으로 0.8 m 나옴.
    계단은 이 판의 반듯한 변에서 시작(골목의 울퉁불퉁한 가장자리와 직접 안 만남).
  - 문 앞 판(doorpad): 문마다 하나. 문턱 높이, 문 폭 + 0.3 m 양옆, 깊이 1.2 m(勝手口 0.9 m).
    문이 계단 중간에 붙으면 그 계단에 문 높이 층계참(stairpad)을 끼움.
  - 문 자리표(doors): 집마다 玄関(지금 approaches) + 勝手口(옆벽 뒤쪽 모서리 쪽, 기본값),
    관통 건물은 관통 길이 벽을 지나는 자리 = 문(共用玄関·裏口).
놓기 담당(earthwork.apply)은 이 판들을 길·집보다 먼저 놓고, 길·집이 판에 비켜 줌.
"""
import numpy as np

LAND_SIDE, LAND_OUT, LAND_BACK = 0.3, 0.8, 0.3
DOOR_W = {"玄関": 0.9, "勝手口": 0.8, "共用玄関": 1.2, "裏口": 0.9}
DOOR_D = {"玄関": 1.2, "勝手口": 0.9, "共用玄関": 1.5, "裏口": 1.2}


def _rect(c, d, back, fwd, hw):
    d = np.asarray(d, float); d = d / np.linalg.norm(d); n = np.array([-d[1], d[0]])
    c = np.asarray(c, float)[:2]
    return [c - d * back - n * hw, c + d * fwd - n * hw, c + d * fwd + n * hw, c - d * back + n * hw]


def _dist_line(p, pts):
    best = (1e9, None, None)
    for a, b in zip(pts, pts[1:]):
        d = b[:2] - a[:2]; L2 = max(float(d @ d), 1e-9)
        t = float(np.clip((p[:2] - a[:2]) @ d / L2, 0, 1)); q = a[:2] + t * d
        r = float(np.hypot(*(p[:2] - q)))
        if r < best[0]: best = (r, a[2] + t * (b[2] - a[2]), q)
    return best


def stair_landings(stairs, lanes):
    """stairs, lanes: [(id, pts(N,3), w)]. 돌려줌: landings [dict], 새 계단 선 {id: pts}."""
    out, new = [], {}
    for sid, P, w in stairs:
        P = np.asarray(P, float).copy()
        for end in (0, -1):
            e = P[end]; nb = P[1] if end == 0 else P[-2]
            d = nb[:2] - e[:2]; d = d / np.linalg.norm(d)         # 끝 → 계단 안쪽
            best = None
            for lid, Q, lw in lanes:
                r, z, q = _dist_line(e, np.asarray(Q, float))
                if r <= lw / 2 + 1.0 and (best is None or r < best[0]): best = (r, z, lid, Q, lw)
            if best is None: continue
            _, zl, lid, Q, lw = best
            t = 0.0                                              # 끝에서 계단 쪽으로 걸어 골목 띠 밖으로 나가는 거리
            while t < 6 and _dist_line(e + np.r_[d * t, 0], np.asarray(Q, float))[0] <= lw / 2: t += 0.1
            fwd = t + LAND_OUT
            poly = _rect(e, d, LAND_BACK, fwd, w / 2 + LAND_SIDE)
            out.append(dict(id=f"land:{sid}{'a' if end == 0 else 'b'}", poly=poly, z=round(float(zl), 2), lane=lid, stair=sid))
            ne = np.r_[e[:2] + d * fwd, zl]                     # 계단은 판 변에서 시작
            P[end] = ne
        new[sid] = P
    return out, new


def house_doors(D, box_ok, polys):
    """집 문 자리표. polys = {id: 바뀐 부지}(덮어씀). 돌려줌 [dict(bld, kind, p, face, z, w, d)]."""
    doors = []
    A = {a["bld"]: a for a in D.get("approaches", []) if a.get("door")}
    for b in D["buildings"]:
        if not b["play"] or b["src"] == "BLD": continue
        poly = np.asarray(polys.get(b["id"], b["poly"]), float)
        if not box_ok(poly.mean(0)): continue
        pd = b.get("pad") or {}
        a = A.get(b["id"])
        if a is None or pd.get("type") == "F": continue   # 매달린 집(F)은 다리로 들어감 = 2층 몫                                   # 문 자리 없는 집(매달린 집 등) = 따로 보고
        f = np.asarray(a["door_face"], float); f = f / np.linalg.norm(f)
        doors.append(dict(bld=b["id"], kind="玄関", p=list(a["door"][:2]), face=f.tolist(), z=float(a["door"][2]),
                          w=DOOR_W["玄関"], d=DOOR_D["玄関"]))
        # 勝手口: 玄関 벽 말고 이웃 옆벽, 뒤쪽 모서리에서 1 m 안쪽. 바닥 높이(단 z)
        n = len(poly); k = int(pd.get("front_edge", 0)) % n
        best = None
        for side in ((k + 1) % n, (k - 1) % n):
            p0, p1 = poly[side], poly[(side + 1) % n]
            L = float(np.linalg.norm(p1 - p0))
            if L < 2.5: continue
            # 뒤쪽 끝 = 玄関 벽에서 먼 꼭짓점
            fa = poly[k]; fb = poly[(k + 1) % n]; fm = (fa + fb) / 2
            far, near = (p1, p0) if np.linalg.norm(p1 - fm) > np.linalg.norm(p0 - fm) else (p0, p1)
            u = (near - far) / L; p = far + u * 1.0
            nrm = np.array([u[1], -u[0]])
            if np.dot(nrm, p - poly.mean(0)) < 0: nrm = -nrm
            sc = float(np.dot(nrm, f))                          # 玄関 쪽을 덜 봄 = 뒤쪽 옆벽 우선
            if best is None or sc < best[0]: best = (sc, p, nrm)
        if best is not None:
            zf = float(pd.get("z", a["door"][2]))
            doors.append(dict(bld=b["id"], kind="勝手口", p=best[1].tolist(), face=best[2].tolist(), z=zf,
                              w=DOOR_W["勝手口"], d=DOOR_D["勝手口"]))
    return doors


def through_doors(D, ids):
    """관통 건물: 관통 길(through)이 부지 벽을 지나는 자리 = 문. 낮은 쪽 共用玄関, 높은 쪽 裏口."""
    from matplotlib.path import Path
    out = []
    B = {b["id"]: b for b in D["buildings"]}
    for p in D["paths"]:
        if p["kind"] != "through" or p["id"] not in ids: continue
        b = B[p["id"]]; poly = np.asarray(b["poly"], float); pp = Path(poly)
        P = np.asarray(p["pts"], float)
        hits = []
        for a, c in zip(P, P[1:]):
            s = np.linspace(0, 1, 60); Q = a + (c - a) * s[:, None]
            ins = pp.contains_points(Q[:, :2])
            for i in np.nonzero(ins[1:] != ins[:-1])[0]:
                q = Q[i + 1] if ins[i + 1] else Q[i]
                inward = (c - a)[:2] if ins[i + 1] else (a - c)[:2]
                hits.append((q, -inward / np.linalg.norm(inward)))
        hits.sort(key=lambda h: h[0][2])
        for j, (q, f) in enumerate(hits):
            kind = "共用玄関" if j == 0 else "裏口"
            out.append(dict(bld=p["id"], kind=kind, p=q[:2].tolist(), face=f.tolist(), z=float(q[2]),
                            w=DOOR_W[kind], d=DOOR_D[kind]))
    return out


def door_pads(doors):
    pads = []
    for i, dr in enumerate(doors):
        poly = _rect(dr["p"], dr["face"], 0.0, dr["d"], dr["w"] / 2 + 0.3)
        pads.append(dict(id=f"door:{dr['bld']}:{dr['kind']}", poly=poly, z=round(dr["z"], 2), door=dr))
    return pads
