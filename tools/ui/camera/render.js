// 카메라 부품을 헤드리스 크로미움(WebGL2, 라이브러리 없음)으로 그려 PNG 로(확인·시안용).
//   node tools/ui/camera/render.js <부품 폴더> <shots.json> <출력 폴더>
// shots.json: [{name, w, h, env(배경 그림 경로 — 저장소 기준), eye, at, fov, pose: {...}}]
// pose: body(세계 자리 m, three 좌표 아님 — 카메라 좌표 x 오른쪽·y 뒤·z 위), yaw/pitch/roll(도), lever(도), button(m), counter(컷), rewind(m), door(도), focus(도), cartridge([x,y,z] 또는 null)
const http = require('http'), fs = require('fs'), path = require('path');
const {chromium} = require('playwright');
const [DIR, SHOTS, OUT] = process.argv.slice(2);
const ROOT = path.resolve(__dirname, '../../..');
fs.mkdirSync(OUT, {recursive: true});
const meta = JSON.parse(fs.readFileSync(path.join(DIR, 'camera_parts.json')));
const types = {'.html': 'text/html', '.glb': 'model/gltf-binary', '.png': 'image/png', '.jpg': 'image/jpeg'};
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/parts/') ? path.join(DIR, u.slice(7)) : u.startsWith('/repo/') ? path.join(ROOT, u.slice(6)) : path.join(__dirname, u);
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } r.writeHead(200, {'Content-Type': types[path.extname(f)] || 'application/octet-stream'}); r.end(d); });
}).listen(0, () => main().catch(e => { console.error(e); process.exit(1); }));

// 카메라 좌표(x 오른쪽, y 뒤, z 위, m) → GL(x, z, -y)
const G = ([x, y, z]) => [x, z, -y];
function M4() { return [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]; }
function mul(a, b) { const o = new Array(16).fill(0); for (let i=0;i<4;i++) for (let j=0;j<4;j++) for (let k=0;k<4;k++) o[i*4+j] += a[k*4+j]*b[i*4+k]; return o; }
function T([x, y, z]) { const m = M4(); m[12]=x; m[13]=y; m[14]=z; return m; }
// GL 축 회전(라디안): 카메라 z(위) = GL y, 카메라 y(뒤) = GL -z, 카메라 x = GL x
function R(axis, deg) { const a = deg*Math.PI/180, c = Math.cos(a), s = Math.sin(a); const m = M4();
  if (axis === 'gx') { m[5]=c; m[6]=s; m[9]=-s; m[10]=c; }
  if (axis === 'gy') { m[0]=c; m[2]=-s; m[8]=s; m[10]=c; }
  if (axis === 'gz') { m[0]=c; m[1]=s; m[4]=-s; m[5]=c; }
  return m; }
// 카메라 축 회전: z(위)축 +각 = 위에서 보아 반시계(x→y). GL 에선 y축, x→-z 방향 = gy 의 -각
const rz = d => R('gy', d);   // 카메라 z축 +d: (x→y) = GL (x→ -z) → gy(+d) 가 x→-z? gy: x'=(c, 0, -s) → 맞음
const ry = d => R('gz', -d);  // 카메라 y축(뒤) = GL -z
const rx = d => R('gx', d);
function partsFor(pose) {
  const P = meta.parts; const at = n => G(P[n].at_m);
  const body = mul(T(G(pose.body || [0,0,0])), mul(rz(pose.yaw || 0), mul(rx(pose.pitch || 0), ry(pose.roll || 0))));
  const L = [];
  const add = (n, local) => L.push({file: '/parts/SM_Cam_' + n + '.glb', m: mul(body, local)});
  add('Body', M4());
  add('Lever', mul(T(at('Lever')), rz(pose.lever || 0)));
  add('Button', T(G([P.Button.at_m[0], P.Button.at_m[1], P.Button.at_m[2] + (pose.button || 0)])));
  add('Counter', mul(T(at('Counter')), rz(9 * (pose.counter || 0))));
  add('Rewind', T(G([P.Rewind.at_m[0], P.Rewind.at_m[1], P.Rewind.at_m[2] + (pose.rewind || 0)])));
  add('Focus', mul(T(at('Focus')), ry(pose.focus || 0)));
  add('Door', mul(T(at('Door')), rz(pose.door || 0)));
  if (pose.cartridge) add('Cartridge', T(G(pose.cartridge)));
  return L;
}
async function main() {
  const port = srv.address().port;
  const shots = JSON.parse(fs.readFileSync(SHOTS));
  const br = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await br.newPage({viewport: {width: 1920, height: 1080}});
  pg.on('console', m => console.log('[page]', m.text())); pg.on('pageerror', e => console.log('[page error]', e.message));
  await pg.goto(`http://127.0.0.1:${port}/view.html`); await pg.waitForFunction('window.ready');
  // 첫 장은 텍스처 단위가 덜 묶인 채 그려져 색이 틀어짐 → 한 번 버리고 시작
  if (shots.length) { const s = shots[0]; await pg.evaluate(S => window.draw(S), Object.assign({w: 1600, h: 900}, s, {env: '/repo/' + s.env, parts: partsFor(s.pose || {}), eye: G(s.eye), at: G(s.at)})); }
  for (const s of shots) {
    const S = Object.assign({w: 1600, h: 900}, s, {env: '/repo/' + s.env, parts: partsFor(s.pose || {}), eye: G(s.eye), at: G(s.at)});
    await pg.setViewportSize({width: S.w, height: S.h});
    await pg.evaluate(S => window.draw(S), S);
    await pg.locator('canvas').screenshot({path: path.join(OUT, s.name + '.png')});
    console.log('WROTE', s.name);
  }
  await br.close(); srv.close();
}
