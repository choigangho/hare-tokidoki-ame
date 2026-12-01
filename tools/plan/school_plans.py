"""학교 평면 형태안 6개 (v9d 지형 위, 위에서 본 모양). 실행: python3 tools/plan/school_plans.py docs/design/plan
프로그램은 고정: 보통교실 18실(7x9 m, 편복도) ≈ 4층 바 70 m 1동, 특별교실동(3F, 地学室 돔), 체육관 22x36, 그라운드(배경, D6)."""
import sys, os, numpy as np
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
def hz(x, z): return float(H[int((z - Z0) / RES), int((x - X0) / RES)])
VFLOOR = [(vcx(VALLEYS["E"], z), z) for z in np.arange(60, 113, 4)]
# (이름, 설명, [(poly, 층, 라벨, 색)], [(가는 선 pts, 라벨)], [(점, 라벨)])
G = (R(70, 150, 175, 232), 0, "グラウンド(배경)", "#d8d0b8")
GYM = lambda x, z: (R(x, x + 22, z, z + 36), 2, "体育館", "#5a5752")
P = [
 ("① 一文字 — 谷頭를 가로막는 바 1동", "谷 끝 アイストップ. 1F 昇降口=谷底, 3F=상단. 가장 단순, 북면(谷 쪽) 교실 창이 마을을 내려다봄. 약점: 학교가 '벽 하나'.",
  [(R(28, 104, 117, 128), 4, "교사 4F(1F=谷底)", None), (R(40, 112, 150, 161), 3, "特別教室棟", None), GYM(128, 136), G],
  [([(62, 112), (62, 117)], "")], [((62, 112), "正門"), ((30, 129), "裏門(3F)")]),
 ("② L字 — 谷頭 바 + 서쪽 縁 날개", "날개(N-S)가 谷 서쪽 縁을 따라 내려가 心臓破り 石段과 나란함. 계단을 오르는 내내 교실 창이 옆에 있음. 약점: 날개 1층이 사면에 걸려 掛け造り 하층 생김.",
  [(R(56, 120, 117, 128), 4, "교사 4F", None), (R(32, 43, 88, 128), 3, "날개 3F(사면 위)", None), (R(64, 130, 152, 163), 3, "特別教室棟", None), GYM(136, 128), G],
  [], [((62, 112), "正門"), ((46, 84), "心臓破り")]),
 ("③ 橋型 — 谷 양쪽 縁의 두 동을 渡り廊下 다리로", "통학로가 다리 밑을 지나 학교로 들어감(門 = 다리 아래). 谷이 학교 안마당이 됨. 약점: 동선 길고 다리 구조물 비용, 谷底가 그늘.",
  [(R(30, 42, 90, 132), 4, "서동 4F", None), (R(74, 86, 90, 132), 4, "동동 4F", None), (R(42, 74, 103, 107), 1, "渡り廊下(다리, 2F 높이)", "#a0522d"),
   (R(42, 74, 126, 132), 2, "昇降口·계단홀", "#7a6a4a"), (R(96, 160, 150, 161), 3, "特別教室棟", None), GYM(140, 110), G],
  [], [((60, 99), "正門(다리 밑)")]),
 ("④ 雁行 — 벼랑 B 등고선 따라 엇갈린 3동", "동마다 1층 높이가 3~4 m씩 다름. 宿場·駅前에서 계단처럼 보이는 실루엣. 약점: 谷과 떨어짐, 조성량 최대(지침과 충돌).",
  [(R(68, 108, 96, 107), 3, "1동", None), (R(92, 132, 110, 121), 3, "2동", None), (R(116, 156, 124, 135), 3, "3동(관리·特別)", None),
   (R(104, 110, 104, 112), 1, "", "#a0522d"), (R(128, 134, 118, 126), 1, "", "#a0522d"), GYM(40, 136), G],
  [], [((80, 92), "正門(중단)")]),
 ("⑤ 櫛形 — 縁 위 복도 + 사면으로 내려가는 손가락 4개", "등고선에 직각인 교실동이 사면을 따라 내려감 → 손가락 사이가 계단 골목(교내 '路地'). 약점: 복도가 길고 위계가 약함.",
  [(R(36, 156, 128, 133), 2, "척추 복도 2F", "#7a6a4a")] + [(R(x, x + 11, 98, 128), 3, f"", None) for x in (40, 72, 104, 136)] + [(R(56, 116, 150, 161), 3, "特別教室棟", None), GYM(126, 138), G],
  [], [((62, 112), "正門"), ((96, 102), "손가락 사이 계단")]),
 ("⑥ 中庭 コの字 — 谷頭를 향해 열린 段々 中庭", "中庭이 谷頭 원형극장을 그대로 씀(段々 객석 = 擁壁). 谷 끝에서 보면 학교가 품을 연 모양. 약점: 中庭 북쪽이 열려 바람·관리, 디테일 비용.",
  [(R(30, 42, 106, 150), 4, "서동", None), (R(82, 94, 106, 150), 4, "동동", None), (R(30, 94, 150, 161), 4, "남동(관리)", None),
   (R(42, 82, 112, 150), 0, "段々 中庭", "#eae6da"), (R(108, 160, 140, 151), 3, "特別教室棟", None), GYM(110, 104), G],
  [], [((62, 108), "正門(中庭 입구)")]),
]
fig, axs = plt.subplots(2, 3, figsize=(18, 13), dpi=110)
gz, gx = np.gradient(H, RES); shade = np.clip(0.92 - np.clip(np.hypot(gx, gz) - 0.12, 0, 0.6) * 0.5, 0, 1)
for ax, (nm, note, polys, lines_, pts) in zip(axs.ravel(), P):
    ax.imshow(np.dstack([shade] * 3), extent=(X0, X1, Z1, Z0), interpolation="bilinear")
    ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(0, 40, 1), colors="#bdbab2", linewidths=0.35)
    cs = ax.contour(GX[::4, ::4], GZ[::4, ::4], H[::4, ::4], levels=np.arange(0, 40, 5), colors="#86837b", linewidths=0.8)
    ax.clabel(cs, fontsize=6, fmt="%d m")
    f = np.array(VFLOOR); ax.plot(f[:, 0], f[:, 1], color="white", lw=4); ax.plot(f[:, 0], f[:, 1], color="#888", lw=0.6, ls="--")
    ax.plot([46, 46], [80, 116], color="#444", lw=3, ls=(0, (0.6, 0.6)))
    for poly, fl, lab, c in polys:
        c = c or ("#3a3936" if fl >= 4 else "#55524c")
        ax.add_patch(MP(poly, closed=True, fc=c, ec="white", lw=0.6, alpha=0.95))
        if lab:
            cc = np.mean(poly, 0); ax.text(cc[0], cc[1], lab, ha="center", va="center", fontsize=6.5, color="white" if c not in ("#d8d0b8", "#eae6da") else "#333")
    for p_, lab in pts:
        ax.plot(*p_, "o", color="#c0392b", ms=4); ax.text(p_[0] + 2, p_[1] - 2, lab, fontsize=7, color="#c0392b")
    ax.set_xlim(XA, XB); ax.set_ylim(ZB, ZA); ax.set_aspect("equal"); ax.set_xticks([]); ax.set_yticks([])
    ax.set_title(nm, fontsize=10, loc="left", weight="bold")
    import textwrap; ax.text(XA + 2, ZB - 3, "\n".join(textwrap.wrap(note, 46)), fontsize=7, va="bottom", bbox=dict(fc="white", ec="none", alpha=0.8))
fig.suptitle("학교 평면 형태안 (위가 북·마을, 점선 = 東の谷底 통학로, 짙은 점선 = 心臓破りの石段 x=46, 등고선 1 m)", fontsize=11)
fig.tight_layout(); fig.savefig(f"{OUT}/school_plans.png"); print("ok")
