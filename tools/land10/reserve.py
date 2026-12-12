"""땅 자리 잡기(사용자 2026-12-12 13:18~13:19 KST): 땅을 깎거나 정해진 높이에 앉아야 하는 것은 땅 층에서 자리만 미리.
판(stamp) = 정해진 높이 평평한 판(다리 橋台·굴 입구·건널목·비밀 입구), 길처럼 다른 것이 비켜 줌(kind landing).
비움(keepout) = 땅을 안 바꾸고 blocks 종류(집·건물·문 앞 판·진입로)가 들어오면 거절, clip 종류(큰 판)는 그 칸만 잘라 냄.
"""
import numpy as np
from earthwork import Op
import geo, rail

PADKINDS = ("house", "building", "doorpad", "approach")
BIG = ("school", "shrine", "plaza", "rail")
# 비밀 지하 공간 입구 3(make_meshes.SECRET_ENT 와 같은 값): 이름, x, y, z, 방향, 폭, 길이
SECRET = [("②", 86.6, 187.4, 29.2, (0.24, 0.97), 1.3, 2.9), ("①", 130.0, 189.7, 29.4, (0.14, 0.99), 1.5, 3.2), ("④", 96.5, 211.8, 30.9, (0.0, 1.0), 1.2, 1.2)]
SCHOOL_GATE = dict(at=(214.0, 65.0), r=5.0, line=[(205.0, 72.7), (214.0, 65.0)], hw=3.0)   # 「학교 입구」 스레드 설계 대기


def _rect(c, d, back, fwd, hw):
    d = np.asarray(d, float); d = d / np.linalg.norm(d); n = np.array([-d[1], d[0]]); c = np.asarray(c, float)[:2]
    return [c - d * back - n * hw, c + d * fwd - n * hw, c + d * fwd + n * hw, c - d * back + n * hw]


def _keep(id, note, poly=None, line=None, hw=None, blocks=PADKINDS, clip=(), warn=()):
    o = Op(id, "keepout", poly=poly, line=None if line is None else np.c_[np.asarray(line, float)[:, :2], np.zeros(len(line))], hw=hw, z=0.0,
           owner="1층(비움)", note=note)
    o.blocks, o.clip, o.warn = tuple(blocks), tuple(clip), tuple(warn)
    return o


