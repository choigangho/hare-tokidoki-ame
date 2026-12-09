#!/usr/bin/env python3
"""사진부 필름 카메라(플레이어 손 · 1인칭) — 1970년대풍 수동 35 mm 일안 반사식(SLR), 노출계 없음.

시오리가 쓰던 낡은 학교 비품: 검은 칠이 모서리마다 벗겨져 놋쇠가 비침, 인조 가죽 귀퉁이 들뜸, 뒷뚜껑 메모 꽂이에 필름 상자 귀퉁이.
상표·로고 없음(앞 이름판 자리는 비움). 숫자(셔터 속도·조리개·거리·카운터)만 새김.

블렌더 없이 numpy·PIL(tools/ue/props_lib.py)로 glb 를 씀. 결정적(같은 코드 → 같은 파일).
부품을 따로 내서 코드(AsaCameraRig)가 움직임:

  SM_Cam_Body        몸통 전부(움직이지 않는 것)                 원점 = 몸통 바닥 가운데
  SM_Cam_Lever       감기 레버(쉴 때 몸 가운데 쪽으로 누움)       원점 = 레버 축(셔터 버튼 가운데) — 감기 = z축 +135°
  SM_Cam_Button      셔터 버튼(나사 달린 은색 단추)               원점 = 축 — 누름 = z -1.2 mm
  SM_Cam_Counter     카운터 원판(S·0·2·4…36)                     원점 = 원판 축 — 한 컷 = z축 +9°
  SM_Cam_Rewind      되감기 손잡이 + 접힌 크랭크                   원점 = 축 — 필름 넣을 때 z +10 mm 뽑힘
  SM_Cam_Focus       초점 링(고무 돌기 + 거리 눈금)               원점 = 렌즈 축 위 마운트면 — 초점 = 렌즈 축(y) 회전
  SM_Cam_Door        뒷뚜껑(안쪽 압판·메모 꽂이)                  원점 = 경첩(되감기 쪽 끝) — 열기 = z축 +100°
  SM_Cam_Cartridge   필름 통(필름 넣는 장면에만)                   원점 = 통 바닥 가운데

좌표(m, props_lib 과 같음): x 오른쪽, y 뒤(+y = 눈 쪽, 렌즈는 -y), z 위. 언리얼에선 X=x, Y=-y → 렌즈가 언리얼 +Y.
부품 자리(몸통 기준, m)는 camera_parts.json 에 같이 씀.

    python3 tools/ui/camera/make_camera.py [출력 폴더=assets/camera_v10]
"""
import os, sys, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools", "ue"))
from props_lib import Prop  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "assets", "camera_v10")
FNT = os.path.join(ROOT, "ue", "Asagiri", "Content", "Fonts", "PretendardJP-Regular.otf")   # 저장소 안 글꼴(OFL) — 어느 기계든 같은 그림
FNTB = os.path.join(ROOT, "ue", "Asagiri", "Content", "Fonts", "PretendardJP-Medium.otf")
RNG = np.random.default_rng(1974)

# ───────────────────────── 치수(m) ─────────────────────────
BW, BD = 0.142, 0.034          # 몸통 폭·깊이
Y0, Y1 = -BD / 2, BD / 2       # 앞(-y)·뒤(+y)
ZB, ZL0, ZL1, ZT = 0.0, 0.010, 0.050, 0.062   # 바닥판 / 가죽 띠 / 윗판 어깨
LENS_Z = 0.034                  # 렌즈 축 높이
HUB = (-0.047, 0.002)           # 레버 축 = 셔터 버튼(x, y) — 찍는 사람 오른손 쪽(= -x: 뒤에서 보면 오른쪽)
DIAL = (-0.025, 0.001)           # 셔터 속도 다이얼
CNT = (-0.062, 0.011)           # 카운터 원판 축 = 창 가운데(작은 원판 전체가 둥근 창으로 보이고, 뒤쪽 ▲ 표시 밑 숫자가 지금 컷)            # 카운터 원판 축
CNT_WIN = (-0.062, 0.011)       # 카운터 창
REW = (0.047, 0.001)            # 되감기 축(찍는 사람 왼손 쪽)
HINGE = (0.066, Y1)             # 뒷뚜껑 경첩(되감기 쪽)
PRISM = dict(z0=ZT, z1=0.094, w0=0.062, w1=0.036, y0=(-0.020, 0.017), y1=(-0.010, 0.012))


def font(px, bold=False):
    return ImageFont.truetype(FNTB if bold else FNT, int(px))


