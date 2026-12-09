"""마감 구역(finish zone): 블록아웃 길·옹벽·측구를 '가까이서 봐도 되는' 조각으로 바꿔 끼움.

    python3 tools/finish/make_finish.py                 # 모든 구역(ZONES) → game10/data/finish/
    python3 tools/finish/make_finish.py --zone L26_sando

만드는 것(game10/data/finish/, git 제외 — sync.py 가 마지막에 부름):
  SM_Finish_<구역>.glb   모서리 깎은 돌·블록·관(정점 색 = 돌마다 색 흔들림 + 땅 가까이 어둡게)
  finish_<구역>.json     Godot Finish10 이 읽는 표: decals(이끼 띠·물때·흙때), weeds(풀 포기), cut(지운 블록아웃 범위)
그리고 game10/data/mesh/SM_Paths.glb·SM_Walls.glb 에서 구역 안 블록아웃 삼각형을 지움(겹쳐서 번쩍이지 않게).

규칙(수치는 AGENTS.md 9절과 같음):
  - 모든 조각 모서리 깎기 1~3 cm(돌 2~3, 블록 0.8~1.2, 덮개 1)
  - 땅·길에 박기: 돌·연석 25 cm, 계단 앞돌 25 cm, 옹벽 돌은 바닥 밑 30 cm 부터 쌓음
  - 이음매(재질 바뀜)는 그냥 맞대지 않음: 見切り 돌띠·연석·줄눈 바닥(어두운 흙)이 반드시 사이에
  - 바닥과 벽이 만나는 선 = 정점 색 접지 어둡게(18 cm) + 이끼·흙 데칼 + 풀 포기
결정적: 같은 world_v10.json → 같은 결과(요소 id 로 씨앗).
"""
import argparse, hashlib, json, math, os, shutil, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit
from kit import FMesh, Line, bbox, hull, frame, rubble, fieldstone, tube, strip, bevel_pts

WJ = os.path.join(ROOT, "docs/design/v10/world_v10.json")
DATA = os.path.join(ROOT, "game10/data")

# ------------------------------------------------------------------ 구역(시범: +26 골목 x104~123 + 참배 돌계단 아래 10 m)
ZONES = {
    "L26_sando": dict(
        note="+26 골목(上の段) 아스팔트→石畳→아스팔트, 참배 돌계단(参道 石段) 아래 11단, S6·텃밭 계단 입구",
        poly=[(103.0, 165.0), (123.6, 165.0), (123.6, 172.6), (117.9, 172.6), (117.9, 178.0),
              (107.0, 178.0), (107.0, 172.6), (103.0, 173.4)],
        paths={"L26": (6.4, 29.6), "SANDO": (0.0, 10.32)},      # 길 id → 호 길이 범위(m)
    ),
}

SINK = 0.25            # 돌·연석 박는 깊이
WALL_SINK = 0.30       # 옹벽 돌 바닥 밑 시작


def in_poly(p, P):
    x, y = p; ins = False
    for (ax, ay), (bx, by) in zip(P, P[1:] + P[:1]):
        if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay): ins = not ins
    return ins


class Ground:
    """조성 땅 높이(sync 가 data/height.npy 로 복사한 grade 격자) 쌍선형."""

    def __init__(s):
        s.H = np.load(os.path.join(DATA, "height.npy"))
        j = json.load(open(os.path.join(DATA, "height.json")))
        s.x0, s.y0, s.st = j["x0"], j["y0"], j["step"]

    def __call__(s, x, y):
        fx = (x - s.x0) / s.st; fy = (y - s.y0) / s.st
        i = int(np.clip(math.floor(fy), 0, s.H.shape[0] - 2)); j = int(np.clip(math.floor(fx), 0, s.H.shape[1] - 2))
        u = fx - j; v = fy - i
        h = s.H
        return float((h[i, j] * (1 - u) + h[i, j + 1] * u) * (1 - v) + (h[i + 1, j] * (1 - u) + h[i + 1, j + 1] * u) * v)


def tint(rng, base, var=0.06, green=0.0):
    """돌 한 개 색(0.5 = 계획 색 그대로). green > 0 이면 이끼 낀 쪽으로."""
    k = rng.normal(0, var)
    r, g, b = 0.5 + k, 0.5 + k, 0.5 + k
    r += rng.normal(0, var * 0.25); b += rng.normal(0, var * 0.25)
    if green: r -= green * 0.08; b -= green * 0.10; g += green * 0.01
    return (r * base, g * base, b * base, 1.0)


