"""대사 없는 시험판 장면표 → game10/trial/trial.json (작아서 커밋함).

    python3 tools/godot10/make_trial.py

설계: 「게임 흐름·놀이·연출 다시 짜기(v11 안)」. 한 장면씩 만들어 보여 줌.
 · t2a  2장 첫 아침(첫 만남) — 옛길(旧街道) 동쪽 끝에서 서쪽으로 걸음. 여우비가 시작되면 마을이 처마로 뛰고,
        길 한가운데서 투명 우산을 펴고 하늘을 보는 아이 하나를 스쳐 지나감. 대사·표시·목표 없음.
좌표는 장면표와 같이 언리얼 cm(X=x·100, Y=-y·100, Z=z·100). 새 단계 종류는 game10/trial/Trial10.gd.
"""
import json, math, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = json.load(open(os.path.join(ROOT, "docs/design/v10/world_v10.json")))
N = D["nodes"]
P = {p["id"]: p for p in D["paths"]}


def ue(p):
    return [round(p[0] * 100, 1), round(-p[1] * 100, 1), round(p[2] * 100, 1)]


def lane(pid, x_from, x_to):
    """길 pid 의 x 가 x_from → x_to 로 가는 부분(설계 m), 1.5 m 간격으로 채움."""
    pts = P[pid]["pts"]
    xs = sorted((x_from, x_to))
    seg = []
    for a, b in zip(pts, pts[1:]):
        lo, hi = min(a[0], b[0]), max(a[0], b[0])
        if hi < xs[0] or lo > xs[1] or hi - lo < 1e-6:
            continue
        for x in (max(lo, xs[0]), min(hi, xs[1])):
            t = (x - a[0]) / (b[0] - a[0])
            q = [x, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
            if not seg or math.dist(seg[-1], q) > 0.05:
                seg.append(q)
    if x_from > x_to:
        seg.reverse()
    out = [seg[0]]
    for p, q in zip(seg, seg[1:]):
        n = max(1, int(math.dist(p, q) / 1.5 + 0.999))
        for k in range(1, n + 1):
            t = k / n
            out.append([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t])
    return out


def shortest(a, b):
    import heapq
    G = {}
    for x, y, pid in D["edges"]:
        w = math.dist(N[x], N[y])
        G.setdefault(x, []).append((y, pid, w)); G.setdefault(y, []).append((x, pid, w))
    dist, prev, q = {a: 0}, {}, [(0, a)]
    while q:
        c, u = heapq.heappop(q)
        if u == b: break
        if c > dist[u]: continue
        for v, pid, w in G.get(u, []):
            if c + w < dist.get(v, 1e18):
                dist[v] = c + w; prev[v] = (u, pid); heapq.heappush(q, (c + w, v))
    legs, v = [], b
    while v != a:
        u, pid = prev[v]; legs.append((u, v, pid)); v = u
    return legs[::-1]


def slice_path(pid, a, b):
    A, B = N[a], N[b]
    pts = P[pid]["pts"]
    def proj(Q):
        best = (1e18, 0.0)
        for k in range(len(pts) - 1):
            p, q = pts[k], pts[k + 1]
            dx, dy = q[0] - p[0], q[1] - p[1]; L2 = dx * dx + dy * dy or 1e-9
            t = max(0.0, min(1.0, ((Q[0] - p[0]) * dx + (Q[1] - p[1]) * dy) / L2))
            d = (p[0] + dx * t - Q[0]) ** 2 + (p[1] + dy * t - Q[1]) ** 2
            if d < best[0]: best = (d, k + t)
        return best[1]
    ua, ub = proj(A), proj(B)
    if ua <= ub: mid = [pts[k] for k in range(len(pts)) if ua < k < ub]
    else: mid = [pts[k] for k in range(len(pts) - 1, -1, -1) if ub < k < ua]
    return [A] + mid + [B]


def route_of(names):
    """노드 이름들을 차례로 잇는 길(설계 m), 1.5 m 간격"""
    pts = []
    for a, b in zip(names, names[1:]):
        for x, y, pid in shortest(a, b):
            seg = slice_path(pid, x, y)
            if pts: seg = seg[1:]
            pts += seg
    out = [pts[0]]
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(math.dist(p, q) / 1.5 + 0.999))
        for k in range(1, n + 1):
            t = k / n
            out.append([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t])
    return out