# ───────────────────────── 그림(텍스처) ─────────────────────────
def noise(h, w, sig, seed):
    r = np.random.default_rng(seed).random((h, w)).astype(np.float32)
    im = Image.fromarray((r * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(sig))
    a = np.asarray(im, np.float32) / 255.0
    return (a - a.min()) / max(1e-6, a.max() - a.min())


def tex_leather(n=512):
    """인조 가죽(작은 자갈 무늬) — 볼록한 알갱이는 밝게, 사이 홈은 어둡게. 타일."""
    rng = np.random.default_rng(7)
    a = np.zeros((n, n), np.float32)
    pts = rng.random((2600, 2)) * n
    yy, xx = np.mgrid[0:n, 0:n]
    # 보로노이 비슷하게: 가까운 점까지 거리(타일되게 이웃 복제)
    d = np.full((n, n), 1e9, np.float32)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            P = pts + (ox, oy)
            m = (P[:, 0] > -12) & (P[:, 0] < n + 12) & (P[:, 1] > -12) & (P[:, 1] < n + 12)
            for px, py in P[m]:
                x0, x1, y0, y1 = int(max(0, px - 9)), int(min(n, px + 9)), int(max(0, py - 9)), int(min(n, py + 9))
                if x0 >= x1 or y0 >= y1: continue
                dd = np.hypot(xx[y0:y1, x0:x1] - px, yy[y0:y1, x0:x1] - py)
                d[y0:y1, x0:x1] = np.minimum(d[y0:y1, x0:x1], dd)
    bump = np.clip(1 - d / 6.0, 0, 1) ** 0.6
    a = 0.055 + 0.05 * bump + 0.015 * noise(n, n, 2, 3)
    # 손때(가운데 아래쪽이 더 반질하고 옅음)
    rgb = np.stack([a, a * 0.98, a * 0.95], -1)
    im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
    im.info["h"] = bump + 0.15 * noise(n, n, 1, 5)      # 알갱이 높이(노멀 맵)
    return im


def worn(w, h, seed, base=(0.035, 0.035, 0.037), edge=0.10, amount=1.0, scratches=30, u_edges=None):
    """검은 칠 + 가장자리 놋쇠 비침. v=0(위)·v=1(아래) 가장자리(+ u_edges: 둘레에서 모서리 자리 0..1).
    진짜 낡은 카메라처럼 띄엄띄엄: 손이 닿는 모서리만 작게, 나머지는 칠 광택만 닳음."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dv = np.minimum(yy, h - 1 - yy) / h
    du = np.minimum(xx, w - 1 - xx) / w
    de = dv if u_edges is None else np.minimum(dv, np.min([np.abs(xx / w - u) for u in u_edges], 0) * w / h * 0.6)
    n1 = noise(h, w, 3, seed); n2 = noise(h, w, 12, seed + 1)
    wear = np.clip((edge - de) / edge, 0, 1) ** 2.2 * (0.15 + 1.1 * n2 ** 2) * amount
    wear = (wear + 0.2 * n1 * (wear > 0.05)) > 0.70
    rgb = np.zeros((h, w, 3), np.float32); rgb[:] = base
    rgb += (noise(h, w, 1.2, seed + 2)[..., None] - 0.5) * 0.012
    brass = np.array([0.42, 0.33, 0.20], np.float32) * (0.7 + 0.35 * n1[..., None])
    # 칠이 얇아진 곳(놋쇠 직전): 갈색빛 회색으로 한 겹
    thin = np.clip((edge * 1.6 - de) / (edge * 1.6), 0, 1) * n2 * amount
    rgb = rgb + thin[..., None] * np.array([0.05, 0.04, 0.03], np.float32)
    rgb = np.where(wear[..., None], brass, rgb)
    im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
    hm = Image.new("L", (w, h), 128)
    dr = ImageDraw.Draw(im); dh = ImageDraw.Draw(hm); rng = np.random.default_rng(seed + 9)
    for _ in range(scratches):   # 가는 긁힘(밝은 회색 + 살짝 파임)
        x, y = rng.random() * w, rng.random() * h; L = 8 + rng.random() * 40; a = rng.random() * math.pi
        seg = [(x, y), (x + L * math.cos(a), y + L * math.sin(a) * 0.3)]
        dr.line(seg, fill=(70, 68, 64), width=1); dh.line(seg, fill=96, width=1)
    # 높이: 칠 벗겨진 자리는 칠 두께만큼 낮음(가장자리가 또렷), 칠 면은 아주 잔 귤껍질
    hgt = np.asarray(hm, np.float32) / 255 - 0.5
    hgt += -0.9 * np.asarray(Image.fromarray((wear * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
    hgt += 0.08 * noise(h, w, 1.5, seed + 4)
    im.info["h"] = hgt
    # 거칠기(곱): 손이 닿아 닳은 칠은 반질(0.7), 드러난 놋쇠는 조금 거침(1.1)
    rm = 1.0 - 0.3 * np.clip(thin, 0, 1) + 0.1 * wear
    im.info["r"] = rm
    return im


def tex_top(n=1024):
    """윗판 윗면(위에서 본 몸통 사각형 전체에 한 장). 칠 벗겨짐은 바깥 테두리 + 레버가 쓸고 간 호."""
    W, H = n, int(n * BD / BW * 1.0 + 0.5) * 2
    im = worn(W, H, 11, edge=0.045, amount=0.8, scratches=60, u_edges=(0.0, 1.0))
    dr = ImageDraw.Draw(im)
    # 레버가 늘 지나는 자리: 흐릿한 호 모양 광택(칠 닳음)
    cx = (HUB[0] / BW + 0.5) * W; cy = (HUB[1] / BD + 0.5) * H
    for r in range(int(0.040 / BW * W), int(0.046 / BW * W)):
        dr.arc([cx - r, cy - r, cx + r, cy + r], 150, 290, fill=(52, 50, 47))
    return im


def tex_numbers_strip(labels, w=1024, h=64, color=(235, 232, 222), bg=(14, 14, 15), marks=None, size=30, colors=None, dot=None):
    """둘레 눈금 띠(lathe 의 u = 둘레). labels = [(u 0..1, 글자)]."""
    im = Image.new("RGB", (w, h), bg); dr = ImageDraw.Draw(im); f = font(size)
    for i, (u, t) in enumerate(labels):
        c = (colors[i] if colors else color)
        tw = dr.textlength(t, font=f)
        dr.text((u * w - tw / 2, h / 2 - size * 0.62), t, font=f, fill=c)
    for u in (marks or []):
        dr.line([(u * w, h * 0.80), (u * w, h)], fill=color, width=2)
    if dot is not None:
        dr.ellipse([dot * w - 4, h - 12, dot * w + 4, h - 4], fill=(225, 90, 50))
    return im


def tex_dial_top(labels, n=256, bg=(16, 16, 17), fg=(232, 230, 220), r0=0.66, size=22, red=()):
    """위를 보는 원판(다이얼·카운터): 글자를 둘레에 빙 둘러 새김. labels = [(각도 도, 글자)]."""
    im = Image.new("RGB", (n, n), bg); dr = ImageDraw.Draw(im); f = font(size)
    c = n / 2
    dr.ellipse([c - n * 0.47, c - n * 0.47, c + n * 0.47, c + n * 0.47], outline=(60, 60, 62), width=2)
    for a, t in labels:
        ang = math.radians(a)
        x, y = c + math.cos(ang) * c * r0, c - math.sin(ang) * c * r0
        tl = Image.new("RGBA", (size * 3, size * 2), (0, 0, 0, 0)); td = ImageDraw.Draw(tl)
        tw = td.textlength(t, font=f); td.text((size * 1.5 - tw / 2, size * 0.25), t, font=f, fill=(225, 90, 50) if t in red else fg)
        tl = tl.rotate(a - 90, resample=Image.BICUBIC, expand=False)
        im.paste(tl, (int(x - size * 1.5), int(y - size)), tl)
    return im


def tex_knurl(w=256, h=32, light=(90, 90, 92), dark=(18, 18, 19), n=64):
    im = Image.new("RGB", (w, h), dark); dr = ImageDraw.Draw(im)
    for k in range(n):
        x = (k + 0.5) * w / n; dr.line([(x, 0), (x, h)], fill=light, width=max(1, w // n // 2))
    return im


def tex_cartridge(w=512, h=256):
    """필름 통 둘레 그림: 지어낸 무늬(상표 없음) — 노랑·초록 띠 + 「400」「36」."""
    im = Image.new("RGB", (w, h), (232, 196, 52)); dr = ImageDraw.Draw(im)
    dr.rectangle([0, h * 0.62, w, h], fill=(36, 92, 64))
    dr.rectangle([0, h * 0.58, w, h * 0.62], fill=(240, 240, 232))
    f = font(70, True)
    for x in (40, 300):
        dr.text((x, 40), "400", font=f, fill=(30, 30, 30))
    dr.text((175, h * 0.66), "36", font=font(54, True), fill=(240, 240, 232))
    return im


def tex_memo(w=256, h=160):
    """뒷뚜껑 메모 꽂이: 필름 상자 귀퉁이를 찢어 꽂아 둠(시오리 버릇) — 지어낸 무늬."""
    im = Image.new("RGB", (w, h), (226, 190, 48)); dr = ImageDraw.Draw(im)
    dr.rectangle([0, h * 0.55, w, h], fill=(38, 94, 66))
    dr.text((18, 14), "400", font=font(64, True), fill=(28, 28, 28))
    dr.text((150, 34), "36", font=font(40, True), fill=(28, 28, 28))
    dr.text((18, h * 0.62), "COLOR NEGATIVE", font=font(20, True), fill=(235, 235, 228))
    # 찢긴 가장자리
    a = np.asarray(im).copy(); rng = np.random.default_rng(4)
    edge = (np.cumsum(rng.normal(0, 1.5, h)) % 9 + 3).astype(int)
    for y in range(h): a[y, w - edge[y]:] = (20, 20, 20)
    return Image.fromarray(a)


def tex_chamber(w=512, h=256):
    """필름실(뒷뚜껑 열면 보이는 몸통 뒷면): 가운데 셔터막(무광 검정 + 가는 결), 위아래 은색 레일, 오른쪽 감는 축 홈."""
    im = Image.new("RGB", (w, h), (10, 10, 11)); dr = ImageDraw.Draw(im)
    x0, x1 = int(w * 0.25), int(w * 0.73)
    dr.rectangle([x0, int(h * 0.22), x1, int(h * 0.78)], fill=(24, 24, 26))
    for y in range(int(h * 0.22), int(h * 0.78), 3):
        dr.line([(x0, y), (x1, y)], fill=(30, 30, 33))
    for yy in (0.13, 0.17, 0.83, 0.87):
        dr.rectangle([int(w * 0.18), int(h * yy) - 2, int(w * 0.80), int(h * yy) + 2], fill=(150, 150, 148))
    for k in range(8):   # 스프로킷 이
        y = int(h * (0.25 + k * 0.07)); dr.rectangle([int(w * 0.80), y, int(w * 0.83), y + 6], fill=(120, 120, 118))
    dr.ellipse([int(w * 0.84), int(h * 0.2), int(w * 0.98), int(h * 0.8)], fill=(40, 40, 42))
    dr.ellipse([int(w * 0.02), int(h * 0.2), int(w * 0.16), int(h * 0.8)], fill=(18, 18, 20))
    return im



# ───────────────────────── 노멀·거칠기 맵(glb 에 덧붙임) ─────────────────────────
NMAP, RMAP = {}, {}      # 재질 이름 → (노멀 그림, 세기) / 거칠기 그림(G 채널 = 곱)


def h2n(hgt, strength):
    """높이(타일) → 접선 공간 노멀(glTF: +X 오른쪽, +Y 위 = 그림 위쪽)."""
    dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * 0.5 * strength
    dup = (np.roll(hgt, 1, 0) - np.roll(hgt, -1, 0)) * 0.5 * strength
    n = np.stack([-dx, -dup, np.ones_like(hgt)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8))


def reg_maps(name, tex, strength, scale=1.0):
    """tex.info 에 있는 높이·거칠기로 그 재질 맵을 등록(한 번만)."""
    if name in NMAP or tex is None: return
    if "h" in tex.info: NMAP[name] = (h2n(tex.info["h"], strength), scale)
    if "r" in tex.info:
        r = np.clip(tex.info["r"], 0, 1); g = (r * 255 + 0.5).astype(np.uint8)
        RMAP[name] = Image.fromarray(np.stack([np.full_like(g, 255), g, np.zeros_like(g)], -1))


def add_maps(path):
    """props_lib 이 쓴 glb 에 normalTexture·metallicRoughnessTexture 를 덧붙임(props_lib 은 소품 스레드 것이라 안 고침)."""
    import io, struct
    raw = open(path, "rb").read()
    jl = struct.unpack_from("<I", raw, 12)[0]; J = json.loads(raw[20:20 + jl]); bin_ = bytearray(raw[20 + jl + 8:])
    hit = [m for m in J.get("materials", []) if m["name"] in NMAP or m["name"] in RMAP]
    if not hit: return
    J.setdefault("images", []); J.setdefault("textures", [])
    J.setdefault("samplers", [dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)])

    def push(img, nm):
        b = io.BytesIO(); img.save(b, "PNG"); d = b.getvalue()
        while len(bin_) % 4: bin_.append(0)
        J["bufferViews"].append(dict(buffer=0, byteOffset=len(bin_), byteLength=len(d))); bin_.extend(d)
        J["images"].append(dict(bufferView=len(J["bufferViews"]) - 1, mimeType="image/png", name=nm))
        J["textures"].append(dict(source=len(J["images"]) - 1, sampler=0)); return len(J["textures"]) - 1
    for m in hit:
        if m["name"] in NMAP:
            img, sc = NMAP[m["name"]]; m["normalTexture"] = dict(index=push(img, m["name"] + "_N"), scale=sc)
        if m["name"] in RMAP:
            m["pbrMetallicRoughness"]["metallicRoughnessTexture"] = dict(index=push(RMAP[m["name"]], m["name"] + "_R"))
    while len(bin_) % 4: bin_.append(0)
    J["buffers"][0]["byteLength"] = len(bin_)
    js = json.dumps(J, ensure_ascii=False).encode("utf8"); js += b" " * ((-len(js)) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(bin_), 0x004E4942)); f.write(bytes(bin_))


def tex_brushed(w=512, h=512, seed=21):
    """헤어라인(가는 가로 결) — 은색 쇠 노멀용 높이만."""
    rng = np.random.default_rng(seed)
    a = rng.normal(0, 1, (h, 1)).astype(np.float32) * np.ones((1, w), np.float32)
    a += 0.3 * rng.normal(0, 1, (h, w)).astype(np.float32)
    im = Image.new("RGB", (8, 8), (255, 255, 255)); im.info["h"] = np.asarray(Image.fromarray(((a - a.min()) / (np.ptp(a) + 1e-6) * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1)), np.float32) / 255
    return im


def tex_ring_text(text, n=1024, r_txt=0.89, size=34, seed=3):
    """렌즈 앞 이름 고리(평면 원판 UV): 가운데는 렌즈 속(검정 + 안쪽 알 테 + 육각 조리개), 바깥 띠에 새긴 글자."""
    im = Image.new("RGB", (n, n), (8, 8, 9)); dr = ImageDraw.Draw(im); c = n / 2
    for k in range(60):                                            # 렌즈 속: 가운데로 갈수록 깊고 검게, 안쪽 알 테(호박색 반사)
        r = c * 0.78 * (1 - k / 60); v = int(6 + 10 * (k / 60) ** 3)
        dr.ellipse([c - r, c - r, c + r, c + r], fill=(v, v, v + 2))
    for r, col in ((0.62, (70, 52, 26)), (0.60, (24, 20, 14)), (0.45, (40, 46, 60))):
        rr = c * r; dr.ellipse([c - rr, c - rr, c + rr, c + rr], outline=col, width=3)
    hexr = c * 0.30; pts = [(c + hexr * math.cos(math.radians(30 + 60 * k)), c + hexr * math.sin(math.radians(30 + 60 * k))) for k in range(6)]
    dr.polygon(pts, fill=(4, 4, 5), outline=(46, 46, 50))
    rr = c * 0.80; dr.ellipse([c - rr, c - rr, c + rr, c + rr], outline=(120, 120, 118), width=2)     # 앞알 누름 고리
    f = font(size); ang = -150.0
    for ch in text:                                                # 글자를 원 따라 한 자씩(위쪽에서 시계 방향)
        if ch == " ": ang += 3.2; continue
        g = Image.new("L", (size * 2, size * 2), 0); ImageDraw.Draw(g).text((size * 0.5, size * 0.3), ch, font=f, fill=255)
        bb = g.getbbox() or (0, 0, 1, 1); g = g.crop(bb); cw = g.size[0]
        step = math.degrees(cw / (c * r_txt)) + 1.0; a = math.radians(ang + step / 2)
        g = g.rotate(-(ang + step / 2) - 90, expand=True, resample=Image.BICUBIC)
        x = c + c * r_txt * math.cos(a) - g.size[0] / 2; y = c + c * r_txt * math.sin(a) - g.size[1] / 2
        im.paste((222, 220, 212), (int(x), int(y)), g); ang += step
    return im


def tex_tape(w=512, h=128, seed=8):
    """이름판 자리에 붙인 검은 천 테이프(상표 가림): 무광 + 천 결 + 찢은 양끝 + 한 귀퉁이 들뜸(밝게)."""
    rng = np.random.default_rng(seed)
    a = 0.055 + 0.012 * noise(h, w, 0.6, seed)
    yy, xx = np.mgrid[0:h, 0:w]
    a += 0.008 * ((xx % 6 < 3) ^ (yy % 6 < 3))                    # 천 결
    a[(xx > w - 70) & (yy < 40)] += 0.05 * np.clip((xx[(xx > w - 70) & (yy < 40)] - (w - 70)) / 70, 0, 1)   # 들뜬 귀퉁이
    rgba = np.zeros((h, w, 4), np.uint8); rgba[..., :3] = (np.clip(a, 0, 1) * 255)[..., None]; rgba[..., 3] = 255
    for side in (0, 1):                                            # 찢은 끝
        e = (np.cumsum(rng.normal(0, 1.4, h)) % 10 + 2).astype(int)
        for y in range(h):
            if side == 0: rgba[y, :e[y], 3] = 0
            else: rgba[y, w - e[y]:, 3] = 0
    im = Image.fromarray(rgba, "RGBA"); im.info["h"] = noise(h, w, 0.7, seed + 1) * 0.6
    return im


def tex_label(w=512, h=128):
    """뒷뚜껑 이름표(라벨 프린터 흰 테이프): 「写真部 備品 No.2」 — 학교 비품이라는 표시."""
    im = Image.new("RGB", (w, h), (236, 234, 226)); dr = ImageDraw.Draw(im)
    dr.text((26, 26), "写真部  備品  No.2", font=font(62, True), fill=(26, 26, 28))
    a = np.asarray(im, np.float32); a *= (0.94 + 0.06 * noise(h, w, 8, 12))[..., None]
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)); out.info["h"] = noise(h, w, 1, 13) * 0.2
    return out

# ───────────────────────── 모양 도구 ─────────────────────────
def rrect_ring(w, d, r, n=6, cx=0.0, cy=0.0):
    """둥근 모서리 사각형 둘레 점(반시계, 위에서 봄)."""
    pts = []
    for (sx, sy, a0) in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        ox, oy = cx + sx * (w / 2 - r), cy + sy * (d / 2 - r)
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((ox + r * math.cos(a), oy + r * math.sin(a)))
    return pts


def stack(p, mat, levels, n=6, cap_top=None, cap_bot=None, u_scale=1.0):
    """둥근 사각 단면을 층층이 이어 옆면을 만듦. levels = [(z, w, d, r, cx, cy)]. UV: u = 둘레 길이(정규화), v = 위 0."""
    rings = [rrect_ring(w, d, r, n, cx, cy) for (_, w, d, r, cx, cy) in levels]
    m = len(rings[0]); V, UV, F = [], [], []
    zs = [L[0] for L in levels]; zmin, zmax = min(zs), max(zs)
    for i, (L, ring) in enumerate(zip(levels, rings)):
        per = np.cumsum([0] + [math.dist(ring[k], ring[(k + 1) % m]) for k in range(m)])
        for k in range(m + 1):
            x, y = ring[k % m]; V.append((x, y, L[0])); UV.append((per[k] / per[-1] * u_scale, 1 - (L[0] - zmin) / max(1e-6, zmax - zmin)))
    for i in range(len(levels) - 1):
        for k in range(m):
            a, b = i * (m + 1) + k, i * (m + 1) + k + 1
            c, d = (i + 1) * (m + 1) + k + 1, (i + 1) * (m + 1) + k
            F += [a, b, c, a, c, d]
    p.add(mat, V, F, UV, smooth=True)
    for cap, L, up in ((cap_top, levels[-1], True), (cap_bot, levels[0], False)):
        if not cap: continue
        z, w, d, r, cx, cy = L; ring = rrect_ring(w, d, r, n, cx, cy)
        Vc = [(cx, cy, z)] + [(x, y, z) for (x, y) in ring]
        UVc = [((cx + BW / 2) / BW, (cy + BD / 2) / BD)] + [((x + BW / 2) / BW, (y + BD / 2) / BD) for (x, y) in ring]
        Fc = []
        for k in range(len(ring)):
            a, b = k + 1, (k + 1) % len(ring) + 1
            Fc += ([0, a, b] if up else [0, b, a])
        p.add(cap, Vc, Fc, UVc)


def knurled(p, mat, r_in, r_out, z0, z1, n=48, cap_mat=None, cap_top=True, cap_bot=False):
    """세로 돌기 원통(톱니): 꼭짓점을 r_in/r_out 번갈아."""
    V, UV, F = [], [], []
    for zi, z in enumerate((z0, z1)):
        for k in range(2 * n + 1):
            a = 2 * math.pi * k / (2 * n); r = r_out if k % 2 == 0 else r_in
            V.append((r * math.cos(a), r * math.sin(a), z)); UV.append((k / (2 * n), 1 - zi))
    m = 2 * n + 1
    for k in range(2 * n):
        F += [k, k + 1, m + k + 1, k, m + k + 1, m + k]
    p.add(mat, V, F, UV, smooth=False)
    for want, z, up in ((cap_top, z1, True), (cap_bot, z0, False)):
        if not want: continue
        Vc = [(0, 0, z)] + [(r_in * math.cos(2 * math.pi * k / 64), r_in * math.sin(2 * math.pi * k / 64), z) for k in range(65)]
        UVc = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(2 * math.pi * k / 64), 0.5 - 0.5 * math.sin(2 * math.pi * k / 64)) for k in range(65)]
        Fc = []
        for k in range(64): Fc += ([0, k + 1, k + 2] if up else [0, k + 2, k + 1])
        p.add(cap_mat or mat, Vc, Fc, UVc)


def loft(p, mat, a, b, cap_b=None):
    """같은 점 수의 두 고리(3D 점 목록)를 이어 옆면. b 를 뚜껑으로 닫을 수 있음."""
    n = len(a); V = list(a) + list(b); UV = [(k / n, 1) for k in range(n)] + [(k / n, 0) for k in range(n)]; F = []
    for k in range(n):
        k2 = (k + 1) % n; F += [k, k2, n + k2, k, n + k2, n + k]
    p.add(mat, V, F, UV, smooth=False)
    if cap_b:
        c = np.mean(np.asarray(b), 0); Vc = [tuple(c)] + list(b)
        UVc = [(0.5, 0.5)] + [((x + BW / 2) / BW, (y + BD / 2) / BD) for (x, y, z) in b]
        Fc = []
        for k in range(n): Fc += [0, k + 1, (k + 1) % n + 1]
        p.add(cap_b, Vc, Fc, UVc)


def screw(p, M, x, y, z, up=True, r=0.0013):
    """일자 홈 나사 머리(지름 2.6 mm 안팎): 은색 납작 원통 + 검은 홈."""
    s = 1 if up else -1
    p.cyl(M["chrome_dull"], x, y, z, z + s * 0.00035, r, n=14, cap0=not up, cap1=up)
    with p.at(x, y, z + s * 0.00036, yaw=(x * 9000 + y * 7000) % 180):
        p.box(M["black_in"], -r * 0.85, r * 0.85, -0.00018, 0.00018, -0.00002, 0.00002)


# ───────────────────────── 재질 ─────────────────────────
_BRUSH = None
_TEX = {}


def _once(k, f):
    if k not in _TEX: _TEX[k] = f()
    return _TEX[k]


def mats(p):
    global _BRUSH
    if _BRUSH is None: _BRUSH = tex_brushed()
    M = {}
    M["paint"] = p.mat("CAM_paint_worn", "#ffffff", rough=0.45, metal=0.0, tex=_once("worn", lambda: worn(1024, 128, 3, edge=0.22, amount=0.9,
                                                                                    u_edges=(0.0, 0.014, 0.106, 0.514, 0.606, 1.0))))   # 몸통 네 모서리(둘레 비율)
    M["paint_top"] = p.mat("CAM_paint_top", "#ffffff", rough=0.42, metal=0.0, tex=_once("top", tex_top))
    M["paint_plain"] = p.mat("CAM_paint", "#0b0b0c", rough=0.5)
    M["leather"] = p.mat("CAM_leatherette", "#ffffff", rough=0.75, tex=_once("leather", tex_leather))
    M["chrome"] = p.mat("CAM_chrome", "#c9c9c6", rough=0.22, metal=0.85)
    M["chrome_dull"] = p.mat("CAM_chrome_satin", "#a9a9a5", rough=0.38, metal=0.8)
    M["rubber"] = p.mat("CAM_rubber", "#111112", rough=0.85)
    M["glass"] = p.mat("CAM_lens_coat", "#151321", rough=0.03, metal=0.75)
    M["glass_vf"] = p.mat("CAM_eyepiece_glass", "#0d1214", rough=0.04, metal=0.3)
    M["black_in"] = p.mat("CAM_inner_black", "#050506", rough=0.9)
    # 노멀·거칠기(한 번만 만듦)
    reg_maps("CAM_leatherette", p.mats["CAM_leatherette"]["tex"], 2.5)
    reg_maps("CAM_paint_worn", p.mats["CAM_paint_worn"]["tex"], 1.2)
    reg_maps("CAM_paint_top", p.mats["CAM_paint_top"]["tex"], 1.2)
    reg_maps("CAM_chrome_satin", _BRUSH, 1.2)
    return M


# ───────────────────────── 몸통 ─────────────────────────
def body(p):
    M = mats(p)
    r = 0.006
    # 바닥판(검은 칠, 모서리 닳음) — 아래 모서리 둥글게
    stack(p, M["paint"], [(ZB, BW - 0.004, BD - 0.004, r - 0.002, 0, 0), (ZB + 0.0015, BW, BD, r, 0, 0), (ZL0, BW, BD, r, 0, 0)], cap_bot=M["paint_plain"])
    # 가죽 띠(조금 들어간 몸통 위에 0.5 mm 덮음) — 렌즈 마운트 자리는 앞 판이 덮음
    stack(p, M["leather"], [(ZL0, BW + 0.0008, BD + 0.0008, r, 0, 0), (ZL1, BW + 0.0008, BD + 0.0008, r, 0, 0)], u_scale=6.0)
    # 윗판(칠 벗겨짐) — 위 모서리 둥글게
    stack(p, M["paint"], [(ZL1, BW, BD, r, 0, 0), (ZT - 0.0015, BW, BD, r, 0, 0), (ZT, BW - 0.004, BD - 0.004, r - 0.002, 0, 0)],
          cap_top=M["paint_top"])
    # 렌즈 마운트 앞 판(사각 받침) — 가죽 위로 1.5 mm
    with p.at(0, Y0, LENS_Z, pitch=90):
        p.lathe(M["paint"], [(0.031, -0.0008), (0.031, 0.0015)], n=40, cap0=False, cap_mat=M["paint_plain"])
        p.lathe(M["chrome"], [(0.0255, 0.0015), (0.0255, 0.004), (0.0235, 0.0045)], n=40, cap0=False, cap1=False)
    # 앞 이름판 자리(비움 — 상표 없음): 프리즘 앞 경사면에 아무것도 안 씀
    # 프리즘 몸(사다리꼴)
    P = PRISM
    def ring(z, w, y0, y1):
        return [(-w / 2, y0, z), (w / 2, y0, z), (w / 2, y1, z), (-w / 2, y1, z)]
    loft(p, M["paint"], ring(P["z0"], P["w0"], *P["y0"]), ring(P["z0"] + 0.012, P["w0"] - 0.004, -0.017, P["y0"][1]))
    loft(p, M["paint"], ring(P["z0"] + 0.012, P["w0"] - 0.004, -0.017, P["y0"][1]), ring(P["z1"], P["w1"], *P["y1"]), cap_b=M["paint_top"])
    # 액세서리 슈(프리즘 위 은색 레일)
    p.box(M["chrome_dull"], -0.010, 0.010, -0.008, 0.010, P["z1"], P["z1"] + 0.0012)
    p.box(M["chrome_dull"], -0.010, -0.008, -0.008, 0.010, P["z1"] + 0.0012, P["z1"] + 0.0035)
    p.box(M["chrome_dull"], 0.008, 0.010, -0.008, 0.010, P["z1"] + 0.0012, P["z1"] + 0.0035)
    # 접안부(뒤, 고무 테 + 어두운 유리)
    ez = 0.075
    with p.at(0, Y1 + 0.0005, ez, pitch=-90):
        stack(p, M["rubber"], [(0, 0.026, 0.020, 0.004, 0, 0), (0.007, 0.026, 0.020, 0.004, 0, 0), (0.0075, 0.022, 0.016, 0.003, 0, 0)])
    p.box(M["glass_vf"], -0.009, 0.009, Y1 + 0.0065, Y1 + 0.0068, ez - 0.0065, ez + 0.0065)
    # 셔터 속도 다이얼(톱니 옆 + 윗면 숫자)
    sp = ["B", "1", "2", "4", "8", "15", "30", "60", "125", "250", "500", "1000"]
    lab = [(90 - 26 * k, t) for k, t in enumerate(sp)]
    dial_top = p.mat("CAM_speed_dial", "#ffffff", rough=0.4, tex=tex_dial_top(lab, size=19, r0=0.70, red=("60",)))
    with p.at(DIAL[0], DIAL[1], ZT):
        knurled(p, M["paint_plain"], 0.0112, 0.0118, 0.0, 0.0065, n=40, cap_mat=dial_top)
    # 레버 축 받침(은색 고리) + 카운터 창(작은 볼록 유리)
    with p.at(HUB[0], HUB[1], ZT):
        p.lathe(M["chrome"], [(0.0095, 0), (0.0095, 0.004), (0.008, 0.0048)], n=32, cap0=False, cap_mat=M["chrome_dull"])
    with p.at(CNT_WIN[0], CNT_WIN[1], ZT):
        p.lathe(M["chrome"], [(0.0052, 0), (0.0052, 0.0016), (0.0044, 0.0018)], n=24, cap0=False, cap1=False)
        p.lathe(p.mat("CAM_counter_glass", "#e8eef0", rough=0.02, metal=0.0, alpha=0.18), [(0.0044, 0.0016), (0.0030, 0.0028), (0.0, 0.0031)], n=24, cap0=False, cap1=False)
        p.box(p.mat("CAM_index_red", "#d2462e", rough=0.5), -0.0006, 0.0006, 0.0044, 0.0050, 0.0016, 0.0018)   # ▲ 표시(뒤쪽)
    # 카운터 원판이 보일 구멍: 윗판 위에 검은 원(창 아래) — 원판은 따로(SM_Cam_Counter)가 0.3 mm 위에 놓임
    # 되감기 받침
    with p.at(REW[0], REW[1], ZT):
        p.lathe(M["chrome"], [(0.0080, 0), (0.0080, 0.002)], n=32, cap0=False, cap_mat=M["paint_plain"])
    # 줄고리(양옆)
    for sx in (-1, 1):
        with p.at(sx * (BW / 2 + 0.0015), 0.0, ZL1 + 0.004, roll=90):
            p.lathe(M["chrome"], [(0.0026, -0.002), (0.0026, 0.002)], n=12)
    # 셀프타이머 레버(앞 왼쪽) · 렌즈 분리 단추(앞 오른쪽)
    p.box(M["paint"], -0.046, -0.040, Y0 - 0.004, Y0, 0.040, 0.052)
    with p.at(0.036, Y0, 0.024, pitch=90):
        p.lathe(M["chrome"], [(0.0035, 0), (0.0035, 0.003), (0.003, 0.0035)], n=16, cap0=False)
    # 바닥: 삼각대 나사 구멍·되감기 단추
    p.cyl(M["chrome_dull"], 0.0, 0.0, -0.0003, 0.0, 0.006, n=20)
    p.cyl(M["black_in"], 0.0, 0.0, -0.0004, -0.0003, 0.003, n=16)
    p.cyl(M["chrome"], 0.050, 0.0, -0.0008, 0.0, 0.0025, n=12)
    # 필름실(뒷면, 뒷뚜껑 아래 — 뚜껑 열면 보임)
    ch = p.mat("CAM_film_chamber", "#ffffff", rough=0.7, tex=tex_chamber())
    p.face(ch, (0.062, Y1 + 0.0009, ZL0 + 0.001), (-1, 0, 0), (0, 0, 1), 0.124, ZL1 - ZL0 - 0.002, fit=True)
    # 나사(일자 홈): 윗판·바닥 — 작은 은점이 「만든 물건」 느낌을 줌
    for (x, y) in ((0.031, -0.012), (0.031, 0.012), (-0.034, 0.013), (0.060, -0.012)):
        screw(p, M, x, y, ZT, up=True, r=0.0013)
    for (x, y) in ((-0.064, -0.010), (-0.064, 0.010), (0.064, -0.010), (0.064, 0.010), (0.030, 0.0)):
        screw(p, M, x, y, ZB, up=False, r=0.0014)
    # 이름판 자리에 붙인 검은 천 테이프(사진부가 상표를 가림) — 프리즘 앞 비탈면
    sl = np.array([0.0, 0.007, 0.020]); sl /= np.linalg.norm(sl); nrm = np.array([0.0, -sl[2], sl[1]])
    o = np.array([-0.0165, -0.0170, ZT + 0.0125]) + nrm * 0.0003 + sl * 0.0035
    tape = p.mat("CAM_tape", "#ffffff", rough=0.9, tex=_once("tape", tex_tape), mask=True)
    reg_maps("CAM_tape", tape and p.mats["CAM_tape"]["tex"], 4.0)
    with p.at(0, 0, 0, yaw=0):
        p.face(tape, tuple(o), (1, 0, 0), tuple(sl), 0.033, 0.0095, fit=True)
    # 렌즈(마운트에 고정된 부분: 조리개 링·피사계 심도 눈금·앞 경통·유리) — 초점 링은 따로
    lens(p, M)
    return p


def lens(p, M):
    f_lab = [(0.08 + 0.1 * k, t) for k, t in enumerate(["16", "11", "8", "5.6", "4", "2.8", "1.8"])]
    ap = p.mat("CAM_aperture_ring", "#ffffff", rough=0.5, tex=tex_numbers_strip(f_lab * 1, w=1024, h=64, size=26,
               marks=[u for u, _ in f_lab], colors=[(235, 232, 222)] * 6 + [(120, 190, 235)]))
    dof = p.mat("CAM_dof_scale", "#ffffff", rough=0.3, metal=0.5,
                tex=tex_numbers_strip([(0.40, "16"), (0.45, "8"), (0.50, "|"), (0.55, "8"), (0.60, "16")], w=1024, h=48, size=18,
                                      color=(20, 20, 20), bg=(190, 190, 186)))
    with p.at(0, Y0 - 0.004, LENS_Z, pitch=90):      # z → -y(앞)
        p.lathe(M["chrome"], [(0.0245, 0.0), (0.0245, 0.0025)], n=48, cap0=False, cap1=False)            # 마운트 고리
        knurled(p, ap, 0.0262, 0.0268, 0.0025, 0.0105, n=56, cap_top=False)                                  # 조리개 링(숫자 띠)
        p.lathe(dof, [(0.0262, 0.0105), (0.0262, 0.0140)], n=48, cap0=False, cap1=False)                   # 피사계 심도 눈금(은색)
        # 초점 링 자리 0.0140 ~ 0.0330 (SM_Cam_Focus)
        p.lathe(M["paint_plain"], [(0.0255, 0.0330), (0.0255, 0.0400), (0.0262, 0.0405), (0.0262, 0.0430), (0.0240, 0.0432)], n=48, cap0=False, cap1=False)
        p.lathe(M["black_in"], [(0.0240, 0.0410), (0.0240, 0.0432)], n=48, cap0=False, cap1=False)                       # 필터 나사 안벽
        ring = p.mat("CAM_lens_name_ring", "#ffffff", rough=0.55,
                     tex=_once("ring", lambda: tex_ring_text("1:1.8   f=50mm   Ø52   No. 418067   KIRIGAOKA   ")))
        p.disc(ring, 0, 0, 0.0410, 0.0240, n=64)                                                                           # 이름 고리 + 렌즈 속(그림)
        p.lathe(M["chrome_dull"], [(0.0197, 0.0410), (0.0197, 0.0413), (0.0190, 0.0414)], n=48, cap0=False, cap1=False)   # 앞알 누름 고리
        coat = p.mat("CAM_lens_coat", "#1b2a26", rough=0.02, metal=0.85, alpha=0.62)                                       # 앞알: 반투명 코팅(속이 비침)
        p.lathe(coat, [(0.0190, 0.0413), (0.0150, 0.0422), (0.0090, 0.0428), (0.0, 0.0430)], n=48, cap0=False, cap1=False)
    return p


# ───────────────────────── 움직이는 부품 ─────────────────────────
def part_lever(p):
    M = mats(p)
    # 쉴 때: 축에서 몸 가운데(+x) 쪽으로 눕고, 뒤(+y)로 18° 들려 엄지가 걸리게 몸 뒤로 조금 튀어나옴.
    # 감기 = z축 +135°(끝이 뒤를 돌아 바깥 오른쪽으로)
    a = math.radians(18)
    tip = (0.050 * math.cos(a), 0.050 * math.sin(a))
    p.lathe(M["chrome"], [(0.0078, 0.0), (0.0078, 0.0016)], n=32, cap0=True)                                  # 축 고리
    p.bar(M["chrome"], (0.004 * math.cos(a), 0.004 * math.sin(a), 0.0008), (tip[0] * 0.82, tip[1] * 0.82, 0.0008), 0.0042, 0.0014)
    with p.at(tip[0] * 0.9, tip[1] * 0.9, 0.0008, yaw=math.degrees(a) - 90):                                   # 끝 플라스틱 덮개(엄지 닿는 곳)
        p.box(M["paint_plain"], -0.0035, 0.0035, -0.008, 0.006, -0.0022, 0.0030)
        p.box(M["paint_plain"], -0.0025, 0.0025, 0.006, 0.0085, 0.0, 0.0030)
    return p


def part_button(p):
    M = mats(p)
    p.lathe(M["chrome"], [(0.0042, 0.0), (0.0042, 0.0030), (0.0038, 0.0036), (0.0, 0.0038)], n=24, cap0=False)
    p.lathe(M["black_in"], [(0.0011, 0.0038), (0.0, 0.0039)], n=12, cap0=False, cap1=False)                   # 릴리스 나사 구멍
    return p


def part_counter(p):
    # 칸 i(0..38): 0 = S, 1 = ·(빈 셔터 하나), i ≥ 2 = 컷 f = i-1(1..36: 1·짝수는 숫자, 홀수는 점), 38 = E. 각도 = -9i
    labels = [(0, "S"), (-9, "·")] + [(-9 * (f + 1), str(f) if (f == 1 or f % 2 == 0) else "·") for f in range(1, 37)] + [(-9 * 38, "E")]
    # 창은 원판 뒤쪽(+y) 가장자리 = 각도 90°. 0 컷에서 「S」가 창 밑에 오게: 글자 각도 + 90
    tex = tex_dial_top([(a + 90, t) for a, t in labels], n=512, size=34, r0=0.76, red=("S", "E"), bg=(236, 232, 220), fg=(25, 25, 25))
    m = p.mat("CAM_counter_dial", "#ffffff", rough=0.5, tex=tex)
    p.disc(m, 0, 0, 0.0003, 0.0043, n=48)
    return p


def part_rewind(p):
    M = mats(p)
    with p.at(0, 0, 0.0):
        knurled(p, M["paint_plain"], 0.0118, 0.0124, 0.0, 0.0090, n=44, cap_mat=M["paint_top"])
    # 접힌 크랭크(윗면에 납작하게) + 작은 손잡이
    p.bar(M["chrome"], (0, 0, 0.0096), (0.0, -0.016, 0.0096), 0.0040, 0.0012)
    p.cyl(M["chrome"], 0.0, -0.016, 0.0090, 0.0102, 0.0030, n=16)
    p.cyl(M["chrome"], 0.0, 0.0, 0.0090, 0.0104, 0.0028, n=16)
    return p


def part_focus(p):
    M = mats(p)
    dist = [(0.10, "∞"), (0.22, "10"), (0.32, "5"), (0.41, "3"), (0.50, "2"), (0.58, "1.5"), (0.67, "1"), (0.76, ".7"), (0.86, ".45")]
    sc = p.mat("CAM_distance_scale", "#ffffff", rough=0.45,
               tex=tex_numbers_strip(dist, w=1024, h=48, size=20, marks=[u for u, _ in dist]))
    with p.at(0, 0, 0, pitch=90):
        p.lathe(sc, [(0.0266, 0.0140), (0.0266, 0.0185)], n=48, cap0=False, cap1=False)                       # 거리 눈금(흰 숫자)
        knurled(p, M["rubber"], 0.0272, 0.0290, 0.0185, 0.0310, n=36, cap_top=False)                             # 고무 돌기 링
        p.lathe(M["paint_plain"], [(0.0272, 0.0310), (0.0268, 0.0330)], n=48, cap0=False, cap1=False)
    return p


def part_door(p):
    """뒷뚜껑: 경첩(왼쪽 끝)이 원점. 닫힘 = 몸통 뒷면을 덮음."""
    M = mats(p)
    W, Z0, Z1 = 0.130, ZL0 + 0.0005, ZL1 - 0.0005
    # 경첩은 +x 끝, 뚜껑은 -x 쪽으로 뻗음(뒤에서 보면 왼쪽 경첩 → 오른쪽 끝에 걸쇠)
    p.box(M["leather"], -W, -0.002, 0.0, 0.0016, Z0, Z1, tile=0.02)
    p.box(M["chrome_dull"], -0.112, -0.022, -0.0004, 0.0, ZL0 + 0.009, ZL1 - 0.009)                          # 안쪽 압판(은색)
    p.cyl(M["chrome"], 0.0, 0.0008, Z0, Z1, 0.0012, n=10)                                                       # 경첩 핀
    # 메모 꽂이(은색 테두리 + 찢은 상자 귀퉁이) — 뒤에서 보면 가운데 오른쪽
    p.box(M["chrome_dull"], -0.106, -0.064, 0.0016, 0.0022, 0.018, 0.044)
    memo = p.mat("CAM_memo_card", "#ffffff", rough=0.6, tex=tex_memo())
    p.face(memo, (-0.067, 0.00225, 0.020), (-1, 0, 0), (0, 0, 1), 0.036, 0.022, fit=True)   # 법선 (-1,0,0)×(0,0,1) = +y(밖)
    # 비품 이름표(라벨 프린터 흰 테이프) — 경첩 쪽 위, 조금 비뚤게
    lab = p.mat("CAM_label", "#ffffff", rough=0.5, tex=_once("label", tex_label))
    reg_maps("CAM_label", p.mats["CAM_label"]["tex"], 2.0)
    with p.at(-0.026, 0.00175, 0.041, roll=-2.5):
        p.face(lab, (0.016, 0, -0.0042), (-1, 0, 0), (0, 0, 1), 0.032, 0.0080, fit=True)
    return p


def part_cartridge(p):
    lab = p.mat("CAM_cartridge_label", "#ffffff", rough=0.45, tex=tex_cartridge())
    cap = p.mat("CAM_cartridge_cap", "#1a1a1b", rough=0.4, metal=0.3)
    p.lathe(lab, [(0.0125, 0.003), (0.0125, 0.037)], n=32, cap0=False, cap1=False)
    p.lathe(cap, [(0.0118, 0.0), (0.0128, 0.003)], n=32, cap0=True, cap1=False)
    p.lathe(cap, [(0.0128, 0.037), (0.0118, 0.040)], n=32, cap0=False, cap1=True)
    p.cyl(cap, 0, 0, 0.040, 0.046, 0.0040, n=12)                                                                # 축 끝
    # 혀(필름 끝)
    film = p.mat("CAM_film_leader", "#3a2410", rough=0.3, alpha=0.9)
    p.face(film, (0.0110, 0.006, 0.006), (0.0, 1.0, 0.0), (0, 0, 1), 0.030, 0.026, fit=True)
    return p


# ───────────────────────── 고치기(뒤집힌 면) ─────────────────────────
PARTS = {
    "Body": (body, (0.0, 0.0, 0.0)),
    "Lever": (part_lever, (HUB[0], HUB[1], ZT + 0.0048)),
    "Button": (part_button, (HUB[0], HUB[1], ZT + 0.0064)),
    "Counter": (part_counter, (CNT[0], CNT[1], ZT)),
    "Rewind": (part_rewind, (REW[0], REW[1], ZT + 0.002)),
    "Focus": (part_focus, (0.0, Y0 - 0.004, LENS_Z)),
    "Door": (part_door, (HINGE[0], HINGE[1], 0.0)),
    "Cartridge": (part_cartridge, (0.0, 0.0, 0.0)),
}


def main():
    os.makedirs(OUT, exist_ok=True)
    info = {}
    for name, (fn, at) in PARTS.items():
        p = Prop("SM_Cam_" + name); fn(p)
        path = os.path.join(OUT, "SM_Cam_%s.glb" % name)
        nb = p.write_glb(path); add_maps(path); nb = os.path.getsize(path)
        lo, hi = p.bounds()
        info[name] = dict(file=os.path.relpath(path, ROOT), at_m=[round(v, 5) for v in at], tris=int(p.tris()), kb=round(nb / 1024, 1),
                          size_m=[round(float(v), 4) for v in hi - lo])
        print(f"{name:10s} tris {p.tris():6d}  {nb / 1024:7.1f} KB  size {np.round(hi - lo, 3)}")
    meta = dict(
        _="사진부 필름 카메라 부품 — tools/ui/camera/make_camera.py 가 만듦. at_m = 부품 원점이 몸통 원점(바닥 가운데)에서 떨어진 자리(m, x 오른쪽·y 뒤·z 위). "
          "언리얼 cm 로는 (x*100, -y*100, z*100) → 렌즈가 언리얼 +Y.",
        eyepiece_m=[0.0, round(Y1 + 0.0075, 4), 0.075], lens_axis_z_m=LENS_Z,
        motion=dict(lever_stroke_deg=135, lever_axis="z", button_press_m=-0.0012, counter_step_deg=9, counter_axis="z",
                    rewind_pull_m=0.010, door_open_deg=100, door_axis="z", focus_axis="y", focus_throw_deg=200),
        parts=info)
    json.dump(meta, open(os.path.join(OUT, "camera_parts.json"), "w"), ensure_ascii=False, indent=1)
    print("total KB", round(sum(v["kb"] for v in info.values()), 1))


if __name__ == "__main__":
    main()
