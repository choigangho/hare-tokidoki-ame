// 마을 검수대 — 직접 돌아다니며 검수하는 3D 마을(tools/review3d). 데이터 = build.py 가 만든 manifest.json + glb/.
// 좌표: glb·three = Godot(x, z, −y). 표(manifest)·핀 = 설계 m (x 동, y, z 위).
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/addons/libs/meshopt_decoder.module.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { MeshBVH, acceleratedRaycast } from 'three-mesh-bvh';
THREE.Mesh.prototype.raycast = acceleratedRaycast;
{
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const sleep = ms => new Promise(r => setTimeout(r, ms));
const D2T = (x, y, z) => new THREE.Vector3(x, z, -y);
const T2D = v => [+v.x.toFixed(2), +(-v.z).toFixed(2), +v.y.toFixed(2)];
const LIVE = ['review3d/live/', '/review3d/live/', 'mnt/project-files/review3d/live/', '/mnt/project-files/review3d/live/'];
const STATES = { ok: '반영됨', todo: '반영 전', wip: '작업 중', na: '해당 없음', unk: '확인 안 됨' };
const CYCLE = ['unk', 'ok', 'todo', 'wip', 'na'];
const PST = { new: '새 핀', sent: 'Claude에게 보냄', doing: '고치는 중', fixed: '고쳤음(확인해 주세요)', closed: '닫음' };
const CATS = ['뜸·틈', '관통', '길 막힘', '모양·비례', '고증', '재질·색', '기타'];
const GROUPS = [['ground', '땅·길'], ['walls', '담·옹벽'], ['finish', '마감 구역'], ['houses', '집'], ['buildings', '특수 건물·신사'], ['interiors', '실내'], ['props', '장면 소품'], ['trees', '나무'], ['far', '먼 경치']];
const ROOF = /roof|ridge|rafter|fascia|soffit|gutter|kawara|slate|parapet|B_band|canopy/i;
// 물렁한 것(잎·풀·덩굴·천) = 몸이 지나가도 되는 것(build.py SOFT 와 같게). 게임 충돌은 Town10 기준 그대로.
const SOFT = /^(TRleaf|T_(?!trunk|ground|terrace|norimen|outside)|H_plant|BG_(bamboo|sugi|broad|grass)|S_paper|S_rope|I_curtain|I_noren|I_futon)/;
const NO_COLLIDE = /^(W_stain|W_weep|R_line_white|LM_wire|BG_river|T_trunk)/;
const PRCOL = ['#4ea1ff', '#c77dff', '#ffb347', '#3dd6c6', '#ff7eb6', '#a3d65c', '#f2d14b', '#8fa3ff'];
const S = {
  man: null, src: '', base: '', files: null, db: null, comments: null, mode: 'orbit', tool: null,
  groups: new Map(), meshes: [], col: [], pins: new Map(), checks: new Map(), owners: new Map(), local: false,
  roof: false, xray: false, cut: false, cutH: 25, zonesOn: true, issuesOn: false, grid: 0, shadows: false,
  hidden: new Set(['far_off']), touch: matchMedia('(pointer:coarse)').matches, ready: false, tab: 'board', pinFilter: 'open', threads: new Map(), answers: new Map(), workOn: true, softOn: false, prHide: new Set(), prFocus: null,
  look: { yaw: 0, pitch: -0.3 }, keys: new Set(), fly: 8, stick: { x: 0, y: 0 }, run: false, up: 0,
  feet: new THREE.Vector3(), vy: 0, ground: false, crouch: false, narrowT: 0, mantle: null, measure: [], sel: null, openZones: new Set(),
};
try { S.hidden = new Set(JSON.parse(localStorage.getItem('r3d_hidden') || '[]')); } catch { S.hidden = new Set(); }

// ------------------------------------------------------------------ 화면
const canvas = $('#c');
let renderer;
try { renderer = new THREE.WebGLRenderer({ canvas, antialias: !S.touch, powerPreference: 'high-performance' }); }
catch (e) { document.querySelector('#loadtxt').textContent = '이 브라우저에선 3D(WebGL)를 켤 수 없어요. 다른 브라우저나 기기에서 열어 주세요.'; throw e; }
renderer.setPixelRatio(Math.min(devicePixelRatio, S.touch ? 1.5 : 2));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.localClippingEnabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
scene.background = new THREE.Color('#b8c8d5');
scene.fog = new THREE.Fog('#b8c8d5', 260, 1100);
const camera = new THREE.PerspectiveCamera(60, 1, 0.05, 3000);
const hemi = new THREE.HemisphereLight('#e6eef5', '#6d6558', 1.45); scene.add(hemi);
const sun = new THREE.DirectionalLight('#fff3e2', 2.4); sun.position.set(-60, 120, 40); scene.add(sun); scene.add(sun.target);
sun.shadow.mapSize.set(4096, 4096); Object.assign(sun.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 500 }); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.04;
const U = { grid: { value: 0 } };
const clipPlane = new THREE.Plane(new THREE.Vector3(0, -1, 0), 25);
const controls = new OrbitControls(camera, canvas);
controls.enableDamping = true; controls.dampingFactor = 0.12; controls.screenSpacePanning = false; controls.maxDistance = 700; controls.minDistance = 0.5;
controls.maxPolarAngle = Math.PI * 0.495;
controls.touches = { ONE: THREE.TOUCH.ROTATE, TWO: THREE.TOUCH.DOLLY_PAN };
const overlay = new THREE.Group(); scene.add(overlay);
function resize() { const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); drawMap(); }
addEventListener('resize', resize);

// ------------------------------------------------------------------ 재질
const MATS = new Map();
function patch(m) {
  m.onBeforeCompile = sh => {
    sh.uniforms.uGrid = U.grid;
    sh.vertexShader = 'varying vec3 vWP;\n' + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n vWP = (modelMatrix * vec4(transformed, 1.0)).xyz;');
    sh.fragmentShader = 'varying vec3 vWP;\nuniform float uGrid;\nfloat h3(vec3 p){p=fract(p*0.3183099+.1);p*=17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}\nfloat vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}\n' +
      sh.fragmentShader.replace('#include <color_fragment>', `
#if defined( USE_COLOR_ALPHA )
  diffuseColor.rgb *= clamp(vColor.rgb * 2.0, 0.0, 2.0) * mix(0.5, 1.0, vColor.a);
#elif defined( USE_COLOR )
  diffuseColor.rgb *= vColor;
#endif
  float nz = vn(vWP * 1.3) * 0.55 + vn(vWP * 6.0) * 0.45;
  diffuseColor.rgb *= 0.88 + 0.24 * nz;
  if (uGrid > 0.5) { vec3 g = abs(fract(vWP - 0.5) - 0.5) / max(fwidth(vWP), vec3(1e-4)); float l = min(min(g.x, g.y), g.z); diffuseColor.rgb = mix(diffuseColor.rgb * 0.55, diffuseColor.rgb, clamp(l, 0.0, 1.0)); }
`);
  };
  return m;
}
function matFor(src, hasCol, far) {
  const name = src.name || '?', key = name + (hasCol ? '|c' : '') + (far ? '|f' : '');
  if (MATS.has(key)) return MATS.get(key);
  const base = name.replace(/~v$/, '');
  const pal = S.man.palette[base];
  const col = pal ? new THREE.Color(pal) : (src.color ? src.color.clone() : new THREE.Color('#999'));
  const glass = /glass/i.test(base), lamp = /lamp|clock|sign/i.test(base) && /W_lamp|H_lamp|B_clock|B_sign/.test(base);
  const m = patch(new THREE.MeshLambertMaterial({ color: col, vertexColors: hasCol, side: THREE.DoubleSide }));
  if (glass) { m.transparent = true; m.opacity = 0.35; m.depthWrite = false; m.color.set('#a9c2cc'); }
  if (lamp) m.emissive = new THREE.Color('#ffe9b0').multiplyScalar(0.25);
  m.userData = { name, base, glass, far, soft: SOFT.test(base), c0: m.color.clone() };
  if (!far) m.clippingPlanes = [];
  MATS.set(key, m); return m;
}
function applyMatState() {
  for (const m of MATS.values()) {
    if (m.userData.far) continue;
    m.clippingPlanes = S.cut ? [clipPlane] : [];
    if (m.userData.soft && !m.userData.glass) {      // 재질 구분: 물렁한 것은 연두 반투명
      if (S.softOn) { m.color.set('#8fe07a'); m.transparent = true; m.opacity = 0.38; m.depthWrite = false; }
      else { m.color.copy(m.userData.c0); m.transparent = false; m.opacity = 1; m.depthWrite = true; }
    }
    m.needsUpdate = true;
  }
  for (const me of S.meshes) {
    const n = me.userData.mat; const g = me.userData.group;
    me.visible = !S.hidden.has(g) && !(S.roof && ROOF.test(n));
    const xr = S.xray && (g === 'houses' || g === 'buildings');
    if (xr !== !!me.userData.xr) {
      me.userData.xr = xr;
      if (xr) { me.userData.m0 = me.material; const c = me.material.clone(); c.onBeforeCompile = me.material.onBeforeCompile; c.transparent = true; c.opacity = 0.22; c.depthWrite = false; c.clippingPlanes = me.material.clippingPlanes; me.material = c; }
      else if (me.userData.m0) { me.material.dispose(); me.material = me.userData.m0; }
    } else if (xr) { me.material.clippingPlanes = S.cut ? [clipPlane] : []; me.material.needsUpdate = true; }
    me.castShadow = S.shadows && !me.userData.far; me.receiveShadow = S.shadows;
  }
  renderer.shadowMap.enabled = S.shadows; sun.castShadow = S.shadows;
  for (const m of MATS.values()) m.needsUpdate = true;
}

// ------------------------------------------------------------------ 불러오기
const loader = new GLTFLoader(); loader.setMeshoptDecoder(MeshoptDecoder);
function setLoad(f, t) { $('#loadbar i').style.width = Math.round(f * 100) + '%'; if (t != null) $('#loadtxt').textContent = t; }
function status(t, ms) { const s = $('#status'); if (!t) { s.style.display = 'none'; return; } s.textContent = t; s.style.display = 'block'; clearTimeout(status.t); if (ms) status.t = setTimeout(() => s.style.display = 'none', ms); }
const use = n => (window.claude && window.claude.use) ? Promise.race([window.claude.use(n), sleep(9000).then(() => null)]).catch(() => null) : Promise.resolve(null);
async function readLive(path) {
  let off = 0, size = Infinity, parts = [], rev = null;
  while (off < size) {
    const r = await S.files.read(path, { offset: off, length: 25 * 1024 * 1024 });
    if (rev && r.revision !== rev) { off = 0; parts = []; }
    rev = r.revision; size = r.size; parts.push(r.bytes); off += r.bytes.length; if (!r.bytes.length) break;
  }
  const out = new Uint8Array(size); let o = 0; for (const p of parts) { out.set(p, o); o += p.length; } return out.buffer;
}
async function findLive() {
  if (!S.files) return null;
  for (const p of LIVE) {
    try { const b = await readLive(p + 'manifest.json'); return { man: JSON.parse(new TextDecoder().decode(b)), base: p }; }
    catch (e) { if (e && (e.code === 'not_granted' || e.code === 'capability_disabled')) return null; }
  }
  return null;
}
async function chooseManifest() {
  let bundled = null;
  try { const r = await fetch('manifest.json'); if (r.ok) bundled = await r.json(); } catch { }
  setLoad(0.02, '공유 폴더에서 최신 마을 찾는 중…');
  S.files = await use('files');
  const live = await findLive();
  if (live && (!bundled || live.man.built > bundled.built)) { S.man = live.man; S.src = 'live'; S.base = live.base; }
  else if (bundled) { S.man = bundled; S.src = 'bundled'; S.base = ''; }
  else if (live) { S.man = live.man; S.src = 'live'; S.base = live.base; }
}
async function getGlb(id) {
  if (S.src === 'live') return readLive(S.base + 'glb/' + id + '.glb');
  // 페이지 사본: 아티팩트는 .glb 를 못 실어서 base64 글(.txt)로 넣음(build.py --site)
  const r = await fetch('glb/' + id + '.txt'); if (!r.ok) throw new Error(id + ' ' + r.status); const t = (await r.text()).trim();
  if (Uint8Array.fromBase64) return Uint8Array.fromBase64(t).buffer;
  const bin = atob(t); const u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i); return u.buffer;
}
const ORDER = ['ground', 'walls', 'finish', 'houses', 'buildings', 'interiors', 'props', 'trees', 'far'];
async function loadAll() {
  const L = [...S.man.layers].sort((a, b) => ORDER.indexOf(a.group) - ORDER.indexOf(b.group));
  const total = L.reduce((s, l) => s + l.bytes, 0); let got = 0, i = 0;
  const work = async () => {
    while (i < L.length) {
      const l = L[i++];
      try {
        const buf = await getGlb(l.id);
        const g = await new Promise((res, rej) => loader.parse(buf, '', res, rej));
        addLayer(l, g.scene);
      } catch (e) { console.warn('[r3d] 층 실패', l.id, e); status('층 못 읽음: ' + l.id, 4000); }
      got += l.bytes; setLoad(0.05 + 0.75 * got / total, `${l.label} (${(got / 1e6).toFixed(1)} / ${(total / 1e6).toFixed(1)} MB)`);
    }
  };
  await Promise.all([work(), work(), work()]);
}
const _v = new THREE.Vector3();
function addLayer(l, root) {
  let grp = S.groups.get(l.group); if (!grp) { grp = new THREE.Group(); grp.name = l.group; scene.add(grp); S.groups.set(l.group, grp); }
  root.updateMatrixWorld(true);
  const list = []; root.traverse(o => { if (o.isMesh) list.push(o); });
  const far = l.group === 'far';
  for (const o of list) {
    const g = o.geometry, p = g.attributes.position;
    const a = new Float32Array(p.count * 3);
    for (let k = 0; k < p.count; k++) { _v.fromBufferAttribute(p, k).applyMatrix4(o.matrixWorld); a[k * 3] = _v.x; a[k * 3 + 1] = _v.y; a[k * 3 + 2] = _v.z; }
    g.setAttribute('position', new THREE.BufferAttribute(a, 3));
    if (!g.attributes.normal) g.computeVertexNormals();
    g.computeBoundingBox(); g.computeBoundingSphere();
    const srcM = Array.isArray(o.material) ? o.material[0] : o.material;
    const mesh = new THREE.Mesh(g, matFor(srcM, !!g.attributes.color, far));
    mesh.userData = { layer: l.id, label: l.label, group: l.group, mat: srcM.name || '', far, near: l.near };
    mesh.matrixAutoUpdate = false; grp.add(mesh); S.meshes.push(mesh);
  }
}
async function buildBVH() {
  const list = S.meshes.filter(m => !m.userData.far);
  let tris = 0; const all = list.reduce((s, m) => s + (m.geometry.index ? m.geometry.index.count / 3 : m.geometry.attributes.position.count / 3), 0);
  let t0 = performance.now();
  for (const m of list) {
    m.geometry.boundsTree = new MeshBVH(m.geometry, { maxLeafTris: 8 });
    tris += m.geometry.index.count / 3;
    if (performance.now() - t0 > 40) { setLoad(0.8 + 0.18 * tris / all, '고르기·충돌 준비 ' + Math.round(100 * tris / all) + '%'); await sleep(0); t0 = performance.now(); }
  }
  S.col = list.filter(m => m.userData.group !== 'trees' && !NO_COLLIDE.test(m.userData.mat));
}