# ------------------------------------------------------------------ 구역 하나
class Zone:
    def __init__(s, name, spec, W, gnd):
        s.name, s.spec, s.W, s.g = name, spec, W, gnd
        s.m = FMesh()
        s.decals, s.weeds, s.cuts = [], [], []
        s.paths = {P["id"]: P for P in W["paths"]}
        s.poly = [tuple(p) for p in spec["poly"]]
        s.ztop = {}           # 길 id → 함수(s) → 마감 윗면
        s.stairs = {}

    def rng(s, *key):
        h = hashlib.md5("|".join(map(str, (s.name,) + key)).encode()).digest()
        return np.random.default_rng(int.from_bytes(h[:4], "little"))

    # ---------------------------------------------------------- 길 바닥
    def lane(s, pid, s0, s1):
        P = s.paths[pid]; w = P["w"]; hw = w / 2
        Ln = Line(kit.smooth(P["pts"], 2))
        surf = [e for e in s.W["finish"]["surfaces"] if e["path"] == pid]
        drains = [d for d in s.W["drains"] if d["path"] == pid and d["type"] == "center_lid"]
        lid_w = drains[0]["w"] + 0.02 if drains else 0.0

        def mat_at(x):
            for e in surf:
                if e["s0"] - 0.01 <= x <= e["s1"] + 0.01: return e["mat"]
            return None
        # 재질 경계(이음점·중간 바뀜) → 見切り 돌띠 자리
        cuts = sorted({round(e[k], 2) for e in surf for k in ("s0", "s1")})
        bands = []
        for e0, e1 in zip(surf, surf[1:]):
            if e0["mat"] != e1["mat"]:
                c = (e0["s1"] + e1["s0"]) / 2
                if s0 < c < s1: bands.append(c)
        top = lambda x: float(Ln.at(x)[2]) + 0.03
        s.ztop[pid] = top
        rg = s.rng("lane", pid)
        # 줄눈 바닥(어두운 흙·모르타르): 길 전체 밑에 깔아 돌 틈이 '구멍'이 아니라 '흙'으로 보이게
        xs = np.arange(s0, s1 + 0.01, 0.25)
        Lp = [Ln.uv(x, hw + 0.02, top(x) - 0.018) for x in xs]; Rp = [Ln.uv(x, -hw - 0.02, top(x) - 0.018) for x in xs]
        strip(s.m, "F_joint~v", Lp, Rp, (0.5, 0.5, 0.5, 1.0))
        # 가운데 덮개 배수로(センター側溝): 덮개 0.5 m, 손가락 홈 둘, 덮개 사이 8 mm
        if drains:
            x = s0
            while x < s1 - 0.1:
                L_ = min(0.5, s1 - x)
                c = Ln.uv(x + L_ / 2, 0, top(x + L_ / 2) - 0.045)
                ax = frame(Ln.tan(x + L_ / 2))
                bbox(s.m, "W_ditch_lid~v", c, ax, (L_ / 2 - 0.004, lid_w / 2 - 0.004, 0.045), 0.006, tint(rg, 0.9, 0.03), s.g)
                for f in (-0.13, 0.13):          # 손가락 홈(어두운 구멍)
                    cc = c + ax[:, 0] * f * L_ / 0.5 + np.array([0, 0, 0.042])
                    bbox(s.m, "F_hole~v", cc, ax, (0.035, 0.012, 0.006), 0.003, (0.2, 0.2, 0.2, 1))
                x += L_
            # 덮개 밑 어두운 물길(틈으로 보임)
            Lp = [Ln.uv(x, lid_w / 2, top(x) - 0.13) for x in xs]; Rp = [Ln.uv(x, -lid_w / 2, top(x) - 0.13) for x in xs]
            strip(s.m, "F_hole~v", Lp, Rp, (0.25, 0.25, 0.25, 1))
        # 토막마다
        x = s0
        edges = [s0] + [b - 0.13 for b in bands] + [s1]
        segs = []
        for b in bands: segs += [b - 0.13, b + 0.13]
        bounds = [s0] + segs + [s1]
        for a, b in zip(bounds[::2], bounds[1::2]):
            mt = mat_at((a + b) / 2) or "asphalt_patch"
            if mt == "ishidatami": s._ishidatami(Ln, a, b, hw, lid_w, top, rg)
            else: s._asphalt(Ln, a, b, hw, lid_w, top, rg, mt)
        for c in bands: s._mikiri(Ln, c, hw, lid_w, top, rg)
        # 길 가장자리 연석(finish.edges 의 curb)
        for e in s.W["finish"]["edges"]:
            if e["path"] != pid or e["cls"] != "curb" or len(e["pts"]) < 2: continue
            sd = 1 if e["side"] == "L" else -1
            ss = [Ln.project(np.asarray(q[:2]))[0] for q in e["pts"]]
            a, b = max(min(ss), s0), min(max(ss), s1)
            if b - a < 0.3: continue
            s._kerb(Ln, a, b, sd * (hw + 0.06), top, rg)
        # 블록아웃 자를 띠(길 폭 + 0.4)
        s.cuts.append(dict(kind="lane", pid=pid, s0=s0, s1=s1, line=Ln, hw=hw))

    def _ishidatami(s, Ln, a, b, hw, lid_w, top, rg):
        """石畳: 화강석 판(길이 0.35~0.6, 두께 10 cm, 모서리 1.2 cm, 줄눈 1.2 cm). 덮개 양옆에 한 줄씩(가끔 둘로 쪼갬)."""
        sides = [(lid_w / 2 + 0.008, hw)] if lid_w else [(-hw, hw)]
        if lid_w: sides.append((-hw, -lid_w / 2 - 0.008))
        for (o0, o1) in sides:
            x = a + 0.006
            while x < b - 0.05:
                L_ = min(rg.uniform(0.34, 0.6), b - 0.006 - x)
                if L_ < 0.12: break
                splits = [o0, o1] if rg.random() < 0.55 else [o0, o0 + (o1 - o0) * rg.uniform(0.38, 0.62), o1]
                for p0, p1 in zip(splits, splits[1:]):
                    xm = x + L_ / 2; om = (p0 + p1) / 2
                    c = Ln.uv(xm, om, top(xm) - 0.05 + rg.normal(0, 0.0025))
                    ax = frame(Ln.tan(xm))
                    bbox(s.m, "R_ishidatami~v", c, ax, (L_ / 2 - 0.006, (p1 - p0) / 2 - 0.006, 0.05), 0.012,
                         tint(rg, 1.0, 0.07, green=rg.random() * 0.4), s.g, rg, 0.002, 0.006)
                    if rg.random() < 0.10:                    # 줄눈 이끼 포기
                        s.weeds.append(dict(at=list(Ln.uv(x, om, top(x) - 0.02)), k="moss", s=0.5))
                x += L_ + 0.012

    def _asphalt(s, Ln, a, b, hw, lid_w, top, rg, mt):
        """아스팔트: 두께 4 cm 판 + 가장자리 둥글게 내려앉음(굴린 끝) + 실금 메움 줄 + 덧씌운 땜질 조각."""
        xs = np.arange(a, b + 1e-6, 0.25)
        if xs[-1] < b - 1e-3: xs = np.append(xs, b)
        for o0, o1 in ([(lid_w / 2 + 0.004, hw), (-hw, -lid_w / 2 - 0.004)] if lid_w else [(-hw, hw)]):
            ao_edge = lambda o: 0.75 if abs(abs(o) - hw) < 0.05 else 1.0
            prof = [o0, o0 + 0.03, o1 - 0.03, o1]
            dz = [-0.012, 0.0, 0.0, -0.012]
            for (pa, za), (pb, zb) in zip(zip(prof, dz), list(zip(prof, dz))[1:]):
                Lp = [Ln.uv(x, pb, top(x) + zb) for x in xs]; Rp = [Ln.uv(x, pa, top(x) + za) for x in xs]
                strip(s.m, "R_%s~v" % mt, Lp, Rp, (0.62, 0.62, 0.62, 1.0))
            for o in (o0, o1):                                  # 끝 마구리(밑으로 SINK)
                Lp = [Ln.uv(x, o, top(x) - 0.012) for x in xs]; Rp = [Ln.uv(x, o, top(x) - SINK) for x in xs]
                strip(s.m, "R_%s~v" % mt, Lp, Rp, (0.42, 0.42, 0.42, 0.7))
        # 땜질 조각(조금 더 검고 5 mm 높음, 모서리 깎음)
        for _ in range(int((b - a) / 3.5) + 1):
            if rg.random() < 0.35: continue
            xm = rg.uniform(a + 0.6, max(a + 0.7, b - 0.6)); L_ = rg.uniform(0.5, 1.4)
            side = rg.choice([-1, 1]); o = side * (lid_w / 2 + 0.04 + rg.uniform(0.08, 0.2))
            wdt = rg.uniform(0.3, hw - lid_w / 2 - 0.1)
            c = Ln.uv(xm, o + side * wdt / 2, top(xm) - 0.017)
            bbox(s.m, "R_%s~v" % mt, c, frame(Ln.tan(xm)), (L_ / 2, wdt / 2, 0.022), 0.008, (0.5, 0.5, 0.51, 1.0))
        # 실금 메움(검은 실런트 줄, 2 mm 위)
        for _ in range(int((b - a) / 1.2)):
            xm = rg.uniform(a + 0.2, b - 0.2); o = rg.uniform(-hw + 0.1, hw - 0.1)
            if lid_w and abs(o) < lid_w / 2 + 0.03: continue
            pts = [Ln.uv(xm, o, top(xm) + 0.002)]
            ang = rg.uniform(0, 2 * np.pi)
            for k in range(rg.integers(3, 7)):
                ang += rg.normal(0, 0.6); q = pts[-1][:2] + 0.12 * np.array([math.cos(ang), math.sin(ang)])
                sx, so = Ln.project(q)
                if abs(so) > hw - 0.05 or (lid_w and abs(so) < lid_w / 2 + 0.02) or not (a < sx < b): break
                pts.append(np.array([q[0], q[1], top(sx) + 0.002]))
            for p, q in zip(pts, pts[1:]):
                d = (q - p)[:2]; n = np.array([-d[1], d[0]]) / (np.linalg.norm(d) or 1) * 0.006
                P4 = np.array([[*(p[:2] + n), p[2]], [*(q[:2] + n), q[2]], [*(q[:2] - n), q[2]], [*(p[:2] - n), p[2]]])
                s.m.add("F_crack~v", P4, [[0, 2, 1], [0, 3, 2]], (0.15, 0.15, 0.15, 1))

    def _mikiri(s, Ln, c, hw, lid_w, top, rg):
        """見切り: 재질 바뀌는 곳에 화강석 띠(폭 0.24, 덮개 양옆 두 조각)."""
        ax = frame(Ln.tan(c))
        for (o0, o1) in ([(lid_w / 2 + 0.006, hw), (-hw, -lid_w / 2 - 0.006)] if lid_w else [(-hw, hw)]):
            cc = Ln.uv(c, (o0 + o1) / 2, top(c) - 0.06)
            bbox(s.m, "F_granite~v", cc, ax, (0.12, (o1 - o0) / 2 - 0.004, 0.06 + 0.003), 0.014, tint(rg, 1.0, 0.04), s.g)

    def _kerb(s, Ln, a, b, off, top, rg):
        """地先境界ブロック: 0.12 × 0.60, 길보다 2 cm 높게, SINK 박음, 모서리 1 cm."""
        x = a
        while x < b - 0.1:
            L_ = min(0.6, b - x); xm = x + L_ / 2
            zt = top(xm) + 0.02
            c = Ln.uv(xm, off, (zt + zt - SINK - 0.15) / 2)
            bbox(s.m, "F_kerb~v", c, frame(Ln.tan(xm)), (L_ / 2 - 0.003, 0.06, (SINK + 0.15) / 2), 0.01, tint(rg, 1.0, 0.03), s.g)
            # 연석과 풀 땅 사이: 흙때 데칼 + 풀 포기
            q = Ln.uv(xm, off + np.sign(off) * 0.1, zt)
            if rg.random() < 0.6: s.weeds.append(dict(at=[q[0], q[1], s.g(q[0], q[1])], k="grass", s=rg.uniform(0.6, 1.1)))
            x += L_ + 0.004
        p0 = Ln.uv(a, off, 0); p1 = Ln.uv(b, off, 0)
        s._edge_decal(Ln, a, b, off + np.sign(off) * 0.18, top)

    def _edge_decal(s, Ln, a, b, off, top, kind="dirt_edge"):
        x = a
        while x < b - 0.2:
            L_ = min(2.0, b - x); xm = x + L_ / 2
            c = Ln.uv(xm, off, top(xm))
            t = Ln.tan(xm)
            s.decals.append(dict(k=kind, at=[c[0], c[1], c[2]], up=[0, 0, 1], along=[t[0], t[1], 0], size=[L_ + 0.3, 0.6, 0.5]))
            x += L_

    # ---------------------------------------------------------- 참배 돌계단
    def sando(s, pid, s0, s1):
        """石段: 앞돌(蹴上石, 화강석 0.30 깊이, 2~3 조각) + 뒤 敷石 판 + 양옆 袖石 + 서쪽 물길(階段側溝).
        첫 단은 골목 가장자리(골목 가운데가 아니라)에서 시작, 마지막 단은 블록아웃 계단 격자와 같은 높이·자리로 이어짐."""
        P = s.paths[pid]; w = P["w"]; hw = w / 2
        A = np.asarray(P["pts"][1], float); B = np.asarray(P["pts"][0], float)     # 아래 → 위
        Ln = Line([A, B])
        n_c = max(1, int(round(abs(B[2] - A[2]) / 0.165)))
        run_c = Ln.L / n_c; rise_c = (B[2] - A[2]) / n_c
        k_end = int(round(s1 / run_c))                    # 블록아웃 계단과 만나는 경계(단 번호)
        y_end = k_end * run_c; z_end = A[2] + k_end * rise_c + 0.02
        lane_hw = s.paths["L26"]["w"] / 2
        y0 = lane_hw + 0.14                               # 골목 가장자리
        z0 = A[2] + 0.03
        n = max(1, int(round((z_end - z0) / 0.165)))
        rise = (z_end - z0) / n; run = (y_end - y0) / n
        rg = s.rng("sando", pid)
        ax = frame(Ln.tan(1.0))
        chan_w = 0.22
        xL, xR = -hw + chan_w + 0.08, hw                 # 왼쪽(서쪽, off +) = 물길. Line 의 왼쪽 법선 확인
        nrm = Ln.nor(1.0)
        west = 1 if nrm[0] < 0 else -1                    # 서쪽(x−)이 off 의 어느 부호인가
        o_ch = west * (hw - chan_w / 2 - 0.04)            # 물길 가운데
        o_in, o_out = (-hw, hw - chan_w - 0.08) if west > 0 else (-hw + chan_w + 0.08, hw)
        tops = []
        for k in range(n):
            ya = y0 + k * run; yb = ya + run; T = z0 + (k + 1) * rise
            tops.append((ya, yb, T))
            # 앞돌: 폭을 2~3 조각
            cuts = [o_in, o_out]
            m_ = rg.integers(1, 3)
            for _ in range(m_): cuts.append(rg.uniform(o_in + 0.6, o_out - 0.6))
            cuts = sorted(cuts)
            for p0, p1 in zip(cuts, cuts[1:]):
                c = Ln.uv(ya + 0.15, (p0 + p1) / 2, (T + T - rise - SINK) / 2)
                bbox(s.m, "F_granite~v", c, ax, (0.15 - 0.004, (p1 - p0) / 2 - 0.004, (rise + SINK) / 2), 0.022,
                     tint(rg, 1.0, 0.05, green=rg.random() * 0.3), s.g, rg, 0.003, 0.004)
            # 디딤 敷石: 앞돌 뒤 ~ 다음 앞돌까지, 판 2~4 장
            d0, d1 = ya + 0.30 + 0.008, yb - 0.004
            if d1 - d0 > 0.1:
                xs = [o_in]
                while xs[-1] < o_out - 0.5: xs.append(min(o_out, xs[-1] + rg.uniform(0.6, 1.1)))
                xs[-1] = o_out
                for p0, p1 in zip(xs, xs[1:]):
                    c = Ln.uv((d0 + d1) / 2, (p0 + p1) / 2, T - 0.008 - 0.05)
                    bbox(s.m, "R_ishidan~v", c, ax, ((d1 - d0) / 2 - 0.004, (p1 - p0) / 2 - 0.005, 0.05), 0.014,
                         tint(rg, 0.97, 0.06, green=0.3 + rg.random() * 0.5), s.g, rg, 0.002, 0.004)
                # 줄눈 바닥
                c = Ln.uv((d0 + d1) / 2, (o_in + o_out) / 2, T - 0.03)
                bbox(s.m, "F_joint~v", c, ax, ((d1 - d0) / 2 + 0.01, (o_out - o_in) / 2, 0.02), 0.0, (0.5, 0.5, 0.5, 1))
            # 단 몸통(디딤 밑 채움, 땅 밑까지) — 옆에서 봐도 얇은 판이 뜨지 않게
            gmin = min(s.g(*Ln.uv(y_, o_, 0)[:2]) for y_ in (ya, yb) for o_ in (o_in, o_out))
            zb_ = min(T - rise, gmin) - 0.3
            c = Ln.uv((ya + yb) / 2, (o_in + o_out) / 2, (T - 0.06 + zb_) / 2)
            bbox(s.m, "W_kiso~v", c, ax, (run / 2, (o_out - o_in) / 2, (T - 0.06 - zb_) / 2), 0.0, (0.45, 0.45, 0.44, 0.7))
            # 袖石(양옆, 물길 쪽은 물길 바깥): 단마다 한 개, 단 윗면보다 6 cm 높고 땅에 박힘
            for o_c in ((o_in - 0.1), (hw + 0.1) if west > 0 else (-hw - 0.1)):
                ge = min(s.g(*Ln.uv(ya, o_c, 0)[:2]), s.g(*Ln.uv(yb, o_c, 0)[:2]))
                zb2 = min(T - rise, ge) - SINK
                c = Ln.uv((ya + yb) / 2, o_c, (T + 0.06 + zb2) / 2)
                bbox(s.m, "F_granite~v", c, ax, (run / 2 - 0.004, 0.1, (T + 0.06 - zb2) / 2), 0.02, tint(rg, 0.95, 0.05, green=0.4), s.g, rg, 0.003)
            # 단 끝 이끼·풀
            for sdd in (o_in - 0.26, hw + 0.26):
                if rg.random() < 0.7:
                    q = Ln.uv(ya + rg.uniform(0.1, run - 0.1), sdd, T)
                    s.weeds.append(dict(at=[q[0], q[1], max(s.g(q[0], q[1]), T - rise)], k="grass" if rg.random() < 0.6 else "fern", s=rg.uniform(0.6, 1.2)))
            if rg.random() < 0.5:                                    # 앞돌 아래 모서리 이끼
                q = Ln.uv(ya + 0.02, rg.uniform(o_in + 0.2, o_out - 0.2), T - rise)
                s.weeds.append(dict(at=list(q), k="moss", s=0.7))
        # 물길: 바닥(경사) + 바깥 벽(콘크리트 8 cm). 안쪽 벽 = 앞돌·敷石 옆면
        ys = np.linspace(y0 - 0.1, y_end, 40)
        zl = lambda y: z0 + (y - y0) / (y_end - y0) * (z_end - z0) - 0.10
        Lp = [Ln.uv(y, o_ch + chan_w / 2, zl(y)) for y in ys]; Rp = [Ln.uv(y, o_ch - chan_w / 2, zl(y)) for y in ys]
        strip(s.m, "W_ditch_lid~v", Lp, Rp, (0.33, 0.35, 0.31, 0.6))
        k = 0
        while k < len(ys) - 1:
            ya, yb = ys[k], ys[min(k + 3, len(ys) - 1)]
            ym = (ya + yb) / 2
            wo = o_ch + west * (chan_w / 2 + 0.02)
            c = Ln.uv(ym, wo, (zl(ym) + 0.16 + zl(ym) - 0.25) / 2)
            hh = (0.41) / 2
            # 기울어진 벽 조각: 상자를 계단 경사로 돌림
            t3 = (Ln.uv(yb, wo, zl(yb)) - Ln.uv(ya, wo, zl(ya))); t3 /= np.linalg.norm(t3)
            side = np.array([ax[0, 1], ax[1, 1], 0.0]); up = np.cross(t3, side); up /= np.linalg.norm(up)
            if up[2] < 0: up = -up
            bbox(s.m, "W_ditch_lid~v", c, np.stack([t3, side, up], 1), ((yb - ya) / 2 + 0.002, 0.04, hh), 0.01, (0.47, 0.47, 0.46, 1), s.g)
            k += 3
        # 손잡이(finish.edges 의 rail): 袖石 위 기둥 1.5 m 마다 + 계단 코 선 위 0.85 m 관 하나, 아래 끝은 꺾어 내림
        for e in s.W["finish"]["edges"]:
            if e["path"] != pid or e["cls"] != "rail": continue
            sd = 1 if e["side"] == "L" else -1
            o_r = -sd * (hw + 0.1)                  # edges 의 L·R 은 위→아래 순서 기준, Ln 은 아래→위라 반대
            ya_, yb_ = y0 + 0.25, y_end - 0.05
            nose = lambda y: z0 + (y - y0) / (y_end - y0) * (z_end - z0) + rise * 0.5
            ys_ = np.linspace(ya_, yb_, max(2, int((yb_ - ya_) / 1.5) + 1))
            for y in ys_:
                k_ = min(n - 1, max(0, int((y - y0) / run)))
                base = Ln.uv(y, o_r, z0 + (k_ + 1) * rise + 0.06)
                tube(s.m, "X_handrail~v", base - np.array([0, 0, 0.05]), Ln.uv(y, o_r, nose(y) + 0.85), 0.021, 8, (0.5, 0.5, 0.5, 1))
            A_ = Ln.uv(ya_ - 0.15, o_r, nose(ya_) + 0.85); B_ = Ln.uv(yb_ + 0.4, o_r, nose(yb_ + 0.4) + 0.85)
            tube(s.m, "X_handrail~v", A_, B_, 0.024, 10, (0.5, 0.5, 0.5, 1))
            tube(s.m, "X_handrail~v", A_ + np.array([0, 0, 0.012]), A_ - np.array([0, 0, 0.25]), 0.024, 10, (0.5, 0.5, 0.5, 1))
        s.ztop[pid] = lambda y: z0 + max(0, min(n, math.ceil((y - y0) / run))) * rise if y > y0 else z0
        s.cuts.append(dict(kind="lane", pid=pid, s0=0.0, s1=y_end, line=Ln, hw=hw))
        s.stairs[pid] = dict(y0=y0, run=run, rise=rise, n=n)

    # ---------------------------------------------------------- 옹벽
    def walls(s):
        R = s.W["retaining"]
        out = []
        for i, w in enumerate(R):
            P = np.asarray(w["pts"], float)
            if len(P) < 2: continue
            inside = np.mean([in_poly(p, s.poly) for p in P[:, :2]])
            if inside < 0.5: continue
            out.append(i)
            s._wall(i, w)
        return out

    def _wall(s, i, w):
        rg = s.rng("wall", i)
        P = np.asarray(w["pts"], float)[:, :2]; top = np.asarray(w["top"], float); bot = np.asarray(w["bot"], float) - WALL_SINK
        if w.get("curved") and len(P) > 3:
            sm = kit.smooth(np.column_stack([P, top, bot]), 2); P, top, bot = sm[:, :2], sm[:, 2], sm[:, 3]
        Ln = Line(np.column_stack([P, top]))
        L = Ln.L
        if L < 0.3: return
        topf = lambda x: float(np.interp(x, Ln.S, top[:len(Ln.S)] if len(top) >= len(Ln.S) else np.interp(Ln.S, np.linspace(0, L, len(top)), top)))
        botf = lambda x: float(np.interp(x, Ln.S, bot[:len(Ln.S)] if len(bot) >= len(Ln.S) else np.interp(Ln.S, np.linspace(0, L, len(bot)), bot)))
        hi = w["hi"]
        face = lambda x: -hi * Ln.nor(x)                # 벽면이 보는 쪽(낮은 쪽)
        kind = w["kind"]
        batter = 0.08 if kind == "kenchi" else 0.12     # 높이 1 m 당 뒤로 눕는 양(法勾配)

        def fp(x, z, out=0.0):
            """벽면 위 점: 호 x, 높이 z, 앞으로 out."""
            zb = botf(x)
            base = Ln.at(x)[:2] - face(x) * batter * max(0.0, min(z, topf(x)) - zb - WALL_SINK)
            q = base + face(x) * out
            return np.array([q[0], q[1], z])
        # 뒤판(어두운 흙·모르타르): 돌 틈으로 보이는 면, 돌 앞면보다 4 cm 뒤
        xs = np.linspace(0, L, max(2, int(L / 0.25) + 1))
        Lp = [fp(x, botf(x), -0.04) for x in xs]; Up = [fp(x, topf(x), -0.04) for x in xs]
        for k in range(len(xs) - 1):
            Q = np.array([Lp[k], Lp[k + 1], Up[k + 1], Up[k]])
            n_ = np.cross(Q[1] - Q[0], Q[2] - Q[0])
            T = [[0, 1, 2], [0, 2, 3]] if np.dot(n_[:2], face(xs[k])) > 0 else [[0, 2, 1], [0, 3, 2]]
            s.m.add("F_joint~v", Q, T, (0.45, 0.47, 0.42, 1), np.array([0.5, 0.5, 0.8, 0.8]))
        # 윗면(갓): 면에서 몸통 쪽 0.6 m
        cap_t = 0.6
        for k in range(len(xs) - 1):
            a, b = xs[k], xs[k + 1]
            Q = np.array([fp(a, topf(a), -0.02), fp(b, topf(b), -0.02), fp(b, topf(b), -cap_t), fp(a, topf(a), -cap_t)])
            T = [[0, 1, 2], [0, 2, 3]] if np.cross(Q[1] - Q[0], Q[2] - Q[0])[2] > 0 else [[0, 2, 1], [0, 3, 2]]
            s.m.add("T_terrace~v", Q, T, (0.5, 0.5, 0.5, 1))
        green = lambda z, x: float(np.clip(1.0 - (z - botf(x) - WALL_SINK) / 0.9, 0, 1))
        if kind == "kenchi":
            s._kenchi(fp, L, topf, botf, rg, green, face)
        else:
            s._ishizumi(fp, L, topf, botf, rg, green, face, Ln)
        # 갓·윗단
        cap = w.get("cap")
        if cap == "block":
            s._blocks(Ln, fp, L, topf, rg, face)
        elif kind == "kenchi" or cap == "none":
            s._coping(Ln, fp, L, topf, rg, face)
        if cap == "fence" and w.get("rail"):
            s._rail(w["rail"], Ln, fp, L, topf, rg, face)
        # 물빼기 구멍(水抜き穴): 염화비닐 관 + 물때 데칼
        nh = int(w.get("drain_holes") or 0)
        for j in range(nh):
            x = L * (j + 0.5) / nh
            zb = botf(x) + WALL_SINK; zt = topf(x)
            zh = min(zb + 0.35, zt - 0.25)
            if zh < zb + 0.12: continue
            A_ = fp(x, zh, -0.05); B_ = fp(x, zh - 0.02, 0.05)
            tube(s.m, "X_pvc~v", A_, B_, 0.045, 10, (0.55, 0.55, 0.53, 1), caps=False)
            tube(s.m, "F_hole~v", fp(x, zh, -0.02), fp(x, zh - 0.004, 0.02), 0.036, 10, (0.2, 0.2, 0.2, 1))
            c = fp(x, (zh + zb) / 2 - 0.05, 0.0); f = face(x)
            s.decals.append(dict(k="stain", at=list(c), up=[f[0], f[1], 0], along=list(Ln.tan(x)) + [0], size=[0.32, 0.4, zh - zb + 0.35]))
        # 벽 밑 이끼 띠 + 풀 포기 + 자갈
        x = 0.0
        while x < L - 0.2:
            L_ = min(2.2, L - x); xm = x + L_ / 2; f = face(xm)
            c = fp(xm, botf(xm) + WALL_SINK + 0.25, 0.02)
            s.decals.append(dict(k="moss_band", at=list(c), up=[f[0], f[1], 0], along=list(Ln.tan(xm)) + [0], size=[L_ + 0.2, 0.5, 0.9]))
            x += L_
        x = rg.uniform(0.1, 0.5)
        while x < L - 0.1:
            f = face(x); q = fp(x, 0, 0.0)[:2] + f * rg.uniform(0.04, 0.16)
            g = s.g(q[0], q[1])
            if abs(g - (botf(x) + WALL_SINK)) < 0.35:
                s.weeds.append(dict(at=[q[0], q[1], g], k=rg.choice(["grass", "grass", "fern", "moss"]), s=rg.uniform(0.6, 1.3)))
            x += rg.uniform(0.25, 1.1)
        s.cuts.append(dict(kind="wall", pts=[list(Ln.at(x)[:2]) for x in np.linspace(0, L, max(2, int(L / 0.4) + 1))],
                           z0=float(min(bot)) - 0.5, z1=float(max(top)) + 1.6))

    def _ishizumi(s, fp, L, topf, botf, rg, green, face, Ln):
        """막돌 쌓기(野面積み 풍 布積み): 켜 높이 0.22~0.34, 돌 길이 0.25~0.5, 앞으로 0~3 cm 들쭉날쭉."""
        zb_min = min(botf(x) for x in np.linspace(0, L, 12))
        z = zb_min
        row = 0
        while True:
            zt_max = max(topf(x) for x in np.linspace(0, L, 12))
            if z > zt_max - 0.06: break
            hc = rg.uniform(0.22, 0.34)
            x = rg.uniform(-0.15, 0.0) if row % 2 else rg.uniform(-0.3, -0.12)
            while x < L:
                ls = rg.uniform(0.25, 0.5)
                x0, x1 = max(0.0, x), min(L, x + ls)
                if x1 - x0 < 0.06: x += ls; continue
                xm = (x0 + x1) / 2
                zt = topf(xm); zbb = botf(xm)
                z0_, z1_ = max(z, zbb - 0.02), min(z + hc, zt - 0.015)
                if z1_ - z0_ > 0.05:
                    out = rg.uniform(0.0, 0.012)
                    c = fp(xm, (z0_ + z1_) / 2, out - 0.06)
                    f = face(xm); t = Ln.tan(xm)
                    ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                    gr = green((z0_ + z1_) / 2, xm)
                    P = fieldstone(c, ax, ((x1 - x0) / 2 + 0.01, 0.08, (z1_ - z0_) / 2 + 0.01), rg, n=int(rg.integers(7, 10)))
                    hull(s.m, "W_ishizumi~v", P, tint(rg, 1.05, 0.07, green=gr * 0.5 + rg.random() * 0.15), s.g)
                x += ls + 0.008
            z += hc + 0.008
            row += 1

    def _kenchi(s, fp, L, topf, botf, rg, green, face):
        """間知石 谷積: 마름모(45°) 돌 한 변 0.33, 앞면 조금 볼록, 모서리 2.5 cm."""
        a = 0.33; d = a * math.sqrt(2)
        zb_min = min(botf(x) for x in np.linspace(0, L, 12)); zt_max = max(topf(x) for x in np.linspace(0, L, 12))
        r = 0
        z = zb_min
        while z < zt_max + d / 2:
            x = (d / 2 if r % 2 else 0.0)
            while x < L + d / 2:
                xm = min(max(x, 0.0), L)
                zt = topf(xm) - 0.12; zbb = botf(xm)
                if zbb - d / 2 < z < zt:
                    # 마름모를 벽 안 범위로 잘라 4~6각 점 모음
                    pts2 = []
                    for (du, dz) in ((0, d / 2), (d / 2, 0), (0, -d / 2), (-d / 2, 0)):
                        pts2.append((x + du * 0.94, z + dz * 0.94))
                    pts2 = [(min(max(u, 0.0), L), min(max(v, zbb), zt)) for (u, v) in pts2]
                    P = []
                    for (u, v) in pts2:
                        for o in (-0.12, 0.0):
                            P.append(fp(u, v, o + (0.012 if o == 0 else 0)))
                    cc = fp(min(max(x, 0.0), L), min(max(z, zbb), zt), 0.02)       # 앞면 볼록
                    P.append(cc)
                    P = np.asarray(P)
                    if np.ptp(P[:, 2]) > 0.04 and np.ptp(P[:, :2], axis=0).max() > 0.04:
                        gr = green(z, xm)
                        hull(s.m, "W_kenchi~v", P, tint(rg, 1.0, 0.05, green=gr * 0.8), s.g)
                x += d
            z += d / 2
            r += 1

    def _coping(s, Ln, fp, L, topf, rg, face):
        """天端 콘크리트 갓(폭 0.3, 두께 0.12, 1.5 m 마다 줄눈)."""
        x = 0.0
        while x < L - 0.05:
            L_ = min(1.5, L - x); xm = x + L_ / 2; f = face(xm); t = Ln.tan(xm)
            c = fp(xm, topf(xm) - 0.04, -0.13)
            ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
            bbox(s.m, "W_kiso~v", c, ax, (L_ / 2 - 0.004, 0.16, 0.07), 0.012, tint(rg, 1.0, 0.03), None)
            x += L_

    def _blocks(s, Ln, fp, L, topf, rg, face):
        """コンクリートブロック 2 켜(390×190×150, 줄눈 1 cm) + 笠木."""
        for crs in range(2):
            x = -0.2 if crs % 2 else 0.0
            while x < L - 0.02:
                x0, x1 = max(0.0, x), min(L, x + 0.39)
                if x1 - x0 > 0.05:
                    xm = (x0 + x1) / 2; f = face(xm); t = Ln.tan(xm)
                    zt = topf(xm)
                    c = fp(xm, zt + 0.1 + crs * 0.2, -0.18)
                    ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                    bbox(s.m, "W_block_wall~v", c, ax, ((x1 - x0) / 2 - 0.005, 0.075, 0.095), 0.008, tint(rg, 1.0, 0.035, green=0.3 if crs == 0 else 0), s.g)
                x += 0.40
        x = 0.0
        while x < L - 0.02:
            L_ = min(0.6, L - x); xm = x + L_ / 2; f = face(xm); t = Ln.tan(xm)
            c = fp(xm, topf(xm) + 0.42, -0.18)
            ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
            bbox(s.m, "W_block_wall~v", c, ax, (L_ / 2 - 0.003, 0.095, 0.025), 0.01, tint(rg, 1.08, 0.02), None)
            x += L_
        # 바닥에서 블록담 밑(갓 위)은 흙 → 풀
        for x in np.arange(0.3, L, 0.9):
            q = fp(x, topf(x), -0.35)
            if rg.random() < 0.5: s.weeds.append(dict(at=list(q), k="grass", s=rg.uniform(0.5, 1.0)))

    def _rail(s, typ, Ln, fp, L, topf, rg, face):
        if typ == "ishi_saku":
            gap = 1.2; nposts = max(2, int(round(L / gap)) + 1)
            xs = np.linspace(0.12, L - 0.12, nposts)
            for x in xs:
                f = face(x); t = Ln.tan(x)
                base = fp(x, topf(x), -0.11)
                ax = np.stack([np.array([t[0], t[1], 0]), np.array([-f[0], -f[1], 0]), np.array([0, 0, 1.0])], 1)
                P = bevel_pts(base + np.array([0, 0, 0.35]), ax, (0.085, 0.085, 0.65), 0.012)
                P[P[:, 2] > base[2] + 0.9] += np.array([0, 0, 0])
                top_pt = base + np.array([0, 0, 1.06])
                hull(s.m, "X_ishi_saku~v", np.vstack([P, [top_pt]]), tint(rg, 1.0, 0.05, green=0.3), s.g)
            for zz in (0.4, 0.78):
                for a, b in zip(xs, xs[1:]):
                    A_ = fp(a, topf(a), -0.11) + np.array([0, 0, zz]); B_ = fp(b, topf(b), -0.11) + np.array([0, 0, zz])
                    t3 = B_ - A_; Lb = np.linalg.norm(t3); t3 /= Lb
                    f = face((a + b) / 2); side = np.array([-f[0], -f[1], 0.0]); up = np.cross(t3, side)
                    if up[2] < 0: up = -up
                    bbox(s.m, "X_ishi_saku~v", (A_ + B_) / 2, np.stack([t3, side, up], 1), (Lb / 2 - 0.08, 0.045, 0.05), 0.01, tint(rg, 1.0, 0.04, green=0.2))
        else:      # 鋼管 손잡이·파이프 난간
            h = 0.85 if typ == "handrail" else 1.1
            gap = 1.5 if typ == "handrail" else 2.0
            xs = np.linspace(0.1, L - 0.1, max(2, int(round(L / gap)) + 1))
            col = (0.5, 0.52, 0.5, 1) if typ != "pipe_green" else (0.5, 0.5, 0.5, 1)
            mat = "X_%s~v" % typ
            tops = [fp(x, topf(x), -0.15) for x in xs]
            for p in tops:
                tube(s.m, mat, p - np.array([0, 0, 0.15]), p + np.array([0, 0, h]), 0.024, 8, col)
                bbox(s.m, mat, p + np.array([0, 0, 0.004]), np.eye(3), (0.06, 0.06, 0.006), 0.003, col)       # 받침판
            for zz in ([h] if typ == "handrail" else [h, h * 0.5]):
                for a, b in zip(tops, tops[1:]):
                    tube(s.m, mat, a + np.array([0, 0, zz]), b + np.array([0, 0, zz]), 0.024, 8, col)

    # ---------------------------------------------------------- 현관 접근(approaches): 계단·층계참·土間コン·포치
    def approaches(s):
        n = 0
        for i, ap in enumerate(s.W.get("approaches", [])):
            a0 = ap.get("a")
            if not a0 or not in_poly(a0[:2], s.poly): continue
            rg = s.rng("ap", i)
            pts = []
            for sg in ap.get("segs") or [dict(kind="stairs", a=ap["a"], b=ap["b"], w=ap["w"], steps=ap["steps"])]:
                A = np.asarray(sg["a"], float); B = np.asarray(sg["b"], float); w = sg["w"]
                d = B[:2] - A[:2]; L = float(np.linalg.norm(d))
                if L < 1e-3: continue
                ax = frame(d)
                pts += [list(A[:2]), list(B[:2])]
                if sg["kind"] == "stairs" and sg["steps"] > 0:
                    k = sg["steps"]
                    for j in range(k):
                        p0 = A + (B - A) * (j / k); p1 = A + (B - A) * ((j + 1) / k)
                        top = A[2] + (B[2] - A[2]) * ((j + 1) / k) if B[2] > A[2] else A[2] + (B[2] - A[2]) * (j / k)
                        gz = min(s.g(*p0[:2]), s.g(*p1[:2]), min(A[2], B[2])) - SINK
                        lo_end = p0 if B[2] > A[2] else p1                     # 앞(낮은 쪽) 끝에 2 cm 코(段鼻)
                        c = (p0 + p1) / 2
                        c[:2] += (c[:2] - lo_end[:2]) / max(np.linalg.norm(c[:2] - lo_end[:2]), 1e-6) * 0.0
                        half_run = L / k / 2 + 0.015
                        bbox(s.m, "W_steps~v", np.array([c[0], c[1], (top + gz) / 2]), ax, (half_run, w / 2, (top - gz) / 2), 0.012,
                             tint(rg, 1.0, 0.025), s.g)
                    if ap.get("handrail"):
                        nn = np.array([-d[1], d[0]]) / L * (w / 2 + 0.06)
                        for sd in (1,):
                            P0 = np.array([A[0] + nn[0], A[1] + nn[1], A[2]]); P1 = np.array([B[0] + nn[0], B[1] + nn[1], B[2]])
                            for q in (P0, P1, (P0 + P1) / 2):
                                tube(s.m, "X_handrail~v", q - np.array([0, 0, 0.1]), q + np.array([0, 0, 0.85]), 0.022, 8, (0.5, 0.5, 0.5, 1))
                            tube(s.m, "X_handrail~v", P0 + np.array([0, 0, 0.85]), P1 + np.array([0, 0, 0.85]), 0.024, 8, (0.5, 0.5, 0.5, 1))
                elif sg["kind"] in ("landing", "walk"):
                    z = max(A[2], B[2])
                    gz = min(s.g(*A[:2]), s.g(*B[:2]), z) - SINK
                    c = (A + B) / 2
                    bbox(s.m, "W_doma~v", np.array([c[0], c[1], (z + 0.02 + gz) / 2]), ax, (L / 2 + 0.02, w / 2, (z + 0.02 - gz) / 2), 0.012, tint(rg, 1.0, 0.03), s.g)
            po = ap.get("porch")
            if po:
                c = np.asarray(po["c"], float); dv = np.asarray(po["dir"], float)
                gz = min(s.g(*c), po["z"]) - 0.3
                bbox(s.m, "W_porch~v", np.array([c[0], c[1], (po["z"] + gz) / 2]), frame(dv), (po["d"] / 2, po["w"] / 2, (po["z"] - gz) / 2), 0.015, tint(rg, 1.0, 0.03), s.g)
                pts.append(list(c))
            if pts:
                s.cuts.append(dict(kind="wall", pts=pts, z0=min(p_[2] for p_ in [ap["a"]]) - 1.0, z1=ap["door"][2] + 1.2 if ap.get("door") else 30, r=0.6))
            n += 1
        return n

    # ---------------------------------------------------------- 자갈(벽 밑·연석 밖)
    def pebbles(s):
        rg = s.rng("pebbles")
        k = 0
        for wd in list(s.weeds):
            if wd["k"] == "moss": continue
            for _ in range(rg.integers(2, 6)):
                q = np.asarray(wd["at"][:2]) + rg.normal(0, 0.12, 2)
                z = s.g(q[0], q[1]) if abs(s.g(q[0], q[1]) - wd["at"][2]) < 0.2 else wd["at"][2]
                r = rg.uniform(0.012, 0.032)
                P = bevel_pts((q[0], q[1], z + r * 0.1), frame((math.cos(k), math.sin(k))), (r, r * rg.uniform(0.7, 1), r * 0.55), r * 0.45, rg, r * 0.2)
                hull(s.m, "F_pebble~v", P, tint(rg, 1.15, 0.12), None)
                k += 1
        return k

    # ---------------------------------------------------------- 블록아웃 자르기
    def cut_blockout(s):
        mesh_dir = os.path.join(DATA, "mesh")
        for nm in ("SM_Terrain", "SM_Paths", "SM_Walls"):
            fresh(os.path.join(mesh_dir, nm + ".glb"))
        lanes = [c for c in s.cuts if c["kind"] == "lane"]
        walls = [c for c in s.cuts if c["kind"] == "wall"]

        def seg_d(Q, A, B):
            ab = B - A; t = np.clip(((Q - A) @ ab) / max(ab @ ab, 1e-12), 0, 1)
            return np.hypot(*(Q - (A + t[:, None] * ab)).T)

        def in_lane(D, extra, zband):
            hit = np.zeros(len(D), bool)
            for c in lanes:
                Ln = c["line"]
                d = np.full(len(D), 1e9); sx = np.zeros(len(D))
                for k in range(len(Ln.P) - 1):
                    A, B = Ln.P[k, :2], Ln.P[k + 1, :2]; ab = B - A; L2 = ab @ ab
                    t = np.clip(((D[:, :2] - A) @ ab) / max(L2, 1e-12), 0, 1)
                    dd = np.hypot(*(D[:, :2] - (A + t[:, None] * ab)).T)
                    better = dd < d; d = np.where(better, dd, d); sx = np.where(better, Ln.S[k] + t * np.sqrt(L2), sx)
                zc = np.array([Ln.at(v)[2] for v in sx]) if len(D) < 4000 else np.interp(sx, Ln.S, Ln.P[:, 2])
                ok = (d < c["hw"] + extra) & (sx >= c["s0"] - 0.05) & (sx <= c["s1"] + 0.05) & (D[:, 2] > zc - zband[0]) & (D[:, 2] < zc + zband[1])
                hit |= ok
            return hit

        def in_wall(D):
            hit = np.zeros(len(D), bool)
            for c in walls:
                P = np.asarray(c["pts"], float)
                d = np.full(len(D), 1e9)
                for k in range(len(P) - 1): d = np.minimum(d, seg_d(D[:, :2], P[k], P[k + 1]))
                hit |= (d < c.get("r", 0.75)) & (D[:, 2] > c["z0"]) & (D[:, 2] < c["z1"])
            return hit

        box = np.asarray(s.poly)
        bx0, by0 = box.min(0) - 1; bx1, by1 = box.max(0) + 1

        def near(D): return (D[:, 0] > bx0) & (D[:, 0] < bx1) & (D[:, 1] > by0) & (D[:, 1] < by1)

        def drop_paths(D, mname=""):
            m = near(D); out = np.zeros(len(D), bool)
            if m.any(): out[m] = in_lane(D[m], 0.45, (0.6, 2.2))
            return out

        def drop_walls(D, mname=""):
            m = near(D); out = np.zeros(len(D), bool)
            if not m.any(): return out
            if mname.startswith("X_"):                 # 난간은 구역 안이면 전부 지우고 마감 쪽에서 다시(벽·계단 따라)
                out[m] = np.array([in_poly(p[:2], s.poly) for p in D[m]])
            else:
                out[m] = in_lane(D[m], 0.10, (0.6, 0.35)) | in_wall(D[m])
            return out

        def press(D):
            """땅 격자 정점을 길·계단 마감 밑으로(길 폭 + 0.15 안): 윗면 − 6 cm(계단은 아랫단 윗면 기준)."""
            z = np.full(len(D), np.nan)
            m = near(D)
            for c in lanes:
                Ln = c["line"]; f = s.ztop.get(c["pid"])
                for i in np.where(m)[0]:
                    sx, off = Ln.project(D[i, :2])
                    if abs(off) > c["hw"] + 0.15 or not (c["s0"] - 0.3 <= sx <= c["s1"] + 0.05): continue
                    lim = (f(sx) if f else Ln.at(sx)[2]) - 0.06
                    if c["pid"] in s.stairs: lim -= s.stairs[c["pid"]]["rise"]
                    z[i] = lim if np.isnan(z[i]) else min(z[i], lim)
            return z

        st = {}
        p = os.path.join(mesh_dir, "SM_Terrain.glb")
        done = []
        if os.path.exists(p): st["SM_Terrain(눌림)"] = kit.clamp_glb(p, press)
        for nm, fn in (("SM_Paths", drop_paths), ("SM_Walls", drop_walls)):
            p = os.path.join(mesh_dir, nm + ".glb")
            if os.path.exists(p): st[nm] = kit.cut_glb(p, fn)
        return st

    def table(s):
        cuts = []
        for c in s.cuts:
            if c["kind"] == "lane": cuts.append(dict(kind="lane", pid=c["pid"], s0=c["s0"], s1=c["s1"], hw=c["hw"]))
            else: cuts.append(dict(kind="wall", pts=c["pts"], z0=c["z0"], z1=c["z1"], r=c.get("r", 0.75)))
        r = lambda v: [round(float(x), 3) for x in v]
        return dict(zone=s.name, note=s.spec["note"], poly=s.spec["poly"],
                    decals=[dict(d, at=r(d["at"]), up=r(d["up"]), along=r(d["along"]), size=r(d["size"])) for d in s.decals],
                    weeds=[dict(w, at=r(w["at"]), s=round(float(w["s"]), 2)) for w in s.weeds], cuts=cuts)


