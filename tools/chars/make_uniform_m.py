"""세키네(남자 VRoid 몸) 교복: 셔츠 몸판에서 니트 조끼를 만들고, 바지에 주름선·띠 자리가 맞는 UV 를 다시 폄.
python3 tools/chars/make_uniform_m.py <원본.vrm> <새.vrm> <텍스처 폴더>   (원본은 안 건드림)
make_uniform.py(시오리) 와 같은 조끼. 조끼 모양 값은 시오리 몸 자리라서, 다른 몸의 점을 뼈 높이·어깨 너비로 시오리 자리에 옮겨(canon) 잰다.
새 재질: VestKnit·VestRib·ShirtCloth·ShirtButton(그림은 시오리 uniform/ 것) + SlacksCloth·Belt(이 도구가 그림)."""
import json, struct, sys, os
import numpy as np
from PIL import Image, ImageFilter
src, dst, TEXDIR = sys.argv[1:4]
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
# 뼈 자리(쉬는 자세) → 시오리 자리로 옮기는 자
nd = J["nodes"]; par_ = {c: i for i, n in enumerate(nd) for c in n.get("children", [])}
def gpos(nm):
    i = next(k for k, n in enumerate(nd) if n.get("name") == nm); M = np.eye(4)
    while i is not None:
        n = nd[i]; x, y, z, w = n.get("rotation", [0, 0, 0, 1]); L = np.eye(4)
        L[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) * n.get("scale", [1, 1, 1])
        L[:3, 3] = n.get("translation", [0, 0, 0]); M = L @ M; i = par_.get(i)
    return M[:3, 3]
LM = ("J_Bip_L_LowerLeg", "J_Bip_C_Hips", "J_Bip_C_UpperChest", "J_Bip_C_Neck", "J_Bip_C_Head")
MY = [gpos(b)[1] for b in LM]; MX = abs(gpos("J_Bip_L_UpperArm")[0])
if "--landmarks" in sys.argv: print([round(float(v), 4) for v in MY], round(float(MX), 4)); sys.exit()
SY, SX = [0.5069, 0.8945, 1.1642, 1.295, 1.3671], 0.1068          # 시오리 shiori.vrm
KX = SX / MX; print("몸 크기: 시오리의 %.2f배(목 높이), 어깨 %.2f배" % (MY[3] / SY[3], 1 / KX))
def canon(p):
    q = np.array(p, float); q[..., 1] = np.interp(q[..., 1], [0] + MY + [MY[-1] + 1], [0] + SY + [SY[-1] + 1]); q[..., 0] *= KX; q[..., 2] *= KX; return q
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
T = I[torso]; gn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); c = canon(P[T]).mean(1)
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
lo = canon(C.reshape(-1, C.shape[-1])[:, :3]); lo = lo[lo[:, 1] < 0.93]; bins = np.linspace(-np.pi, np.pi, 41); ib = np.digitize(ang(lo), bins) - 1
hb = np.array([lo[ib == k][:, 1].min() if (ib == k).any() else 0.86 for k in range(40)]); ctr = (bins[1:] + bins[:-1]) / 2
hem = lambda p: np.interp(ang(p), np.r_[ctr[-1] - 2 * np.pi, ctr, ctr[0] + 2 * np.pi], np.r_[hb[-1], hb, hb[0]])
def f_neck(p):
    kn = SY[3] / MY[3] / KX; p = canon(p); x, y, z = np.abs(p[..., 0]) * kn, p[..., 1], p[..., 2]      # 목둘레는 어깨 너비가 아니라 키만큼만 커짐
    fr = (x - (y - 1.135) * 0.43) * 0.92
    bk = (np.sqrt((x / 0.068) ** 2 + (np.minimum(y - 1.312, 0) / 0.034) ** 2) - 1) * 0.034
    return np.where(z > 0.0, fr, bk)
def f_arm(p):
    p = canon(p); x, y = np.abs(p[..., 0]), p[..., 1]
    return np.interp(y, [1.10, 1.135, 1.15, 1.18, 1.22, 1.30], [0.30, 0.165, 0.147, 0.138, 0.133, 0.127]) - x
