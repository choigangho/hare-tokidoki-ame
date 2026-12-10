"""걷기 검사(2026-12-09): 굽힌 glb(make_meshes·make_houses 출력)를 사람 크기로 실제로 걸어 본다.
모든 길(world_v10.json paths, 실내·굴 포함)을 0.2 m 씩 나아가며, 사람처럼 길 폭 안에서 옆으로 비켜 가며 걷는다.
  - 발밑: 기울기 50° 안의 면 중 지금 발에서 +0.48 m(계단 턱) 아래 가장 높은 것. 더 높으면 턱오르기(1.28 m 까지).
  - 몸: 웅크리고 옆걸음해도(반지름 0.19, 높이 0.84) 걸리면 '막힘'. 서서 못 가면 '웅크림', 반지름 0.3 이 안 되면 '옆걸음'(게임이 자동으로 해 줌 → 참고만).
문제(blocked·step·drop)와 참고(crouch·narrow·mantle·ladder)를 나눠 보고.
사용: python3 walk.py <glb 폴더> [world.json] [--json out.json]
설치 필요 없음(numpy 만). 언리얼 캡슐(반지름 0.3, 높이 1.75, 턱 0.45)과 같게 맞춤."""
import json, struct, sys, math
import numpy as np

CELL = 0.2
# 언리얼 플레이어(AsaCharacter.cpp·AsaBody.cpp)와 같은 값
STEP_UP = 0.48            # MaxStepHeight 48
MANTLE = 1.28             # TryMantle 턱오르기 30~128 cm
R_WALK, R_NARROW = 0.30, 0.19   # 보통 반지름 30, 틈에서 옆걸음 19
H_STAND, H_CROUCH = 1.78, 0.84  # 서기(그 아래면 자동 웅크림), 웅크린 높이
FALL_OK = 1.0             # 이보다 높이 떨어지면 '낙차'(飛び降り 길은 2.5 m 까지 허용)
FLOOR_NZ = math.cos(math.radians(50))   # WalkableFloorAngle 50
import os as _os
TRACE = _os.environ.get("WALK_TRACE")      # 길 id: 그 길 걸음마다 자리·높이 출력(디버그)


def read_glb(p):
    b = open(p, "rb").read(); L = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + L]); off = 20 + L
    bl = struct.unpack("<I", b[off:off + 4])[0]; B = b[off + 8:off + 8 + bl]
    def acc(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        n = {"SCALAR": 1, "VEC3": 3, "VEC2": 2}[a["type"]]; dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        arr = np.frombuffer(B[o:o + a["count"] * n * np.dtype(dt).itemsize], dt)
        return arr.reshape(-1, n) if n > 1 else arr
    out = []
    for m in J["meshes"]:
        for pr in m["primitives"]:
            P = acc(pr["attributes"]["POSITION"]).astype(float); I = acc(pr["indices"]).reshape(-1, 3)
            name = J["materials"][pr["material"]].get("name", "?") if "material" in pr else "?"
            xyz = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)
            out.append((name, xyz[I]))
    return out


