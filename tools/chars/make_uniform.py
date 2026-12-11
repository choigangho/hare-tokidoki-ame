"""시오리 교복을 진짜 모양으로: 셔츠 몸판에서 두께 있는 니트 조끼를, VRoid 치마에서 접힌 주름치마를 만들어 VRM 에 넣음.
python3 tools/chars/make_uniform.py <원본.vrm> <새.vrm> <텍스처 폴더> [주름 깊이 배수]   (원본은 안 건드림)
VRM 1.0: y 위, 앞 +z, m. 새 재질 이름(VestKnit·VestRib·SkirtPleat·ShirtCloth·ShirtButton)에 vrm_post_import.gd 가 그림을 끼움."""
import json, struct, sys, os
import numpy as np
from PIL import Image, ImageFilter
src, dst, TEXDIR = sys.argv[1:4]
PLEAT = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
raw = open(src, "rb").read(); jl = struct.unpack("<I", raw[12:16])[0]
J = json.loads(raw[20:20 + jl]); BIN = bytearray(raw[28 + jl:28 + jl + struct.unpack("<I", raw[20 + jl:24 + jl])[0]])
CT = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
def acc(i):
    a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; c = NC[a["type"]]
    return np.frombuffer(bytes(BIN), CT[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], c)
def put(x, ct, ty, target, mm=False):
    while len(BIN) % 4: BIN.append(0)
    x = np.ascontiguousarray(x, CT[ct]); J["bufferViews"].append({"buffer": 0, "byteOffset": len(BIN), "byteLength": x.nbytes, "target": target}); BIN.extend(x.tobytes())
    a = {"bufferView": len(J["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": ty}
    if mm: a["min"] = x.min(0).tolist(); a["max"] = x.max(0).tolist()
    J["accessors"].append(a); return len(J["accessors"]) - 1
body = [m for m in J["meshes"] if m["name"].startswith("Body")][0]
def prim(k): return [q for q in body["primitives"] if k in J["materials"][q["material"]]["name"]][0]
top, bot = prim("Tops"), prim("Bottoms")
A = top["attributes"]; P = acc(A["POSITION"]).astype(float); Nn = acc(A["NORMAL"]).astype(float); U = acc(A["TEXCOORD_0"]).astype(float)
JJ = acc(A["JOINTS_0"]).astype(int); WW = acc(A["WEIGHTS_0"]).astype(float); NJ = JJ.max() + 1
Wd = np.zeros((len(P), NJ)); np.add.at(Wd, (np.arange(len(P))[:, None].repeat(4, 1), JJ), WW); Wd /= np.maximum(Wd.sum(1, keepdims=True), 1e-9)
norm = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def new_mat(like, name, double=False):
    m = json.loads(json.dumps(J["materials"][like])); m["name"] = name
    if double: m["doubleSided"] = True
    J["materials"].append(m); return len(J["materials"]) - 1
def add_prim(pos, nor, uv, wd, tri, mat):
    o = np.argsort(-wd, 1)[:, :4]; w = np.take_along_axis(wd, o, 1); w /= w.sum(1, keepdims=True)
    tri = np.asarray(tri).reshape(-1)
    body["primitives"].append({"mode": 4, "indices": put(tri.reshape(-1, 1), 5125, "SCALAR", 34963), "material": mat, "attributes": {
        "POSITION": put(pos, 5126, "VEC3", 34962, True), "NORMAL": put(norm(nor), 5126, "VEC3", 34962), "TEXCOORD_0": put(uv, 5126, "VEC2", 34962),
        "JOINTS_0": put(np.where(w > 0, o, 0), 5123, "VEC4", 34962), "WEIGHTS_0": put(w, 5126, "VEC4", 34962)}})
    print("  +", J["materials"][mat]["name"], len(tri) // 3, "면")

# ── 조끼 ─────────────────────────────────────────
I = acc(top["indices"]).reshape(-1, 3).astype(int)
par = {}
def fd(x):
    par.setdefault(x, x)
    while par[x] != x: par[x] = par[par[x]]; x = par[x]
    return x
K = lambda i: tuple(np.round(U[i], 4)) + tuple(np.round(P[i], 4))
for t in I:
    for k in t[1:]: par[fd(K(k))] = fd(K(t[0]))
isl = {}
for k, t in enumerate(I): isl.setdefault(fd(K(t[0])), []).append(k)
torso = np.array(max(isl.values(), key=len))
T = I[torso]; gn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); c = P[T].mean(1)
inner = (gn[:, 0] * c[:, 0] + gn[:, 2] * (c[:, 2] - 0.0) < 0) & (c[:, 1] < 0.95) | (np.abs(norm(gn)[:, 1]) > 0.9) & (c[:, 1] < 0.9)
T = T[~inner]
print("조끼 바탕", len(T), "면, 안쪽 접힌 면 뺌", int(inner.sum()))
key = {}; wl = {i: key.setdefault(tuple(np.round(P[i], 4)), len(key)) for i in np.unique(T)}
vn = np.zeros((len(key), 3)); g2 = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
for t, g in zip(T, g2):
    for i in t: vn[wl[i]] += g
vn = norm(vn); cn = np.array([[vn[wl[i]] for i in t] for t in T])
# 칸마다 한 줄: 자리3 법선3 UV2 가중치
C = np.concatenate([P[T], cn, U[T], Wd[T]], -1)
def mid(a, b):
    m = (a + b) / 2; p = m[:, :3]; na, nb = a[:, 3:6], b[:, 3:6]
    q = (2 * p - ((p - a[:, :3]) * na).sum(1, keepdims=True) * na - ((p - b[:, :3]) * nb).sum(1, keepdims=True) * nb) / 2
    m[:, :3] = p + 0.75 * (q - p); m[:, 3:6] = norm(m[:, 3:6]); return m
for _ in range(2):
    a, b, d = C[:, 0], C[:, 1], C[:, 2]; ab, bd, da = mid(a, b), mid(b, d), mid(d, a)
    C = np.concatenate([np.stack(s, 1) for s in ((a, ab, da), (ab, b, bd), (da, bd, d), (ab, bd, da))])
# 밑단 높이(각도별)
ang = lambda p: np.arctan2(p[..., 0], p[..., 2])
lo = C.reshape(-1, C.shape[-1])[:, :3]; lo = lo[lo[:, 1] < 0.93]; bins = np.linspace(-np.pi, np.pi, 41); ib = np.digitize(ang(lo), bins) - 1
hb = np.array([lo[ib == k][:, 1].min() if (ib == k).any() else 0.86 for k in range(40)]); ctr = (bins[1:] + bins[:-1]) / 2
hem = lambda p: np.interp(ang(p), np.r_[ctr[-1] - 2 * np.pi, ctr, ctr[0] + 2 * np.pi], np.r_[hb[-1], hb, hb[0]])
def f_neck(p):
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
    fr = (x - (y - 1.135) * 0.43) * 0.92
    bk = (np.sqrt((x / 0.068) ** 2 + (np.minimum(y - 1.312, 0) / 0.034) ** 2) - 1) * 0.034
    return np.where(z > 0.0, fr, bk)
def f_arm(p):
    x, y = np.abs(p[..., 0]), p[..., 1]
    return np.interp(y, [1.10, 1.135, 1.15, 1.18, 1.22, 1.30], [0.30, 0.165, 0.147, 0.138, 0.133, 0.127]) - x
f_hem = lambda p: p[..., 1] - hem(p)
TW = (0.017, 0.015, 0.045)
gfun = lambda p: np.minimum(np.minimum(f_neck(p) / TW[0], f_arm(p) / TW[1]), np.where(p[..., 1] < 1.0, f_hem(p) / TW[2], 9))
def clip(C, f, keep_low=False):     # f>0 쪽과 f<0 쪽으로 자름
    hi, low = [], []; s = f > 0; n = s.sum(1)
    hi.append(C[n == 3]); low.append(C[n == 0])
    for t, ff in zip(C[(n > 0) & (n < 3)], f[(n > 0) & (n < 3)]):
        for lst, sg in ((hi, 1), (low, -1)):
            poly = []
            for k in range(3):
                a, b, fa, fb = t[k], t[(k + 1) % 3], ff[k] * sg, ff[(k + 1) % 3] * sg
                if fa > 0: poly.append(a)
                if (fa > 0) != (fb > 0): poly.append(a + (b - a) * (fa / (fa - fb)))
            for k in range(1, len(poly) - 1): lst.append(np.stack([poly[0], poly[k], poly[k + 1]])[None])
    return np.concatenate(hi), np.concatenate(low)
C, _ = clip(C, np.minimum(f_neck(C[..., :3]), f_arm(C[..., :3])))
knit, rib = clip(C, gfun(C[..., :3]) - 1)
def shell(C, off, kind):
    p0 = C[..., :3]; fh = f_hem(p0); rad = norm(p0 * [1, 0, 1]); low = p0[..., 1] < 1.0
    push = np.where(low, 0.004 * np.exp(-((fh - 0.075) / 0.04) ** 2) - 0.003 * smooth(0.06, 0.0, fh), 0)
    base = p0 + rad * push[..., None]; n = norm(C[..., 3:6]); pos = base + n * off
    if kind == "knit": uv = C[..., 6:8] * [1.58 / 0.04, 1.34 / 0.04]
    else:
        cen = p0.mean(1, keepdims=True); q = np.stack([f_neck(cen) / TW[0], f_arm(cen) / TW[1], np.where(cen[..., 1] < 1, f_hem(cen) / TW[2], 9)], -1); cls = q.argmin(-1)   # 면마다
        arcs = [p0[..., 1] * 1.09, np.arctan2(p0[..., 1] - 1.2, p0[..., 2] * 1.3) * 0.075, C[..., 6] * 1.58]
        fs = [f_neck(p0) / TW[0], f_arm(p0) / TW[1], fh / TW[2]]
        u_ = np.choose(np.broadcast_to(cls, p0.shape[:2]), arcs) / 0.048; v_ = np.clip(np.choose(np.broadcast_to(cls, p0.shape[:2]), fs), 0.02, 0.98)
        v_ = np.where(np.broadcast_to(cls, p0.shape[:2]) == 1, v_ * 0.5, np.where(np.broadcast_to(cls, p0.shape[:2]) == 2, 0.5 + v_ * 0.25, 0.75 + v_ * 0.25))
        uv = np.stack([u_, v_], -1)
    # 바깥 모서리(맞은편 면이 없는 변) → 안쪽으로 두께 면
    kk = np.round(p0, 5); cnt = {}
    for t in range(len(C)):
        for k in range(3):
            a, b = tuple(kk[t, k]), tuple(kk[t, (k + 1) % 3])
            if a != b: cnt[(a, b)] = (t, k)
    R = []
    for (a, b), (t, k) in cnt.items():
        if (b, a) in cnt: continue
        l = (k + 1) % 3; e = norm(pos[t, l] - pos[t, k]); out = np.cross(e, norm(n[t, k] + n[t, l]))
        pa, pb = pos[t, k], pos[t, l]; ia, ib_ = base[t, k] - n[t, k] * 0.002, base[t, l] - n[t, l] * 0.002
        for x, y, z, kx, ky, kz in ((pb, pa, ia, l, k, k), (pb, ia, ib_, l, k, l)):
            R.append((np.stack([x, y, z]), np.stack([out] * 3), uv[t, [kx, ky, kz]], C[t, [kx, ky, kz]][:, 8:]))
    pos = np.concatenate([pos.reshape(-1, 3)] + [r[0] for r in R]); n = np.concatenate([n.reshape(-1, 3)] + [r[1] for r in R])
    uv = np.concatenate([uv.reshape(-1, 2)] + [r[2] for r in R]); w = np.concatenate([C[..., 8:].reshape(-1, NJ)] + [r[3] for r in R])
    tri = np.arange(len(pos)).reshape(-1, 3)
    ar = np.linalg.norm(np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]), axis=1); tri = tri[ar > 1e-10]
    _, ix, inv = np.unique(np.round(np.concatenate([pos * 1e5, n * 100, uv * 1e3], 1)).astype(np.int64), axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
    return pos[ix], n[ix], uv[ix], w[ix], inv[tri]
mt = top["material"]
add_prim(*shell(knit, 0.0045, "knit"), new_mat(mt, "VestKnit"))
add_prim(*shell(rib, 0.0060, "rib"), new_mat(mt, "VestRib"))
# 조끼 밑에 가려지는 셔츠 면은 지움(뚫고 나오지 않게)
pt = P[I[torso]]; hid = (np.minimum(f_neck(pt), f_arm(pt)) > 0.012).all(1) | (pt[..., 1] < 0.95).all(1)
keep = np.ones(len(I), bool); keep[torso[hid]] = False
top["indices"] = put(I[keep].reshape(-1, 1), 5125, "SCALAR", 34963); top["material"] = new_mat(mt, "ShirtCloth"); print("  셔츠 남긴 면", int(keep.sum()))
# 앞단추: V 안에 보이는 자리
bp, bn, bu, bw, bt = [], [], [], [], []
front = torso[(P[I[torso]].mean(1)[:, 2] > 0.02)]
for y in (1.245, 1.205, 1.165):
    cand = np.unique(I[front]); tb = [t for t in I[front] if P[t][:, 1].min() <= y <= P[t][:, 1].max() and P[t][:, 0].min() <= 0.0005 <= P[t][:, 0].max()]
    best = None
    for t in tb:
        M = np.array([P[t][:, 0], P[t][:, 1], [1, 1, 1]])
        if abs(np.linalg.det(M)) < 1e-9: continue
        l = np.linalg.solve(M, [0.0005, y, 1])
        if l.min() > -0.01 and (best is None or (l @ P[t])[2] > best[0][2]): best = (l @ P[t], norm(np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])), l @ Wd[t])
    if best is None: continue
    p, n, w = best; n = norm(n * [0, 1, 1]); ux = np.array([1.0, 0, 0]); uy = np.cross(n, ux); s0 = len(bp)
    prof = [(0.0, 0.0017), (0.0030, 0.0017), (0.0042, 0.0026), (0.0052, 0.0022), (0.0056, 0.0)]; sg = 14
    for r, h in prof:
        for k in range(sg):
            th = 2 * np.pi * k / sg; d = ux * np.cos(th) + uy * np.sin(th); bp.append(p + d * r + n * h); bn.append(n if h == 0.0017 else norm(n + d * (r - 0.0035) * 300)); bu.append([0.5 + r * np.cos(th) * 80, 0.5 + r * np.sin(th) * 80]); bw.append(w)
    for q in range(len(prof) - 1):
        for k in range(sg):
            a, b = s0 + q * sg + k, s0 + q * sg + (k + 1) % sg; bt += [[a, a + sg, b + sg], [a, b + sg, b]]
