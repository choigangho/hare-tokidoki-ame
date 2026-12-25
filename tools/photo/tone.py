"""원본 | 전 | 후 를 붙이고, 후 그림에서 원본보다 밝거나 어둡거나 색이 다른 곳을 숫자와 상자로 짚는다.

    python3 tools/photo/tone.py --photos 원본폴더 --after 후폴더 [--before 전폴더 ...] --out 결과폴더

원본은 N077_h135_p+00.jpg, 게임은 N077_h135_a_clear_13.jpg 이름으로 짝짓는다(h 뒤는 원본의 방위).
원본은 날씨와 시각과 노출이 제각각이라 그대로 빼지 않는다. 사진 전체의 밝기와 색 차이를 먼저 맞춘 뒤, 한 장 안에서
어느 자리가 둘레에 견줘 더 밝고 어두운지를 본다. 그래서 '온통 어둡다'는 것은 짚지 못하고 참고 값으로만 적는다.
햇빛과 그늘의 자리, 차와 사람은 도구가 가리지 못한다. 짚은 곳은 고칠 목록이 아니라 눈으로 볼 차례다.
결과에는 원본 사진이 들어가니 저장소, PR, 촬영하는 컴퓨터에 올리지 않는다.
"""
import argparse
import csv
from pathlib import Path
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SIZE = 640
STEP = 16                 # 견주는 칸의 간격. 한 칸은 이 두 배를 평균 낸다
SLACK = 1                 # 자리가 어긋난 만큼(칸 간격) 봐준다
FEET = .88                # 이 아래는 발밑 2.5 m 안쪽이라 원본이 뭉개져 있다
BRIGHT, HUE = .9, .035    # 짚는 문턱. 밝기는 두 배가 1, 색은 OKLab 거리
CELLS = 8                 # 이보다 작은 덩어리는 버린다
FONTS = ("/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc", "/System/Library/Fonts/AppleSDGothicNeo.ttc",
         "C:/Windows/Fonts/malgun.ttf")


def same(name):
    """같은 자리의 그림인가. 자리를 얼마나 믿는지 적은 글자(a, b, c)는 주문마다 달라 뺀다."""
    return re.sub(r"(_h\d{3})_[abc](?=[_.])", r"\1", name)


def font(size):
    for path in FONTS:
        if Path(path).is_file():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default(size)


def oklab(rgb):
    """0~1 직선 빛 → OKLab 의 a, b"""
    lms = np.cbrt(rgb @ np.array([[.4122, .2119, .0883], [.5363, .6807, .2817], [.0515, .1074, .6300]], np.float32))
    return lms @ np.array([[1.9780, .0259], [-2.4286, .7828], [.4506, -.8087]], np.float32)


def cells(picture):
    """STEP 간격으로 두 칸씩 겹쳐 평균 낸 값"""
    n = SIZE//STEP
    small = picture.reshape(n, STEP, n, STEP, -1).mean((1, 3))
    return (small[:-1, :-1]+small[1:, :-1]+small[:-1, 1:]+small[1:, 1:])/4


def measure(path):
    raw = np.asarray(Image.open(path).convert("RGB").resize((SIZE, SIZE), Image.BOX), np.float32)/255
    light = np.where(raw <= .04045, raw/12.92, ((raw+.055)/1.055)**2.4).astype(np.float32)
    mean = cells(light)
    y = mean @ np.array([.2126, .7152, .0722], np.float32)
    # 하얗게 날아간 자리는 원래 밝기를 알 수 없다
    white = cells((raw.min(2, keepdims=True) > .9).astype(np.float32))[..., 0] > .4
    return np.log2(y+.004), oklab(mean), white


def sky(level, tint, white):
    """하늘. 푸르거나, 맨 위에서부터 밝게 이어진 곳. 한 칸 둘레까지 넓힌다."""
    h, w = level.shape
    blue = (tint[..., 1] < -.035) & (level > -2.) & (np.arange(h)[:, None] < h*.55)
    pale = blue | white | (level > -1.) & (tint[..., 1] < .01)
    line = [(0, x) for x in range(w) if pale[0, x]]
    seen = set(line)
    for y, x in line:
        for near in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
            if near not in seen and 0 <= near[0] < h*.6 and 0 <= near[1] < w and pale[near]:
                seen.add(near)
                line.append(near)
    for y, x in seen:
        blue[y, x] = True
    wide = np.pad(blue, 1)
    return wide[1:-1, 1:-1] | wide[2:, 1:-1] | wide[:-2, 1:-1] | wide[1:-1, 2:] | wide[1:-1, :-2]


