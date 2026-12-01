"""학교 v9e 안 — 汐見台小형(교사군을 지형 단차(반층 2 m)에 걸치고, 중앙 대계단 홀 → 2F 레벨 中庭). 평면 + 펼친 단면.
실행: python3 tools/plan/school_shiomidai.py docs/design/plan
근거: 飯田善彦 인터뷰(AGC Glass Plaza, 2021) — 汐見台小: 교사군을 1층분 높은 레벨에, 중앙 대계단 홀 폭 12 m(계단 8 m),
      올라가면 2F 레벨 中庭, 도서실·특별지원·음악실이 면함, 복도 2.5 m. 美しが丘西小: 옹벽과 교사 사이 좁은 틈을 만들지 않음."""
import sys, os, textwrap, numpy as np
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
FH = 3.8                       # 층고
L0 = 26.5                      # 正門·前庭·昇降口(1F) — 学校前の道(≈26.2)와 같은 높이
L1 = 28.5                      # 中庭·普通教室棟 1F·グラウンド — 원지형 그대로(27.9~28.6), 반층(2.0 m) 위
AX = 62.0                      # 東の谷 축 = 正門 = 昇降口 = 대계단 축
def R(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
# (이름, poly, 바닥 높이, 층수, 색)
B = [
 ("管理·特別教室棟 3F\n(스킵 플로어: 1F + 반층 계단참)", R(40, 120, 134, 148), L0, 3, "#55524c"),
 ("大階段ホール\n폭 12 m·계단 8 m", R(AX - 6, AX + 6, 134, 148), L0, 3, "#8a5a3a"),
 ("図書館", R(36, 50, 148, 172), L1, 1, "#6d6a63"),
 ("音楽室·特別支援", R(110, 124, 148, 172), L1, 1, "#6d6a63"),
 ("普通教室棟 4F (南向き 교실 / 북쪽 복도 2.5 m)", R(36, 124, 172, 183.5), L1, 4, "#3a3936"),
 ("体育館\n(L0·지역 개방)", R(134, 156, 130, 166), L0, 2, "#5f5c56"),
]
SITE = [("前庭", R(36, 160, 125, 134), L0, "#e4dfd2"), ("中庭 (반층 위)", R(50, 110, 148, 172), L1, "#ece6c8"),
        ("桜並木", R(36, 160, 183.5, 189), L1, "#c9d3b4"), ("グラウンド(배경)", R(40, 158, 189, 235), L1, "#d8d0b8"),
        ("자전거", R(124, 132, 134, 148), L0, "#e4dfd2")]
DOME = (46, 141)
# 조성 변화량
def zone_dh(poly, lv):
    pp = np.array(poly); m = (GX >= pp[:, 0].min()) & (GX <= pp[:, 0].max()) & (GZ >= pp[:, 1].min()) & (GZ <= pp[:, 1].max())
    d = lv - H_PRE[m]; return d.min(), d.max(), d.sum() * RES * RES
cf = [("L0 구역(前庭·北棟·体育館)", zone_dh(R(36, 160, 125, 148), L0)), ("L1 구역(中庭·教室棟·グラウンド)", zone_dh(R(36, 160, 148, 235), L1))]
for n, (a, b, v) in cf: print(f"{n}: dh {a:+.1f}~{b:+.1f} m, 순 {v:+.0f} m³")

fig = plt.figure(figsize=(17, 15), dpi=110)
ax = fig.add_axes([0.03, 0.36, 0.62, 0.6]); axs = fig.add_axes([0.04, 0.05, 0.92, 0.26]); axt = fig.add_axes([0.67, 0.36, 0.31, 0.6]); axt.axis("off")
gz, gx = np.gradient(H_PRE, RES); shade = np.clip(0.92 - np.clip(np.hypot(gx, gz) - 0.12, 0, 0.6) * 0.5, 0, 1)
ax.imshow(np.dstack([shade] * 3), extent=(X0, X1, Z1, Z0), interpolation="bilinear")
ax.contour(GX[::4, ::4], GZ[::4, ::4], H_PRE[::4, ::4], levels=np.arange(0, 40, 1), colors="#c4c1b9", linewidths=0.35)
cs = ax.contour(GX[::4, ::4], GZ[::4, ::4], H_PRE[::4, ::4], levels=np.arange(0, 40, 5), colors="#86837b", linewidths=0.8); ax.clabel(cs, fontsize=6, fmt="%d m")
VF = np.array([(vcx(VALLEYS["E"], z), z) for z in np.arange(40, 109, 3)])
ax.plot(VF[:, 0], VF[:, 1], color="white", lw=5); ax.plot(VF[:, 0], VF[:, 1], color="#777", lw=0.8, ls="--")
# 谷頭 → 正門 계단(つづら折り 2단, 각 ≤3.5 m)
ST = np.array([(vcx(VALLEYS["E"], 108), 108), (AX + 7, 112), (AX - 7, 116.5), (AX, 121)])
ax.plot(ST[:, 0], ST[:, 1], color="#8a5a3a", lw=3.2); ax.text(AX + 9, 114, "学校前の石段\n(つづら折り 2단·각 3.3 m)", fontsize=7, color="#8a5a3a")
ax.plot([30, 160], [123, 123], color="#999", lw=7, alpha=0.5); ax.text(126, 122, "学校前の道 (≈26.2)", fontsize=7, color="#555", va="center")
ax.plot([46, 46], [96, 121], color="#444", lw=3, ls=(0, (0.6, 0.6))); ax.text(30, 100, "心臓破り\nの石段", fontsize=7)
for n, p, lv, c in SITE:
    ax.add_patch(MP(p, closed=True, fc=c, ec="#999", lw=0.5)); cc = np.mean(p, 0); ax.text(cc[0], cc[1], f"{n}\n{lv:.1f} m", ha="center", va="center", fontsize=7)
for n, p, lv, fl, c in B:
    ax.add_patch(MP(p, closed=True, fc=c, ec="white", lw=0.7)); cc = np.mean(p, 0)
    ax.text(cc[0], cc[1], n, ha="center", va="center", fontsize=6.6, color="white")
for i in range(9):   # 대계단 단 표시
    z_ = 136 + i * 1.3; ax.plot([AX - 4, AX + 4], [z_, z_], color="#f0d9c0", lw=0.6)
ax.add_patch(plt.Circle(DOME, 3, fc="white", ec="black", lw=0.8, zorder=5)); ax.text(DOME[0] - 3, DOME[1] - 5, "地学室 돔", fontsize=7)
for p_, lab in [((AX, 125), "正門"), ((46, 125), "裏門"), ((AX, 133.5), "昇降口")]:
    ax.plot(*p_, "o", color="#c0392b", ms=4, zorder=6); ax.text(p_[0] + 1.5, p_[1] - 1, lab, fontsize=7.5, color="#c0392b", zorder=6)
# 걷기 범위 제안(D6 확장)
ax.add_patch(MP([(36, 124), (134, 124), (134, 134), (AX + 6, 134), (AX + 6, 148), (110, 148), (110, 172), (50, 172), (50, 148), (AX - 6, 148), (AX - 6, 134), (36, 134)],
                closed=True, fc="none", ec="#1f6fb2", lw=1.6, ls="--", zorder=7))
ax.text(125.5, 181, "걷기 범위\n제안(D6 확장)", fontsize=7.5, color="#1f6fb2", zorder=7)
ax.annotate("", xy=(AX, 131), xytext=(vcx(VALLEYS["E"], 60), 60), arrowprops=dict(arrowstyle="->", color="#1f6fb2", lw=1, ls=":"))
ax.text(vcx(VALLEYS["E"], 70) + 3, 72, "谷 축 시선 → 昇降口·대계단 홀 유리면", fontsize=7, color="#1f6fb2", rotation=-62)
ax.set_xlim(20, 162); ax.set_ylim(236, 50); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
ax.set_title(f"학교 v9e — 汐見台小형 평면 (L0 = {L0} m: 正門·前庭·北棟 1F / L1 = {L1} m: 中庭·教室棟·グラウンド, 반층 차)", fontsize=11, loc="left", weight="bold")
# 펼친 단면: 谷底(z 40→108) → 축 x=62 남쪽
path = [(vcx(VALLEYS["E"], z), z) for z in np.arange(40, 108, 1.0)] + [(AX, z) for z in np.arange(108, 235, 0.5)]
P = np.array(path); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
hn = np.array([float(H_PRE[int((z - Z0) / RES), int((x - X0) / RES)]) for x, z in P])
zz = P[:, 1]
hnew = hn.copy(); hnew[(zz >= 124) & (zz < 148)] = L0; hnew[zz >= 148] = L1
def S_(z): return float(np.interp(z, zz[zz >= 108], s[zz >= 108])) if z >= 108 else float(np.interp(z, zz[zz < 108], s[zz < 108]))
axs.fill_between(s, -2, hnew, color="#d9d3c4"); axs.plot(s, hn, color="#555", lw=0.8, ls="--", label="원지형"); axs.plot(s, hnew, color="#333", lw=1.2, label="조성 후")
def box(z0, z1, b, n, c, lab):
    for k in range(n): axs.add_patch(Rectangle((S_(z0), b + k * FH), S_(z1) - S_(z0), FH, fc=c, ec="white", lw=0.8))
    axs.text((S_(z0) + S_(z1)) / 2, b + n * FH + 0.6, lab, ha="center", fontsize=7.5)
box(134, 148, L0, 3, "#55524c", "管理·特別教室棟 3F")
box(172, 183.5, L1, 4, "#3a3936", "普通教室棟 4F")
axs.add_patch(Rectangle((S_(134), L0), S_(148) - S_(134), 3 * FH, fc="none", ec="#8a5a3a", lw=1.5))
axs.plot([S_(137), S_(146)], [L0, L1], color="#f0a060", lw=4); axs.text(S_(137), L0 + 5.4, "大階段\n(반층 2 m)", fontsize=7, color="#f0d9c0")
axs.text((S_(148) + S_(172)) / 2, L1 + 0.6, "中庭", ha="center", fontsize=8); axs.text((S_(190) + S_(234)) / 2, L1 + 0.6, "グラウンド(배경)", ha="center", fontsize=8)
axs.text(S_(129), L0 + 0.5, "前庭", ha="center", fontsize=7); axs.text(S_(116), 22, "石段\n2단", ha="center", fontsize=7, color="#8a5a3a")
st_ = [(S_(108), float(np.interp(S_(108), s, hn))), (S_(114), 22.9), (S_(116.5), 22.9), (S_(121), 26.2)]
axs.plot(*zip(*st_), color="#8a5a3a", lw=2.5)
if True:
    eye = (S_(60), float(np.interp(S_(60), s, hn)) + 1.5)
    VIS = None
    for th in np.arange(L0, L0 + 3 * FH + 0.01, 0.1):   # 北棟 정면(z 134)에서 보이기 시작하는 높이
        t_ = np.linspace(0, 1, 400); ss = eye[0] + (S_(134) - eye[0]) * t_; ray = eye[1] + (th - eye[1]) * t_
        if (np.interp(ss[:-8], s, hnew) < ray[:-8]).all(): VIS = th; break
    tgt = (S_(134), VIS); print("visible from", VIS)
axs.plot([eye[0], tgt[0]], [eye[1], tgt[1]], color="#1f6fb2", lw=0.9, ls=":"); axs.text(eye[0], eye[1] + 1, f"谷底(z 60) 눈높이 → 北棟 정면 {VIS:.1f} m 위부터 보임 (1F 위 {VIS - L0:.1f} m)", fontsize=7, color="#1f6fb2")
for z_, lab in [(60, "谷底"), (108, "谷頭"), (124, "正門"), (148, "단차 = 北棟 안"), (189, "")]:
    axs.axvline(S_(z_), color="#bbb", lw=0.5); axs.text(S_(z_), 4, lab, fontsize=7, rotation=90, va="bottom")
axs.set_xlim(0, s[-1]); axs.set_ylim(0, 46); axs.set_aspect(1.0); axs.set_ylabel("높이 m"); axs.legend(loc="upper left", fontsize=7)
axs.set_title("펼친 단면: 東の谷底(z 40) → 谷頭 → 正門 축(x=62) → グラウンド (세로 1:1)", fontsize=10, loc="left")
txt = [f"층고 {FH} m. 단차는 원지형 그대로 반층(2.0 m). 北棟은 스킵 플로어: 1F(L0) 뒤쪽 반층 위 계단참 = 中庭 레벨.",
       "• 마을 → 谷底 길 → 石段 2단 → 正門 → 前庭 → 昇降口 → 大階段 → 中庭 → (교실·운동장)",
       "• 正門·昇降口·大階段이 東の谷 축 위. 谷底(z 60)에서는 谷頭 가장자리가 1F 아래쪽 2.4 m를 가리고, 그 위 대계단 홀 유리면(높이 약 9 m)이 축 끝에 보임(D4).",
       "• 中庭에 図書館·音楽室·特別支援이 면함(汐見台와 같음). 교실은 남향, 복도 북향 2.5 m.",
       "• 体育館은 L0에서 길에 바로 면함 → 방과 후·지역 개방(横浜市 '학교 = 지역 시설' 방침).",
       "• 地学室 돔은 北棟 서쪽 끝, 心臓破り 石段 꼭대기 위.",
       "", "조성량 (원지형 대비)"] + [f"  {n}: {a:+.1f} ~ {b:+.1f} m, 순 {v:+,.0f} m³" for n, (a, b, v) in cf] + [
       "", "기존 v9d와 다른 점", "  • 校舎段/グラウンド段 2단 → 반층(2.0 m) 차를 北棟 대계단이 연결, 운동장은 원지형 높이(성토 거의 없음)",
       "  • 汐見台의 '한 층'을 반층으로 줄임 — 한 층이면 성토 약 2.8만 m³(억지)", "  • E_FLOOR 54% 구간 → 石段 2단으로 교체(버그 수정)"]
axt.text(0, 1, "\n".join(sum([textwrap.wrap(t, 46) or [""] for t in txt], [])), va="top", fontsize=8.5)
fig.savefig(f"{OUT}/school_v9e_shiomidai.png"); print("ok")
