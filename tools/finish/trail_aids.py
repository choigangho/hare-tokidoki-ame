"""샛길·숨은 길·지름길 오르내리기 도움(사다리·디딤돌) — 걷기 검사가 남긴 '막힘·낙차'를 보고 그 자리에 놓음.

make_finish 가 맨 끝(clear_paths 다음)에 부름. 순서:
  1) tools/plan10/walk.py 로 지금 메시(블록아웃 + 마감)를 걸어 봄 → 비공식(informal)·지름길(shortcut) 길의 blocked·drop 만.
  2) 그 자리에서 길 방향으로 0.2 m 씩 앞을 더듬어 '올라설 바닥'(막힘) 또는 '내려설 바닥'(낙차)을 찾음
     (길 설계 높이에서 1 m 안 — 샛길은 2 m 안: 石垣 샛길은 돌담 위를 타고 가는 게 오히려 숨은 길답다, 몸이 들어가는 곳).
  3) 높이 차 h: 1.28 m 넘음 → 녹슨 쇠 사다리(ladders.py 와 같은 모양, ladders.json 에 더함 = 게임에서 오르내림),
     그 밖(1.28 m 안 낙차 = 뛰어내림, 몸이 걸리는 막힘 등)은 표에만. (막돌 디딤돌은 돌 옆면이 길을 막아 껐음)
결과: SM_Finish_AIDS.glb + finish_AIDS.json(표: aids) — Finish10 이 다른 구역과 똑같이 읽음.
"""
import os, sys, json
import numpy as np
from kit import FMesh, hull
import ladders

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "plan10"))


def _line_at(Q, x, y):
    """길 점 Q 에서 (x, y) 에 가장 가까운 자리: (앞 방향 t, 그 점까지 거리 s, 설계 높이 함수)."""
    best = None
    for k in range(len(Q) - 1):
        a, b = Q[k, :2], Q[k + 1, :2]; ab = b - a; L2 = ab @ ab
        if L2 < 1e-9: continue
        u = min(1, max(0, ((x, y) - a) @ ab / L2)); c = a + ab * u
        d = np.hypot(*(c - (x, y)))
        if best is None or d < best[0]: best = (d, k, u)
    _, k, u = best
    t = (Q[k + 1, :2] - Q[k, :2]); t = t / np.linalg.norm(t)
    S = np.r_[0, np.cumsum(np.hypot(*np.diff(Q[:, :2], axis=0).T))]
    s0 = S[k] + u * (S[k + 1] - S[k])
    zd = lambda s: float(np.interp(s, S, Q[:, 2]))
    def dir_at(s):
        j = int(np.clip(np.searchsorted(S, s) - 1, 0, len(Q) - 2))
        v = Q[j + 1, :2] - Q[j, :2]; return v / max(np.linalg.norm(v), 1e-9)
    return t, s0, zd, dir_at, S[-1]