def beyond(game, photo):
    """사진의 둘레 칸들이 가진 값의 폭을 벗어난 만큼. 자리가 조금 어긋난 것은 0 이 된다."""
    n = SLACK
    pad = np.pad(photo, n, mode="edge")
    h, w = photo.shape
    near = np.stack([pad[i:i+h, j:j+w] for i in range(2*n+1) for j in range(2*n+1)])
    return np.maximum(game-near.max(0), 0)+np.minimum(game-near.min(0), 0)


def lumps(mask):
    """이어진 칸끼리 묶는다."""
    left = {tuple(p) for p in np.argwhere(mask)}
    out = []
    while left:
        line = [left.pop()]
        for y, x in line:
            for near in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
                if near in left:
                    left.remove(near)
                    line.append(near)
        out.append(line)
    return [np.array(part) for part in out if len(part) >= CELLS]


def place(part, n):
    y, x = (part.mean(0)+.5)/n
    return f"{'왼쪽' if x < .36 else '오른쪽' if x > .64 else '가운데'} {'위' if y < .36 else '아래' if y > .64 else '중간'}"


def tint_name(shift):
    a, b = shift
    if abs(b) >= abs(a):
        return "더 누럼" if b > 0 else "더 푸름"
    return "더 붉음" if a > 0 else "더 풀빛"


def compare(photo, game, hide=()):
    """사진과 게임 그림 한 쌍. 짚은 곳의 목록과 전체 값을 돌려준다. hide 는 보지 않을 네모(0~1)."""
    lp, tp, white = photo
    lg, tg, glare = game
    skip = white | sky(lp, tp, white) | sky(lg, tg, glare)
    for x0, y0, x1, y1 in hide:
        n = len(skip)
        skip[int(y0*n):int(np.ceil(y1*n)), int(x0*n):int(np.ceil(x1*n))] = True
    skip[int(FEET*len(skip)):] = True
    good = ~skip
    if good.mean() < .15:
        return None
    gain = float(np.median((lg-lp)[good]))
    cast = np.median((tg-tp)[good], 0)
    dark = beyond(lg-gain, lp)
    dark[skip] = 0
    hue = np.stack([beyond(tg[..., i]-cast[i], tp[..., i]) for i in (0, 1)], -1)
    hue[skip] = 0
    # 아주 어두운 칸의 색은 믿을 수 없다
    hue[np.minimum(lp, lg-gain) < -6] = 0
    found = []
    for kind, mask in (("밝음", dark > BRIGHT), ("어두움", dark < -BRIGHT), ("색", np.hypot(*hue.transpose(2, 0, 1)) > HUE)):
        for part in lumps(mask):
            at = tuple(part.T)
            found.append({"kind": kind, "part": part, "stops": float(np.median((lg-gain-lp)[at])),
                          "hue": np.median(hue[at], 0), "weight": float(np.abs(dark[at]).sum() if kind != "색" else np.hypot(*hue[at].T).sum()/HUE*BRIGHT)})
    found.sort(key=lambda f: -f["weight"])
    spread = [float(np.subtract(*np.percentile(v[good], (90, 10)))) for v in (lp, lg)]
    return {"found": found, "stops": lg-gain-lp, "gain": gain, "cast": cast, "spread": spread,
            "score": float(np.minimum(np.abs(dark[good]), 3).mean()), "hue": float(np.hypot(*hue[good].T).mean())}


def words(f, n):
    where = place(f["part"], n)
    if f["kind"] == "색":
        return f"{where}: 색이 {tint_name(f['hue'])}({np.hypot(*f['hue'])*100:.0f})"
    text = f"{where}: 원본보다 {2**abs(f['stops']):.1f}배 {f['kind']}"
    if "was" in f:
        text += f"(전 {2**abs(f['was']):.1f}배 {'밝음' if f['was'] > 0 else '어두움'})"
    return text


COLOR = {"밝음": (255, 70, 50), "어두움": (60, 130, 255), "색": (240, 190, 0)}