f_hem = lambda p: canon(p)[..., 1] - hem(canon(p))
TW = (0.017, 0.015, 0.045)
gfun = lambda p: np.minimum(np.minimum(f_neck(p) / TW[0], f_arm(p) / TW[1]), np.where(canon(p)[..., 1] < 1.0, f_hem(p) / TW[2], 9))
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
    p0 = C[..., :3]; fh = f_hem(p0); rad = norm(p0 * [1, 0, 1]); low = canon(p0)[..., 1] < 1.0
    push = np.where(low, 0.004 * np.exp(-((fh - 0.075) / 0.04) ** 2) - 0.003 * smooth(0.06, 0.0, fh), 0)
    base = p0 + rad * push[..., None]; n = norm(C[..., 3:6]); pos = base + n * off
    if kind == "knit": uv = C[..., 6:8] * [1.58 / 0.04, 1.34 / 0.04]
    else:
        cen = p0.mean(1, keepdims=True); q = np.stack([f_neck(cen) / TW[0], f_arm(cen) / TW[1], np.where(canon(cen)[..., 1] < 1, f_hem(cen) / TW[2], 9)], -1); cls = q.argmin(-1)   # 면마다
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
NOVEST = os.environ.get("NOVEST") == "1"          # 여름 교복: 조끼 없이 흰 셔츠만(2026-12-12 사용자 "지금 버전 말고")
keep = np.ones(len(I), bool)
if not NOVEST:
    add_prim(*shell(knit, 0.0045, "knit"), new_mat(mt, "VestKnit"))
    add_prim(*shell(rib, 0.0060, "rib"), new_mat(mt, "VestRib"))
    # 조끼 밑에 가려지는 셔츠 면은 지움(뚫고 나오지 않게)
    pt = P[I[torso]]; hid = (np.minimum(f_neck(pt), f_arm(pt)) > 0.012).all(1) | (canon(pt)[..., 1] < 0.95).all(1)
    keep[torso[hid]] = False
top["indices"] = put(I[keep].reshape(-1, 1), 5125, "SCALAR", 34963); top["material"] = new_mat(mt, "ShirtCloth"); print("  셔츠 남긴 면", int(keep.sum()))
# 앞단추: V 안에 보이는 자리
bp, bn, bu, bw, bt = [], [], [], [], []
front = torso[(P[I[torso]].mean(1)[:, 2] > 0.02)]
for y in np.interp([1.245, 1.205, 1.165], SY, MY):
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
if "--buttons" in sys.argv or NOVEST: add_prim(np.array(bp), np.array(bn), np.array(bu), np.array(bw), np.array(bt), new_mat(mt, "ShirtButton"))


# ── 바지 ─────────────────────────────────────────
# UV: 다리 하나가 그림 왼쪽·오른쪽 절반이 아니라 같은 그림을 같이 씀. u = 다리 둘레(0.5 = 앞 주름선, 0/1 = 뒤 주름선), v = 허리 0 → 밑단 1
BI = acc(bot["indices"]).reshape(-1, 3).astype(int); yb = P[np.unique(BI)][:, 1]; Y1, Y0 = yb.max(), yb.min()
crotch = gpos("J_Bip_L_UpperLeg")[1] - 0.05 * MY[3] / SY[3]
tri_p = P[BI]; side = np.sign(tri_p[..., 0].mean(1)); side[side == 0] = 1
knee = {1: gpos("J_Bip_L_LowerLeg"), -1: gpos("J_Bip_R_LowerLeg")}; hipj = {1: gpos("J_Bip_L_UpperLeg"), -1: gpos("J_Bip_R_UpperLeg")}; foot = {1: gpos("J_Bip_L_Foot"), -1: gpos("J_Bip_R_Foot")}
if knee[1][0] < 0: knee, hipj, foot = ({1: d[-1], -1: d[1]} for d in (knee, hipj, foot))
uvb = np.zeros((len(BI), 3, 2))
for sg in (1, -1):
    m = side == sg; p = tri_p[m]; y = p[..., 1]; ys = [foot[sg][1], knee[sg][1], hipj[sg][1]]
    cx, cz = (np.interp(y, ys, [foot[sg][a_], knee[sg][a_], hipj[sg][a_]]) for a_ in (0, 2))
    an = np.arctan2((p[..., 0] - cx) * sg, p[..., 2] - cz) / (2 * np.pi) + .5
    a0 = an[:, :1]; an = a0 + (an - a0 + .5) % 1 - .5                    # 뒤 이음매에서 안 찢어지게
    uvb[m] = np.stack([an, (Y1 - y) / (Y1 - Y0)], -1)
