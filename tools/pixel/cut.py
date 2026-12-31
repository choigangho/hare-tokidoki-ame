"""Reel.gd 가 찍은 한 컷의 장을 마무리해 거의 손실 없는 영상 하나로 묶는다(장을 옮기지 않게). 컷마다 따로, 찍은 컴퓨터에서.
    python3 tools/pixel/cut.py 장폴더 e01 나올폴더        → 나올폴더/e01.mp4
다 모이면 잇는다. 소리는 score_loop.py 가 만든 것.
    python3 tools/pixel/cut.py --join 나올폴더 edit.wav 완성.mp4"""
import os, re, shutil, subprocess, sys
from multiprocessing import Pool
from pathlib import Path
from PIL import Image
sys.path.insert(0, str(Path(__file__).parent))

from draft import LIST      # 컷의 차례와 길이는 소리와 같은 표를 읽는다
FIRST = {c: round(a * 30) for c, a, *_ in LIST}; LONG = {c: round(n * 30) for c, _, n, _ in LIST}; LAP = {k[0]: round(k[3] * 30) for k in LIST}      # 30장/초


# 화면이 이미 다 꾸며져 나온다. reel.py 의 finish 를 또 거치면 먼 가게와 흰 벽이 하얗게 뜬다(2027-01-01)
def one(f): return Image.open(f).convert("RGB").tobytes()


def split(f, most=19_000_000):
    """맥은 파일 하나에 20MB 까지만 올린다: d01.mp4 → d01.mp4.00, .01 …"""
    raw = Path(f).read_bytes()
    for i in range(0, len(raw), most): Path(f"{f}.{i // most:02d}").write_bytes(raw[i:i + most])


def save(j): Image.open(j[0]).convert("RGB").save(j[1], compress_level=1)


def blend(files, cut, out, w, h):
    """ffmpeg 이 없는 맥: 마무리한 장을 잠시 두고 블렌더의 영상 내보내기로 묶는다. 자리가 다르면 BLENDER=경로."""
    tmp = Path(out) / f"{cut}_장"; tmp.mkdir(exist_ok=True)
    with Pool(4) as p: p.map(save, [(f, str(tmp / f"{i:04d}.png")) for i, f in enumerate(files)], 4)
    r = subprocess.run([os.environ.get("BLENDER", "/Applications/Blender.app/Contents/MacOS/Blender"), "-b", "--factory-startup", "--python-exit-code", "1", "--python", str(Path(__file__).with_name("cut_blend.py")), "--", str(tmp.resolve()), str(len(files)), str(w), str(h), str((Path(out) / f"{cut}.mp4").resolve())])
    if not r.returncode: split(f"{out}/{cut}.mp4")
    print(cut, len(files), "장", "실패" if r.returncode else "됨. 확인한 뒤 지울 것:", "" if r.returncode else tmp)
    sys.exit(r.returncode)


def pack(src, cut, out):
    have = {int(re.search(r"_(\d+)\.png$", f.name)[1]): f for f in Path(src).glob(f"{cut}_*.png")}
    lack = [i for i in range(FIRST[cut], FIRST[cut] + LONG[cut]) if i not in have]
    if lack: sys.exit(f"{cut}: 빠진 장 {len(lack)}개 {lack[:8]}")
    files = [str(have[i]) for i in range(FIRST[cut], FIRST[cut] + LONG[cut])]; w, h = Image.open(files[0]).size
    Path(out).mkdir(parents=True, exist_ok=True)
    if not shutil.which("ffmpeg"): return blend(files, cut, out, w, h)
    q = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", "30", "-i", "-", "-c:v", "libx264", "-crf", "8", "-preset", "fast", "-g", "30", "-pix_fmt", "yuv420p", "-vf", "scale=out_color_matrix=bt709", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", f"{out}/{cut}.mp4"], stdin=subprocess.PIPE)
    with Pool(4) as p:
        for raw in p.imap(one, files, 4): q.stdin.write(raw)
    q.stdin.close(); bad = q.wait(); print(cut, LONG[cut], "장", "실패" if bad else "됨")
    if not bad: split(f"{out}/{cut}.mp4")


def chain():
    """겹치는 만큼 풀며 넘기는 식"""
    names = list(LONG); at = LONG[names[0]]; out = [f"[{i}:v]settb=1/30,setpts=N[v{i}]" for i in range(len(names))]; last = "v0"
    for i, c in enumerate(names[1:], 1): at -= LAP[c]; out.append(f"[{last}][v{i}]xfade=transition=fade:duration={LAP[c] / 30:.5f}:offset={at / 30:.5f},settb=1/30,setpts=N[x{i}]" if LAP[c] else f"[{last}][v{i}]concat=n=2:v=1,settb=1/30,setpts=N[x{i}]"); last = f"x{i}"; at += LONG[c]
    return ";".join(out) + f";[{len(names) + 1}:v]trim=end_frame=1,loop=loop=20:size=1,settb=1/30,setpts=N[z];[{last}][z]xfade=transition=fade:duration=0.22:offset={at / 30 - .3:.5f}[v]"      # 끝은 첫 장으로 되돌아간다


def join(src, wav, out):
    for c in LONG:      # 나눠 올린 조각을 먼저 붙인다
        bits = sorted(Path(src).glob(f"{c}.mp4.[0-9][0-9]"))
        if bits: Path(f"{src}/{c}.mp4").write_bytes(b"".join(b.read_bytes() for b in bits))
    ins = [x for c in LONG for x in ("-i", f"{src}/{c}.mp4")]; n = len(LONG)
    r = subprocess.run(["ffmpeg", "-v", "error", "-y", *ins, "-i", wav, "-i", f"{src}/b01.mp4", "-filter_complex", chain(), "-map", "[v]", "-map", f"{n}:a", "-c:v", "libx264", "-profile:v", "high", "-preset", "slow", "-crf", "15", "-maxrate", "24M", "-bufsize", "48M", "-g", "60", "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-af", "alimiter=limit=0.80:level=false", "-t", str((sum(LONG.values()) - sum(LAP.values())) / 30), "-movflags", "+faststart", out])
    sys.exit(r.returncode)


if __name__ == "__main__": join(*sys.argv[2:]) if sys.argv[1] == "--join" else pack(*sys.argv[1:])
