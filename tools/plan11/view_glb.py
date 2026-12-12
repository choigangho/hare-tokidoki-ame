"""v11 glb 확인 그림(엔진 없이): make_world11.py 가 만든 SM_*.glb 를 three.js 로 읽어 여러 시점에서 찍음(재질 = 단색, 해 그림자).
python3 view_glb.py GLB폴더 OUT폴더 THREE패키지폴더 "이름:x,y,z,tx,ty,tz;..." [--w 1600 --h 1000]
좌표는 설계 m(x 동, y 북, z 위). 시점 높이 1.6 m 면 눈높이.
"""
import sys, os, json, shutil, subprocess

def main():
    G, OUT, THREE, VW = sys.argv[1:5]
    W = int(sys.argv[sys.argv.index("--w") + 1]) if "--w" in sys.argv else 1600; Hh = int(sys.argv[sys.argv.index("--h") + 1]) if "--h" in sys.argv else 1000
    os.makedirs(OUT, exist_ok=True)
    names = [f for f in sorted(os.listdir(G)) if f.endswith(".glb")]
    for f in names: shutil.copy(os.path.join(G, f), os.path.join(OUT, f))
    shutil.copytree(os.path.join(THREE, "build"), os.path.join(OUT, "three/build"), dirs_exist_ok=True)
    shutil.copytree(os.path.join(THREE, "examples/jsm"), os.path.join(OUT, "three/jsm"), dirs_exist_ok=True)
    views = [dict(name=v.split(":")[0], p=[float(t) for t in v.split(":")[1].split(",")]) for v in VW.split(";") if v]
    json.dump(dict(glb=names, views=views, W=W, H=Hh), open(os.path.join(OUT, "data.json"), "w"))
    open(os.path.join(OUT, "index.html"), "w").write('''<!doctype html><html><body style="margin:0">
<script type="importmap">{"imports":{"three":"./three/build/three.module.js","three/addons/":"./three/jsm/"}}</script>
<script type="module">
import * as THREE from 'three'; import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
const D = await (await fetch('data.json')).json();
const r = new THREE.WebGLRenderer({antialias: true, preserveDrawingBuffer: true}); r.setSize(D.W, D.H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; document.body.appendChild(r.domElement);
const sc = new THREE.Scene(); sc.background = new THREE.Color('#c9d3dc'); sc.fog = new THREE.Fog('#c9d3dc', 250, 900);
sc.add(new THREE.HemisphereLight(0xeef2ff, 0x5a5a48, 1.6));
const sun = new THREE.DirectionalLight(0xfff4e0, 2.2); sun.position.set(80, 160, 120); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -0.0008; sun.shadow.normalBias = 0.6;
Object.assign(sun.shadow.camera, {left: -260, right: 260, top: 260, bottom: -260, near: 1, far: 700}); sun.target.position.set(160, 0, -130); sc.add(sun); sc.add(sun.target);
const L = new GLTFLoader();
for (const n of D.glb) { const g = await L.loadAsync(n); g.scene.traverse(o => { if (o.isMesh) { const c = o.material.color; o.material = new THREE.MeshLambertMaterial({color: c, side: THREE.DoubleSide}); o.castShadow = !n.includes('Terrain'); o.receiveShadow = true; } }); sc.add(g.scene); }
const cam = new THREE.PerspectiveCamera(50, D.W / D.H, 0.1, 3000); window.shots = []; const P = (x, y, z) => [x, z, -y];
for (const v of D.views) { const p = v.p; cam.fov = p[2] - p[5] < 5 && Math.hypot(p[0] - p[3], p[1] - p[4]) < 60 ? 70 : 45; cam.updateProjectionMatrix(); cam.position.set(...P(p[0], p[1], p[2])); cam.lookAt(...P(p[3], p[4], p[5])); r.render(sc, cam); window.shots.push([v.name, r.domElement.toDataURL('image/jpeg', 0.9)]); }
window.ready = true;
</script></body></html>''')
    js = os.path.join(OUT, "shoot.js")
    open(js, "w").write('''const {chromium} = require('playwright'); const fs = require('fs'); const http = require('http'); const path = require('path'); const root = process.argv[2];
const T = {'.js': 'text/javascript', '.json': 'application/json', '.glb': 'model/gltf-binary', '.html': 'text/html'};
const srv = http.createServer((q, s) => { const f = path.join(root, decodeURIComponent(q.url.split('?')[0])); try { const b = fs.readFileSync(f); s.setHeader('Content-Type', T[path.extname(f)] || 'application/octet-stream'); s.end(b); } catch (e) { s.statusCode = 404; s.end(); } }).listen(8771);
(async () => { const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await b.newPage(); pg.on('console', m => { if (m.type() === 'error') console.log('page:', m.text()); }); await pg.goto('http://127.0.0.1:8771/index.html'); await pg.waitForFunction('window.ready===true', null, {timeout: 900000});
  for (const [n, u] of await pg.evaluate('window.shots')) fs.writeFileSync(path.join(root, n + '.jpg'), Buffer.from(u.split(',')[1], 'base64'));
  await b.close(); srv.close(); console.log('ok'); })();''')
    env = dict(os.environ, NODE_PATH=subprocess.run(["npm", "root", "-g"], capture_output=True, text=True).stdout.strip())
    subprocess.run(["node", js, OUT], check=True, cwd=OUT, env=env, timeout=1200)


if __name__ == "__main__":
    main()
