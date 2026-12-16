"""v11 가게 앞면(찻길에 면한 집 1층·앞벽): 네모 상자 + 재질 대신 일본 가게 집 부품으로 짓는다.
사용자 2026-12-13: "있을 법한데 더 예쁜" 동네(Tokyo Storefronts 같은 看板建築·町家), 돌담 만들던 방식(부품마다·모서리·흐트러짐).

종류(집마다 해시로 고정):
  kanban  看板建築 — 앞벽을 처마 위로 올린 평평한 앞판(銅板 녹청·모르타르·타일), 위 코니스 두 줄, 양 끝 기둥, 2층 세로 창 + 창 머리 장식,
          1층 통유리 가게(알루미늄 살) + 셔터 상자 + 양철 차양 + 글 없는 간판 판.
  machiya 町家 — 1층 出格子(나무 세로살) + 格子戸, 一文字 차양(기와 판 두 단), 2층 虫籠窓(낮은 창 + 세로살) 회벽, 밑동 犬矢来(기운 대살), 暖簾.
  showa   昭和 가게 — 내린 셔터(가로 골) + 옆 쪽문, 줄무늬 천 차양, 상자 간판, 2층은 보통 창(그대로 둠).
W = house_dress.LaneWall(통로 높이에선 얕은 겹만 남음 — 깊은 차양은 통로 위 2 m 넘는 곳에만 생김).
"""
import math
import numpy as np

FLOOR = 2.8


def pick(rng, old):
    r = rng.random()
    if old:
        return "machiya" if r < 0.4 else ("kanban" if r < 0.8 else "showa")
    return "kanban" if r < 0.45 else ("showa" if r < 0.8 else "machiya")


def _bars(W, M, mat, u0, u1, z0, z1, o0, o1, step, w=0.035):
    """세로살(格子)."""
    n = max(1, int((u1 - u0) / step))
    for i in range(n + 1):
        u = u0 + (u1 - u0) * i / n
        W.panel(M, mat, u - w / 2, u + w / 2, z0, z1, o0, o1)


def _shopglass(W, M, u0, u1, z0, z1, rng, frame="H_frame"):
    """통유리 가게 문·창: 유리 + 알루미늄 세로살(0.9 m 마다) + 가로 띠(欄間) + 문턱."""
    W.panel(M, "H_glass", u0, u1, z0 + 0.12, z1, 0.0, 0.02)
    W.panel(M, frame, u0, u1, z0, z0 + 0.12, 0.0, 0.08)                     # 문턱·밑 판
    W.panel(M, frame, u0, u1, z1 - 0.05, z1, 0.0, 0.07)                     # 위 틀
    zt = z0 + 2.0
    if zt < z1 - 0.2: W.panel(M, frame, u0, u1, zt - 0.03, zt + 0.03, 0.0, 0.06)      # 欄間 가로 띠
    n = max(2, int(round((u1 - u0) / 0.9)))
    for i in range(n + 1):
        u = u0 + (u1 - u0) * i / n
        W.panel(M, frame, u - 0.025, u + 0.025, z0, z1, 0.0, 0.06)
    # 안쪽 상품 선반 그림자(유리 뒤 어두운 판) — 텅 빈 상자처럼 안 보이게
    W.panel(M, "H_door", u0 + 0.05, u1 - 0.05, z0 + 0.12, z0 + 1.1, -0.35, -0.33)


def _awning(W, M, mat, u0, u1, z, depth, rng, stripe=None):
    """앞으로 기운 차양: 두 단으로 내려가는 판 + 앞 테 + 받침 쇠(두 개)."""
    for k in range(3):
        o0, o1 = depth * k / 3, depth * (k + 1) / 3
        zz = z - 0.09 * k
        if stripe:
            n = max(4, int((u1 - u0) / 0.35))
            for i in range(n):
                W.panel(M, stripe if i % 2 else mat, u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n, zz - 0.04, zz, o0, o1 + 0.01)
        else:
            W.panel(M, mat, u0, u1, zz - 0.04, zz, o0, o1 + 0.01)
    W.panel(M, mat, u0, u1, z - 0.36, z - 0.22, depth - 0.02, depth + 0.01)          # 앞 테(드림)
    for u in (u0 + 0.15, u1 - 0.15):
        W.panel(M, "H_frame", u - 0.015, u + 0.015, z - 0.45, z - 0.05, 0.0, depth * 0.8)   # 받침 쇠