def sample_tris(T, spacing, edge=None):
    """삼각형마다 넓이에 맞춰 점 뿌리기(꼭짓점·가운데 포함)."""
    a, b, c = T[:, 0], T[:, 1], T[:, 2]
    area = 0.5 * np.linalg.norm(np.cross(b - a, c - a), axis=1)
    n = np.clip((area / (spacing * spacing)).astype(int), 0, 60000) + 1     # 큰 판(복도 바닥 한 장 90 m²)도 빈틈없이 — 4000 에서 잘리면 검사기가 바닥에 구멍을 봄
    idx = np.repeat(np.arange(len(T)), n)
    r1 = np.random.default_rng(1).random(len(idx)); r2 = np.random.default_rng(2).random(len(idx))
    s = np.sqrt(r1); u = 1 - s; v = s * (1 - r2); w = s * r2
    pts = a[idx] * u[:, None] + b[idx] * v[:, None] + c[idx] * w[:, None]
    P_ = [pts, a, b, c, (a + b + c) / 3]; I_ = [idx] + [np.arange(len(T))] * 4
    if edge:                                  # 가는 삼각형(바닥 판 띠 0.25 m × 9 m 등)은 넓이로 뿌린 점이 성겨 구멍처럼 보임 → 변을 따라 edge m 마다
        for p0, p1 in ((a, b), (b, c), (c, a)):
            L = np.linalg.norm(p1 - p0, axis=1); n_ = np.clip((L / edge).astype(int), 0, 400)
            k = np.repeat(np.arange(len(T)), n_)
            if not len(k): continue
            t = (np.concatenate([np.arange(1, m + 1) for m in n_]) / np.repeat(n_ + 1, n_))[:, None]
            P_.append(p0[k] + (p1[k] - p0[k]) * t); I_.append(k)
    return np.concatenate(P_), np.concatenate(I_)


class Bins:
    def __init__(s, pts, x0, y0, nx, ny, extra=None):
        ix = np.floor((pts[:, 0] - x0) / CELL).astype(np.int64); iy = np.floor((pts[:, 1] - y0) / CELL).astype(np.int64)
        ok = (ix >= 0) & (ix < nx) & (iy >= 0) & (iy < ny)
        key = ix[ok] * ny + iy[ok]; o = np.argsort(key, kind="stable")
        s.key = key[o]; s.z = pts[ok][o, 2]; s.xy = pts[ok][o, :2]; s.extra = None if extra is None else extra[ok][o]
        s.x0, s.y0, s.nx, s.ny = x0, y0, nx, ny
    def at(s, x, y, r=0.0):
        ix0 = int(math.floor((x - r - s.x0) / CELL)); ix1 = int(math.floor((x + r - s.x0) / CELL))
        iy0 = int(math.floor((y - r - s.y0) / CELL)); iy1 = int(math.floor((y + r - s.y0) / CELL))
        sl = []
        for ix in range(ix0, ix1 + 1):
            k0 = ix * s.ny + iy0; k1 = ix * s.ny + iy1
            a = np.searchsorted(s.key, k0); b = np.searchsorted(s.key, k1, side="right")
            if b > a: sl.append(np.arange(a, b))
        if not sl: return np.zeros(0), None
        j = np.concatenate(sl)
        d = s.xy[j] - (x, y); j = j[(d * d).sum(1) <= r * r + 1e-9]     # 진짜 원
        return s.z[j], (s.extra[j] if s.extra is not None else None)


