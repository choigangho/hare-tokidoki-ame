"""시설물 간섭 검사(2026-12-09). world_v10.json 의 집·옹벽·현관 계단·문기둥·차고·난간·측구·굴 입구·이유물(features)·길 띠를
평면 다각형 + 높이 범위로 바꿔, 서로 겹치면 안 되는 짝만 골라 겹침을 찾는다.
사용: python3 clash.py [world.json] [--json out.json]   (world.py 가 끝에 불러서 checks.clash 로도 적음)"""
import json, sys, math
import numpy as np
from matplotlib.path import Path

BODY = 1.1     # grade.BODY: 옹벽 몸통 두께(높은 쪽으로)


def rect(a, b, w, off=0.0):
    a = np.asarray(a[:2], float); b = np.asarray(b[:2], float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-6: d = np.array([1e-3, 0]); L = 1e-3
    n = np.array([-d[1], d[0]]) / L
    c0, c1 = off - w / 2, off + w / 2
    return np.array([a + n * c0, b + n * c0, b + n * c1, a + n * c1])


def sq(c, s):
    c = np.asarray(c[:2], float); h = s / 2
    return np.array([c + [-h, -h], c + [h, -h], c + [h, h], c + [-h, h]])


def shrink(P, m):
    """다각형을 무게중심 쪽으로 m 만큼 줄임(맞닿기만 한 것은 겹침으로 안 셈)."""
    P = np.asarray(P, float); c = P.mean(0); d = P - c; L = np.linalg.norm(d, axis=1, keepdims=True)
    return c + d * np.clip((L - m) / np.maximum(L, 1e-9), 0.05, 1)


def overlap(P, Q):
    P = shrink(P, 0.08); Q = shrink(Q, 0.08)
    if P[:, 0].max() < Q[:, 0].min() or Q[:, 0].max() < P[:, 0].min() or P[:, 1].max() < Q[:, 1].min() or Q[:, 1].max() < P[:, 1].min():
        return False
    return Path(np.vstack([P, P[:1]]), closed=True).intersects_path(Path(np.vstack([Q, Q[:1]]), closed=True), filled=True)


def items(D):
    """(종류, 주인, 다각형, z0, z1, 덧정보)"""
    out = []
    for b in D["buildings"]:
        if not b.get("play"): continue
        out.append(("house", b["id"], np.asarray(b["poly"], float), b["z0"], b["top"], {}))
    for i, w in enumerate(D.get("retaining", [])):
        P = w["pts"]
        for k in range(len(P) - 1):
            out.append(("wall", f"W{i}", rect(P[k], P[k + 1], BODY * 0.6, w["hi"] * BODY * 0.3),
                        min(w["bot"][k], w["bot"][k + 1]), max(w["top"][k], w["top"][k + 1]), dict(src=w.get("src"), line=rect(P[k], P[k + 1], 0.2))))
    for a in D.get("approaches", []):
        for sg in a.get("segs") or []:
            A_, B_ = np.asarray(sg["a"], float), np.asarray(sg["b"], float)
            n_ = max(1, int(np.linalg.norm(B_[:2] - A_[:2]) / 0.6))
            for k in range(n_):      # 계단은 0.6 m 토막마다 제 높이(벽 윗면과 같은 높이로 맞닿는 꼭대기는 간섭 아님)
                p0 = A_ + (B_ - A_) * k / n_; p1 = A_ + (B_ - A_) * (k + 1) / n_
                out.append(("step" if sg["kind"] == "stairs" else "walk", a["bld"], rect(p0, p1, sg["w"]), min(p0[2], p1[2]) + 0.3, max(p0[2], p1[2]) + 2.0, dict(kind=sg["kind"])))
        g = a.get("gate")
        if g:
            for p in (g["a"], g["b"]): out.append(("gatepost", a["bld"], sq(p, 0.3), g["a"][2], g["a"][2] + g["h"], {}))
        gr = a.get("garage")
        if gr:
            c = np.asarray(gr["c"]); d = np.asarray(gr["dir"])
            out.append(("garage", a["bld"], rect(c, c + d * gr["d"], gr["w"]), gr["z"], gr["z"] + gr["h"], {}))
    for i, g in enumerate(D.get("guards", [])):
        P = g["pts"]
        for k in range(len(P) - 1):
            out.append(("guard", f"G{i}", rect(P[k], P[k + 1], 0.1), P[k][2], P[k][2] + 1.1, {}))
    host = {P["id"] for P in D["paths"] if P.get("host")}
    for e in D["finish"]["edges"]:
        if e["cls"] != "rail" or len(e["pts"]) < 2 or e["path"] in host: continue     # 지붕 위 길 난간은 그 집 위
        P = e["pts"]
        for k in range(len(P) - 1):
            z = P[k][2] if len(P[k]) > 2 else 0
            out.append(("rail", e["path"] + ":" + e["side"], rect(P[k], P[k + 1], 0.1), z, z + 1.1, dict(type=e["type"])))
    for t in D.get("tunnels", []):
        for p in t["portals"]:
            c = np.asarray(p["at"]); d = np.asarray(p["dir"])
            out.append(("portal", t["path"], rect(c - d * 0.3, c + d * 0.3, t["w"]), p["z"], p["top"], {}))   # 입구 구멍만(양옆 날개벽은 정상)
    for f in D.get("features", []):
        out.append(("feature", f["id"], sq(f["at"], 2 * f["r"]), f["at"][2], f["at"][2] + f.get("h", 2.0), dict(type=f["type"])))
    for P in D["paths"]:
        if P["kind"] in ("indoor", "tunnel", "ustair", "through") or P.get("host"): continue
        q = P["pts"]
        for k in range(len(q) - 1):
            out.append(("path", P["id"], rect(q[k], q[k + 1], P["w"]), min(q[k][2], q[k + 1][2]) - 0.3, max(q[k][2], q[k + 1][2]) + 2.0, dict(kind=P["kind"])))
    return out


# 겹치면 안 되는 짝(순서 무관). 값 = 설명
BAD = {
    ("house", "step"): "남의 집을 뚫는 현관 계단", ("house", "garage"): "남의 집에 박힌 차고·물치",
    ("house", "gatepost"): "집 안에 선 문기둥", ("house", "guard"): "집을 뚫는 난간", ("house", "rail"): "집을 뚫는 길 난간",
    ("house", "portal"): "집에 박힌 굴 입구", ("house", "feature"): "집과 겹친 나무·사당·바위",
    ("step", "step"): "현관 계단끼리 겹침", ("step", "garage"): "계단과 차고 겹침", ("step", "guard"): "계단을 가로지르는 난간",
    ("step", "rail"): "계단을 가로지르는 길 난간", ("step", "feature"): "계단 위 나무·사당·바위", ("step", "path"): "계단이 길로 튀어나옴",
    ("walk", "guard"): "현관길을 막는 난간", ("walk", "rail"): "현관길을 막는 길 난간",
    ("gatepost", "path"): "길 위에 선 문기둥", ("gatepost", "step"): "계단 위 문기둥", ("garage", "garage"): "차고끼리 겹침",
    ("garage", "path"): "차고가 길로 튀어나옴", ("guard", "rail"): "난간 두 겹", ("guard", "guard"): "난간 두 겹",
    ("feature", "path"): "길 위 나무·사당·바위", ("feature", "feature"): "이유물끼리 겹침", ("feature", "wall"): "옹벽에 박힌 이유물",
    ("portal", "wall"): "굴 입구를 막는 옹벽", ("wall", "step"): "계단을 막는 옹벽", ("wall", "gatepost"): "옹벽 속 문기둥",
}


def check(D, max_list=400):
    It = items(D)
    # 칸 나누기(8 m)
    grid = {}
    for k, it in enumerate(It):
        P = it[2]; lo = np.floor(P.min(0) / 8).astype(int); hi = np.floor(P.max(0) / 8).astype(int)
        for i in range(lo[0], hi[0] + 1):
            for j in range(lo[1], hi[1] + 1): grid.setdefault((i, j), []).append(k)
    seen = set(); found = []
    for cell in grid.values():
        for x in range(len(cell)):
            for y in range(x + 1, len(cell)):
                a, b = cell[x], cell[y]
                if (a, b) in seen: continue
                seen.add((a, b))
                A, B = It[a], It[b]
                key = (A[0], B[0]) if (A[0], B[0]) in BAD else (B[0], A[0])
                if key not in BAD: continue
                if A[1] == B[1]: continue                          # 같은 주인(제 집 현관·같은 벽 토막)
                if A[0] in ("guard", "rail") and B[0] in ("guard", "rail") and A[1] == B[1]: continue
                if min(A[4], B[4]) - max(A[3], B[3]) < 0.15: continue     # 높이가 안 겹침(다리 밑·옹벽 위 등)
                if key == ("house", "step") or key == ("house", "garage") or key == ("house", "gatepost"):
                    hs = A if A[0] == "house" else B; ot = B if hs is A else A
                    if ot[1] == hs[1]: continue
                if key == ("garage", "path"):
                    ga = A if A[0] == "garage" else B; pa = B if ga is A else A
                    if not overlap(shrink(ga[2], 0.4), pa[2]): continue        # 입구가 길 가장자리에 닿는 건 정상
                if key == ("step", "path"):
                    st = A if A[0] == "step" else B; pa = B if st is A else A
                    # 길 가장자리에서 시작하는 계단은 정상 → 계단 몸이 길 띠 안으로 0.4 m 넘게 들어간 것만
                    if not overlap(shrink(st[2], 0.4), pa[2]): continue
                if key == ("portal", "wall"):              # 입구 양옆 날개벽은 정상 → 벽 선이 입구 구멍을 지날 때만
                    wl = A if A[0] == "wall" else B; po = B if wl is A else A
                    if not overlap(wl[5]["line"], po[2]): continue
                if not overlap(A[2], B[2]): continue
                c = (A[2].mean(0) + B[2].mean(0)) / 2
                found.append(dict(what=BAD[key], a=f"{A[0]}:{A[1]}", b=f"{B[0]}:{B[1]}", at=[round(float(c[0]), 1), round(float(c[1]), 1)]))
    # 같은 자리 중복 줄이기(같은 a·b 짝은 하나)
    uniq = {}
    for f in found: uniq.setdefault((f["a"], f["b"]), f)
    found = list(uniq.values())
    from collections import Counter
    return dict(count=len(found), by=dict(Counter(f["what"] for f in found)), list=found[:max_list])


if __name__ == "__main__":
    src = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "../../docs/design/v10/world_v10.json"
    R = check(json.load(open(src)))
    print("CLASH", R["count"], R["by"])
    if "--json" in sys.argv: json.dump(R, open(sys.argv[sys.argv.index("--json") + 1], "w"), ensure_ascii=False, indent=1)