def _sign(W, M, u0, u1, z0, z1, rng):
    W.panel(M, "H_sf_sign", u0, u1, z0, z1, 0.0, 0.1)
    W.panel(M, "H_frame", u0 - 0.03, u1 + 0.03, z1, z1 + 0.04, 0.0, 0.12)
    W.panel(M, "H_frame", u0 - 0.03, u1 + 0.03, z0 - 0.04, z0, 0.0, 0.12)


def kanban(W, M, L, zf, top, rng):
    skin = rng.choice(["H_sf_copper", "H_sf_copper", "H_sf_mortar", "H_sf_tile"])
    zt = top + rng.uniform(0.7, 1.1)                                        # 처마 위로 올린 앞판(지붕을 가림)
    z2 = zf + FLOOR
    # 앞판(2층 이상) + 銅板 이음 줄(一文字葺き)
    W.panel(M, skin, 0.0, L, z2 - 0.1, zt, 0.0, 0.1, back=True)
    if skin == "H_sf_copper":
        for z in np.arange(z2 + 0.25, zt - 0.3, 0.3):
            W.panel(M, skin, 0.05, L - 0.05, z - 0.008, z + 0.008, 0.1, 0.112)
    elif skin == "H_sf_tile":
        for z in np.arange(z2 + 0.1, zt - 0.3, 0.12):
            W.panel(M, "H_sf_mortar", 0.05, L - 0.05, z - 0.004, z + 0.004, 0.1, 0.104)
    # 코니스 두 줄 + 꼭대기 갓
    W.panel(M, "H_sf_mortar", -0.05, L + 0.05, zt - 0.12, zt, 0.0, 0.22)
    W.panel(M, "H_sf_mortar", 0.0, L, zt - 0.28, zt - 0.2, 0.0, 0.17)
    W.panel(M, "H_sf_mortar", -0.03, L + 0.03, z2 - 0.14, z2, 0.0, 0.2)            # 1·2층 사이 띠
    # 양 끝 기둥(pilaster)
    for u in (0.0, L - 0.28):
        W.panel(M, "H_sf_mortar", u, u + 0.28, zf, zt - 0.28, 0.0, 0.16)
    # 2층 세로 창(2~3) + 창 머리 장식(작은 박공 판 → 두 단)
    nw = 3 if L > 4.6 else 2
    for i in range(nw):
        c = 0.28 + (L - 0.56) * (i + 0.5) / nw; ww = 0.62
        zs = z2 + 0.45; zh = min(1.3, zt - 0.6 - zs)
        if zh < 0.6: continue
        W.panel(M, "H_glass", c - ww / 2, c + ww / 2, zs, zs + zh, 0.0, 0.11)
        W.panel(M, "H_frame", c - ww / 2 - 0.05, c + ww / 2 + 0.05, zs - 0.05, zs, 0.0, 0.16)
        for e in (c - ww / 2 - 0.05, c + ww / 2):
            W.panel(M, "H_frame", e, e + 0.05, zs, zs + zh, 0.0, 0.15)
        W.panel(M, "H_frame", c - 0.015, c + 0.015, zs, zs + zh, 0.0, 0.13)
        W.panel(M, "H_sf_mortar", c - ww / 2 - 0.1, c + ww / 2 + 0.1, zs + zh, zs + zh + 0.08, 0.0, 0.2)
        W.panel(M, "H_sf_mortar", c - ww / 2, c + ww / 2, zs + zh + 0.08, zs + zh + 0.16, 0.0, 0.16)
    # 1층 가게
    _shopglass(W, M, 0.3, L - 0.3, zf, z2 - 0.55, rng)
    W.panel(M, "H_sf_shutter", 0.28, L - 0.28, z2 - 0.55, z2 - 0.15, 0.0, 0.22)      # 셔터 상자
    _awning(W, M, "H_sf_awning", 0.25, L - 0.25, z2 - 0.18, 0.85, rng)
    _sign(W, M, 0.5, L - 0.5, z2 + 0.0 + 0.02, z2 + 0.42, rng) if zt - z2 > 2.2 else None


