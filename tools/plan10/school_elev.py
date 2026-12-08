"""학교 층별 입면도 + 높이별 평면(층 번호가 어긋나는 것을 한눈에).
    python3 school_elev.py   → docs/design/v10/school_elev_v10.png, school_floors_v10.png, school_v10.json
건물 자리·높이는 zone.py(BLD SCH_*, SCHOOL 노드)와 같게. 방 배치는 여기서 정함(SCHOOL_ROOMS).
"""
import json, math
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Polygon
from geo import ground

plt.rcParams['font.family'] = ['AppleGothic', 'Hiragino Sans']
OUT = "../../docs/design/v10/"

# 건물: x0,x1(동서), y0,y1(남북), 층 바닥 높이 목록, 지붕, 복도 쪽
B = {
    "TOKU": dict(name="特別教室棟 (1962)", x=(178, 240), y=(50, 63), levels={"B1": 5.6, "1F": 9.0, "2F": 12.4, "3F": 15.8}, roof=19.2, col="#4f6f9f", corridor="S"),
    "HON":  dict(name="本館 普通教室棟 (1988)", x=(180, 224), y=(22, 36), levels={"1F": 12.0, "2F": 15.6, "3F": 19.2, "4F": 22.8}, roof=26.4, col="#6f8fbf", corridor="N"),
    "KAN":  dict(name="管理棟", x=(248, 282), y=(50, 62), levels={"1F": 9.0, "2F": 12.4, "3F": 15.8}, roof=19.2, col="#7d93b5", corridor="S"),
    "GYM":  dict(name="体育館", x=(240, 284), y=(18, 36), levels={"1F": 12.0, "2F 観覧席": 16.5}, roof=24.0, col="#8aa0c0", corridor=None, arch=True),
    "BU":   dict(name="部室棟", x=(160, 176), y=(36, 46), levels={"1F": 12.0, "2F": 15.0}, roof=18.0, col="#a07a55", corridor="ext"),
}
# 방: (건물, 층, x0, x1, 이름, 성격) — 성격: room 교실·실 / core 계단·화장실 / open 홀·복도 / dark 암실·기계
R = [
    ("TOKU", "B1", 186, 204, "ボイラー室", "dark"), ("TOKU", "B1", 204, 214, "配管通路", "dark"), ("TOKU", "B1", 214, 226, "旧校史資料倉庫", "dark"),
    ("TOKU", "1F", 178, 182, "西階段", "core"), ("TOKU", "1F", 182, 200, "図書室", "room"), ("TOKU", "1F", 200, 206, "司書室", "room"),
    ("TOKU", "1F", 206, 222, "昇降口 (正門)", "open"), ("TOKU", "1F", 222, 230, "購買", "room"), ("TOKU", "1F", 230, 236, "WC", "core"), ("TOKU", "1F", 236, 240, "東階段", "core"),
    ("TOKU", "2F", 178, 182, "西階段", "core"), ("TOKU", "2F", 182, 196, "音楽室", "room"), ("TOKU", "2F", 196, 201, "渡り① 입구", "open"),
    ("TOKU", "2F", 201, 214, "美術室", "room"), ("TOKU", "2F", 214, 220, "準備室", "room"), ("TOKU", "2F", 220, 236, "家庭科室", "room"), ("TOKU", "2F", 236, 240, "東階段", "core"),
    ("TOKU", "3F", 178, 182, "西階段", "core"), ("TOKU", "3F", 182, 198, "化学室", "room"), ("TOKU", "3F", 198, 204, "準備室", "room"),
    ("TOKU", "3F", 204, 218, "地学室 ★", "star"), ("TOKU", "3F", 218, 224, "暗室", "dark"), ("TOKU", "3F", 224, 236, "標本室", "room"), ("TOKU", "3F", 236, 240, "東階段", "core"),
    ("HON", "1F", 180, 184, "西階段", "core"), ("HON", "1F", 184, 196, "保健室", "room"), ("HON", "1F", 196, 202, "渡り① 출구", "open"),
    ("HON", "1F", 202, 212, "1-1", "room"), ("HON", "1F", 212, 220, "1-2", "room"), ("HON", "1F", 220, 224, "東階段", "core"),
    ("HON", "2F", 180, 184, "西階段", "core"), ("HON", "2F", 184, 194, "1-3", "room"), ("HON", "2F", 194, 202, "渡り② 출구", "open"),
    ("HON", "2F", 202, 212, "2-1", "room"), ("HON", "2F", 212, 220, "2-2", "room"), ("HON", "2F", 220, 224, "東階段", "core"),
    ("HON", "3F", 180, 184, "西階段", "core"), ("HON", "3F", 184, 194, "2-3", "room"), ("HON", "3F", 194, 202, "渡り③ 출구(옥상)", "open"),
    ("HON", "3F", 202, 212, "3-1", "room"), ("HON", "3F", 212, 220, "3-2", "room"), ("HON", "3F", 220, 224, "東階段", "core"),
    ("HON", "4F", 180, 184, "西階段", "core"), ("HON", "4F", 184, 202, "視聴覚室", "room"), ("HON", "4F", 202, 214, "3-3", "room"),
    ("HON", "4F", 214, 220, "空き教室 (신사 정면 창)", "star"), ("HON", "4F", 220, 224, "東階段", "core"),
    ("KAN", "1F", 248, 260, "事務室", "room"), ("KAN", "1F", 260, 270, "校長室", "room"), ("KAN", "1F", 270, 282, "応接室·玄関", "open"),
    ("KAN", "2F", 248, 274, "職員室", "room"), ("KAN", "2F", 274, 282, "印刷室", "room"),
    ("KAN", "3F", 248, 260, "放送室", "star"), ("KAN", "3F", 260, 274, "会議室", "room"), ("KAN", "3F", 274, 282, "進路資料室", "room"),
    ("GYM", "1F", 240, 284, "アリーナ (2층 높이)", "open"), ("GYM", "2F 観覧席", 240, 284, "観覧席·창 (운동장·불꽃 방향)", "star"),
    ("BU", "1F", 160, 176, "部室 6칸 (外階段)", "room"), ("BU", "2F", 160, 176, "写真部·天文部 部室", "star"),
]
# 이음: (이름, 건물a, 층a, 건물b, 층b, x0, x1, 덮개)
LINKS = [("渡り① (지붕 덮인 복도·경사로)", "TOKU", "2F", "HON", "1F", 196, 200, "roof"),
         ("구름다리② (실내)", "TOKU", "3F", "HON", "2F", 197.5, 201.5, "indoor"),
         ("구름다리③ (옥상·철망)", "TOKU", "屋上", "HON", "3F", 199, 203, "open"),
         ("管理棟 연결", "TOKU", "2F", "KAN", "2F", 240, 248, "roof"),
         ("体育館 渡り", "HON", "1F", "GYM", "1F", 224, 240, "roof"),
         ("部室棟 渡り (竹林の石段 위)", "HON", "1F", "BU", "1F", 170, 180, "roof")]
