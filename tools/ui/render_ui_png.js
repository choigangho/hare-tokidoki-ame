// 게임 안 UI 그림(Content/UI) 만들기: node tools/ui/render_ui_png.js
const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const b = await chromium.launch(); const out = 'ue/Asagiri/Content/UI/';
  for (const [q, f] of [['', 'logo_ko_ink.png'], ['?white', 'logo_ko_white.png']]) {
    const p = await b.newPage({ viewport: { width: 1900, height: 460 } });
    await p.goto('file://' + path.resolve('tools/ui/web/logo_png.html') + q); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(100);
    const box = await p.evaluate(() => { const r = document.getElementById('L').getBoundingClientRect(); return { x: 0, y: 0, width: Math.ceil(r.right / 2) * 2 + 8, height: 460 }; });
    await p.screenshot({ path: out + f, omitBackground: true, clip: box }); await p.close();
    console.log(f, box.width + 'x' + box.height, '→ Slate', box.width / 2 + 'x' + box.height / 2);
  }
  const small = async (html, w, h, f) => {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.setContent('<html><body style="margin:0;background:transparent">' + html + '</body></html>');
    await p.screenshot({ path: out + f, omitBackground: true }); await p.close();
  };
  // 키 테두리(9칸 늘이기용, 흰색 → 코드에서 색 입힘)
  await small('<div style="box-sizing:border-box;width:32px;height:32px;border:2px solid #fff;border-radius:7px"></div>', 32, 32, 'key_frame.png');
  // 저장 중 우산(흰색, 64)
  await small(`<svg width="64" height="64" viewBox="0 0 64 64"><path d="M6 34 C 8 18, 20 8, 32 8 C 44 8, 56 18, 58 34 Q 52 31 45 33 Q 39 30 32 32 Q 25 30 19 33 Q 12 31 6 34 Z" fill="rgba(255,255,255,.25)" stroke="#fff" stroke-width="3"/><path d="M32 32 L32 52 C32 58 25 58 25 53" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/></svg>`, 64, 64, 'save_umbrella.png');
  // 시작 화면 종이·일시정지 일지(등사 그림) — 시안 HTML 을 그대로 찍되 글자 칸은 비움
  const shot = async (html, q, clip, f) => {
    const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
    await p.goto('file://' + path.resolve(html) + q); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(150);
    await p.screenshot({ path: out + f, omitBackground: true, clip }); await p.close(); console.log(f, clip);
  };
  await shot('tools/ui/web/mock/title.html', '?sheet', { x: 60, y: 30, width: 820, height: 1020 }, 'title_sheet.png');
  await shot('tools/ui/web/mock/pause.html', '?page', { x: 70, y: 0, width: 780, height: 1080 }, 'pause_page.png');
  // 갱지 결(설정 종이 바탕, 늘이지 않고 바둑판으로 깖)
  require('fs').copyFileSync('tools/ui/web/_bg/paper.png', out + 'paper.png');
  // 빨간 연필 동그라미(고른 줄 뒤)
  await small('<img src="file://' + path.resolve('tools/ui/web/_bg/redcircle.svg') + '" style="width:256px;height:96px;display:block">', 256, 96, 'red_circle.png');
  await b.close(); console.log('ok');
})();
