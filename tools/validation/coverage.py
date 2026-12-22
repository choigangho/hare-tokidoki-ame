"""지도 구간과 사진 제작 기록을 대조한다. 원본 사진이나 치수는 복사하지 않는다."""
import argparse
import csv
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "tools/terrain/data"
REPORT = ROOT / "docs/world/coverage.csv"
FIELDS = ["구간", "상태", "촬영후보", "대조기록"]


def segments():
    lanes = json.loads((DATA / "lane_net.json").read_text())["edges"]
    roads = json.loads((DATA / "lanes_l2.json").read_text())["road_cl"]
    return {**{edge["id"]:edge["pts"] for edge in lanes},
            **{f"RD{i:03}":edge["pts"] for i,edge in enumerate(roads)}}


def update(index, paths, rows):
    with index.open(encoding="utf-8-sig") as f:
        cameras = {r["point"]:(float(r["game_x"]),float(r["game_y"])) for r in csv.DictReader(f)
                   if r["fov"]=="90" and r["pitch"]=="0" and r["heading"]=="0"}
    # 위치 오차와 평행 골목 때문에 근접 순위는 후보로만 사용한다.
    with REPORT.open("w", newline="") as f:
        out = csv.writer(f, lineterminator="\n")
        out.writerow(FIELDS)
        for key, pts in paths.items():
            picks = []
            for j in (0, len(pts)//2, -1):
                distance, name = min((math.dist(pts[j][:2], xy), n) for n, xy in cameras.items())
                if distance<=12 and name not in picks:
                    picks.append(name)
            row = rows.get(key, [key,"미착수","",""])
            out.writerow([key,row[1]," ".join(picks),row[3]])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--index",type=Path,help="비공개 원본 index.csv에서 촬영 후보만 갱신")
    args = parser.parse_args()
    paths = segments()
    if args.index and not REPORT.exists():
        update(args.index, paths, {})
        return
    with REPORT.open() as f:
        table = list(csv.reader(f))
    if table[0]!=FIELDS or [r[0] for r in table[1:]]!=list(paths):
        raise SystemExit("검사 목록과 지도 구간 불일치")
    rows = {row[0]:row for row in table[1:]}
    for key,row in rows.items():
        if len(row)!=4 or row[1] not in ("미착수","작업중","검증완료"):
            raise SystemExit(f"{key} 상태 확인 필요")
        if row[1]!="미착수" and not row[3].strip():
            raise SystemExit(f"{key} 대조 기록 누락")
    if args.index:
        update(args.index, paths, rows)
    print(len(rows),"구간 중 작업중",sum(r[1]=="작업중" for r in rows.values()),
          "검증완료",sum(r[1]=="검증완료" for r in rows.values()))


if __name__=="__main__":
    main()
