"""학교 구조 개념안 (v9d 지형 위). 실행: python3 tools/plan/school_concept.py docs/design/plan
town_v9.py의 지형 부분만 실행해 실제 단면 위에 안 A/B/C의 덩어리를 그린다."""
import sys, os, numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_v9.py")).read()
exec(src.split("# ---------------------------------------------------------------- 2.")[0])
import matplotlib.pyplot as plt
from matplotlib import font_manager as fm
for f in ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(f)
    except Exception: pass
plt.rcParams["font.family"] = ["Hiragino Sans", "Apple SD Gothic Neo"]
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
FH = 3.6  # 층고
def prof(x): i = int((x - X0) / RES); return ZS, H[:, i]
def bar(ax, z0, z1, base, n, lab, c="#3a3936"):
    ax.add_patch(plt.Rectangle((z0, base), z1 - z0, n * FH, fc=c, ec="white", lw=0.8))
    for k in range(1, n): ax.plot([z0, z1], [base + k * FH] * 2, color="white", lw=0.5)
    ax.text((z0 + z1) / 2, base + n * FH + 0.8, lab, ha="center", fontsize=7)
fig, axs = plt.subplots(3, 1, figsize=(15, 11), dpi=110)
# A: 谷頭를 막아 선 교사 — 1층 = 谷底(정문·昇降口), 3층 = 상단 단구
ax = axs[0]; z, h = prof(62)
ax.fill_between(z, 0, h, color="#d9d6cc"); ax.plot(z, h, color="#555", lw=0.8)
fb = 19.5; bar(ax, 104, 116, fb, 4, "교사(4F) — 1F 昇降口는 谷底, 3F가 운동장 쪽 지면")
ax.add_patch(plt.Rectangle((108, fb), 4, 3 * FH, fc="#b9a57a", ec="none")); ax.text(110, fb + 5.5, "계단홀", ha="center", fontsize=6, color="white")
bar(ax, 140, 152, 27.0, 3, "특별교실동(3F, 地学室)"); bar(ax, 170, 200, 29.5, 1, "그라운드(배경, D6)", "#c9c2ae")
ax.annotate("正門(谷底)", (100, fb), (82, fb + 9), arrowprops=dict(arrowstyle="->"), fontsize=8)
ax.annotate("裏門(상단, 3F 높이)", (118, 27.2), (122, 38), arrowprops=dict(arrowstyle="->"), fontsize=8)
ax.set_title("안 A — 谷頭 교사(谷を塞ぐ校舎): 통학로가 谷을 올라와 건물 1층으로 들어가고, 안의 계단홀로 상단에 오른다. x = 62 남북 단면", fontsize=10, loc="left")
# B: 벼랑 B 사면에 3동 段状 — 각 동 1층이 다른 등고선
ax = axs[1]; z, h = prof(110)
ax.fill_between(z, 0, h, color="#d9d6cc"); ax.plot(z, h, color="#555", lw=0.8)
for (z0, z1, n, lab) in ((78, 88, 3, "1동(보통교실 1학년)"), (94, 104, 3, "2동(2·3학년)"), (110, 122, 3, "3동(관리·특별)")):
    zi = int((z0 - Z0) / RES); bar(ax, z0, z1, float(H[zi, int((110 - X0) / RES)]), n, lab)
for zb in (88, 104):
    j = int((zb - Z0) / RES); ax.plot([zb, zb + 6], [H[j, int((110 - X0) / RES)] + FH * 2] * 2, color="#a0522d", lw=2)
ax.text(96, 36, "渡り廊下(2F↔1F) + 바깥 계단", fontsize=7, color="#a0522d")
ax.annotate("正門(중위 단구, 東の道 쪽)", (74, 13.5), (40, 24), arrowprops=dict(arrowstyle="->"), fontsize=8)
bar(ax, 140, 200, 29.0, 1, "그라운드(배경)", "#c9c2ae")
ax.set_title("안 B — 벼랑 B에 붙은 段状 3동: 동마다 1층 높이가 다르고 渡り廊下로 엇갈려 이어짐. 宿場에서 올려다보이는 '벽'. x = 110 남북 단면", fontsize=10, loc="left")
# C: 현재(평평한 상단 + 긴 교사 1동)
ax = axs[2]; z, h = prof(90)
ax.fill_between(z, 0, h, color="#d9d6cc"); ax.plot(z, h, color="#555", lw=0.8)
bar(ax, 132, 143, 27.0, 4, "교사(4F)"); bar(ax, 168, 180, 27.0, 3, "특별교실동"); bar(ax, 195, 235, 29.5, 1, "그라운드", "#c9c2ae")
ax.set_title("안 C — 지금(v9d): 상단 단구를 평평히 깎고 표준 배치. 학교와 경사가 서로 무관", fontsize=10, loc="left")
for ax in axs:
    ax.set_xlim(40, 235); ax.set_ylim(0, 45); ax.set_aspect("equal"); ax.tick_params(labelsize=7); ax.set_xlabel("z (남 →)", fontsize=7)
fig.tight_layout(); fig.savefig(f"{OUT}/school_concept.png"); print("ok")
