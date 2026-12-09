"""스팀 캡슐·라이브러리 그림 일습을 만듦(2026-12 스팀 규격).

    python3 tools/ui/build_capsules.py OUTDIR [--lang ko|ja] [--bg 장면사진.png]

바탕 = keyart.py(창 너머 여우비). 맥에서 찍은 진짜 장면 사진이 생기면 --bg 로 넣으면 그 사진 위에 같은 유리·로고를 얹음.
글자 배치는 아래 ASSETS 표. HTML(web/base.css 글꼴) → Playwright 로 찍음 → 2배로 그린 걸 줄여 선명하게.
"""
import argparse, os, subprocess, sys, json
import cv2, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import keyart

TITLE = {
    'ko': ('맑음<span class="c">,</span> 때때로 비', '晴れ、ときどき雨'),
    'ja': ('晴れ、ときどき雨', '맑음, 때때로 비'),
}
# name: (W, H, horizon, sun, clear-box(글자 자리), logo={left/top/size...} or None, color)
ASSETS = {
    'header_capsule':        (920, 430, 0.56, (0.62, 0.16), (0.03, 0.10, 0.62, 0.62), dict(x=0.065, y=0.20, ko=0.085, align='left'), 'ink'),
    'small_capsule':         (462, 174, 0.52, (0.80, 0.10), (0.0, 0.0, 1.0, 1.0),     dict(x=0.07, y=0.20, ko=0.105, align='left'), 'ink'),
    'main_capsule':          (1232, 706, 0.52, (0.68, 0.17), (0.03, 0.10, 0.62, 0.55), dict(x=0.075, y=0.20, ko=0.072, align='left'), 'ink'),
    'vertical_capsule':      (748, 896, 0.48, (0.58, 0.12), (0.05, 0.05, 0.95, 0.38), dict(x=0.5, y=0.11, ko=0.098, align='center'), 'ink'),
    'library_capsule':       (600, 900, 0.48, (0.58, 0.11), (0.05, 0.05, 0.95, 0.40), dict(x=0.5, y=0.10, ko=0.115, align='center', stack=True), 'ink'),
    'library_header':        (920, 430, 0.56, (0.62, 0.16), (0.03, 0.10, 0.62, 0.62), dict(x=0.065, y=0.20, ko=0.085, align='left'), 'ink'),
    # 홍보 계정 배너: 유튜브 2560×1440(어느 기기에서나 보이는 가운데 1546×423 안에 로고), X 1500×500(왼쪽 아래는 프로필 사진이 가림)
    'yt_banner':             (2560, 1440, 0.50, (0.30, 0.30), (0.25, 0.38, 0.75, 0.62), dict(x=0.5, y=0.418, ko=0.0586, align='center'), 'ink'),
    'x_banner':              (1500, 500, 0.62, (0.25, 0.20), (0.25, 0.10, 0.85, 0.65), dict(x=0.5, y=0.24, ko=0.052, align='center'), 'ink'),
    'library_hero':          (3840, 1240, 0.42, (0.30, 0.22), None, None, None),
    'page_background':       (1438, 810, 0.55, (0.25, 0.15), None, None, None),
}

# 세로 자르기 위치(cy)·빗방울 밀도
CY = {'yt_banner': (0.5, 0.8), 'x_banner': (0.3, 0.8), 'header_capsule': (0.25, 1.0), 'library_header': (0.25, 1.0), 'small_capsule': (0.3, 0.7), 'library_hero': (0.45, 0.7)}

HILL = {'yt_banner': 0.95, 'x_banner': 0.97}   # 신사 숲 언덕 위치(가운데 로고 뒤를 비움)

def logo_html(lang, L, W, H, color):
    ko, jp = TITLE[lang]
    fs = L['ko'] * W * (0.84 if lang == 'ja' and L['align'] == 'center' else 1.0)   # 일본어 제목은 한 줄이라 세로 그림에선 조금 작게
    if L.get('stack') and lang == 'ko':
        ko = '맑음<span class="c">,</span><br>때때로 비'
    if L['align'] == 'center':
        pos = f"left:0;right:0;top:{L['y']*H}px;align-items:center;text-align:center"
    else:
        pos = f"left:{L['x']*W}px;top:{L['y']*H}px;align-items:flex-start"
    lh = 1.25 if L.get('stack') else 1
    stroke = max(0.0, 0.9 - fs / 120)   # 작은 크기에서 획을 조금 두껍게
    return f'''<div class="logo {color}" style="{pos}">
  <div class="ko" style="font-size:{fs}px;line-height:{lh};-webkit-text-stroke:{stroke:.2f}px currentColor">{ko}</div>
  <div class="jp" style="font-size:{fs*0.30}px;margin-top:{fs*0.34}px;padding-left:{0 if L['align']=='center' else fs*0.06}px">{jp}</div>
</div>'''

def render_html(body, W, H, out, transparent=False, bg=None):
    page = os.path.join(HERE, 'web', '_page.html')
    bgcss = f"background:url('file://{bg}') center/100% 100%;" if bg else 'background:transparent;'
    open(page, 'w').write(f'''<!doctype html><html><head><meta charset="utf-8"><link rel="stylesheet" href="base.css">
<style>body{{width:{W}px;height:{H}px;position:relative;{bgcss}}}</style></head><body>{body}</body></html>''')
    subprocess.run(['node', os.path.join(HERE, 'render.js'), page, str(W), str(H), out] + (['t'] if transparent else []), check=True, capture_output=True)
    os.remove(page)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('outdir'); ap.add_argument('--lang', default='ko'); ap.add_argument('--bg'); ap.add_argument('--only')
    a = ap.parse_args(); os.makedirs(a.outdir, exist_ok=True)
    tmp = '/tmp/_capsule'; os.makedirs(tmp, exist_ok=True)
    for name, (W, H, hor, sun, clear, L, color) in ASSETS.items():
        if a.only and name not in a.only.split(','): continue
        S = 2 if W < 2000 else 1
        img = keyart.render(W * S, H * S, seed=7, horizon=hor, sun=sun, bg=a.bg, clear=clear,
                            density=CY.get(name, (0.5, 1.0))[1], cy=CY.get(name, (0.5, 1.0))[0], hill=HILL.get(name, 0.78))
        bgp = f'{tmp}/{name}_bg.png'; cv2.imwrite(bgp, (img[..., ::-1] * 255 + .5).astype(np.uint8))
        out = os.path.join(a.outdir, f'{name}_{a.lang}.png' if L else f'{name}.png')
        if L:
            big = f'{tmp}/{name}_big.png'
            render_html(logo_html(a.lang, L, W * S, H * S, color), W * S, H * S, big, bg=bgp)
            im = cv2.imread(big)
        else:
            im = cv2.imread(bgp)
        im = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA)
        cv2.imwrite(out, im); print('WROTE', out)
    # 라이브러리 로고(투명, 1280x720) — 흰 글씨(히어로 그림 위에 얹힘)
    if not a.only or 'library_logo' in a.only:
        W, H = 1280, 720
        L = dict(x=0.5, y=0.30, ko=0.105, align='center')
        out = os.path.join(a.outdir, f'library_logo_{a.lang}.png')
        render_html(logo_html(a.lang, L, W, H, 'white'), W, H, out, transparent=True)
        print('WROTE', out)

if __name__ == '__main__':
    main()
