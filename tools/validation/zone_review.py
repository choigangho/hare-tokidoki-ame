"""구간 재개, 검사 로그 요약, 캐시 확인 및 변경 화면 대조. 원본과 게임 파일은 읽기 전용."""
import argparse
import csv
import hashlib
import json
import math
import subprocess
import time
from datetime import datetime, timezone
import re
from pathlib import Path

WORLD = Path(__file__).resolve().parents[2] / "docs/world"


CACHE = Path.home() / ".cache/onomichi"


def inventory(points, verify):
    """드라이브 색인과 현장 목록을 대조한다. 원본 데이터와 ID는 저장소에 넣지 않는다."""
    with (CACHE / "index.csv").open(encoding="utf-8-sig") as f:
        rows = list(csv.DictReader(f))
    with (CACHE / "drive.tsv").open(encoding="utf-8") as f:
        sizes = {name: int(size) for name, _, size in csv.reader(f, delimiter="\t")}
    if len(rows) != len(sizes) or {Path(row["file"]).name for row in rows} != sizes.keys():
        raise SystemExit("원본 색인과 드라이브 목록 불일치")
    if points:
        unknown = set(points) - {row["point"] for row in rows}
        if unknown:
            raise SystemExit(f"목록에 없는 지점 {sorted(unknown)}")
    count = total = 0
    problems = []
    for row in rows:
        if points and row["point"] not in points:
            continue
        name = Path(row["file"]).name
        path = CACHE / "photos" / name
        count += 1
        try:
            if path.stat().st_size != sizes[name]:
                raise ValueError("크기 불일치")
            if verify:
                from PIL import Image
                with Image.open(path) as im:
                    if im.format != "JPEG" or im.size != (640, 640):
                        raise ValueError("형식 또는 해상도")
                    im.load()
            total += sizes[name]
        except (OSError, ValueError) as exc:
            problems.append((name, type(exc).__name__))
    print(f"원본 {count-len(problems)}/{count} · {total:,}B · 문제 {len(problems)}")
    for name, reason in problems[:5]:
        print(name, reason)
    return int(bool(problems))


GAME = WORLD.parents[1] / "game"


