"""학교: 비탈에 앉은 두 동(층이 어긋남) + 3단 구름다리."""
import math, numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Polygon, Circle, FancyBboxPatch
from geo import *
build()
plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']
OUT = "../../docs/design/v10/"
# 층 높이(층고 3.4 / 3.6)
TOKU = dict(name="特別教室棟(北·1962)", base=9.0, fh=3.4, n=3, y=(50, 63), x=(178, 240))   # 지학실·암실·음악실·도서실
HON = dict(name="本館 普通教室棟(南·1988)", base=12.0, fh=3.6, n=4, y=(22, 36), x=(180, 224))  # 교실은 남향
def lv(b, f): return b["base"] + (f - 1) * b["fh"]
BRIDGES = [  # (이름, 특별 층, 본관 층, 덮개)
    ("지상 渡り廊下 (경사로)", 2, 1, "지붕"), ("구름다리 (실내)", 3, 2, "실내"), ("옥상 구름다리 (철망)", 4, 3, "노천")]

fig = plt.figure(figsize=(16, 11.5), dpi=130)
ax = fig.add_axes([0.04, 0.47, 0.56, 0.5]); nx = fig.add_axes([0.62, 0.47, 0.36, 0.5]); sx = fig.add_axes([0.05, 0.05, 0.9, 0.38])
# ---------------- 평면
ax.add_patch(Rectangle((150, 0), 160, 75, fc="#efe8d6"))
ax.add_patch(Rectangle((176, 36), 66, 14, fc="#d9e6c8", ec="#7a8f5f", lw=.8)); ax.text(206, 43, "中庭 (은행나무·연못 터)", ha="center", fontsize=8)
ax.add_patch(Circle((188, 43), 3.2, fc="#c9b23a", alpha=.9))
def bld(x0, x1, y0, y1, c, t, sub=""):
    ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc=c, ec="#223", lw=1.2)); ax.text((x0 + x1) / 2, (y0 + y1) / 2 + 1, t, ha="center", va="center", fontsize=9, color="w", weight="bold")
    if sub: ax.text((x0 + x1) / 2, (y0 + y1) / 2 - 2.6, sub, ha="center", va="center", fontsize=7.2, color="w")
bld(*TOKU["x"], *TOKU["y"], "#4f6f9f", "特別教室棟 3F", "1F +9 · 2F +12.4 · 3F +15.8 · 북쪽 반지하 +5.6")
bld(*HON["x"], *HON["y"], "#6f8fbf", "本館 4F", "1F +12 · 2F +15.6 · 3F +19.2 · 4F +22.8")
bld(240, 284, 18, 36, "#8aa0c0", "体育館", "+12, 2층 높이 아레나")
bld(248, 282, 50, 62, "#8aa0c0", "管理棟 2F", "職員室·校長室·放送室")
bld(160, 176, 36, 46, "#a07a55", "部室棟", "외계단·2층 복도")
# 구름다리 3단(같은 자리 겹침 → 옆으로 살짝 어긋나게)
for i, (n, a, b, c) in enumerate(BRIDGES):
    x = 196 + i * 5.5; col = ["#c0392b", "#e74c3c", "#f1948a"][i]
    ax.add_patch(Rectangle((x, 36), 3.2, 14, fc=col, ec="#7b241c", lw=1))
    ax.text(x + 1.6, 34.5 - i * 0 , "", fontsize=1)