add_prim(np.array(bp), np.array(bn), np.array(bu), np.array(bw), np.array(bt), new_mat(mt, "ShirtButton"))

# ── 주름치마 ─────────────────────────────────────
B = acc(bot["indices"]).reshape(-1, 3).astype(int); tp = P[B]; NP = 24; PH = np.array([0, .18, .38, .58, .78, .90, .955]); NCOL = NP * len(PH)
zc = -0.005; th = ((np.arange(NP)[:, None] + PH) / NP * 2 * np.pi).reshape(-1) - np.pi
ph = np.tile(PH, NP)
hv = P[np.unique(B)]; hb2 = []
for t_ in th:
    d = np.abs((np.arctan2(hv[:, 0], hv[:, 2] - zc) - t_ + np.pi) % (2 * np.pi) - np.pi); hb2.append(hv[d < 0.2][:, 1].min())
ft = np.fft.rfft(hb2); ft[4:] = 0; hemy = np.fft.irfft(ft, NCOL); YT = 0.93
vs = np.array([0, .03, .06, .13, .21, .30, .39, .48, .57, .66, .75, .84, .92, 1.0])     # 0 = 밑단
def ray(t_, y):
    o = np.array([0, y, zc]); d = np.array([np.sin(t_), 0, np.cos(t_)]); e1, e2 = tp[:, 1] - tp[:, 0], tp[:, 2] - tp[:, 0]
    h = np.cross(d, e2); a = (e1 * h).sum(1); a = np.where(np.abs(a) < 1e-12, 1e-12, a); s = o - tp[:, 0]; u = (s * h).sum(1) / a; q = np.cross(s, e1); v = (q @ d) / a; r = (e2 * q).sum(1) / a
    ok = (u > -1e-4) & (v > -1e-4) & (u + v < 1 + 1e-4) & (r > 0.02)
    if not ok.any(): return None
    k = np.where(ok, r, -1).argmax(); return r[k], (np.array([1 - u[k] - v[k], u[k], v[k]]) @ Wd[B[k]])
