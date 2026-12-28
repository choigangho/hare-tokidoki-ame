"""움직임 시험장을 창 없이 몰아 본다.
    python3 tools/pixel/move.py film 놀이이름 나올파일.mp4 [--res 1280x720] [--fps 30] [--jobs 3]   소리까지 담은 영상(시간을 나눠 함께 찍는다)
    python3 tools/pixel/move.py film 놀이이름 나올파일.mp4 --span 3,6                                그 사이만
    python3 tools/pixel/move.py try 놀이이름                                                      그림 없이 빨리(오류와 막힘만)"""
import argparse, os, re, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent)); from shoot import godot, GAME


def run(args, limit):
    with tempfile.TemporaryFile("w+", errors="replace") as log:
        try: subprocess.run(args, stdout=log, stderr=subprocess.STDOUT, timeout=limit)
        except subprocess.TimeoutExpired: print("시간 초과")
        log.seek(0); s = log.read()
    return list(dict.fromkeys(re.findall(r"^.*(?:SCRIPT ERROR|Parse Error|SHADER ERROR|Invalid|\[몰기\]).*(?:\n +at.*)?", s, re.M)))[:200 if os.environ.get("PATHLOG") else 10]


# 이 시험장만 떼어 낸 작은 프로젝트. 마을 자료를 하나도 읽지 않아 금방 켜진다.
PARTS = ["pixel/move", "assets/characters/body", "assets/fonts", "assets/audio/story", "assets/audio/animals", "assets/animals", "world/animals", "shaders"]


def pack(to, res="1280x720", link=True):
    to = Path(to); (to / ".godot").mkdir(parents=True, exist_ok=True); w, h = res.split("x"); whole = (GAME / "project.godot").read_text()
    (to / "project.godot").write_text('config_version=5\n[application]\nconfig/name="나기 움직임 시험장"\nrun/main_scene="res://pixel/move/Play.tscn"\n[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\nwindow/stretch/mode="canvas_items"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"\nanti_aliasing/quality/msaa_3d=1\n%s' % (w, h, "[shader_globals]" + whole.split("[shader_globals]", 1)[1].split("\n[", 1)[0] + "\n"))
    for part in PARTS:
        d = to / part; d.parent.mkdir(parents=True, exist_ok=True)
        if link and not d.exists(): d.symlink_to(GAME / part)
        elif not link: shutil.copytree(GAME / part, d, ignore=shutil.ignore_patterns("*.import"), dirs_exist_ok=True)
    c = GAME / ".godot"
    if link:
        for n in ("global_script_class_cache.cfg", "uid_cache.bin", "imported"):
            if (c / n).exists() and not (to / ".godot" / n).exists(): (to / ".godot" / n).symlink_to(c / n)
    return to


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); p.add_argument("what"); p.add_argument("play"); p.add_argument("out", nargs="?")
    p.add_argument("--res", default="1280x720"); p.add_argument("--fps", type=int, default=30); p.add_argument("--jobs", type=int, default=3); p.add_argument("--span"); p.add_argument("--limit", type=int, default=600); o = p.parse_args()
    if o.what in ("kick", "walk:front", "walk:side"):   # move.py kick 나올파일.mp4  마무리 차기만 느리게 여러 쪽에서. walk:front, walk:side 는 걸음만
        with tempfile.TemporaryDirectory() as d:
            print("\n".join(run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", godot(), "--path", str(pack(tempfile.mkdtemp(), o.res)), "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy", "--fixed-fps", "30", "--write-movie", f"{d}/a.avi", "res://pixel/move/Play.tscn", "--", *("--" + o.what).split(":")], o.limit)))
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", "0.1", "-i", f"{d}/a.avi", "-an", "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", o.play], check=True)
        return
    if o.what == "pack": print(pack(o.play, o.res, False)); return
    here = pack(tempfile.mkdtemp(), "1600x560" if o.what == "poses" else o.res)
    if o.what == "poses":
        f = Path(tempfile.mkdtemp()) / "a.png"; print("\n".join(run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", godot(), "--path", str(here), "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy", "--fixed-fps", "30", "--write-movie", str(f), "res://pixel/move/Play.tscn", "--", "--poses", o.play], 60))); os.replace(sorted(f.parent.glob("*.png"))[-1], o.out); return
    base = [godot(), "--path", str(here)]; tail = ["res://pixel/move/Play.tscn", "--", "--play", o.play]; t0 = time.time()
    said = run(base + ["--headless", "--fixed-fps", str(o.fps)] + tail, o.limit); print("\n".join(said))
    if o.what == "try": return
    if o.span: parts = [tuple(map(float, o.span.split(",")))]
    else: end = float(re.search(r"끝 ([\d.]+)", " ".join(said)).group(1)); parts = [(end * i / o.jobs, end * (i + 1) / o.jobs) for i in range(o.jobs)]
    with tempfile.TemporaryDirectory() as d:
        def one(i):
            a, b = parts[i]; raw = f"{d}/{i}.avi"; n0 = round(a * o.fps); n = round(b * o.fps) - n0
            e = run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", *base, "--rendering-method", "gl_compatibility", "--audio-driver", "Dummy", "--fixed-fps", str(o.fps), "--write-movie", raw, *tail, "--span", f"{a},{b + .1}"], o.limit)
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", raw, "-vf", f"trim=start_frame={n0}:end_frame={n0 + n},setpts=PTS-STARTPTS", "-af", f"atrim={n0 / o.fps}:{(n0 + n) / o.fps},asetpts=PTS-STARTPTS", "-c:v", "libx264", "-crf", "18", "-pix_fmt", "yuv420p", "-c:a", "pcm_s16le", f"{d}/{i}.mkv"], check=True); os.remove(raw); return e
        with ThreadPoolExecutor(o.jobs) as pool:
            for e in pool.map(one, range(len(parts))): print("\n".join(x for x in e if "몰기" not in x), end="")
        Path(f"{d}/l.txt").write_text("".join(f"file '{d}/{i}.mkv'\n" for i in range(len(parts))))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", f"{d}/l.txt", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", o.out], check=True)
    print(f"{o.out} {time.time() - t0:.0f}초")


if __name__ == "__main__": main()
