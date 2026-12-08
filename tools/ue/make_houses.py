"""world_v10.json 의 일반 집(LOT) → 일본 주택 메시 SM_Houses.glb (부품 조합, 결정적).

    python3 tools/ue/make_houses.py [world.json] [출력 폴더]

한 채 = 집 자리 사각형(poly) + 층수(floors) + 접근 길(access) 로부터:
  기초(콘크리트) → 층마다 벽(2.8 m) → 층 띠 → 지붕(박공·우진각·외쪽·평지붕+난간)
  길 쪽(앞면): 현관문 + 차양(庇), 2층 이상은 절반쯤 베란다 + 큰 창
  창: 알루미늄 틀 + 유리, 옛 집은 덧문 집(戸袋). 옆면 일부에 실외기.
같은 id → 같은 모양(id 해시로 씨앗). 재질 이름(H_*)은 ue_dress.py 가 Fab 재질로 바꿈.
좌표: 집 로컬 (u 앞면 따라, v 안쪽, z 위) → 설계 (x, y, z).
"""
import sys, os, json, math, zlib, random
import numpy as np

H = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(H))
sys.path.insert(0, H)
from glb import Mesh, write_glb, hexc

WJ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs/design/v10/world_v10.json")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "ue/Asagiri/Import")
D = json.load(open(WJ))
PATHS = {p["id"]: np.asarray(p["pts"], float)[:, :2] for p in D["paths"]}
ALLPTS = np.concatenate(list(PATHS.values()))

FLOOR_H = 2.8          # 층 높이
BASE_H = 0.45          # 기초 위 1층 바닥
EAVE = 0.45            # 처마 내밀기
GABLE_OV = 0.3         # 박공 쪽 내밀기
ROOF_T = 0.12          # 지붕 두께

COLORS = {
    "H_wall_mortar": "#d8d2c4", "H_wall_siding_a": "#b9bcb8", "H_wall_siding_b": "#cbb99a", "H_wall_wood": "#6a5440",
    "H_found": "#8f8c86", "H_trim": "#5d5a55", "H_roof_kawara": "#4a5058", "H_roof_metal_brown": "#6b4a3a",
    "H_roof_metal_blue": "#3f5a6e", "H_roof_slate": "#3b3d40", "H_soffit": "#cfc8b8", "H_glass": "#2a3238",
    "H_frame": "#a7a9a8", "H_door": "#5b4636", "H_canopy": "#8a8d8f", "H_shutter": "#7d7b72", "H_rail": "#9da1a3",
    "H_ac": "#e4e2dc", "H_parapet": "#9c9890",
}


class Frame:
    """집 로컬 좌표: 원점 = 앞면 시작 모서리, u = 앞면 방향, v = 안쪽(깊이), z = 절대 높이."""
    def __init__(s, o, u, v): s.o, s.u, s.v = np.asarray(o, float), np.asarray(u, float), np.asarray(v, float)
    def P(s, u, v, z): x, y = s.o + u * s.u + v * s.v; return (float(x), float(y), float(z))
    def dirw(s, du, dv, dz):        # 로컬 방향 → 설계 방향
        x, y = du * s.u + dv * s.v; return np.array([x, y, dz])


def quad_out(m, mat, a, b, c, d, out):
    """a b c d 사각형을 out 방향이 앞면이 되게 넣음."""
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: a, b, c, d = d, c, b, a
    m.quad(mat, a, b, c, d)

def tri_out(m, mat, a, b, c, out):
    n = np.cross(np.subtract(b, a), np.subtract(c, a))
    if np.dot(n, out) < 0: b, c = c, b
    m.tri(mat, a, b, c)

def lbox(m, F, mat, u0, u1, v0, v1, z0, z1, faces="all"):
    """로컬 축 정렬 상자. faces 로 안 보이는 면 생략 가능(예: 벽에 붙은 뒷면)."""
    P = F.P
    sides = {
        "-v": ([P(u0, v0, z0), P(u1, v0, z0), P(u1, v0, z1), P(u0, v0, z1)], F.dirw(0, -1, 0)),
        "+v": ([P(u0, v1, z0), P(u1, v1, z0), P(u1, v1, z1), P(u0, v1, z1)], F.dirw(0, 1, 0)),
        "-u": ([P(u0, v0, z0), P(u0, v1, z0), P(u0, v1, z1), P(u0, v0, z1)], F.dirw(-1, 0, 0)),
        "+u": ([P(u1, v0, z0), P(u1, v1, z0), P(u1, v1, z1), P(u1, v0, z1)], F.dirw(1, 0, 0)),
        "+z": ([P(u0, v0, z1), P(u1, v0, z1), P(u1, v1, z1), P(u0, v1, z1)], np.array([0, 0, 1.0])),
        "-z": ([P(u0, v0, z0), P(u1, v0, z0), P(u1, v1, z0), P(u0, v1, z0)], np.array([0, 0, -1.0])),
    }
    for k, (q, out) in sides.items():
        if faces != "all" and k not in faces: continue
        quad_out(m, mat, *q, out)


