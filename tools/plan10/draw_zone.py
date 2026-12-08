"""world_v10.json(블록아웃 데이터) 그대로 그리는 평면도 + 스팟 확대 시트. 그림과 데이터가 어긋나지 않게 JSON 만 읽음.
    python3 draw_zone.py <world.json> <plan.png> <spots.png>
"""
import sys, json, math
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle, Circle
from matplotlib.lines import Line2D

plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']
WJ, OUT, OUT2 = sys.argv[1], sys.argv[2], sys.argv[3]
D = json.load(open(WJ))
PATH = {p["id"]: p for p in D["paths"]}
FILL_C = {"yard": "#f6e7b0", "terrace": "#d8e5c0", "sando_green": "#9cc79a", "riverbank": "#cfe0ea", "rail_slope": "#e3ddd2"}
KIND = {  # 색, 굵기 배율, 선 모양
    "lane": ("#f0a020", 1.0, "-"), "plaza": ("#f5cf70", 1.0, "-"), "shop": ("#c070e0", 1.0, "-"), "road": ("#999", 1.0, "-"),
    "stair": ("#1b9a4a", 1.0, "-"), "sando": ("#c03030", 1.0, "-"), "sando_ruin": ("#c9a0a0", 1.0, (0, (2, 2))), "bridge": ("#1a6fc0", 1.0, "-"), "station": ("#008080", 1.0, "-"),
    "tunnel": ("#6a3ab0", 1.0, (0, (3, 1.5))), "ustair": ("#6a3ab0", 1.0, (0, (1, 1))), "indoor": ("#e0306a", 1.0, "-"),
    "through": ("#e0306a", 1.0, "-"), "shortcut": ("#ff6a00", 1.0, (0, (1, 1.2))), "roof": ("#ff6a00", 1.0, (0, (1, 1.2))),
    "informal": ("#5d2f0e", 1.0, (0, (2, 1.4)))}

