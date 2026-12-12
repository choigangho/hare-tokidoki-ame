"""동선 선 보기: 걷는 길 가운데선을 색 띠로 길 위에 띄운 SM_Routes.glb(확인용, 게임엔 안 씀).
python3 routes_view.py [data] OUT폴더
 노랑 = 골목(lane_net 비탈·평지), 주황 = 골목 계단·段々坂, 흰 = 찻길, 하늘 = 사잇길, 자홍 = 문 가는 길(문 계단·다리·흙길), 초록 = 이야기 건물 바깥 계단.
 띠는 면 + 0.2 m(계단은 + 0.3 m), 폭 0.5 m(문 0.35 m). 이어짐 확인: 선 끝이 다른 선에 닿지 않으면 끊긴 동선.
"""
import sys, os, json
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, "..", "ue"))
from glb import Mesh, write_glb, hexc  # noqa: E402
from dem import Ground  # noqa: E402
import story_bld  # noqa: E402

COL = {"RT_lane": "#f2c400", "RT_stair": "#ff7a00", "RT_road": "#ffffff", "RT_side": "#00c8ff", "RT_door": "#ff1fb4", "RT_story": "#22d34a", "RT_end": "#e01010"}


LINES = []                                                            # (종류, 점들) — 끝 검사용


def ribbon(M, mat, P, w, lift):
    P = np.asarray(P, float)
    if len(P) >= 2: LINES.append((mat, P))
    if len(P) < 2: return
    for a, b in zip(P[:-1], P[1:]):
        v = b[:2] - a[:2]; L = np.linalg.norm(v)
        if L < 1e-6: continue
        n = np.array([-v[1], v[0]]) / L * w / 2
        A0, A1 = (a[0] - n[0], a[1] - n[1], a[2] + lift), (a[0] + n[0], a[1] + n[1], a[2] + lift)
        B0, B1 = (b[0] - n[0], b[1] - n[1], b[2] + lift), (b[0] + n[0], b[1] + n[1], b[2] + lift)
        M.quad(mat, A0, B0, B1, A1); M.quad(mat, A1, B1, B0, A0)


def main():
    D = sys.argv[1] if len(sys.argv) > 2 else os.path.join(HERE, "data"); OUT = sys.argv[-1]; os.makedirs(OUT, exist_ok=True)
    rd = lambda f: json.load(open(os.path.join(D, f)))
    LN = rd("lane_net.json"); LJ = rd("lanes_l2.json"); R = rd("pads.json"); GR = Ground(os.path.join(D, "base.json"))
    gz = lambda x, y: float(np.ravel(GR.z(x, y))[0])
    M = Mesh(); n = {k: 0 for k in COL}
    for e in LN["edges"]:
        A = np.asarray(e["pts"], float); s = np.r_[0, np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]
        for sg in e["segs"]:
            m = (s >= sg["t"][0] - 0.3) & (s <= sg["t"][1] + 0.3)
            mat = "RT_lane" if sg["kind"] == "비탈" else "RT_stair"
            ribbon(M, mat, A[m], 0.5, 0.2 if mat == "RT_lane" else 0.3); n[mat] += 1
    for c in LJ["road_cl"]: ribbon(M, "RT_road", c["pts"], 0.6, 0.2); n["RT_road"] += 1
    for sp in LJ.get("side_paths", []):
        P = np.asarray(sp["pts"], float); ts = np.linspace(0, 1, max(2, int(sp.get("len", 2) / 0.5) + 1))
        Q = [(*(P[0] + (P[-1] - P[0]) * t), 0.0) for t in ts] if len(P) == 2 else [(p[0], p[1], 0.0) for p in P]
        Q = [(x, y, gz(x, y)) for x, y, _ in Q]; ribbon(M, "RT_side", Q, 0.45, 0.2); n["RT_side"] += 1
    for h in R["houses"]:
        d = h["door"]
        if not d: continue
        at, la = np.asarray(d["at"]), np.asarray(d["lane_at"])
        if d.get("stair"):
            st = d["stair"]; s0 = np.asarray(st["s0"]); up = np.asarray(st["up"]); top = s0 + up * st["nst"] * st["tread"]
            P = [(*la, d["lane_z"]), (*s0, st["z0"]), (*top, st["z1"]), (*at, d["z"])]
        elif d.get("bridge"): P = [(*la, d["lane_z"]), (*at, d["z"])]
        else:
            ts = np.linspace(0, 1, 6); P = [(*(at + (la - at) * t), 0.0) for t in ts]
            P = [(x, y, max(gz(x, y), d["z"] + (d["lane_z"] - d["z"]) * t)) for (x, y, _), t in zip(P, ts)]
        ribbon(M, "RT_door", P, 0.35, 0.25); n["RT_door"] += 1
    for s in story_bld.SITES:
        for e in s.get("extra", []):
            if e["kind"] != "stair": continue
            P = np.asarray(e["pts"], float); z0, z1 = e["z"]; z = np.linspace(z0, z1, len(P))
            ribbon(M, "RT_story", np.c_[P, z], 0.5, 0.3); n["RT_story"] += 1
    # 막다른 끝: 선 끝점이 다른 선(자기 말고)에서 0.8 m 넘게 떨어지고 범위 상자 가장자리도 아니면 빨간 기둥
    from shapely.geometry import LineString, Point
    from shapely.strtree import STRtree
    G = [LineString(P[:, :2]) for _, P in LINES]; T = STRtree(G); ends = []
    for i, (mat, P) in enumerate(LINES):
        if mat == "RT_door": continue                                    # 문 선 한쪽 끝은 문(막다름이 맞음)
        for e in (P[0], P[-1]):
            q = Point(e[:2])
            if not (-35 < e[0] < 375 and -35 < e[1] < 335): continue
            if any(int(j) != i and G[int(j)].distance(q) < 0.8 for j in T.query(q.buffer(0.8))): continue
            ends.append((mat, [round(float(e[0]), 1), round(float(e[1]), 1), round(float(e[2]), 1)]))
            x, y, z = e; r = 0.35
            for a, b in (((x - r, y - r), (x + r, y - r)), ((x + r, y - r), (x + r, y + r)), ((x + r, y + r), (x - r, y + r)), ((x - r, y + r), (x - r, y - r))):
                M.quad("RT_end", (a[0], a[1], z), (b[0], b[1], z), (b[0], b[1], z + 3), (a[0], a[1], z + 3)); M.quad("RT_end", (b[0], b[1], z), (a[0], a[1], z), (a[0], a[1], z + 3), (b[0], b[1], z + 3))
            M.quad("RT_end", (x - r, y - r, z + 3), (x + r, y - r, z + 3), (x + r, y + r, z + 3), (x - r, y + r, z + 3))
    from collections import Counter
    json.dump(ends, open(os.path.join(OUT, "route_ends.json"), "w"), ensure_ascii=False)
    json.dump([dict(kind=m, pts=np.round(P, 3).tolist()) for m, P in LINES], open(os.path.join(OUT, "route_lines.json"), "w"))
    print("[routes] 막다른 끝", len(ends), dict(Counter(m for m, _ in ends)))
    write_glb(os.path.join(OUT, "SM_Routes.glb"), M, {k: hexc(v) for k, v in COL.items() if k in M.parts})
    print("[routes]", n)


if __name__ == "__main__": main()
