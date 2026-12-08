import sys, math, numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle, Circle
from geo import *
build()
plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']
OUT = "../../docs/design/v10/"

def base(ax, light=False):
    xs = np.linspace(0, W, 321); ys = np.linspace(0, H, 241)
    Z = np.array([[ground(x, y) for x in xs] for y in ys])
    ax.contourf(xs, ys, Z, levels=[-1, 2, 5, 8, 12, 17, 22, 26, 31, 40, 80],
                colors=["#efe9da", "#ece4cf", "#e6ddc3", "#e0d6b8", "#d8ceac", "#cfd7b0", "#c3d1a4", "#b5c897", "#a6bd89", "#93ad78"], alpha=.9)
    cs = ax.contour(xs, ys, Z, levels=[2, 5, 8, 12, 17, 22, 26, 31], colors="#8a7f63", linewidths=.4, alpha=.6)
    ax.clabel(cs, fmt="+%dm", fontsize=6)
    # 개울
    cx = np.array([p[0] for p in CREEK]); cy = np.array([p[1] for p in CREEK])
    m = (cx > CULVERT[0]) & (cx < CULVERT[1])
    ax.plot(np.where(m, np.nan, cx), cy, color="#3d7cc9", lw=4.5, alpha=.85, zorder=3)
    ax.plot(np.where(m, cx, np.nan), cy, color="#3d7cc9", lw=4.5, alpha=.35, ls=(0, (2, 1)), zorder=3)
    # 철도
    rx = [p[0] for p in RAIL]; ry = [p[1] for p in RAIL]
    ax.plot(rx, ry, color="#333", lw=3.4, zorder=4); ax.plot(rx, ry, color="w", lw=1, ls=(0, (4, 4)), zorder=4)
    ax.add_patch(Rectangle((TUNNEL[0], TUNNEL[1] - 7), 16, 14, fc="#444", zorder=4))
    ax.text(TUNNEL[0] + 8, TUNNEL[1] + 9, "철도 터널", ha="center", fontsize=8, clip_on=True)
    ax.add_patch(Polygon(STATION, fc="#d6c8ee", ec="#333", zorder=4, alpha=.9))

KC = {"road": "#7b6f5a", "lane": "#9c8f76", "stair": "#b0582f", "stairs": "#a03030", "arcade": "#c8952e"}
def lanes(ax, a=1):
    for l in LANES:
        p = np.array(l["pts"]); lw = max(1.2, l["w"] * 1.05)
        ls = (0, (1, .6)) if l["kind"] == "stair" else "-"
        ax.plot(p[:, 0], p[:, 1], color=KC[l["kind"]], lw=lw, ls=ls, solid_capstyle="round", zorder=5, alpha=a)

def blds(ax):
    for b in BLD:
        c = {1: "#b9ad99", 2: "#9f927d", 3: "#857862", 4: "#6c604c"}[min(4, b["floors"])]
        ax.add_patch(Polygon(b["poly"], fc=c, ec="#4d443a", lw=.4, zorder=6))

def overpass(ax, labels=True):
    for x, n in OVERPASS:
        y = RAIL_Y(x)
        ax.plot([x, x], [y - 7, y + 7], color="#16a085", lw=3.2, zorder=9, solid_capstyle="butt")
        if labels: ax.text(x + 2, y - 10, n, fontsize=7, color="#0e6655", zorder=12, weight="bold", bbox=dict(fc="w", ec="none", alpha=.6, pad=.3))

def under(ax):
    for n, p, t in UNDER:
        p = np.array(p); ax.plot(p[:, 0], p[:, 1], color="#6a3fb5", lw=2.6, ls=(0, (2, 1.2)), zorder=9)
        ax.add_patch(Circle(p[0], 1.6, fc="#6a3fb5", zorder=9)); ax.add_patch(Circle(p[-1], 1.6, fc="#6a3fb5", zorder=9))

def through(ax, labels=True):
    for i, (n, z0, z1, x) in enumerate(THROUGH):
        y0, y1 = y_at(x, z0), y_at(x, z1)
        ax.add_patch(Polygon([(x - 4.5, y0 + 1.5), (x + 4.5, y0 + 1.5), (x + 4.5, y1 - 1.5), (x - 4.5, y1 - 1.5)], fc="#e67e22", ec="#7a3d08", lw=1.2, zorder=8))
        ax.annotate("", xy=(x, y1 - 1), xytext=(x, y0 + 1), arrowprops=dict(arrowstyle="->", color="w", lw=1.6), zorder=9)
        if labels: ax.text(x + 5.5, (y0 + y1) / 2, f"T{i+1} {n}\n(+{z0:g}m 1F → +{z1:g}m 윗길)", fontsize=6.8, color="#7a3d08", zorder=10, va="center",
                           bbox=dict(fc="w", ec="none", alpha=.7, pad=.5))

