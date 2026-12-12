"""1층(땅) 1-B·1-C: 조성(造成) 목록 + 놓기 담당(땅 몫).

조성 한 건(Op) = 평평하게(또는 일정 기울기로) 만든 땅 한 덩어리:
  id, kind, 모양(다각형 poly 또는 중심선 line + 반폭 hw), 높이(z 또는 선의 점마다 z), 가장자리 처리 edges,
  주인 owner(어느 층·누가 넣었나).
가장자리 처리(일본 택지 조성 감각, 宅地造成 "がけ" = 30° 넘는 땅 → 원칙적으로 옹벽):
  - 높이 차 0.35 m 안: 이어짐(blend) — 法面 폭이 짧아 그냥 비탈로 녹음
  - 그 밖: 法面(29°, 1:1.8) 이 들어갈 자리가 있으면 法面, 5 m 넘는 法面은 높이 5 m 마다 小段(폭 1 m)
  - 法面이 다른 조성 건을 침범하거나, max_band 를 넘거나, edges="wall" 이면 → 옹벽 줄(벽 밖 땅은 자연 그대로)
놓기 담당(apply): 서로 다른 높이의 조성 건이 겹치면 뒤에 온 건을 거절(이유와 함께). 남의 땅을 몰래 덮어쓰지 않음.
결과: H(높이), label(칸 이름표), walls(옹벽 줄 칸 목록), rejected.
"""
import numpy as np
from matplotlib.path import Path
from scipy import ndimage

S = 0.5
RATIO = 1 / 1.8          # 法面 기울기(높이/거리) = 약 29°
BERM_H, BERM_W = 5.0, 1.0
BLEND_DZ = 0.35
# 칸 이름표
NAT, FLAT, CUT, FILL, WALL_HI, WALL_LO, BERM = 0, 1, 2, 3, 4, 5, 6
LABELS = {NAT: "자연", FLAT: "판", CUT: "法面(깎음)", FILL: "法面(쌓음)", WALL_HI: "옹벽 위", WALL_LO: "옹벽 아래", BERM: "小段"}


class Op:
    def __init__(s, id, kind, poly=None, line=None, hw=None, z=None, edges="auto", max_band=8.0, owner="1-B", note="",
                 cut=1 / 1.8, fill=1 / 1.8, yield_to=(), yield_dz=0.5, yield_frac=0.1):
        """cut·fill = 法面 기울기(높이/거리). 택지·학교 = 1:1.8(29°, がけ 아님), 선로·신사 숲 깎기 = 1:1.1(42°), 선로 쌓기 = 1:1.5."""
        s.id, s.kind, s.poly, s.line, s.hw, s.z, s.edges, s.max_band, s.owner, s.note = id, kind, poly, line, hw, z, edges, max_band, owner, note
        s.cut, s.fill = cut, fill
        # 만나는 자리 규칙: yield_to 종류의 먼저 놓인 건과 겹치면, 겹친 칸만 비켜 줌(잘림) — 단
        # 높이 차 ≤ yield_dz(길끼리 만나는 끝) 또는 겹친 넓이 ≤ 제 넓이의 yield_frac(집 단 모서리가 길 띠에 닿음).
        # 그 밖은 거절(진짜 충돌).
        s.yield_to, s.yield_dz, s.yield_frac = tuple(yield_to), yield_dz, yield_frac


def _poly_mask(L, poly):
    P = np.asarray(poly, float)
    return Path(P).contains_points(np.stack([L.GX.ravel(), L.GY.ravel()], 1)).reshape(L.GX.shape)


def _line_field(L, line, hw):
    """중심선 띠 안 칸 + 칸마다 선 높이."""
    P = np.asarray(line, float)
    best = np.full(L.GX.shape, np.inf); zf = np.zeros(L.GX.shape)
    for a, b in zip(P, P[1:]):
        d = b[:2] - a[:2]; L2 = max(float(d @ d), 1e-9)
        t = np.clip(((L.GX - a[0]) * d[0] + (L.GY - a[1]) * d[1]) / L2, 0, 1)
        dist = np.hypot(L.GX - a[0] - t * d[0], L.GY - a[1] - t * d[1])
        m = dist < best; best[m] = dist[m]; zf[m] = (a[2] + t * (b[2] - a[2]))[m]
    return best <= hw, zf


def footprint(L, op):
    if op.poly is not None:
        return _poly_mask(L, op.poly), np.full(L.GX.shape, float(op.z))
    return _line_field(L, op.line, op.hw)


