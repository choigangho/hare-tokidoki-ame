// HTML → PNG. 사용: node tools/ui/render.js page.html W H out.png [transparent]
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [html, W, H, out, transp] = process.argv.slice(2);
  const b = await chromium.launch({ args: ['--allow-file-access-from-files'] });
  const p = await b.newPage({ viewport: { width: +W, height: +H }, deviceScaleFactor: 1 });
  const [file, q] = html.split('?');
  await p.goto('file://' + path.resolve(file) + (q ? '?' + q : ''));
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(150);
  await p.screenshot({ path: out, omitBackground: !!transp });
  await b.close();
  console.log('WROTE', out);
})();
