# 간판·세로 간판·문패·벽보 그림 판(아틀라스) 찍어내기. 가게 이름은 지어낸 것(실존 상표 없음).
#   python3 tools/style/bake_signs.py   → assets/textures/gen/p_atlas_{signh,signv,plate,poster}_Color.png + atlas.json(칸 수)
# 글꼴: macOS 기본 히라기노(렌더한 그림만 씀; 글꼴 파일은 넣지 않음).
import os, json, math, random, unicodedata, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/gen")
FONTS = {unicodedata.normalize("NFC", os.path.basename(f)): f for f in glob.glob("/System/Library/Fonts/*.ttc")}
def font(name, size): return ImageFont.truetype(FONTS[name], size)
GOTH = ["ヒラギノ角ゴシック W6.ttc", "ヒラギノ角ゴシック W8.ttc", "ヒラギノ角ゴシック W4.ttc", "ヒラギノ丸ゴ ProN W4.ttc"]
MIN = "ヒラギノ明朝 ProN.ttc"
r = random.Random(5)

FAM = ["田中", "山本", "松尾", "大石", "中村", "森下", "西川", "小林", "藤井", "岡田", "石原", "坂口", "吉野", "丸山", "高橋", "井上",
       "川辺", "坂上", "宮下", "竹内", "原田", "野口", "平野", "上田", "福田", "杉本", "今井", "久保", "村上"]
KIND = ["商店", "酒店", "米穀店", "理容", "美容室", "クリーニング", "精肉店", "鮮魚店", "青果", "薬局", "電器", "金物店", "書店", "文具店",
        "喫茶", "食堂", "そば処", "寿司", "時計店", "自転車店", "畳店", "建具店", "呉服店", "洋品店", "たばこ", "菓子舗", "豆腐店",
        "茶舗", "印房", "燃料店", "ガラス店", "表具店", "模型店", "手芸店", "パン工房", "珈琲店", "スナック", "居酒屋", "うどん", "整骨院"]
SHORT = ["まるや", "ひかり", "あさひ", "やまと", "すずらん", "みどり", "さくら", "こだま", "かもめ", "つばめ", "ほたる", "はなみ", "きらく", "まつば"]
SCHEME = [((0.92, 0.90, 0.84), (0.12, 0.12, 0.14)), ((0.15, 0.25, 0.48), (0.95, 0.95, 0.92)), ((0.62, 0.12, 0.10), (0.97, 0.95, 0.88)),
          ((0.96, 0.82, 0.25), (0.15, 0.12, 0.10)), ((0.18, 0.40, 0.25), (0.96, 0.95, 0.88)), ((0.97, 0.97, 0.95), (0.70, 0.12, 0.10)),
          ((0.25, 0.22, 0.20), (0.92, 0.86, 0.62)), ((0.85, 0.55, 0.25), (0.12, 0.10, 0.08)), ((0.90, 0.92, 0.95), (0.12, 0.25, 0.55))]


def c255(c): return tuple(int(x * 255) for x in c)


def age(im, amt):
    """바램·때·녹물: 채도 낮춤 + 위에서 흐른 얼룩 + 가장자리 어둡게."""
    a = np.asarray(im).astype(np.float32) / 255
    g = a.mean(-1, keepdims=True); a = a * (1 - amt * 0.45) + g * amt * 0.45
    a = a * (1 - amt * 0.12) + np.array([0.75, 0.68, 0.55]) * amt * 0.12
    H, W = a.shape[:2]
    st = np.random.default_rng(r.randint(0, 9999)).random(W)
    st = np.convolve(st, np.ones(9) / 9, "same")
    yy = np.linspace(0, 1, H)[:, None]
    streak = np.clip((st[None, :] - 0.55) * 3, 0, 1) * (1 - yy) * amt
    a = a * (1 - 0.35 * streak[..., None])
    ex = np.minimum(np.linspace(0, 1, W)[None, :], np.linspace(1, 0, W)[None, :]); ey = np.minimum(yy, 1 - yy)
    edge = np.clip(np.minimum(ex * W, ey * H) / 10, 0, 1)
    a = a * (0.7 + 0.3 * edge[..., None])
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def fit_text(d, txt, box, fnt_name, color, vertical=False):
    x0, y0, x1, y1 = box; W, H = x1 - x0, y1 - y0
    if vertical:
        n = len(txt); s = int(min(W * 0.8, H * 0.9 / max(n, 1)))
        f = font(fnt_name, max(s, 8))
        for i, ch in enumerate(txt):
            bb = d.textbbox((0, 0), ch, font=f)
            d.text((x0 + (W - (bb[2] - bb[0])) / 2 - bb[0], y0 + (H - s * n) / 2 + i * s - bb[1] * 0.5), ch, font=f, fill=c255(color))
        return
    s = int(H * 0.8)
    while s > 8:
        f = font(fnt_name, s); bb = d.textbbox((0, 0), txt, font=f)
        if bb[2] - bb[0] <= W * 0.92: break
        s -= 2
    d.text((x0 + (W - (bb[2] - bb[0])) / 2 - bb[0], y0 + (H - (bb[3] - bb[1])) / 2 - bb[1]), txt, font=f, fill=c255(color))


def shop_name():
    t = r.random()
    if t < 0.45: return r.choice(FAM) + r.choice(KIND)
    if t < 0.75: return r.choice(SHORT) + r.choice(KIND)
    return r.choice(KIND) + " " + r.choice(SHORT)