Rr = np.zeros((len(vs), NCOL)); Wr = np.zeros((len(vs), NCOL, NJ)); Y = hemy[None] + (YT - hemy[None]) * vs[:, None]
for i in range(len(vs)):
    miss = []
    for k in range(NCOL):
        for dy in (0.0, 0.004, 0.01, 0.018):
            h = ray(th[k], Y[i, k] + dy)
            if h: break
        if h is None: miss.append(k); continue
        Rr[i, k], Wr[i, k] = h
    for k in miss:
        g = [q for q in range(NCOL) if q not in miss]; j_ = min(g, key=lambda q: min(abs(q - k), NCOL - abs(q - k))); Rr[i, k], Wr[i, k] = Rr[i, j_], Wr[i, j_]
    if miss: print("  치마 빈 칸", i, len(miss))
    F = np.fft.rfft(Rr[i]); F[9:] = 0; Rr[i] = np.fft.irfft(F, NCOL)
    ww = Wr[i].copy()
    for s in range(1, 6): ww += np.roll(Wr[i], s, 0) + np.roll(Wr[i], -s, 0)
    Wr[i] = ww / 11
prof = np.where(ph <= .90, ph / .90 - 0.5, np.interp(ph, [.90, .955, 1.0], [.5, -.35, -.5]))
depth = PLEAT * np.interp(vs, [0, .35, .7, 1], [.024, .018, .007, .002])
R2 = Rr + (prof[None] + np.interp(vs, [.3, .65], [0, .5])[:, None]) * depth[:, None] + np.interp(vs, [0, .55, .72, 1], [.002, .001, .001, .001])[:, None]
fold = np.where(ph > .9, -(0.10 * np.interp(ph, [.9, .955, 1], [0, 1, 0.2])), 0) * 2 * np.pi / NP            # 접힌 자리는 뒤로 파고듦
T2 = th[None] + fold[None] * np.interp(vs, [0, 1], [1, .2])[:, None]
pos = np.stack([np.sin(T2) * R2, Y, zc + np.cos(T2) * R2], -1)
col = np.r_[np.arange(NCOL), 0]; pu = np.r_[(np.arange(NP)[:, None] + PH).reshape(-1), NP] / 4; nR = len(vs); nC = NCOL + 1
pos = pos[:, col]; wd = Wr[:, col]; uv = np.stack([np.broadcast_to(pu, (nR, nC)), np.broadcast_to(1 - vs[:, None], (nR, nC))], -1)
idx = np.arange(nR * nC).reshape(nR, nC); a, b, c_, d = idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]
tri = np.concatenate([np.stack([a, b, c_], -1).reshape(-1, 3), np.stack([a, c_, d], -1).reshape(-1, 3)]); pf = pos.reshape(-1, 3)
fn = np.cross(pf[tri[:, 1]] - pf[tri[:, 0]], pf[tri[:, 2]] - pf[tri[:, 0]])
if (fn * (pf[tri].mean(1) * [1, 0, 1])).sum() < 0: tri = tri[:, ::-1]; fn = -fn
nn = np.zeros_like(pf)
for k in range(3): np.add.at(nn, tri[:, k], fn)
nn = nn.reshape(nR, nC, 3); s = nn[:, 0] + nn[:, -1]; nn[:, 0] = s; nn[:, -1] = s
body["primitives"].remove(bot)
add_prim(pf, nn.reshape(-1, 3), uv.reshape(-1, 2), wd.reshape(-1, NJ), tri, new_mat(bot["material"], "SkirtPleat", True))
# 속반바지(남색): 앉거나 낮은 카메라에서도 치마 속이 안 보이게 다리 위쪽 살 면을 덮음
sk = prim("Body_00_SKIN"); SI = acc(sk["indices"]).reshape(-1, 3).astype(int); ys = P[SI][..., 1]
SI = SI[((ys > 0.625) & (ys < 0.93)).all(1) & (np.abs(P[SI][..., 0]) < 0.24).all(1)]
if len(SI):
    uq, inv_ = np.unique(SI, return_inverse=True)
    add_prim(P[uq] + norm(Nn[uq]) * 0.0035, Nn[uq], U[uq], Wd[uq], inv_.reshape(-1, 3), new_mat(mt, "SafeShorts"))