// ------------------------------------------------------------------ 고르기·땅
const ray = new THREE.Raycaster(); ray.firstHitOnly = false;
const ndc = new THREE.Vector2();
function pickAt(cx, cy) {
  const r = canvas.getBoundingClientRect(); ndc.set((cx - r.left) / r.width * 2 - 1, -(cy - r.top) / r.height * 2 + 1);
  ray.setFromCamera(ndc, camera); ray.firstHitOnly = false; ray.far = 2000;
  const hits = ray.intersectObjects(S.meshes.filter(m => m.visible && !m.userData.far && m.geometry.boundsTree), false);
  for (const h of hits) {
    if (S.cut && h.point.y > clipPlane.constant) continue;
    if (h.object.userData.xr) continue;
    if (h.object.material.userData.glass) continue;
    if (S.softOn && h.object.material.userData && h.object.material.userData.soft && !S.tool) continue;
    return h;
  }
  return null;
}
const down = new THREE.Vector3(0, -1, 0);
function groundAt(x, y, fromZ = 90, list = S.col) {
  ray.set(D2T(x, y, fromZ), down); ray.firstHitOnly = true; ray.far = 200;
  const hits = ray.intersectObjects(list, false); ray.firstHitOnly = false;
  for (const h of hits) if (h.face && h.face.normal.y > 0.5) return h.point.y;
  return hits.length ? hits[0].point.y : null;
}

// ------------------------------------------------------------------ 설계 표 도우미
function inPoly(x, y, poly) { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const [xi, yi] = poly[i], [xj, yj] = poly[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c; } return c; }
function zonesAt(x, y) {
  const out = [];
  for (const z of S.man.zones) if (inPoly(x, y, z.poly)) out.push(z.id);
  for (const s of S.man.spots) if (Math.hypot(x - s.c[0], y - s.c[1]) <= s.r) out.push(s.id);
  return out;
}
function nearPath(x, y, z) {
  let best = null, bd = 1e9;
  for (const p of S.man.paths) for (let i = 1; i < p.pts.length; i++) {
    const a = p.pts[i - 1], b = p.pts[i]; const dx = b[0] - a[0], dy = b[1] - a[1]; const L = dx * dx + dy * dy || 1;
    const t = Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / L)); const px = a[0] + t * dx, py = a[1] + t * dy, pz = a[2] + t * (b[2] - a[2]);
    const d = Math.hypot(x - px, y - py) + Math.abs(z - pz) * 0.5; if (d < bd) { bd = d; best = p; }
  }
  return best ? { id: best.id, name: best.name, d: bd } : null;
}
function snapPath(x, y, z) {
  let best = [x, y, z ?? 0, null], bd = 1e9;
  for (const p of S.man.paths) for (let i = 1; i < p.pts.length; i++) {
    const a = p.pts[i - 1], b = p.pts[i]; const dx = b[0] - a[0], dy = b[1] - a[1]; const L = dx * dx + dy * dy || 1;
    const t = Math.max(0, Math.min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / L)); const px = a[0] + t * dx, py = a[1] + t * dy, pz = a[2] + t * (b[2] - a[2]);
    const pen = /informal|shortcut/.test(p.kind) || /^(HID|ROOF|ROJI|INF)/.test(p.id) ? 4 : 0;
    const d = Math.hypot(x - px, y - py) + (z == null ? 0 : Math.abs(z - pz) * 0.7) + pen; if (d < bd) { bd = d; best = [px, py, pz, p.id, Math.atan2(dy, dx)]; }
  }
  return bd < 25 ? best : [x, y, z ?? 0, null, null];
}
function bldAt(x, y) { for (const b of S.man.buildings) if (inPoly(x, y, b.poly)) return b; return null; }
function describe(h) {
  const [x, y, z] = T2D(h.point); const zs = zonesAt(x, y); const p = nearPath(x, y, z); const b = bldAt(x, y);
  return { at: [x, y, z], zones: zs, path: p && p.d < 6 ? p.id : null, pathName: p && p.d < 6 ? p.name : '', bld: b ? b.id : null, bldName: b ? b.name : '', layer: h.object.userData.layer, label: h.object.userData.label, mat: h.object.userData.mat, soft: SOFT.test(h.object.userData.mat || ''), work: workAt(x, y) };
}
function infoLine(d) {
  return [d.label + ' · ' + d.mat + (d.soft ? ' (물렁함)' : ''), d.work && d.work.prs.length ? '작업 중 PR ' + d.work.prs.join('·') : '', d.zones.length ? '구역 ' + d.zones.join(', ') : '', d.path ? '길 ' + d.path : '', d.bld ? '건물 ' + d.bld : '', `x ${d.at[0]} y ${d.at[1]} z ${d.at[2]}`].filter(Boolean).join(' · ');
}
function lookString(name) {
  const f = new THREE.Vector3(); camera.getWorldDirection(f);
  const [x, y, z] = T2D(camera.position); const hd = Math.atan2(-f.z, f.x) * 180 / Math.PI; const pt = Math.asin(Math.max(-1, Math.min(1, f.y))) * 180 / Math.PI;
  return `${x},${y},${(-z).toFixed(2)},${hd.toFixed(1)},${pt.toFixed(1)},${name || 'pin'}`;
}

// ------------------------------------------------------------------ 상태(규칙·구역)
const ruleList = () => S.man.rules.rules;
function zoneIds() { return [...S.man.zones.map(z => z.id), ...S.man.spots.map(s => s.id)]; }
function ruleState(zone, r) {
  if (r.auto) {
    if (r.scope === 'all') return r.auto.state;
    if (r.auto.zones && r.auto.zones.length) return r.auto.zones.includes(zone) ? r.auto.state : (S.checks.get(zone + '__' + r.id)?.state || 'na');
    return r.auto.state;
  }
  const k = (r.scope === 'all' ? 'ALL' : zone) + '__' + r.id;
  return S.checks.get(k)?.state || 'unk';
}
function activeOwners(zone) { return [...S.owners.values()].filter(o => o.status !== 'done' && (o.zones || []).includes(zone)); }
function zoneState(zone) {
  const st = ruleList().filter(r => r.scope !== 'all').map(r => ruleState(zone, r));
  if (st.includes('todo')) return 'todo';
  if (st.includes('wip') || activeOwners(zone).length) return 'wip';
  if (st.length && st.every(s => s === 'ok' || s === 'na')) return 'ok';
  return 'unk';
}
const SCOL = { ok: '#4fb39a', todo: '#e2553e', wip: '#e8b441', unk: '#9aa0a8', na: '#6d737b' };

