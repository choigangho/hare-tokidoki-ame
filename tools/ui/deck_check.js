// 스팀 덱(1280×800, 16:10) 확인: Slate 는 높이 1080 기준 DPI 로 줄이므로 1080p 시안을 가로 1728 로 좁혀 찍은 뒤 1280×800 으로 줄임.
// node tools/ui/deck_check.js <출력 폴더> page.html[?q] ...
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const [out, ...pages] = process.argv.slice(2);
  const b = await chromium.launch({ args: ['--allow-file-access-from-files'] });
  for (const pg of pages) {
    const p = await b.newPage({ viewport: { width: 1728, height: 1080 }, deviceScaleFactor: 800 / 1080 });
    const [file, q] = pg.split('?');
    await p.goto('file://' + path.resolve('web/mock', file) + (q ? '?' + q : ''));
    await p.addStyleTag({ content: 'body{width:1728px !important}' });
    await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300);
    const f = path.join(out, 'deck_' + file.replace('.html', '') + '.png');
    await p.screenshot({ path: f }); console.log('WROTE', f);
  }
  await b.close();
})();