def fingerprint():
    digest = hashlib.sha256()
    for path in sorted([GAME / "main.tscn", GAME / "project.godot",
                        *(GAME / "world").rglob("*.gd"), *(GAME / "world").rglob("*.tscn")]):
        digest.update(str(path.relative_to(GAME)).encode() + b"\0")
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def zone_row(zone):
    with (WORLD / "coverage.csv").open(encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            if row["구간"] == zone:
                return row
        else:
            raise SystemExit("등록되지 않은 구간")


def history(zone):
    zone_row(zone)
    return CACHE / "reviews" / zone


def resume(zone, detail=False):
    print(" | ".join(zone_row(zone).values()))
    folder = history(zone)
    for kind in ("check", "pairs"):
        path = folder / (kind + ".json")
        if not path.exists():
            continue
        entry = json.loads(path.read_text(encoding="utf-8"))
        status = "실패" if entry["failed"] else "실행 성공"
        if kind == "check" and entry["fingerprint"] != fingerprint():
            status = "본편 변경 · 재검사 필요"
        if kind == "pairs":
            status += " · 이미지 생성 기록(육안 미판정)"
        print(entry["utc"], kind, status, entry["line"].splitlines()[0])
        if entry.get("next"):
            print("다음", entry["next"])
    if not detail:
        return
    sections = re.split(r"(?m)(?=^#{2,6} )", (WORLD / "README.md").read_text(encoding="utf-8"))
    for part in reversed(sections):
        if zone in part.split("\n", 1)[0]:
            print(part.strip()[:900])
            break


def analyze(raw):
    final = re.findall(r"(?m)^F6 routes (\d+) failures (\d+)\s*$", raw)
    errors = [s for s in raw.splitlines() if re.search(r"ERROR|FATAL|Exception|Traceback|CRASH", s, re.I)]
    if len(final) != 1 or errors or int(final[0][1]) or not int(final[0][0]):
        return 1, "\n".join(["검사 실패 또는 기록 불완전 " + str(final[-1:]), *errors[:3]])
    offsets = re.findall(r"(?m)^(\S+) offset \(([-.\d]+), ([-.\d]+)\)", raw)
    line = f"경로 {final[0][0]} · 실패 0"
    if offsets:
        peak, view = max((math.hypot(float(x), float(y)), name) for name, x, y in offsets)
        line += f" · 반올림 offset {len(offsets)}점 중 최대 {view} {peak:.1f}px"
    return 0, line


def record(folder, kind, start, failed, line, **metrics):
    folder.mkdir(parents=True, exist_ok=True)
    entry = dict(utc=datetime.now(timezone.utc).isoformat(timespec="seconds"),
                 elapsed_s=round(time.monotonic() - start, 3), failed=bool(failed),
                 line=line, **metrics)
    tmp = folder / f"{kind}-{time.time_ns()}.tmp"
    tmp.write_text(json.dumps(entry, ensure_ascii=False, indent=2), encoding="utf-8")
    tmp.replace(folder / (kind + ".json"))
    with (folder / "metrics.jsonl").open("a", encoding="utf-8") as f:
        print(json.dumps(dict(kind=kind, **entry), ensure_ascii=False), file=f)


def check(zone, next_step):
    folder = history(zone)
    folder.mkdir(parents=True, exist_ok=True)
    start = time.monotonic()
    snapshot = fingerprint()
    previous = folder / "check.json"
    if next_step is None and previous.is_file():
        next_step = json.loads(previous.read_text(encoding="utf-8")).get("next")
    try:
        result = subprocess.run(["godot", "--headless", "--path", str(GAME), "--", "--check"],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
        raw = result.stdout.decode("utf-8", errors="replace")
        failed, line = analyze(raw)
        if result.returncode:
            failed, line = 1, f"Godot 종료 코드 {result.returncode} · 전체 로그 확인"
    except subprocess.TimeoutExpired as exc:
        raw = (exc.stdout or b"").decode("utf-8", errors="replace")
        failed, line = 1, "Godot 검사 시간 초과"
    except OSError as exc:
        raw = str(exc)
        failed, line = 1, raw
    if fingerprint() != snapshot:
        failed, line = 1, "검사 중 본편 변경 · 재검사 필요"
    (folder / "check.log").write_text(raw, encoding="utf-8")
    record(folder, "check", start, failed, line, fingerprint=snapshot,
           raw_chars=len(raw), summary_chars=len(line)+1, next=next_step)
    print(line)
    return failed


def pairs(args):
    folder = history(args.zone) if args.zone else None
    start = time.monotonic()
    full_pixels = 0
    from PIL import Image, ImageChops
    missing = skipped = count = pixels = 0
    for key in dict.fromkeys(args.views):
        f6 = re.fullmatch(r"F6_(\d{3})_(0|-25)", key)
        if f6:
            pitch = "+00" if f6[2] == "0" else "-25"
            filename = f"N288_h{f6[1]}_p{pitch}.jpg"
        elif re.fullmatch(r"N\d{3}_\d{3}", key):
            filename = key.replace("_", "_h") + "_p-25.jpg"
        else:
            raise SystemExit("시점 예시 N216_045 또는 F6_135_0")
        source = args.folder / filename
        if not source.is_file():
            source = CACHE / "photos" / filename
        render = args.folder / (key + ".png")
        if not source.is_file() or not render.is_file():
            print(key, "누락", "원본" if not source.is_file() else "", "렌더" if not render.is_file() else "")
            missing += 1
            continue
        if not args.out:
            continue
        with Image.open(source) as a, Image.open(render) as b:
            if a.size != b.size:
                raise SystemExit(key + " 해상도 불일치")
            a, b = a.convert("RGB"), b.convert("RGB")
            full_pixels += 2*a.width*a.height
            old = args.previous / render.name if args.previous else None
            if old and old.is_file():
                with Image.open(old) as c:
                    if c.size == b.size:
                        box = ImageChops.difference(c.convert("RGB"), b).getbbox()
                        if not box:
                            skipped += 1
                            continue
                        x, y, r, d = box
                        crop = max(0,x-24), max(0,y-24), min(b.width,r+24), min(b.height,d+24)
                        a, b = a.crop(crop), b.crop(crop)
            pair = Image.new("RGB", (2*a.width, a.height))
            pair.paste(a)
            pair.paste(b, (a.width, 0))
            args.out.mkdir(parents=True, exist_ok=True)
            with (args.out / (key + "_pair.png")).open("xb") as f:
                pair.save(f, format="PNG")
            count += 1
            pixels += pair.width * pair.height
    line = f"시점 {len(set(args.views))} · 누락 {missing} · 동일 {skipped} · 비교 {count}쌍 {pixels}화소"
    if folder and args.out:
        record(folder, "pairs", start, missing, line, views=list(dict.fromkeys(args.views)),
               full_pixels=full_pixels, output_pixels=pixels, partial=bool(args.previous))
    print(line)
    return int(bool(missing))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subs = parser.add_subparsers(dest="action", required=True)
    cache = subs.add_parser("cache", help="지점별 원본 보유 및 크기 확인")
    cache.add_argument("points", nargs="*")
    cache.add_argument("--verify", action="store_true", help="JPEG 디코딩 검사")
    resume_cmd = subs.add_parser("resume")
    resume_cmd.add_argument("zone")
    resume_cmd.add_argument("--detail", action="store_true")
    check_cmd = subs.add_parser("check", help="전체 보행·기준점 검사와 구간별 요약 저장")
    check_cmd.add_argument("zone")
    check_cmd.add_argument("--next", help="다음에 확인할 항목")
    subs.add_parser("stats").add_argument("zone")
    subs.add_parser("summary").add_argument("log", type=Path)
    p = subs.add_parser("pairs", help="F6 또는 N 지점 P-25 원본과 렌더 확인")
    p.add_argument("--zone", help="비교 통계를 저장할 구간")
    p.add_argument("folder", type=Path)
    p.add_argument("views", nargs="+")
    p.add_argument("--out", type=Path, help="새 비교 폴더")
    p.add_argument("--previous", type=Path, help="동일 카메라의 이전 렌더 폴더. 중간 검수 전용")
    args = parser.parse_args()
    if args.action == "cache":
        return inventory(args.points, args.verify)
    if args.action == "resume":
        return resume(args.zone, args.detail)
    if args.action == "check":
        return check(args.zone, args.next)
    if args.action == "stats":
        for path in sorted(history(args.zone).glob("*.json")):
            print(path.stem, path.read_text(encoding="utf-8"))
        return
    if args.action == "summary":
        failed, line = analyze(args.log.read_text(encoding="utf-8", errors="replace"))
        print(line)
        return failed
    if (args.previous or args.zone) and not args.out:
        parser.error("--previous 또는 --zone에는 --out 필요")
    return pairs(args)


if __name__ == "__main__":
    raise SystemExit(main())
