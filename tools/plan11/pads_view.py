"""집 단·옹벽 확인 그림: 지도(옹벽 높이 색·문·단 높이) + 3D(0.5 m 격자로 찍은 땅 + 집 상자).
python3 pads_view.py data/base.json data/lanes.json PADS.json OUT폴더 [THREE 패키지 폴더] [--views …]"""
import os, sys, os, json, shutil, subprocess
import numpy as np, matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt, matplotlib.font_manager as fm
from matplotlib.path import Path
from matplotlib.collections import LineCollection
from scipy import ndimage
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from shapely.strtree import STRtree
HERE = os.path.dirname(os.path.abspath(__file__))
font = os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Regular.otf"); fm.fontManager.addfont(font); plt.rcParams["font.family"] = fm.FontProperties(fname=font).get_name()
args = [a for a in sys.argv[1:] if not a.startswith("--views=")]; VW = next((a[8:] for a in sys.argv if a.startswith("--views=")), "")
bp, lp, pp, OUT = args[:4]; THREE = args[4] if len(args) > 4 else None; os.makedirs(OUT, exist_ok=True)
J = json.load(open(bp)); Hd = np.load(bp.replace(".json", "_dem1.npz") if os.path.exists(bp.replace(".json", "_dem1.npz")) else bp.replace(".json", "_dem.npz"))["H"].astype(float); d = J["dem"]; LJ = json.load(open(lp)); R = json.load(open(pp)); bx = R["box"]
Hsm = ndimage.gaussian_filter(Hd, 1.0 if 'ground' in R and '실측' in R['ground'] else 2.5)
def zf(A, x, y): return ndimage.map_coordinates(A, [np.asarray(y, float) - d["y0"], np.asarray(x, float) - d["x0"]], order=1, mode="nearest")
# ── 지도 ──
fig, ax = plt.subplots(figsize=(22, 22 * (bx[3] - bx[2]) / (bx[1] - bx[0])))
xs = np.arange(Hd.shape[1]) + d["x0"]; ys = np.arange(Hd.shape[0]) + d["y0"]
ax.contour(xs, ys, Hd, levels=np.arange(0, 120, 1), colors="#9a9", linewidths=.3); cs = ax.contour(xs, ys, Hd, levels=np.arange(0, 120, 5), colors="#575", linewidths=.8); ax.clabel(cs, fmt="%d", fontsize=8)
from matplotlib.patches import PathPatch
def cpath(p):
    vs, cs = [], []
    for ring in [p["ext"]] + p["holes"]:
        vs += ring; cs += [Path.MOVETO] + [Path.LINETO] * (len(ring) - 2) + [Path.CLOSEPOLY]
    return Path(vs, cs)
for k, c in (("road", "#c9ccd2"), ("lane", "#f0c08a")):
    for p in LJ[k]: ax.add_patch(PathPatch(cpath(p), fc=c, ec="none", zorder=0.5))
for h in R["houses"]:
    q = np.asarray(h["pad"]); ax.fill(q[:, 0], q[:, 1], color="#e9e4d6", ec="#b8b09c", lw=.5)
    q = np.asarray(h["poly"]); ax.fill(q[:, 0], q[:, 1], color="#b7a892", ec="#5b5046", lw=.5); c = q[:-1].mean(0)
    ax.text(c[0], c[1], "%.1f" % h["z"], fontsize=7, ha="center", va="center", clip_on=True)
    if h["door"]:
        a = h["door"]["at"]; b = h["door"]["lane_at"]; ax.plot([a[0], b[0]], [a[1], b[1]], color="#0a58ca", lw=1.6); ax.plot(a[0], a[1], "s", color="#0a58ca", ms=4)
        if h["door"]["steps"]: ax.text(b[0], b[1], "%+d단" % (h["door"]["steps"] * (1 if h["door"]["dz"] > 0 else -1)), fontsize=6.5, color="#0a58ca", clip_on=True)
    else: ax.plot(c[0], c[1] - 1.5, "x", color="#d00", ms=7)
segs, cols, lws = [], [], []
for w in R["walls"]:
    P = np.asarray(w["line"]); hh = np.asarray(w["top"]) - np.asarray(w["bot"])
    for i in range(len(P) - 1):
        v = max(hh[i], hh[i + 1]); segs.append(P[i:i + 2]); cols.append("#888" if w["kind"] in ("집 밑동", "맞벽") else "#2bb673" if v < 1 else "#f2a100" if v < 2 else "#e02020" if v < 4 else "#7a00c8"); lws.append(1.2 + 0.5 * min(v, 5))