def machiya(W, M, L, zf, top, rng):
    z2 = zf + FLOOR
    # 1층 바탕 판(나무) + 出格子 + 格子戸
    W.panel(M, "H_sf_wood", 0.0, L, zf, z2 - 0.3, 0.0, 0.04, back=True)
    gw = L * rng.uniform(0.5, 0.62); du = 0.25
    W.panel(M, "H_sf_wood", du, du + gw, zf + 0.35, zf + 0.42, 0.0, 0.32)           # 出格子 밑 판
    W.panel(M, "H_sf_wood", du, du + gw, zf + 1.95, zf + 2.02, 0.0, 0.32)           # 위 판
    _bars(W, M, "H_sf_wood", du, du + gw, zf + 0.42, zf + 1.95, 0.27, 0.31, 0.065, 0.03)
    W.panel(M, "H_door", du + 0.03, du + gw - 0.03, zf + 0.42, zf + 1.95, 0.05, 0.07)   # 안쪽 어둠(장지)
    d0 = du + gw + 0.25; d1 = min(L - 0.25, d0 + 1.6)
    if d1 - d0 > 0.9:
        W.panel(M, "H_sf_wood", d0, d1, zf + 1.9, zf + 2.0, 0.0, 0.06)
        _bars(W, M, "H_sf_wood", d0, d1, zf + 0.05, zf + 1.9, 0.02, 0.05, 0.1, 0.03)  # 格子戸
        W.panel(M, "H_door", d0, d1, zf + 0.05, zf + 1.9, 0.0, 0.015)
        W.panel(M, "H_sf_noren", d0 + 0.08, d1 - 0.08, zf + 1.35, zf + 1.95, 0.08, 0.09)  # 暖簾
        for k in range(1, 3):
            u = d0 + 0.08 + (d1 - d0 - 0.16) * k / 3
            W.panel(M, "H_sf_wood", u - 0.01, u + 0.01, zf + 1.35, zf + 1.95, 0.085, 0.095)  # 暖簾 갈래 틈
        W.panel(M, "H_frame", d0 + 0.02, d1 - 0.02, zf + 1.96, zf + 1.99, 0.06, 0.12)   # 暖簾 막대
    # 犬矢来(밑동 기운 대살): 세 단으로 바깥으로 벌어짐
    for k in range(3):
        W.panel(M, "H_sf_wood", 0.05, du + gw, zf + 0.1 + 0.08 * k, zf + 0.18 + 0.08 * k, 0.34 - 0.08 * k, 0.37 - 0.08 * k)
    _bars(W, M, "H_sf_wood", 0.05, du + gw, zf - 0.05, zf + 0.1, 0.35, 0.39, 0.05, 0.02)
    # 一文字 차양(기와 판 두 단)
    W.panel(M, "H_roof_kawara_a", -0.05, L + 0.05, z2 - 0.32, z2 - 0.24, 0.0, 0.45)
    W.panel(M, "H_roof_kawara_a", -0.05, L + 0.05, z2 - 0.4, z2 - 0.32, 0.4, 0.75)
    W.panel(M, "H_frame", -0.05, L + 0.05, z2 - 0.46, z2 - 0.4, 0.68, 0.76)
    # 2층 회벽 + 虫籠窓
    if top > z2 + 1.0:
        W.panel(M, "H_sf_mortar", 0.0, L, z2 - 0.24, top, 0.0, 0.03, back=True)
        nw = 2 if L > 3.6 else 1
        for i in range(nw):
            c = L * (i + 0.5) / nw; ww = min(1.1, L / nw - 0.5)
            zs = z2 + 0.35; zh = min(0.55, top - zs - 0.25)
            if zh < 0.3: continue
            W.panel(M, "H_door", c - ww / 2, c + ww / 2, zs, zs + zh, 0.0, 0.035)
            _bars(W, M, "H_sf_mortar", c - ww / 2, c + ww / 2, zs, zs + zh, 0.03, 0.07, 0.09, 0.045)
            W.panel(M, "H_sf_mortar", c - ww / 2 - 0.06, c + ww / 2 + 0.06, zs - 0.06, zs, 0.0, 0.08)


