#!/usr/bin/env python3
"""지적 게임 핀 읽기·답 적기(스레드용).

  python3 tools/review/pins.py                 열린 지적 목록(깃 가지 review-pins 를 받아 /tmp/hare-pins 에 풂)
  python3 tools/review/pins.py --all           닫힌 것까지
  python3 tools/review/pins.py --box x0,y0,x1,y1   설계 좌표(x 동, y 북) 상자 안만      --chunk 다3   조각 하나만
  python3 tools/review/pins.py --house B2373   그 집을 찍은 것만                       --json        기계가 읽게
  python3 tools/review/pins.py --dir 폴더      깃 말고 그 폴더를 읽음(시험)
  python3 tools/review/pins.py fix <id> "무엇을 고쳤나"       → tools/review/fixed/<id>.json (고친 커밋에 같이 git add)
  python3 tools/review/pins.py doing <id> "누가 하는 중"      → 같은 파일, status doing
화면은 <폴더>/shots/<id>.jpg (가운데 고리 = 찍은 자리). 좌표 at = 설계 m [x 동, y 북, z 위] → Godot (x, z, −y).
eye.tour = 그 자리에서 다시 보기: godot --path . -- --world=v11 --tour="<eye.tour>" --tour-out=/tmp/t
사용자가 게임에서 확인하면 pins/<id>.json 의 status 가 closed, "아직 이상" 이면 rejected 에 쌓이고 다시 열림(답 파일을 고쳐 쓰면 다시 '고쳤대요').
"""
import argparse, json, os, subprocess, sys, tarfile, io, datetime

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
FIXED = os.path.join(HERE, "fixed")
BR = "review-pins"


def fetch(out):
    r = subprocess.run(["git", "-C", REPO, "fetch", "-q", "origin", BR], capture_output=True, text=True)
    if r.returncode != 0:
        print(f"[pins] 가지 {BR} 를 못 받음(아직 보낸 적이 없을 수 있음): {r.stderr.strip()[:200]}", file=sys.stderr)
        return False
    os.makedirs(out, exist_ok=True)
    data = subprocess.run(["git", "-C", REPO, "archive", "FETCH_HEAD"], capture_output=True).stdout
    tarfile.open(fileobj=io.BytesIO(data)).extractall(out, filter="data")
    return True


def load(d):
    pins = []
    pd = os.path.join(d, "pins")
    for fn in sorted(os.listdir(pd)) if os.path.isdir(pd) else []:
        if fn.endswith(".json"):
            try:
                pins.append(json.load(open(os.path.join(pd, fn), encoding="utf-8")))
            except Exception as e:
                print(f"[pins] {fn} 못 읽음: {e}", file=sys.stderr)
    stamps = {}
    sp = os.path.join(d, "stamps.json")
    if os.path.exists(sp):
        stamps = json.load(open(sp, encoding="utf-8"))
    return pins, stamps


def answer(pid):
    p = os.path.join(FIXED, pid + ".json")
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else None


def state(p):
    s = p.get("status", "new")
    if s in ("closed", "gone"):
        return s
    a = answer(p["id"])
    if a and a.get("time") in p.get("rejected", []):
        return "reopened"          # 사용자가 "아직 이상" — fix 를 다시 적으면(시각이 바뀜) 게임에서 다시 '고쳤대요'
    if a:
        return a.get("status", "fixed")
    return "new"


def write_answer(pid, status, note):
    os.makedirs(FIXED, exist_ok=True)
    by = subprocess.run(["git", "-C", REPO, "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True, text=True).stdout.strip()
    a = dict(id=pid, status=status, note=note, by=by, time=datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"))
    p = os.path.join(FIXED, pid + ".json")
    json.dump(a, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"[pins] {os.path.relpath(p, REPO)} ← {status}: {note}\n       고친 커밋에 같이: git add -- {os.path.relpath(p, REPO)}")


def main():
    if len(sys.argv) >= 3 and sys.argv[1] in ("fix", "doing"):
        write_answer(sys.argv[2], "fixed" if sys.argv[1] == "fix" else "doing", " ".join(sys.argv[3:]))
        return
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dir"); ap.add_argument("--out", default="/tmp/hare-pins")
    ap.add_argument("--all", action="store_true"); ap.add_argument("--json", action="store_true")
    ap.add_argument("--box"); ap.add_argument("--chunk"); ap.add_argument("--house")
    a = ap.parse_args()
    d = a.dir
    if not d:
        d = a.out
        if not fetch(d):
            sys.exit(1)
    pins, stamps = load(d)
    rows = []
    for p in pins:
        st = state(p)
        if not a.all and st in ("closed", "gone"):
            continue
        x, y = p["at"][0], p["at"][1]
        if a.box:
            x0, y0, x1, y1 = [float(v) for v in a.box.split(",")]
            if not (min(x0, x1) <= x <= max(x0, x1) and min(y0, y1) <= y <= max(y0, y1)):
                continue
        if a.chunk and p.get("chunk") != a.chunk:
            continue
        if a.house and p.get("target", {}).get("house") != a.house:
            continue
        p["_state"] = st
        p["_shot"] = os.path.join(d, p["shot"]) if p.get("shot") else ""
        rows.append(p)
    if a.json:
        json.dump(dict(pins=rows, stamps=stamps), sys.stdout, ensure_ascii=False, indent=1)
        return
    print(f"지적 {len(rows)}개 (전체 {len(pins)}) · 합격 도장 조각: {', '.join(sorted(stamps)) or '없음'} · 폴더 {d}")
    for p in rows:
        t = p.get("target", {})
        print(f"\n{p['id']}  [{p['_state']}]  {p.get('kind_name', p.get('kind'))}  조각 {p.get('chunk', '')}  판 {p.get('build', '')}")
        print(f"  글: {p.get('text') or '(없음)'}")
        print(f"  곳: {p.get('say', '')}  at {p['at']}  땅에서 {p.get('above_ground', 0)} m  ({p.get('dist', 0)} m 앞에서 봄)")
        print(f"  물체: {t.get('layer', '')}/{t.get('slot', '')}  집 {t.get('house') or '-'}  길 {t.get('lane') or '-'}")
        print(f"  화면: {p['_shot']}   다시 보기 --tour=\"{p.get('eye', {}).get('tour', '')}\"")
        for l in p.get("log", []):
            print(f"  기록: {l}")


if __name__ == "__main__":
    main()
