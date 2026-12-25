"""볼 자리를 PR 에 적고, 합쳐진 것을 촬영하는 컴퓨터가 모아 찍고, 돌아온 그림을 원본과 견준다(docs/world/SHOTS.md).

    클라우드  python3 tools/photo/order.py add 텃밭골목 N032:225 N073:90,180 --rain N073:90 --see "높인 울타리"
    촬영 PC   python tools/photo/order.py line --go --bench export/bench     합쳐진 주문을 모아 찍고 20MB 아래로 묶는다
              python tools/photo/order.py sent line_ab12cd34_1.zip --bench export/bench     공유 폴더에 올린 뒤에
    클라우드  python3 tools/photo/order.py sheet line_ab12cd34_1.zip     원본 | 전 | 후 를 붙이고 다른 곳을 짚는다

주문은 docs/world/shots/이름.txt 이고 main 에 합쳐져야 읽는다. 줄은 정해진 칸의 숫자와 낱말만 받고, 꼴이 다르면 건너뛴다.
"""
import argparse
from datetime import datetime
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
from tempfile import TemporaryDirectory
import time
import zipfile

ROOT = Path(__file__).resolve().parents[2]
ASKS = "docs/world/shots"
SHARE = Path("/mnt/project-files")
KINDS = "clear cloudy drizzle baiu shower typhoon after dusk dawn morning night fog".split()   # weather/Weather.gd
FILE_MOST, RUN_MOST = 12, 24          # 주문 하나와 한 번에 찍는 장수의 상한
NUM = r"-?\d{1,4}(?:\.\d{1,3})?"
LINE = re.compile(rf"([0-9A-Za-z가-힣_]{{1,60}}) ({NUM}) ({NUM}) (=?{NUM}) ({NUM}) ({NUM}) ({NUM}) ([a-z]+) ({NUM})(?: rooms=[01])?(?: lamp_air=[01])?(?: glass=[01])?")
BUNDLE = 18_500_000


def read(text, where):
    """주문 글에서 꼴이 맞는 줄만. 나머지는 적어 두고 버린다."""
    out = []
    for raw in text.splitlines():
        line = " ".join(raw.partition("#")[0].split())
        if not line:
            continue
        m = LINE.fullmatch(line)
        fov, hour = (float(m[7]), float(m[9])) if m else (0, 0)
        if not m or m[8] not in KINDS or not 10 <= fov <= 120 or not 0 <= hour < 24:
            print(f"[주문] 꼴이 맞지 않아 건너뜀: {where}: {raw[:80]!r}")
        elif len(out) == FILE_MOST:
            print(f"[주문] {where}: {FILE_MOST}장이 넘어 나머지는 버림")
            break
        else:
            out.append(line)
    return out


# ── 클라우드: 주문 적기 ──

def known():
    """지금까지 찍은 자리. 나중 목록이 이긴다."""
    files = [*SHARE.glob("shots/*/*shots*.txt"), SHARE/"shots/town_shots.txt"]
    lines = {}
    for path in sorted((p for p in files if p.is_file()), key=lambda p: p.stat().st_mtime):
        for raw in path.read_text(encoding="utf-8").splitlines():
            part = raw.split()
            m = re.match(r"(N\d{3})_h(\d{3})_", part[1]) if len(part) >= 10 and raw[0] != "#" else None
            if m:
                lines.setdefault(m[1], {})[int(m[2])] = part[1:10]
    for path in sorted((ROOT/ASKS).glob("*.txt")):
        for line in read(path.read_text(encoding="utf-8"), path.name):
            m = re.match(r"(N\d{3})_h(\d{3})_", line)
            if m:
                lines.setdefault(m[1], {})[int(m[2])] = line.split()
    return lines


