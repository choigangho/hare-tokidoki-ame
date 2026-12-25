"""장면 소품용 작은 메시 도구 — 블렌더 없이 파이썬(numpy·PIL)만으로 저폴리 glb 를 씀.

make_props.py 가 씀. glb.py(지형·집용)와 달리 재질마다 그림(텍스처, glb 안에 박음)·투명·발광·직접 UV 를 지원.

좌표(소품 로컬, m): x 오른쪽, y 안쪽(뒤), z 위. **소품 앞면은 -y 쪽**(보는 사람이 -y 에 섬). 바닥 가운데가 원점.
glTF 로는 glb.py 와 같게 (x, z, -y) → 언리얼에선 X=x, Y=-y 라서 **앞면 = 언리얼 +Y**.
"""
import io, json, math, struct
from contextlib import contextmanager
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT = "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf"
for _f in (FONT, "/usr/share/fonts/truetype/fonts-japanese-gothic.ttf"):
    try:
        ImageFont.truetype(_f, 10); FONT = _f; break
    except OSError:
        pass


def hexc(h):
    h = h.lstrip("#")
    if len(h) == 3: h = "".join(c * 2 for c in h)
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _rot(yaw=0.0, pitch=0.0, roll=0.0):
    a, b, c = (math.radians(v) for v in (yaw, pitch, roll))
    Rz = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    Rx = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    Ry = np.array([[math.cos(c), 0, math.sin(c)], [0, 1, 0], [-math.sin(c), 0, math.cos(c)]])
    return Rz @ Rx @ Ry


