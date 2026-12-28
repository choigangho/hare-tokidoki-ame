"""개별 샷을 같은 번호끼리 비교한다. 예: compare.py scene.json game_frames 12"""
import argparse
import json
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw

from where import ROOT, WORK


def compare(spec, images, first, destination):
    start, end = spec["range"]
    if first < 0 or start > end or first + end - start >= len(images):
        raise ValueError("게임 프레임 수 또는 시작 위치 확인 필요")
    width, height = spec["size"]
    scale = max(1, 640 // width)
    size = width * scale, height * scale
    canvas = Image.new("RGB", (3*size[0] + size[0]%2, size[1]+32+size[1]%2), "#14151b")
    draw = ImageDraw.Draw(canvas)
    with subprocess.Popen([
        "ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
        "-s", f"{canvas.width}x{canvas.height}", "-r", str(spec["fps"]), "-i", "-",
        "-an", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p",
        "-movflags", "+faststart", str(destination)
    ], stdin=subprocess.PIPE) as encoder:
        with encoder.stdin as stream:
            for repeat in (1, 5):
                for frame in range(start, end+1):
                    path = WORK / "f" / spec["clip"] / f"{frame:04d}.png"
                    with Image.open(path) as src, Image.open(images[first+frame-start]) as game:
                        if src.size != (width, height) or game.width*height != game.height*width:
                            raise ValueError(f"{frame} 화면 비율 또는 크기 불일치")
                        a = src.convert("RGB").resize(size, Image.Resampling.LANCZOS)
                        b = game.convert("RGB").resize(size, Image.Resampling.LANCZOS)
                    draw.rectangle((0, 0, canvas.width, 31), fill="#14151b")
                    for i, (title, im) in enumerate(zip(
                        ("Source", "Nagi", "50% overlay"), (a, b, Image.blend(a, b, .5))
                    )):
                        x = i*size[0]
                        canvas.paste(im, (x, 32))
                        draw.text((x+10, 8), f"{title}    #{frame}    {1/repeat:g}x", fill="white")
                    stream.write(canvas.tobytes() * repeat)
        if encoder.wait():
            raise RuntimeError("비교 영상 인코딩 실패")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spec", type=Path)
    parser.add_argument("images", type=Path)
    parser.add_argument("first", type=int, help="첫 원본과 일치하는 게임 그림의 순번 (0부터)")
    args = parser.parse_args()
    out = WORK / (args.spec.stem + "-compare.mp4")
    if out.resolve().is_relative_to(ROOT.resolve()):
        parser.error("비교 영상은 저장소 밖에 둔다")
    compare(json.loads(args.spec.read_text()), sorted(args.images.glob("*.png")), args.first, out)
    print(out)