def build(W, mdir, out, log=print):
    import walk
    old = os.path.join(out, "SM_Finish_AIDS.glb")
    if os.path.exists(old): os.remove(old)                     # 지난번 도움은 빼고 걸어 봄(안 그러면 고친 자리가 사라져 번갈아 생겼다 없어짐)
    wj = os.path.join(HERE, "..", "..", "docs", "design", "v10", "world_v10.json")
    pre = walk.load(mdir, json.load(open(wj)))
    FB, SB, LB, sm = pre
    issues = walk.main(mdir, wj, pre)
    pr = walk.Probe(FB, SB, LB, sm)
    PP = {P["id"]: P for P in W["paths"]}
    m = FMesh(); aids, lad, seen = [], [], []
    p_l = os.path.join(out, "ladders.json")
    for e in (json.load(open(p_l)) if os.path.exists(p_l) else []):       # 이미 선 사다리 둘레 2.5 m 는 건너뜀(겹쳐 세우지 않게)
        if not e["id"].startswith("aid:"): seen.append((e["at"][0], e["at"][1]))
    for it in issues:
        if it["pk"] not in ("informal", "shortcut") or it["kind"] not in ("blocked", "drop"): continue
        P = PP.get(it["path"])
        if P is None: continue
        x, y, z0 = it["at"]
        if any(np.hypot(x - a, y - b) < 2.5 for a, b in seen): continue
        Q = np.asarray([q[:3] for q in P["pts"]], float)
        if len(Q) < 2: continue
        _, s0, zd, dir_at, Ltot = _line_at(Q, x, y)
        found = None
        for ds in np.arange(0.2, 3.01, 0.2):
            s = min(s0 + ds, Ltot); t = dir_at(s)
            c = np.array([x, y]) + t * ds
            zs, _ = FB.at(c[0], c[1], 0.12)
            if not len(zs): continue
            want = zd(s)
            if it["kind"] == "blocked":
                cand = [f for f in np.unique(np.round(zs, 2)) if z0 + 0.3 < f < z0 + 4.5 and abs(f - want) < (2.0 if P['kind'] == 'informal' else 1.0) and not pr.body(c[0], c[1], f, walk.R_NARROW, walk.H_CROUCH)]
            else:
                cand = [f for f in np.unique(np.round(zs, 2)) if f < z0 - 0.48 and abs(f - want) < 1.0 and not pr.body(c[0], c[1], f, walk.R_NARROW, walk.H_CROUCH)]
            if cand:
                found = (ds, c, float(min(cand) if it["kind"] == "blocked" else max(cand)), t); break
        if not found:
            aids.append(dict(path=it["path"], at=it["at"], kind="none", why=it["why"])); continue
        ds, c, f, t = found
        if it["kind"] == "blocked": lo, hi, d = z0, f, t; E = np.array([x, y]) + t * min(0.25, ds * 0.5)
        else: lo, hi, d = f, z0, -t; E = np.array([x, y]) + t * min(0.15, ds * 0.5)
        h = hi - lo
        if h > walk.MANTLE - 0.05: E = ladders.dodge(E, d, lo, hi)
        seen.append((x, y))
        rg = ladders._rng(it["path"], round(x, 1), round(y, 1))
        if h > walk.MANTLE - 0.05:
            at = E - d * 0.15
            ladders._mesh(m, at, d, lo, hi, rg)
            lad.append(dict(id="aid:%s@%.1f,%.1f" % (it["path"], x, y), foot=[*map(float, E - d * 0.6), lo],
                            land=[*map(float, E + d * 0.45), hi], at=[float(at[0]), float(at[1])], d=[float(d[0]), float(d[1])]))
            aids.append(dict(path=it["path"], at=[round(float(E[0]), 2), round(float(E[1]), 2), lo], kind="ladder", h=round(h, 2)))
        elif False and h > walk.STEP_UP:     # 디딤돌: 돌 옆면이 오히려 길을 막아(걷기 검사 SC_climb·INF01) 끔 — 1.28 m 안 낙차는 그냥 뛰어내림
            q = E - d * 0.35; tn = np.array([-d[1], d[0]])                 # 낮은 쪽에 막돌 디딤돌 한 단(윗면 = 가운데 높이)
            ztop = lo + h / 2; pts = []
            for k in range(8):
                a = 2 * np.pi * k / 8 + rg.uniform(-0.15, 0.15); r = rg.uniform(0.22, 0.3)
                v = q + d * np.cos(a) * r * 0.8 + tn * np.sin(a) * r * 1.2
                pts += [[*v, ztop + rg.uniform(-0.015, 0.0)], [*v, lo - 0.25]]
            hull(m, "W_ishizumi~v", np.array(pts), (0.47, 0.45, 0.4, 1.0), None)
            aids.append(dict(path=it["path"], at=[round(float(q[0]), 2), round(float(q[1]), 2), round(ztop, 2)], kind="step", h=round(h, 2)))
        else:
            aids.append(dict(path=it["path"], at=it["at"], kind="none", why=it["why"]))
    from kit import write_glb
    write_glb(os.path.join(out, "SM_Finish_AIDS.glb"), m)
    json.dump(dict(zone="AIDS", note="샛길 오르내리기 도움 %d곳" % sum(a["kind"] != "none" for a in aids), poly=[], decals=[], weeds=[], cuts=[], aids=aids),
              open(os.path.join(out, "finish_AIDS.json"), "w"), ensure_ascii=False, indent=0)
    p = os.path.join(out, "ladders.json")
    L0 = json.load(open(p)) if os.path.exists(p) else []
    json.dump([e for e in L0 if not e["id"].startswith("aid:")] + lad, open(p, "w"), ensure_ascii=False, indent=0)
    for a in aids: log("[aids] %s %s %s %s" % (a["path"], a["kind"], a["at"], a.get("h", a.get("why", ""))))
    return aids