class Prop:
    """재질별 (정점, 법선, UV, 인덱스) 묶음 + 변환 스택."""

    def __init__(s, name):
        s.name = name; s.mats = {}; s.parts = {}; s.T = np.eye(4)

    # ---------------------------------------------------------------- 재질
    def mat(s, name, color="#888888", rough=0.8, metal=0.0, tex=None, alpha=1.0, mask=False,
            emit=None, emit_tex=False, double=False, dents=None):
        """tex: PIL 그림(RGBA 면 mask/alpha 에 씀). dents: 요철(노멀) 그림. emit: 발광 색(hex). alpha<1 → 반투명(BLEND)."""
        s.mats[name] = dict(color=hexc(color) if isinstance(color, str) else color, rough=rough, metal=metal,
                            tex=tex, alpha=alpha, mask=mask, emit=hexc(emit) if emit else None,
                            emit_tex=emit_tex, double=double, dents=dents)
        return name

    @contextmanager
    def at(s, x=0.0, y=0.0, z=0.0, yaw=0.0, pitch=0.0, roll=0.0, scale=1.0):
        M = np.eye(4); M[:3, :3] = _rot(yaw, pitch, roll) * scale; M[:3, 3] = (x, y, z)
        old = s.T; s.T = old @ M
        try:
            yield
        finally:
            s.T = old

    # ---------------------------------------------------------------- 기본 넣기
    def add(s, mat, V, F, UV, smooth=False):
        V = np.asarray(V, float); F = np.asarray(F, int).reshape(-1, 3); UV = np.asarray(UV, float)
        if not smooth:                              # 면마다 정점 따로(각진 음영)
            V = V[F.ravel()]; UV = UV[F.ravel()]; F = np.arange(len(V)).reshape(-1, 3)
        P = (s.T[:3, :3] @ V.T).T + s.T[:3, 3]
        if np.linalg.det(s.T[:3, :3]) < 0: F = F[:, ::-1]
        part = s.parts.setdefault(mat, [[], [], [], 0])
        part[0].append(P); part[2].append(UV); part[1].append(F + part[3]); part[3] += len(P)

    def face(s, mat, o, r, u, w, h, fit=False, tile=1.0, uv=None):
        """네모 한 장: o 에서 r 방향 w, u 방향 h. 법선 = r×u. fit → UV 0..1(그림 한 장, 위가 v=0)."""
        o, r, u = (np.asarray(v, float) for v in (o, r, u))
        V = [o, o + r * w, o + r * w + u * h, o + u * h]
        if uv is not None: UV = uv
        elif fit: UV = [(0, 1), (1, 1), (1, 0), (0, 0)]
        else: UV = [(0, h / tile), (w / tile, h / tile), (w / tile, 0), (0, 0)]
        s.add(mat, V, [0, 1, 2, 0, 2, 3], UV)

    def box(s, mat, x0, x1, y0, y1, z0, z1, fit=(), skip=(), mats=None, tile=1.0):
        """상자. fit: 그림을 한 장으로 맞출 면('-y','+y','-x','+x','+z','-z'). mats: 면별 다른 재질 {면: 재질}."""
        dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
        F = {"-y": ((x0, y0, z0), (1, 0, 0), (0, 0, 1), dx, dz), "+y": ((x1, y1, z0), (-1, 0, 0), (0, 0, 1), dx, dz),
             "-x": ((x0, y1, z0), (0, -1, 0), (0, 0, 1), dy, dz), "+x": ((x1, y0, z0), (0, 1, 0), (0, 0, 1), dy, dz),
             "+z": ((x0, y0, z1), (1, 0, 0), (0, 1, 0), dx, dy), "-z": ((x0, y1, z0), (1, 0, 0), (0, -1, 0), dx, dy)}
        for k, (o, r, u, w, h) in F.items():
            if k in skip: continue
            s.face((mats or {}).get(k, mat), o, r, u, w, h, fit=k in fit, tile=tile)

    def cbox(s, mat, cx, cy, cz, w, d, h, **kw):           # 가운데·바닥 기준 상자
        s.box(mat, cx - w / 2, cx + w / 2, cy - d / 2, cy + d / 2, cz, cz + h, **kw)

    def lathe(s, mat, prof, n=16, cap0=True, cap1=True, a0=0.0, a1=360.0, smooth=True, cap_mat=None, cap_fit=False):
        """돌림 몸통: prof = [(r, z), ...] 아래→위. 위·아래 뚜껑. UV u=둘레, v=높이(위 0)."""
        full = abs(a1 - a0) >= 359.9
        ang = np.radians(np.linspace(a0, a1, n + 1))
        V, UV = [], []
        zs = [p[1] for p in prof]; zmin, zmax = min(zs), max(zs)
        for (r, z) in prof:
            for k, a in enumerate(ang):
                V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((k / n, 1 - (z - zmin) / max(zmax - zmin, 1e-6)))
        F = []
        m = n + 1
        for i in range(len(prof) - 1):
            for k in range(n):
                a, b, c, d = i * m + k, i * m + k + 1, (i + 1) * m + k + 1, (i + 1) * m + k
                F += [a, b, c, a, c, d]
        s.add(mat, V, F, UV, smooth=smooth)
        cm = cap_mat or mat
        for cap, (r, z), up in ((cap0, prof[0], False), (cap1, prof[-1], True)):
            if not cap or r <= 1e-5 or not full: continue
            Vc = [(0, 0, z)] + [(r * math.cos(a), r * math.sin(a), z) for a in ang]
            UVc = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(a), 0.5 - 0.5 * math.sin(a)) for a in ang]
            Fc = []
            for k in range(n):
                Fc += ([0, k + 1, k + 2] if up else [0, k + 2, k + 1])
            s.add(cm, Vc, Fc, UVc)

    def cyl(s, mat, x, y, z0, z1, r, n=12, r1=None, **kw):
        with s.at(x, y, 0):
            s.lathe(mat, [(r, z0), (r if r1 is None else r1, z1)], n=n, **kw)

    def seg(s, mat, p, q, r, n=8, caps=True):
        """p→q 둥근 막대."""
        p, q = np.asarray(p, float), np.asarray(q, float); d = q - p; L = float(np.linalg.norm(d))
        if L < 1e-6: return
        z = d / L; a = np.array([1.0, 0, 0]) if abs(z[0]) < 0.9 else np.array([0, 1.0, 0])
        x = np.cross(a, z); x /= np.linalg.norm(x); y = np.cross(z, x)
        M = np.eye(4); M[:3, :3] = np.stack([x, y, z], 1); M[:3, 3] = p
        old = s.T; s.T = old @ M
        try:
            s.lathe(mat, [(r, 0), (r, L)], n=n, cap0=caps, cap1=caps)
        finally:
            s.T = old

    def bar(s, mat, p, q, w, h=None):
        """p→q 네모 막대(폭 w, 높이 h, 위아래 방향 z 를 최대한 유지)."""
        h = w if h is None else h
        p, q = np.asarray(p, float), np.asarray(q, float); d = q - p; L = float(np.linalg.norm(d))
        if L < 1e-6: return
        x = d / L; up = np.array([0, 0, 1.0]) if abs(x[2]) < 0.95 else np.array([0, 1.0, 0])
        y = np.cross(up, x); y /= np.linalg.norm(y); z = np.cross(x, y)
        M = np.eye(4); M[:3, :3] = np.stack([x, y, z], 1); M[:3, 3] = p
        old = s.T; s.T = old @ M
        try:
            s.box(mat, 0, L, -w / 2, w / 2, -h / 2, h / 2)
        finally:
            s.T = old

    def plate(s, mat, cx, cy, cz, w, h, t=0.0, back_mat=None):
        """앞(-y)을 보는 그림판(가운데 cx, 바닥 cz, 폭 w 높이 h). t>0 이면 두께 상자, 앞면에 그림."""
        if t > 0:
            s.box(back_mat or mat, cx - w / 2, cx + w / 2, cy, cy + t, cz, cz + h, mats={"-y": mat}, fit=("-y",))
        else:
            s.face(mat, (cx - w / 2, cy, cz), (1, 0, 0), (0, 0, 1), w, h, fit=True)
            if back_mat: s.face(back_mat, (cx + w / 2, cy, cz), (-1, 0, 0), (0, 0, 1), w, h, fit=True)

    def disc(s, mat, cx, cy, cz, r, n=24, up=True):
        """위(+z)를 보는 원판(그림 한 장 맞춤)."""
        ang = np.linspace(0, 2 * math.pi, n + 1)
        V = [(cx, cy, cz)] + [(cx + r * math.cos(a), cy + r * math.sin(a), cz) for a in ang]
        UV = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(a), 0.5 - 0.5 * math.sin(a)) for a in ang]
        F = []
        for k in range(n): F += ([0, k + 1, k + 2] if up else [0, k + 2, k + 1])
        s.add(mat, V, F, UV)

    # ---------------------------------------------------------------- 결과
    def arrays(s):
        out = {}
        for m, (Ps, Fs, UVs, _) in s.parts.items():
            P = np.concatenate(Ps); F = np.concatenate(Fs); UV = np.concatenate(UVs)
            N = np.zeros_like(P)
            fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
            for k in range(3): np.add.at(N, F[:, k], fn)
            N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            out[m] = (P, N, UV, F)
        return out

    def tris(s):
        return sum(len(F) for (_, _, _, F) in s.arrays().values())

    def bounds(s):
        P = np.concatenate([a[0] for a in s.arrays().values()])
        return P.min(0), P.max(0)

    @staticmethod
    def tangents(P, N, UV, F):
        """요철 그림이 있는 재질에만 붙이는 접선. 그림의 가로 방향이다."""
        a, b = P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]; u, v = UV[F[:, 1]] - UV[F[:, 0]], UV[F[:, 2]] - UV[F[:, 0]]
        det = u[:, 0] * v[:, 1] - v[:, 0] * u[:, 1]; k = np.where(np.abs(det) < 1e-12, 0, 1 / np.where(np.abs(det) < 1e-12, 1, det))[:, None]
        t, w = (a * v[:, 1:2] - b * u[:, 1:2]) * k, (b * u[:, 0:1] - a * v[:, 0:1]) * k; T, B = np.zeros_like(P), np.zeros_like(P)
        for i in range(3): np.add.at(T, F[:, i], t); np.add.at(B, F[:, i], w)
        T -= N * (T * N).sum(1, keepdims=True); n = np.linalg.norm(T, axis=1, keepdims=True); T = np.where(n < 1e-9, np.array([1., 0, 0]), T / np.maximum(n, 1e-9))
        return T, np.where((np.cross(N, T) * B).sum(1) > 0, -1., 1.)   # 그림의 세로(v)는 아래로 간다

    def write_glb(s, path):
        bufs, views, accs, prims, mats, imgs, texs = [], [], [], [], [], [], []
        off = 0

        def add(data, target=None):
            nonlocal off
            pad = (-len(data)) % 4
            bufs.append(data + b"\0" * pad)
            v = dict(buffer=0, byteOffset=off, byteLength=len(data))
            if target: v["target"] = target
            views.append(v); off += len(data) + pad
            return len(views) - 1

        tex_ix = {}
        for mname, (P, N, UV, F) in s.arrays().items():
            G = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1).astype(np.float32)
            GN = np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1).astype(np.float32)
            idx = F.astype(np.uint32).ravel()
            vp = add(G.tobytes(), 34962); vn = add(GN.tobytes(), 34962)
            vt = add(UV.astype(np.float32).tobytes(), 34962); vi = add(idx.tobytes(), 34963)
            accs += [dict(bufferView=vp, componentType=5126, count=len(G), type="VEC3", min=G.min(0).tolist(), max=G.max(0).tolist()),
                     dict(bufferView=vn, componentType=5126, count=len(G), type="VEC3"),
                     dict(bufferView=vt, componentType=5126, count=len(G), type="VEC2"),
                     dict(bufferView=vi, componentType=5125, count=len(idx), type="SCALAR")]
            M = s.mats.get(mname) or dict(color=(0.6, 0.6, 0.6), rough=0.8, metal=0.0, tex=None, alpha=1.0, mask=False,
                                         emit=None, emit_tex=False, double=False)
            attr = dict(POSITION=len(accs) - 4, NORMAL=len(accs) - 3, TEXCOORD_0=len(accs) - 2); index = len(accs) - 1
            pbr = dict(baseColorFactor=[*M["color"], M["alpha"]], metallicFactor=M["metal"], roughnessFactor=M["rough"])
            md = dict(name=mname, pbrMetallicRoughness=pbr)
            if M["tex"] is not None:
                key = id(M["tex"])
                if key not in tex_ix:
                    b = io.BytesIO(); jpg = getattr(s, "jpeg", 0) and M["tex"].mode == "RGB"; M["tex"].save(b, "JPEG" if jpg else "PNG", **(dict(quality=s.jpeg, subsampling=0) if jpg else {}))
                    imgs.append(dict(bufferView=add(b.getvalue()), mimeType="image/jpeg" if jpg else "image/png", name=mname))
                    texs.append(dict(source=len(imgs) - 1, sampler=0)); tex_ix[key] = len(texs) - 1
                pbr["baseColorTexture"] = dict(index=tex_ix[key])
                if M["emit_tex"]: md["emissiveTexture"] = dict(index=tex_ix[key])
            if M.get("dents") is not None:
                b = io.BytesIO(); M["dents"].save(b, "PNG"); imgs.append(dict(bufferView=add(b.getvalue()), mimeType="image/png", name=mname + "_dents"))
                texs.append(dict(source=len(imgs) - 1, sampler=0)); md["normalTexture"] = dict(index=len(texs) - 1)
                T, sign = s.tangents(P, N, UV, F); GT = np.stack([T[:, 0], T[:, 2], -T[:, 1], sign], 1).astype(np.float32)
                accs.append(dict(bufferView=add(GT.tobytes(), 34962), componentType=5126, count=len(GT), type="VEC4")); attr["TANGENT"] = len(accs) - 1
            if M["emit"]: md["emissiveFactor"] = list(M["emit"])
            if M["alpha"] < 1.0: md["alphaMode"] = "BLEND"
            elif M["mask"]: md["alphaMode"] = "MASK"; md["alphaCutoff"] = 0.5
            if M["double"] is not None and (M["double"] or M["alpha"] < 1.0 or M["mask"]): md["doubleSided"] = True   # double=None 이면 언제나 한 면만
            mats.append(md)
            prims.append(dict(attributes=attr,
                              indices=index, material=len(mats) - 1))
        gj = dict(asset=dict(version="2.0", generator="hare-tokidoki-ame tools/mesh/make_props.py"), scene=0,
                  scenes=[dict(nodes=[0])], nodes=[dict(name=s.name, mesh=0)],
                  meshes=[dict(name=s.name, primitives=prims)], materials=mats, accessors=accs, bufferViews=views,
                  buffers=[dict(byteLength=off)])
        if imgs:
            gj.update(images=imgs, textures=texs, samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)])
        js = json.dumps(gj, ensure_ascii=False).encode("utf8"); js += b" " * ((-len(js)) % 4)
        bin_ = b"".join(bufs)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
            f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
            f.write(struct.pack("<II", len(bin_), 0x004E4942)); f.write(bin_)
        return len(bin_) + len(js)


