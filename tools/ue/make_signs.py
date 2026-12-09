"""간판 글씨 그림: make_meshes.py 가 적은 간판 판 자리(ue/Asagiri/Import/signs.json)마다 지어낸 가게 이름을 PNG 로.
실존 상표·로고 없음(朝霧 = 게임 속 마을, 이름은 스토리 문서의 지어낸 가게).

    python3 tools/ue/make_signs.py      # → ue/Asagiri/Import/signs/*.png + signs_plan.json
    python3 tools/ue/uemcp.py py tools/ue/live/signs.py
"""
import json, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
IMP = os.path.join(ROOT, "ue/Asagiri/Import")
FONT_M = "/System/Library/Fonts/ヒラギノ明朝 ProN.ttc"
FONT_G = "/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc"
if not os.path.exists(FONT_G): FONT_G = "/System/Library/Fonts/ヒラギノ角ゴシック W3.ttc"
# 건물 → (큰 글, 작은 글, 바탕, 글색, 글꼴)
NAMES = {
    "T7": ("霧屋", "地下珈琲・中古カメラ", (34, 40, 38), (226, 214, 186), FONT_M),
    "T8": ("喫茶 夕凪", "COFFEE & LIGHT MEAL", (238, 232, 218), (120, 52, 38), FONT_M),
    "T10": ("甘味処 参道茶屋", "氷・あんみつ・お茶", (92, 30, 26), (240, 228, 205), FONT_M),
    "T4": ("古書と珈琲 二階", "BOOKS · COFFEE 2F", (32, 48, 70), (232, 226, 210), FONT_M),
    "STATION": ("朝霧駅", "ASAGIRI STATION", (240, 242, 244), (28, 60, 110), FONT_G),
}


def render(name, sub, bg, fg, font, w_m, h_m):
    H = 160; W = max(320, int(H * w_m / h_m)); W = min(W, 2400)
    im = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(im)
    d.rectangle([6, 6, W - 7, H - 7], outline=tuple(int(c * 0.75 + b * 0.25) for c, b in zip(fg, bg)), width=4)
    f = ImageFont.truetype(font, 92); fs = ImageFont.truetype(font, 34)
    tw = d.textlength(name, font=f); sw = d.textlength(sub, font=fs)
    if tw + sw + 60 < W - 40:                                   # 가로로 길면 이름 + 작은 글 나란히
        x = (W - tw - sw - 60) / 2
        d.text((x, H / 2), name, font=f, fill=fg, anchor="lm")
        d.text((x + tw + 60, H / 2 + 8), sub, font=fs, fill=fg, anchor="lm")
    else:
        sc = min(1.0, (W - 40) / max(tw, 1)); f = ImageFont.truetype(font, int(92 * sc))
        d.text((W / 2, H / 2), name, font=f, fill=fg, anchor="mm")
    # 낡은 느낌: 아래쪽 빗물 자국 + 살짝 흐림
    ov = Image.new("L", (W, H), 0); od = ImageDraw.Draw(ov)
    import random; rnd = random.Random(name)
    for _ in range(W // 18):
        x = rnd.randint(0, W); od.line([(x, H * rnd.uniform(0.4, 0.8)), (x + rnd.randint(-3, 3), H)], fill=rnd.randint(20, 60), width=rnd.randint(2, 6))
    dirt = Image.new("RGB", (W, H), (60, 55, 48))
    im = Image.composite(dirt, im, ov.filter(ImageFilter.GaussianBlur(2)))
    return im


signs = json.load(open(os.path.join(IMP, "signs.json")))
os.makedirs(os.path.join(IMP, "signs"), exist_ok=True)
plan, seen = [], {}
for s in signs:
    if s["bld"] not in NAMES: continue
    k = seen.get(s["bld"], 0); seen[s["bld"]] = k + 1
    nm = "T_Sign_%s_%d" % (s["bld"], k)
    im = render(*NAMES[s["bld"]], s["w"], s["h"])
    im.save(os.path.join(IMP, "signs", nm + ".png"))
    plan.append(dict(s, tex=nm))
    print(nm, im.size)
json.dump(plan, open(os.path.join(IMP, "signs_plan.json"), "w"), ensure_ascii=False, indent=1)