# 조끼 밑단이 치마보다 바깥인지
for yq in (0.86, 0.88, 0.90):
    s = pf[np.abs(pf[:, 1] - yq) < 0.02]; v = knit.reshape(-1, knit.shape[-1])[:, :3]; rv = np.concatenate([v, rib.reshape(-1, rib.shape[-1])[:, :3]]); rv = rv[np.abs(rv[:, 1] - yq) < 0.012]
    gap = [np.hypot(*rv[np.abs(ang(rv) - t_) < 0.12][:, [0, 2]].T).mean() - np.hypot(*s[np.abs(ang(s) - t_) < 0.12][:, [0, 2]].T).max() for t_ in np.linspace(-3, 3, 13) if (np.abs(ang(rv) - t_) < 0.12).any()]
    print("  y %.2f 조끼-치마 틈 mm" % yq, np.round(np.array(gap) * 1000).astype(int).tolist())
J["buffers"][0]["byteLength"] = len(BIN)
while len(BIN) % 4: BIN.append(0)
js = json.dumps(J, ensure_ascii=False, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, "wb").write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(js) + len(BIN), len(js), 0x4E4F534A) + js + struct.pack("<II", len(BIN), 0x004E4942) + BIN)
print("→", dst)

# ── 그림 ─────────────────────────────────────────
os.makedirs(TEXDIR, exist_ok=True); rng = np.random.default_rng(3)
def save(name, rgb): Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(TEXDIR, name)); print("→", name)
def nrm(h, k, wrap=True):
    if wrap: gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    else: gy, gx = np.gradient(h)
    n = norm(np.stack([-gx * k, gy * k, np.ones_like(h)], -1)); return n * 127.5 + 127.5
