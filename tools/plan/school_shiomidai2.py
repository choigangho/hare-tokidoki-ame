"""학교 v9e-2 — 汐見台小 실제 배치(横浜市 公共事業再評価 R5 자료 p.13~17)를 우리 지형에 맞춤.
汐見台 실제: 1F 기단 위 지붕 = 中庭(2F 레벨, 3층 동이 양옆을 둘러쌈) / 1F 昇降口 + 大階段 → 2F / 2F 昇降口가 따로 / 운동장은 校舎보다 낮은 쪽.
우리 땅: 북(正門, 26.2)이 낮고 남(운동장, 28.5)이 2 m 높음 → 기단 1F = 26.5(원지형 그대로), 中庭 = 기단 지붕 30.3, 남쪽 2F 昇降口에서 雛段으로 1.8 m 내려가 운동장.
실행: python3 tools/plan/school_shiomidai2.py docs/design/plan"""
import sys, os, math, textwrap, numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_v9.py")).read()
exec(src.split("# ---------------------------------------------------------------- 2.")[0])
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon as MP, Rectangle
from matplotlib import font_manager as fm
for f in ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(f)
    except Exception: pass
plt.rcParams["font.family"] = ["Hiragino Sans", "Apple SD Gothic Neo"]
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
FH, L0 = 3.8, 26.5
L1 = L0 + FH            # 中庭 = 기단(1F) 지붕 = 2F
LG = 28.5               # 운동장 = 원지형
AX = 62.0
def R(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
PODIUM = R(52, 98, 146, 184)
B = [  # 이름, poly, 바닥, 층수, 색
 ("北棟 3F\n1F 昇降口·職員室 / 3F 特別·地学", R(40, 110, 134, 146), L0, 3, "#55524c"),
 ("大階段ホール", R(AX - 6, AX + 6, 134, 146), L0, 3, "#8a5a3a"),
 ("西棟 普通教室\n1F 기단 + 2~4F 교실", R(40, 52, 146, 186), L0, 4, "#3a3936"),
 ("東棟 普通教室\n1F 기단 + 2~4F 교실", R(98, 110, 146, 186), L0, 4, "#3a3936"),
 ("2F 昇降口", R(68, 82, 184, 189), L1, 1, "#6d6a63"),
 ("体育館\n(L0·지역 개방)", R(130, 152, 130, 166), L0, 2, "#5f5c56"),
]
SITE = [("前庭", R(36, 160, 125, 134), L0, "#e4dfd2"), ("中庭 = 기단 지붕 (2F)", PODIUM, L1, "#ece6c8"),
        ("雛段(1.8 m, 운동장 관람석 겸)", R(52, 98, 189, 195), None, "#cfc6ad"), ("桜", R(36, 52, 186, 195), LG, "#c9d3b4"), ("桜", R(110, 160, 170, 195), LG, "#c9d3b4"),
        ("グラウンド(배경)", R(40, 158, 195, 235), LG, "#d8d0b8"), ("자전거·東門", R(114, 126, 134, 160), L0, "#e4dfd2")]
DOME = (46, 140)
# 조성량
def zone_dh(poly, lv):
    pp = np.array(poly); m = (GX >= pp[:, 0].min()) & (GX <= pp[:, 0].max()) & (GZ >= pp[:, 1].min()) & (GZ <= pp[:, 1].max())
    d = lv - H_PRE[m]; return d.min(), d.max(), d.sum() * RES * RES
cf = [("L0(前庭·기단·体育館) 26.5", zone_dh(R(36, 160, 125, 189), L0)), ("운동장 28.5", zone_dh(R(36, 160, 195, 235), LG))]
for n, (a, b, v) in cf: print(f"{n}: {a:+.1f}~{b:+.1f} m, 순 {v:+.0f} m³")
# 일조: 동지 남중 30.9° — 中庭 남쪽은 2F 昇降口(1층)뿐
alt = math.radians(90 - 35.7 - 23.4); sh_s = (FH + 0.6) / math.tan(alt)
sh_ew = lambda hh, deg: hh / math.tan(math.radians(deg))
rooms = lambda L: int((L - 5 - 7) // 7)    # 계단 5 m + 화장실 7 m 빼고 7 m 실
nroom = 2 * rooms(186 - 146) * 3
print("winter shadow of 2F 昇降口:", round(sh_s, 1), "classrooms:", nroom)

fig = plt.figure(figsize=(17, 15.5), dpi=110)
ax = fig.add_axes([0.03, 0.37, 0.6, 0.6]); axs = fig.add_axes([0.05, 0.05, 0.9, 0.27]); axt = fig.add_axes([0.65, 0.37, 0.33, 0.6]); axt.axis("off")
gz, gx = np.gradient(H_PRE, RES); shade = np.clip(0.92 - np.clip(np.hypot(gx, gz) - 0.12, 0, 0.6) * 0.5, 0, 1)
ax.imshow(np.dstack([shade] * 3), extent=(X0, X1, Z1, Z0), interpolation="bilinear")
ax.contour(GX[::4, ::4], GZ[::4, ::4], H_PRE[::4, ::4], levels=np.arange(0, 40, 1), colors="#c4c1b9", linewidths=0.35)
cs = ax.contour(GX[::4, ::4], GZ[::4, ::4], H_PRE[::4, ::4], levels=np.arange(0, 40, 5), colors="#86837b", linewidths=0.8); ax.clabel(cs, fontsize=6, fmt="%d m")
VF = np.array([(vcx(VALLEYS["E"], z), z) for z in np.arange(40, 109, 3)])
ax.plot(VF[:, 0], VF[:, 1], color="white", lw=5); ax.plot(VF[:, 0], VF[:, 1], color="#777", lw=0.8, ls="--")
ST = np.array([(vcx(VALLEYS["E"], 108), 108), (AX + 7, 112), (AX - 7, 116.5), (AX, 121)])
ax.plot(ST[:, 0], ST[:, 1], color="#8a5a3a", lw=3.2); ax.text(AX + 9, 113, "学校前の石段\n(つづら折り 2단)", fontsize=7, color="#8a5a3a")
ax.plot([30, 160], [123, 123], color="#999", lw=7, alpha=0.5); ax.text(126, 121.6, "学校前の道 (≈26.2)", fontsize=7, color="#555")
ax.plot([46, 46], [96, 121], color="#444", lw=3, ls=(0, (0.6, 0.6))); ax.text(30, 100, "心臓破り\nの石段", fontsize=7)
for n, p, lv, c in SITE:
    ax.add_patch(MP(p, closed=True, fc=c, ec="#999", lw=0.5)); cc = np.mean(p, 0)
    ax.text(cc[0], cc[1], n + (f"\n{lv:.1f} m" if lv else ""), ha="center", va="center", fontsize=6.8)
ax.text(75, 176, "(아래 1F: 図書館·多目的ホール·部室)", ha="center", fontsize=6.5, color="#7a6a4a")
for n, p, lv, fl, c in B:
    ax.add_patch(MP(p, closed=True, fc=c, ec="white", lw=0.7)); cc = (90, 140) if n.startswith("北棟") else np.mean(p, 0)
    ax.text(cc[0], cc[1], n, ha="center", va="center", fontsize=6.3, color="white", rotation=90 if (np.ptp(np.array(p)[:, 1]) > 2.2 * np.ptp(np.array(p)[:, 0])) else 0)
for i in range(9): ax.plot([AX - 4, AX + 4], [136 + i * 1.2] * 2, color="#f0d9c0", lw=0.6)
for i in range(5): ax.plot([52, 98], [190 + i * 1.2] * 2, color="#a89c80", lw=0.5)
ax.add_patch(plt.Circle(DOME, 3, fc="white", ec="black", lw=0.8, zorder=5)); ax.text(DOME[0] - 4, DOME[1] - 5, "地学 돔", fontsize=7)
for p_, lab in [((AX, 125), "正門"), ((46, 125), "裏門"), ((AX, 133.5), "1F 昇降口"), ((120, 125), "東門")]:
    ax.plot(*p_, "o", color="#c0392b", ms=4, zorder=6); ax.text(p_[0] + 1.5, p_[1] - 1, lab, fontsize=7.5, color="#c0392b", zorder=6)
ax.annotate("", xy=(AX + 2, 150), xytext=(AX, 136), arrowprops=dict(arrowstyle="->", color="#c0392b", lw=1.2))
ax.annotate("", xy=(75, 193), xytext=(75, 186), arrowprops=dict(arrowstyle="->", color="#c0392b", lw=1.2))
ax.add_patch(MP([(36, 124), (126, 124), (126, 134), (AX + 6, 134), (AX + 6, 146), (98, 146), (98, 195), (52, 195), (52, 146), (AX - 6, 146), (AX - 6, 134), (36, 134)],
                closed=True, fc="none", ec="#1f6fb2", lw=1.6, ls="--", zorder=7))
ax.text(100, 201, "걷기 범위 제안(D6 확장)", fontsize=7.5, color="#1f6fb2", zorder=7)
ax.set_xlim(20, 162); ax.set_ylim(236, 60); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
ax.set_title(f"학교 v9e-2 — 汐見台小 실제 배치 기반 (1F {L0} / 中庭·2F {L1:.1f} / 운동장 {LG})", fontsize=11, loc="left", weight="bold")
# 단면 x = 62 (축) — 谷底부터 펼침
path = [(vcx(VALLEYS["E"], z), z) for z in np.arange(40, 108, 1.0)] + [(AX, z) for z in np.arange(108, 235, 0.5)]
P = np.array(path); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; zz = P[:, 1]
hn = np.array([float(H_PRE[int((z - Z0) / RES), int((x - X0) / RES)]) for x, z in P])
hnew = hn.copy(); hnew[(zz >= 124) & (zz < 189)] = L0; hnew[zz >= 195] = LG
k = (zz >= 189) & (zz < 195); hnew[k] = L1 - (zz[k] - 189) / 6 * (L1 - LG)
def S_(z): return float(np.interp(z, zz[zz >= 108], s[zz >= 108])) if z >= 108 else float(np.interp(z, zz[zz < 108], s[zz < 108]))
axs.fill_between(s, -2, hnew, color="#d9d3c4"); axs.plot(s, hn, color="#555", lw=0.8, ls="--", label="원지형"); axs.plot(s, hnew, color="#333", lw=1.2, label="조성 후")
def box(z0, z1, b, n, c, lab, y=None):
    for kk in range(n): axs.add_patch(Rectangle((S_(z0), b + kk * FH), S_(z1) - S_(z0), FH, fc=c, ec="white", lw=0.8))
    axs.text((S_(z0) + S_(z1)) / 2, (y or b + n * FH + 0.6), lab, ha="center", fontsize=7.5)
box(134, 146, L0, 3, "#55524c", "北棟 3F")
box(146, 184, L0, 1, "#7a6a4a", "")
axs.text(S_(165), L0 + 1.3, "1F 기단: 図書館·多目的ホール·部室", ha="center", fontsize=7, color="white")
axs.text(S_(165), L1 + 0.5, "中庭 (기단 지붕)", ha="center", fontsize=8)
box(184, 189, L1, 1, "#6d6a63", "2F 昇降口"); box(184, 189, L0, 1, "#7a6a4a", "")
axs.add_patch(Rectangle((S_(146), L1), S_(184) - S_(146), 3 * FH, fc="none", ec="#3a3936", lw=1, ls="--"))
axs.text(S_(165), L1 + 3 * FH + 0.6, "뒤로 보이는 東西棟 2~4F (단면 밖)", ha="center", fontsize=7, color="#555")
axs.plot([S_(137), S_(145)], [L0, L1], color="#f0a060", lw=4); axs.text(S_(134.5), L0 + FH + 0.8, "大階段 1F→2F", fontsize=7, color="#f0d9c0")
axs.text(S_(191), L1 + 0.3, "雛段", fontsize=7); axs.text((S_(200) + S_(234)) / 2, LG + 0.6, "グラウンド", ha="center", fontsize=8)
axs.text(S_(129), L0 + 0.5, "前庭", ha="center", fontsize=7)
st_ = [(S_(108), float(np.interp(S_(108), s, hn))), (S_(114), 22.9), (S_(116.5), 22.9), (S_(121), 26.2)]; axs.plot(*zip(*st_), color="#8a5a3a", lw=2.5)
eye = (S_(60), float(np.interp(S_(60), s, hn)) + 1.5)
for th in np.arange(L0, L0 + 3 * FH, 0.1):
    t_ = np.linspace(0, 1, 400); ss = eye[0] + (S_(134) - eye[0]) * t_; ray = eye[1] + (th - eye[1]) * t_
    if (np.interp(ss[:-8], s, hnew) < ray[:-8]).all(): VIS = th; break
axs.plot([eye[0], S_(134)], [eye[1], VIS], color="#1f6fb2", lw=0.9, ls=":"); axs.text(eye[0], eye[1] + 1, f"谷底 눈높이 → 北棟 {VIS:.1f} m 위(1F 위 {VIS - L0:.1f} m)부터 보임", fontsize=7, color="#1f6fb2")
sun_x = S_(189); axs.plot([sun_x, sun_x - sh_s], [L1 + FH, L1], color="#e0a000", lw=0.8); axs.text(sun_x - 2, L1 + FH + 0.8, f"동지 정오 30.9°: 그림자 {sh_s:.0f} m만", fontsize=6.5, color="#b07800", ha="right")
for z_, lab in [(60, "谷底"), (108, "谷頭"), (124, "正門"), (146, "中庭"), (189, "2F 昇降口")]:
    axs.axvline(S_(z_), color="#bbb", lw=0.5); axs.text(S_(z_), 4, lab, fontsize=7, rotation=90, va="bottom")
axs.set_xlim(0, s[-1]); axs.set_ylim(0, 46); axs.set_aspect(1.0); axs.set_ylabel("높이 m"); axs.legend(loc="upper left", fontsize=7)
axs.set_title("펼친 단면: 東の谷底(z 40) → 谷頭 → 正門 축(x=62) → 中庭 → グラウンド (세로 1:1)", fontsize=10, loc="left")
txt = ["汐見台小 실제(横浜市 재평가 자료 p.13~17)에서 가져온 것",
       "• 기단(1F) 위 지붕 = 中庭(2F 레벨), 양옆을 교실동이 감쌈",
       "• 1F 昇降口 + 大階段 → 2F, 그리고 별도의 2F 昇降口",
       "• 운동장은 2F보다 낮음(우리: 1.8 m 아래, 雛段으로 연결)",
       "• 体育館이 校舎에 붙고, 주변을 녹화",
       "", "우리 지형에 맞춘 것",
       f"• 1F {L0} = 원지형(26.4~27.4) 그대로, 운동장 {LG} = 원지형 그대로. 中庭 밑은 흙이 아니라 방(図書館·多目的·部室) → 성토 없음.",
       "• 汐見台는 북이 높고 남이 낮음, 우리는 반대 → 1F 입구가 북(마을·谷 쪽), 2F 입구가 남(운동장 쪽).",
       "• 中庭 남쪽에 높은 동을 두지 않음 → 겨울에도 해가 듦(1차 v9e는 동지에 中庭 전부 그늘).",
       f"• 교실: 東西棟 2~4F, 동마다 층당 {rooms(40)}실 → {nroom}실(필요 18 + 多目的·進路).",
       "• 1972년 교사로 읽힘: 人工地盤 中庭·ピロティ는 70년대 RC 학교의 흔한 수법.",
       "", "조성량 (원지형 대비)"] + [f"  {n}: {a:+.1f} ~ {b:+.1f} m, 순 {v:+,.0f} m³" for n, (a, b, v) in cf] + [
       "", "남은 것", "  • 1F 기단 남쪽 벽은 운동장 쪽 2 m 흙막이 → 部室 고창", "  • 대계단 홀 유리면 = 谷 축 끝 시선 목표(D4)"]
axt.text(0, 1, "\n".join(sum([textwrap.wrap(t, 46) or [""] for t in txt], [])), va="top", fontsize=8.5)
fig.savefig(f"{OUT}/school_v9e2_shiomidai.png"); print("ok")