ax.text(213, 46.5, "구름다리 3단", color="#922b21", fontsize=9, weight="bold")
# 관리동 연결·체육관 渡り
ax.add_patch(Rectangle((240, 54), 8, 3, fc="#e74c3c", ec="#7b241c")); ax.add_patch(Rectangle((224, 27), 16, 3, fc="#e74c3c", ec="#7b241c"))
# 공공 골목 위를 지나는 구름다리(경계 흐리기)
ax.add_patch(Rectangle((170, 40), 8, 3, fc="#e74c3c", ec="#7b241c")); ax.text(152, 49.5, "部室棟 渡り: 학교 밖\n골목 위를 건넘", fontsize=7.2, color="#922b21")
ax.plot([170, 172, 175, 178], [30, 38, 46, 56], color="#9c8f76", lw=2.2, ls="-"); ax.text(165, 29, "마을 골목(통학로)", fontsize=7)
# 지학실
ax.add_patch(Rectangle((204, 57), 14, 6, fc="#f7dc6f", ec="#7d6608", lw=1.2)); ax.text(211, 60, "地学室", ha="center", fontsize=8, weight="bold")
ax.add_patch(Rectangle((218, 57), 6, 6, fc="#2c2c2c")); ax.text(221, 60, "暗室", ha="center", fontsize=7, color="w")
ax.annotate("창 → 신사", xy=(204, 74), xytext=(211, 63.5), arrowprops=dict(arrowstyle="->", color="#1a7f37", lw=2), color="#1a7f37", fontsize=8, ha="center")
# 정문·급수탑·운동장
ax.add_patch(Rectangle((210, 64), 8, 2, fc="#444")); ax.text(220, 65, "正門 (学校坂 끝)", fontsize=7.5)
ax.add_patch(Circle((292, 56), 2.5, fc="#555")); ax.text(287, 60, "給水塔 18m", fontsize=7.5)
ax.add_patch(Rectangle((176, 0), 130, 14, fc="#d8c7a0", ec="#a08a5a", ls="--")); ax.text(240, 6, "운동장 → 지도 밖 남쪽으로 이어짐 (펜스·스탠드 끝만 보임)", ha="center", fontsize=8)
ax.add_patch(Rectangle((290, 18), 14, 30, fc="#cfc5ad", ec="#777")); ax.text(297, 33, "자전거\n2단", ha="center", fontsize=7)
ax.set_xlim(150, 308); ax.set_ylim(0, 76); ax.set_aspect("equal"); ax.grid(alpha=.15)
ax.set_title("학교 평면 — 북쪽 동은 비탈 끝 석축 위(+9), 남쪽 동은 위 단(+12)", fontsize=11)
# ---------------- 메모
nx.axis("off")
txt = """■ 층이 어긋나는 이유
 · 1962년 特別教室棟은 비탈 끝(+9), 1988년 本館은 위 단(+12)
 · 그래서 '特別 3F = 本館 2F', '特別 옥상 = 本館 3F'
   → 구름다리를 건너면 층 번호가 바뀜 (학생들 농담거리)

■ 구름다리 3단 (가운데 中庭 위)
 · 1단: 特別 2F ↔ 本館 1F  지붕 덮인 渡り廊下, 0.4m 경사로
 · 2단: 特別 3F ↔ 本館 2F  실내 구름다리, 창 양쪽, 2단 계단
 · 3단: 特別 옥상 ↔ 本館 3F  노천·철망, 비 오면 물웅덩이
 · + 部室棟 渡り: 학교 밖 골목 위를 건넘(안팎 경계 흐림)

■ 겉모습 (표면을 쪼개는 장치)
 · 남향 교실 창마다 콘크리트 庇(차양) + 얇은 발코니 띠
 · 동 끝마다 튀어나온 계단탑(유리 블록, 층참 창이 엇갈림)
 · 옥상 물탱크·안테나·철망·탑옥(塔屋), 체육관 아치 지붕
 · 特別教室棟 북면: 석축 + 반지하 보일러실 창, 배관이 밖으로
 · 오래된 동은 빗물 얼룩·보수 흔적, 새 동은 타일 외장

■ 실내 (단순하지 않게)
 · 계단참이 다른 동의 층으로 이어지는 꺾인 계단
 · 特別教室棟: 북쪽 실(地学室·暗室·音楽室·図書室), 남쪽 복도
 · 本館: 남쪽 교실, 북쪽 복도(中庭과 구름다리가 보임)
 · 1F 昇降口 → 계단홀(2층까지 뚫림) → 구름다리
 · 반지하 보일러실 → 비탈 쪽 철문 → 마을 골목 (비밀 출구)"""
nx.text(0, 1, txt, va="top", fontsize=9.6, linespacing=1.45)
# ---------------- 단면 (x=200 남북)
ys = np.linspace(0, 95, 300); gz = [ground(200, y) for y in ys]
sx.fill_between(95 - ys, -2, gz, color="#cbbf9e")
def stack(b, label):
    y0, y1 = b["y"]
    for f in range(1, b["n"] + 1):
        z = lv(b, f)
        sx.add_patch(Rectangle((95 - y1, z), y1 - y0, b["fh"], fc="#6f8fbf" if b is HON else "#4f6f9f", ec="w", lw=1))
        sx.text(95 - y1 + 1, z + 1, f"{f}F +{z:g}", fontsize=8, color="w")
    sx.text(95 - (y0 + y1) / 2, lv(b, b["n"]) + b["fh"] + 1, label, ha="center", fontsize=9, weight="bold")
stack(TOKU, "特別教室棟"); stack(HON, "本館")
y0, y1 = TOKU["y"]; sx.add_patch(Rectangle((95 - y1, 5.6), 6, 3.4, fc="#333")); sx.text(95 - y1 + 3, 6.6, "보일러실", ha="center", fontsize=7, color="w")
for i, (n, a, b, c) in enumerate(BRIDGES):
    za, zb = lv(TOKU, a), lv(HON, b)
    sx.plot([95 - 50, 95 - 36], [za, zb], color=["#c0392b", "#e74c3c", "#f1948a"][i], lw=5)
    sx.text(95 - 43, (za + zb) / 2 + 0.7, f"{n}", fontsize=7.5, ha="center", color="#7b241c")
sx.annotate("", xy=(95 - 80, 22), xytext=(95 - 60, lv(TOKU, 3) + 1.5), arrowprops=dict(arrowstyle="->", color="#1a7f37", lw=2, ls="--"))
sx.text(2, 19, "→ 개울·마을 지붕 너머 신사 (지학실 창)", color="#1a7f37", fontsize=8.5)
sx.text(95 - 43, 9.5, "中庭", ha="center", fontsize=8)
sx.set_xlim(0, 95); sx.set_ylim(-2, 30); sx.set_aspect(1.2)
sx.set_xlabel("← 북 (개울·신사)                                   남 (운동장) →    거리(m)", fontsize=9); sx.set_ylabel("높이(m)")
sx.set_title("남북 단면 — 두 동이 3.0~3.4 m 어긋남 → 구름다리마다 층 번호가 달라짐", fontsize=11)
fig.savefig(OUT + "school_v10.png"); print("ok")