ax.add_collection(LineCollection(segs, colors=cols, linewidths=lws))
ax.set_xlim(bx[0], bx[1]); ax.set_ylim(bx[2], bx[3]); ax.set_aspect("equal"); ax.set_title("집 단 높이(숫자)·문(파랑)·옹벽(초록 1 m 밑 · 주황 1~2 · 빨강 2~4 · 보라 4 넘음 · 회색 = 집 벽이 땅까지 내려감), 빨간 × = 골목에 안 닿는 집", fontsize=13)
fig.tight_layout(); fig.savefig(os.path.join(OUT, "pads_map.png"), dpi=70)
if not THREE: sys.exit()
# ── 3D: 0.5 m 격자 ──
S = 0.5; gx = np.arange(bx[0], bx[1] + 1e-6, S); gy = np.arange(bx[2], bx[3] + 1e-6, S); X, Y = np.meshgrid(gx, gy); pts = np.c_[X.ravel(), Y.ravel()]
Z = zf(Hd, X, Y); K = np.zeros(X.shape, int)                      # 0 맨땅 1 골목 2 찻길 3 집 단
def mask(poly):
    q = np.asarray(poly); m = np.zeros(len(pts), bool); sel = (pts[:, 0] >= q[:, 0].min()) & (pts[:, 0] <= q[:, 0].max()) & (pts[:, 1] >= q[:, 1].min()) & (pts[:, 1] <= q[:, 1].max())
    if sel.any(): m[sel] = Path(q).contains_points(pts[sel])
    return m.reshape(X.shape)
cl = [LineString(P["pts"]) for P in J["paths"] if len(P["pts"]) > 1]; ct = STRtree(cl)
for k, code in (("road", 2), ("lane", 1)):
    for p in LJ[k]:
        m = mask(p["ext"])
        for hh_ in p["holes"]: m &= ~mask(hh_)
        if not m.any(): continue
        ii = np.argwhere(m)
        for a, b in ii:
            pt = Point(X[a, b], Y[a, b]); c = cl[int(ct.nearest(pt))]
            if c.distance(pt) < 5: q = c.interpolate(c.project(pt)); Z[a, b] = zf(Hsm, [q.x], [q.y])[0]
            else: Z[a, b] = zf(Hsm, [pt.x], [pt.y])[0]
            K[a, b] = code
for h in R["houses"]:
    m = mask(h["pad"]) & (K == 0); Z[m] = h["z"]; K[m] = 3
B = [dict(poly=h["poly"][:-1], z0=h["z"], top=h["z"] + (3.2 if Polygon(h["poly"]).area < 40 else 6.0), ft=h["ft"]) for h in R["houses"]]
cx, cy = (bx[0] + bx[1]) / 2, (bx[2] + bx[3]) / 2; zc = float(np.median(Z)); wx, wy = bx[1] - bx[0], bx[3] - bx[2]
views = VW or f"남쪽_위:{cx},{bx[2] - wy * 0.55},{zc + wy * 0.75},{cx},{cy},{zc};동쪽_위:{bx[1] + wx * 0.5},{cy - wy * 0.2},{zc + wx * 0.55},{cx},{cy},{zc}"
data = dict(nx=len(gx), ny=len(gy), x0=bx[0], y0=bx[2], S=S, H=np.round(Z, 2).ravel().tolist(), K=K.ravel().tolist(), B=B,
            views=[dict(name=v.split(":")[0], p=[float(t) for t in v.split(":")[1].split(",")]) for v in views.split(";") if v])
