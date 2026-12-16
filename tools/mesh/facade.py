"""문과 창호를 실제 집 윤곽에 붙이는 좌표와 벽 부품."""
import math
import numpy as np

BASE_H = 0.45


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


def beam(m, mat, A, B, side, w, h, up=(0, 0, 1.0), ends=False):
    """A→B 각재(서까래·용마루): 폭 w(side 방향), 높이 h(up 방향, A·B 가 윗면 가운데). 아래·옆·위 4면(+ 끝)."""
    A = np.asarray(A, float); B = np.asarray(B, float)
    sd = np.asarray(side, float); sd = sd / max(np.linalg.norm(sd), 1e-9) * w / 2
    u = np.asarray(up, float); u = u / max(np.linalg.norm(u), 1e-9) * h
    c = lambda P, ss, uu: tuple(P + sd * ss - u * uu)
    quad_out(m, mat, c(A, -1, 0), c(B, -1, 0), c(B, 1, 0), c(A, 1, 0), u)            # 위
    quad_out(m, mat, c(A, -1, 1), c(B, -1, 1), c(B, 1, 1), c(A, 1, 1), -u)           # 아래
    quad_out(m, mat, c(A, -1, 0), c(B, -1, 0), c(B, -1, 1), c(A, -1, 1), -sd)
    quad_out(m, mat, c(A, 1, 0), c(B, 1, 0), c(B, 1, 1), c(A, 1, 1), sd)
    if ends:
        d = B - A
        quad_out(m, mat, c(A, -1, 0), c(A, 1, 0), c(A, 1, 1), c(A, -1, 1), -d)
        quad_out(m, mat, c(B, -1, 0), c(B, 1, 0), c(B, 1, 1), c(B, -1, 1), d)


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

    def window(s, m, wc, z_sill, w, h, rng, shutter=False, hood=False, grille=False):
        f, d = 0.05, 0.065
        if hood:      # 霧除け庇: 창 위 작은 차양
            s.panel(m, "H_canopy", wc - w / 2 - 0.15, wc + w / 2 + 0.15, z_sill + h + 0.15, z_sill + h + 0.2, 0.0, 0.35, back=True)
        if grille:    # 面格子: 세로 살 + 가로 띠
            n = max(3, int(w / 0.12))
            for k in range(n + 1):
                x = wc - w / 2 + k * w / n
                s.panel(m, "H_grille", x - 0.012, x + 0.012, z_sill - 0.02, z_sill + h + 0.02, 0.06, 0.085)
            for zz in (z_sill - 0.02, z_sill + h - 0.01):
                s.panel(m, "H_grille", wc - w / 2 - 0.03, wc + w / 2 + 0.03, zz, zz + 0.03, 0.05, 0.09)
        # 유리(작은 창은 반쯤 磨りガラス — 욕실·화장실 창) + 바깥 새시 틀 + 창턱 물끊기(水切り)
        frost = w < 0.9 and rng.random() < 0.6
        s.panel(m, "H_glass_frost" if frost else "H_glass", wc - w / 2, wc + w / 2, z_sill, z_sill + h, 0.0, 0.012)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill - f, z_sill, 0.0, d)          # 아래
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z_sill + h, z_sill + h + f, 0.0, d)  # 위
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z_sill, z_sill + h, 0.0, d)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z_sill, z_sill + h, 0.0, d)
        s.panel(m, "H_sill", wc - w / 2 - f - 0.04, wc + w / 2 + f + 0.04, z_sill - f - 0.025, z_sill - f, 0.0, d + 0.045)
        # 미닫이 두 짝(引き違い): 안짝·바깥짝이 깊이가 달라 가운데서 겹침 — 세로 틀만(위·아래는 바깥 틀이 가림)
        if w >= 0.9:
            for (a, b), (o0, o1) in (((wc - w / 2, wc + 0.02), (0.012, 0.03)), ((wc - 0.02, wc + w / 2), (0.03, 0.048))):
                s.panel(m, "H_sash", a, a + 0.035, z_sill, z_sill + h, o0, o1)
                s.panel(m, "H_sash", b - 0.035, b, z_sill, z_sill + h, o0, o1)
        else:
            s.panel(m, "H_sash", wc - 0.015, wc + 0.015, z_sill, z_sill + h, 0.012, 0.03) if rng.random() < 0.5 else None
        if shutter:   # 덧문 레일 상자(위) + 덧문 집(옆, 戸袋)
            s.panel(m, "H_shutter", wc - w / 2 - f, wc + w / 2 + f, z_sill + h + f, z_sill + h + f + 0.12, 0.0, 0.14)
            side = 1 if rng.random() < 0.5 else -1
            x0 = wc + side * (w / 2 + f)
            if 0.2 < x0 + side * (w * 0.55) < s.L - 0.2:
                a, b = sorted((x0, x0 + side * w * 0.55))
                s.panel(m, "H_shutter", a, b, z_sill - f, z_sill + h + f, 0.0, 0.16)

    def door(s, m, wc, z0, w=0.9, h=2.0, canopy=True, old=False, rng=None):
        """현관(2026-12-10 집 겉 3차): 옛 집 = 알루미늄 미닫이(引き戸) 두 짝 + 젖빛 유리 + 가로살,
        새 집 = 여닫이(開き戸) + 세로 손잡이 + 옆 좁은 젖빛 유리(袖). 차양(庇)은 앞으로 기운 판 + 받침 두 개."""
        f = 0.06
        if old:
            w = max(w, 1.5); h = min(h, 1.95)
            s.panel(m, "H_door", wc - w / 2, wc + w / 2, z0, z0 + h, 0.0, 0.015)                    # 뒤판(어두운 土間)
            for k_, (a, b, o0) in enumerate(((wc - w / 2, wc + 0.02, 0.03), (wc - 0.02, wc + w / 2, 0.06))):
                s.panel(m, "H_glass_frost", a + 0.05, b - 0.05, z0 + 0.35, z0 + h - 0.08, o0 - 0.01, o0)
                for zz0, zz1 in ((z0, z0 + 0.35), (z0 + h - 0.08, z0 + h)):
                    s.panel(m, "H_sash", a, b, zz0, zz1, o0 - 0.02, o0 + 0.01)
                for xx in (a, b - 0.05): s.panel(m, "H_sash", xx, xx + 0.05, z0, z0 + h, o0 - 0.02, o0 + 0.01)
                for zz in np.linspace(z0 + 0.35, z0 + h - 0.08, 5)[1:-1]:                          # 가로살(格子)
                    s.panel(m, "H_sash", a + 0.05, b - 0.05, zz - 0.012, zz + 0.012, o0, o0 + 0.012)
            s.panel(m, "H_sill", wc - w / 2 - 0.02, wc + w / 2 + 0.02, z0 - 0.005, z0 + 0.012, 0.0, 0.1)   # 레일 문턱
        else:
            s.panel(m, "H_door", wc - w / 2, wc + w / 2, z0, z0 + h, 0.0, 0.03)
            hx = wc + (w / 2 - 0.12) * (1 if (rng.random() < 0.5 if rng else True) else -1)
            s.panel(m, "H_sash", hx - 0.015, hx + 0.015, z0 + 0.75, z0 + 1.35, 0.03, 0.075)       # 세로 손잡이
            s.panel(m, "H_frame", wc - w / 2 + 0.08, wc + w / 2 - 0.08, z0 + 0.12, z0 + 0.15, 0.03, 0.036)   # 아래 줄 장식
            sx = wc - w / 2 - f - 0.3 if hx > wc else wc + w / 2 + f                               # 袖 유리(손잡이 반대쪽)
            if 0.1 < sx and sx + 0.3 < s.L - 0.1:
                s.panel(m, "H_glass_frost", sx, sx + 0.3, z0 + 0.1, z0 + h, 0.0, 0.012)
                s.panel(m, "H_frame", sx - 0.03, sx, z0, z0 + h + f, 0.0, 0.08) if hx > wc else s.panel(m, "H_frame", sx + 0.3, sx + 0.33, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc - w / 2 - f, wc - w / 2, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc + w / 2, wc + w / 2 + f, z0, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_frame", wc - w / 2 - f, wc + w / 2 + f, z0 + h, z0 + h + f, 0.0, 0.08)
        s.panel(m, "H_found", wc - w / 2 - 0.25, wc + w / 2 + 0.25, z0 - BASE_H, z0 - 0.02, 0.0, 0.7)   # 현관 계단
        if canopy:                                                  # 庇: 벽 쪽 높고 앞으로 6 cm 내려간 판(두께 5 cm) + 받침 두 개
            zc = z0 + h + 0.3; a, b = wc - w / 2 - 0.35, wc + w / 2 + 0.35
            P_ = lambda u, z, o: s.at(u, z, o)
            dn = np.array([0, 0, -1.0]); n_out = s.out()
            for zz, sgn in ((zc, 1), (zc - 0.05, -1)):
                quad_out(m, "H_canopy", P_(a, zz, 0.0), P_(b, zz, 0.0), P_(b, zz - 0.06, 0.9), P_(a, zz - 0.06, 0.9), -dn * sgn)
            quad_out(m, "H_canopy", P_(a, zc - 0.11, 0.9), P_(b, zc - 0.11, 0.9), P_(b, zc - 0.06, 0.9), P_(a, zc - 0.06, 0.9), n_out)
            for u in (a, b):
                quad_out(m, "H_canopy", P_(u, zc - 0.05, 0.0), P_(u, zc - 0.11, 0.9), P_(u, zc - 0.06, 0.9), P_(u, zc, 0.0), s.F.dirw(s.t[0], s.t[1], 0) * (1 if u == b else -1))
            for u in (a + 0.12, b - 0.12):                         # 받침(方杖): 벽에서 비스듬히
                for o_ in (0.0,):
                    tri_out(m, "H_frame", P_(u, zc - 0.05, o_), P_(u, zc - 0.08, 0.55), P_(u, zc - 0.45, o_), s.F.dirw(s.t[0], s.t[1], 0))
                    tri_out(m, "H_frame", P_(u + 0.03, zc - 0.05, o_), P_(u + 0.03, zc - 0.08, 0.55), P_(u + 0.03, zc - 0.45, o_), -s.F.dirw(s.t[0], s.t[1], 0))

    def stoop(s, m, wc, zg, w, rng):
        """zg = 문 앞 땅 높이. 문 앞 화분 2~4 개(둥근 테라코타·네모 플라스틱) + 비 오는 마을이라 우산꽂이(가끔). 계단 옆 벽에 붙임."""
        side = 1 if rng.random() < 0.5 else -1
        u = wc + side * (w / 2 + 0.45)
        for k in range(rng.randint(2, 4)):
            if not (0.25 < u < s.L - 0.25): break
            r = rng.uniform(0.11, 0.17); hh = rng.uniform(0.18, 0.3); o = r + 0.04 + rng.uniform(0, 0.05)
            sq = rng.random() < 0.35; ph = rng.uniform(0.1, 0.2)
            for j in range(8 if not sq else 4):                     # 화분: 8각(둥근) 또는 4각, 위가 넓음
                a0 = 2 * math.pi * j / (8 if not sq else 4) + (math.pi / 4 if sq else 0); a1 = a0 + 2 * math.pi / (8 if not sq else 4)
                p = lambda a, rr, z: s.at(u + math.cos(a) * rr, z, o + math.sin(a) * rr)
                quad_out(m, "H_pot" if not sq else "H_meter", p(a0, r * 0.8, zg), p(a1, r * 0.8, zg), p(a1, r, zg + hh), p(a0, r, zg + hh),
                         s.F.dirw(math.cos((a0 + a1) / 2) * s.t[0] + math.sin((a0 + a1) / 2) * s.n[0], math.cos((a0 + a1) / 2) * s.t[1] + math.sin((a0 + a1) / 2) * s.n[1], 0))
                tri_out(m, "H_plant", p(a0, r * 1.15, zg + hh + 0.03), p(a1, r * 1.15, zg + hh + 0.03), s.at(u, zg + hh + ph, o), np.array([0, 0, 1.0]))   # 둥근 풀 덩이(낮은 고깔)
            u += side * (2 * r + 0.06)
        if rng.random() < 0.45:                                     # 우산꽂이(傘立て): 문 반대쪽
            uu = wc - side * (w / 2 + 0.3)
            if 0.2 < uu < s.L - 0.2:
                s.panel(m, "H_frame", uu - 0.1, uu + 0.1, zg, zg + 0.45, 0.02, 0.2)
                for k in range(rng.randint(1, 3)):                  # 꽂힌 우산(접힌 막대)
                    du = rng.uniform(-0.05, 0.05)
                    s.panel(m, "H_lamp" if k == 0 else "H_door", uu + du - 0.015, uu + du + 0.015, zg + 0.3, zg + 0.85, 0.08, 0.11)


    def disc(s, m, mat, wc, zc, r, o, n=10):
        """벽과 나란한 납작한 원판(바깥 o m 자리, n각)."""
        c = s.at(wc, zc, o)
        for j in range(n):
            a0, a1 = 2 * math.pi * j / n, 2 * math.pi * (j + 1) / n
            tri_out(m, mat, c, s.at(wc + math.cos(a0) * r, zc + math.sin(a0) * r, o), s.at(wc + math.cos(a1) * r, zc + math.sin(a1) * r, o), s.out())

    def ac_unit(s, m, wc, zg, rng, sleeve_z, stand=True, back=False):
        """에어컨 실외기(室外機): 몸통 + 둥근 팬 구멍(어두운 원판 + 가로살 2) + 받침 + 배관 커버(配管化粧カバー)를 벽 따라 슬리브까지.
        zg = 놓이는 바닥 높이, sleeve_z = 배관이 벽으로 들어가는 높이(방 안 실내기 자리)."""
        W, H, D = 0.8, 0.6, 0.28
        z0 = zg + (0.12 if stand else 0.0)
        if stand:                                                     # 플라스틱 받침(두 다리)
            for du in (-W / 2 + 0.06, W / 2 - 0.12):
                s.panel(m, "H_meter", wc + du, wc + du + 0.06, zg, z0, 0.04, D + 0.06)
        s.panel(m, "H_ac", wc - W / 2, wc + W / 2, z0, z0 + H, 0.06, 0.06 + D, back=back)
        fc = wc - 0.08
        s.disc(m, "H_fan", fc, z0 + H / 2, 0.22, 0.06 + D + 0.004)
        for dz in (-0.07, 0.07):
            s.panel(m, "H_grille", fc - 0.23, fc + 0.23, z0 + H / 2 + dz - 0.006, z0 + H / 2 + dz + 0.006, 0.06 + D, 0.06 + D + 0.012)
        s.panel(m, "H_grille", wc + 0.2, wc + 0.36, z0 + 0.12, z0 + H - 0.08, 0.06 + D, 0.06 + D + 0.008)   # 옆 열교환기 살
        # 배관 커버: 실외기 옆(벽 쪽 모서리)에서 벽에 붙어 슬리브 높이까지, 끝은 벽으로 꺾여 들어감(캡)
        pu = wc + W / 2 + 0.08 if wc + W / 2 + 0.2 < s.L else wc - W / 2 - 0.08
        if not (0.1 < pu < s.L - 0.1): return
        s.panel(m, "H_ac", min(pu, wc + W / 2) if pu > wc else pu - 0.04, max(pu, wc - W / 2) if pu < wc else pu + 0.04,
                z0 + 0.25, z0 + 0.33, 0.0, 0.1)                       # 실외기에서 벽 쪽으로
        if sleeve_z > z0 + 0.5:
            s.panel(m, "H_ac", pu - 0.04, pu + 0.04, z0 + 0.25, sleeve_z + 0.04, 0.0, 0.08)
            s.panel(m, "H_ac", pu - 0.06, pu + 0.06, sleeve_z - 0.02, sleeve_z + 0.1, 0.0, 0.1)     # 벽 슬리브 캡

    def lpg(s, m, wc, zg, rng):
        """プロパンガス 통 두 개(옛 동네): 8각 몸통 + 어깨 + 위 보호캡, 벽에 쇠사슬(띠), 조정기 상자 + 구리관."""
        for k, du in enumerate((-0.2, 0.2)):
            c = wc + du; r = 0.17; h = 1.2; o = r + 0.05
            P_ = lambda a, rr, z: s.at(c + math.cos(a) * rr, z, o + math.sin(a) * rr)
            for j in range(8):
                a0, a1 = 2 * math.pi * j / 8, 2 * math.pi * (j + 1) / 8
                nrm = s.F.dirw(math.cos((a0 + a1) / 2) * s.t[0] + math.sin((a0 + a1) / 2) * s.n[0], math.cos((a0 + a1) / 2) * s.t[1] + math.sin((a0 + a1) / 2) * s.n[1], 0)
                quad_out(m, "H_lpg", P_(a0, r, zg), P_(a1, r, zg), P_(a1, r, zg + h), P_(a0, r, zg + h), nrm)
                quad_out(m, "H_lpg", P_(a0, r, zg + h), P_(a1, r, zg + h), P_(a1, r * 0.55, zg + h + 0.1), P_(a0, r * 0.55, zg + h + 0.1), nrm + np.array([0, 0, 0.8]))
                quad_out(m, "H_frame", P_(a0, r * 0.6, zg + h + 0.1), P_(a1, r * 0.6, zg + h + 0.1), P_(a1, r * 0.6, zg + h + 0.22), P_(a0, r * 0.6, zg + h + 0.22), nrm)
                tri_out(m, "H_frame", P_(a0, r * 0.6, zg + h + 0.22), P_(a1, r * 0.6, zg + h + 0.22), s.at(c, zg + h + 0.22, o), np.array([0, 0, 1.0]))
            s.panel(m, "H_pole", c - r - 0.01, c + r + 0.01, zg + 0.86, zg + 0.88, 0.0, 2 * r + 0.07)   # 쇠사슬(벽 고리에 걸침)
        s.panel(m, "H_meter", wc - 0.12, wc + 0.12, zg + 1.55, zg + 1.75, 0.0, 0.1)                     # 조정기·계량기
        s.panel(m, "H_copper", wc - 0.012, wc + 0.012, zg + 1.75, zg + 2.3, 0.03, 0.054)