if __name__ == "__main__":
    fig, ax = plt.subplots(figsize=(15, 11.5), dpi=140)
    base(ax); lanes(ax); blds(ax); through(ax); under(ax); overpass(ax)
    # 학교·신사 덩어리(자세한 건 school 그림)
    for r in [(178, 50, 62, 13, "特別教室棟 3F (+9)"), (180, 22, 44, 14, "本館 4F (+12)"), (240, 18, 44, 18, "体育館"), (248, 50, 34, 12, "管理棟"), (160, 36, 16, 10, "部室棟")]:
        ax.add_patch(Rectangle(r[:2], r[2], r[3], fc="#6f8fbf", ec="#223", zorder=6)); ax.text(r[0] + 1.5, r[1] + r[3] / 2, r[4], fontsize=7, color="w", va="center", zorder=7)
    ax.plot([200, 200], [35.5, 50], color="#e74c3c", lw=4, zorder=8); ax.text(201.5, 41, "구름다리 2단", fontsize=7.5, color="#c0392b", zorder=9, weight="bold")
    ax.add_patch(Polygon(SHRINE_BOX, fc="#e8b4a8", ec="#733", alpha=.85, zorder=6)); ax.text(113, 212, "朝霧神社 +31m\n경내 44×26m (축제 노점)", ha="center", fontsize=9, weight="bold", zorder=7)
    ax.add_patch(Circle((104, 218), 3, fc="#2e6b2e", zorder=8)); ax.text(96, 222, "御神木", fontsize=7, zorder=8)
    ax.add_patch(Circle(TORII, 2.4, fc="#c0392b", zorder=9)); ax.text(TORII[0] + 3, TORII[1] + 2, "二の鳥居", color="#c0392b", fontsize=8, zorder=9)
    ax.annotate("", xy=TORII, xytext=EYE, arrowprops=dict(arrowstyle="->", color="#1a7f37", lw=1.6, ls="--", alpha=.8), zorder=11)
    d = math.dist(EYE, TORII); ax.text(178, 122, f"지학실 창 → 도리이 {d:.0f}m\n(참배 돌계단 = 시선 통로)", color="#1a7f37", fontsize=8.5, zorder=11, weight="bold")
    # 이름
    for t, x, y in [("旧街道", 40, y_at_s(40, 2) - 6), ("商店街 坂のアーケード", 236, yc(236) + 13), ("朝霧駅", 255, RAIL_Y(255) - 3),
                    ("学校坂", 216, 76), ("竹林の石段", 150, 58), ("暗渠 위 광장", 214, yc(214) - 7), ("南斜面", 40, 58), ("駅前通り(유일한 차길)", 280, RAIL_Y(300) - 19)]:
        ax.text(x, y, t, fontsize=8, zorder=12, weight="bold", bbox=dict(fc="w", ec="none", alpha=.6, pad=.4))
    for n, p, t in UNDER:
        q = p[len(p) // 2]; ax.text(q[0] + 2, q[1] - 4, n.split("(")[0], fontsize=7, color="#4b2a87", zorder=12, weight="bold")
    # 범례
    import matplotlib.lines as ml
    hs = [ml.Line2D([], [], color=KC["road"], lw=4, label="길(가도·학교坂)"), ml.Line2D([], [], color=KC["lane"], lw=2, label="등고선 골목"),
          ml.Line2D([], [], color=KC["stair"], lw=1.5, ls=(0, (1, .6)), label="계단 골목"), ml.Line2D([], [], color=KC["arcade"], lw=5, label="아케이드"),
          ml.Line2D([], [], color=KC["stairs"], lw=3.5, label="참배 돌계단"), ml.Line2D([], [], color="#6a3fb5", lw=2.5, ls=(0, (2, 1.2)), label="지하·굴(U)"),
          Rectangle((0, 0), 1, 1, fc="#e67e22", label="관통 건물(T)"), ml.Line2D([], [], color="#16a085", lw=3, label="철도 건너기(육교·건널목)"), Rectangle((0, 0), 1, 1, fc="#857862", label="집(진할수록 층 많음)")]
    ax.legend(handles=hs, loc="lower left", fontsize=8, framealpha=.85)
    ax.set_xlim(-3, W + 3); ax.set_ylim(-3, H + 3); ax.set_aspect("equal"); ax.grid(alpha=.15)
    ax.set_title(f"v10-2 비탈 미로 마을 (320×240 m · 집 {len(BLD)}채 · 길 {len(LANES)}줄)  —  북: 신사 비탈 / 남: 학교 비탈 / 가운데: 개울", fontsize=12)
    fig.tight_layout(); fig.savefig(OUT + "plan_v10b.png"); print("ok")
