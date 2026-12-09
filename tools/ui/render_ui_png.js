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
  // 시작 화면 왼쪽 김 서린 유리(가로 그라데이션, 세로로 늘려 씀)
  await small('<div style="width:1000px;height:8px;background:linear-gradient(90deg,rgba(234,231,224,.80) 0%,rgba(234,231,224,.62) 50%,rgba(234,231,224,0) 100%)"></div>', 1000, 8, 'title_mist.png');
  // 일시정지 왼쪽 판
  await small('<div style="width:640px;height:8px;background:linear-gradient(90deg,rgba(16,19,22,.86) 0%,rgba(16,19,22,.72) 70%,rgba(16,19,22,0) 100%)"></div>', 640, 8, 'pause_panel.png');
  // 키 테두리(9칸 늘이기용, 흰색 → 코드에서 색 입힘)
  await small('<div style="box-sizing:border-box;width:32px;height:32px;border:2px solid #fff;border-radius:7px"></div>', 32, 32, 'key_frame.png');
  // 저장 중 우산(흰색, 64)
  await small(`<svg width="64" height="64" viewBox="0 0 64 64"><path d="M6 34 C 8 18, 20 8, 32 8 C 44 8, 56 18, 58 34 Q 52 31 45 33 Q 39 30 32 32 Q 25 30 19 33 Q 12 31 6 34 Z" fill="rgba(255,255,255,.25)" stroke="#fff" stroke-width="3"/><path d="M32 32 L32 52 C32 58 25 58 25 53" fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round"/></svg>`, 64, 64, 'save_umbrella.png');
  await b.close(); console.log('ok');
})();