# 니트: 4 cm 한 장에 코 13열, V 꼴
N = 512; yy, xx = np.mgrid[0:N, 0:N]; cx = xx / N * 13; fx = (cx % 1) - .5; sl = np.abs(fx) * 1.4; row = ((yy / N * 18 + sl) % 1)
h = np.sqrt(np.clip(1 - (np.abs(np.abs(fx) - .25) / .25) ** 2, 0, 1)) * (0.45 + 0.55 * np.sin(row * np.pi) ** .6)
nz = rng.normal(0, 1, (N, N)); nz = np.real(np.fft.ifft2(np.fft.fft2(nz) * np.exp(-((np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None] ** 2) * 900)))); nz /= nz.std()
navy = np.array([33, 39, 68.0])
save("knit.png", navy * (0.62 + 0.46 * h + 0.03 * nz)[..., None]); save("knit_n.png", nrm(h, 6))
# 고무단: 위 절반(v 0~.5) 진동, .5~.75 밑단, .75~1 목둘레(흰 줄)
N2 = 1024; yy, xx = np.mgrid[0:512, 0:N2]; h = np.clip(np.sin(xx / N2 * 2 * np.pi * 9) * 1.3, -1, 1) * .5 + .5; h = h * (0.8 + 0.2 * np.sin(yy * 2 * np.pi / 9) ** 2)
a = navy * (0.50 + 0.52 * h)[..., None]; v = yy / 512
for lo_, hi_ in ((.5 + .25 * .52, .5 + .25 * .62), (.75 + .25 * .40, .75 + .25 * .60)):
    s = (v > lo_) & (v < hi_); a[s] = (np.array([205, 210, 222.0]) * (0.72 + 0.28 * h)[..., None])[s]
