# 지형 골격 개념 스케치 (v9 사전 설계용): 단구를 개석곡(谷戸) 2개가 자름 → 舌状台地
import sys, numpy as np, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
plt.rcParams["font.family"] = ["Hiragino Sans", "AppleGothic"]
x = np.linspace(-160, 160, 641); z = np.linspace(-200, 160, 721); X, Z = np.meshgrid(x, z)
def step(d, w): return 0.5 * (1 + np.tanh(d / w))
s1 = -70 + 5 * np.sin((X + 30) / 50); s2 = 60 + 8 * np.sin((X - 10) / 60)
H = 0.6 + 7.0 * step(Z - s1, 3) + 12.0 * step(Z - s2, 9) + 0.012 * (Z + 200)
def valley(x0, head_z, width, depth_fn, meander):
    cx = x0 + meander * np.sin((Z - head_z) / 45)
    d = np.abs(X - cx) / width
    prof = np.clip(1 - d ** 2, 0, 1)
    along = np.clip((head_z - Z) / 40, 0, 1)
    return prof * along
V1 = valley(-70, 120, 22, None, 9)     # 西の谷(谷戸): 湧水, 田 → 谷の下町
V2 = valley(55, 95, 16, None, -6)      # 東の谷(小さい谷): 学校 앞 谷
Hbase = H.copy()
H = H - V1 * np.clip(H - 1.2, 0, None) * 0.92 - V2 * np.clip(H - 8.0, 0, None) * 0.85
fig, ax = plt.subplots(figsize=(9, 10))
cs = ax.contourf(X, Z, H, levels=np.arange(0, 26, 1.5), cmap="Greys")
ax.contour(X, Z, H, levels=np.arange(0, 26, 1.5), colors="k", linewidths=0.3)
ax.axhspan(-200, -175, color="#cdd5da"); ax.text(0, -188, "川", ha="center")
ax.plot(x, -82 + 0 * x, "k--", lw=1.2); ax.text(120, -78, "鉄道(谷は築堤+ガード)", fontsize=8)
T = dict(fontsize=9, ha="center", bbox=dict(fc="w", ec="none", alpha=0.75))
ax.text(-70, 40, "西の谷(谷戸)\n湧水・旧田→谷の下町", **T)
ax.text(55, 30, "東の谷\n学校前の坂・石段", **T)
ax.text(-5, 0, "舌状台地\n尾根道=宿場", **T)
ax.text(-5, -55, "台地の突端=寺社", **T)
ax.text(-140, 0, "西の台地(屋敷・畑)", **T)
ax.text(120, 0, "東の台地\n(駅前→)", **T)
ax.text(50, 125, "学校(谷頭の上)\n運動場は背景", **T)
ax.plot([-5, -5, -10, -5], [-60, 0, 40, 90], color="#c33", lw=2.5); ax.text(2, 75, "尾根道", color="#c33", fontsize=8)
ax.set_aspect("equal"); ax.set_title("v9 지형 골격 개념: 띠 3단 → 谷 2개가 자른 단구 (등고선 1.5 m)")
plt.colorbar(cs, ax=ax, shrink=0.6, label="높이 m")
plt.savefig(sys.argv[1], dpi=110, bbox_inches="tight")