// ------------------------------------------------------------------ 겹쳐 그리기(구역 선·걷기 문제·재기)
let zoneLines = null, issueMesh = null, measureLine = null;
function buildZoneLines() {
  if (zoneLines) { overlay.remove(zoneLines); zoneLines.geometry.dispose(); }
  const pos = [], col = []; const c = new THREE.Color();
  const shapes = [...S.man.zones.map(z => ({ id: z.id, pts: z.poly })), ...S.man.spots.map(s => ({ id: s.id, pts: Array.from({ length: 48 }, (_, i) => [s.c[0] + s.r * Math.cos(i / 48 * 6.283), s.c[1] + s.r * Math.sin(i / 48 * 6.283)]) }))];
  for (const sh of shapes) {
    c.set(SCOL[zoneState(sh.id)]);
    const P = []; const n = sh.pts.length;
    for (let i = 0; i < n; i++) {
      const a = sh.pts[i], b = sh.pts[(i + 1) % n]; const L = Math.hypot(b[0] - a[0], b[1] - a[1]); const k = Math.max(1, Math.ceil(L / 1.5));
      for (let j = 0; j < k; j++) { const t = j / k; const x = a[0] + (b[0] - a[0]) * t, y = a[1] + (b[1] - a[1]) * t; const g = groundAt(x, y); P.push(D2T(x, y, (g == null ? 0 : g) + 0.25)); }
    }
    for (let i = 0; i < P.length; i++) { const a = P[i], b = P[(i + 1) % P.length]; pos.push(a.x, a.y, a.z, b.x, b.y, b.z); col.push(c.r, c.g, c.b, c.r, c.g, c.b); }
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  zoneLines = new THREE.LineSegments(g, new THREE.LineBasicMaterial({ vertexColors: true, depthTest: true, transparent: true, opacity: 0.95 }));
  zoneLines.visible = S.zonesOn; zoneLines.renderOrder = 5; overlay.add(zoneLines);
}
const BAD = new Set(['blocked', 'step', 'drop']);
const KIND = { blocked: '막힘', step: '턱·바닥 없음', drop: '낙차', crouch: '웅크림', narrow: '옆걸음', mantle: '턱오르기', ladder: '사다리' };
function buildIssues() {
  const W = S.man.walk || []; if (issueMesh) { overlay.remove(issueMesh); issueMesh.geometry.dispose(); }
  const g = new THREE.OctahedronGeometry(0.28); const m = new THREE.MeshBasicMaterial({ depthTest: false, transparent: true, opacity: 0.9 });
  issueMesh = new THREE.InstancedMesh(g, m, Math.max(1, W.length)); const M = new THREE.Matrix4(); const c = new THREE.Color();
  W.forEach((w, i) => { const p = D2T(w.at[0], w.at[1], w.at[2] + 0.9); M.makeTranslation(p.x, p.y, p.z); issueMesh.setMatrixAt(i, M); issueMesh.setColorAt(i, c.set(BAD.has(w.kind) ? '#e2553e' : '#e8b441')); });
  issueMesh.count = W.length; issueMesh.visible = S.issuesOn; issueMesh.renderOrder = 9; overlay.add(issueMesh);
}
function drawMeasure() {
  if (measureLine) { overlay.remove(measureLine); measureLine.geometry.dispose(); measureLine = null; }
  if (S.measure.length < 2) return;
  const g = new THREE.BufferGeometry().setFromPoints(S.measure);
  measureLine = new THREE.Line(g, new THREE.LineBasicMaterial({ color: '#ffe14a', depthTest: false })); measureLine.renderOrder = 10; overlay.add(measureLine);
}

// ------------------------------------------------------------------ 저장소(db) — 핀·점검·담당
let saveLocal = () => { };
async function initDb() {
  S.db = await use('db');
  if (!S.db) {
    S.local = true;
    try { const j = JSON.parse(localStorage.getItem('r3d_local') || '{}'); for (const p of j.pins || []) S.pins.set(p.id, p); for (const c of j.checks || []) S.checks.set(c.id, c); } catch { }
    saveLocal = () => { try { localStorage.setItem('r3d_local', JSON.stringify({ pins: [...S.pins.values()], checks: [...S.checks.values()] })); } catch { } };
    refreshAll(); return;
  }
  const t = setTimeout(() => status('핀·점검 저장소에 아직 못 닿음 — 잠시 뒤 다시 보임', 6000), 10000);
  const sub = (name, map, after) => S.db.collection(name).onSnapshot(snap => {
    clearTimeout(t); map.clear(); for (const d of snap.docs) map.set(d.id, { ...d.data(), id: d.id }); after();
  }, e => { clearTimeout(t); status('저장소 오류: ' + (e && e.code), 6000); });
  sub('pins', S.pins, () => { renderPins(); if (S.tab === 'pins') renderTab(); drawMap(); });
  sub('checks', S.checks, () => { buildZoneLinesSoon(); if (S.tab === 'zones') { const y = body.scrollTop; renderTab(); body.scrollTop = y; } drawMap(); });
  sub('owners', S.owners, () => { buildZoneLinesSoon(); if (S.tab === 'owners' || S.tab === 'zones' || S.tab === 'board') renderTab(); drawMap(); });
  sub('threads', S.threads, () => { if (S.tab === 'board') { const y = body.scrollTop; renderTab(); body.scrollTop = y; } boardBadge(); });
  sub('answers', S.answers, () => { if (S.tab === 'board') { const y = body.scrollTop; renderTab(); body.scrollTop = y; } boardBadge(); });
}
function buildZoneLinesSoon() { clearTimeout(buildZoneLinesSoon.t); buildZoneLinesSoon.t = setTimeout(() => { if (S.ready) buildZoneLines(); }, 200); }
function refreshAll() { const y = body.scrollTop; renderPins(); renderTab(); body.scrollTop = y; drawMap(); if (S.ready) buildZoneLines(); }
async function putDoc(col, id, data) {
  if (S.local) { ({ pins: S.pins, checks: S.checks, answers: S.answers }[col] || S.checks).set(id, { ...data, id }); saveLocal(); refreshAll(); return; }
  try { await S.db.doc(col + '/' + id).set(data); } catch (e) { status('저장 못 함: ' + (e && e.code || e), 6000); throw e; }
}
async function delDoc(col, id) {
  if (S.local) { S.pins.delete(id); saveLocal(); refreshAll(); return; }
  try { await S.db.doc(col + '/' + id).delete(); } catch (e) { status('지우기 못 함: ' + (e && e.code), 5000); }
}

// ------------------------------------------------------------------ 핀
const pinBox = $('#pins');
const pinEls = new Map();
function pinNo() { let n = 0; for (const p of S.pins.values()) n = Math.max(n, p.n || 0); return n + 1; }
function openPins() { return [...S.pins.values()].filter(p => p.status !== 'closed'); }
function renderPins() {
  for (const [id, el] of pinEls) if (!S.pins.has(id)) { el.remove(); pinEls.delete(id); }
  for (const p of S.pins.values()) {
    let el = pinEls.get(p.id);
    if (!el) { el = document.createElement('div'); el.className = 'pin'; el.innerHTML = '<i></i>'; el.onclick = e => { e.stopPropagation(); showPin(p.id); }; pinBox.appendChild(el); pinEls.set(p.id, el); }
    el.className = 'pin ' + (p.status || 'new'); el.firstChild.textContent = '#' + p.n + ' ' + (p.text || '').slice(0, 18);
    el.dataset.hide = (S.pinFilter === 'open' && p.status === 'closed') ? '1' : '';
  }
}
const _p = new THREE.Vector3();
function placePins() {
  const w = innerWidth, h = innerHeight;
  for (const p of S.pins.values()) {
    const el = pinEls.get(p.id); if (!el) continue;
    if (el.dataset.hide) { el.style.display = 'none'; continue; }
    _p.copy(D2T(...p.at)); const d = _p.distanceTo(camera.position); _p.project(camera);
    if (_p.z > 1 || Math.abs(_p.x) > 1.1 || Math.abs(_p.y) > 1.1 || d > 400) { el.style.display = 'none'; continue; }
    el.style.display = 'flex'; el.style.left = ((_p.x + 1) / 2 * w) + 'px'; el.style.top = ((1 - _p.y) / 2 * h) + 'px';
    el.classList.toggle('far', d > 120);
  }
  if (S.measure.length === 2) placeMeasureLabel();
}
let mLabel = null;
function placeMeasureLabel() {
  if (!mLabel) { mLabel = document.createElement('div'); mLabel.className = 'pin'; mLabel.innerHTML = '<i style="background:#ffe14a;color:#1c2128"></i>'; pinBox.appendChild(mLabel); }
  const [a, b] = S.measure; _p.copy(a).add(b).multiplyScalar(0.5).project(camera);
  if (_p.z > 1) { mLabel.style.display = 'none'; return; }
  mLabel.style.display = 'flex'; mLabel.style.left = ((_p.x + 1) / 2 * innerWidth) + 'px'; mLabel.style.top = ((1 - _p.y) / 2 * innerHeight) + 'px';
  const dx = b.x - a.x, dz = b.z - a.z, dy = b.y - a.y; const hz = Math.hypot(dx, dz);
  mLabel.firstChild.textContent = `${a.distanceTo(b).toFixed(2)} m · 수평 ${hz.toFixed(2)} · 높이 ${dy >= 0 ? '+' : ''}${dy.toFixed(2)} · ${hz > 0.01 ? (Math.abs(dy) / hz * 100).toFixed(0) + '%' : '수직'}`;
}
function thumb() {
  renderer.render(scene, camera);
  try { const c = document.createElement('canvas'); c.width = 320; c.height = Math.round(320 * innerHeight / innerWidth); c.getContext('2d').drawImage(canvas, 0, 0, c.width, c.height); return c.toDataURL('image/jpeg', 0.6); } catch { return ''; }
}
function camPose() { return { p: T2D(camera.position), t: T2D(S.mode === 'orbit' ? controls.target : camera.position.clone().add(camera.getWorldDirection(new THREE.Vector3()).multiplyScalar(5))), mode: S.mode }; }
function sheet(html) { const s = $('#sheet'); if (html == null) { s.style.display = 'none'; s.innerHTML = ''; return s; } s.innerHTML = html; s.style.display = 'block'; return s; }
function warnFor(zones) {
  const bad = []; for (const z of zones) { const st = zoneState(z); if (st === 'todo' || st === 'wip') bad.push(z + ' ' + STATES[st]); }
  if (!bad.length) return '';
  const why = []; for (const z of zones) for (const r of ruleList()) { const s = ruleState(z, r); if (s === 'todo' || s === 'wip') why.push(r.title + '(' + STATES[s] + ')'); }
  return `<div class="item" style="border-color:var(--wip)"><b>이 구역은 아직 바뀌는 중</b><div class="meta">${esc(bad.join(', '))} — ${esc([...new Set(why)].join(', '))}. 반영 뒤 다시 볼 거라면 핀을 미뤄도 돼요.</div></div>`;
}
function composePin(h) {
  const d = describe(h); const look = lookString(''); const pose = camPose(); const img = thumb();
  const route = routeFor(d);
  const s = sheet(`<h3>핀 #${pinNo()}</h3>${routeHtml(route)}${warnFor(d.zones)}<div class="meta">${esc(infoLine(d))}${d.pathName ? '<br>' + esc(d.pathName) : ''}${d.bldName ? '<br>' + esc(d.bldName) : ''}</div>
  <div class="row" id="cats">${CATS.map((c, i) => `<span class="chip${i === 0 ? '' : ''}" data-c="${esc(c)}">${esc(c)}</span>`).join('')}</div>
  <textarea id="ptext" rows="4" style="width:100%" placeholder="무엇이 이상한지(말풍선)"></textarea>
  <div class="row"><button id="psave" class="on">저장</button><button id="pcancel">취소</button><span class="meta">${S.local ? '이 기기에만 저장됨' : ''}</span></div>`);
  let cat = '';
  s.querySelectorAll('#cats .chip').forEach(c => c.onclick = () => { cat = c.dataset.c; s.querySelectorAll('#cats .chip').forEach(x => x.classList.toggle('wip', x === c)); });
  const ta = s.querySelector('#ptext'); setTimeout(() => ta.focus(), 50);
  s.querySelector('#pcancel').onclick = () => sheet(null);
  s.querySelector('#psave').onclick = async () => {
    const text = ta.value.trim(); if (!text) { ta.focus(); return; }
    const id = 'p' + Date.now().toString(36) + Math.random().toString(36).slice(2, 5);
    const now = new Date().toISOString();
    const doc = { n: pinNo(), text, cat, status: 'new', route, at: d.at, zones: d.zones, path: d.path, bld: d.bld, layer: d.layer, mat: d.mat, cam: pose, look: look.replace(/,pin$/, ',pin' + pinNo()), commit: S.man.short, built: S.man.built, created: now, updated: now, thumb: img, log: [] };
    try { await putDoc('pins', id, doc); sheet(null); status('핀 #' + doc.n + ' 저장', 2500); } catch { }
  };
}
function fmtT(iso) { try { const d = new Date(iso); return d.toLocaleString('ko-KR', { month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit' }); } catch { return iso || ''; } }
function showPin(id) {
  const p = S.pins.get(id); if (!p) return;
  const s = sheet(`<h3>#${p.n} ${esc(p.cat || '')}</h3>
  ${p.thumb && p.thumb.startsWith('data:image/') ? `<img src="${esc(p.thumb)}" alt="핀 꽂을 때 화면" style="width:100%;border-radius:8px;display:block">` : ''}
  <textarea id="pt" rows="3" style="width:100%;margin-top:8px">${esc(p.text)}</textarea>
  <div class="row"><select id="pst">${Object.entries(PST).map(([k, v]) => `<option value="${k}"${p.status === k ? ' selected' : ''}>${v}</option>`).join('')}</select><button id="psv">고친 글 저장</button></div>
  <div class="meta">구역 ${esc((p.zones || []).join(', ') || '-')} · 길 ${esc(p.path || '-')} · 건물 ${esc(p.bld || '-')}<br>${esc(p.label || p.layer || '')} · ${esc(p.mat || '')} · x ${esc(p.at[0])} y ${esc(p.at[1])} z ${esc(p.at[2])}<br>커밋 ${esc(p.commit || '')} · ${esc(fmtT(p.created))}${p.commit && S.man.short !== p.commit ? ' · <b style="color:var(--wip)">지금 마을은 ' + esc(S.man.short) + '(새것)</b>' : ''}</div>
  ${(p.log || []).length ? '<h5>스레드 기록</h5><div class="list">' + p.log.map(l => `<div class="item"><div class="meta">${esc(fmtT(l.t))} · ${esc(l.by || '')}${l.commit ? ' · ' + esc(l.commit) : ''}</div>${esc(l.text)}</div>`).join('') + '</div>' : ''}
  <div class="row"><button id="pgo">그 시점으로</button><button id="plook">Look10 좌표 복사</button><button id="pdel">지우기</button><button id="px">닫기</button></div>`);
  s.querySelector('#px').onclick = () => sheet(null);
  s.querySelector('#pgo').onclick = () => goPose(p.cam, p.at);
  s.querySelector('#plook').onclick = () => copy(p.look || '');
  const upd = async ch => { const d = { ...p, ...ch, updated: new Date().toISOString() }; delete d.id; await putDoc('pins', p.id, d); };
  s.querySelector('#psv').onclick = async () => { await upd({ text: s.querySelector('#pt').value.trim() || p.text }); status('저장', 1500); };
  s.querySelector('#pst').onchange = async e => { await upd({ status: e.target.value }); };
  const del = s.querySelector('#pdel'); del.onclick = async () => { if (del.dataset.sure) { await delDoc('pins', p.id); sheet(null); } else { del.dataset.sure = 1; del.textContent = '정말 지우기'; del.style.background = 'var(--red)'; } };
  goPose(null, p.at, true);
}
async function copy(t) { try { await navigator.clipboard.writeText(t); status('복사함: ' + t.slice(0, 60), 2500); } catch { sheet(`<h3>복사</h3><textarea style="width:100%" rows="4">${esc(t)}</textarea><div class="row"><button onclick="this.closest('#sheet').style.display='none'">닫기</button></div>`); } }
function pinsText(list) {
  return `[마을 검수 핀 ${list.length}개] 마을 커밋 ${S.man.short} (${S.man.built})\n` + list.map(p =>
    `#${p.n} [${p.cat || '-'}] ${p.text}\n   → ${routeText(p.route)}\n   구역 ${(p.zones || []).join(',') || '-'} · 길 ${p.path || '-'} · 건물 ${p.bld || '-'} · ${p.layer}/${p.mat} · 설계 xyz ${p.at.join(',')}\n   Look10: ${p.look}\n   db pins/${p.id}`).join('\n') +
    `\n\n담당 스레드에 나눠 보내고, 고치면 db pins/<id> 의 status 를 fixed 로·log 에 한 줄(무엇을, 커밋) 남겨 주세요.`;
}
async function sendPins() {
  const list = [...S.pins.values()].filter(p => p.status === 'new').sort((a, b) => a.n - b.n);
  const ans = [...S.answers.values()].filter(a => a.status === 'new');
  if (!list.length && !ans.length) { status('보낼 새 핀·답이 없어요', 2500); return; }
  const text = ((list.length ? pinsText(list) : '') + (ans.length ? '\n\n[스레드 질문에 대한 답 ' + ans.length + '개] 해당 스레드에 전해 주세요.\n' + ans.map(a => `- 「${a.title}」 Q: ${a.q}\n  A: ${a.text}  (db answers/${a.id})`).join('\n') : '')).slice(0, 3900);
  if (!S.comments) S.comments = await use('comments');
  let ok = false;
  if (S.comments) {
    try {
      const can = await S.comments.canSendToClaude();
      if (can === 'available') { const anchor = await S.comments.anchorFor(canvas); await S.comments.sendToClaude({ anchor, text }); ok = true; }
    } catch (e) { console.warn('[r3d] sendToClaude', e); }
  }
  if (ok) {
    for (const p of list) { const d = { ...p, status: 'sent', updated: new Date().toISOString() }; delete d.id; try { await putDoc('pins', p.id, d); } catch { } }
    for (const a of ans) { const d = { ...a, status: 'sent' }; delete d.id; try { await putDoc('answers', a.id, d); } catch { } }
    status(`핀 ${list.length}개${ans.length ? '·답 ' + ans.length + '개' : ''}를 Claude에게 보냈어요`, 4000);
  } else {
    sheet(`<h3>직접 붙여 넣기</h3><div class="meta">이 화면에서 바로 못 보냈어요. 아래 글을 복사해 프로젝트 대화에 붙여 넣으면 같은 일이 돼요(핀은 저장돼 있어 Claude가 읽을 수 있어요).</div><textarea style="width:100%" rows="8">${esc(text)}</textarea><div class="row"><button id="cp">복사</button><button id="cx">닫기</button></div>`);
    $('#cp').onclick = async () => { await copy(text); for (const p of list) { const d = { ...p, status: 'sent' }; delete d.id; try { await putDoc('pins', p.id, d); } catch { } } };
    $('#cx').onclick = () => sheet(null);
  }
}

// ------------------------------------------------------------------ 서랍(탭)
const body = $('#body');
function setTab(t) { S.tab = t; document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('on', b.dataset.tab === t)); renderTab(); }
document.querySelectorAll('#tabs button').forEach(b => b.onclick = () => setTab(b.dataset.tab));
function renderTab() {
  if (!S.man) return;
  const f = { board: tabBoard, pins: tabPins, zones: tabZones, walk: tabWalk, layers: tabLayers, owners: tabOwners, find: tabFind }[S.tab];
  f && f();
}
function tabPins() {
  const all = [...S.pins.values()].sort((a, b) => b.n - a.n);
  const cnt = k => all.filter(p => (p.status || 'new') === k).length;
  const list = S.pinFilter === 'open' ? all.filter(p => p.status !== 'closed') : all;
  body.innerHTML = `<div class="row"><button id="bpin" class="${S.tool === 'pin' ? 'on' : ''}">＋ 핀 꽂기</button><button id="bsend">Claude에게 보내기 (새 핀 ${cnt('new')})</button></div>
  <div class="meta">새 ${cnt('new')} · 보냄 ${cnt('sent')} · 고치는 중 ${cnt('doing')} · 고쳤음 ${cnt('fixed')} · 닫음 ${cnt('closed')}${S.local ? ' · <b style="color:var(--wip)">저장소에 못 닿아 이 기기에만 저장</b>' : ''}</div>
  <div class="row"><span class="chip ${S.pinFilter === 'open' ? 'wip' : ''}" data-f="open">열린 것</span><span class="chip ${S.pinFilter === 'all' ? 'wip' : ''}" data-f="all">전부</span></div>
  <div class="list">${list.map(p => `<div class="item click" data-id="${esc(p.id)}"><h4><span class="dot" style="background:${p.status === 'fixed' ? 'var(--ok)' : p.status === 'closed' ? 'var(--unk)' : p.status === 'new' ? 'var(--red)' : 'var(--wip)'}"></span>#${p.n} ${esc(p.cat || '')}</h4>${esc(p.text)}<div class="meta">${esc(PST[p.status] || '')} · ${esc((p.zones || []).join(', '))} · ${esc(fmtT(p.created))}</div></div>`).join('') || '<div class="meta">아직 핀이 없어요. ＋ 핀 꽂기를 누르고 마을의 이상한 곳을 누르세요(키 P).</div>'}</div>`;
  $('#bpin').onclick = () => setTool(S.tool === 'pin' ? null : 'pin');
  $('#bsend').onclick = sendPins;
  body.querySelectorAll('[data-f]').forEach(c => c.onclick = () => { S.pinFilter = c.dataset.f; renderPins(); tabPins(); });
  body.querySelectorAll('.item[data-id]').forEach(el => el.onclick = () => showPin(el.dataset.id));
}
function zoneInfo(id) { const z = S.man.zones.find(z => z.id === id); if (z) return { name: id, note: z.note, c: centroid(z.poly) }; const s = S.man.spots.find(s => s.id === id); return { name: '동네 ' + id, note: s.name, c: s.c }; }
function centroid(P) { let x = 0, y = 0; for (const p of P) { x += p[0]; y += p[1]; } return [x / P.length, y / P.length]; }
function tabZones() {
  const R = ruleList(); const allR = R.filter(r => r.scope === 'all'); const zR = R.filter(r => r.scope !== 'all');
  const iss = issueCount();
  const pc = {}; for (const p of openPins()) for (const z of p.zones || []) pc[z] = (pc[z] || 0) + 1;
  const owned = {}; for (const o of S.owners.values()) if (o.status !== 'done') for (const z of o.zones || []) (owned[z] = owned[z] || []).push(o.title || o.id);
  body.innerHTML = `<h5>마을 전체 원칙</h5><div class="list">${allR.map(r => { const st = ruleState('ALL', r); return `<div class="item"><h4><span class="chip ${st}" data-z="ALL" data-r="${r.id}" ${r.auto ? 'data-auto="1"' : ''}>${STATES[st]}</span>${esc(r.title)}</h4><div class="meta">${esc(r.why)}${r.auto ? ' · 자동: ' + esc(r.auto.why) : ''}</div></div>`; }).join('')}</div>
  <h5>구역별(칩을 누르면 상태가 바뀜: 확인 안 됨 → 반영됨 → 반영 전 → 작업 중 → 해당 없음)</h5>
  <div class="list">${zoneIds().map(z => { const zi = zoneInfo(z); const st = zoneState(z); const ow = owned[z] || [];
    return `<div class="item"><h4><span class="dot" style="background:${SCOL[st]}"></span>${esc(zi.name)} <span class="num">${STATES[st]}</span><span style="flex:1"></span><button data-go="${esc(z)}">가기</button></h4>
    <div class="meta">${esc(zi.note)}</div><div class="meta">걷기 문제 ${iss.bad[z] || 0} · 참고 ${iss.ref[z] || 0} · 열린 핀 ${pc[z] || 0}${ow.length ? ' · 담당 ' + esc(ow.join(', ')) : ''}${ow.length > 1 ? ' · <b style="color:var(--red)">겹침</b>' : ''}</div>
    ${S.openZones.has(z) ? `<div class="row">${zR.map(r => { const s = ruleState(z, r); return `<span class="chip ${s}" data-z="${esc(z)}" data-r="${r.id}" ${r.auto && (r.auto.zones || []).includes(z) ? 'data-auto="1"' : ''} title="${esc(r.why)}">${esc(r.title)}: ${STATES[s]}</span>`; }).join('')}</div>` :
      `<div class="row">${zR.filter(r => ruleState(z, r) !== 'unk' && ruleState(z, r) !== 'na').map(r => `<span class="chip ${ruleState(z, r)}">${esc(r.title)}</span>`).join('')}<span class="chip" data-open="${esc(z)}">원칙 ${zR.length}개 펼치기</span></div>`}</div>`; }).join('')}</div>`;
  body.querySelectorAll('.chip[data-r]').forEach(c => c.onclick = async () => {
    if (c.dataset.auto) { status('이건 build.py 가 자동으로 판정해요(마을이 바뀌면 같이 바뀜)', 3000); return; }
    const k = c.dataset.z + '__' + c.dataset.r; const cur = S.checks.get(k)?.state || 'unk'; const nx = CYCLE[(CYCLE.indexOf(cur) + 1) % CYCLE.length];
    const y = body.scrollTop; S.openZones.add(c.dataset.z);
    await putDoc('checks', k, { zone: c.dataset.z, rule: c.dataset.r, state: nx, by: '사용자(페이지)', at: new Date().toISOString(), commit: S.man.short });
  });
  body.querySelectorAll('[data-go]').forEach(b => b.onclick = () => { const c = zoneInfo(b.dataset.go).c; flyTo(c[0], c[1]); });
  body.querySelectorAll('[data-open]').forEach(b => b.onclick = () => { S.openZones.add(b.dataset.open); const y = body.scrollTop; tabZones(); body.scrollTop = y; });
}
function issueCount() {
  const bad = {}, ref = {}; for (const w of S.man.walk || []) for (const z of zonesAt(w.at[0], w.at[1])) { const o = BAD.has(w.kind) ? bad : ref; o[z] = (o[z] || 0) + 1; } return { bad, ref };
}
function tabWalk() {
  const W = S.man.walk || []; const bad = W.filter(w => BAD.has(w.kind)); const ref = W.filter(w => !BAD.has(w.kind));
  const by = {}; for (const w of W) by[w.kind] = (by[w.kind] || 0) + 1;
  const row = w => `<div class="item click" data-x="${w.at[0]}" data-y="${w.at[1]}" data-z="${w.at[2]}"><h4><span class="dot" style="background:${BAD.has(w.kind) ? 'var(--red)' : 'var(--wip)'}"></span>${esc(KIND[w.kind] || w.kind)} · 길 ${esc(w.path)}</h4><div class="meta">${esc(w.why)} · ${esc(w.len_m)} m · ${esc(zonesAt(w.at[0], w.at[1]).join(', '))}</div></div>`;
  body.innerHTML = `<div class="meta">게임 캐릭터 값(턱 0.48 m · 턱오르기 1.28 · 반지름 0.30/옆걸음 0.19 · 웅크림 0.84)으로 모든 길을 걸어 본 결과(tools/plan10/walk.py, 커밋 ${esc(S.man.short)}).</div>
  <div class="row">${Object.entries(by).map(([k, n]) => `<span class="chip ${BAD.has(k) ? 'todo' : 'wip'}">${esc(KIND[k] || k)} ${n}</span>`).join('')}</div>
  <div class="row"><button id="btogi" class="${S.issuesOn ? 'on' : ''}">마을에 표시</button></div>
  <h5>문제 ${bad.length}</h5><div class="list">${bad.map(row).join('')}</div><h5>참고 ${ref.length}</h5><div class="list">${ref.slice(0, 300).map(row).join('')}</div>`;
  $('#btogi').onclick = () => { toggle('issues'); tabWalk(); };
  body.querySelectorAll('.item[data-x]').forEach(el => el.onclick = () => { if (!S.issuesOn) toggle('issues'); flyTo(+el.dataset.x, +el.dataset.y, +el.dataset.z, 6); });
}
function tabLayers() {
  const L = S.man.layers; const tris = g => L.filter(l => l.group === g).reduce((s, l) => s + l.tris, 0);
  const age = S.man.built ? Math.round((Date.now() - Date.parse(S.man.built)) / 60000) : null;
  body.innerHTML = `<div class="item"><h4>마을 데이터</h4><div class="meta">${S.src === 'live' ? '공유 폴더의 최신 빌드' : '페이지에 든 사본'} · 커밋 ${esc(S.man.short)} ${esc(S.man.subject || '')}<br>빌드 ${esc(fmtT(S.man.built))}${age != null ? ' (' + (age < 60 ? age + '분' : Math.round(age / 60) + '시간') + ' 전)' : ''} · 가지 ${esc(S.man.branch)}</div><div class="row"><button id="brel">최신 확인</button></div></div>
  <h5>층 (삼각형 ${(L.reduce((s, l) => s + l.tris, 0) / 1e6).toFixed(2)}M)</h5>
  ${GROUPS.map(([g, n]) => L.some(l => l.group === g) ? `<div class="lay"><label><input type="checkbox" data-g="${g}" ${S.hidden.has(g) ? '' : 'checked'}>${n}</label><span class="num">${(tris(g) / 1000).toFixed(0)}k △</span></div>` : '').join('')}
  <h5>보기</h5>
  <div class="lay"><label><input type="checkbox" id="oShadow" ${S.shadows ? 'checked' : ''}>그림자(무거움)</label></div>
  <div class="lay"><label><input type="checkbox" id="oGrid" ${S.grid ? 'checked' : ''}>1 m 격자(크기 가늠)</label></div>
  <div class="lay"><label><input type="checkbox" id="oFog" ${scene.fog.far < 5000 ? 'checked' : ''}>안개</label></div>
  <div class="lay"><label>단면 높이 <input type="range" id="oCut" min="-6" max="60" step="0.1" value="${clipPlane.constant}" style="flex:1"></label><span class="num" id="oCutV">${clipPlane.constant.toFixed(1)} m</span></div>
  <div class="lay"><label>화질 <select id="oPR"><option value="1">보통</option><option value="1.5">좋음</option><option value="2">아주 좋음</option></select></label></div>
  <h5>키</h5><div id="help">${S.touch ? '둘러보기: 한 손가락 돌리기, 두 손가락 확대·옮기기, 두 번 탭 = 그 자리 중심. 날기·걷기: 왼쪽 원으로 움직이고 나머지 화면을 끌어 고개. 탭 = 정보, 핀 도구로 탭 = 핀.' :
    '<kbd>1</kbd> 둘러보기 <kbd>2</kbd> 날기 <kbd>3</kbd> 걷기 · <kbd>WASD</kbd> 이동 <kbd>Q</kbd>/<kbd>E</kbd> 아래/위 <kbd>Shift</kbd> 빠르게 <kbd>Space</kbd> 점프·턱오르기 <kbd>C</kbd> 웅크림(걷기) · 휠 = 나는 속도 · 끌기 = 고개 · 두 번 클릭 = 그 자리 중심<br><kbd>P</kbd> 핀 <kbd>R</kbd> 재기 <kbd>H</kbd> 지붕 <kbd>X</kbd> 투시 <kbd>K</kbd> 단면 <kbd>Z</kbd> 구역 선 <kbd>I</kbd> 걷기 문제 <kbd>M</kbd> 큰 지도 <kbd>Tab</kbd> 서랍 <kbd>Esc</kbd> 취소'}</div>`;
  body.querySelectorAll('[data-g]').forEach(c => c.onchange = () => { c.checked ? S.hidden.delete(c.dataset.g) : S.hidden.add(c.dataset.g); try { localStorage.setItem('r3d_hidden', JSON.stringify([...S.hidden])); } catch { } applyMatState(); });
  $('#oShadow').onchange = e => { S.shadows = e.target.checked; applyMatState(); };
  $('#oGrid').onchange = e => { S.grid = e.target.checked ? 1 : 0; U.grid.value = S.grid; };
  $('#oFog').onchange = e => { scene.fog.far = e.target.checked ? 1100 : 1e6; scene.fog.near = e.target.checked ? 260 : 1e6; };
  $('#oCut').oninput = e => { clipPlane.constant = +e.target.value; $('#oCutV').textContent = (+e.target.value).toFixed(1) + ' m'; if (!S.cut) toggle('cut'); };
  const pr = $('#oPR'); pr.value = String(renderer.getPixelRatio() >= 2 ? 2 : renderer.getPixelRatio() >= 1.5 ? 1.5 : 1); pr.onchange = () => { renderer.setPixelRatio(Math.min(+pr.value, devicePixelRatio)); resize(); };
  $('#brel').onclick = checkNewer;
}
function tabOwners() {
  const O = [...S.owners.values()].sort((a, b) => (a.status === 'done') - (b.status === 'done') || String(b.at || '').localeCompare(String(a.at || '')));
  const cnt = {}; for (const o of O) if (o.status !== 'done') for (const z of o.zones || []) cnt[z] = (cnt[z] || 0) + 1;
  body.innerHTML = `<div class="meta">스레드가 지금 쥐고 있는 구역·파일. 같은 구역을 둘이 쥐면 빨갛게 떠요. 스레드가 일을 시작·끝낼 때 직접 적어요(db owners).</div>
  <div class="list">${O.map(o => `<div class="item"><h4><span class="dot" style="background:${o.status === 'done' ? 'var(--unk)' : 'var(--wip)'}"></span>${esc(o.title || o.id)}</h4>
  <div class="meta">${esc(o.status || '')}${o.at ? ' · ' + esc(fmtT(o.at)) : ''}${o.note ? ' · ' + esc(o.note) : ''}</div>
  <div class="row">${(o.zones || []).map(z => `<span class="chip ${cnt[z] > 1 && o.status !== 'done' ? 'todo' : ''}" data-go="${esc(z)}">${esc(z)}</span>`).join('') || '<span class="meta">구역 안 적음</span>'}</div>
  ${(o.files || []).length ? `<div class="meta">파일: ${esc(o.files.join(', '))}</div>` : ''}</div>`).join('') || '<div class="meta">아직 적힌 담당이 없어요.</div>'}</div>`;
  body.querySelectorAll('[data-go]').forEach(b => b.onclick = () => { const zi = zoneIds().includes(b.dataset.go) ? zoneInfo(b.dataset.go) : null; if (zi) flyTo(zi.c[0], zi.c[1]); });
}
function tabFind() {
  body.innerHTML = `<input id="q" placeholder="길·건물·구역·소품·핀 (예: L17, 銭湯, H034)" style="width:100%"><div class="list" id="qr" style="margin-top:8px"></div>`;
  const q = $('#q'); q.focus();
  q.oninput = () => {
    const s = q.value.trim().toLowerCase(); if (!s) { $('#qr').innerHTML = ''; return; }
    const R = [];
    for (const p of S.man.paths) if ((p.id + ' ' + p.name).toLowerCase().includes(s)) { const m = p.pts[Math.floor(p.pts.length / 2)]; R.push(['길', p.id, p.name, m]); }
    for (const b of S.man.buildings) if ((b.id + ' ' + b.name).toLowerCase().includes(s)) { const c = centroid(b.poly); R.push(['건물', b.id, b.name, [c[0], c[1], b.z0 || 0]]); }
    for (const z of zoneIds()) { const zi = zoneInfo(z); if ((z + ' ' + zi.note).toLowerCase().includes(s)) R.push(['구역', z, zi.note, [zi.c[0], zi.c[1], null]]); }
    for (const p of S.man.props) if ((p.id + ' ' + p.note).toLowerCase().includes(s)) R.push(['소품', p.prop, p.note, p.at]);
    for (const p of S.pins.values()) if (('#' + p.n + ' ' + p.text).toLowerCase().includes(s)) R.push(['핀', '#' + p.n, p.text, p.at]);
    $('#qr').innerHTML = R.slice(0, 80).map((r, i) => `<div class="item click" data-i="${i}"><h4><span class="num">${esc(r[0])}</span>${esc(r[1])}</h4><div class="meta">${esc(r[2])}</div></div>`).join('') || '<div class="meta">없음</div>';
    $('#qr').querySelectorAll('[data-i]').forEach(el => el.onclick = () => { const a = R[+el.dataset.i][3]; flyTo(a[0], a[1], a[2], 14); });
  };
}

// ------------------------------------------------------------------ 관제실: 합친 판·작업 중인 칸·담당 배달·상황판
// manifest.preview = preview.py 결과(PR 마다 바뀐 2 m 칸). db threads = 스레드 상태(Claude 가 적음), answers = 사용자가 쓴 답.
const PV = () => S.man && S.man.preview;
let workIdx = null;
function prColor(n) { const P = PV(); const i = P ? P.prs.findIndex(p => p.n === n) : 0; return PRCOL[(i < 0 ? 0 : i) % PRCOL.length]; }
function buildWorkIdx() {
  workIdx = new Map(); const P = PV(); if (!P) return;
  for (const p of P.prs) for (const c of p.cells || []) { const k = c[0] + ',' + c[1]; const v = workIdx.get(k) || { prs: [], layers: new Set() }; v.prs.push(p.n); for (const l of c[2] || []) v.layers.add(l); workIdx.set(k, v); }
  for (const o of P.overlap || []) { const v = workIdx.get(o[0] + ',' + o[1]); if (v) v.clash = true; }
  // 품긴 PR(42 가 39 를 품음)은 색을 품은 쪽으로
  const inner = new Set(); for (const p of P.prs) for (const q of p.contains || []) inner.add(q);
  for (const v of workIdx.values()) { const top = v.prs.filter(n => !inner.has(n) || !v.prs.some(m => (P.prs.find(p => p.n === m) || {}).contains?.includes(n))); v.main = top.length ? top[top.length - 1] : v.prs[0]; }
}
function workAt(x, y) {
  const P = PV(); if (!P) return null; if (!workIdx) buildWorkIdx();
  const cs = P.cell || 2; const prs = new Set();
  for (let dx = -1; dx <= 1; dx++) for (let dy = -1; dy <= 1; dy++) {      // 옆 칸까지(경계에 꽂아도 잡히게)
    const v = workIdx.get((Math.floor(x / cs) + dx) + ',' + (Math.floor(y / cs) + dy)); if (v) for (const n of v.prs) prs.add(n);
  }
  return { prs: [...prs].sort((a, b) => a - b) };
}
function threadsForPr(n) { return [...S.owners.values(), ...S.threads.values()].filter(o => (o.prs || []).includes(n) && o.status !== 'done'); }
function routeFor(d) {
  const w = d.work || workAt(d.at[0], d.at[1]) || { prs: [] };
  const seen = new Map(); const why = [];
  for (const n of w.prs) { const ts = threadsForPr(n); for (const t of ts) seen.set(t.thread || t.id, { id: t.thread || t.id, title: t.title || t.id }); why.push('PR ' + n + '이 이 자리를 바꾸는 중'); }
  if (!seen.size) for (const z of d.zones || []) for (const o of activeOwners(z)) { seen.set(o.thread || o.id, { id: o.thread || o.id, title: o.title || o.id }); why.push(z + ' 담당'); }
  const threads = [...seen.values()];
  return { prs: w.prs, threads, why: [...new Set(why)].join(', '), kind: threads.length > 1 ? 'many' : threads.length ? 'add' : 'new' };
}
function routeText(r) {
  if (!r) return '담당 판정 없음';
  if (r.kind === 'new') return '주인 없음 → 새 스레드 요청' + (r.prs && r.prs.length ? `(PR ${r.prs.join('·')} 이 바꾸는 중이지만 담당 스레드 모름)` : '');
  return r.threads.map(t => `「${t.title}」`).join(' + ') + '에 덧붙임' + (r.why ? ` (${r.why})` : '') + (r.kind === 'many' ? ' — 여럿이 쥔 자리: 먼저 정리 필요' : '');
}
function routeHtml(r) {
  const col = r.kind === 'many' ? 'var(--red)' : r.kind === 'add' ? 'var(--wip)' : 'var(--line)';
  const head = r.kind === 'many' ? '여러 작업이 겹친 자리' : r.kind === 'add' ? '이미 고치는 중인 자리' : '지금 아무도 안 쥔 자리';
  return `<div class="item" style="border-color:${col}"><b>${head}</b><div class="meta">이 핀은 → ${esc(routeText(r))}</div></div>`;
}

// 3D: 작업 중인 칸(PR 색 판) · 집 속에 든 것(빨강 점)
let workMesh = null, workMesh2 = null, clashMesh = null;
function buildWork() {
  for (const w of [workMesh, workMesh2]) if (w) { overlay.remove(w); w.geometry.dispose(); }
  workMesh = workMesh2 = null;
  const P = PV(); if (!P) return; if (!workIdx) buildWorkIdx();
  const cs = P.cell || 2; const soft = [], hard = [];
  const top = new THREE.Raycaster(); const dn = new THREE.Vector3(0, -1, 0);
  const vis = S.meshes.filter(m => !m.userData.far && m.geometry.boundsTree && m.userData.group !== 'trees');
  for (const [k, v] of workIdx) {
    const f = S.prFocus;
    if (f != null && !v.prs.includes(f)) continue;
    const [cx, cy] = k.split(',').map(Number); const x = (cx + 0.5) * cs, y = (cy + 0.5) * cs;
    top.set(D2T(x, y, 120), dn); top.firstHitOnly = true; const h = top.intersectObjects(vis, false)[0];
    const it = [x, y, h ? h.point.y : 0, v.clash ? '#ff3b30' : prColor(f != null ? f : v.main)];
    (v.clash || f != null ? hard : soft).push(it);
  }
  const mk = (items, op) => {
    if (!items.length) return null;
    const g = new THREE.PlaneGeometry(cs * 0.9, cs * 0.9); g.rotateX(-Math.PI / 2);
    const m = new THREE.MeshBasicMaterial({ transparent: true, opacity: op, depthWrite: false, side: THREE.DoubleSide });
    const im = new THREE.InstancedMesh(g, m, items.length); const M = new THREE.Matrix4(); const c = new THREE.Color();
    items.forEach(([x, y, h, col], i) => { const p = D2T(x, y, 0); M.makeTranslation(p.x, h + 0.35, p.z); im.setMatrixAt(i, M); im.setColorAt(i, c.set(col)); });
    im.visible = S.workOn; im.renderOrder = 6; overlay.add(im); return im;
  };
  workMesh = mk(soft, 0.16); workMesh2 = mk(hard, 0.5);
}
function buildClash() {
  if (clashMesh) { overlay.remove(clashMesh); clashMesh.geometry.dispose(); clashMesh = null; }
  const C = (S.man.clash || []); if (!C.length) return;
  const g = new THREE.SphereGeometry(0.45, 12, 8); const m = new THREE.MeshBasicMaterial({ depthTest: false, transparent: true, opacity: 0.92 });
  clashMesh = new THREE.InstancedMesh(g, m, C.length); const M = new THREE.Matrix4(); const c = new THREE.Color();
  C.forEach((h, i) => { const p = D2T(h.at[0], h.at[1], h.at[2] + 0.3); M.makeTranslation(p.x, p.y, p.z); if (!h.sure) M.scale(new THREE.Vector3(0.45, 0.45, 0.45)); clashMesh.setMatrixAt(i, M); clashMesh.setColorAt(i, c.set(h.sure ? '#ff3b30' : '#e8b441')); });
  clashMesh.visible = S.softOn; clashMesh.renderOrder = 11; overlay.add(clashMesh);
}

// 걷기·날기 중 핀: F = 십자선 자리, G = 발밑
function pinAtCross() { const r = canvas.getBoundingClientRect(); const h = pickAt(r.left + r.width / 2, r.top + r.height / 2); if (h) { if (document.pointerLockElement) document.exitPointerLock(); composePin(h); } else status('십자선 앞에 아무것도 없어요', 1500); }
function pinAtFeet() {
  const rc = new THREE.Raycaster(camera.position.clone(), new THREE.Vector3(0, -1, 0), 0, 30); rc.firstHitOnly = true;
  const h = rc.intersectObjects(S.col, false)[0]; if (h) { if (document.pointerLockElement) document.exitPointerLock(); composePin(h); } else status('발밑에 바닥이 없어요', 1500);
}

// 상황판 탭
const TST = { working: ['작업 중', 'var(--wip)'], blocked: ['사장님 답 대기', 'var(--red)'], mac: ['맥 확인 대기', '#7fa6c9'], review_ready: ['검토 대기', '#c77dff'], done: ['끝', 'var(--unk)'], stopped: ['멈춤', 'var(--unk)'], failed: ['실패', 'var(--red)'] };
function waitingList() { const out = []; for (const t of S.threads.values()) for (const [i, q] of (t.waiting || []).entries()) { const done = [...S.answers.values()].some(a => a.thread === t.id && a.qi === i && a.q === q); if (!done) out.push({ t, q, i }); } return out; }
function boardBadge() { const b = document.querySelector('#tabs [data-tab="board"]'); if (!b) return; const n = waitingList().length; b.textContent = n ? `상황 (${n})` : '상황'; }
function tabBoard() {
  const P = PV(); const W = waitingList();
  const T = [...S.threads.values()].sort((a, b) => (a.state === 'done') - (b.state === 'done') || String(b.updated || '').localeCompare(String(a.updated || '')));
  const prs = P ? [...P.prs].sort((a, b) => (b.geom - a.geom) || (a.n - b.n)) : [];
  const ovl = P ? P.overlap || [] : [];
  const C = S.man.clash || []; const red = C.filter(h => h.sure).length;
  const mst = { ok: '합침', union: '자동 합침(양쪽 덧붙임)', fail: '못 합침 → 빠짐', '-': '' };
  body.innerHTML = `
  <div class="meta">${P ? `지금 보는 마을 = <b>main ${esc(S.man.short)}</b> + 열린 작업 ${prs.filter(p => p.merge === 'ok' || p.merge === 'union').length}개를 임시로 합친 판 · ${esc(fmtT(P.built))}` : `지금 보는 마을 = <b>main ${esc(S.man.short)}</b> 만(열린 작업은 안 보임)`}</div>
  ${W.length ? `<h5>답할 것 ${W.length}</h5><div class="list">${W.map((w, k) => `<div class="item" style="border-color:var(--red)"><h4>${esc(w.t.title || w.t.id)}</h4>${esc(w.q)}<textarea data-a="${k}" rows="2" style="width:100%;margin-top:6px" placeholder="답(보내기 전까지 여기 저장)"></textarea><div class="row"><button data-as="${k}">답 저장</button></div></div>`).join('')}</div>` : ''}
  <div class="row"><button id="bsend2">Claude에게 보내기 (새 핀 ${[...S.pins.values()].filter(p => p.status === 'new').length} · 새 답 ${[...S.answers.values()].filter(a => a.status === 'new').length})</button></div>
  <h5>작업 묶음(PR) — 옅은 판 = 바꾸는 자리, 빨강 = 둘 이상이 같은 자리, 누르면 그 PR 만 ${S.workOn ? '' : '(O 로 켜기)'}</h5>
  <div class="list">${prs.map(p => {
    const th = threadsForPr(p.n); const cells = (p.cells || []).length; const ov = ovl.filter(o => o[2].includes(p.n)).length;
    return `<div class="item click" data-pr="${p.n}" style="${S.prFocus === p.n ? 'border-color:' + prColor(p.n) + ';border-width:2px' : ''}"><h4><span class="dot" style="background:${prColor(p.n)}"></span>#${p.n} ${esc(p.title)}</h4>
    <div class="meta">${th.length ? '담당 ' + th.map(t => '「' + esc(t.title || t.id) + '」').join(' ') : '<b style="color:var(--wip)">담당 스레드 모름</b>'} · ${p.geom ? `바꾸는 칸 ${cells}` : '마을 모양 안 바꿈(코드·문서)'}${ov ? ` · <b style="color:var(--red)">겹침 ${ov}칸</b>` : ''}${(p.contains || []).length ? ' · PR ' + p.contains.join('·') + ' 를 품음(그 위에서 시작)' : ''}${Object.keys(p.cascade || {}).length ? ' · 덩달아 바뀐 ' + Object.entries(p.cascade).map(([l, n]) => ({ SM_PlayTrees_preview: '나무', SM_Props: '소품', SM_Trees: '나무' }[l] || l) + ' ' + n + '칸').join(', ') : ''}${p.merge && p.merge !== 'ok' ? ' · <b style="color:' + (p.merge === 'fail' ? 'var(--red)' : 'var(--wip)') + '">' + esc(mst[p.merge] || p.merge) + '</b>' : ''}</div></div>`;
  }).join('') || '<div class="meta">열린 작업 묶음 정보가 없어요(preview.py 로 만든 판이 아님).</div>'}</div>
  ${P && Object.keys(P.shared_files || {}).length ? `<div class="meta">같은 파일을 둘 이상이 고침: ${Object.entries(P.shared_files).slice(0, 8).map(([f, v]) => esc(f.split('/').pop()) + '(' + v.join('·') + ')').join(', ')}</div>` : ''}
  <h5>스레드</h5>
  <div class="list">${T.map(t => { const st = TST[t.state] || [t.state || '?', 'var(--unk)']; return `<div class="item"><h4><span class="dot" style="background:${st[1]}"></span>${esc(t.title || t.id)}</h4><div class="meta">${esc(st[0])}${(t.prs || []).length ? ' · PR ' + t.prs.join('·') : ''}${(t.zones || []).length ? ' · ' + esc(t.zones.join(', ')) : ''}${t.note ? ' · ' + esc(t.note) : ''}${t.updated ? ' · ' + esc(fmtT(t.updated)) : ''}</div></div>`; }).join('') || '<div class="meta">아직 적힌 스레드 상태가 없어요.</div>'}</div>
  <h5>집 속에 든 것 ${C.length ? `(빨강 ${red} · 노랑 ${C.length - red}, V 로 보기)` : ''}</h5>
  <div class="list">${C.filter(h => h.sure).slice(0, 40).map((h, i) => `<div class="item click" data-cl="${S.man.clash.indexOf(h)}"><h4><span class="dot" style="background:#ff3b30"></span>${esc(h.bld)} 속에 ${esc(h.mat)}</h4><div class="meta">${h.kind === 'soft' ? '물렁한 것(잎·풀)' : '단단한 것'} · ${esc(h.layer)} · 삼각형 ${h.n}</div></div>`).join('') || '<div class="meta">없음</div>'}
  ${C.length - red ? `<div class="meta">노랑 ${C.length - red}개 = 그 집을 만든 생성기의 조각이라 자기 집 일부(층 띠·처마)일 수도 있어요. 객체 이름표(2단계) 뒤에 가려 냄.</div>` : ''}</div>`;
  body.querySelectorAll('[data-as]').forEach(b => b.onclick = async () => {
    const k = +b.dataset.as; const w = W[k]; const text = body.querySelector(`[data-a="${k}"]`).value.trim(); if (!text) return;
    const id = 'a' + Date.now().toString(36); await putDoc('answers', id, { thread: w.t.id, title: w.t.title || w.t.id, qi: w.i, q: w.q, text, status: 'new', created: new Date().toISOString() }); status('답 저장 — "Claude에게 보내기"로 전달', 3000);
  });
  $('#bsend2').onclick = sendPins;
  body.querySelectorAll('[data-pr]').forEach(el => el.onclick = () => { const n = +el.dataset.pr; S.prFocus = S.prFocus === n ? null : n; if (!S.workOn) toggle('work');
    if (S.prFocus != null) { const pr = PV().prs.find(p => p.n === n); const cs = PV().cell || 2; if (pr && pr.cells.length) { let x = 0, y = 0; for (const c of pr.cells) { x += c[0]; y += c[1]; } flyTo((x / pr.cells.length + 0.5) * cs, (y / pr.cells.length + 0.5) * cs, null, Math.min(160, 30 + Math.sqrt(pr.cells.length) * 3)); } } buildWork(); drawMap(); const y = body.scrollTop; tabBoard(); body.scrollTop = y; status(S.prFocus != null ? 'PR ' + n + ' 이 바꾸는 자리만 보기(다시 누르면 전체)' : '전체 작업 보기', 2500); });
  body.querySelectorAll('[data-cl]').forEach(el => el.onclick = () => { const h = S.man.clash[+el.dataset.cl]; if (!S.softOn) toggle('soft'); flyTo(h.at[0], h.at[1], h.at[2], 12); });
}

// ------------------------------------------------------------------ 지도(평면)
const mapc = $('#mapc'), mctx = mapc.getContext('2d'); let MB = null;
function mapBounds() {
  let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; for (const [x, y] of S.man.boundary) { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); }
  const m = 8; return { x0: x0 - m, y0: y0 - m, x1: x1 + m, y1: y1 + m };
}
function m2c(x, y) { const W = mapc.width, H = mapc.height, b = MB; const s = Math.min(W / (b.x1 - b.x0), H / (b.y1 - b.y0)); const ox = (W - s * (b.x1 - b.x0)) / 2, oy = (H - s * (b.y1 - b.y0)) / 2; return [ox + (x - b.x0) * s, H - oy - (y - b.y0) * s, s]; }
function c2m(cx, cy) { const W = mapc.width, H = mapc.height, b = MB; const s = Math.min(W / (b.x1 - b.x0), H / (b.y1 - b.y0)); const ox = (W - s * (b.x1 - b.x0)) / 2, oy = (H - s * (b.y1 - b.y0)) / 2; return [(cx - ox) / s + b.x0, (H - oy - cy) / s + b.y0]; }
let mapBase = null;
function drawMapBase() {
  if (!S.man) return; MB = MB || mapBounds();
  const r = mapc.getBoundingClientRect(); const dpr = Math.min(devicePixelRatio, 2); mapc.width = Math.max(10, r.width * dpr); mapc.height = Math.max(10, r.height * dpr);
  const c = document.createElement('canvas'); c.width = mapc.width; c.height = mapc.height; const g = c.getContext('2d');
  g.fillStyle = '#1c2128'; g.fillRect(0, 0, c.width, c.height);
  const poly = (P, fill, stroke, lw) => { g.beginPath(); P.forEach(([x, y], i) => { const [a, b] = m2c(x, y); i ? g.lineTo(a, b) : g.moveTo(a, b); }); g.closePath(); if (fill) { g.fillStyle = fill; g.fill(); } if (stroke) { g.strokeStyle = stroke; g.lineWidth = lw || 1; g.stroke(); } };
  poly(S.man.boundary, '#262d36', '#4a5462', 1.5 * dpr);
  for (const z of S.man.zones) poly(z.poly, SCOL[zoneState(z.id)] + '44', SCOL[zoneState(z.id)], 1 * dpr);
  for (const s of S.man.spots) { const [a, b, k] = m2c(s.c[0], s.c[1]); g.beginPath(); g.arc(a, b, s.r * k, 0, 6.283); g.strokeStyle = SCOL[zoneState(s.id)]; g.setLineDash([4 * dpr, 3 * dpr]); g.lineWidth = 1.2 * dpr; g.stroke(); g.setLineDash([]); }
  for (const b of S.man.buildings) poly(b.poly, '#56606c', null);
  for (const p of S.man.paths) { g.beginPath(); p.pts.forEach(([x, y], i) => { const [a, b] = m2c(x, y); i ? g.lineTo(a, b) : g.moveTo(a, b); }); const [, , k] = m2c(0, 0); g.strokeStyle = p.kind === 'informal' || p.kind === 'shortcut' ? '#c9b98e' : p.kind === 'tunnel' || p.kind === 'ustair' || p.kind === 'indoor' ? '#7fa6c9' : '#e9e4d8'; g.lineWidth = Math.max(1, (p.w || 1.2) * k * 0.8); g.lineCap = 'round'; g.lineJoin = 'round'; g.stroke(); }
  if (S.issuesOn) for (const w of S.man.walk || []) { const [a, b] = m2c(w.at[0], w.at[1]); g.fillStyle = BAD.has(w.kind) ? '#e2553e' : '#e8b441'; g.fillRect(a - 1.5 * dpr, b - 1.5 * dpr, 3 * dpr, 3 * dpr); }
  if (S.workOn && PV()) { if (!workIdx) buildWorkIdx(); const cs = PV().cell || 2; for (const [k, v] of workIdx) { const f = S.prFocus; if (f != null && !v.prs.includes(f)) continue; const [cx, cy] = k.split(',').map(Number); const [a, b, s] = m2c(cx * cs, (cy + 1) * cs); g.fillStyle = (v.clash ? '#ff3b30' : prColor(f != null ? f : v.main)) + (v.clash || f != null ? 'cc' : '55'); g.fillRect(a, b, Math.max(1, cs * s), Math.max(1, cs * s)); } }
  if (S.softOn) for (const h of S.man.clash || []) { const [a, b] = m2c(h.at[0], h.at[1]); g.fillStyle = h.sure ? '#ff3b30' : '#e8b441'; g.beginPath(); g.arc(a, b, 2.5 * dpr, 0, 6.283); g.fill(); }
  for (const p of S.pins.values()) { if (p.status === 'closed') continue; const [a, b] = m2c(p.at[0], p.at[1]); g.fillStyle = p.status === 'fixed' ? '#4fb39a' : '#e2553e'; g.beginPath(); g.arc(a, b, 3.5 * dpr, 0, 6.283); g.fill(); g.strokeStyle = '#fff'; g.lineWidth = dpr; g.stroke(); }
  mapBase = c;
}
function drawMap() { mapBase = null; drawMapBase(); drawMapCam(); }
function drawMapCam() {
  if (!S.man) return; if (!mapBase) drawMapBase();
  mctx.drawImage(mapBase, 0, 0);
  const dpr = Math.min(devicePixelRatio, 2); const [x, y] = T2D(camera.position); const [a, b] = m2c(x, y);
  const f = new THREE.Vector3(); camera.getWorldDirection(f); const ang = Math.atan2(f.z, f.x);
  mctx.save(); mctx.translate(a, b); mctx.rotate(ang); mctx.fillStyle = '#6aa6e8'; mctx.strokeStyle = '#fff'; mctx.lineWidth = dpr;
  mctx.beginPath(); mctx.moveTo(9 * dpr, 0); mctx.lineTo(-6 * dpr, 5 * dpr); mctx.lineTo(-6 * dpr, -5 * dpr); mctx.closePath(); mctx.fill(); mctx.stroke(); mctx.restore();
  if (S.mode === 'orbit') { const [tx, ty] = T2D(controls.target); const [c, d] = m2c(tx, ty); mctx.strokeStyle = '#6aa6e8'; mctx.beginPath(); mctx.arc(c, d, 4 * dpr, 0, 6.283); mctx.stroke(); }
}
mapc.addEventListener('click', e => {
  const r = mapc.getBoundingClientRect(); const dpr = mapc.width / r.width; const [x, y] = c2m((e.clientX - r.left) * dpr, (e.clientY - r.top) * dpr);
  flyTo(x, y);
});

// ------------------------------------------------------------------ 움직이기
function setMode(m) {
  if (m === 'walk' && !S.col.length) { status('충돌 준비가 아직이에요', 2000); return; }
  const prev = S.mode; S.mode = m;
  document.querySelectorAll('#modes button').forEach(b => b.classList.toggle('on', b.dataset.mode === m));
  controls.enabled = m === 'orbit';
  const f = new THREE.Vector3(); camera.getWorldDirection(f);
  S.look.yaw = Math.atan2(-f.x, -f.z); S.look.pitch = Math.asin(Math.max(-1, Math.min(1, f.y)));
  if (m === 'orbit' && prev !== 'orbit') { controls.target.copy(camera.position).addScaledVector(f, 12); controls.update(); }
  if (m === 'walk') {
    // 둘러보기 중심(또는 카메라 밑)에서 가장 가까운 길 위에 내려섬
    const src = prev === 'orbit' ? controls.target : camera.position; const [x, y, z] = T2D(src);
    const sp = snapPath(x, y, prev === 'orbit' ? z : null);
    const g = groundAt(sp[0], sp[1], sp[2] + 1.2) ?? groundAt(sp[0], sp[1]);
    const T = D2T(sp[0], sp[1], g == null ? sp[2] : 0); S.feet.set(T.x, g ?? T.y, T.z); S.vy = 0; S.crouch = false; S.look.pitch = -0.08;
    if (sp[4] != null) { const a = sp[4] - Math.PI / 2; const b = a + Math.PI; const d = q => Math.abs(Math.atan2(Math.sin(q - S.look.yaw), Math.cos(q - S.look.yaw))); S.look.yaw = d(a) < d(b) ? a : b; }
    status('걷기: ' + (sp[3] ? '길 ' + sp[3] + ' 위' : '여기') + ' — WASD/조이스틱, Space 점프·턱오르기, C 웅크림', 3500);
  }
  const touchMove = S.touch && m !== 'orbit';
  $('#stick').style.display = touchMove ? 'block' : 'none'; $('#acts').style.display = touchMove ? 'flex' : 'none';
  $('#aUp').style.display = $('#aDown').style.display = m === 'fly' ? '' : 'none'; $('#aJump').style.display = $('#aRun').style.display = m === 'walk' ? '' : 'none';
  $('#cross').style.display = m === 'orbit' ? 'none' : 'block';
  if (m === 'orbit' && document.pointerLockElement) document.exitPointerLock();
  if (m !== 'orbit' && !S.touch) status((m === 'walk' ? '걷기' : '날기') + ': 화면을 한 번 클릭하면 마우스로 바로 둘러봄(Esc 풂) · F = 십자선 자리에 핀 · G = 발밑에 메모', 4500);
  if (S.touch && m !== 'orbit') $('#side').classList.add('hide'), $('#tPanel').classList.remove('on');
}
document.querySelectorAll('#modes button').forEach(b => b.onclick = () => setMode(b.dataset.mode));
let flyAnim = null;
function flyTo(x, y, z = null, dist = 40) {
  const g = z != null ? z : (groundAt(x, y) != null ? T2D(new THREE.Vector3(0, groundAt(x, y), 0))[2] : 10);
  const T = D2T(x, y, g);
  if (S.mode === 'walk') { const sp = snapPath(x, y, z); const gg = groundAt(sp[0], sp[1], sp[2] + 1.2) ?? groundAt(sp[0], sp[1]); const Q = D2T(sp[0], sp[1], sp[2]); S.feet.set(Q.x, gg ?? Q.y, Q.z); S.vy = 0; return; }
  if (S.mode === 'fly') { const d = new THREE.Vector3(0, 0.55, 0.8).normalize().multiplyScalar(dist); camera.position.copy(T).add(d); camera.lookAt(T); const f = new THREE.Vector3(); camera.getWorldDirection(f); S.look.yaw = Math.atan2(-f.x, -f.z); S.look.pitch = Math.asin(f.y); return; }
  const off = camera.position.clone().sub(controls.target); if (off.length() > dist * 1.6 || off.length() < dist * 0.3) off.setLength(dist);
  flyAnim = { t: 0, t0: controls.target.clone(), t1: T, p0: camera.position.clone(), p1: T.clone().add(off) };
}
function goPose(cam, at, near) {
  if (near) { const T = D2T(...at); if (camera.position.distanceTo(T) < 60) return; }
  if (cam && cam.p) {
    if (S.mode === 'walk') setMode('orbit');
    const p = D2T(...cam.p), t = D2T(...cam.t);
    if (S.mode === 'orbit') flyAnim = { t: 0, t0: controls.target.clone(), t1: t, p0: camera.position.clone(), p1: p };
    else { camera.position.copy(p); camera.lookAt(t); const f = new THREE.Vector3(); camera.getWorldDirection(f); S.look.yaw = Math.atan2(-f.x, -f.z); S.look.pitch = Math.asin(f.y); }
  } else flyTo(at[0], at[1], at[2], 14);
}
// 입력
addEventListener('keydown', e => {
  if (e.target.closest && e.target.closest('input,textarea,select')) { if (e.key === 'Escape') e.target.blur(); return; }
  const k = e.key.toLowerCase(); S.keys.add(e.code);
  if (k === '1') setMode('orbit'); else if (k === '2') setMode('fly'); else if (k === '3') setMode('walk');
  else if (k === 'p') setTool(S.tool === 'pin' ? null : 'pin'); else if (k === 'r') setTool(S.tool === 'measure' ? null : 'measure');
  else if (k === 'h') toggle('roof'); else if (k === 'x') toggle('xray'); else if (k === 'k') toggle('cut'); else if (k === 'z') toggle('zones'); else if (k === 'i') toggle('issues'); else if (k === 'm') toggle('map');
  else if (k === 'c' && S.mode === 'walk') S.crouch = !S.crouch; else if (k === 'c') toggle('cut');
  else if (k === 'o') toggle('work'); else if (k === 'v') toggle('soft');
  else if (k === 'f' && S.mode !== 'orbit') pinAtCross(); else if (k === 'g' && S.mode !== 'orbit') pinAtFeet();
  else if (e.key === 'Tab') { e.preventDefault(); toggle('panel'); }
  else if (e.key === 'Escape') { setTool(null); sheet(null); }
  if (e.code === 'Space' && S.mode === 'walk') { e.preventDefault(); jump(); }
});
addEventListener('keyup', e => S.keys.delete(e.code));
addEventListener('blur', () => S.keys.clear());
canvas.addEventListener('wheel', e => { if (S.mode === 'fly') { S.fly = Math.max(1, Math.min(80, S.fly * (e.deltaY > 0 ? 0.85 : 1.18))); status('나는 속도 ' + S.fly.toFixed(1) + ' m/s', 1200); } }, { passive: true });
const ptrs = new Map(); let tapStart = null, lastTap = 0;
canvas.addEventListener('pointerdown', e => {
  canvas.focus(); ptrs.set(e.pointerId, { x: e.clientX, y: e.clientY });
  tapStart = { x: e.clientX, y: e.clientY, t: performance.now(), id: e.pointerId, n: ptrs.size };
  if (S.mode !== 'orbit' && !S.touch && !S.tool && document.pointerLockElement !== canvas) { try { const r = canvas.requestPointerLock(); if (r && r.catch) r.catch(() => { }); } catch { } }
  if (S.mode !== 'orbit') try { canvas.setPointerCapture(e.pointerId); } catch { }
});
canvas.addEventListener('pointermove', e => {
  const p = ptrs.get(e.pointerId);
  if (!S.touch && S.mode !== 'orbit' && document.pointerLockElement === canvas) { S.look.yaw -= e.movementX * 0.0025; S.look.pitch = Math.max(-1.5, Math.min(1.5, S.look.pitch - e.movementY * 0.0025)); return; }
  if (p && S.mode !== 'orbit') { const k = S.touch ? 0.006 : 0.004; S.look.yaw -= (e.clientX - p.x) * k; S.look.pitch = Math.max(-1.5, Math.min(1.5, S.look.pitch - (e.clientY - p.y) * k)); }
  if (p) { p.x = e.clientX; p.y = e.clientY; }
  if (!S.touch && !p) hoverSoon(e.clientX, e.clientY);
});
function endPtr(e) {
  ptrs.delete(e.pointerId);
  if (!tapStart || tapStart.id !== e.pointerId) return;
  const moved = Math.hypot(e.clientX - tapStart.x, e.clientY - tapStart.y), dt = performance.now() - tapStart.t; const multi = tapStart.n > 1; tapStart = null;
  if (moved > 8 || dt > 450 || multi || e.type === 'pointercancel') return;
  const now = performance.now();
  if (now - lastTap < 320 && !S.tool) { lastTap = 0; dbl(e.clientX, e.clientY); return; }
  lastTap = now; tap(e.clientX, e.clientY);
}
canvas.addEventListener('pointerup', endPtr); canvas.addEventListener('pointercancel', endPtr);
canvas.addEventListener('contextmenu', e => e.preventDefault());
function tap(x, y) {
  if (!S.ready) return;
  const h = pickAt(x, y);
  if (S.tool === 'pin') { if (h) composePin(h); else status('여기엔 표면이 없어요', 1500); return; }
  if (S.tool === 'measure') { if (!h) return; if (S.measure.length >= 2) S.measure = []; S.measure.push(h.point.clone()); drawMeasure(); if (S.measure.length < 2) { if (mLabel) mLabel.style.display = 'none'; status('두 번째 점을 누르세요', 1500); } return; }
  if (h) showHover(infoLine(describe(h)), !S.touch ? 0 : 5000); else showHover('');
}
function dbl(x, y) { const h = pickAt(x, y); if (!h) return; if (S.mode === 'orbit') { const off = camera.position.clone().sub(controls.target); flyAnim = { t: 0, t0: controls.target.clone(), t1: h.point.clone(), p0: camera.position.clone(), p1: h.point.clone().add(off.setLength(Math.min(off.length(), 18))) }; } else { const [a, b, c] = T2D(h.point); flyTo(a, b, c, 10); } }
let hovT = 0;
function hoverSoon(x, y) { clearTimeout(hovT); hovT = setTimeout(() => { if (!S.ready || S.tool) return; const h = pickAt(x, y); showHover(h ? infoLine(describe(h)) : ''); }, 140); }
function showHover(t, ms) { const el = $('#hover'); if (!t) { el.style.display = 'none'; return; } el.textContent = t; el.style.display = 'block'; clearTimeout(showHover.t); if (ms) showHover.t = setTimeout(() => el.style.display = 'none', ms); }
// 조이스틱(폰)
const stick = $('#stick'), knob = stick.firstElementChild; let stickId = null;
stick.addEventListener('pointerdown', e => { stickId = e.pointerId; try { stick.setPointerCapture(e.pointerId); } catch { } moveStick(e); e.stopPropagation(); });
stick.addEventListener('pointermove', e => { if (e.pointerId === stickId) moveStick(e); });
const endStick = e => { if (e.pointerId !== stickId) return; stickId = null; S.stick.x = S.stick.y = 0; knob.style.transform = ''; };
stick.addEventListener('pointerup', endStick); stick.addEventListener('pointercancel', endStick);
function moveStick(e) { const r = stick.getBoundingClientRect(); let dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2); const L = Math.hypot(dx, dy), M = r.width / 2 - 10; if (L > M) { dx *= M / L; dy *= M / L; } S.stick.x = dx / M; S.stick.y = dy / M; knob.style.transform = `translate(${dx}px,${dy}px)`; }
const hold = (el, on, off) => { el.addEventListener('pointerdown', e => { e.preventDefault(); on(); }); el.addEventListener('pointerup', off); el.addEventListener('pointercancel', off); el.addEventListener('pointerleave', off); };
hold($('#aUp'), () => S.up = 1, () => S.up = 0); hold($('#aDown'), () => S.up = -1, () => S.up = 0);
$('#aJump').addEventListener('pointerdown', e => { e.preventDefault(); jump(); });
$('#aRun').addEventListener('pointerdown', e => { e.preventDefault(); S.run = !S.run; $('#aRun').classList.toggle('on', S.run); });
// 도구 줄
function setTool(t) {
  S.tool = t; $('#tPin').classList.toggle('on', t === 'pin'); $('#tMeasure').classList.toggle('on', t === 'measure');
  canvas.style.cursor = t ? 'crosshair' : ''; if (t !== 'measure') { S.measure = []; drawMeasure(); if (mLabel) mLabel.style.display = 'none'; }
  if (t === 'pin') status(S.touch ? '핀 꽂을 곳을 탭하세요' : '핀 꽂을 곳을 클릭하세요 (Esc 취소)', 2500);
  if (t === 'measure') status('첫 점을 누르세요', 2000);
  if (S.tab === 'pins') tabPins();
}
function toggle(w) {
  if (w === 'roof') { S.roof = !S.roof; $('#tRoof').classList.toggle('on', S.roof); applyMatState(); }
  else if (w === 'xray') { S.xray = !S.xray; $('#tXray').classList.toggle('on', S.xray); applyMatState(); }
  else if (w === 'cut') { S.cut = !S.cut; if (S.cut && !toggle.cutSet) { clipPlane.constant = camera.position.y + (S.mode === 'orbit' ? Math.min(3, controls.target.y - camera.position.y + 3) : 0.5); toggle.cutSet = 1; } $('#tCut').classList.toggle('on', S.cut); applyMatState(); if (S.cut) status('단면: 높이 ' + clipPlane.constant.toFixed(1) + ' m 위를 잘라 냄(층·보기 탭에서 높이 조절)', 3000); }
  else if (w === 'zones') { S.zonesOn = !S.zonesOn; $('#tZone').classList.toggle('on', S.zonesOn); if (zoneLines) zoneLines.visible = S.zonesOn; }
  else if (w === 'issues') { S.issuesOn = !S.issuesOn; $('#tIssue').classList.toggle('on', S.issuesOn); if (issueMesh) issueMesh.visible = S.issuesOn; drawMap(); }
  else if (w === 'map') { $('#map').classList.toggle('big'); $('#tMap').classList.toggle('on'); setTimeout(drawMap, 30); }
  else if (w === 'work') { S.workOn = !S.workOn; $('#tWork').classList.toggle('on', S.workOn); if (workMesh) workMesh.visible = S.workOn; if (workMesh2) workMesh2.visible = S.workOn; drawMap(); }
  else if (w === 'soft') { S.softOn = !S.softOn; $('#tSoft').classList.toggle('on', S.softOn); applyMatState(); if (clashMesh) clashMesh.visible = S.softOn; if (S.softOn) status('물렁한 것(잎·풀·천) = 연두 반투명, 빨간 점 = 물렁한 게 집 속에 든 곳 ' + (S.man.soft_clash || []).length + '곳', 4000); }
  else if (w === 'panel') { $('#side').classList.toggle('hide'); $('#tPanel').classList.toggle('on', !$('#side').classList.contains('hide')); }
}
$('#tPin').onclick = () => setTool(S.tool === 'pin' ? null : 'pin');
$('#tMeasure').onclick = () => setTool(S.tool === 'measure' ? null : 'measure');
$('#tRoof').onclick = () => toggle('roof'); $('#tXray').onclick = () => toggle('xray'); $('#tCut').onclick = () => toggle('cut');
$('#tWork').onclick = () => toggle('work'); $('#tSoft').onclick = () => toggle('soft');
$('#tZone').onclick = () => toggle('zones'); $('#tIssue').onclick = () => toggle('issues'); $('#tMap').onclick = () => toggle('map'); $('#tPanel').onclick = () => toggle('panel');

// ------------------------------------------------------------------ 걷기(게임 캐릭터 값: Player10.gd·walk.py)
const P = { R: 0.24, RN: 0.19, H: 1.76, HC: 0.84, EYE: 1.56, EYEC: 0.72, STEP: 0.48, MANTLE: 1.28, WALK: 2.1, RUN: 5.2, JUMP: 3.8, G: 9.8, SLOPE: Math.cos(50 * Math.PI / 180) };
const seg = new THREE.Line3(), tri = new THREE.Vector3(), cap = new THREE.Vector3(), box = new THREE.Box3(), push = new THREE.Vector3();
function capsuleResolve(feet, r, h) {
  const lo = Math.min(P.STEP + r, h - r), hi = Math.max(lo, h - r);
  seg.start.set(feet.x, feet.y + lo, feet.z); seg.end.set(feet.x, feet.y + hi, feet.z);
  box.makeEmpty(); box.expandByPoint(seg.start); box.expandByPoint(seg.end); box.min.addScalar(-r); box.max.addScalar(r);
  push.set(0, 0, 0); let hit = false;
  for (const m of S.col) {
    if (!m.geometry.boundingBox.intersectsBox(box)) continue;
    m.geometry.boundsTree.shapecast({
      intersectsBounds: b => b.intersectsBox(box),
      intersectsTriangle: t => {
        const d = t.closestPointToSegment(seg, tri, cap);
        if (d < r) { const dir = cap.sub(tri); dir.y = 0; const L = dir.length(); if (L < 1e-6) return; dir.multiplyScalar((r - d) / L); seg.start.add(dir); seg.end.add(dir); push.add(dir); hit = true; }
      },
    });
  }
  feet.x = seg.start.x; feet.z = seg.start.z; return hit;
}
function groundBelow(feet, up, maxDown) {
  ray.set(new THREE.Vector3(feet.x, feet.y + up, feet.z), down); ray.far = up + maxDown; ray.firstHitOnly = false;
  const hits = ray.intersectObjects(S.col, false);
  for (const h of hits) if (h.face && h.face.normal.y >= P.SLOPE) return h.point.y;
  return null;
}
function jump() {
  if (S.mode !== 'walk' || !S.ground || S.mantle) return;
  const f = new THREE.Vector3(-Math.sin(S.look.yaw), 0, -Math.cos(S.look.yaw));
  const ahead = S.feet.clone().addScaledVector(f, 0.55);
  const g = groundBelow(ahead, P.MANTLE + 0.25, P.MANTLE + 0.25);
  if (g != null && g - S.feet.y > P.STEP && g - S.feet.y <= P.MANTLE + 0.02) { S.mantle = { t: 0, a: S.feet.clone(), b: new THREE.Vector3(ahead.x, g, ahead.z) }; return; }
  S.vy = P.JUMP; S.ground = false;
}
function walkStep(dt) {
  if (S.mantle) { const m = S.mantle; m.t += dt / 0.45; const t = Math.min(1, m.t); S.feet.set(m.a.x + (m.b.x - m.a.x) * Math.max(0, t * 2 - 1), m.a.y + (m.b.y - m.a.y) * Math.min(1, t * 1.6), m.a.z + (m.b.z - m.a.z) * Math.max(0, t * 2 - 1)); if (t >= 1) S.mantle = null; return; }
  const k = S.keys; let mx = (k.has('KeyD') ? 1 : 0) - (k.has('KeyA') ? 1 : 0) + S.stick.x, mz = (k.has('KeyS') ? 1 : 0) - (k.has('KeyW') ? 1 : 0) + S.stick.y;
  const L = Math.hypot(mx, mz); if (L > 1) { mx /= L; mz /= L; }
  const run = k.has('ShiftLeft') || k.has('ShiftRight') || S.run; const sp = S.crouch ? P.WALK * 0.5 : run ? P.RUN : P.WALK;
  const sy = Math.sin(S.look.yaw), cy = Math.cos(S.look.yaw);
  const want = new THREE.Vector3((mx * cy + mz * sy) * sp * dt, 0, (-mx * sy + mz * cy) * sp * dt);
  const h = S.crouch ? P.HC : P.H; const r = S.narrowT > 0 ? P.RN : P.R; S.narrowT -= dt;
  const before = S.feet.clone();
  const n = Math.max(1, Math.ceil(want.length() / 0.12));
  for (let i = 0; i < n; i++) { S.feet.addScaledVector(want, 1 / n); capsuleResolve(S.feet, r, h); }
  const moved = Math.hypot(S.feet.x - before.x, S.feet.z - before.z);
  if (want.length() > 0.01 && moved < want.length() * 0.25 && r === P.R) S.narrowT = 0.8;
  // 발밑
  const g = groundBelow(S.feet, P.STEP + 0.02, S.ground ? 0.35 : Math.max(0.05, -S.vy * dt + 0.05));
  if (S.vy <= 0 && g != null && g >= S.feet.y - (S.ground ? 0.35 : -S.vy * dt + 0.05)) { S.feet.y = g; S.vy = 0; S.ground = true; }
  else { S.vy -= P.G * dt; S.feet.y += S.vy * dt; S.ground = false; if (S.feet.y < -60) { status('땅 밑으로 떨어졌어요 — 지도에서 자리를 다시 골라요', 3000); S.vy = 0; const [x, y] = T2D(S.feet); const gg = groundAt(x, y); if (gg != null) S.feet.y = gg; } }
  // 머리 위가 막혀 있으면 자동 웅크림
  camera.position.set(S.feet.x, S.feet.y + (S.crouch ? P.EYEC : P.EYE), S.feet.z);
  camera.rotation.set(S.look.pitch, S.look.yaw, 0, 'YXZ');
}
function flyStep(dt) {
  const k = S.keys; let mx = (k.has('KeyD') ? 1 : 0) - (k.has('KeyA') ? 1 : 0) + S.stick.x, mz = (k.has('KeyS') ? 1 : 0) - (k.has('KeyW') ? 1 : 0) + S.stick.y;
  const up = (k.has('KeyE') ? 1 : 0) - (k.has('KeyQ') ? 1 : 0) + S.up; const fast = k.has('ShiftLeft') || k.has('ShiftRight') ? 4 : 1;
  camera.rotation.set(S.look.pitch, S.look.yaw, 0, 'YXZ');
  const f = new THREE.Vector3(); camera.getWorldDirection(f); const r = new THREE.Vector3().crossVectors(f, camera.up).normalize();
  camera.position.addScaledVector(f, -mz * S.fly * fast * dt).addScaledVector(r, mx * S.fly * fast * dt); camera.position.y += up * S.fly * fast * dt;
}

// ------------------------------------------------------------------ 돌리기
const clock = new THREE.Clock(); let mapT = 0;
function frame() {
  requestAnimationFrame(frame);
  const dt = Math.min(0.05, clock.getDelta());
  if (flyAnim) { flyAnim.t = Math.min(1, flyAnim.t + dt / 0.7); const e = 1 - Math.pow(1 - flyAnim.t, 3); controls.target.lerpVectors(flyAnim.t0, flyAnim.t1, e); camera.position.lerpVectors(flyAnim.p0, flyAnim.p1, e); if (flyAnim.t >= 1) flyAnim = null; }
  if (S.mode === 'orbit') controls.update(); else if (S.mode === 'fly') flyStep(dt); else if (S.mode === 'walk' && S.ready) walkStep(dt);
  if (S.shadows) { const c = S.mode === 'orbit' ? controls.target : camera.position; sun.target.position.copy(c); sun.position.copy(c).add(new THREE.Vector3(-60, 120, 40)); }
  renderer.render(scene, camera);
  placePins();
  mapT += dt; if (mapT > 0.12) { mapT = 0; drawMapCam(); }
}

// ------------------------------------------------------------------ 시작
async function checkNewer() {
  if (!S.files) S.files = await use('files');
  const live = await findLive();
  if (!live) { status(S.files ? '공유 폴더에 빌드가 없어요' : '공유 폴더를 못 읽어요(이 보기에선 페이지 사본만)', 4000); return; }
  if (live.man.built > S.man.built) {
    status('새 마을 빌드(' + live.man.short + ')를 불러와요…');
    for (const g of S.groups.values()) { scene.remove(g); g.traverse(o => o.geometry && o.geometry.dispose()); }
    S.groups.clear(); S.meshes = []; S.col = []; MATS.forEach(m => m.dispose()); MATS.clear(); S.ready = false;
    S.man = live.man; S.src = 'live'; S.base = live.base; MB = null;
    $('#loadwrap').style.display = 'flex'; await loadAll(); await buildBVH(); afterLoad(); status('새 마을로 바꿨어요: ' + S.man.short + ' ' + (S.man.subject || ''), 5000);
  } else status('이미 최신이에요 (' + S.man.short + ')', 2500);
}
function afterLoad() {
  applyMatState(); S.ready = true; buildZoneLines(); buildIssues(); workIdx = null; buildWork(); buildClash(); boardBadge();
  const pvn = PV() ? PV().prs.filter(p => p.merge === 'ok' || p.merge === 'union').length : 0;
  $('#ver').textContent = `${S.src === 'live' ? '최신' : '사본'} · main ${S.man.short}${pvn ? ' + 작업 ' + pvn : ''} · ${fmtT(S.man.built)}`;
  $('#loadwrap').style.display = 'none'; renderTab(); drawMap();
}
async function boot() {
  resize(); requestAnimationFrame(frame);
  setLoad(0.01, '마을 정보 읽는 중…');
  await chooseManifest();
  if (!S.man) { setLoad(0, '마을 데이터를 못 찾았어요(manifest.json 없음)'); return; }
  // 첫 시점: 광장 위에서 마을 전체를 비스듬히
  const c = centroid(S.man.boundary); const T = D2T(c[0], c[1], 12);
  controls.target.copy(T); camera.position.copy(T).add(new THREE.Vector3(-70, 110, 150)); controls.update();
  initDb();
  await loadAll(); setLoad(0.8, '고르기·충돌 준비 중…'); await buildBVH();
  afterLoad();
  if (S.touch) toggle('panel');
  setInterval(async () => { const l = await findLive().catch(() => null); if (l && l.man.built > S.man.built) status('새 마을 빌드가 있어요 — 층·보기 탭 "최신 확인"', 8000); }, 10 * 60 * 1000);
}
boot().catch(e => { console.error(e); setLoad(0, '시작 못 함: ' + (e && e.message || e)); });
window.r3d = { flyTo: (...a) => flyTo(...a), S };       // 검사·자동화용
}
