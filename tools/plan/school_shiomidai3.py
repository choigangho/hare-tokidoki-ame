"""학교 v9e-3 — 汐見台小 配置図(横浜市 公共事業再評価 R5 p.13)를 치수째 옮겨 우리 땅에 앉힘.
p.13 배치도를 축척(체육관 아레나 ≈ 34 m 기준, 1 px ≈ 0.078 m)으로 재서 각 덩어리를 u(도면 가로)·v(도면 세로, 위=뒤) m로 적음.
汐見台 단면: 앞(남, 운동장) 낮음 → 기단 테라스 → 1F 昇降口·大階段 → 2F = 中庭 = 뒤(북) 지반.
우리 땅은 북이 낮으므로 도면을 180° 돌려(거울 아님) 운동장을 북쪽(학교前の道 쪽)에 둔다.
실행: python3 tools/plan/school_shiomidai3.py docs/design/plan"""
import sys, os, math, numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_v9.py")).read()
exec(src.split("# ---------------------------------------------------------------- 2.")[0])
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon as MP, Circle
from matplotlib import font_manager as fm
for f in ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(f)
    except Exception: pass
plt.rcParams["font.family"] = ["Hiragino Sans", "Apple SD Gothic Neo"]
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"

FH = 3.8
LG, L0 = 26.3, 27.0          # 운동장, 기단 테라스·1F
L1 = L0 + FH                 # 2F = 中庭 = 뒤뜰 (30.8)
U0, V0 = 149.0, 233.0        # 우리 좌표: x = U0 - u, z = V0 - v (180° 회전)

# 汐見台 p.13에서 잰 덩어리 (u0, u1, v0, v1) m. 체육관 둘레 47.6→40, 홀 13→12, 동측동 36→34로 우리 폭(124 m)에 맞춰 줄임.
BLK = [
 # 이름(汐見台)            이름(우리)                              u0   u1   v0    v1   바닥  층  색
 ("体育館",               "体育館\n(아레나 = 2F·L1)",              0,  40, 20,  47,  L1, 2, "#6a665f"),
 ("校舎(앞 왼쪽 동)",      "教室棟 A 3F\n(特別教室)",               0,  33, 56,  71,  L0, 3, "#3d3c39"),
 ("渡り廊下",             "渡り廊下",                              40, 45, 20,  70,  L0, 3, "#55524c"),
 ("校舎(뒤 동)",          "管理棟 (1F 묻힘, 2~3F)\n職員室·校長室",  45, 80, 12.5, 23.5, L0, 3, "#55524c"),
 ("校舎(앞 동)",          "普通教室棟 3F\n(中廊下 + 天窓 2줄)",     45, 80, 43,  65,  L0, 3, "#3d3c39"),
 ("大階段ホール",          "大階段ホール 12 m\n1F 昇降口 → 2F",     81, 93, 16,  58.5, L0, 3, "#8a5a3a"),
 ("校舎(오른쪽 동)",       "普通教室棟 B 3F\n(中廊下 + 天窓)",       93, 127, 38, 61,  L0, 3, "#3d3c39"),
 ("給食室",               "食堂·部室棟\n(고교라 給食室 대신)",       94, 126, 0,  28,  L1, 1, "#77736b"),
]
SITE = [
 ("中庭 (2F)",            "中庭 = 2F (L1)",                45, 80, 24, 42,  L1, "#ece6c8"),
 ("드라이 에어리어",        "드라이 에어리어\n(1F 채광)",       9, 33, 48, 55,  L0, "#cfcabb"),
 ("緑の中庭",             "녹지 마당",                      93, 127, 28, 37, L1, "#c9d3b4"),
 ("2F 昇降口 앞",          "뒤뜰 (2F 昇降口)",                81, 93, 0, 16,  L1, "#e4dfd2"),
 ("테라스",               "기단 테라스 (L0)",                0, 127, 71, 80,  L0, "#e4dfd2"),
 ("樹林·円形階段",         "樹林·円形階段",                   14, 38, 80, 103, LG, "#b9c9a2"),
 ("グラウンド①",          "グラウンド①",                    -10, 14, 80, 106, LG, "#d8d0b8"),
 ("園路",                 "園路",                           38, 63, 80, 106, LG, "#ece8dc"),
 ("グラウンド②",          "グラウンド②",                     63, 127, 82, 106, LG, "#d8d0b8"),
]
STAIRS_U = [(16, 28), (40, 56), (84, 90), (92, 97)]   # 테라스 앞 계단 무리 (p.13 해칭)
GATE_U = 58.0                                       # 正門 (p.13: 樹林과 グラウンド② 사이)
ROUND_U, ROUND_V = 34.0, 83.0                       # 円形階段

