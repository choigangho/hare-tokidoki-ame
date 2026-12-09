// v10 경치 미리보기 사진 뽑기(언리얼 없이). 헤드리스 크로미움 + three.js 로 glb 를 그림.
//   node tools/view10/render.js <glb 폴더> <shots.json> <출력 폴더> [이름 거르기 정규식] [WxH]
// PROPS_DIR=<assets/props_v10 폴더> 면 props_v10.json 의 길 소품(scene "street": 전봇대·전선·커브미러 등, PR 6)도 놓음.
// MATS_DIR=<mat_tex.py 출력 폴더> 면 tools/ue/mat_plan.json 의 목표색·대역 무늬로 칠함(재질 계획 미리보기).
// three.js 는 THREE_DIR(기본 /tmp/three/node_modules/three, `npm i three@0.170`)에서 읽음.
const http = require('http'), fs = require('fs'), path = require('path');
const {chromium} = require('playwright');
const [GLB, SHOTS, OUT, FILT, SIZE] = process.argv.slice(2);
const THREE_DIR = process.env.THREE_DIR || '/tmp/three/node_modules/three';
const [W, H] = (SIZE || '1920x1080').split('x').map(Number);
fs.mkdirSync(OUT, {recursive: true});
const types = {'.html': 'text/html', '.js': 'text/javascript', '.glb': 'model/gltf-binary', '.png': 'image/png', '.json': 'application/json'};
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  let f = u === '/plan/mat_plan.json' ? path.join(__dirname, '../ue/mat_plan.json') : u.startsWith('/mats/') ? path.join(process.env.MATS_DIR || '/nonexistent', u.slice(6)) : u.startsWith('/props/') ? path.join(process.env.PROPS_DIR || '/nonexistent', u.slice(7)) : u.startsWith('/three/') ? path.join(THREE_DIR, u.slice(7)) : u.startsWith('/glb/') ? path.join(GLB, u.slice(5)) : path.join(__dirname, u);
  fs.readFile(f, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } r.writeHead(200, {'Content-Type': types[path.extname(f)] || 'application/octet-stream'}); r.end(d); });
}).listen(0, () => main().catch(e => { console.error(e); process.exit(1); }));
async function main() {
  const port = srv.address().port;
  const glbs = (process.env.GLBS || fs.readdirSync(GLB).filter(f => f.endsWith('.glb')).join(',')).split(',').map(f => '/glb/' + f);
  const shots = JSON.parse(fs.readFileSync(SHOTS)).filter(s => !FILT || new RegExp(FILT).test(s.name));
  const br = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']});
  const pg = await br.newPage({viewport: {width: W, height: H}});
  pg.on('console', m => { if (!/GL Driver/.test(m.text())) console.log('[page]', m.text()); });
  pg.on('pageerror', e => console.log('[page error]', e.message));
  await pg.goto(`http://127.0.0.1:${port}/view.html?w=${W}&h=${H}&glb=${glbs.join(',')}${process.env.PROPS_DIR ? '&props=1' : ''}${process.env.MATS_DIR ? '&mats=1' : ''}`);
  await pg.waitForFunction('window.ready && window.ready()', null, {timeout: 600000, polling: 500});
  for (const s of shots) {
    const t = Date.now();
    await pg.evaluate(s => window.shot(s), s);
    await pg.locator('canvas').screenshot({path: path.join(OUT, s.name + '.png')});
    console.log(s.name, ((Date.now() - t) / 1000).toFixed(1) + 's');
  }
  await br.close(); srv.close();
}
