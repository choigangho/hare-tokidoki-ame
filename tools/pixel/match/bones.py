"""재생 자료의 고정 길이 뼈대를 같은 카메라로 투영해 실측과 추정 관절을 나눠 본다."""
import json
import sys
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from fit import fk, ry, ap, eu
from take import axes
from where import WORK, ROOT

CHAINS = ("hd nk pel", "sL nk sR", "sL eL hL", "sR eR hR",
          "hipL pel hipR", "hipL kL aL tL", "hipR kR aR tR")


def skeleton(rows):
    # Puppet의 로컬 발 위치를 월드 좌표로 복원한다.
    a = np.array(rows)
    p = a[:, 3:]
    x = np.zeros((len(rows), 40))
    x[:, :3] = a[:, :3]
    x[:, 3:6] = p[:, [1, 3, 5]]
    x[:, 6:36] = p[:, 6:36]
    x[:, 36:40] = p[:, [36, 37, 39, 40]]
    for j in (18, 21):
        x[:, j:j+3] = ap(ry(x[:, 2]), p[:, j:j+3])
        x[:, j] += x[:, 0]
        x[:, j+2] += x[:, 1]
    return fk(x, foot_roll=a[:, [41, 44]])


def head_basis(pts, rows):
    """Puppet에서 가슴 회전 뒤에 적용하는 머리의 월드 방향."""
    return pts["ch"] @ eu(np.asarray(rows)[:, 12:15])


def joints(tape, who, size, *, with_facing=False):
    camera = np.array(tape["camera"])
    r, u, f = axes(camera)
    lens = size[1]/2/np.tan(np.deg2rad(camera[:, 6])/2)
    rows = tape[who]
    valid = np.array([bool(a) for a in rows])
    if not valid.any():
        return [{} for _ in rows]
    poses = [a for a in rows if a]
    pts = skeleton(poses)
    keys = set(" ".join(CHAINS).split())
    if with_facing:
        # 얼굴 앞 방향을 투영한다. 시선 끝은 실측 관절이 아니다.
        pts["front"] = pts["hd"] + .32 * head_basis(pts, poses)[:, :, 2]
        keys.add("front")
    out = [{} for _ in rows]
    for k in keys:
        v = pts[k] - camera[valid, :3]
        dx, dy, depth = [(v*b[valid]).sum(1) for b in (r, u, f)]
        xy = np.array(size)/2 + np.stack([dx, -dy], 1)*(lens[valid]/depth)[:, None]
        for i, pt in zip(np.flatnonzero(valid), xy):
            out[i][k] = tuple(pt)
    return out


def draw(canvas, xy, color, observed):
    if not xy:
        return
    d = ImageDraw.Draw(canvas)
    for chain in CHAINS:
        keys = chain.split()
        for a, b in zip(keys, keys[1:]):
            d.line([xy[a], xy[b]], fill="#111521", width=7)
            d.line([xy[a], xy[b]], fill=color, width=3)
    for k, (x, y) in xy.items():
        if k == "front":
            continue
        measured = observed.get("pv" if k=="pel" else k) is not None
        radius = 7 if k in ("hd","hL","hR") else 5
        d.ellipse((x-radius,y-radius,x+radius,y+radius), fill=color if measured else "#111521",
                  outline="#111521" if measured else color, width=2)
    if "front" in xy:
        d.line([xy["hd"], xy["front"]], fill="#80f491", width=3)
        x, y = xy["front"]
        d.polygon([(x,y-5),(x+5,y),(x,y+5),(x-5,y)], fill="#80f491")


def review(name):
    folder = WORK / name
    if folder.resolve().is_relative_to(ROOT.resolve()):
        raise ValueError("저장소 외부 작업 폴더 필요")
    spec = json.loads((WORK / (name+".json")).read_text())
    tape = json.loads((folder/"track.json").read_text())
    errors = json.loads((folder/"errors.json").read_text())
    size = tuple(i*2 for i in spec["size"])
    tracks = [joints(tape, who, size, with_facing=True) for who in "nf"]
    font = ImageFont.truetype("DejaVuSans.ttf", 18)
    width, height = size
    out = folder/"bones"
    out.mkdir(exist_ok=True)
    with subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24",
            "-s",f"{width}x{height+40}","-r",str(tape["fps"]),"-i","-","-an","-vcodec","libx264",
            "-preset","veryfast","-crf","17","-pix_fmt","yuv420p","-movflags","+faststart",
            str(folder/"bones.mp4")],stdin=subprocess.PIPE) as enc:
        with enc.stdin as stream:
            for repeat in (1,5):
                for i in range(len(tape["n"])):
                    path = out / f"{i:04d}.png"
                    if repeat == 1:
                        frame = spec["range"][0]+i
                        im = Image.open(WORK/"f"/spec["clip"]/f"{frame:04d}.png").convert("RGB").resize(size)
                        im = Image.blend(im,Image.new("RGB",size,"#111521"),.29)
                        for j, (who, color) in enumerate(zip("nf", ("#41f4eb","#ffad44"))):
                            draw(im, tracks[j][i], color, errors[who].get(str(frame),{}))
                        card = Image.new("RGB",(width,height+40),"#111521")
                        card.paste(im,(0,40))
                        d = ImageDraw.Draw(card)
                        for x, label, color in [(16,f"#{frame:03d}","#ffffff"),(115,"NAGI","#41f4eb"),
                                (212,"RIVAL","#ffad44"),(410,"●  marked joint     ○  estimated","#ffffff")]:
                            d.text((x,8),label,font=font,fill=color)
                        card.save(path,compress_level=1)
                    else:
                        card = Image.open(path)
                    stream.write(card.tobytes()*repeat)
        if enc.wait():
            raise RuntimeError(name)


if __name__=="__main__":
    for shot in sys.argv[1:]:
        review(shot)