def load(mdir, D):
    floor_T, floor_m, solid_T, solid_m = [], [], [], []
    import glob as _g, os as _o
    fin = sorted(_g.glob(_o.path.join(mdir, "..", "finish", "SM_Finish_*.glb")))     # 마감 구역 조각도(블록아웃은 그 자리에서 잘려 있음)
    for f in ["SM_Terrain", "SM_Paths", "SM_Walls", "SM_Buildings", "SM_Houses", "SM_Interiors"] + [_o.path.relpath(q, mdir)[:-4] for q in fin]:
        try: parts = read_glb(f"{mdir}/{f}.glb")
        except FileNotFoundError: continue
        for name, T in parts:
            nrm = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); L = np.linalg.norm(nrm, axis=1) + 1e-12; nz = np.abs(nrm[:, 2]) / L
            fl = nz >= FLOOR_NZ
            floor_T.append(T[fl]); floor_m += [f + ":" + name] * int(fl.sum())
            solid_T.append(T); solid_m += [f + ":" + name] * len(T)
    floor_T = np.concatenate(floor_T); solid_T = np.concatenate(solid_T)
    floor_m = np.array(floor_m); solid_m = np.array(solid_m)
    NP = list(D["paths"])
    for q_ in (_o.path.join(mdir, "interiors_out.json"), _o.path.join(mdir, "..", "interiors_out.json")):   # 실내 계단(표 stairs)도 '가까운 곳'에(빠지면 계단 삼각형이 버려져 가짜 낙차)
        if _o.path.exists(q_):
            NP += [P for P in json.load(open(q_)).get("paths", []) if P.get("pts")]; break
    pts_all = np.concatenate([np.asarray(P["pts"], float)[:, :2] for P in NP])
    x0, y0 = pts_all.min(0) - 5; x1, y1 = pts_all.max(0) + 5
    nx, ny = int((x1 - x0) / CELL) + 1, int((y1 - y0) / CELL) + 1
    near = np.zeros((nx, ny), bool)
    for P in NP:
        q = np.asarray(P["pts"], float)
        for a, b in zip(q, q[1:]):
            n = max(1, int(np.linalg.norm(b[:2] - a[:2]) / 0.5))
            for t in np.linspace(0, 1, n + 1):
                c = a[:2] + (b[:2] - a[:2]) * t; r = P["w"] / 2 + 2
                i0, i1 = int((c[0] - r - x0) / CELL), int((c[0] + r - x0) / CELL); j0, j1 = int((c[1] - r - y0) / CELL), int((c[1] + r - y0) / CELL)
                near[max(0, i0):i1 + 1, max(0, j0):j1 + 1] = True
    def keep_near(T):
        lo = T.min(1); hi = T.max(1)
        i0 = np.clip(((lo[:, 0] - x0) / CELL).astype(int), 0, nx - 1); i1 = np.clip(((hi[:, 0] - x0) / CELL).astype(int), 0, nx - 1)
        j0 = np.clip(((lo[:, 1] - y0) / CELL).astype(int), 0, ny - 1); j1 = np.clip(((hi[:, 1] - y0) / CELL).astype(int), 0, ny - 1)
        c = (T.mean(1)); ic = np.clip(((c[:, 0] - x0) / CELL).astype(int), 0, nx - 1); jc = np.clip(((c[:, 1] - y0) / CELL).astype(int), 0, ny - 1)
        return near[ic, jc] | near[i0, j0] | near[i1, j1] | near[i0, j1] | near[i1, j0] | ((i1 - i0) > 10) | ((j1 - j0) > 10)
    k = keep_near(floor_T); floor_T, floor_m = floor_T[k], floor_m[k]
    k = keep_near(solid_T); solid_T, solid_m = solid_T[k], solid_m[k]
    fp, fi = sample_tris(floor_T, 0.12, edge=0.1); sp, si = sample_tris(solid_T, 0.08)
    FB = Bins(fp, x0, y0, nx, ny, fi); SB = Bins(sp, x0, y0, nx, ny, si)
    lad = np.char.find(solid_m.astype(str), ":X_ladder") >= 0     # X_ladder·X_ladder~v(마감 사다리)
    LB = Bins(sp[np.isin(si, np.where(lad)[0])], x0, y0, nx, ny)
    print("floor tris", len(floor_T), "pts", len(fp), "| solid tris", len(solid_T), "pts", len(sp), flush=True)
    return FB, SB, LB, solid_m


def radial(SB, x, y, r):
    """반지름 r 안의 점만(Bins 는 네모로 줌)."""
    zs, ex = SB.at(x, y, r)
    return zs, ex