save("rib.png", a); save("rib_n.png", nrm(h, 9))
# 치마: 가로 4주름(주름 하나 = 256), 세로 전체
W_, H_ = 1024, 2048; yy, xx = np.mgrid[0:H_, 0:W_]
def plaid(t):      # t 0~1 → (어둡게, 밝은 줄, 파란 줄)
    b = lambda c, w: 1 - smooth(w * .8, w * 1.2, np.abs(t - c))
    return b(.30, .14), b(.62, .012) + b(.69, .012), b(.16, .008) + b(.44, .008) + b(.86, .02) * .6
def mixp(t): return plaid((t + .13) % 1)
dx, lx, bx = mixp(xx / 256 % 1); dy, ly, by = mixp(yy / 256 % 1)
tw = ((xx + yy) // 3 % 2).astype(float); warp = tw; weft = 1 - tw
a = np.ones((H_, W_, 1)) * np.array([42, 47, 76.0])
a = a * (1 - 0.30 * (dx * warp + dy * weft) - 0.18 * (dx + dy))[..., None]
for m, colr, k in ((lx * (.35 + .65 * warp) + ly * (.35 + .65 * weft), [176, 182, 200], .50), (bx * (.4 + .6 * warp) + by * (.4 + .6 * weft), [88, 102, 150], .55)):
    m = np.clip(m, 0, 1)[..., None] * k; a = a * (1 - m) + np.array(colr, float) * m
a *= (0.94 + 0.06 * tw + rng.normal(0, .02, (H_, W_)))[..., None]
p = xx / 256 % 1; vv = yy / H_; st = np.interp(vv, [0, .3, 1], [.35, .7, 1])                        # 아래로 갈수록 주름이 깊음
ao = 1 - st * (.62 * (1 - smooth(0, .20, p)) + .65 * smooth(.89, .95, p)) + st * .22 * np.exp(-((p - .875) / .014) ** 2)
hemline = np.exp(-((vv - .925) / .0016) ** 2); ao *= 1 - .28 * hemline * (np.sin(yy * 0 + xx * .6) > -.4)
save("skirt.png", a * ao[..., None])
save("skirt_n.png", nrm(tw * .35 - hemline * 1.2, 1.1))
# 셔츠: VRoid 그림을 살리고 입체감만 더함
im = J["images"][J["textures"][J["materials"][mt]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]; bv = J["bufferViews"][im["bufferView"]]
import io
t = np.asarray(Image.open(io.BytesIO(bytes(BIN[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]))).convert("RGBA")).astype(float); al = t[..., 3:] / 255
rgb = t[..., :3] * al + np.array([240, 241, 246]) * (1 - al); l = rgb.mean(-1)
rgb = np.array([238, 239, 242.0]) * (np.clip(l / 245, 0, 1.03) ** 1.5)[..., None]
Hs, Ws = l.shape; yy, xx = np.mgrid[0:Hs, 0:Ws]; wv = ((xx // 2 + yy // 2) % 2) * .5
save("shirt.png", rgb * (0.985 + 0.02 * wv)[..., None])
soft = np.asarray(Image.fromarray(np.clip(l, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(float) / 255
save("shirt_n.png", nrm(soft * 14 + wv * .25, 1.0, False))
