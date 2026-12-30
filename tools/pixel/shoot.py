"""도트 상점가를 창 없이 찍고 걸어 본다. 먼저 draw.py 로 그림을 찍어 둔다.
    python3 tools/pixel/shoot.py still 폴더 "이름:눈x,y,z:보는x,y,z:각:문0~1:펼침0~1:시각:가게" …   여러 장은 나란히(--jobs)
    python3 tools/pixel/shoot.py film 폴더 가게이름      가게 파일의 FILM 을 따라 걷는 영상(mp4)
    python3 tools/pixel/shoot.py walk 가게이름 …         가게 파일의 WALK 를 자판으로 걸어 들어갔다 나온다(그림 없음)
--res 960x540, --jobs 3(한 벌이 램 3GB 안팎), 그 밖의 인자(--rough 같은 것)는 게임에 그대로 넘긴다."""
import argparse, os, re, shutil, socket, subprocess, sys, threading
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]; GAME = ROOT / "game"; MAC = sys.platform == "darwin"


def godot():
    for p in (os.environ.get("GODOT"), Path.home() / "Downloads/Godot.app/Contents/MacOS/Godot", "/opt/godot/Godot_v4.8-stable_linux.x86_64", shutil.which("godot")):
        if p and Path(p).is_file(): return str(p)
    sys.exit("Godot 4.8 을 못 찾았다. 환경변수 GODOT 에 실행 파일 자리를 적는다(클라우드는 tools/setup_godot.sh).")


def drain(s):
    try:
        with s.accept()[0] as c:
            while c.recv(65536): pass
    except OSError: pass


def game(args, res, limit, fps=15):
    """한 벌 켜서 끝날 때까지. 맥은 tools/agent/render.py 처럼 창 없이(내장 화면) 켠다."""
    tail = ["--rendering-method", "forward_plus", "--audio-driver", "Dummy", "--resolution", res, "--fixed-fps", str(fps), "res://pixel/Street.tscn", "--", *args]
    env = dict(os.environ)
    with socket.socket() as s:
        if MAC:
            s.bind(("127.0.0.1", 0)); s.listen(1); threading.Thread(target=drain, args=(s,), daemon=True).start()
            cmd = [godot(), "--path", str(GAME), "--embedded", "--display-driver", "embedded", "--wid", "1", "--editor-pid", str(os.getpid()), "--ignore-error-breaks", "--remote-debug", f"tcp://127.0.0.1:{s.getsockname()[1]}", *tail]
        else:
            lvp = Path("/usr/share/vulkan/icd.d/lvp_icd.json")
            if lvp.exists() and not Path("/dev/dri").exists(): env["VK_ICD_FILENAMES"] = str(lvp)      # 그래픽카드가 없는 클라우드
            cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", godot(), "--path", str(GAME), *tail]
        try: r = subprocess.run(cmd, env=env, timeout=limit, capture_output=True, text=True, errors="replace")
        except subprocess.TimeoutExpired: return "시간 초과"
    return "\n".join(re.findall(r"^.*(?:SCRIPT ERROR|Parse Error|SHADER ERROR|Invalid).*(?:\n.*){0,2}", r.stdout + r.stderr, re.M)[:6])


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("what", choices=("still", "film", "walk")); p.add_argument("args", nargs="+"); p.add_argument("--res"); p.add_argument("--jobs", type=int, default=3); p.add_argument("--fps", type=int, default=15); p.add_argument("--again", action="store_true", help="찍다 만 영상의 빠진 뒷부분만 이어 찍는다")
    o, extra = p.parse_known_intermixed_args()
    if o.what == "walk":
        return subprocess.run([godot(), "--headless", "--fixed-fps", "20" if "village" in o.args else "60", "--path", str(GAME), "--script", str(ROOT / "tools/pixel/walk.gd"), "--", *o.args, *extra], timeout=600).returncode
    out = Path(o.args[0]).resolve(); out.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(o.jobs) as pool:
        if o.what == "still": said = list(pool.map(lambda v: game(["--shots", str(out), v, *extra], o.res or "960x540", 240), o.args[1:]))
        else:
            name = o.args[1]; n = int(seconds(name) * o.fps); have = {int(q.stem[-4:]) for q in out.glob(f"{name}_*.jpg") if q.stat().st_size} if o.again else set()
            for old in out.glob(f"{name}_*.jpg"):
                if not o.again or not old.stat().st_size: old.unlink()      # 쓰다가 꺼져 빈 장이 남으면 영상이 거기서 끊긴다
            lack = [k for k in range(1, n) if k not in have]; step = max(1, -(-len(lack) // o.jobs)); jobs = []      # 한 벌은 from+1 부터 to-1 까지 남긴다
            for part in (lack[k:k + step] for k in range(0, len(lack), step)):
                a = part[0]
                for k, b in enumerate(part):
                    if k + 1 == len(part) or part[k + 1] != b + 1: jobs.append((a - 1, b + 1)); a = part[k + 1] if k + 1 < len(part) else a
            said = list(pool.map(lambda v: game(["--film", str(out), name, str(v[0]), str(v[1]), f"--fps={o.fps}", *extra], o.res or "1280x720", 3600, o.fps), jobs))
            got = sorted(out.glob(f"{name}_*.jpg")); first = int(got[0].stem[-4:]) if got else 0
            print(f"{len(got)}장 / {n}", *filter(None, said)); assert len(got) >= n - 1 and len(got) == int(got[-1].stem[-4:]) - first + 1, "빠진 장이 있다. 램이 모자라 꺼졌을 수 있다. --again 으로 채운다"
            if shutil.which("ffmpeg"): subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(o.fps), "-start_number", str(first), "-i", str(out / f"{name}_%04d.jpg"), "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(out / f"{name}.mp4")], check=True); print(out / f"{name}.mp4")
    for s in filter(None, said): print(s)
    return int(any(said))


def seconds(name):
    """영상 길이. 가게 파일의 FILM 이나 Film.gd 의 TAKES 에서 마지막 시각을 읽는다."""
    own = GAME / f"pixel/shops/{name.capitalize()}.gd"      # 파일 이름이 업종과 다른 가게(Arcade 는 game)는 안에 적힌 trade 로 찾는다
    if not own.exists(): own = next((f for f in (GAME / "pixel/shops").glob("*.gd") if f'trade = "{name}"' in f.read_text()), own)
    text = own.read_text() if own.exists() else ""
    part = text[text.index("const FILM"):].split("}")[0] if "const FILM" in text else (GAME / "pixel/Film.gd").read_text().split(f'"{name}":[[', 1)[1].split("]]")[0]
    return max(float(v) for v in re.findall(r"\[(\d+\.?\d*),\s*Vector3", "[" + part))


if __name__ == "__main__": sys.exit(main())