def to_xz(u0, u1, v0, v1): return [(U0 - u1, V0 - v1), (U0 - u0, V0 - v1), (U0 - u0, V0 - v0), (U0 - u1, V0 - v0)]
def to_uv(u0, u1, v0, v1): return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]

def zone(poly, lv):
    pp = np.array(poly); m = (GX >= pp[:, 0].min()) & (GX < pp[:, 0].max()) & (GZ >= pp[:, 1].min()) & (GZ < pp[:, 1].max())
    d = lv - H_PRE[m]; return d.min(), d.max(), d.sum() * RES * RES
EW = [("운동장 26.3 (z 126~153)", zone([(22, 126), (158, 126), (158, 153), (22, 153)], LG)),
      ("1F·테라스 27.0 (z 153~209)", zone([(22, 153), (158, 153), (158, 209), (22, 209)], L0)),
      ("뒤뜰·2F 30.8 (z 209~233)", zone([(22, 209), (158, 209), (158, 233), (22, 233)], L1))]
for n, (a, b, v) in EW: print(f"{n}: {a:+.1f}~{b:+.1f} m, 순 {v:+.0f} m³")
alt = math.radians(90 - 35.7 - 23.4)
sh = (L0 + 3 * FH + 0.6 - L1) / math.tan(alt)
print("winter noon shadow of 管理棟 into 中庭:", round(sh, 1), "m of 18 m")

fig = plt.figure(figsize=(20, 17), dpi=100)
axA = fig.add_axes([0.03, 0.43, 0.40, 0.53]); axB = fig.add_axes([0.45, 0.43, 0.41, 0.53])
axT = fig.add_axes([0.875, 0.43, 0.13, 0.53]); axT.axis("off")
axS1 = fig.add_axes([0.05, 0.23, 0.92, 0.16]); axS2 = fig.add_axes([0.05, 0.03, 0.92, 0.16])

# ---- A. 汐見台 실측 (도면 방향 그대로, 위 = 뒤·북)
axA.set_title("A. 汐見台小 p.13 配置図를 m로 옮긴 것 (도면 방향, 위 = 북·높은 쪽)", fontsize=11, loc="left")
for n, _, a, b, c, d, lv, c_ in SITE:
    axA.add_patch(MP(to_uv(a, b, c, d), fc=c_, ec="#999", lw=0.5)); axA.text((a + b) / 2, (c + d) / 2, n, ha="center", va="center", fontsize=7)
for n, _, a, b, c, d, lv, fl, col in BLK:
    axA.add_patch(MP(to_uv(a, b, c, d), fc=col, ec="#222", lw=0.8)); axA.text((a + b) / 2, (c + d) / 2, n, ha="center", va="center", fontsize=7, color="white")
for a, b in STAIRS_U:
    for k in np.arange(a, b, 1.0): axA.plot([k, k], [77, 80], color="#333", lw=0.6)
axA.add_patch(Circle((ROUND_U, ROUND_V), 3, fc="none", ec="#333")); axA.plot(GATE_U, 107, "s", color="#c0392b"); axA.text(GATE_U + 1.5, 108.5, "正門", color="#c0392b", fontsize=8)
axA.annotate("", xy=(84, 66), xytext=(GATE_U, 106), arrowprops=dict(arrowstyle="->", color="#c0392b", lw=1.2))
axA.annotate("N", xy=(118, 92), xytext=(111, 100), fontsize=10, arrowprops=dict(arrowstyle="->", lw=1.5))
axA.text(-8, -4, "뒤(북): 높은 지반 = 2F. 給食 서비스 門", fontsize=7, color="#555")
axA.set_xlim(-12, 132); axA.set_ylim(112, -8); axA.set_aspect("equal"); axA.set_xlabel("u (m)"); axA.set_ylabel("v (m)")

