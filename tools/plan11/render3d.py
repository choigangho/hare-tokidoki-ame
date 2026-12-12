"""바탕 3D 그림: 땅(항공사진 입힘) + 실제 집 윤곽을 세운 상자 + 역할 이름표 → 헤드리스 크로미움 사진.
python3 render3d.py BASE.json PHOTO.jpg PHOTO_BOX(x0,x1,y0,y1 우리 좌표) THREE(패키지 폴더) OUT [--views "이름:x,y,z,tx,ty,tz;…"]
좌표: 설계 (x 동, y 북, z 위) → three (x, z, -y)."""
import sys, os, json, shutil, subprocess, argparse
import numpy as np
from PIL import Image
from scipy import ndimage
import roles
HERE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser(); [ap.add_argument(a) for a in ("base", "photo", "pbox", "three", "out")]; ap.add_argument("--views", default=""); ap.add_argument("--labels", default="1")
A = ap.parse_args(); os.makedirs(A.out, exist_ok=True)
J = json.load(open(A.base)); H = np.load(A.base.replace(".json", "_dem.npz"))["H"].astype(float); d = J["dem"]; W, D = J["size"]
S = 2; Hs = H[::S, ::S]; ny, nx = Hs.shape
def z(x, y): return float(ndimage.map_coordinates(H, [[y - d["y0"]], [x - d["x0"]]], order=1, mode="nearest")[0])
im = Image.open(A.photo).convert("RGB"); px0, px1, py0, py1 = [float(v) for v in A.pbox.split(",")]
def pix(x, y): return int(np.clip((x - px0) / (px1 - px0) * im.width, 0, im.width - 1)), int(np.clip((py1 - y) / (py1 - py0) * im.height, 0, im.height - 1))
rng = np.random.RandomState(7); B = []
for b in J["buildings"]:
    p = np.asarray(b["poly"], float)
    if len(p) < 4: continue
    a = 0.5 * abs(np.dot(p[:-1, 0], p[1:, 1]) - np.dot(p[1:, 0], p[:-1, 1]))
    if a < 6: continue
    zs = [z(q[0], q[1]) for q in p]; c = p[:-1].mean(0)
    fl = 3 if b.get("ft") == 3102 else 1 if a < 40 else 2 if a < 260 or rng.rand() < .7 else 3     # 층수 어림: 튼튼한 건물 3층, 작은 집 1층, 나머지 2층
    col = im.getpixel(pix(c[0], c[1])); hh = 0.4 + fl * 2.8
    if b.get("ft") in (3111, 3112): hh = 3.2                                                      # 벽 없는 지붕(승강장 지붕 등)
    B.append(dict(poly=p[:-1].round(2).tolist(), z0=round(min(zs) - 0.3, 2), top=round(float(np.median(zs)) + hh, 2), col="#%02x%02x%02x" % col))
labs = []
for i, R in enumerate(roles.ROLES, 1):
    c = np.mean(R["poly"], 0) if "poly" in R else np.asarray(R["at"], float)
    labs.append(dict(n=i, name=R["name"], p=[float(c[0]), float(c[1]), z(c[0], c[1]) + 14], ch=R["change"]))
views = A.views or f"남쪽_하늘에서:{W*0.5},{-250},{215},{W*0.5},{D*0.40},{8};동쪽_하늘에서:{W+215},{-10},{150},{W*0.48},{D*0.45},{15}"
data = dict(nx=nx, ny=ny, x0=d["x0"], y0=d["y0"], S=S, H=Hs.round(2).ravel().tolist(), B=B, labs=labs if A.labels == "1" else [], pbox=[px0, px1, py0, py1],
            play=[[p[0], p[1], z(p[0], p[1])] for p in roles.PLAY],
            views=[dict(name=v.split(":")[0], p=[float(t) for t in v.split(":")[1].split(",")]) for v in views.split(";") if v])