FC = {"room": "#dfe7f2", "core": "#b9c2cf", "open": "#f3ecd8", "dark": "#4a4a4a", "star": "#f7dc6f"}

def lvl(b, f):
    if f == "屋上": return B[b]["roof"]
    return B[b]["levels"][f]
def top_of(b, f):
    ks = list(B[b]["levels"]); i = ks.index(f)
    return B[b]["levels"][ks[i + 1]] if i + 1 < len(ks) else B[b]["roof"]

# ------------------------------------------------------------ 입면도(4면)
VIEWS = [  # (제목, 축: 'x' 또는 'y', 뒤집기, 보는 쪽 면 좌표 함수, 깊이 정렬 키)
    ("북쪽 입면 (마을에서 올려다봄 · 왼쪽 = 서)", "x", False, lambda b: B[b]["y"][1], lambda b: B[b]["y"][1]),
    ("남쪽 입면 (운동장 쪽 · 왼쪽 = 동)", "x", True, lambda b: B[b]["y"][0], lambda b: -B[b]["y"][0]),
    ("동쪽 입면 (역 쪽 · 왼쪽 = 북)", "y", True, lambda b: B[b]["x"][1], lambda b: B[b]["x"][1]),
    ("서쪽 입면 (竹林 쪽 · 왼쪽 = 남)", "y", False, lambda b: B[b]["x"][0], lambda b: -B[b]["x"][0]),
]
def elevation(ax, title, axis, flip, face, depth):
    order = sorted(B, key=depth)            # 먼 것부터 그림 → 가까운 것이 덮음
    H = lambda v: -v if flip else v
    for n, bk in enumerate(order):
        b = B[bk]; u0, u1 = b[axis]; fz = face(bk)
        near = n == len(order) - 1 or depth(bk) >= max(depth(k) for k in B) - 6
        alpha = 1.0 if near else 0.55
        z_base = min(b["levels"].values())
        # 땅(이 면 앞)
        us = [u0 + (u1 - u0) * k / 40 for k in range(41)]
        gz = [ground(u, fz + (1.5 if axis == "x" and not flip else -1.5)) if axis == "x" else ground(fz + (1.5 if not flip else -1.5), u) for u in us]
        # 층 띠
        for f, z in b["levels"].items():
            zt = top_of(bk, f)
            if b.get("arch") and f != "1F": continue
            ax.add_patch(Rectangle((min(H(u0), H(u1)), z), abs(u1 - u0), zt - z, fc=b["col"], ec="#223", lw=0.6, alpha=alpha, zorder=2 + n))
            ax.text(min(H(u0), H(u1)) + 0.4, z + 0.25, f"{bk} {f} +{z:g}", fontsize=6.2, color="w", zorder=20 + n, alpha=alpha)
            # 창: 방마다(긴 면만) — 북/남 면은 방 나눔이 보임
            if axis == "x":
                for (rb, rf, x0, x1, nm, kd) in R:
                    if rb != bk or rf != f: continue
                    ax.plot([H(x0), H(x0)], [z, zt], color="#223", lw=0.4, alpha=alpha, zorder=3 + n)
                    if kd in ("core",): ax.add_patch(Rectangle((min(H(x0), H(x1)) + 0.6, z + 0.6), abs(x1 - x0) - 1.2, zt - z - 1.0, fc="#cfe8ff", ec="none", alpha=alpha * 0.8, zorder=3 + n))   # 계단탑 유리블록
                    elif kd != "dark" and (b["corridor"] != ("N" if not flip else "S") or True):
                        k = max(1, int((x1 - x0) // 3.2))
                        for i in range(k):
                            xa = x0 + (x1 - x0) * (i + 0.15) / k; xb = x0 + (x1 - x0) * (i + 0.85) / k
                            ax.add_patch(Rectangle((min(H(xa), H(xb)), z + 0.9), abs(xb - xa), (zt - z) * 0.5, fc="#e9f2fb", ec="#556", lw=0.3, alpha=alpha, zorder=3 + n))
                    if near: ax.text((H(x0) + H(x1)) / 2, z + (zt - z) * 0.72, nm, fontsize=6.6, ha="center", color="#111" if kd != "dark" else "w", zorder=21 + n,
                                     bbox=dict(fc=FC[kd], ec="none", alpha=0.85, pad=0.4))
            else:
                k = max(1, int(abs(u1 - u0) // 3.2))
                for i in range(k):
                    xa = u0 + (u1 - u0) * (i + 0.2) / k; xb = u0 + (u1 - u0) * (i + 0.8) / k
                    ax.add_patch(Rectangle((min(H(xa), H(xb)), z + 0.9), abs(xb - xa), (zt - z) * 0.5, fc="#e9f2fb", ec="#556", lw=0.3, alpha=alpha, zorder=3 + n))
        if b.get("arch"):
            import numpy as np
            t = np.linspace(0, math.pi, 30); w = abs(u1 - u0)
            xs = [min(H(u0), H(u1)) + w * (1 - math.cos(a)) / 2 for a in t]; zs = [16.5 + (b["roof"] - 16.5) * math.sin(a) for a in t]
            ax.add_patch(Polygon([(min(H(u0), H(u1)), z_base)] + list(zip(xs, zs)) + [(max(H(u0), H(u1)), z_base)], closed=True, fc=b["col"], ec="#223", lw=0.6, alpha=alpha, zorder=2 + n))
            ax.text((H(u0) + H(u1)) / 2, 18, "体育館 아치 지붕 (+24)", ha="center", fontsize=6.5, color="w", zorder=20 + n)
        else:
            # 옥상: 난간·탑옥·물탱크
            ax.add_patch(Rectangle((min(H(u0), H(u1)), b["roof"]), abs(u1 - u0), 1.1, fc="none", ec="#556", lw=0.6, hatch="||", alpha=alpha, zorder=3 + n))
            if bk in ("TOKU", "HON"):
                tx = u0 + 3
                ax.add_patch(Rectangle((min(H(tx), H(tx + 5)), b["roof"]), 5, 3.0, fc=b["col"], ec="#223", lw=0.6, alpha=alpha, zorder=3 + n))
                ax.text((H(tx) + H(tx + 5)) / 2, b["roof"] + 1.2, "塔屋", fontsize=5.5, ha="center", color="w", zorder=20 + n)
                ax.add_patch(Rectangle((min(H(u1 - 9), H(u1 - 5)), b["roof"] + 1.1), 4, 2.4, fc="#9aa4ad", ec="#223", lw=0.5, alpha=alpha, zorder=3 + n))
            ax.text(min(H(u0), H(u1)), b["roof"] + 1.4, f'{b["name"]} 屋上 +{b["roof"]:g}', fontsize=6.5, color="#123", zorder=20 + n, alpha=alpha)
        # 건물 밑 석축 기단(땅이 바닥보다 낮은 곳) — 비탈에 단을 쌓고 앉음
        gmin = min(gz)
        if gmin < z_base - 0.3:
            ax.add_patch(Rectangle((min(H(u0), H(u1)), gmin - 0.5), abs(u1 - u0), z_base - gmin + 0.5, fc="#a89f8c", ec="#5d5548", lw=0.5, hatch="xx", alpha=alpha, zorder=1.8 + n))
            if near: ax.text((H(u0) + H(u1)) / 2, (gmin + z_base) / 2, f"石垣 기단 {z_base - gmin:.1f} m", fontsize=6.5, ha="center", va="center", zorder=21 + n, bbox=dict(fc="w", ec="none", alpha=0.7, pad=0.3))
        # 이 건물 앞 땅이 벽을 덮는 부분(반지하·석축)
        ax.fill_between([H(u) for u in us], [g for g in gz], z_base - 0.01, where=[g > z_base for g in gz], color="#b59e70", alpha=0.95, zorder=2 + n + 0.5, lw=0)
    # 이음(구름다리) — 입면에 보이는 높이로
    for nm, ba, fa, bb, fb, x0, x1, cov in LINKS:
        if axis == "x":
            za, zb = lvl(ba, fa), lvl(bb, fb)
            col = {"roof": "#c0392b", "indoor": "#e74c3c", "open": "#f1948a"}[cov]
            ax.add_patch(Rectangle((min(H(x0), H(x1)), min(za, zb)), abs(x1 - x0), abs(za - zb) + 2.6, fc=col, ec="#7b241c", lw=0.6, alpha=0.9, zorder=1.5))   # 건물 뒤(틈으로만 보임)
    # 맨 앞 땅 단면(이 입면을 보는 사람이 선 곳)
    if axis == "x":
        fy = 66 if not flip else 15; us = [150 + k * 0.5 for k in range(290)]; gz = [ground(u, fy) for u in us]
    else:
        fx = 288 if not flip else 156; us = [10 + k * 0.5 for k in range(120)]; gz = [ground(fx, u) for u in us]
    ax.fill_between([H(u) for u in us], gz, 0, color="#d8c7a0", alpha=0.55, zorder=40, lw=0)
    ax.plot([H(u) for u in us], gz, color="#6b5530", lw=1.2, zorder=41)
    ax.axhline(0, color="#999", lw=0.5)
    ax.set_title(title, fontsize=11); ax.set_aspect("equal"); ax.set_ylim(0, 31); ax.grid(alpha=0.12)
    for z in (5.6, 9.0, 12.0, 12.4, 15.6, 15.8, 19.2, 22.8, 26.4):
        ax.axhline(z, color="#bbb", lw=0.3, ls=":", zorder=1)
    ax.set_ylabel("높이 (m)")

fig, axs = plt.subplots(4, 1, figsize=(22, 25), dpi=100)
for ax, (t, a, fl, f, d) in zip(axs, VIEWS):
    elevation(ax, t, a, fl, f, d)
    if a == "x": ax.set_xlim(-288 if fl else 155, -155 if fl else 288)
    else: ax.set_xlim(-68 if fl else 14, -14 if fl else 68)
axs[0].annotate("地学室 창 (교실에서는 마을 지붕에 가려도 됨)", xy=(211, 17.5), xytext=(150, 28), fontsize=8, color="#1a7f37", arrowprops=dict(arrowstyle="->", color="#1a7f37"))
axs[0].annotate("特別棟 옥상 철망 = 신사 도리이가 보이는 곳", xy=(200, 20.4), xytext=(228, 29), fontsize=8, color="#d81b60", arrowprops=dict(arrowstyle="->", color="#d81b60"))
fig.suptitle("학교 층별 입면도 — 特別棟(+9 기준) 과 本館(+12 기준) 은 층이 3.0~3.4 m 어긋남 → 구름다리를 건너면 층 번호가 바뀜", fontsize=14)
fig.tight_layout(rect=(0, 0, 1, 0.98)); fig.savefig(OUT + "school_elev_v10.png"); print("wrote school_elev_v10.png")

# ------------------------------------------------------------ 높이별 평면(같은 높이 = 같은 판)
BANDS = [("+5.6", 5.6), ("+9.0", 9.0), ("+12.0 / +12.4", 12.2), ("+15.0 ~ +15.8", 15.5), ("+19.2", 19.2), ("+22.8", 22.8), ("+26.4 (本館 옥상)", 26.4)]
fig, axs = plt.subplots(2, 4, figsize=(24, 11), dpi=100)
for ax, (lab, zc) in zip(axs.ravel(), BANDS):
    ax.add_patch(Rectangle((155, 12), 135, 56, fc="#f4efe2", ec="none"))
    for bk, b in B.items():
        x0, x1 = b["x"]; y0, y1 = b["y"]
        hit = [f for f, z in b["levels"].items() if abs(z - zc) <= 0.8]
        roof = abs(b["roof"] - zc) <= 0.8
        if not hit and not roof:
            ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc="none", ec="#bbb", lw=0.6, ls="--")); continue
        if roof and not hit:
            ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc="#e6e6e6", ec="#556", lw=0.8, hatch="//"))
            ax.text((x0 + x1) / 2, (y0 + y1) / 2, f"{bk} 屋上", ha="center", va="center", fontsize=8); continue
        f = hit[0]
        cor = b["corridor"]; cy = (y0, y0 + 2.5) if cor == "S" else (y1 - 2.5, y1) if cor == "N" else None
        ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc=b["col"], ec="#223", lw=0.8, alpha=0.35))
        if cy: ax.add_patch(Rectangle((x0, cy[0]), x1 - x0, cy[1] - cy[0], fc="#f3ecd8", ec="#556", lw=0.4))
        ry = (y0 + 2.5, y1) if cor == "S" else (y0, y1 - 2.5) if cor == "N" else (y0, y1)
        for (rb, rf, a, c, nm, kd) in R:
            if rb != bk or rf != f: continue
            ax.add_patch(Rectangle((a, ry[0]), c - a, ry[1] - ry[0], fc=FC[kd], ec="#223", lw=0.5))
            ax.text((a + c) / 2, (ry[0] + ry[1]) / 2, nm, ha="center", va="center", fontsize=6, rotation=90 if c - a < 7 else 0, color="w" if kd == "dark" else "#111")
        ax.text(x0, y1 + 0.8, f"{bk} {f} (+{b['levels'][f]:g})", fontsize=7.5, weight="bold")
    for nm, ba, fa, bb, fb, x0, x1, cov in LINKS:
        za, zb = lvl(ba, fa), lvl(bb, fb)
        if min(abs(za - zc), abs(zb - zc)) <= 0.8:
            A, Bb = B[ba], B[bb]
            if ba in ("TOKU",) and bb == "HON": r = (x0, Bb["y"][1], x1 - x0, A["y"][0] - Bb["y"][1])
            elif bb == "KAN": r = (A["x"][1], 54, Bb["x"][0] - A["x"][1], 3)
            elif bb == "GYM": r = (A["x"][1], 27, Bb["x"][0] - A["x"][1], 3)
            else: r = (Bb["x"][1], 38, A["x"][0] - Bb["x"][1], 3)
            ax.add_patch(Rectangle(r[:2], r[2], r[3], fc={"roof": "#c0392b", "indoor": "#e74c3c", "open": "#f1948a"}[cov], ec="#7b241c", lw=0.6))
            ax.text(r[0] + r[2] / 2, r[1] + r[3] / 2, f"{nm}\n{ba} {fa} ↔ {bb} {fb}", fontsize=5.5, ha="center", va="center", rotation=90 if r[3] > r[2] else 0)
    ax.set_xlim(155, 290); ax.set_ylim(12, 68); ax.set_aspect("equal"); ax.set_title(f"높이 {lab}", fontsize=11); ax.grid(alpha=0.12)
