"""땅 층 3D 눈 확인: land.py 가 남긴 view3d.npz/json → three.js 장면 → 헤드리스 크로미움 사진.
python3 render3d.py <land.py 결과 폴더> <three.js 패키지 폴더(three/build 있는 곳)> [--views 이름:x,y,z,tx,ty,tz;...]
좌표: 설계 (x, y 남+, z 위) → three (x, z, -y) (Godot 와 같음). 집·건물은 반투명 상자(높이 5.5 m)로 자리만."""
import sys, os, json, shutil, subprocess, argparse
import numpy as np

COL = ["#8fa676", "#b59a68", "#d8d2c4", "#70737a", "#b4afa2", "#2f5ed8", "#f2b705", "#27a84a", "#d3a184", "#9d86bd", "#99a2ac", "#e2c27a", "#8a7350", "#6f8f4e"]   # 12 밭 단 윗면(흙), 13 밭 턱(풀)
ap = argparse.ArgumentParser(); ap.add_argument("src"); ap.add_argument("three"); ap.add_argument("--out", default=None)
ap.add_argument("--views", default="")
A = ap.parse_args()
OUT = A.out or os.path.join(A.src, "r3d"); os.makedirs(OUT, exist_ok=True)
Z = np.load(os.path.join(A.src, "view3d.npz")); V = json.load(open(os.path.join(A.src, "view3d.json")))
H, K = Z["H"], Z["K"]; x0, y0, S = float(Z["x0"]), float(Z["y0"]), float(Z["S"])
ny, nx = H.shape
MESH = os.path.join(A.src, "mesh.json")
mesh = json.load(open(MESH)) if os.path.exists(MESH) else None
data = dict(mesh=mesh, nx=nx, ny=ny, x0=x0, y0=y0, S=S, H=H.round(3).ravel().tolist(), K=K.ravel().tolist(), col=COL, solids=V["solids"])
cx, cy = x0 + nx * S / 2, y0 + ny * S / 2; zc = float(np.median(H))
views = A.views or (f"전경_아래에서:{cx},{y0 - 25},{zc + 32},{cx},{cy + 5},{zc};"
                    f"전경_동쪽:{x0 + nx * S + 25},{cy - 15},{zc + 28},{cx},{cy},{zc};"
                    f"골짜기_가까이:{cx - 8},{cy - 30},{zc + 10},{cx - 6},{cy + 5},{zc + 2}")
