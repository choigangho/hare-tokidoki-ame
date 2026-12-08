"""한 줄 길(버티컬 슬라이스): 지학실 → 구름다리 → 비탈 → 暗渠 → 霧屋 → ねずみ穴 → 관통 건물 → 防空壕 → 관통 건물 → 도리이."""
import math, json, numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Polygon, Circle
from geo import *
build()
import draw_map as dm
plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']

def on_stairs_at_y(y):
    s = (TORII[1] - y) / -SDIR[1]; return (TORII[0] + SDIR[0] * s, y)
st26 = on_stairs_at_y(171.5)
# (x, y, z, 이 점까지 오는 구간 종류, 이름표 또는 None)
R = [
 (210, 57, 15.8, "in", "① 地学室 (特別教室棟 3F)"),
 (200, 55, 15.8, "in", None), (200, 50, 15.8, "in", None),
 (200, 36, 15.6, "bridge", "② 구름다리: 特別 3F → 本館 2F"),
 (195, 30, 15.6, "in", None), (191, 30, 12.0, "in", "③ 本館 계단 2F→1F"),
 (180, 32, 12.0, "in", None), (172, 42, 12.0, "bridge", "④ 部室棟 渡り (골목 위)"),
 (168, 48, 11.9, "out", None), (160, y_at_s(160, 6), 6.0, "stair", "⑤ 竹林の石段"),
 (150, y_at_s(150, 2.2), 2.2, "stair", None), (194, y_at_s(194, 2), 2.0, "out", "⑥ 旧街道"),
 (196, yc(196) - 1, -0.8, "under", "⑦ 暗渠 (개울 덮개 밑)"), (218, yc(218), -0.8, "under", None),
 (226, yc(226) + 2, -0.8, "under", None), (226, yc(226) + 4, 1.0, "in", "⑧ 霧屋 뒷문 → 반지하 가게"),
 (232, yc(232) + 10, 3.0, "in", None), (236, yc(236) + 9, 3.5, "out", "⑨ 坂のアーケード"),
 (224, y_at(224, 5), 5.0, "out", None), (203, y_at(203, 5), 5.0, "out", None),
 (202, RAIL_Y(202) - 6, 5.5, "out", None), (203, RAIL_Y(203) + 6, 9.5, "under", "⑩ ねずみ穴 (철도 밑 1.5m 굴)"),
 (204, y_at(204, 12), 12.0, "stair", None), (178, y_at(178, 12), 12.0, "out", "⑪ 등고선 골목 +12"),
 (178, y_at(178, 12) + 2, 12.0, "in", None), (178, y_at(178, 17) - 2, 17.0, "in", "⑫ 坂の上アパート 관통 (1F→윗길)"),
 (178, y_at(178, 17), 17.0, "out", None), (140, y_at(140, 17), 17.0, "out", None),
 (141, y_at(141, 19.5), 19.5, "under", "⑬ 防空壕 (비탈 속 굴)"), (146, y_at(146, 22), 22.0, "under", None),
 (156, y_at(156, 22), 22.0, "out", None), (156, y_at(156, 22) + 2, 22.0, "in", None),
 (156, y_at(156, 26) - 2, 26.0, "in", "⑭ 古書と珈琲 二階 관통"),
 (156, y_at(156, 26), 26.0, "out", None), (st26[0], st26[1], 26.0, "out", None),
 (TORII[0], TORII[1], ground(*TORII), "stair", "⑮ 二の鳥居 — 뒤돌면 학교 창"),
 (115, 200, 31.0, "out", "⑯ 경내"),
]
KC = {"in": "#e67e22", "out": "#555555", "stair": "#b0582f", "under": "#6a3fb5", "bridge": "#e74c3c"}
KN = {"in": "건물 안", "out": "바깥 골목", "stair": "계단", "under": "지하·굴", "bridge": "구름다리"}
dist = [0.0]
for a, b in zip(R, R[1:]):
    dh = math.hypot(b[0] - a[0], b[1] - a[1]); dz = b[2] - a[2]
    dist.append(dist[-1] + max(dh, abs(dz) * 1.6))      # 수직 이동은 계단 길이로 환산
