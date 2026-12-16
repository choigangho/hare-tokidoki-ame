"""현재 작업 트리의 인계 메모와 Git 변경 요약. Python 표준 라이브러리만 사용."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]


def git(*args):
    return subprocess.check_output(
        ["git", "--literal-pathspecs", "-c", "core.quotePath=false", *args],
        cwd=ROOT, text=True
    ).rstrip("\n")


def overlaps(paths, previous):
    for path in map(Path, paths):
        for other in map(Path, previous):
            if path == other or path in other.parents or other in path.parents:
                return True
    return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--save", metavar="작업명")
    action.add_argument("--close", metavar="작업명")
    for field in ("done", "check", "next"):
        parser.add_argument("--" + field)
    parser.add_argument("paths", nargs="*", help="저장소 루트 기준 파일 또는 폴더")
    args = parser.parse_args()
    if any(Path(p).is_absolute() or ".." in Path(p).parts or not p for p in args.paths):
        parser.error("저장소 안의 상대 경로만 지정")
    name = args.save if args.save is not None else args.close
    if name is not None and not (1 <= len(name) <= 48 and name.replace("-", "").replace("_", "").isalnum()):
        parser.error("작업명은 글자·숫자·붙임표·밑줄로 1~48자")
    fields = [args.done, args.check, args.next]
    if args.save and (not args.paths or not all(v and v.strip() for v in fields)):
        parser.error("저장 시 --done, --check, --next와 담당 경로 필요")
    if not args.save and any(v is not None for v in fields):
        parser.error("메모 내용은 --save와 함께 사용")
    if args.close and args.paths:
        parser.error("종료할 때는 작업명만 지정")
    folder = ROOT / "docs" / "work" / ".local"
    head = git("rev-parse", "HEAD")
    branch = git("rev-parse", "--abbrev-ref", "HEAD")
    if name:
        path = folder / (name + ".json")
        if args.close:
            if not path.is_file():
                parser.error("해당 인계 메모 없음")
            path.unlink()
            print("인계 종료", name)
            return
        folder.mkdir(parents=True, exist_ok=True)
        data = dict(head=head, branch=branch, paths=args.paths, fields=fields)
        with tempfile.NamedTemporaryFile("w", dir=folder, delete=False, encoding="utf8") as out:
            json.dump(data, out, ensure_ascii=False)
        os.replace(out.name, path)
    print(branch, head[:8])
    for note in sorted(folder.glob("*.json")):
        data = json.loads(note.read_text(encoding="utf8"))
        if args.paths and not overlaps(args.paths, data["paths"]):
            continue
        stale = data["head"] != head or data["branch"] != branch
        print(note.stem, *data["paths"], "· 기준 변경, 재확인" if stale else "")
        if args.save and note != path:
            print("  담당 경로 겹침 · 수정 전 조율")
        for label, value in zip(("진행", "검사", "다음"), data["fields"]):
            print(" ", label, value)
    print(git("log", "-3", "--oneline", "--", *args.paths))
    changes = git("status", "--porcelain=v1", "--untracked-files=normal", "--", *args.paths).splitlines()
    visible = [s for s in changes if not s.endswith((".import", ".uid"))]
    print(f"변경 {len(changes)}건 중 import·uid {len(changes)-len(visible)}건")
    for line in visible[:12]:
        print(line)
    if len(visible) > 12:
        print("나머지", len(visible)-12, "건은 경로를 좁혀 확인")


if __name__ == "__main__":
    main()