ax = axs.ravel()[-1]; ax.axis("off")
ax.text(0, 1, """■ 읽는 법
 · 한 판 = 같은 높이(±0.8 m). 같은 판에 있는 층끼리만
   구름다리로 이어짐.
 · 特別棟 3F(+15.8) = 本館 2F(+15.6)
   特別棟 옥상(+19.2) = 本館 3F(+19.2)
 · 점선 = 그 높이에 층이 없음, 빗금 = 옥상

■ 색
 · 노랑 ★ = 이야기 장소(地学室·放送室·部室·
   신사 정면 빈 교실·체육관 관람석)
 · 검정 = 暗室·지하(보일러실·배관·옛 기록창고)
 · 회색 = 계단·화장실 코어, 베이지 = 복도·홀

■ 계단
 · 각 동 동·서 끝 계단탑(유리 블록)
 · 特別棟 B1 ↔ 1F: 東 로비 밑 지하 계단
   → 보일러실 → 배관통로 → 비탈 철문(S6L)""", va="top", fontsize=9.5, linespacing=1.4, transform=ax.transAxes)
fig.suptitle("학교 높이별 평면 — 층 번호보다 '높이'로 이어짐", fontsize=14)
fig.tight_layout(rect=(0, 0, 1, 0.96)); fig.savefig(OUT + "school_floors_v10.png"); print("wrote school_floors_v10.png")
json.dump(dict(buildings=B, rooms=[dict(b=r[0], floor=r[1], x=[r[2], r[3]], name=r[4], kind=r[5]) for r in R],
               links=[dict(name=l[0], a=[l[1], l[2]], b=[l[3], l[4]], x=[l[5], l[6]], cover=l[7]) for l in LINKS]),
          open(OUT + "school_v10.json", "w"), ensure_ascii=False, indent=1, default=str)