class Wall:
    """집의 한 벽면: 로컬 프레임 안에서 시작점 (u, v), 방향 t, 길이 L, 바깥 법선 n. 벽 위 좌표 (s, z, 바깥 o)."""
    def __init__(s, F, p0, t, L, n): s.F, s.p0, s.t, s.L, s.n = F, np.asarray(p0, float), np.asarray(t, float), L, np.asarray(n, float)
    def at(s, w, z, o):
        q = s.p0 + w * s.t + o * s.n; return s.F.P(q[0], q[1], z)
    def out(s): return s.F.dirw(s.n[0], s.n[1], 0)
    def panel(s, m, mat, w0, w1, z0, z1, o0, o1, back=False):
        """벽에 붙은 상자: 앞면·옆면·위아래(뒷면은 back=True 일 때만)."""
        A = lambda w, z, o: s.at(w, z, o)
        n_out, t_dir = s.out(), s.F.dirw(s.t[0], s.t[1], 0)
        quad_out(m, mat, A(w0, z0, o1), A(w1, z0, o1), A(w1, z1, o1), A(w0, z1, o1), n_out)
        quad_out(m, mat, A(w0, z0, o0), A(w0, z0, o1), A(w0, z1, o1), A(w0, z1, o0), -t_dir)
        quad_out(m, mat, A(w1, z0, o0), A(w1, z0, o1), A(w1, z1, o1), A(w1, z1, o0), t_dir)
        quad_out(m, mat, A(w0, z1, o0), A(w1, z1, o0), A(w1, z1, o1), A(w0, z1, o1), np.array([0, 0, 1.0]))
        quad_out(m, mat, A(w0, z0, o0), A(w1, z0, o0), A(w1, z0, o1), A(w0, z0, o1), np.array([0, 0, -1.0]))
        if back: quad_out(m, mat, A(w0, z0, o0), A(w1, z0, o0), A(w1, z1, o0), A(w0, z1, o0), -n_out)

    def window(s, m, wc, z_sill, w, h, rng, shutter=False):
        f, d = 0.06, 0.07
        s.panel(m, "H_glass", wc - w / 2, wc + w / 2, z_sill, z_sill + h, 0.0, 0.015)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill - f, z_sill, 0.0, d)          # 아래
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill + h, z_sill + h + f, 0.0, d)  # 위
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z_sill, z_sill + h, 0.0, d)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z_sill, z_sill + h, 0.0, d)
        if w > 1.0: s.panel(m, "H_frame", wc - 0.025, wc + 0.025, z_sill, z_sill + h, 0.0, 0.04)   # 미닫이 가운데 틀
        if shutter:   # 덧문 레일 상자(위) + 덧문 집(옆, 戸袋)
            s.panel(m, "H_shutter", wc - w / 2 - f, wc + w / 2 + f, z_sill + h + f, z_sill + h + f + 0.12, 0.0, 0.14)
            side = 1 if rng.random() < 0.5 else -1
            x0 = wc + side * (w / 2 + f)
            if 0.2 < x0 + side * (w * 0.55) < s.L - 0.2:
                a, b = sorted((x0, x0 + side * w * 0.55))
                s.panel(m, "H_shutter", a, b, z_sill - f, z_sill + h + f, 0.0, 0.16)

    def door(s, m, wc, z0, w=0.9, h=2.0, canopy=True):
        f = 0.06
        s.panel(m, "H_door", wc - w / 2, wc + w / 2, z0, z0 + h, 0.0, 0.03)
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z0 + h, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_found", wc - w / 2 - 0.25, wc + w / 2 + 0.25, z0 - BASE_H, z0 - 0.02, 0.0, 0.7)   # 현관 계단
        if canopy:
            s.panel(m, "H_canopy", wc - w / 2 - 0.35, wc + w / 2 + 0.35, z0 + h + 0.25, z0 + h + 0.33, 0.0, 0.9, back=True)