def add(options):
    lines = known()
    out = []
    for kind, hour, spots in (("clear", "13", options.spots), ("baiu", "13", options.rain)):
        for spot in spots:
            name, _, ways = spot.partition(":")
            if name not in lines or not ways:
                sys.exit(f"{spot}: 찍은 적이 없는 지점이거나 방향이 없음. tools/photo/spots.py --points {name} 으로 자리를 구해 직접 적으세요")
            for way in map(int, ways.split(",")):
                near = lines[name]
                # 적힌 적 없는 방향은 같은 지점의 다른 줄에서 자리와 방위 차이를 가져온다
                base = near.get(way) or list(near.values())[-1]
                was = int(re.search(r"_h(\d{3})_", base[0])[1])
                trust = re.search(r"_h\d{3}_([a-z])(?:_|$)", base[0])
                turn = (float(base[4])-was+way) % 360
                out.append(" ".join((f"{name}_h{way:03d}_{trust[1] if trust else 'a'}_{kind}_{hour}", *base[1:4], f"{turn:g}", "0", "90", kind, hour)))
    if len(options.rain) > 1 or any("," in r for r in options.rain):
        sys.exit("비 오는 날은 바닥을 새로 고친 구역에서 한 장만")
    if not 0 < len(out) <= FILE_MOST:
        sys.exit(f"한 주문은 1~{FILE_MOST}장. 고친 것이 보이는 방향만 고르세요(지금 {len(out)}장)")
    if not re.fullmatch(r"[0-9A-Za-z가-힣_-]{1,40}", options.name):
        sys.exit("주문 이름은 한글, 영문, 숫자, _ 와 - 만")
    path = ROOT/ASKS/f"{options.name}.txt"
    path.parent.mkdir(exist_ok=True)
    path.write_text("".join(f"# {s}\n" for s in options.see)+"# 이름 x z 눈높이 방위 위아래 화각 날씨 시각\n"+"\n".join(out)+"\n", encoding="utf-8")
    print(path.read_text(encoding="utf-8")+f"→ {path.relative_to(ROOT)} 를 PR 에 함께 커밋하세요")


# ── 촬영 PC ──

def store(bench):
    """git 은 저장소 맨 위에서 부른다. 안쪽 폴더에서 부르면 경로가 어긋나 주문을 못 찾는다."""
    top = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"], cwd=bench, check=True, capture_output=True, encoding="utf-8").stdout.strip())

    def git(*args):
        return subprocess.run(["git", "-c", "core.quotepath=off", "-c", "core.autocrlf=false", *args], cwd=top, check=True, capture_output=True, encoding="utf-8").stdout
    return git


def asked(git, main, days):
    """main 에 있는 주문. 같은 이름의 그림은 나중 주문만 남긴다. 이름 → (줄, 주문한 커밋)"""
    out = {}
    files = [f for f in git("ls-tree", "-r", "--name-only", "-z", main, "--", ASKS).split("\0") if f.endswith(".txt")]
    dated = sorted((*git("log", "-1", "--first-parent", "--format=%ct %H", main, "--", f).split(), f) for f in files)
    for when, commit, name in dated:
        if time.time()-int(when) > days*86400:
            continue
        for line in read(git("show", f"{main}:{name}"), name):
            out[line.split()[0]] = (line, commit)
    return out


def taken(bench):
    """줄마다 남긴 목록과 실제 그림에서 이미 찍은 (이름, 주문한 커밋)"""
    out = set()
    for note in bench.glob("out/line_*/list.json"):
        out |= {(name, commit) for name, commit in json.loads(note.read_text(encoding="utf-8")).items()
                if (note.parent/f"{name}.jpg").is_file()}
    return out


def groups(lines, reach=16., most=8):
    """한 번 켜서 이어 찍을 가까운 자리끼리"""
    left, out = list(lines), []
    while left:
        at = [float(v) for v in left[0].split()[1:3]]
        near = [s for s in left if math.dist(at, [float(v) for v in s.split()[1:3]]) < reach][:most]
        out.append(sorted(near, key=lambda s: (s.split()[7], s.split()[1:3])))
        left = [s for s in left if s not in near]
    return out


def differing(git, folder, main):
    """푼 파일이 저장소의 것과 한 글자까지 같은지. 재질과 소품이 말없이 빠진 채 찍는 일을 막는다."""
    out = []
    for row in git("ls-tree", "-r", "-z", main, "--", "game", "tools").split("\0"):
        if row:
            kind, name = row.split("\t", 1)
            path = folder/name
            raw = path.read_bytes() if path.is_file() else b""
            if hashlib.sha1(b"blob %d\0" % len(raw)+raw).hexdigest() != kind.split()[2]:
                out.append(name)
    return out