# -------------------------------------------------------------------- 그림(글자판)
def font(px):
    return ImageFont.truetype(FONT, int(px))


def sign(w, h, bg="#ffffff", lines=(), border=None, border_w=0.03, noise=0.0, seed=0, mode="RGB"):
    """글자판 그림. lines = [(글, 높이비, 색, 가운데 y비, (x비 기본 0.5), 세로쓰기?)]. w,h 는 픽셀."""
    im = Image.new(mode, (w, h), bg)
    d = ImageDraw.Draw(im)
    if border:
        bw = int(min(w, h) * border_w)
        d.rectangle([bw // 2, bw // 2, w - bw // 2 - 1, h - bw // 2 - 1], outline=border, width=bw)
    for ln in lines:
        txt, hf, col, yf = ln[:4]
        xf = ln[4] if len(ln) > 4 else 0.5
        vert = ln[5] if len(ln) > 5 else False
        f = font(h * hf)
        if vert:
            cy = h * yf - len(txt) * h * hf * 0.55
            for ch in txt:
                bb = d.textbbox((0, 0), ch, font=f)
                d.text((w * xf - (bb[2] + bb[0]) / 2, cy), ch, font=f, fill=col); cy += h * hf * 1.1
            continue
        bb = d.textbbox((0, 0), txt, font=f)
        tw = bb[2] - bb[0]
        if tw > w * 0.94:                          # 넘치면 줄임
            f = font(h * hf * w * 0.94 / tw); bb = d.textbbox((0, 0), txt, font=f); tw = bb[2] - bb[0]
        d.text((w * xf - tw / 2 - bb[0], h * yf - (bb[3] + bb[1]) / 2), txt, font=f, fill=col)
    if noise > 0: im = grime(im, noise, seed)
    return im


def grime(im, amount=0.15, seed=0, tint=(120, 100, 70)):
    """바램·얼룩: 낮은 주파수 잡음으로 누렇게."""
    rng = np.random.default_rng(seed)
    w, h = im.size
    n = rng.random((max(2, h // 32), max(2, w // 32)))
    n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = np.asarray(im.convert("RGB"), float)
    t = np.array(tint, float)
    a = a * (1 - amount * n[..., None]) + t * amount * n[..., None]
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    if im.mode == "RGBA": out.putalpha(im.getchannel("A"))
    return out


def lined_paper(w, h, color="#f3efe4", line="#9fb3c8", step=0.06, margin=0.12, scribble=0.0, seed=0, ink="#3a3a48"):
    """줄 공책·장부 한 바닥. scribble>0 이면 줄마다 연필 글씨 같은 흔적(읽히지 않음)."""
    im = Image.new("RGB", (w, h), color); d = ImageDraw.Draw(im)
    rng = np.random.default_rng(seed)
    y = h * margin
    while y < h * 0.95:
        d.line([(w * 0.05, y), (w * 0.95, y)], fill=line, width=max(1, h // 400))
        if scribble and rng.random() < scribble:
            x = w * 0.08; xe = w * rng.uniform(0.4, 0.9)
            while x < xe:
                L = rng.uniform(0.02, 0.07) * w
                pts = [(x + t * L, y - h * step * (0.25 + 0.35 * abs(math.sin(t * 9 + x)))) for t in np.linspace(0, 1, 8)]
                d.line(pts, fill=ink, width=max(1, h // 300)); x += L + w * 0.015
        y += h * step
    d.line([(w * 0.12, 0), (w * 0.12, h)], fill="#d98a8a", width=max(1, h // 400))
    return im