def showa(W, M, L, zf, top, rng):
    z2 = zf + FLOOR
    s1 = L - 1.1 if L > 3.0 else L - 0.3
    # 내린 셔터: 가로 골
    W.panel(M, "H_sf_shutter", 0.2, s1, zf, z2 - 0.55, 0.0, 0.03)
    for z in np.arange(zf + 0.08, z2 - 0.6, 0.09):
        W.panel(M, "H_frame", 0.2, s1, z, z + 0.018, 0.03, 0.05)                    # 셔터 골(어두운 줄)
    W.panel(M, "H_sf_shutter", 0.15, s1 + 0.05, z2 - 0.55, z2 - 0.2, 0.0, 0.24)        # 셔터 상자
    for u in (0.15, s1):
        W.panel(M, "H_frame", u, u + 0.05, zf, z2 - 0.55, 0.0, 0.06)               # 레일
    W.panel(M, "H_sf_shutter", 0.2, s1, zf, zf + 0.03, 0.0, 0.06)
    # 옆 쪽문(여닫이 + 작은 유리)
    if L > 3.0:
        W.panel(M, "H_door", s1 + 0.2, L - 0.2, zf, zf + 2.0, 0.0, 0.04)
        W.panel(M, "H_glass_frost", s1 + 0.32, L - 0.32, zf + 1.2, zf + 1.8, 0.04, 0.05)
        W.panel(M, "H_frame", s1 + 0.15, L - 0.15, zf + 2.0, zf + 2.06, 0.0, 0.07)
    # 줄무늬 천 차양 + 상자 간판(옆으로 튀어나온 돌출 간판)
    _awning(W, M, "H_sf_sign", 0.1, L - 0.1, z2 - 0.15, 0.95, rng, stripe="H_sf_stripe")
    if top > z2 + 1.4:
        u = L - 0.25
        W.panel(M, "H_frame", u - 0.02, u + 0.02, z2 + 0.3, z2 + 1.5, 0.0, 0.12)
        W.panel(M, "H_sf_sign", u - 0.06, u + 0.06, z2 + 0.35, z2 + 1.45, 0.12, 0.62)


class _Off:
    """벽 한 토막(u0 부터)만 쓰는 창구 — 긴 벽은 가게 여러 칸(長屋 가게)으로 나눔."""
    def __init__(s, W, u0): s.W, s.u0 = W, u0
    def panel(s, m, mat, w0, w1, z0, z1, o0, o1, back=False):
        return s.W.panel(m, mat, w0 + s.u0, w1 + s.u0, z0, z1, o0, o1, back)


def build(kind, W, M, L, zf, top, rng):
    f = {"kanban": kanban, "machiya": machiya, "showa": showa}
    n = max(1, int(round(L / 4.8))) if L > 6.5 else 1
    kinds = [kind] + [rng.choice(["kanban", "machiya", "showa"]) for _ in range(n - 1)]
    for i in range(n):
        u0 = L * i / n; Lk = L / n
        f[kinds[i]](_Off(W, u0) if n > 1 else W, M, Lk, zf, top, rng)
        if n > 1 and i > 0: W.panel(M, "H_sf_mortar", u0 - 0.06, u0 + 0.06, zf, top, 0.0, 0.2)     # 칸 사이 벽 기둥