def roof_gable(m, F, A, B, along_u, z, pitch, mat, hip=False):
    """사각 A(u 길이) × B(v 길이). along_u=True 면 용마루가 u 방향. 처마 EAVE, 박공 내밀기 GABLE_OV."""
    if along_u: L, W = A, B
    else: L, W = B, A
    # 용마루 축 좌표계 (a 용마루 방향, b 가로) → 로컬 (u, v)
    def Q(a, b, zz):
        return F.P(a, b, zz) if along_u else F.P(b, a, zz)
    half = W / 2
    rise = (half + EAVE) * pitch
    ze = z - EAVE * pitch                         # 처마 끝 높이
    zr = ze + rise                                # 용마루 높이
    a0, a1 = -GABLE_OV, L + GABLE_OV
    if hip: a0, a1 = -EAVE, L + EAVE
    up = np.array([0, 0, 1.0])
    if hip:
        r0, r1 = min(half + EAVE, (L + 2 * EAVE) / 2) - EAVE, L - (min(half + EAVE, (L + 2 * EAVE) / 2) - EAVE)
        for bs in (-1, 1):   # 긴 두 면(사다리꼴)
            be = half + bs * (half + EAVE)
            quad_out(m, mat, Q(a0, be, ze), Q(a1, be, ze), Q(r1, half, zr), Q(r0, half, zr), up)
            quad_out(m, "H_soffit", Q(a0, be, ze - ROOF_T), Q(a1, be, ze - ROOF_T), Q(r1, half, zr - ROOF_T), Q(r0, half, zr - ROOF_T), -up)
        for ae, rr in ((a0, r0), (a1, r1)):   # 끝 삼각면
            tri_out(m, mat, Q(ae, -EAVE, ze), Q(ae, W + EAVE, ze), Q(rr, half, zr), up)
            tri_out(m, "H_soffit", Q(ae, -EAVE, ze - ROOF_T), Q(ae, W + EAVE, ze - ROOF_T), Q(rr, half, zr - ROOF_T), -up)
        return zr
    for bs in (-1, 1):
        be = half + bs * (half + EAVE)
        quad_out(m, mat, Q(a0, be, ze), Q(a1, be, ze), Q(a1, half, zr), Q(a0, half, zr), up)
        quad_out(m, "H_soffit", Q(a0, be, ze - ROOF_T), Q(a1, be, ze - ROOF_T), Q(a1, half, zr - ROOF_T), Q(a0, half, zr - ROOF_T), -up)
        # 처마 끝 두께
        quad_out(m, mat, Q(a0, be, ze - ROOF_T), Q(a1, be, ze - ROOF_T), Q(a1, be, ze), Q(a0, be, ze), (Q(0, be, 0)[0] - Q(0, half, 0)[0], Q(0, be, 0)[1] - Q(0, half, 0)[1], 0))
    # 박공 벽(삼각) + 박공 끝 지붕 두께
    for ae, sgn in ((0.0, -1), (L, 1)):
        outv = np.subtract(Q(ae + sgn, half, 0), Q(ae, half, 0))
        tri_out(m, WALLMAT[0], Q(ae, 0, z), Q(ae, W, z), Q(ae, half, zr - ROOF_T - (EAVE * pitch) * 0 - 0.0), outv)
        aa = a0 if sgn < 0 else a1
        for bs in (-1, 1):
            be = half + bs * (half + EAVE)
            quad_out(m, mat, Q(aa, be, ze - ROOF_T), Q(aa, half, zr - ROOF_T), Q(aa, half, zr), Q(aa, be, ze), outv)
    return zr


def roof_shed(m, F, A, B, z, pitch, mat):
    """외쪽(片流れ): 앞(v=0)이 높고 뒤로 내려감."""
    up = np.array([0, 0, 1.0])
    zf = z + (B + EAVE) * pitch * 0.5; zb = zf - (B + 2 * EAVE) * pitch
    q = [F.P(-GABLE_OV, -EAVE, zf), F.P(A + GABLE_OV, -EAVE, zf), F.P(A + GABLE_OV, B + EAVE, zb), F.P(-GABLE_OV, B + EAVE, zb)]
    quad_out(m, mat, *q, up)
    quad_out(m, "H_soffit", *[(x, y, zz - ROOF_T) for x, y, zz in q], -up)
    for u, sg in ((0.0, -1), (A, 1)):   # 옆 삼각 벽
        zfa, zba = zf - EAVE * pitch, zb + EAVE * pitch
        quad_out(m, WALLMAT[0], F.P(u, 0, z), F.P(u, B, z), F.P(u, B, max(z, zba - ROOF_T)), F.P(u, 0, zfa - ROOF_T), F.dirw(sg, 0, 0))
    return zf