def draw(row, result, size, dest, title):
    top = 34
    sheet = Image.new("RGB", (len(row)*(size+12)-12, size+top), "white")
    pen = ImageDraw.Draw(sheet)
    for i, (label, path) in enumerate(row):
        sheet.paste(Image.open(path).convert("RGB").resize((size, size), Image.LANCZOS), (i*(size+12), top))
        pen.text((i*(size+12)+4, 5), f"{label}  {title if i == 0 else ''}", (20, 20, 20), font(20))
    if result:
        ratio = size/SIZE
        for number, f in enumerate(result["found"], 1):
            (y0, x0), (y1, x1) = f["part"].min(0)*STEP*ratio, (f["part"].max(0)+2)*STEP*ratio
            for i in {0, len(row)-1}:
                left = i*(size+12)
                pen.rectangle((left+x0, top+y0, left+x1, top+y1), outline=COLOR[f["kind"]], width=3)
                pen.rectangle((left+x0, top+y0, left+x0+22, top+y0+24), fill=COLOR[f["kind"]])
                pen.text((left+x0+5, top+y0), str(number), "white", font(20))
    sheet.save(dest, quality=88)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--photos", type=Path, required=True)
    parser.add_argument("--after", type=Path, required=True)
    parser.add_argument("--before", type=Path, nargs="*", default=[], help="뒤에 적은 폴더가 더 새것")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--hide", type=Path, help="사진 속 차나 사람처럼 보지 않을 네모. 줄: N297_h090 .65 .5 1 1")
    parser.add_argument("--size", type=int, default=800)
    parser.add_argument("--most", type=int, default=5, help="한 장에서 짚을 수")
    options = parser.parse_args()
    photos = {p.name: p for p in sorted(options.photos.rglob("N*_h*_p+00.jpg"))}
    old = {same(p.name): p for folder in options.before for p in sorted(folder.rglob("*.jpg"))}
    hide = {}
    for line in options.hide.read_text(encoding="utf-8").splitlines() if options.hide else []:
        name, *box = line.partition("#")[0].split() or [""]
        if len(box) == 4:
            hide.setdefault(name, []).append(tuple(map(float, box)))
    options.out.mkdir(parents=True, exist_ok=True)
    table = []
    n = SIZE//STEP-1
    for new in sorted(options.after.rglob("*.jpg")):
        named = re.match(r"(N\d{3})_h(\d{3})_.*?([a-z]+)_\d+$", new.stem)
        photo = photos.get(f"{named[1]}_h{named[2]}_p+00.jpg") if named else None
        before = old.get(same(new.name))
        row = [(label, p) for label, p in (("원본", photo), ("전", before), ("후", new)) if p]
        result = was = None
        if photo:
            real = measure(photo)
            # 맑은 날에 찍은 원본이라 비와 해 질 녘의 그림은 붙이기만 한다
            if named[3] == "clear":
                boxes = hide.get(new.stem[:9], ())
                result = compare(real, measure(new), boxes)
                was = compare(real, measure(before), boxes) if before else None
        if result:
            result["found"] = result["found"][:options.most]
            for f in result["found"] if was else []:
                f["was"] = float(np.median(was["stops"][tuple(f["part"].T)]))
        draw(row, result, options.size, options.out/new.name, new.stem)
        said = [words(f, n) for f in result["found"]] if result else []
        table.append({"이름": new.stem, "밝기차": f"{result['score']:.2f}" if result else "",
                      "전밝기차": f"{was['score']:.2f}" if was else "", "색차": f"{result['hue']*100:.1f}" if result else "",
                      "전색차": f"{was['hue']*100:.1f}" if was else "",
                      "전체밝기": f"{2**result['gain']:.2f}배" if result else "",
                      "명암폭": f"{result['spread'][1]/result['spread'][0]:.2f}" if result else "",
                      "볼곳": " / ".join(f"{i} {t}" for i, t in enumerate(said, 1)) if result else "원본 없음" if not photo else "붙이기만 함"})
    if not table:
        sys.exit("후 폴더에 그림이 없음")
    table.sort(key=lambda r: -float(r["밝기차"] or -1))
    with (options.out/"견줌.csv").open("w", encoding="utf-8-sig", newline="") as file:
        writer = csv.DictWriter(file, table[0].keys())
        writer.writeheader()
        writer.writerows(table)
    for r in table:
        print(f"{r['이름']}  밝기차 {r['전밝기차'] or '-'}→{r['밝기차'] or '-'}  색차 {r['전색차'] or '-'}→{r['색차'] or '-'}  명암폭 {r['명암폭'] or '-'}\n    {r['볼곳']}")


if __name__ == "__main__":
    main()