def solid(sel, mat):
    if not sel.any(): return
    t = BI[sel]; q = np.concatenate([P[t].reshape(-1, 3), Nn[t].reshape(-1, 3), uvb[sel].reshape(-1, 2)], 1)
    _, ix, inv = np.unique(np.round(q * 1e5).astype(np.int64), axis=0, return_index=True, return_inverse=True); src_ = t.reshape(-1)[ix]
    add_prim(q[ix, :3], q[ix, 3:6], q[ix, 6:], Wd[src_], inv.reshape(-1, 3), mat)
body["primitives"].remove(bot)
solid(np.ones(len(BI), bool), new_mat(bot["material"], "SlacksCloth", True))
print("  바지 허리 %.2f m, 밑단 %.2f m" % (Y1, Y0))
J["buffers"][0]["byteLength"] = len(BIN)
while len(BIN) % 4: BIN.append(0)
js = json.dumps(J, ensure_ascii=False, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, "wb").write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(js) + len(BIN), len(js), 0x4E4F534A) + js + struct.pack("<II", len(BIN), 0x004E4942) + BIN)
print("→", dst)

# ── 그림 ─────────────────────────────────────────
os.makedirs(TEXDIR, exist_ok=True); rng = np.random.default_rng(5)
def save(name, rgb): Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(TEXDIR, name)); print("→", name)
W_, H_ = 1024, 2048; yy, xx = np.mgrid[0:H_, 0:W_]; u, v = xx / W_, yy / H_
tw = ((xx + yy) // 3 % 2).astype(float)
def soft(sx, sy):
    f = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(0, 1, (H_, W_))) * np.exp(-((np.fft.fftfreq(H_)[:, None] * sy) ** 2 + (np.fft.fftfreq(W_)[None] * sx) ** 2)))); return f / f.std()
big = soft(160, 260)                                                                    # 천이 조금 빛바랜 자리
crease = np.exp(-((u - .5) / .007) ** 2) + np.exp(-(np.minimum(u, 1 - u) / .007) ** 2)     # 앞·뒤 주름선
side_ = np.exp(-((u - .25) / .0025) ** 2) + np.exp(-((u - .75) / .0025) ** 2)             # 옆 솔기
kn = np.exp(-((v - .53) / .05) ** 2) * np.exp(-((u - .5) / .16) ** 2)                      # 무릎 앞
wr_ = kn * np.sin((v - .53) * 260 + np.abs(u - .5) * 18 + big * .6)
hemst = np.exp(-((v - .965) / .0008) ** 2) * (np.sin(xx * .5) > -.2)
belt = smooth(.031, .028, v); bedge = np.exp(-((v - .030) / .0010) ** 2)
lum = .93 + .06 * tw + .025 * big + .22 * crease * smooth(.03, .10, v) - .10 * side_ - .02 * wr_ - .10 * hemst
SL = [float(c) for c in os.environ.get("SLACKS", "38,43,66").split(",")]   # 바지 색(기본 남색). 여름 교복은 회색 "74,76,80"
col = np.array(SL) * lum[..., None]
col = col * (1 - belt[..., None]) + np.array([22, 20, 19.0]) * (1 + .06 * big)[..., None] * belt[..., None]
col *= (1 - .45 * bedge)[..., None]
save("slacks.png", col)
h = tw * .3 + 5 * crease * smooth(.03, .10, v) - 2 * side_ + 1.2 * wr_ + 10 * belt - 1.5 * hemst
gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, np.gradient(h, axis=0)
n = norm(np.stack([-gx * .8, gy * .8, np.ones_like(h)], -1)); save("slacks_n.png", n * 127.5 + 127.5)
