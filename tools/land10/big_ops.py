"""1-B: 마을 뼈대가 되는 큰 판(조성 목록 첫 건들). 집·길 단은 아직 없음(2·5층).
높이·자리는 지금 정해진 값(학교 school_elev.py, 신사 shrine.py, 선로 rail.py, 광장·역 앞 zone.py)을 그대로 씀.
「학교 입구 제대로 다듬기」 스레드의 정문·앞마당 설계는 정해지면 여기 한 건으로 받아 넣음(그쪽 파일은 안 건드림).
"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "plan10"))
import geo, shrine, rail
from earthwork import Op


def rrect(x0, x1, y0, y1, r=3.0, n=6):
    pts = []
    for cx, cy, a0 in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n); pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def band(fn_y, x0, x1, half, step=2.0):
    xs = np.arange(x0, x1 + 1e-6, step)
    return [(x, fn_y(x) - half) for x in xs] + [(x, fn_y(x) + half) for x in xs[::-1]]


def ops():
    out = []
    # 학교: 위 단(本館·体育館·部室棟, +12) / 앞 단(特別教室棟 1F·管理棟, +9). 앞 단 북쪽 = 길 쪽 → 옹벽(학교 앞 擁壁)
    out.append(Op("school_upper", "school", poly=rrect(158, 286, 12, 47, 2.0), z=12.0, note="本館·体育館·部室棟 단"))
    out.append(Op("school_front", "school", poly=rrect(176, 284, 47, 64.5, 2.0), z=9.0, edges="auto", max_band=3.0,
                  note="特別教室棟·管理棟 앞 단, 길 쪽은 法面 3 m 넘으면 옹벽"))
    # 신사 경내 두 단
    for name, x0, x1, y0, y1, h in shrine.TERR:
        out.append(Op(f"shrine_{name}", "shrine", poly=rrect(x0, x1, y0, y1, shrine.ROUND), z=h, max_band=16.0, cut=1 / 1.3,
                      note="下の段 拝殿 마당" if name == "shita" else "上の段 本殿"))
    # 선로 노반(레일 − 0.55), 반폭 3 m
    xs = np.arange(60.0, 300.0, 2.0)
    line = np.stack([xs, rail.y_of(xs), rail.z_of(xs) - rail.FORM], 1)
    out.append(Op("rail_bed", "rail", line=line, hw=rail.CUT_W, max_band=12.0, cut=1 / 1.1, fill=1 / 1.5, note="朝霧線 노반(골짜기는 盛土 法面 + 暗渠)"))
    # 개울 위 광장(暗渠) +1.8, 역 앞 광장 +6
    out.append(Op("plaza", "plaza", poly=band(lambda x: geo.yc(x) + 1.0, 198, 238, 4.5), z=1.8, max_band=4.0, note="暗渠の広場"))
    out.append(Op("station_sq", "plaza", poly=rrect(242, 256, 98.0, 106.0, 1.0), z=6.0, max_band=4.0, note="駅前広場"))
    return out
