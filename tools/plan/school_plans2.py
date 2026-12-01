"""학교 평면안 2차 — 실제 경사지 학교 사례에서 도출 (v9d 지형 위). 실행: python3 tools/plan/school_plans2.py docs/design/plan"""
import sys, os, textwrap, numpy as np
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "town_v9.py")).read()
exec(src.split("# ---------------------------------------------------------------- 2.")[0])
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon as MP
from matplotlib import font_manager as fm
for f in ["/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc"]:
    try: fm.fontManager.addfont(f)
    except Exception: pass
plt.rcParams["font.family"] = ["Hiragino Sans", "Apple SD Gothic Neo"]
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/design/plan"
XA, XB, ZA, ZB = 10, 160, 60, 235
def R(x0, x1, z0, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def ARC(cx, cz, r0, r1, a0, a1, n=40):
    a = np.radians(np.linspace(a0, a1, n))
    return [(cx + r1 * np.cos(t), cz + r1 * np.sin(t)) for t in a] + [(cx + r0 * np.cos(t), cz + r0 * np.sin(t)) for t in a[::-1]]
VFLOOR = [(vcx(VALLEYS["E"], z), z) for z in np.arange(60, 113, 4)]
DK, MD, TER, BR, GRN = "#3a3936", "#5f5c56", "#cfc6ad", "#8a5a3a", "#b9c7a0"
G = (R(70, 150, 175, 232), "グラウンド(배경)", "#d8d0b8", {})
GYM = lambda x, z, lab="体育館": (R(x, x + 22, z, z + 36), lab, MD, {})
P = [
 ("A 棚田 段状 — 屋上가 윗단의 마당", "사례: 佐世保 清水小(3동 段状 후퇴, 학년별 屋上 ステップテラス), 長崎 あたご保育園(棚田 단면, 屋上=園庭), 川崎 KACH(雛段 테라스).",
  "谷頭에 E-W 바 3단. 아랫단 지붕이 윗단 교실의 테라스. 谷底 길 끝에서 보면 학교가 계단식 논처럼 올라감.",
  [(R(44, 82, 106, 116), "1단 2F", MD, {}), (R(44, 82, 106, 111), "테라스", TER, dict(hatch="///")),
   (R(36, 90, 116, 126), "2단 3F", MD, {}), (R(36, 90, 116, 121), "테라스", TER, dict(hatch="///")),
   (R(30, 98, 126, 137), "3단 4F", DK, {}), (R(104, 154, 140, 151), "特別教室棟", MD, {}), GYM(118, 100), G],
  [((62, 103), "正門")]),
 ("B 계단 척추 — 谷 길이 학교를 관통해 오름", "사례: 香港 Jockey Club 小(입구·계단정원·EV 중심축 6층), Sage Creek HS(4단 테라스 + 중앙 산책로가 각 층에 닿음).",
  "谷底 통학로가 그대로 교내 큰 계단이 되어 그라운드까지. 층마다 좌우로 날개. 학교 안의 '坂'.",
  [(R(57, 67, 104, 176), "계단 척추", BR, {}), (R(28, 57, 112, 122), "W1", MD, {}), (R(67, 98, 120, 130), "E1", MD, {}),
   (R(24, 57, 132, 142), "W2", DK, {}), (R(67, 104, 142, 152), "E2 特別", MD, {}), GYM(28, 146), G],
  [((62, 101), "正門(계단 시작)")]),
 ("C 원호 관람석 — 谷頭 원형극장을 객석으로", "사례: 葛尾中(校舎 앞 원형 계단이 斜面을 따라, 観覧席 겸용). Kreisschule Churwalden(Zumthor, 회랑).",
  "교사가 谷頭를 반원으로 감싸고, 둥근 사면이 그대로 계단 객석. 객석은 북쪽(마을)을 봄 → 마을이 무대.",
  [(ARC(62, 112, 24, 34, -5, 185), "원호 교사 4F", DK, {}), (ARC(62, 112, 6, 23, 0, 180), "観覧席 계단", TER, dict(hatch="--")),
   (R(96, 150, 150, 161), "特別教室棟", MD, {}), GYM(120, 108), G],
  [((62, 106), "正門(무대 위치)")]),
 ("D 묻힌 학교 — 지붕이 校庭, 마을에서 안 보임", "사례: Instituto Rafael Arozarena(斜面에 반쯤 묻어 윗단 조망 보존), 石巻 雄勝 小中(グラウンド면=1F), 豊島区 屋上校庭 검토.",
  "벼랑 B에 교사를 묻어 지붕 높이 = 그라운드(29.5). 마을에서는 북면 창 띠만 보이고 위는 나무·하늘(D4 시선 보존).",
  [(R(28, 110, 120, 150), "지붕 = 校庭 연장(29.5 m)", GRN, dict(hatch="..")), (R(28, 110, 120, 122), "", DK, {}),
   (R(30, 90, 152, 163), "特別教室棟", MD, {}), GYM(122, 120), G],
  [((62, 112), "正門(북면 昇降口)"), ((96, 117), "드러난 북면 창 띠만")]),
 ("E 분동 파빌리온 + 屋根付き階段", "사례: Kreisschule Churwalden(계단식 파빌리온 + 회랑), Sage Creek HS(2~3층 소동을 단마다), 深圳 僑香 학교(절토 최소화).",
  "2F 소동 6개가 각자 단 위에. 사이를 지붕 덮인 계단이 연결 → 학교 안이 마을 골목의 축소판.",
  [(R(34, 56, 104, 116), "P1", MD, {}), (R(70, 92, 100, 112), "P2", MD, {}), (R(26, 48, 122, 134), "P3", MD, {}),
   (R(78, 100, 120, 132), "P4", MD, {}), (R(40, 62, 140, 152), "P5", MD, {}), (R(86, 108, 140, 152), "P6 特別", DK, {}),
   (R(110, 158, 108, 119), "特別教室棟", MD, {}), GYM(124, 136), G],
  [((62, 100), "正門")]),
 ("F 체육관을 谷頭에 박고 지붕을 광장으로", "사례: 東京 湖南 小中(体育館 地下2階, 屋上 광장·プール 적층), 杉並区(高低差에 倉庫·給食室), 雄勝(10 m 낙차를 1F로).",
  "谷頭 깊이(19.5→27 m ≈ 8 m)가 체육관 높이와 같음 → 체육관이 谷을 막고, 지붕 = 27 m 광장, 뒤에 교사 4F.",
  [(R(51, 73, 100, 136), "体育館(谷頭 매립)\n지붕=광장 27 m", TER, dict(hatch="xx")), (R(28, 104, 138, 149), "교사 4F", DK, {}),
   (R(108, 158, 118, 129), "特別教室棟", MD, {}), G],
  [((62, 97), "正門=체육관 정면")]),
]
fig, axs = plt.subplots(2, 3, figsize=(18, 13.5), dpi=110)
gz, gx = np.gradient(H, RES); shade = np.clip(0.92 - np.clip(np.hypot(gx, gz) - 0.12, 0, 0.6) * 0.5, 0, 1)
for ax, (nm, case, idea, polys, pts) in zip(axs.ravel(), P):
    ax.imshow(np.dstack([shade] * 3), extent=(X0, X1, Z1, Z0), interpolation="bilinear")
    ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(0, 40, 1), colors="#bdbab2", linewidths=0.35)
    cs = ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(0, 40, 5), colors="#86837b", linewidths=0.8)
    ax.clabel(cs, fontsize=6, fmt="%d m")
    f = np.array(VFLOOR); ax.plot(f[:, 0], f[:, 1], color="white", lw=4); ax.plot(f[:, 0], f[:, 1], color="#888", lw=0.6, ls="--")
    for poly, lab, c, kw in polys:
        ax.add_patch(MP(poly, closed=True, fc=c, ec="white" if not kw else "#555", lw=0.6, alpha=0.95, **kw))
        if lab:
            cc = (62, 141) if lab.startswith("원호") else np.mean(poly, 0); light = c in (TER, GRN, "#d8d0b8")
            ax.text(cc[0], cc[1], lab, ha="center", va="center", fontsize=6.5, color="#222" if light else "white",
                    bbox=dict(fc=c, ec="none", alpha=0.8, pad=0.5) if light else None)
    if nm.startswith("E"):
        for a, b in [((56, 110), (70, 106)), ((45, 116), (38, 122)), ((89, 112), (89, 120)), ((48, 134), (50, 140)), ((90, 132), (96, 140)), ((62, 146), (86, 146))]:
            ax.plot([a[0], b[0]], [a[1], b[1]], color=BR, lw=3, solid_capstyle="butt")
    for p_, lab in pts:
        ax.plot(*p_, "o", color="#c0392b", ms=4); ax.text(p_[0] + 2, p_[1] - 2, lab, fontsize=7, color="#c0392b")
    ax.set_xlim(XA, XB); ax.set_ylim(ZB, ZA); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
    ax.set_title(nm, fontsize=10, loc="left", weight="bold")
    ax.text(XA + 2, ZB - 3, "\n".join(textwrap.wrap(idea, 44)) + "\n" + "\n".join(textwrap.wrap(case, 50)), fontsize=6.8, va="bottom",
            bbox=dict(fc="white", ec="none", alpha=0.85))
fig.suptitle("학교 평면안 2차 — 실제 경사지 학교 사례에서 도출 (위가 북·마을, 점선 = 東の谷底 통학로, 등고선 1 m, 빗금 = 사람이 올라서는 지붕·계단)", fontsize=11)
fig.tight_layout(); fig.savefig(f"{OUT}/school_plans2.png"); print("ok")