# ---- B. 우리 땅 (180° 회전)
axB.set_title("B. 우리 땅에 앉힘 v9e-3 (180° 회전: 운동장 = 북쪽 학교前の道 쪽)", fontsize=11, loc="left")
gz, gx = np.gradient(H_PRE, RES); shade = np.clip(0.92 - np.clip(np.hypot(gx, gz) - 0.12, 0, 0.6) * 0.5, 0, 1)
axB.imshow(np.dstack([shade] * 3), extent=(X0, X1, Z1, Z0), interpolation="bilinear")
cs = axB.contour(GX[::4, ::4], GZ[::4, ::4], H_PRE[::4, ::4], levels=np.arange(0, 40, 1), colors="#b8b5ad", linewidths=0.4); axB.clabel(cs, fontsize=5, fmt="%d")
ST = np.array([(vcx(VALLEYS["E"], 108), 108), (69, 112), (55, 116.5), (62, 121)])
axB.plot(ST[:, 0], ST[:, 1], color="#8a5a3a", lw=3); axB.text(66, 109, "学校前の石段", fontsize=7, color="#8a5a3a")
axB.plot([20, 160], [123, 123], color="#999", lw=7, alpha=0.5); axB.text(120, 121.5, "学校前の道 26.2", fontsize=7)
for n_, n, a, b, c, d, lv, c_ in SITE:
    p = to_xz(a, b, c, d); pp = np.array(p); pp[:, 0] = np.clip(pp[:, 0], 22, 158); pp[:, 1] = np.clip(pp[:, 1], 126, 233)
    axB.add_patch(MP(pp, fc=c_, ec="#999", lw=0.5)); cc = pp.mean(0); axB.text(cc[0], cc[1], f"{n}\n{lv:.1f}", ha="center", va="center", fontsize=6.5)
for n_, n, a, b, c, d, lv, fl, col in BLK:
    p = np.array(to_xz(a, b, c, d)); axB.add_patch(MP(p, fc=col, ec="#222", lw=0.8)); cc = p.mean(0)
    axB.text(cc[0], cc[1], f"{n}\n{fl}F", ha="center", va="center", fontsize=6.5, color="white")
for a, b in STAIRS_U:
    for k in np.arange(a, b, 1.0): axB.plot([U0 - k] * 2, [V0 - 80, V0 - 77], color="#333", lw=0.6)
axB.add_patch(Circle((U0 - ROUND_U, V0 - ROUND_V), 3, fc="none", ec="#333"))
GX_, GZ_ = U0 - GATE_U, 125.0
axB.plot(GX_, GZ_, "s", color="#c0392b"); axB.text(GX_ + 1.5, GZ_ + 3, "正門", color="#c0392b", fontsize=8)
axB.annotate("", xy=(62, V0 - 66), xytext=(GX_, GZ_ + 1), arrowprops=dict(arrowstyle="->", color="#c0392b", lw=1.2))
axB.plot([62, 62], [123, V0 - 58.5], color="#2a7ab9", lw=0.8, ls=":"); axB.text(63, 140, "谷 축 x=62 → 홀 정면", fontsize=6.5, color="#2a7ab9", rotation=90)
axB.add_patch(Circle((72, 172), 2.5, fc="white", ec="#000", zorder=9)); axB.text(74, 170, "地学 돔(추가)", fontsize=6)
axB.plot(150, 125, "s", color="#c0392b"); axB.text(146, 129, "東門", fontsize=7, color="#c0392b")
axB.plot([22, 22, 158, 158, 22], [126, 233, 233, 126, 126], color="#2a7ab9", ls="--", lw=1)
axB.set_xlim(12, 160); axB.set_ylim(236, 100); axB.set_aspect("equal"); axB.set_xlabel("x (m)"); axB.set_ylabel("z (m, 아래 = 남)")
axB.annotate("N", xy=(150, 104), xytext=(150, 114), fontsize=10, arrowprops=dict(arrowstyle="->", lw=1.5))

# ---- 노트
T = ["汐見台 p.13에서 가져온 것 (A→B 1:1)",
     "· 체육관 | 渡り廊下 | 中庭 낀 2동 | 大階段ホール | 교실동 이 한 줄로 나란함",
     "· 中庭 = 앞 교실동과 뒤 管理棟 사이, 2F 레벨",
     "· 大階段ホール(12 m)이 1F 昇降口. 正門→園路→홀 앞 계단",
     "· 기단 테라스 + 계단 무리 4곳으로 운동장에 내려감",
     "· 樹林·円形階段이 グラウンド①과 園路 사이",
     "· 앞 동들이 들쭉날쭉(교실동 A가 가장 앞)",
     "· 給食室은 뒤 서비스 쪽, 녹지 마당을 사이에 둠",
     "", "우리가 바꾼 것",
     "· 180° 회전: 운동장이 북(낮은 쪽), 뒤뜰이 남(높은 쪽)",
     "· 폭 138→127 m (체육관 둘레·홀·B동 축소)",
     "· 給食室 → 食堂·部室(고교)",
     "· 홀 중심을 谷 축 x=62에 맞춤",
     "· 地学 돔은 우리 추가",
     "", "조성 (원지형 대비)"] + [f"· {n}: {a:+.1f}~{b:+.1f} m, {v:+,.0f} m³" for n, (a, b, v) in EW] + [
     "", f"동지 정오: 管理棟 그림자 {sh:.1f} m / 中庭 18 m"]
