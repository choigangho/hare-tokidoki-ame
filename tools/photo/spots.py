"""원본 거리 사진과 같은 자리의 촬영 목록을 만든다. 사진은 읽지 않고 자리와 방위만 적는다.

    python3 tools/photo/spots.py --index 색인.csv [--cameras cameras.json] [--west camera.csv ...]
                                [--first 앞에넣을목록] > shots.txt

자리는 진행표 메모나 서부 camera.csv 에 적힌 카메라, cameras.json, 색인 좌표 순서로 믿는다. 이름 끝의 a, b, c 가 그 차례다.
묶음은 게임을 한 번 켜서 이어 찍을 만큼 가까운 자리들이다. 목록의 뜻은 game/tests/Shots.gd 에 있다.
"""
import argparse
import csv
import json
import math
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
# 이야기와 걷는 길에 중요한 곳부터. 적지 않은 구역은 뒤에 온다.
ORDER = ("E01 E15 E03 E06 E04 E42 E05 E07 E11 E35 E14 E02 E25 "
         "W08 W11 W05 W01 W04 W18 W13 W16 W07 W02").split()
# 사진의 북쪽이 돌아가 있는 지점(east.csv 와 견주기에서 확인)
TURNED = {"N273": 180., "N239": 136.}
# 적힌 자리가 울타리 밖이거나 어긋나 골목 안으로 옮긴 지점. 게임 좌표 x, z
MOVED = {"N031": (330.88, -253.33), "N032": (328.1, -253.1), "N033": (322.6, -251.4), "N035": (312., -248.)}
NUM = r"([-+−]?\d+(?:\.\d+)?)"
PAIR = rf"\(\s*{NUM}\s*[·,/ ]\s*{NUM}\s*\)"


def number(text):
    return float(text.replace("−", "-"))


def written(memo):
    """동부 메모의 마지막 카메라 기록: x, z, 눈높이, 방위 보정"""
    found = None
    for m in re.finditer(rf"(?:카메라|촬영점|촬영 자리|견줄 자리)[^().]{{0,30}}{PAIR}([^().]{{0,30}}(?:\.\d+)?)", memo):
        found = m
    if not found:
        return None
    x, z, tail = found.groups()
    eye = re.search(rf"(?:바닥 위|눈높이|높이|눈)\s*\+?{NUM}", tail)
    turn = re.search(rf"방위\s*{NUM}", tail)
    return number(x), -abs(number(z)), number(eye[1]) if eye else None, number(turn[1]) if turn else 0.