class Probe:
    def __init__(s, FB, SB, LB, sm):
        s.FB, s.SB, s.LB, s.sm = FB, SB, LB, sm
        # 점 xy 도 필요 → Bins 에 xy 를 같이 넣기 어려워 반지름은 네모 근사(0.19 → 0.2 칸 한두 개)
    def floor(s, x, y, z):
        zs, _ = s.FB.at(x, y, 0.1)
        if not len(zs): return None, None
        ok = zs[zs <= z + STEP_UP]
        hi = zs[zs > z + STEP_UP]
        return (float(ok.max()) if len(ok) else None), (float(hi.min()) if len(hi) else None)
    def body(s, x, y, f, r, h):
        zs, ex = s.SB.at(x, y, r)
        if not len(zs): return None
        hit = (zs > f + STEP_UP) & (zs < f + h)
        if not hit.any(): return None
        ms = sorted(set(m.split(":")[1] for m in s.sm[ex[hit]]))
        ms = [m for m in ms if not m.startswith("X_ladder")]     # 사다리 기둥은 막힘 아님(사다리로 타고 넘음)
        return ms or None
    def tops(s, x, y, f):
        """f 위에 있는 바닥 높이들(낮은 것부터, 턱오르기 후보)."""
        zs, _ = s.FB.at(x, y, 0.1)
        u = np.unique(np.round(zs[zs > f + STEP_UP], 1))
        return [float(v) for v in u[:6]]
    def ladder(s, x, y):
        zs, _ = s.LB.at(x, y, 2.6)          # 문·창을 비켜 벽 따라 옮긴 사다리까지(지붕 위를 옆으로 걸어가 탐)
        return len(zs) > 0