data["views"] = [dict(name=v.split(":")[0], p=[float(t) for t in v.split(":")[1].split(",")]) for v in views.split(";") if v]
shutil.copytree(A.three, os.path.join(OUT, "three"), dirs_exist_ok=True)
json.dump(data, open(os.path.join(OUT, "data.json"), "w"))
open(os.path.join(OUT, "index.html"), "w").write('''<!doctype html><html><body style="margin:0;background:#cfd8e0">
<script type="importmap">{"imports":{"three":"./three/build/three.module.js"}}</script>
<script type="module">
import * as THREE from 'three';
const D = await (await fetch('data.json')).json();
const W = 1600, Hh = 1000;
const r = new THREE.WebGLRenderer({antialias: true, preserveDrawingBuffer: true}); r.setSize(W, Hh); document.body.appendChild(r.domElement);
const sc = new THREE.Scene(); sc.background = new THREE.Color('#cfd8e0'); sc.fog = new THREE.Fog('#cfd8e0', 120, 320);
sc.add(new THREE.HemisphereLight(0xffffff, 0x556655, 1.6)); const sun = new THREE.DirectionalLight(0xffffff, 1.6); sun.position.set(-60, 120, 80); sc.add(sun);
const P = (x, y, z) => [x, z, -y];
if (D.mesh) {                     // 선으로 자른 땅(vector.py)
  const pos = [], col = []; const C = D.col.map(c => new THREE.Color(c)); const t = D.mesh.tri;
  for (let i = 0; i < D.mesh.tc.length; i++) { const cc = C[D.mesh.tc[i]];
    for (let c = 0; c < 3; c++) { const o = (i * 3 + c) * 3; pos.push(...P(t[o], t[o + 1], t[o + 2])); col.push(cc.r, cc.g, cc.b); } }
  const w = D.mesh.walls, WC = new THREE.Color('#cbc6ba');
  for (let i = 0; i < w.length; i += 12) { const q = [0, 1, 2, 0, 2, 3];
    for (const k of q) { pos.push(...P(w[i + k * 3], w[i + k * 3 + 1], w[i + k * 3 + 2])); col.push(WC.r, WC.g, WC.b); } }
  const sm = D.mesh.seams || [], SC = C[1];
  for (let i = 0; i < sm.length; i += 12) { for (const k of [0, 1, 2, 0, 2, 3]) { pos.push(...P(sm[i + k * 3], sm[i + k * 3 + 1], sm[i + k * 3 + 2])); col.push(SC.r, SC.g, SC.b); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeVertexNormals();
  sc.add(new THREE.Mesh(g, new THREE.MeshLambertMaterial({vertexColors: true, side: THREE.DoubleSide, flatShading: true})));
  const lp = []; for (const r of D.mesh.runs) for (let i = 0; i + 1 < r.length; i++) { }
} else {
// 땅: 칸(네모)마다 두 삼각형, 색은 칸 종류로 평평하게. 가파른 면(옹벽·단 사이)은 옹벽/法面 색
const g = new THREE.BufferGeometry(); const pos = [], col = [];
const C = D.col.map(c => new THREE.Color(c)); const WALL = new THREE.Color('#cbc6ba'), CUT = C[1];
const V = (i, j) => { const k = j * D.nx + i; return new THREE.Vector3(...P(D.x0 + i * D.S, D.y0 + j * D.S, D.H[k])); };
const n_ = new THREE.Vector3(), e1 = new THREE.Vector3(), e2 = new THREE.Vector3();
for (let j = 0; j < D.ny - 1; j++) for (let i = 0; i < D.nx - 1; i++) {
  const a = V(i, j), b = V(i + 1, j), c = V(i, j + 1), d = V(i + 1, j + 1);
  const ks = [D.K[j * D.nx + i], D.K[j * D.nx + i + 1], D.K[(j + 1) * D.nx + i], D.K[(j + 1) * D.nx + i + 1]];
  for (const t of [[a, c, b], [b, c, d]]) {
    e1.subVectors(t[1], t[0]); e2.subVectors(t[2], t[0]); n_.crossVectors(e1, e2).normalize();
    let cc;
    if (Math.abs(n_.y) < 0.6) cc = ks.includes(2) ? WALL : CUT;           // 약 53° 넘게 선 면
    else { const cnt = {}; ks.forEach(k => cnt[k] = (cnt[k] || 0) + 1); let best = ks[0]; for (const k in cnt) if (cnt[k] > cnt[best]) best = +k; cc = C[best === 2 ? 1 : best]; }
    for (const v of t) { pos.push(v.x, v.y, v.z); col.push(cc.r, cc.g, cc.b); }
  }
}
g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.computeVertexNormals();
sc.add(new THREE.Mesh(g, new THREE.MeshLambertMaterial({vertexColors: true, side: THREE.DoubleSide, flatShading: true})));
}
// 등고선 대신 1 m 마다 옅은 선: 생략(색 띠로 충분)
for (const s of D.solids) {
  const sh = new THREE.Shape(s.poly.map(p => new THREE.Vector2(p[0], p[1])));
  const h = s.kind === 'building' ? 8.0 : 5.5;
  const eg = new THREE.ExtrudeGeometry(sh, {depth: h, bevelEnabled: false});
  eg.rotateX(-Math.PI / 2); // (x, y, z) → (x, z, -y): 모양의 y 를 -z 로
  const m = new THREE.Mesh(eg, new THREE.MeshLambertMaterial({color: s.kind === 'building' ? 0xb7a2d6 : 0xf4efe6, transparent: true, opacity: 0.28, depthWrite: false}));
  m.position.y = s.z; sc.add(m);
  const e = new THREE.LineSegments(new THREE.EdgesGeometry(eg), new THREE.LineBasicMaterial({color: 0x5a4a3a})); e.position.y = s.z; sc.add(e);
}
const cam = new THREE.PerspectiveCamera(50, W / Hh, 0.3, 800);
window.shots = [];
for (const v of D.views) {
  const p = v.p; cam.position.set(...P(p[0], p[1], p[2])); cam.lookAt(...P(p[3], p[4], p[5])); r.render(sc, cam);
  window.shots.push([v.name, r.domElement.toDataURL('image/png')]);
}
window.ready = true;
</script></body></html>''')
js = os.path.join(OUT, "shoot.js")
open(js, "w").write('''const {chromium} = require('playwright'); const fs = require('fs'); const http = require('http'); const path = require('path');
const root = process.argv[2];
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); try { const b = fs.readFileSync(f);
  s.setHeader('Content-Type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : 'text/html'); s.end(b); } catch (e) { s.statusCode = 404; s.end(); } }).listen(8766);
(async () => { const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await b.newPage(); pg.on('console', m => console.log(m.text())); await pg.goto('http://127.0.0.1:8766/index.html');
  await pg.waitForFunction('window.ready===true', null, {timeout: 300000});
  const shots = await pg.evaluate('window.shots');
  for (const [n, u] of shots) fs.writeFileSync(path.join(root, n + '.png'), Buffer.from(u.split(',')[1], 'base64'));
  await b.close(); srv.close(); console.log('ok', shots.length); })();''')
subprocess.run(["node", js, OUT], check=True, cwd=OUT)