def town(git, bench, main, old):
    """찍을 마을을 main 으로 맞춘다. 굽지는 않고 구운 묶음을 받아 쓴다. 준비가 안 되면 까닭을 말하고 거짓."""
    folder = bench/"line"
    mark = folder/"main.txt"      # 풀기를 끝낸 뒤에만 적는다
    was, plain = (mark.read_text(encoding="utf-8").split()+["", ""])[:2] if mark.is_file() else ("", "")
    if not was:
        # 저장소에 없는 재질, 설정, 압축한 그림은 쓰던 마을에서 한 번만 가져온다
        if not old or not (old/"game/generated").is_dir():
            print("[주문] 처음에는 지금 쓰는 마을 폴더를 --from 으로 알려 주세요")
            return False
        for name in ("game/assets/fab", "game/generated", "game/.godot"):
            if (old/name).is_dir():
                shutil.copytree(old/name, folder/name, dirs_exist_ok=True)
        if (old/"game/override.cfg").is_file():
            shutil.copy2(old/"game/override.cfg", folder/"game/override.cfg")
    # 줄 끝을 CRLF 로 바꿔 풀면 셰이더 글을 찾아 바꾸는 곳이 어긋난다. lf 표시가 없는 옛 폴더는 같은 판이라도 다시 푼다
    if was != main or plain != "lf":
        with TemporaryDirectory(dir=bench) as scratch:
            bundle = Path(scratch)/"main.tar"
            git("archive", "--format=tar", "-o", str(bundle), main, "game", "tools")
            # 가져오기가 고친 추적 파일(prints/*.import 등)도 새 판 것으로 덮인다
            with tarfile.open(bundle) as tar:
                tar.extractall(folder, filter="data")
        if was:
            for name in git("diff", "--name-only", "--no-renames", "--diff-filter=D", "-z", was, main, "--", "game", "tools").split("\0"):
                if name:
                    (folder/name).unlink(missing_ok=True)
        bad = differing(git, folder, main)
        if bad:
            print(f"[주문] 푼 파일 {len(bad)}개가 저장소와 달라 멈춤:", *bad[:5])
            return False
        mark.write_text(main+" lf", encoding="utf-8")
    env = dict(os.environ, PYTHONUTF8="1", HARE_SHELF=str(bench.parent/"bake"))
    work = folder/"tools/world"
    names = subprocess.run([sys.executable, "shelf.py"], cwd=work, env=env, check=True, capture_output=True, encoding="utf-8").stdout.split()
    test = "import shelf;print(*(k for k in shelf.SOURCES if not shelf.sound(shelf.OUT,k,shelf.key(k))))"
    lack = subprocess.run([sys.executable, "-c", test], cwd=work, env=env, check=True, capture_output=True, encoding="utf-8").stdout.split()
    away = [n for n in names if n.split("-")[0] in lack and not (bench.parent/"bake"/n).is_file()]
    if away:
        print("[주문] 구운 묶음이 없음. 공유 폴더 bake/ 에서 받아", bench.parent/"bake", "에 두고 다시 실행하세요. pictures-*.tar 도 가장 새것이 없으면 함께:", *away)
        return False
    if lack:
        # bake.py 를 부르면 묶음이 어긋났을 때 새로 굽기 시작하므로 받는 일만 한다
        take = "import shelf,sys;good=[shelf.ready(k,shelf.key(k)) for k in shelf.SOURCES];shelf.pictures();sys.exit(not all(good))"
        if subprocess.run([sys.executable, "-c", take], cwd=work, env=env).returncode:
            print("[주문] 구운 묶음을 쓰지 못함. 다시 받아 보세요:", *names)
            return False
    return True


def shell(order, **more):
    return subprocess.run(["powershell", "-NoProfile", "-Command", "[Console]::OutputEncoding=[Text.Encoding]::UTF8; "+order],
                          stdin=subprocess.DEVNULL, encoding="utf-8", errors="replace", **more)