def sign_h(w, h):
    bg, fg = r.choice(SCHEME)
    im = Image.new("RGB", (w, h), c255(bg)); d = ImageDraw.Draw(im)
    if r.random() < 0.5: d.rectangle([4, 4, w - 5, h - 5], outline=c255(fg), width=3)
    name = shop_name()
    if r.random() < 0.35:   # 작은 윗줄(업종·전화)
        fit_text(d, "TEL (0%d) %d-%04d" % (r.randint(2, 9), r.randint(10, 99), r.randint(0, 9999)), (w * 0.55, h * 0.72, w * 0.98, h * 0.97), GOTH[2], fg)
        fit_text(d, name, (8, 6, w - 8, h * 0.74), r.choice(GOTH + [MIN]), fg)
    else:
        fit_text(d, name, (8, 6, w - 8, h - 6), r.choice(GOTH + [MIN]), fg)
    return age(im, r.uniform(0.1, 0.9))


def sign_v(w, h):
    bg, fg = r.choice(SCHEME)
    im = Image.new("RGB", (w, h), c255(bg)); d = ImageDraw.Draw(im)
    nm = (r.choice(FAM) if r.random() < 0.5 else r.choice(SHORT)) + r.choice(["", ""] + [k for k in KIND if len(k) <= 3])
    fit_text(d, nm[:6], (4, 8, w - 4, h - 8), r.choice(GOTH + [MIN]), fg, vertical=True)
    return age(im, r.uniform(0.1, 0.9))


def plate(w, h):   # 문패: 나무·돌·흰 사기
    kind = r.choice(["wood", "wood", "stone", "white"])
    bg = {"wood": (0.55, 0.40, 0.26), "stone": (0.52, 0.52, 0.50), "white": (0.93, 0.92, 0.88)}[kind]
    fg = (0.08, 0.07, 0.06) if kind != "stone" else (0.92, 0.92, 0.9)
    im = Image.new("RGB", (w, h), c255(bg)); d = ImageDraw.Draw(im)
    if kind == "wood":
        a = np.asarray(im).astype(np.float32)
        a *= (0.85 + 0.15 * np.sin(np.linspace(0, 40, h))[:, None, None] * np.random.default_rng(r.randint(0, 99)).uniform(0.5, 1, (1, w, 1)))
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    fit_text(d, r.choice(FAM), (6, 4, w - 6, h - 4), MIN if r.random() < 0.6 else GOTH[0], fg)
    return age(im, r.uniform(0.2, 0.8))


POST = ["交通安全", "防犯パトロール", "火の用心", "ゴミは朝8時まで", "夏祭り", "盆踊り大会", "献血のお願い", "地区清掃", "迷い猫",
        "犬のフン禁止", "空き地 管理地", "貸家あり", "秋祭り", "子ども会", "回覧板", "落石注意", "駐車禁止", "自転車置場", "消火器"]
def poster(w, h):
    bg = r.choice([(0.95, 0.94, 0.88), (0.98, 0.92, 0.55), (0.80, 0.90, 0.95), (0.95, 0.80, 0.80), (0.92, 0.95, 0.85)])
    fg = r.choice([(0.7, 0.1, 0.1), (0.1, 0.15, 0.4), (0.1, 0.1, 0.1)])
    im = Image.new("RGB", (w, h), c255(bg)); d = ImageDraw.Draw(im)
    t = r.choice(POST)
    fit_text(d, t, (10, h * 0.06, w - 10, h * 0.3), GOTH[1], fg)
    for i in range(r.randint(2, 4)):   # 그림 자리(도형) + 작은 줄글 흉내
        x, y = r.uniform(20, w - 80), r.uniform(h * 0.35, h * 0.7); s = r.uniform(30, 90)
        col = c255(r.choice([fg, (0.2, 0.5, 0.3), (0.9, 0.6, 0.1), (0.3, 0.4, 0.7)]))
        (d.ellipse if r.random() < 0.5 else d.rectangle)([x, y, x + s, y + s * r.uniform(0.6, 1.2)], fill=col)
    for i in range(5):
        y = h * 0.76 + i * h * 0.04; d.rectangle([20, y, 20 + r.uniform(0.4, 0.85) * (w - 40), y + h * 0.015], fill=c255((0.35, 0.35, 0.35)))
    im = im.rotate(r.uniform(-1.5, 1.5), fillcolor=c255(bg))
    return age(im, r.uniform(0.2, 1.0))


def atlas(name, cw, ch, cols, rows, fn):
    A = Image.new("RGB", (cw * cols, ch * rows))
    for j in range(rows):
        for i in range(cols):
            A.paste(fn(cw, ch), (i * cw, j * ch))
    A.save(f"{OUT}/p_atlas_{name}_Color.png"); print(name, cols * rows)
    return dict(cols=cols, rows=rows)


if __name__ == "__main__":
    meta = {"signh": atlas("signh", 512, 128, 4, 16, sign_h), "signv": atlas("signv", 128, 512, 16, 4, sign_v),
            "plate": atlas("plate", 256, 96, 8, 21, plate), "poster": atlas("poster", 256, 362, 8, 5, poster)}
    json.dump(meta, open(f"{OUT}/atlas.json", "w"))