total = dist[-1]
share = {}
for i in range(1, len(R)): share[R[i][3]] = share.get(R[i][3], 0) + dist[i] - dist[i - 1]

fig = plt.figure(figsize=(15, 15), dpi=130)
ax = fig.add_axes([0.05, 0.37, 0.9, 0.6]); bx = fig.add_axes([0.06, 0.05, 0.88, 0.26])
dm.base(ax); dm.lanes(ax, .55); dm.blds(ax); dm.through(ax, False); dm.under(ax); dm.overpass(ax, False)
for r in [(178, 50, 62, 13, "特別教室棟"), (180, 22, 44, 14, "本館"), (240, 18, 44, 18, "体育館"), (248, 50, 34, 12, "管理棟"), (160, 36, 16, 10, "部室棟")]:
    ax.add_patch(Rectangle(r[:2], r[2], r[3], fc="#6f8fbf", ec="#223", zorder=6)); ax.text(r[0] + 1, r[1] + 1, r[4], fontsize=8, color="w", zorder=7)
for i in range(1, len(R)):
    a, b = R[i - 1], R[i]
    ax.plot([a[0], b[0]], [a[1], b[1]], color=KC[b[3]], lw=4.2, solid_capstyle="round", zorder=13)
for i, p in enumerate(R):
    if p[4]:
        ax.add_patch(Circle(p[:2], 1.8, fc="w", ec="k", zorder=14))
        ax.text(p[0] + 2.5, p[1] + 1.5, p[4], fontsize=8.2, zorder=15, weight="bold", bbox=dict(fc="w", ec="none", alpha=.75, pad=.3))
ax.annotate("", xy=TORII, xytext=EYE, arrowprops=dict(arrowstyle="<->", color="#1a7f37", lw=1.4, ls="--"), zorder=12)
ax.set_xlim(98, 262); ax.set_ylim(15, 222); ax.set_aspect("equal")
ax.set_title(f"한 줄 길: 지학실 → 도리이  (걷는 거리 약 {total:.0f} m, 보통 걸음 약 {total/1.3/60:.1f}분)", fontsize=13)
# 단면(높이 변화)
for i in range(1, len(R)):
    a, b = R[i - 1], R[i]
    bx.plot([dist[i - 1], dist[i]], [a[2], b[2]], color=KC[b[3]], lw=4, solid_capstyle="round")
for i, p in enumerate(R):
    if p[4]:
        bx.plot(dist[i], p[2], "o", color="k", ms=4)
        bx.text(dist[i], p[2] + 1.3, p[4].split(" ")[0], fontsize=10, ha="center", weight="bold")
bx.axhline(0, color="#3d7cc9", lw=1, ls=":"); bx.text(2, 0.4, "개울 수면", color="#3d7cc9", fontsize=8)
bx.set_xlim(-5, total + 5); bx.set_ylim(-3, 34); bx.set_xlabel("걸은 거리 (m)"); bx.set_ylabel("높이 (m)"); bx.grid(alpha=.2)
bx.set_title("오르내림: 내려갔다(학교→개울 밑) 다시 올라감(철도 밑→관통 건물→굴→관통 건물→신사)", fontsize=11)
import matplotlib.lines as ml
bx.legend(handles=[ml.Line2D([], [], color=KC[k], lw=4, label=f"{KN[k]} {share.get(k,0)/total*100:.0f}%") for k in KC], loc="upper left", fontsize=9, ncol=5)
fig.savefig("../../docs/design/v10/route_v10.png")
json.dump(dict(total=total, nodes=[dict(x=p[0], y=p[1], z=p[2], kind=p[3], label=p[4]) for p in R]), open("../../docs/design/v10/route_v10.json", "w"), ensure_ascii=False, indent=0)
print(round(total), {k: round(v) for k, v in share.items()})