def at_x(route, x):
    """route(설계 m) 에서 x 에 가장 가까운 점 → UE cm"""
    return ue(min(route, key=lambda p: abs(p[0] - x)))


# ── 장면 t2a ──
R = lane("K", 256, 146)
route = [ue(p) + [0] for p in R]
X_RAIN, X_GIRL, X_PASS, X_END = 236, 196, 172, 148

t2a = {
    "id": "t2a", "title": "2장  첫 아침", "sub": "2026년 6월. 전학 첫날", "era": 2026,
    "sky": "clear", "rain": 0.0, "lock": False,
    "start": {"at": at_x(R, 254), "look": at_x(R, 230)},
    "route": route,
    "steps": [
        {"t": "weather", "rain": 0.0, "sec": 0.2},
        {"t": "hands", "pose": "none", "sec": 0.0},
        # 맑은 아침. 아직 아무 일도 없음 — 동네 소리만 들으며 걷는다
        {"t": "walk", "at": at_x(R, X_RAIN), "r": 450},
        # 여우비가 시작됨: 해는 그대로, 비만 내림. 마을이 처마로 뛴다
        {"t": "weather", "rain": 0.55, "sec": 5.0, "sky": "fox"},
        {"t": "crowd", "behind": 4, "doors": 2, "to_s": [7.0, 17.0]},
        {"t": "girl", "at": at_x(R, X_GIRL), "face_to_player": False, "pass_m": 5.0, "look_up": True, "key": "umbrella_girl"},
        {"t": "weather", "rain": 0.0, "sec": 14.0, "sky": "clear"},
        {"t": "walk", "at": at_x(R, X_END), "r": 450},
        {"t": "fade", "sec": 1.6, "hold": True},
        {"t": "card", "lines": ["(시험판) 2장 첫 아침 — 끝", "", "다음 장면: 맑은 날 미행"], "sec": 5.0},
        {"t": "trial_report"},
        {"t": "end"},
    ],
}

# ── 장면 t2b: 맑은 날 미행 ──
R2 = route_of(["TAKE@149", "K@146", "K@189"])
n2 = len(R2)
mirror = R2[int(n2 * 0.55)]          # 커브미러 자리(길 55% 지점, 길가)
t2b = {
    "id": "t2b", "title": "2장  맑은 날", "sub": "2026년 6월. 맑음. 방과 후", "era": 2026,
    "sky": "clear", "rain": 0.0, "lock": False,
    "start": {"at": ue(R2[0]), "look": ue(R2[6])},
    "route": [ue(p) + [0] for p in R2],
    "steps": [
        {"t": "weather", "rain": 0.0, "sec": 0.2},
        {"t": "hands", "pose": "none", "sec": 0.0},
        # 먼저 걸어가는 부장을 멀리서 따라간다. 너무 붙으면 그녀가 멈칫하지만 끝내 돌아보지 않는다.
        {"t": "tail", "lead_m": 11.0, "speed": 0.8, "goal": ue(R2[-1]), "mirror_at": ue(mirror), "mirror_side": 1.0, "end_wait": 7.0, "key": "tail"},
        {"t": "fade", "sec": 1.6, "hold": True},
        {"t": "card", "lines": ["(시험판) 맑은 날 미행 — 끝", "", "다음 장면: 3장 비 그치기 전에(경주)"], "sec": 5.0},
        {"t": "trial_report"},
        {"t": "end"},
    ],
}

out = {"version": 1, "chapters": [t2a, t2b]}
dst = os.path.join(ROOT, "game10/trial/trial.json")
json.dump(out, open(dst, "w"), ensure_ascii=False, indent=1)
for c in out["chapters"]:
    r = c["route"]
    L = sum(math.dist(a[:3], b[:3]) for a, b in zip(r, r[1:])) / 100
    print("%-4s %-10s 길 %3d점 %4.0f m 단계 %d" % (c["id"], c["title"], len(r), L, len(c["steps"])))
print("→", dst)