json.dump(data, open(os.path.join(A.out, "data.json"), "w")); im.save(os.path.join(A.out, "photo.jpg"), quality=90)
shutil.copytree(os.path.join(A.three, "build"), os.path.join(A.out, "three/build"), dirs_exist_ok=True)
shutil.copy(os.path.join(HERE, "../../game10/ui/fonts/PretendardJP-Medium.otf"), os.path.join(A.out, "f.otf"))
open(os.path.join(A.out, "index.html"), "w").write('''<!doctype html><html><head><style>@font-face{font-family:P;src:url(f.otf)}body{margin:0;background:#cfd8e0;font-family:P}
.l{position:absolute;transform:translate(-50%,-100%);font-size:17px;color:#111;background:rgba(255,255,255,.88);border-radius:6px;padding:2px 7px;white-space:nowrap;border-left:6px solid #888}
.s{position:absolute;width:2px;background:rgba(255,255,255,.9)}</style></head><body><div id="w" style="position:relative;width:1800px;height:1100px;overflow:hidden"></div>
<script type="importmap">{"imports":{"three":"./three/build/three.module.js"}}</script>
<script type="module">
import * as THREE from 'three';
const D = await (await fetch('data.json')).json(); const W = 1800, Hh = 1100; const w = document.getElementById('w');
const r = new THREE.WebGLRenderer({antialias: true, preserveDrawingBuffer: true}); r.setSize(W, Hh); w.appendChild(r.domElement);
const sc = new THREE.Scene(); sc.background = new THREE.Color('#cfd8e0'); sc.fog = new THREE.Fog('#cfd8e0', 350, 900);
sc.add(new THREE.HemisphereLight(0xffffff, 0x667766, 1.9)); const sun = new THREE.DirectionalLight(0xffffff, 1.5); sun.position.set(-80, 160, 120); sc.add(sun);
const P = (x, y, z) => [x, z, -y];
const tex = await new THREE.TextureLoader().loadAsync('photo.jpg'); tex.colorSpace = THREE.SRGBColorSpace;
const pos = [], uv = [], idx = [];
for (let j = 0; j < D.ny; j++) for (let i = 0; i < D.nx; i++) { const x = D.x0 + i * D.S, y = D.y0 + j * D.S; pos.push(...P(x, y, D.H[j * D.nx + i]));
  uv.push((x - D.pbox[0]) / (D.pbox[1] - D.pbox[0]), (y - D.pbox[2]) / (D.pbox[3] - D.pbox[2])); }
for (let j = 0; j < D.ny - 1; j++) for (let i = 0; i < D.nx - 1; i++) { const a = j * D.nx + i; idx.push(a, a + 1, a + D.nx, a + 1, a + D.nx + 1, a + D.nx); }
const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
sc.add(new THREE.Mesh(g, new THREE.MeshLambertMaterial({map: tex})));
for (const b of D.B) { const sh = new THREE.Shape(b.poly.map(p => new THREE.Vector2(p[0], p[1]))); const eg = new THREE.ExtrudeGeometry(sh, {depth: b.top - b.z0, bevelEnabled: false}); eg.rotateX(-Math.PI / 2);
  const c = new THREE.Color(b.col); const wall = c.clone().lerp(new THREE.Color('#e9e2d4'), 0.75);
  const m = new THREE.Mesh(eg, [new THREE.MeshLambertMaterial({color: c}), new THREE.MeshLambertMaterial({color: wall})]); m.position.y = b.z0; sc.add(m);
  const e = new THREE.LineSegments(new THREE.EdgesGeometry(eg, 30), new THREE.LineBasicMaterial({color: 0x4a4038, transparent: true, opacity: .55})); e.position.y = b.z0; sc.add(e); }
{ const pts = D.play.concat([D.play[0]]).map(p => new THREE.Vector3(...P(p[0], p[1], p[2] + 1.5)));
  const ln = new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), new THREE.LineDashedMaterial({color: 0xd0006f, dashSize: 6, gapSize: 3})); ln.computeLineDistances(); sc.add(ln); }
const cam = new THREE.PerspectiveCamera(42, W / Hh, 1, 2000); const CC = {'그대로': '#1a7f37', '손봄': '#0969da', '바꿔 끼움': '#bf5700', '새로 넣음': '#cf222e'};
window.shoot = (k) => { const v = D.views[k]; const p = v.p; cam.position.set(...P(p[0], p[1], p[2])); cam.lookAt(...P(p[3], p[4], p[5])); cam.updateMatrixWorld(); r.render(sc, cam);
  document.querySelectorAll('.l,.s').forEach(e => e.remove());
  for (const L of D.labs) { const a = new THREE.Vector3(...P(L.p[0], L.p[1], L.p[2])).project(cam), b0 = new THREE.Vector3(...P(L.p[0], L.p[1], L.p[2] - 14)).project(cam);
    if (a.z > 1 || Math.abs(a.x) > 1 || Math.abs(a.y) > 1) continue; const X = (a.x + 1) / 2 * W, Y = (1 - a.y) / 2 * Hh, Y0 = (1 - b0.y) / 2 * Hh;
    const s = document.createElement('div'); s.className = 's'; s.style.left = X + 'px'; s.style.top = Y + 'px'; s.style.height = Math.max(0, Y0 - Y) + 'px'; w.appendChild(s);
    const e = document.createElement('div'); e.className = 'l'; e.textContent = L.n + ' ' + L.name; e.style.left = X + 'px'; e.style.top = Y + 'px'; e.style.borderLeftColor = CC[L.ch]; w.appendChild(e); }
  return v.name; };
await document.fonts.load('17px P'); window.nviews = D.views.length; window.ready = true;
</script></body></html>''')
js = os.path.join(A.out, "shoot.js")
open(js, "w").write('''const {chromium} = require('playwright'); const fs = require('fs'); const http = require('http'); const path = require('path');
const root = process.argv[2];
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); try { const b = fs.readFileSync(f);
  s.setHeader('Content-Type', f.endsWith('.js') ? 'text/javascript' : f.endsWith('.json') ? 'application/json' : f.endsWith('.jpg') ? 'image/jpeg' : f.endsWith('.otf') ? 'font/otf' : 'text/html'); s.end(b); } catch (e) { s.statusCode = 404; s.end(); } }).listen(8767);
(async () => { const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await b.newPage({viewport: {width: 1800, height: 1100}}); pg.on('console', m => console.log(m.text())); await pg.goto('http://127.0.0.1:8767/index.html');
  await pg.waitForFunction('window.ready===true', null, {timeout: 300000}); const n = await pg.evaluate('window.nviews');
  for (let k = 0; k < n; k++) { const name = await pg.evaluate('window.shoot(' + k + ')'); await pg.screenshot({path: path.join(root, name + '.jpg'), quality: 88, type: 'jpeg'}); }
  await b.close(); srv.close(); console.log('ok', n); })();''')
subprocess.run(["node", js, A.out], check=True, cwd=A.out)