def snap(angle):
    return round(angle / 45) % 8 * 45


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--index", type=Path, required=True, help="사진 색인 csv")
    parser.add_argument("--cameras", type=Path)
    parser.add_argument("--west", type=Path, nargs="*", default=[], help="서부 구역마다의 카메라 표")
    parser.add_argument("--orders", type=Path, help="묶음마다 한 줄씩 학교 PC 주문을 적을 파일")
    parser.add_argument("--base", default=".", help="주문에 적을 작업 폴더")
    parser.add_argument("--out", default="shots", help="주문에 적을 그림 폴더")
    parser.add_argument("--list", default="shots.txt", help="주문에 적을 이 목록의 자리")
    parser.add_argument("--first", type=Path, help="맨 앞에 그대로 넣을 줄")
    parser.add_argument("--weather", default="clear", help="쉼표로 여럿. 시각은 dusk:17.5 처럼 붙임")
    parser.add_argument("--hour", default="13")
    parser.add_argument("--batch", type=int, default=4, help="한 번 켜서 찍을 지점 수")
    parser.add_argument("--reach", type=float, default=16., help="한 묶음의 반지름 m")
    parser.add_argument("--points", default="", help="이 지점만 여덟 방향 모두. 예: N297,N277")
    parser.add_argument("--extra", default="", help="주문마다 덧붙일 인자. 예: --fine-detail")
    options = parser.parse_args()
    wanted = [p for p in options.points.split(",") if p]
    cameras = json.loads(options.cameras.read_text(encoding="utf-8")) if options.cameras else {}
    every = {}
    for row in csv.DictReader(options.index.open(encoding="utf-8-sig")):
        every[row["point"]] = (float(row["game_x"]), -float(row["game_y"]))
    west = {}
    for path in options.west:
        for row in csv.DictReader(path.open(encoding="utf-8-sig")):
            west[row["지점"]] = row
    spots = []
    for side in ("east", "west"):
        for row in csv.DictReader((ROOT / f"docs/world/{side}.csv").open(encoding="utf-8")):
            name = row["지점"]
            if wanted and name not in wanted:
                continue
            if not wanted and row["상태"] not in ("완료", "완성") and not (name in west and row["상태"] == "작업중"):
                continue
            table = cameras.get(name)
            note = written(row["메모"]) if side == "east" else None
            if name in west and west[name]["world_x"]:
                w = west[name]
                note = (float(w["world_x"]), float(w["world_z"]), float(w["눈높이"] or 0), float(w["방위보정"] or 0))
            place = (float(row["x"]), -float(row["y"]))
            if note:
                x, z, eye, turn, trust = *note, "a"
                if eye is None and table:
                    eye = table.get("eye_height")
            elif table:
                x, z, eye, turn, trust = table["world_x"], table["world_z"], table.get("eye_height"), 0., "b"
            else:
                x, z, eye, turn, trust = *place, None, 0., "c"
            x, z = MOVED.get(name, (x, z))
            if table and table.get("heading_offset"):
                turn = table["heading_offset"]
            eye = eye or 1.9
            # 이웃 지점은 색인끼리 재야 방향이 맞는다. 길 앞쪽, 그리고 반대쪽이나 옆 벽을 고른다.
            around = sorted((math.dist(place, p), snap(math.degrees(math.atan2(p[0] - place[0], place[1] - p[1]))))
                            for k, p in every.items() if k != name and 3 < math.dist(place, p) < 25)
            ways = [w for _, w in around] or [0]
            one = ways[0]
            apart = [w for w in ways if abs((w - one + 180) % 360 - 180) >= 90]
            two = apart[0] if apart else (one + 90) % 360
            rest = [w for w in range(0, 360, 45) if w not in (one, two)]
            spots.append({"zone": row["구역"], "late": row["상태"] == "작업중", "name": name, "x": x, "z": z, "trust": trust,
                          # 4 m 보다 크면 바닥이 아니라 바다에서 잰 높이다.
                          "eye": f"={eye:g}" if eye > 4 else f"{eye:g}",
                          "turn": turn + TURNED.get(name, 0.), "first": [one, two], "rest": rest})
    rank = {zone: i for i, zone in enumerate(ORDER)}
    left = sorted(spots, key=lambda s: (s["late"], rank.get(s["zone"], 99)))
    groups = []
    while left:
        head = left[0]
        near = sorted((s for s in left if s["zone"] == head["zone"]
                       and math.dist((s["x"], s["z"]), (head["x"], head["z"])) < options.reach),
                      key=lambda s: math.dist((s["x"], s["z"]), (head["x"], head["z"])))[:options.batch]
        groups.append((f"{head['zone']}_{sum(g[1][0]['zone'] == head['zone'] for g in groups) + 1}", near))
        left = [s for s in left if s not in near]
    lines = []
    print("# 묶음 이름 x z 눈높이 방위 위아래 화각 날씨 시각")
    if options.first:
        lines += options.first.read_text(encoding="utf-8").strip().splitlines()
    kinds = [(w.partition(":")[0], w.partition(":")[2] or options.hour) for w in options.weather.split(",")]
    for part, tail in (("first", ""), ("rest", "_나머지")):
        for group, near in groups:
            for weather, hour in kinds:
                for s in near:
                    for way in s[part] if not wanted else s["first"] + s["rest"] if part == "first" else []:
                        name = f"{s['name']}_h{way:03d}_{s['trust']}" + (f"_{weather}_{hour.replace(chr(46), "")}" if len(kinds) > 1 else "")
                        lines.append(" ".join(map(str, (group + tail, name, f"{s['x']:g}", f"{s['z']:g}", s["eye"],
                              f"{(way + s['turn']) % 360:g}", 0, 90, weather, hour))))
    print("\n".join(lines))
    if options.orders:
        # 이름|게임 폴더|스크립트|추가 인자|제한 초|첫 그림 제한 초|그림 폴더
        extra = f" {options.extra}" if options.extra else ""
        count = {}
        for line in lines:
            count[line.split()[0]] = count.get(line.split()[0], 0) + 1
        options.orders.write_text("".join(
            f"{group}|{options.base}|res://tests/Shots.gd|--list {options.list} --out {options.out} --group {group}{extra}"
            f"|{420 + 15 * n}|360|{options.out}\n" for group, n in count.items()), encoding="utf-8")
    print(f"지점 {len(spots)}, 묶음 {len(groups)}", file=sys.stderr)


if __name__ == "__main__":
    main()