def fresh(p):
    """블록아웃 원본 지키기: 처음 보는 파일이면 _orig/ 에 복사, 이미 우리가 자른 파일이면 원본으로 되돌림(여러 번 돌려도 같은 결과)."""
    if not os.path.exists(p): return
    od = os.path.join(DATA, "finish", "_orig"); os.makedirs(od, exist_ok=True)
    o = os.path.join(od, os.path.basename(p)); mk = o + ".mark"
    if os.path.exists(mk) and open(mk).read() == _sig(p) and os.path.exists(o): shutil.copy2(o, p)
    else: shutil.copy2(p, o)


def _sig(p):
    return hashlib.md5(open(p, "rb").read()).hexdigest()


def mark(p):
    o = os.path.join(DATA, "finish", "_orig", os.path.basename(p))
    if os.path.exists(o): open(o + ".mark", "w").write(_sig(p))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--zone")
    ap.add_argument("--no-cut", action="store_true")
    a = ap.parse_args()
    W = json.load(open(WJ, encoding="utf-8"))
    gnd = Ground()
    out = os.path.join(DATA, "finish"); os.makedirs(out, exist_ok=True)
    for name, spec in ZONES.items():
        if a.zone and a.zone != name: continue
        z = Zone(name, spec, W, gnd)
        for pid, (s0, s1) in spec["paths"].items():
            if z.paths[pid]["kind"] in ("sando", "stair"): z.sando(pid, s0, s1)
            else: z.lane(pid, s0, s1)
        wl = z.walls()
        nap = z.approaches()
        npb = z.pebbles()
        kit.write_glb(os.path.join(out, "SM_Finish_%s.glb" % name), z.m)
        json.dump(z.table(), open(os.path.join(out, "finish_%s.json" % name), "w"), ensure_ascii=False, indent=0)
        st = {} if a.no_cut else z.cut_blockout()
        for nm in ("SM_Terrain", "SM_Paths", "SM_Walls"): mark(os.path.join(DATA, "mesh", nm + ".glb"))
        print("[finish] %s: 삼각형 %d, 재질 %d, 옹벽 %d(%s), 데칼 %d, 풀 %d, 자갈 %d, 블록아웃 지움 %s" % (
            name, z.m.tris(), len(z.m.parts), len(wl), wl, len(z.decals), len(z.weeds), npb, st))


if __name__ == "__main__":
    main()