def flat_parapet(m, F, A, B, z):
    lbox(m, F, "H_parapet", -0.05, A + 0.05, -0.05, B + 0.05, z, z + 0.15)
    for (u0, u1, v0, v1) in ((-0.05, A + 0.05, -0.05, 0.15), (-0.05, A + 0.05, B - 0.15, B + 0.05), (-0.05, 0.15, -0.05, B + 0.05), (A - 0.15, A + 0.05, -0.05, B + 0.05)):
        lbox(m, F, "H_parapet", u0, u1, v0, v1, z + 0.15, z + 0.75)
    return z + 0.75


WALLMAT = ["H_wall_mortar"]

def build_house(m, b, stats):
    rng = random.Random(zlib.crc32(b["id"].encode()))
    P = np.asarray(b["poly"], float)
    c = P.mean(0)
    # 앞면 = 접근 길에 가장 가까운 변
    pts = PATHS.get(b["access"], ALLPTS)
    best = None
    for i in range(4):
        mid = (P[i] + P[(i + 1) % 4]) / 2
        d = np.min(np.hypot(*(pts - mid).T))
        if best is None or d < best[0]: best = (d, i)
    i = best[1]
    p0, p1 = P[i], P[(i + 1) % 4]
    u = (p1 - p0) / np.linalg.norm(p1 - p0); A = float(np.linalg.norm(p1 - p0))
    v = c - (p0 + p1) / 2; v = v - np.dot(v, u) * u; B = float(np.linalg.norm(v)) * 2; v /= np.linalg.norm(v)
    F = Frame(p0, u, v)

    floors = max(1, int(b["floors"]))
    small = min(A, B) < 3.6 or (b["role"] or "").startswith(("物置", "pocket"))
    if small: floors = 1
    z0 = float(b["z0"])
    zf = z0 + BASE_H
    zt = zf + floors * FLOOR_H - (0.3 if small else 0.0)
    old = rng.random() < 0.35
    style = rng.random()
    if small: WALLMAT[0] = "H_wall_wood" if rng.random() < 0.6 else "H_wall_siding_a"
    elif old: WALLMAT[0] = "H_wall_mortar"
    elif style < 0.45: WALLMAT[0] = "H_wall_siding_a"
    elif style < 0.75: WALLMAT[0] = "H_wall_siding_b"
    else: WALLMAT[0] = "H_wall_mortar"
    stats[WALLMAT[0]] = stats.get(WALLMAT[0], 0) + 1

    # 기초 + 벽 몸통
    lbox(m, F, "H_found", -0.03, A + 0.03, -0.03, B + 0.03, z0 - 1.2, zf, faces=("-v", "+v", "-u", "+u", "+z"))
    for f in range(floors):
        mat = WALLMAT[0]
        if old and f == 0 and not small: mat = "H_wall_wood"      # 옛 집: 1층 판벽 + 2층 회벽
        za, zb = zf + f * FLOOR_H, min(zt, zf + (f + 1) * FLOOR_H)
        lbox(m, F, mat, 0, A, 0, B, za, zb, faces=("-v", "+v", "-u", "+u"))
        if f > 0: lbox(m, F, "H_trim", -0.04, A + 0.04, -0.04, B + 0.04, za - 0.06, za + 0.06, faces=("-v", "+v", "-u", "+u", "+z", "-z"))

    walls = [Wall(F, (0, 0), (1, 0), A, (0, -1)),        # 앞
             Wall(F, (A, B), (-1, 0), A, (0, 1)),        # 뒤
             Wall(F, (A, 0), (0, 1), B, (1, 0)),         # 오른쪽
             Wall(F, (0, B), (0, -1), B, (-1, 0))]       # 왼쪽

    # 현관
    front = walls[0]
    door_w = 0.9 if not small else 0.8
    door_c = A * (0.25 if rng.random() < 0.5 else 0.75) if A > 3.0 else A / 2
    door_c = min(max(door_c, door_w / 2 + 0.3), A - door_w / 2 - 0.3)
    front.door(m, door_c, zf, w=door_w, canopy=not small)

    # 베란다(2층, 앞면)
    balcony = floors >= 2 and A > 4.5 and rng.random() < 0.55
    bw0 = bw1 = None
    if balcony:
        bw = min(A - 0.8, 3.6 + rng.random() * 1.2)
        bw0 = (A - bw) / 2 if rng.random() < 0.5 else A - bw - 0.3
        bw1 = bw0 + bw
        zb = zf + FLOOR_H
        front.panel(m, "H_found", bw0, bw1, zb - 0.15, zb, 0.0, 0.9, back=True)
        front.panel(m, "H_rail", bw0, bw1, zb, zb + 1.0, 0.85, 0.9, back=True)
        front.panel(m, "H_rail", bw0, bw0 + 0.05, zb, zb + 1.0, 0.0, 0.85)
        front.panel(m, "H_rail", bw1 - 0.05, bw1, zb, zb + 1.0, 0.0, 0.85)
        front.panel(m, "H_glass", (bw0 + bw1) / 2 - 0.9, (bw0 + bw1) / 2 + 0.9, zb + 0.05, zb + 2.0, 0.0, 0.015)
        front.panel(m, "H_frame", (bw0 + bw1) / 2 - 0.96, (bw0 + bw1) / 2 + 0.96, zb + 2.0, zb + 2.06, 0.0, 0.07)
        front.panel(m, "H_frame", (bw0 + bw1) / 2 - 0.025, (bw0 + bw1) / 2 + 0.025, zb + 0.05, zb + 2.0, 0.0, 0.05)
        if rng.random() < 0.6:   # 베란다 위 실외기
            front.panel(m, "H_ac", bw1 - 1.0, bw1 - 0.2, zb, zb + 0.6, 0.25, 0.55, back=True)

    # 창
    nwin = 0
    for wi, W_ in enumerate(walls):
        for f in range(floors):
            zs = zf + f * FLOOR_H + 0.9
            big = (wi == 0) and not small
            ww, wh = (1.6, 1.1) if big else ((0.6, 0.9) if rng.random() < 0.35 else (1.2, 1.0))
            if small: ww, wh = 0.8, 0.7; zs = zf + 1.1
            n = int((W_.L - 0.8) // (ww + 1.0))
            if n <= 0: continue
            if wi > 0 and rng.random() < 0.3: n = max(1, n - 1)
            slots = [(k + 0.5) * W_.L / n for k in range(n)]
            for wc in slots:
                if wi == 0 and f == 0 and abs(wc - door_c) < (door_w + ww) / 2 + 0.3: continue
                if wi == 0 and f == 1 and balcony and bw0 - ww / 2 - 0.2 < wc < bw1 + ww / 2 + 0.2: continue
                if zs + wh > zt - 0.25: continue
                if rng.random() < 0.15: continue
                W_.window(m, wc, zs, ww, wh, rng, shutter=old and f >= 0 and ww >= 1.2 and rng.random() < 0.7)
                nwin += 1
    stats["windows"] = stats.get("windows", 0) + nwin

    # 옆면 실외기(1층)
    if not small and rng.random() < 0.5:
        W_ = walls[2 if rng.random() < 0.5 else 3]
        if W_.L > 2.0:
            wc = W_.L * (0.3 + 0.4 * rng.random())
            W_.panel(m, "H_ac", wc - 0.4, wc + 0.4, zf - 0.3, zf + 0.3, 0.05, 0.35, back=True)

    # 지붕
    if small:
        kind = "shed"
    elif floors >= 3 and rng.random() < 0.7:
        kind = "flat"
    else:
        kind = "hip" if rng.random() < 0.25 else "gable"
    roofmat = "H_roof_kawara" if old else rng.choice(["H_roof_kawara", "H_roof_metal_brown", "H_roof_metal_blue", "H_roof_slate", "H_roof_slate"])
    pitch = 0.45 if roofmat == "H_roof_kawara" else 0.35
    if kind == "flat":
        top = flat_parapet(m, F, A, B, zt)
    elif kind == "shed":
        top = roof_shed(m, F, A, B, zt, 0.2, "H_roof_metal_brown" if rng.random() < 0.5 else "H_roof_metal_blue")
    else:
        along_u = A >= B
        if rng.random() < 0.2: along_u = not along_u     # 가끔 박공이 길 쪽(妻入り)
        top = roof_gable(m, F, A, B, along_u, zt, pitch, roofmat, hip=(kind == "hip"))
    stats["roof_" + kind] = stats.get("roof_" + kind, 0) + 1
    return top


def main():
    m = Mesh(); stats = {}; tops = {}
    for b in D["buildings"]:
        if b["src"] != "LOT": continue
        tops[b["id"]] = round(build_house(m, b, stats), 2)
    write_glb(os.path.join(OUT, "SM_Houses.glb"), m, {k: hexc(v) for k, v in COLORS.items()})
    print("houses", len(tops), {k: stats[k] for k in sorted(stats)})

if __name__ == "__main__":
    main()