import textwrap
axT.text(0, 1, "\n".join(sum([textwrap.wrap(t, 30, subsequent_indent="  ") or [""] for t in T], [])), va="top", fontsize=7.6)

# ---- 단면
def section(ax, x, title, parts):
    zs = np.arange(100, 234, 0.5); nat = [hat(x, z) if False else float(H_PRE[int((z - Z0) / RES), int((x - X0) / RES)]) for z in zs]
    ax.plot(zs, nat, "--", color="#777", lw=0.8, label="원지형")
    for kind, z0, z1, h0, h1, lab, col in parts:
        if kind == "g": ax.fill_between([z0, z1], 0, [h0, h1], color="#d8d0b8"); ax.plot([z0, z1], [h0, h1], color="#333", lw=1)
        else:
            ax.fill_between([z0, z1], 0, [h0, h0], color="#d8d0b8")
            ax.add_patch(plt.Rectangle((z0, h0), z1 - z0, h1 - h0, fc=col, ec="#222", lw=0.6, alpha=0.9))
        if lab and kind == "g": ax.text((z0 + z1) / 2, h1 + 0.4, lab, ha="center", fontsize=7)
        elif lab: ax.text((z0 + z1) / 2, (h0 + h1) / 2, lab, ha="center", va="center", fontsize=7, color="white")
    ax.set_title(title, fontsize=10, loc="left"); ax.set_xlim(100, 234); ax.set_ylim(15, 42); ax.set_ylabel("높이 m"); ax.legend(fontsize=7, loc="upper left")
    ax.set_aspect("equal")
vf = lambda z: vfl(VALLEYS["E"], z)
top = L0 + 3 * FH
section(axS1, 62, "단면 1: 谷 축 x=62 — 石段 → 道 → グラウンド② → 테라스 → 1F 昇降口 → 大階段 → 2F → 뒤뜰 (가로세로 1:1)", [
    ("g", 100, 112, vf(100), vf(112), "谷頭", ""), ("g", 112, 122, vf(112), 26.2, "石段", ""), ("g", 122, 126, 26.2, 26.2, "道", ""),
    ("g", 126, 152.5, LG, LG, "グラウンド②", ""), ("g", 152.5, 153, LG, L0, "", ""), ("g", 153, 174.5, L0, L0, "테라스", ""),
    ("b", 174.5, 217, L0, top, "大階段ホール (3층 통층)", "#c9a27e"), ("b", 182, 189, L0, L1, "", "#8a5a3a"),
    ("g", 217, 233, L1, L1, "뒤뜰 2F", "")])
axS1.plot([182, 189], [L0, L1], color="#fff", lw=2); axS1.text(185.5, L0 + 0.5, "大階段", fontsize=7, color="white", ha="center")
section(axS2, 86, "단면 2: 中庭 x=86 — グラウンド② → 테라스 → 普通教室棟 → 中庭(2F, 1F 위 지붕) → 管理棟(1F 묻힘) → 뒤뜰", [
    ("g", 100, 122, 26.0, 26.2, "", ""), ("g", 122, 126, 26.2, 26.2, "道", ""), ("g", 126, 152.5, LG, LG, "グラウンド②", ""), ("g", 152.5, 153, LG, L0, "", ""), ("g", 153, 168, L0, L0, "테라스", ""),
    ("b", 168, 190, L0, top, "普通教室棟 3F", "#3d3c39"), ("b", 190, 209.5, L0, L1, "1F (中庭 아래 방)", "#a99f86"),
    ("g", 190, 209.5, L1, L1, "中庭", ""), ("b", 209.5, 220.5, L0, top, "管理棟", "#55524c"), ("g", 220.5, 233, L1, L1, "뒤뜰", "")])
axS2.plot([209.5, 209.5 - sh], [top + 0.6, L1], color="#d4a017", lw=1); axS2.text(196, top, "동지 정오 30.9°", fontsize=7, color="#b8860b")
axS2.set_xlabel("z (m, 오른쪽 = 남)")
fig.suptitle("학교 v9e-3 — 汐見台小 配置図(p.13) 직접 이식", fontsize=14, x=0.03, ha="left", y=0.995, weight="bold")
os.makedirs(OUT, exist_ok=True); fig.savefig(os.path.join(OUT, "school_v9e3_shiomidai.png")); print("saved")
