"""world_v10.json 의 finish(마감·난간) + 路地 숨은 산길 그림.
    python3 draw_finish.py <world.json> <finish.png> <roji.png>
"""
import sys, json, math
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon
from matplotlib.lines import Line2D

plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']
WJ, OUT, OUT2 = sys.argv[1:4]
D = json.load(open(WJ)); F = D["finish"]
MC = {"asphalt": "#4a4a4a", "asphalt_patch": "#6e6e6e", "asphalt_old": "#8c8577", "color_asphalt": "#b5523b", "conc_ring": "#b9b4a6",
      "conc_plain": "#cfcac0", "conc_stair": "#9fb6c9", "conc_wet": "#5d7b74", "conc_stair_wet": "#5d7b74", "ishidan": "#e0b84f",
      "ishidan_moss": "#7fa05a", "ishidatami": "#d9a441", "interlocking": "#c98d5a", "station_tile": "#2a9d8f", "steel_deck": "#2f6fb0",
      "steel_ladder": "#1d3f6e", "roof_sheet": "#c0392b", "indoor": "#e0306a", "dirt_trail": "#8d5a2b", "dirt_steps": "#5d3a1a"}
RC = {"guardrail": "#ffffff", "bridge_rail": "#1f5fbf", "tamagaki": "#b08d57", "fall_fence": "#d81b60", "handrail": "#ff7043", "wall_handrail": "#ffab91",
      "kawa_rail": "#2e7d32", "rail_fence": "#000000", "culvert_rail": "#6a1b9a", "pipe_rail": "#ef6c00", "mesh_fence": "#5c6bc0"}
EC = {"house": "#9aa3ad", "retain": "#7a5a3a", "curb": "#d0c8b8", "mouth": None, "informal_mouth": "#e53935", "block": "#9ccc65"}
GC = {"roji": "#8e24aa", "informal": "#e53935", "nook": "#43a047", "gate": "#212121"}

def base(ax, xl, yl, zoom=False):
    ax.add_patch(Polygon(D["boundary"], closed=True, fc="#fbf8f0", ec="#d33", lw=1.6, zorder=0))
    for b in D["buildings"]:
        if not b["play"] and not zoom: fc = "#ececec"
        else: fc = "#cfd5dd" if b["src"] == "LOT" else "#f0c2a6"
        if "roji_screen" in (b["role"] or ""): fc = "#b39ddb"
        ax.add_patch(Polygon(b["poly"], closed=True, fc=fc, ec="#666", lw=0.3, zorder=1))
    for w in D["walls"]:
        if w["kind"] in ("itabei", "block_wall"):
            ax.plot([p[0] for p in w["pts"]], [p[1] for p in w["pts"]], color="#4e342e", lw=3.2 if zoom else 2, zorder=7, solid_capstyle="butt")
    for s in F["surfaces"]:
        p = s["pts"]
        ax.plot([q[0] for q in p], [q[1] for q in p], color=MC[s["mat"]], lw=(7 if zoom else 3.2), solid_capstyle="butt", zorder=3, alpha=0.95)
    for e in F["edges"]:
        p = e["pts"]
        if e["cls"] == "rail": c, lw, ls = RC[e["type"]], (2.4 if zoom else 1.3), "-"
        elif e["cls"] in EC and EC[e["cls"]]: c, lw, ls = EC[e["cls"]], (1.4 if zoom else 0.6), ("-" if e["cls"] != "informal_mouth" else (0, (1, 1)))
        else: continue
        if e["cls"] == "rail" and e["type"] == "guardrail":
            ax.plot([q[0] for q in p], [q[1] for q in p], color="#333", lw=lw + 1.2, zorder=4.9)
        ax.plot([q[0] for q in p], [q[1] for q in p], color=c, lw=lw, ls=ls, zorder=5 if e["cls"] == "rail" else 4.5)
    for P in D["paths"]:
        if P["src"] == "INF":
            col = "#8e24aa" if P.get("purpose") == "roji" else "#5d2f0e"
            ax.plot([q[0] for q in P["pts"]], [q[1] for q in P["pts"]], color=col, lw=2.6 if (zoom and P.get("purpose") == "roji") else 1.0, ls=(0, (2, 1.2)), zorder=6)
            if zoom and P.get("purpose") == "roji":
                for q in P["pts"]:
                    if xl[0] < q[0] < xl[1] and yl[0] < q[1] < yl[1]: ax.text(q[0] + 0.3, q[1] + 0.3, f"+{q[2]:.1f}", fontsize=7, color="#4a148c", zorder=12)
    for g in F["gaps"]:
        ax.plot(*g["at"], "o", ms=6 if zoom else 3.5, mfc=GC[g["status"]], mec="w", mew=0.6, zorder=9)
    for k, lst in F["conflicts"].items():
        for c in lst:
            at = c.get("at")
            if at: ax.plot(at[0], at[1], "X", color="#ff1744", ms=10 if zoom else 7, mec="k", mew=0.5, zorder=11)
    ax.set_xlim(*xl); ax.set_ylim(*yl); ax.set_aspect("equal"); ax.grid(alpha=0.1)