def ops(D, inb):
    out, log = [], []
    # 1) 다리·육교: 양 끝 橋台 판 + 밑 비움
    for P in D["paths"]:
        if P["kind"] != "bridge" or P["src"] != "CN" or not any(inb(q) for q in P["pts"]): continue
        Q = np.asarray([q[:3] for q in P["pts"]], float)
        for end, nb in ((Q[0], Q[1]), (Q[-1], Q[-2])):
            d = end[:2] - nb[:2]
            out.append(Op(f"abut:{P['id']}@{end[0]:.0f},{end[1]:.0f}", "landing", poly=_rect(end, d, 0.0, 1.5, P["w"] / 2 + 0.3), z=float(end[2]),
                          max_band=2.0, owner="1층(다리 끝)", note=f"{P['id']} 橋台"))
        L_ = np.hypot(*np.diff(Q[:, :2], axis=0).T).sum()
        if L_ > 3.5:
            u0 = (Q[1, :2] - Q[0, :2]); u0 /= np.linalg.norm(u0); u1 = (Q[-2, :2] - Q[-1, :2]); u1 /= np.linalg.norm(u1)
            mid = np.vstack([Q[0, :2] + u0 * 1.5, Q[1:-1, :2], Q[-1, :2] + u1 * 1.5])
            out.append(_keep(f"keep:under:{P['id']}", f"{P['id']} 다리 밑", line=mid, hw=P["w"] / 2 + 1.0))
        log.append(f"다리 {P['id']}: 끝 판 2 + 밑 비움")
    # 2) 굴·지하 계단: 입구(덮임 시작) 판 + 덮인 토막 위 집 비움
    for T in D["tunnels"]:
        pts = T["pts"]
        if not any(inb(p) for p in pts): continue
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            if a[3] != b[3]:
                cov, op_ = (b, a) if b[3] else (a, b)
                d = np.asarray(op_[:2]) - np.asarray(cov[:2])
                if np.linalg.norm(d) < 1e-6: continue
                out.append(Op(f"portal:{T['path']}@{cov[0]:.0f},{cov[1]:.0f}", "landing", poly=_rect(cov, d, 0.0, 1.2, T["w"] / 2 + 0.5),
                              z=float(op_[2]), max_band=2.0, owner="1층(굴 입구)", note=f"{T['path']} 坑門"))
                log.append(f"굴 {T['path']} 입구 판")
        cv = [p[:2] for p in pts if p[3]]
        if len(cv) >= 2:
            zt = max(p[2] for p in pts if p[3]) + T.get("clear", 2.0)
            out.append(_keep(f"keep:over:{T['path']}", f"{T['path']} 굴 위(천장 {zt:.1f}) — 집 바닥과 맞닿는지 5층에서 확인", line=cv, hw=T["w"] / 2 + 1.0,
                             blocks=(), warn=("house", "building")))
    # 3) 건널목(踏切): 땅 위 길이 선로 가운데선을 건너는 자리 = 레일 높이 판
    for P in D["paths"]:
        if P["kind"] in ("bridge", "tunnel", "ustair", "indoor", "through", "station") or P["src"] == "INF" or P.get("host"): continue
        Q = np.asarray([q[:3] for q in P["pts"]], float)
        s = Q[:, 1] - rail.y_of(Q[:, 0])
        for i in np.nonzero(np.sign(s[:-1]) * np.sign(s[1:]) < 0)[0]:
            t = s[i] / (s[i] - s[i + 1]); p = Q[i] + (Q[i + 1] - Q[i]) * t
            if not inb(p): continue
            zr = float(rail.z_of(p[0])[0]); d = Q[i + 1, :2] - Q[i, :2]
            out.append(Op(f"cross:{P['id']}@{p[0]:.0f}", "landing", poly=_rect(p, d, rail.CUT_W, rail.CUT_W, P["w"] / 2 + 0.5), z=zr, max_band=2.0,
                          owner="1층(건널목)", note=f"{P['id']} 踏切(길 {p[2]:.2f} / 레일 {zr:.2f})"))
            log.append(f"건널목 {P['id']} x{p[0]:.0f}: 길 높이 {p[2]:.2f} vs 레일 {zr:.2f}")
    # 4) 개울: 바닥 + 둑 비움(護岸은 3층)
    xs = np.arange(60, 305, 2.0)
    line = [(x, geo.yc(x)) for x in xs if inb((x, geo.yc(x)))]
    if len(line) >= 2:
        out.append(_keep("keep:creek", "개울 바닥·둑", line=line, hw=1.5 + 1.5, blocks=("house", "doorpad", "approach"), warn=("building",)))
        log.append("개울 비움 띠")
    # 5) 큰 나무: 뿌리 자리 = 깎지 않는 땅(집·판 거절, 큰 판은 그 둘레만 잘라 냄)
    for f in D["features"]:
        if f["type"] != "big_tree" or not inb(f["at"]): continue
        r = max(2.5, 0.25 * f["h"]); c = np.asarray(f["at"][:2])
        poly = [c + r * np.array([np.cos(a), np.sin(a)]) for a in np.linspace(0, 2 * np.pi, 20, endpoint=False)]
        out.append(_keep(f"keep:tree:{f['id']}", f"큰 나무 {f['id']} 뿌리 r{r:.1f}", poly=poly, clip=BIG))
        log.append(f"큰 나무 {f['id']} 뿌리 r{r:.1f} m")
    # 6) 비밀 공간 입구: 입구 판 + 둘레 비움
    for nm, x, y, z, d, w, Ln in SECRET:
        if not inb((x, y)): continue
        out.append(Op(f"secret:{nm}", "landing", poly=_rect((x, y), d, 0.0, Ln, w / 2 + 0.3), z=z, max_band=2.0, owner="1층(비밀 입구)", note=f"비밀 입구 {nm}"))
        log.append(f"비밀 입구 {nm}")
    # 7) 학교 정문·学校坂: 설계 대기 → 집·판 금지
    g = SCHOOL_GATE
    if inb(g["at"]):
        out.append(_keep("keep:school_gate", "학교 정문·学校坂(「학교 입구」 설계 대기)", line=g["line"], hw=g["hw"],
                         blocks=("house", "doorpad", "approach"), warn=("building",)))   # 特別棟은 이미 있음 → 겹침은 확인 목록으로
        log.append("학교 정문 비움")
    return out, log
