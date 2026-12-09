"""2036 '같은 길'(연출 D1_pace) 목록 → game10/data/story/pace_paths.json

    python3 tools/ue/make_pace.py

2026 에 시오리와 같이 걸은 길: 3장 main_route 를 들른 곳(waypoints)마다 끊은 구간 + X1 육교 + SANDO 돌계단.
6장에서 플레이어가 한 구간에 처음 들어서면 AsaPace 가 4초 동안 그녀 걸음으로 묶었다가 3초에 걸쳐 풂(구간마다 한 번).
좌표는 언리얼 cm(x*100, -y*100, z*100). 결정적(같은 world_v10.json → 같은 출력).
"""
import json, math, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
N = W["nodes"]
P = {p["id"]: p["pts"] for p in W["paths"]}


def ue(p): return [round(p[0] * 100, 1), round(-p[1] * 100, 1), round(p[2] * 100, 1)]


def piece(a, b, pid):
    """a→b 를 길 pid 의 점으로(없으면 직선). 가장 가까운 점 두 개 사이를 자름."""
    A, B = N[a], N[b]
    pts = P.get(pid)
    if not pts: return [A, B]
    ia = min(range(len(pts)), key=lambda i: math.dist(pts[i][:2], A[:2]))
    ib = min(range(len(pts)), key=lambda i: math.dist(pts[i][:2], B[:2]))
    seg = pts[ia:ib + 1] if ia <= ib else pts[ib:ia + 1][::-1]
    return [A] + seg + [B]


mr = W["main_route"]
wps = set(mr["waypoints"])
roads, cur, name0 = [], [], mr["steps"][0][0]
for a, b, pid in mr["steps"]:
    if a in wps and cur:
        roads.append({"id": "main:%d" % len(roads), "name": "%s → %s" % (name0, a), "pts": cur}); cur, name0 = [], a
    pts = [ue(q) for q in piece(a, b, pid)]
    cur += pts if not cur else pts[1:]
if cur: roads.append({"id": "main:%d" % len(roads), "name": "%s → %s" % (name0, mr["steps"][-1][1]), "pts": cur})
for pid in ("X1", "SANDO"):
    roads.append({"id": pid, "name": pid, "pts": [ue(q) for q in P[pid]]})

dst = os.path.join(ROOT, "game10/data/story/pace_paths.json")
os.makedirs(os.path.dirname(dst), exist_ok=True)
json.dump({"version": 1, "src": "world_v10.json main_route + X1 + SANDO", "roads": roads}, open(dst, "w"), ensure_ascii=False, indent=1)
for r in roads:
    L = sum(math.dist(p, q) for p, q in zip(r["pts"], r["pts"][1:])) / 100
    print("%-8s %4d점 %5.0f m  %s" % (r["id"], len(r["pts"]), L, r["name"]))
print("→", dst)