fig, ax = plt.subplots(figsize=(21, 17), dpi=105)
base(ax, (68, 304), (8, 238))
st = F["stats"]
ax.set_title(f"길 마감 · 난간 · 집 사이 틈 계획 — 난간 맞닿음(끝 처리) {st['conflicts']['rail_clash']} · 난간이 길 막음 {st['conflicts']['rail_blocks_path']} · "
             f"길끼리 붙음 {st['conflicts']['corridor_overlap']} · 토막 난간 정리 {st['stub_resolved']} · 틈 {sum(st['gaps'].values())}", fontsize=13)
used = sorted({s["mat"] for s in F["surfaces"]}, key=lambda m: list(MC).index(m))
H1 = [Line2D([], [], color=MC[m], lw=5, label=f'{F["materials"][m]["name"]}') for m in used]
H2 = [Line2D([], [], color=RC[t], lw=2.5, label=f'{F["rail_types"][t]["name"]} {F["rail_types"][t]["h"]} m') for t in RC if st["rail_len"].get(t)]
H2 += [Line2D([], [], color=EC["house"], lw=2, label="집 벽"), Line2D([], [], color=EC["retain"], lw=2, label="석축·옹벽(오르막 쪽)"),
       Line2D([], [], color=EC["block"], lw=2, label="화분·블록 담(토막 난간 대신)"), Line2D([], [], color="#4e342e", lw=3, label="板塀 가림 담(路地 입구 옆)"),
       Line2D([], [], color=EC["informal_mouth"], lw=2, ls=(0, (1, 1)), label="비공식 입구 = 난간 틈")]
H3 = [Line2D([], [], marker="o", ls="", mfc=GC[k], mec="w", ms=8, label={"roji": "틈 → 꺾인 숨은 산길", "informal": "틈 → 비공식 길", "nook": "틈 → 작은 보상(3 m 안)", "gate": "틈 → 입구 쪽문(보이는 막힘)"}[k]) for k in GC]
H3 += [Line2D([], [], marker="X", ls="", color="#ff1744", mec="k", ms=9, label="간섭·끝 처리 필요"), Line2D([], [], color="#8e24aa", lw=2.5, ls=(0, (2, 1.2)), label="路地奥の山道")]
l1 = ax.legend(handles=H1, loc="lower left", fontsize=8.5, title="바닥 마감", ncol=2); ax.add_artist(l1)
l2 = ax.legend(handles=H2, loc="lower center", fontsize=8.5, title="가장자리(난간·담)", ncol=2); ax.add_artist(l2)
ax.legend(handles=H3, loc="upper right", fontsize=8.5, title="집 사이 틈의 운명")
fig.tight_layout(); fig.savefig(OUT); print("wrote", OUT)

roji = [P for P in D["paths"] if P.get("purpose") == "roji"]
clash = F["conflicts"]["rail_clash"]
n = len(roji) + min(2, len(clash))
cols = 4; rows = math.ceil(n / cols)
fig, axs = plt.subplots(rows, cols, figsize=(6 * cols, 6 * rows), dpi=100)
axs = axs.ravel()
for ax, P in zip(axs, roji):
    xs = [q[0] for q in P["pts"]]; ys = [q[1] for q in P["pts"]]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; r = max(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 5
    base(ax, (cx - r, cx + r), (cy - r, cy + r), zoom=True)
    m = P["pts"][0]; e = P["pts"][-1]
    ax.annotate("", xy=(m[0], m[1] + 3), xytext=(m[0], m[1] - 1.4), arrowprops=dict(arrowstyle="->", color="#1a7f37", lw=2), zorder=13)
    ax.text(m[0], m[1] - 2.2, f'입구 {P["on_a"][0]}', ha="center", fontsize=8, color="#1a7f37", zorder=13)
    ax.text(e[0], e[1] + 1.0, f'출구 {P["on_b"][0]}', ha="center", fontsize=8, color="#1a7f37", zorder=13)
    ax.set_title(f'{P["id"]} {P["on_a"][0]}→{P["on_b"][0]} · 꺾임 {P["turn_depth"]} m 안 · 숨김 아래 {int(P["hidden"]*100)}% / 위 {int(P["hidden_from_top"]*100)}%\n'
                 f'체감 {P["cost"]} m vs 공식 {P["offi"]} m', fontsize=10)
for ax, c in zip(axs[len(roji):], clash[:2]):
    at = c["at"]; base(ax, (at[0] - 9, at[0] + 9), (at[1] - 9, at[1] + 9), zoom=True)
    ax.set_title(f'난간 맞닿음 {c["a"]} × {c["b"]}\n{" / ".join(c["types"])} → {c["fix"]}', fontsize=9.5)
for ax in axs[n:]: ax.axis("off")
fig.suptitle("路地奥の山道 — 집 사이 틈으로 곧게 5 m → 가림 집·板塀 뒤에서 꺾임 → 흙 계단으로 윗골목 엇갈린 틈", fontsize=14)
fig.tight_layout(rect=(0, 0, 1, 0.97)); fig.savefig(OUT2); print("wrote", OUT2)