def said(path):
    return "'"+str(path).replace("'", "''")+"'"


def block(path):
    return f"& ([scriptblock]::Create((Get-Content -LiteralPath {said(path)} -Raw -Encoding UTF8)))"


def turning(queue):
    """줄을 도는 스크립트가 켜져 있는가. 알 수 없으면 켜져 있는 것으로 보아 두 번 켜지 않는다."""
    look = (f"@(Get-CimInstance Win32_Process -ErrorAction Stop | Where-Object {{ $_.ProcessId -ne $PID -and $_.Name -match '^(powershell|pwsh)' "
            f"-and $_.CommandLine -like '*{queue.name}*' }}).Count")
    found = shell(look, capture_output=True)
    return found.returncode != 0 or found.stdout.strip() != "0"


def left(bench):
    """orders.txt 에 있고 done.txt 에 없는 줄의 이름"""
    listed, over = ((bench/n).read_text(encoding="utf-8-sig").splitlines() if (bench/n).is_file() else [] for n in ("orders.txt", "done.txt"))
    over = {s.strip() for s in over}
    return [n for s in listed if "|" in s and s[0] != "#" and (n := s.split("|")[0]) not in over]


def go(bench, queue):
    """남은 줄이 있으면 끝까지 돈다. 이미 돌고 있으면 새 줄을 그쪽이 집어 가는지만 보고, 막 꺼졌으면 이어 켠다."""
    if not queue.is_file():
        sys.exit(f"[주문] 줄을 도는 스크립트가 없음: {queue}")
    for wait in range(10):
        if not left(bench):
            break
        if not turning(queue):
            print("[주문] 줄을 켬", flush=True)
            shell(block(queue))
            break
        time.sleep(10)
    else:
        print("[주문] 줄이 이미 돌고 있어 새로 켜지 않음. 끝나면 pack 을 부르세요")
        return
    if left(bench):
        print("[주문] 남은 줄이 있음. 까닭은 out/queue.log 에:", *left(bench))
    pack(bench)


def prepare(bench, quiet):
    """새 자료를 엔진에 들인다. 램, 디스크, 온도 선과 낮은 우선순위는 그 컴퓨터의 quiet2.ps1 이 지킨다."""
    told = shell(f"{block(quiet)} -Base {said(bench/'line')} -Log {said(bench/'out/line_import.log')} -Plain '--headless --import' -Cap 0 -Limit 600",
                 capture_output=True).stdout
    print(told.strip())
    return any(s.startswith("끝남") for s in told.splitlines())


def line(options):
    bench = options.bench.resolve()
    queue = options.queue or bench/"queue6.ps1"
    waiting = left(bench)
    if waiting and not options.dry:
        # 찍는 도중에 마을을 바꾸면 안 된다
        print("[주문] 아직 남은 줄이 있어 새 주문은 다음에:", *waiting)
        if options.go:
            go(bench, queue)
        return
    git = store(bench)
    git("fetch", "origin", "main")
    main = git("rev-parse", "origin/main").strip()
    done = taken(bench)
    todo = {name: (text, commit) for name, (text, commit) in asked(git, main, options.days).items() if (name, commit) not in done}
    if not todo:
        print("[주문] 새로 찍을 것이 없음")
        return
    if len(todo) > options.most:
        print(f"[주문] {len(todo)}장 가운데 {options.most}장만. 나머지는 다음 줄에")
        todo = dict(list(todo.items())[:options.most])
    for name, (text, commit) in todo.items():
        print(f"  {commit[:8]} {name}")
    if options.dry:
        return
    quiet = options.quiet or bench/"quiet2.ps1"
    if not quiet.is_file():
        sys.exit(f"[주문] 조용히 켜는 스크립트가 없음: {quiet}")
    if not town(git, bench, main, options.old):
        sys.exit(3)
    (bench/"out").mkdir(exist_ok=True)
    if not prepare(bench, quiet):
        sys.exit("[주문] 가져오기를 끝내지 못해 줄을 더하지 않음. 자리가 나면 다시 실행하세요")
    label = f"line_{main[:8]}"
    out = bench/"out"/label
    out.mkdir(parents=True, exist_ok=True)
    note = out/"list.json"
    old = json.loads(note.read_text(encoding="utf-8")) if note.is_file() else {}
    # 같은 main 에서 다시 부르면 못 찍은 것만 새 이름의 줄로 넣는다
    turn = datetime.now().strftime("%H%M%S")
    shots, rows = [], []
    for i, group in enumerate(groups([text for text, _ in todo.values()]), 1):
        key = f"{label}_{turn}_{i}"
        shots += [f"{key} {s}" for s in group]
        rows.append(f"{key}|{bench/'line'}|res://tests/Shots.gd|--list {out/f'shots_{turn}.txt'} --out {out} --group {key} --near 45 --fine-detail"
                    f"|{420+60*len(group)}|360|{out}")
    (out/f"shots_{turn}.txt").write_text("\n".join(shots)+"\n", encoding="utf-8")
    note.write_text(json.dumps(old | {name: commit for name, (_, commit) in todo.items()}, ensure_ascii=False, indent=1), encoding="utf-8")
    orders = bench/"orders.txt"
    before = orders.read_text(encoding="utf-8-sig") if orders.is_file() else ""
    orders.write_text(before.rstrip("\n")+("\n" if before.strip() else "")+"\n".join(rows)+"\n", encoding="utf-8")
    print(f"[주문] {len(shots)}장을 {len(rows)}줄로 더함", flush=True)
    if options.go:
        go(bench, queue)