def apply(L, ops):
    """L.H(자연 땅) 위에 조성 목록을 놓음. L.H 를 바꾸고 L.label·L.owner·L.walls·L.rejected 를 채움."""
    Hn = L.H.copy()
    ny, nx = Hn.shape
    owner = np.full((ny, nx), -1, np.int16); zop = np.full((ny, nx), np.nan)
    rejected, placed, yielded = [], [], []
    keeps, warns = [], []                                         # 비움 자리(keepout): 땅을 안 바꾸고, blocks 종류는 거절·clip 종류는 그 칸만 잘라 냄
    for k, op in enumerate(ops):                       # 1) 놓기: 겹침 검사
        m, zf = footprint(L, op)
        if op.kind == "keepout":
            keeps.append((m, op)); continue
        bad_keep = None
        for km, ko in keeps:
            if op.kind in getattr(ko, "warn", ()) and (m & km).sum() > 4: warns.append(dict(id=op.id, keep=ko.id, note=ko.note, z=op.z))
            if op.kind in getattr(ko, "clip", ()): m = m & ~km
            elif op.kind in getattr(ko, "blocks", ()) and (m & km).sum() > 4: bad_keep = ko; break
        if bad_keep is not None:
            rejected.append(dict(id=op.id, why=f"비움 자리 침범: {bad_keep.id} ({bad_keep.note})")); continue
        clash = m & (owner >= 0) & (np.abs(zop - zf) > 0.02)
        if clash.sum() > 4 and op.yield_to:
            ks = np.unique(owner[clash])
            if all(ops[i].kind in op.yield_to or ops[i].owner == op.owner and "path" in op.yield_to and ops[i].kind not in ("house", "building") for i in ks):
                dzmax = float(np.abs(zop - zf)[clash].max()); frac = clash.sum() / max(m.sum(), 1)
                if dzmax <= op.yield_dz or frac <= op.yield_frac:
                    yielded.append(dict(id=op.id, to=sorted({ops[i].id for i in ks}), m2=round(float(clash.sum() * S * S), 1),
                                        dz=round(dzmax, 2), how="높이 차 작음(끝 맞닿음)" if dzmax <= op.yield_dz else "모서리만 닿음(잘림)"))
                    m = m & ~clash; clash = clash & False
        if clash.sum() > 4:
            others = sorted({ops[i].id for i in np.unique(owner[clash])})
            rejected.append(dict(id=op.id, why=f"높이 다른 조성 건과 겹침: {', '.join(others)} ({clash.sum() * S * S:.0f} m²)"))
            continue
        new = m & (owner < 0)
        owner[new] = k; zop[new] = zf[new]; placed.append(k)
    inside = owner >= 0
    # 2) 가장 가까운 조성 칸(밖 칸마다)
    dist, (ji, ii) = ndimage.distance_transform_edt(~inside, sampling=S, return_indices=True)
    near_k = owner[ji, ii]; near_z = zop[ji, ii]
    rc = np.array([ops[k].cut for k in range(len(ops))] + [RATIO]); rf = np.array([ops[k].fill for k in range(len(ops))] + [RATIO])
    Rcut = rc[np.where(near_k >= 0, near_k, -1)]; Rfill = rf[np.where(near_k >= 0, near_k, -1)]
    # 3) 가장자리 칸마다 처리 정하기: 바깥 이웃 자연 높이 차 → 法面 폭 → 자리 있나
    edge = inside & ~ndimage.binary_erosion(inside, iterations=1, border_value=1)
    walls = np.zeros((ny, nx), bool)
    out_ring = ndimage.binary_dilation(inside, iterations=1) & ~inside
    # 바깥 고리 칸의 높이 차 = 법면 폭
    dz_ring = np.where(out_ring, near_z - Hn, 0.0)
    Rr = np.where(dz_ring < 0, Rcut, Rfill)          # 판이 낮음 = 깎음
    band_need = np.abs(dz_ring) / Rr + (np.floor(np.abs(dz_ring) / BERM_H) * BERM_W)
    # 法面 띠가 다른 조성 건과 만나는지: 다른 주인 칸까지 거리
    wall_ring = np.zeros((ny, nx), bool)
    for k in placed:
        op = ops[k]
        mk = owner == k
        ring_k = out_ring & (near_k == k)
        if not ring_k.any(): continue
        if op.edges == "wall":
            wall_ring |= ring_k; continue
        if op.edges == "slope": continue
        other = inside & ~mk
        d_other = ndimage.distance_transform_edt(~other, sampling=S) if other.any() else np.full((ny, nx), np.inf)
        need = band_need * ring_k
        too_far = need > op.max_band
        hits = need + 0.5 > d_other
        wall_ring |= ring_k & (np.abs(dz_ring) > BLEND_DZ) & (too_far | hits)
    # 옹벽 고리를 조금 부풀려(1칸) 끊긴 점을 이음 — 옹벽 줄은 선으로 이어져야 함
    wall_ring = ndimage.binary_closing(wall_ring, iterations=1) & out_ring
    # R16 최소 길이(사용자 12-11 "짧게 끊긴 담" 지적): 3 m(6칸) 안 되는 옹벽 토막은 法面 폭이 그 건 한도의 2배 안이면 法面으로
    lab_, nlab_ = ndimage.label(wall_ring, structure=np.ones((3, 3)))
    if nlab_:
        sizes = ndimage.sum(wall_ring, lab_, index=np.arange(1, nlab_ + 1))
        mb = np.array([ops[k].max_band for k in range(len(ops))] + [8.0])[np.where(near_k >= 0, near_k, -1)]
        for li, sz in enumerate(sizes, start=1):
            if sz >= 6: continue
            cm = lab_ == li
            if (band_need[cm] <= 2 * mb[cm]).all(): wall_ring[cm] = False
    # 4) 法面: 옹벽 아닌 쪽 바깥 칸에 法面 면을 깔고(깎음·쌓음), 옹벽 쪽은 자연 그대로
    #    밖 칸이 어느 고리 칸에서 왔는지 = 가장 가까운 '고리' 칸
    ring_any = out_ring
    d_r, (rj, ri) = ndimage.distance_transform_edt(~ring_any, sampling=S, return_indices=True)
    from_wall = wall_ring[rj, ri]
    dd = dist  # 조성 칸까지 거리
    def _drop(R):
        """法面 높이: 5 m 오를 때마다 폭 1 m 小段(평평) — 톱니 없이 오르기만 함."""
        P = BERM_H / R + BERM_W; d0 = np.maximum(dd, 0)
        n = np.floor(d0 / P); r = d0 - n * P
        return n * BERM_H + np.minimum(r * R, BERM_H), n
    up_d, b_up = _drop(Rcut); dn_d, b_dn = _drop(Rfill)
    H = Hn.copy(); label = np.full((ny, nx), NAT, np.int8)
    up = near_z + up_d; dn = near_z - dn_d
    outside = ~inside & ~from_wall & np.isfinite(near_z)
    cutm = outside & (Hn > up); H[cutm] = up[cutm]; label[cutm] = CUT
    fillm = outside & (Hn < dn); H[fillm] = dn[fillm]; label[fillm] = FILL
    # 小段 칸 표시(높이 5 m 경계 근처)
    def _on_berm(R):
        P = BERM_H / R + BERM_W; r = np.maximum(dd, 0) % P
        return r > BERM_H / R
    bm = (cutm & _on_berm(Rcut)) | (fillm & _on_berm(Rfill))
    label[bm] = BERM
    H[inside] = zop[inside]; label[inside] = FLAT
    # 옹벽: 판 쪽 가장자리 칸·바깥 칸 표시(높은 쪽 / 낮은 쪽)
    hi_in = (H > Hn) ; wr = wall_ring
    label[wr & (Hn > near_z)] = WALL_HI; label[wr & (Hn <= near_z)] = WALL_LO
    # 5) 판끼리 맞닿은 단차(예: 학교 위 단 12 ↔ 앞 단 9) = 옹벽(높은 판 쪽 가장자리 칸)
    inter = np.zeros((ny, nx), bool)
    for dj, di in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        o2 = np.roll(np.roll(owner, dj, 0), di, 1); z2 = np.roll(np.roll(zop, dj, 0), di, 1)
        inter |= inside & (o2 >= 0) & (o2 != owner) & (zop - z2 > BLEND_DZ)
    # 6) 옹벽 끝 날개벽(袖壁): 옹벽 쪽 자연 땅과 法面이 만나는 칸에 높이 차가 생기면 그 선도 벽
    wing = np.zeros((ny, nx), bool)
    for dj, di in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        fw2 = np.roll(np.roll(from_wall, dj, 0), di, 1); H2 = np.roll(np.roll(H, dj, 0), di, 1)
        wing |= ~inside & from_wall & ~fw2 & (np.abs(H - H2) > BLEND_DZ)
    walls_all = wall_ring | inter | wing
    label[inter] = WALL_HI; label[wing & (label == NAT)] = WALL_HI
    L.wall_parts = dict(edge=int(wall_ring.sum()), between=int(inter.sum()), wing=int(wing.sum()))
    L.H, L.label, L.owner, L.walls, L.rejected, L.ops = H, label, owner, walls_all, rejected, ops
    L.yielded = yielded; L.zop = zop; L.keep_warns = warns
    L.Hnat = Hn
    return L


def wall_length(L):
    """옹벽 고리 칸 → 대략 길이(m)."""
    return float(L.walls.sum() * S)