def main(mdir, wj, pre=None):
    D = json.load(open(wj))
    FB, SB, LB, sm = pre or load(mdir, D)
    pr = Probe(FB, SB, LB, sm)
    issues = []
    paths = list(D["paths"])
    try:                                      # 실내(interior_geo): 표에 적은 실내 길(방 안 동선)을 더 걸음
        import os as _o
        io_p = next(q for q in (f"{mdir}/interiors_out.json", f"{mdir}/../interiors_out.json") if _o.path.exists(q))   # game10/data/mesh 면 한 칸 위(sync 가 둠)
        IO = json.load(open(io_p))
        rep = {p["replaces"] for p in IO["paths"] if p.get("replaces")}     # 실내 길이 대신하는 설계 길(학교 도식 점에서 시작하는 다리 등)
        paths = [P for P in paths if P["id"] not in rep]      # 학교 SCH 길은 2026-12-10 부터 복도·계단 따라 꺾인 진짜 길(school_routes.py) → 그대로 걸음
        have = {P["id"] for P in paths}
        paths += [dict(id=p["id"], kind="indoor", src="INT", w=p["w"], pts=p["pts"]) for p in IO["paths"] if p["id"] not in have]
    except (FileNotFoundError, StopIteration):
        pass
    for P in paths:
        q = np.asarray(P["pts"], float)
        jump = "飛び降り" in (P.get("how") or "")
        # 비공식 길은 띠가 아니라 '이쯤으로 지나감' 표시 → 사람처럼 0.6 m 안에서 비켜 감
        band = max(0.0, P["w"] / 2 - 0.2) if P["kind"] != "informal" else 0.6
        offs = sorted(set(np.round(np.arange(-band, band + 1e-6, 0.1), 2)), key=abs) if band > 0 else [0.0]
        seg = []
        for a, b in zip(q, q[1:]):
            d = b[:2] - a[:2]; L = np.linalg.norm(d)
            if L < 1e-6: continue
            nrm = np.array([-d[1], d[0]]) / L
            n = max(1, int(L / 0.2))
            seg += [(a + (b - a) * t, nrm) for t in np.arange(n) / n]
        if not seg: continue
        seg.append((q[-1], seg[-1][1]))
        z = None; off = 0.0; run = None
        def note(kind, why, c, zz):
            nonlocal run
            if run and run["kind"] == kind and i - run["i1"] <= 2: run["i1"] = i; run["n"] += 1; return
            if run: issues.append(run)
            run = dict(path=P["id"], pk=P["kind"], kind=kind, why=why, at=[round(float(c[0]), 1), round(float(c[1]), 1), round(zz, 2)], i0=i, i1=i, n=1)
        for i, (c, nrm) in enumerate(seg):
            if z is None:
                zs, _ = FB.at(c[0], c[1], 0.12)
                if len(zs): z = float(zs[np.argmin(np.abs(zs - c[2]))])
                continue
            lad = pr.ladder(c[0], c[1])
            best = None; worst = None
            for o in sorted(offs, key=lambda o: (abs(o - off) > 0.21, abs(o))):
                x, y = c[0] + nrm[0] * o, c[1] + nrm[1] * o
                f, up = pr.floor(x, y, z)
                st = None
                if f is None:
                    if up is not None and up - z <= MANTLE and up <= c[2] + 1.5: f = up; st = "mantle"
                    elif lad and up is not None: f = up; st = "ladder"
                    else: worst = worst or ("step", f"턱 {up - z:.2f} m" if up is not None else "바닥 없음", x, y); continue
                fall = z - f
                if fall > (2.5 if jump else FALL_OK) and lad: st = "ladder"         # 사다리로 내려감(Player10 사다리)
                elif fall > (2.5 if jump else FALL_OK):
                    worst = worst or ("drop", f"낙차 {fall:.1f} m", x, y); continue
                hb = pr.body(x, y, f, R_NARROW, H_CROUCH)
                if hb and lad and up is not None:       # 사다리 앞: 벽에 붙어 사다리로 오름
                    f = up; st = "ladder"; hb = None
                if hb:
                    # 앞이 벽·턱이면 그 위로 턱오르기(1.28 m)·사다리를 해 봄
                    tops = pr.tops(x, y, f)
                    got = None
                    for u in tops:
                        if u > c[2] + 1.5: break                     # 길 높이보다 한참 위(남의 지붕·담 위)로는 안 올라감
                        if (u - f <= MANTLE or lad) and not pr.body(x, y, u, R_NARROW, H_CROUCH): got = u; break
                    if got is None:
                        worst = worst or ("blocked", "막힘: " + ",".join(hb[:3]), x, y); continue
                    f = got; st = "ladder" if lad and got - f > MANTLE else "mantle"
                tag = st
                if not tag:
                    if pr.body(x, y, f, R_NARROW, H_STAND): tag = "crouch"
                    elif pr.body(x, y, f, R_WALK, H_STAND): tag = "narrow"
                best = (o, f, tag, x, y); break
            if best:
                off, z, tag = best[0], best[1], best[2]
                if TRACE and P["id"] == TRACE: print(f"  {i:4d} ({best[3]:.2f},{best[4]:.2f}) z {z:.2f} want {c[2]:.2f} {tag or ''}")
                if tag: note(tag, {"mantle": "턱오르기", "ladder": "사다리", "crouch": "웅크려야", "narrow": "옆걸음"}[tag], c, z)
            else:
                k, why, x, y = worst
                note(k, why, c, z)
                zs, _ = FB.at(c[0], c[1], 0.12)       # 길 높이로 다시 맞춰 이어 걷기
                if len(zs): z = float(zs[np.argmin(np.abs(zs - c[2]))])
                off = 0.0
        if run: issues.append(run)
    for r in issues: r["len_m"] = round(r["n"] * 0.2, 1)
    return issues


BAD = ("blocked", "step", "drop")

if __name__ == "__main__":
    mdir = sys.argv[1]; wj = sys.argv[2] if len(sys.argv) > 2 and not sys.argv[2].startswith("--") else "../../docs/design/v10/world_v10.json"
    iss = main(mdir, wj)
    from collections import Counter
    bad = [i for i in iss if i["kind"] in BAD]
    print("WALK problems", len(bad), dict(Counter(i["kind"] for i in bad)), "| notes", dict(Counter(i["kind"] for i in iss if i["kind"] not in BAD)))
    print("by path", Counter(i["path"] for i in bad).most_common(25))
    for i in sorted(bad, key=lambda i: -i["len_m"])[:60]: print("  ", i["path"], i["pk"], i["kind"], i["why"], i["at"], i["len_m"])
    if "--json" in sys.argv: json.dump(iss, open(sys.argv[sys.argv.index("--json") + 1], "w"), ensure_ascii=False, indent=1)