json.dump(data, open(os.path.join(OUT, "data.json"), "w")); shutil.copytree(os.path.join(THREE, "build"), os.path.join(OUT, "three/build"), dirs_exist_ok=True)
open(os.path.join(OUT, "index.html"), "w").write('''<!doctype html><html><body style="margin:0;background:#cfd8e0">
<script type="importmap">{"imports":{"three":"./three/build/three.module.js"}}</script>
<script type="module">
import * as THREE from 'three';
const D = await (await fetch('data.json')).json(); const W = 1800, Hh = 1100;
const r = new THREE.WebGLRenderer({antialias: true, preserveDrawingBuffer: true}); r.setSize(W, Hh); document.body.appendChild(r.domElement);
const sc = new THREE.Scene(); sc.background = new THREE.Color('#cfd8e0');
sc.add(new THREE.HemisphereLight(0xffffff, 0x556655, 1.5)); const sun = new THREE.DirectionalLight(0xffffff, 1.9); sun.position.set(-70, 120, 60); sc.add(sun);
const P = (x, y, z) => [x, z, -y]; const C = ['#8fa676', '#d9b98a', '#a9adb3', '#d8d2c4'].map(c => new THREE.Color(c)); const WALL = new THREE.Color('#9c968a'), CUT = new THREE.Color('#a8905e');
const pos = [], col = []; const V = (i, j) => new THREE.Vector3(...P(D.x0 + i * D.S, D.y0 + j * D.S, D.H[j * D.nx + i]));
const n_ = new THREE.Vector3(), e1 = new THREE.Vector3(), e2 = new THREE.Vector3();
for (let j = 0; j < D.ny - 1; j++) for (let i = 0; i < D.nx - 1; i++) { const a = V(i, j), b = V(i + 1, j), c = V(i, j + 1), d = V(i + 1, j + 1);
  const ks = [D.K[j * D.nx + i], D.K[j * D.nx + i + 1], D.K[(j + 1) * D.nx + i], D.K[(j + 1) * D.nx + i + 1]];
  for (const t of [[a, c, b], [b, c, d]]) { e1.subVectors(t[1], t[0]); e2.subVectors(t[2], t[0]); n_.crossVectors(e1, e2).normalize(); let cc;
    if (Math.abs(n_.y) < 0.55) cc = ks.some(k => k > 0) ? WALL : CUT; else { const cnt = {}; ks.forEach(k => cnt[k] = (cnt[k] || 0) + 1); let best = ks[0]; for (const k in cnt) if (cnt[k] > cnt[best]) best = +k; cc = C[best]; }
    for (const v of t) { pos.push(v.x, v.y, v.z); col.push(cc.r, cc.g, cc.b); } } }
const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeVertexNormals();
sc.add(new THREE.Mesh(g, new THREE.MeshLambertMaterial({vertexColors: true, side: THREE.DoubleSide, flatShading: true})));
for (const b of D.B) { const sh = new THREE.Shape(b.poly.map(p => new THREE.Vector2(p[0], p[1]))); const eg = new THREE.ExtrudeGeometry(sh, {depth: b.top - b.z0, bevelEnabled: false}); eg.rotateX(-Math.PI / 2);
  const m = new THREE.Mesh(eg, new THREE.MeshLambertMaterial({color: 0xf4efe6, transparent: true, opacity: 0.55})); m.position.y = b.z0; sc.add(m);
  const e = new THREE.LineSegments(new THREE.EdgesGeometry(eg, 30), new THREE.LineBasicMaterial({color: 0x4a4038})); e.position.y = b.z0; sc.add(e); }
const cam = new THREE.PerspectiveCamera(45, W / Hh, 0.5, 2000); window.shots = [];
for (const v of D.views) { const p = v.p; cam.position.set(...P(p[0], p[1], p[2])); cam.lookAt(...P(p[3], p[4], p[5])); r.render(sc, cam); window.shots.push([v.name, r.domElement.toDataURL('image/jpeg', 0.9)]); }
window.ready = true;
</script></body></html>''')
js = os.path.join(OUT, "shoot.js")
open(js, "w").write('''const {chromium} = require('playwright'); const fs = require('fs'); const http = require('http'); const path = require('path'); const root = process.argv[2];
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); try { const b = fs.readFileSync(f);
  s.setHeader('Content-Type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : 'text/html'); s.end(b); } catch (e) { s.statusCode = 404; s.end(); } }).listen(8768);
(async () => { const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await b.newPage(); await pg.goto('http://127.0.0.1:8768/index.html'); await pg.waitForFunction('window.ready===true', null, {timeout: 300000});
  for (const [n, u] of await pg.evaluate('window.shots')) fs.writeFileSync(path.join(root, n + '.jpg'), Buffer.from(u.split(',')[1], 'base64'));
  await b.close(); srv.close(); console.log('ok'); })();''')
subprocess.run(["node", js, OUT], check=True, cwd=OUT)
