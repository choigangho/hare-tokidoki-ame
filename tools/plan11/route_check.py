"""동선 선 밑·위 검사(빈 곳·막힘): routes_view.py 가 쓴 route_lines.json 의 모든 동선 선을 0.25 m 마다 걸으며
 아래로 수직 광선 → 걷는 면(땅·길·계단·단·이야기 건물)이 선 높이 ± 안에 있나, 위로 → 머리 높이 안에 물체가 있나.
python3 route_check.py GLB폴더 [route_lines.json]
 구멍 = 선 밑 (선 높이 + 0.5) 아래로 아무 면도 없음(뚫림) · 꺼짐 = 가장 가까운 면이 선보다 0.6 m 넘게 낮음(단이 뜸·틈)
 솟음 = 면이 선보다 0.45 m 넘게 높음(묻힘) · 막힘 = 면 + 0.3 ~ + 1.9 m 사이에 무엇이든(집·벽·지붕·난간)
"""
import sys, os, json
import numpy as np
import trimesh

WALK = ["SM_Terrain", "SM_Paths", "SM_Story", "SM_Buildings"]
SOLID = ["SM_Houses", "SM_Walls", "SM_Story", "SM_Buildings"]


def load(G, names, skip_mats=()):
    T = []
    for n in names:
        f = os.path.join(G, n + ".glb")
        if not os.path.exists(f): continue
        sc = trimesh.load(f)
        for name, g in sc.geometry.items():
            mat = getattr(getattr(g.visual, "material", None), "name", "") or name
            if any(mat.startswith(k) for k in skip_mats): continue
            tr = g.triangles.copy(); tr = tr[:, :, [0, 2, 1]]; tr[:, :, 1] *= -1     # (x, z, −y) → (x, y, z)
            T.append(tr)
    return np.concatenate(T) if T else np.zeros((0, 3, 3))


class Grid:
    def __init__(s, tr, cell=2.0):
        s.tr = tr; s.c = cell; s.b = {}
        lo = np.floor(tr[:, :, :2].min(1) / cell).astype(int); hi = np.floor(tr[:, :, :2].max(1) / cell).astype(int)
        for i in range(len(tr)):
            if (hi[i] - lo[i]).max() > 60: continue                      # 아주 큰 판(바다·바깥 땅)은 빼도 됨: 플레이 범위 밖
            for x in range(lo[i, 0], hi[i, 0] + 1):
                for y in range(lo[i, 1], hi[i, 1] + 1): s.b.setdefault((x, y), []).append(i)
        s.b = {k: np.asarray(v) for k, v in s.b.items()}

    def zs(s, x, y):
        """(x, y) 를 지나는 수직선이 만나는 모든 삼각형 높이."""
        k = (int(np.floor(x / s.c)), int(np.floor(y / s.c)))
        if k not in s.b: return np.zeros(0)
        t = s.tr[s.b[k]]; a, b, c = t[:, 0], t[:, 1], t[:, 2]
        v0 = b[:, :2] - a[:, :2]; v1 = c[:, :2] - a[:, :2]; v2 = np.array([x, y]) - a[:, :2]
        den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]; ok = np.abs(den) > 1e-12; den = np.where(ok, den, 1)
        u = (v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / den; w = (v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / den
        m = ok & (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
        return (a[m, 2] + u[m] * (b[m, 2] - a[m, 2]) + w[m] * (c[m, 2] - a[m, 2]))


def main():
    G = sys.argv[1]; LJ = sys.argv[2] if len(sys.argv) > 2 else os.path.join(G, "route_lines.json")
    lines = json.load(open(LJ))
    W = Grid(load(G, WALK, skip_mats=("BG_",)))
    S = Grid(load(G, SOLID, skip_mats=("H_win", "H_glass")))
    bad = {"구멍": [], "꺼짐": [], "솟음": [], "막힘": []}; n = 0
    for L in lines:
        if L["kind"] == "RT_end": continue
        P = np.asarray(L["pts"], float); seg = np.hypot(*np.diff(P[:, :2], axis=0).T); s = np.r_[0, np.cumsum(seg)]
        if s[-1] < 1e-6: continue
        tmax = s[-1] - (0.5 if L["kind"] == "RT_door" else 0.0)           # 문 선 끝 0.5 m 는 문틀·벽 안
        stair = L["kind"] in ("RT_stair", "RT_story") or (L["kind"] == "RT_door" and len(P) > 2)
        tol_up, tol_dn = (0.45, 0.6) if not stair else (0.55, 0.75)       # 계단 선은 매끈한 비탈, 단은 계단 모양
        for t in np.arange(0.0, tmax + 1e-6, 0.25):
            x, y, z = (np.interp(t, s, P[:, k]) for k in range(3))
            if not (-39.0 < x < 379.0 and -39.0 < y < 339.0): continue       # 실측 땅 상자 밖은 make_world11 이 길을 잘라 냄
            n += 1
            zz = W.zs(x, y); here = dict(kind=L["kind"], x=round(x, 2), y=round(y, 2), z=round(z, 2))
            below = zz[zz <= z + 0.5]
            if len(zz) == 0 or (len(below) == 0 and zz.min() > z + tol_up + 0.5): bad["구멍" if len(zz) == 0 else "솟음"].append(here); continue
            zf = below.max() if len(below) else zz.min()
            if zf < z - tol_dn: bad["꺼짐"].append(dict(here, dz=round(zf - z, 2))); continue
            if zf > z + tol_up: bad["솟음"].append(dict(here, dz=round(zf - z, 2))); continue
            zo = S.zs(x, y); zo = np.r_[zo, zz]
            if np.any((zo > zf + 0.3) & (zo < zf + 1.9)): bad["막힘"].append(dict(here, zf=round(zf, 2), hit=round(float(zo[(zo > zf + 0.3) & (zo < zf + 1.9)].min() - zf), 2)))
    out = os.path.join(G, "route_check.json"); json.dump(bad, open(out, "w"), ensure_ascii=False)
    from collections import Counter
    print("[route_check] 점", n, {k: len(v) for k, v in bad.items()})
    for k, v in bad.items():
        if v: print(" ", k, dict(Counter(q["kind"] for q in v)), v[:4])


if __name__ == "__main__": main()