def pack(bench):
    """아직 묶지 않은 그림을 묶고, 올렸다고 적지 않은 묶음을 모두 알린다."""
    done = taken(bench)
    for note in sorted(bench.glob("out/line_*/list.json"), key=lambda p: p.stat().st_mtime):
        folder, half = note.parent, note.parent/"half.zip.part"
        bundles = sorted(folder.glob("line_*.zip"))
        past = {Path(n).stem for path in bundles for n in zipfile.ZipFile(path).namelist()}
        parts, size = [], BUNDLE
        for path in sorted(folder.glob("*.jpg")):
            if path.stem not in past:
                if size+path.stat().st_size > BUNDLE:
                    parts, size = [*parts, []], 0
                parts[-1].append(path)
                size += path.stat().st_size
        for number, part in enumerate(parts, len(bundles)+1):
            with zipfile.ZipFile(half, "w") as z:
                for path in part:
                    z.write(path, f"{folder.name}/{path.name}")
            bundles.append(half.replace(folder/f"{folder.name}_{number}.zip"))
        for path in sorted(folder.glob("*.log")):
            wrong = [s.strip() for s in path.read_text(encoding="utf-8", errors="replace").splitlines() if re.search(r"SHADER ERROR|ERROR: \[(shader|town)\]", s)]
            if wrong:
                print(f"[주문] 재질이나 소품이 빠졌을 수 있음. {path.name}:", *dict.fromkeys(wrong[:3]))
        sent = folder/"sent.txt"
        up = sent.read_text(encoding="utf-8").split() if sent.is_file() else []
        for path in bundles:
            if path.name not in up:
                print("[주문] 올릴 묶음", path)
        missing = [n for n, commit in json.loads(note.read_text(encoding="utf-8")).items() if (n, commit) not in done]
        if missing:
            print(f"[주문] {folder.name} 못 찍음:", *missing)


def sent(options):
    """공유 폴더에 올린 것을 확인한 묶음만 적는다. 적지 않은 묶음은 다음 pack 에 다시 나온다."""
    for name in options.bundles:
        name = Path(name).name
        found = list(options.bench.resolve().glob(f"out/line_*/{name}")) if re.fullmatch(r"line_[0-9a-f]{8}_\d+\.zip", name) else []
        if not found:
            sys.exit(f"[주문] 그런 묶음이 없음: {name}")
        with (found[0].parent/"sent.txt").open("a", encoding="utf-8") as file:
            file.write(name+"\n")


# ── 클라우드: 견주기 ──

def members(paths):
    for path in paths:
        try:
            with zipfile.ZipFile(path) as z:
                yield path, z.namelist()
        except (OSError, zipfile.BadZipFile):
            print("[견줌] 열지 못함", path.name)