def draw(ax, xl, yl, zoom=False):
    ax.add_patch(Polygon(D["boundary"], closed=True, fc="#fffaf0", ec="#d33", lw=2.2, zorder=0))
    for f in D["fills"]:
        x0, y0, x1, y1 = f["rect"]
        ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc=FILL_C[f["kind"]], ec="none", zorder=0.5))
    for w in D["walls"]:
        ax.plot([p[0] for p in w["pts"]], [p[1] for p in w["pts"]], color="#7a5a3a" if w["kind"] == "ishigaki" else "#b09070",
                lw=1.6 if w["kind"] == "ishigaki" else 0.8, zorder=1)
    for b in D["buildings"]:
        if b["src"] == "BLD": fc = "#e8875a"
        elif not b["play"]: fc = "#e2e4e8"
        elif b["role"] == "pocket": fc = "#8fa0b8"
        else: fc = "#a6b0bf"
        ax.add_patch(Polygon(b["poly"], closed=True, fc=fc, ec="#444", lw=0.4, zorder=2))
        if b["src"] == "BLD" and xl[0] < b["poly"][0][0] < xl[1] and yl[0] < b["poly"][0][1] < yl[1]:
            cx = sum(p[0] for p in b["poly"]) / 4; cy = sum(p[1] for p in b["poly"]) / 4
            ax.text(cx, cy, b["id"] + ("\n" + b["name"].split(" (")[0] if zoom else ""), fontsize=7 if zoom else 6, ha="center", va="center", zorder=9, color="#5a1a00", clip_on=True)
    # 메인 동선(굵은 하늘색 띠)
    N = D["nodes"]
    for u, v, e in D["main_route"]["steps"]:
        p = PATH.get(e)
        if p and p["src"] == "LN" and u in N and v in N:
            xa, xb = sorted((N[u][0], N[v][0]))
            pts = [N[u]] + [q for q in p["pts"] if xa < q[0] < xb] + [N[v]]
            if N[u][0] > N[v][0]: pts = [N[u]] + [q for q in p["pts"] if xa < q[0] < xb][::-1] + [N[v]]
        elif p: pts = p["pts"]
        elif u in N and v in N: pts = [N[u], N[v]]
        else: continue
        ax.plot([q[0] for q in pts], [q[1] for q in pts], color="#29b6f6", lw=9 if zoom else 6, alpha=0.45, solid_capstyle="round", zorder=4.6)
    for p in D["paths"]:
        if p["src"] == "SCH" and p["kind"] != "bridge": continue
        c, m, ls = KIND.get(p["kind"], ("#888", 1, "-"))
        if p["src"] == "INF":
            hid = p.get("purpose") == "hideout"
            ax.plot([q[0] for q in p["pts"]], [q[1] for q in p["pts"]], color="#8e24aa" if hid else "#5d2f0e", lw=1.8 if zoom else 1.3, ls=(0, (2, 1.4)), zorder=4.2)
            e = p["pts"][-1]
            if hid: ax.plot(e[0], e[1], "*", color="#8e24aa", ms=13 if zoom else 9, zorder=9)
            elif p.get("oneway"): ax.annotate("", xy=e[:2], xytext=p["pts"][-2][:2], arrowprops=dict(arrowstyle="-|>", color="#5d2f0e", lw=1.2), zorder=9)
            q = p["pts"][len(p["pts"]) // 2]
            if xl[0] < q[0] < xl[1] and yl[0] < q[1] < yl[1]:
                ax.text(q[0] + 0.4, q[1] - 1.2, p["id"] + (" " + p["how"] if zoom else ""), fontsize=6.5 if zoom else 5.5, color="#8e24aa" if hid else "#5d2f0e", zorder=10, clip_on=True)
            continue
        lw = max(1.2, p["w"] * (2.4 if zoom else 1.4)) if p["kind"] in ("lane", "plaza", "shop", "road", "sando", "sando_ruin") else (2.6 if zoom else 1.8)
        ax.plot([q[0] for q in p["pts"]], [q[1] for q in p["pts"]], color=c, lw=lw, ls=ls, solid_capstyle="round", zorder=4 if p["src"] != "LN" else 3.5)
        if p["src"] in ("CN", "XP"):
            q = p["pts"][len(p["pts"]) // 2]
            if xl[0] < q[0] < xl[1] and yl[0] < q[1] < yl[1] and (zoom or p["kind"] not in ("lane",)):
                ax.text(q[0] + 0.5, q[1] + 0.5, p["id"], fontsize=7.5 if zoom else 6.5, color=c, weight="bold", zorder=10,
                        bbox=dict(fc="white", ec="none", alpha=0.75, pad=0.4))
            if zoom:
                for q in p["pts"]:
                    if xl[0] < q[0] < xl[1] and yl[0] < q[1] < yl[1]:
                        ax.text(q[0], q[1] - 1.0, f"{q[2]:+.1f}", fontsize=6, color="#222", ha="center", zorder=11)
        elif p["src"] == "LN" and not zoom:
            q = p["pts"][len(p["pts"]) // 2]; ax.text(q[0], q[1] + 1.4, p["id"], fontsize=8, color="#7a4a00", weight="bold", zorder=10)
        elif p["src"] == "LN" and zoom:
            for q in p["pts"][::3]:
                if xl[0] < q[0] < xl[1] and yl[0] < q[1] < yl[1]:
                    ax.text(q[0], q[1] + 1.2, f"{p['id']} {q[2]:+.0f}", fontsize=6, color="#7a4a00", ha="center", zorder=10)
    for sid, s in D["spots"].items():
        col = "#0277bd" if s["main"] else "#6a1b9a"
        ax.add_patch(Circle(s["c"], s["r"], fill=False, ec=col, lw=1.6, ls="--", zorder=6))
        if not zoom:
            ax.text(s["c"][0], s["c"][1] + s["r"] + 1.5, f'{sid} {s["name"].split(" (")[0]}', fontsize=9, color=col, weight="bold", ha="center", zorder=12,
                    bbox=dict(fc="white", ec=col, lw=0.8, alpha=0.9, pad=1.2))
    for k, v in D["ends"].items():
        pass
    sl = D["meta"]["sightline"]
    ax.plot([sl["eye"][0], sl["target"][0]], [sl["eye"][1], sl["target"][1]], color="#d81b60", lw=0.9, ls=(0, (6, 3)), alpha=0.7, zorder=4.4)
    for bl in D["blocks"]:
        ax.plot(*bl["at"], "X", color="#d33", ms=9, zorder=9)
    ax.set_xlim(*xl); ax.set_ylim(*yl); ax.set_aspect("equal"); ax.grid(alpha=0.12)

c = D["checks"]
fig, ax = plt.subplots(figsize=(20, 16), dpi=110)
draw(ax, (68, 304), (8, 238))
ax.set_title(f"v10 플레이 구역 — 중첩 스팟 6 (메인 3 · 옆길 3) · 메인 동선 {D['main_route']['length_m']} m · 고리 {c['loops']} · 범위 안 집 {c['houses_play']} · "
             f"비공식 {c['informal']['kept']}+공터 {c['informal']['hideouts']} · 3D 검사: 겹침 {len(c['cross_conflicts'])} · 건물 뚫림 {len(c['building_conflicts'])} · 경사 {len(c['slope_flags'])}", fontsize=13)
H_ = [Line2D([], [], color=v[0], lw=3, ls=v[2], label=k) for k, v in [
    ("등고선 골목", KIND["lane"]), ("계단", KIND["stair"]), ("굴", KIND["tunnel"]), ("지하 계단", KIND["ustair"]), ("건물 안(관통)", KIND["indoor"]),
    ("손으로 둔 지름길(스팟)", KIND["shortcut"]), ("비공식 길(틈·마당·석축·뛰어내림 →)", KIND["informal"]), ("다리·구름다리", KIND["bridge"]), ("참배 돌계단(직선)", KIND["sando"])]]
H_ += [Line2D([], [], marker="*", ls=(0, (2, 1.4)), color="#8e24aa", ms=10, label="숨은 공터(비공식 막다른 길)"),
       Line2D([], [], color="#d81b60", lw=1, ls=(0, (6, 3)), label="옥상 → 도리이 시선"),
       Line2D([], [], color="#29b6f6", lw=8, alpha=0.4, label="메인 동선"), Line2D([], [], color="#7a5a3a", lw=2, label="석축"),
       Line2D([], [], marker="s", ls="", color=FILL_C["yard"], ms=10, label="마당"), Line2D([], [], marker="s", ls="", color=FILL_C["terrace"], ms=10, label="석축 단·텃밭"),
       Line2D([], [], marker="s", ls="", color=FILL_C["sando_green"], ms=10, label="참도 숲"), Line2D([], [], marker="s", ls="", color="#8fa0b8", ms=10, label="틈새 집(추가)")]
ax.legend(handles=H_, loc="lower left", fontsize=9, ncol=2)
fig.tight_layout(); fig.savefig(OUT); print("wrote", OUT)

fig, axs = plt.subplots(2, 3, figsize=(24, 16), dpi=100)
for ax, (sid, s) in zip(axs.ravel(), D["spots"].items()):
    r = s["r"] + 3; draw(ax, (s["c"][0] - r, s["c"][0] + r), (s["c"][1] - r, s["c"][1] + r), zoom=True)
    ax.set_title(f'{sid} {"메인" if s["main"] else "옆길"} — {s["name"]}\n갖춤: {"·".join(s["cats"])}   메인이 쓰는 것: {", ".join(s["main_uses"]) or "없음"}', fontsize=11)
fig.tight_layout(); fig.savefig(OUT2); print("wrote", OUT2)