def sheet(options):
    from tone import same
    news = [p if p.is_file() else SHARE/p for p in options.bundles]
    out = options.out or SHARE/"shots"/f"{news[0].stem}_견줌"
    with TemporaryDirectory() as scratch:
        home = Path(scratch)
        folders = {k: home/k for k in ("after", "before", "photos")}
        for f in folders.values():
            f.mkdir()

        def take(path, inside, folder):
            with zipfile.ZipFile(path) as z:
                (folder/Path(inside).name).write_bytes(z.read(inside))

        for path, names in members(news):
            for n in names:
                if n.endswith(".jpg"):
                    take(path, n, folders["after"])
        want = {same(p.name) for p in folders["after"].iterdir()}
        points = {m[0]+"_p+00.jpg" for n in want if (m := re.match(r"N\d{3}_h\d{3}", n))}
        first = min(p.stat().st_mtime for p in news)
        shot = [p for p in SHARE.glob("*.zip") if re.match(r"(order|ready|line|town)_?\w*\d", p.name) and p not in news and p.stat().st_mtime < first]
        for path, names in members(sorted(shot, key=lambda p: p.stat().st_mtime)):
            for n in names:
                if n.endswith(".jpg") and same(Path(n).name) in want:
                    take(path, n, folders["before"])
        for path, names in members([*SHARE.glob("*거리사진원본*.zip"), *SHARE.glob("east_ref_photos_*.zip")]):
            for n in names:
                if Path(n).name in points:
                    take(path, n, folders["photos"])
                    points.discard(Path(n).name)
            if not points:
                break
        hide = SHARE/"shots/hide.txt"
        subprocess.run([sys.executable, Path(__file__).with_name("tone.py"), "--photos", folders["photos"], "--before", folders["before"],
                        "--after", folders["after"], "--out", out, *(["--hide", hide] if hide.is_file() else [])], check=True)
    print("→", out)


def main():
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    jobs = parser.add_subparsers(required=True)
    p = jobs.add_parser("add", help="PR 에 넣을 주문 파일을 만든다")
    p.add_argument("name")
    p.add_argument("spots", nargs="*", help="N073:90,180 처럼 지점과 원본 방위. 맑은 날 13시")
    p.add_argument("--rain", nargs="*", default=[], help="바닥을 새로 고쳤을 때만 한 장")
    p.add_argument("--see", action="append", default=[], help="볼 것")
    p.set_defaults(run=add)
    for name, run, text in (("line", line, "합쳐진 주문을 줄에 더한다"), ("pack", lambda o: pack(o.bench.resolve()), "찍은 그림을 묶는다"),
                            ("sent", sent, "올린 묶음을 적는다")):
        p = jobs.add_parser(name, help=text)
        p.add_argument("--bench", type=Path, default=ROOT/"export/bench")
        p.set_defaults(run=run)
        if name == "sent":
            p.add_argument("bundles", nargs="+")
        if name == "line":
            p.add_argument("--go", action="store_true", help="줄이 쉬고 있으면 켜서 끝까지 찍고 묶는다")
            p.add_argument("--queue", type=Path, help="줄을 도는 스크립트. 기본은 bench 의 queue6.ps1")
            p.add_argument("--from", dest="old", type=Path, help="처음 한 번, 재질과 구운 자료를 가져올 쓰던 마을 폴더")
            p.add_argument("--quiet", type=Path, help="게임을 조용히 켜는 스크립트. 기본은 bench 의 quiet2.ps1")
            p.add_argument("--days", type=float, default=3., help="이보다 오래된 주문은 보지 않는다")
            p.add_argument("--most", type=int, default=RUN_MOST, choices=range(1, RUN_MOST+1), metavar=f"1~{RUN_MOST}")
            p.add_argument("--dry", action="store_true", help="무엇을 찍을지만 본다")
    p = jobs.add_parser("sheet", help="돌아온 묶음을 원본과 견준다")
    p.add_argument("bundles", type=Path, nargs="+")
    p.add_argument("--out", type=Path)
    p.set_defaults(run=sheet)
    options = parser.parse_args()
    options.run(options)


if __name__ == "__main__":
    main()
