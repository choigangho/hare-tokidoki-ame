"""컷별로 인물을 확인한 시험 재생본만 내보낸다. 원본 번호는 양 끝 포함."""
import json
import math
from pathlib import Path

from bones import joints
from where import ROOT, WORK

# 화면상 크기나 검출 순번으로 배역을 정하지 않는다.
# 내보낼 파일과 별개로 관리하는 원본 구간과 컷별 동작 메모.
SEGMENTS = json.loads(Path(__file__).with_name("segments.json").read_text(encoding="utf-8"))
PRIMARY = {code: [(a, b) for a, b, _ in parts] for code, parts in SEGMENTS.items()}
SECONDARY = {
    "029": [(136, 183), (202, 223)],
    "040": [(56, 77), (109, 149)],
    "074": [(175, 196), (205, 217)],
    "195": [(38, 89)],
}
KICKS = {"036", "074", "089", "099", "104", "132", "181", "219", "239", "277", "279", "446"}


# 여러 사람이 겹치는 구간의 머리 중심을 원본 가로 200, 세로 112로 환산했다.
# 순서는 원본 첫 장, 끝 장, 화면 좌우 또는 상하 축, 최소, 최대다.
HEAD_REGIONS = {
    "006": (276, 296, 0, 0, 65),     # 차창 왼쪽
    "012": (123, 200, 1, 60, 95),    # 위쪽 상대 아래
    "029": (202, 223, 0, 25, 50),    # 전경 시민 뒤의 왼쪽
    "036": (233, 249, 0, 10, 80),    # 전경으로 날아가는 상대 제외
    "037": (61, 145, 1, 8, 43),      # 위에 웅크린 인물
    "124": (38, 92, 0, 40, 95),
    "159": (0, 25, 1, 55, 92),       # 서 있는 사람 아래
    "209": (0, 254, 0, 125, 165),    # 오른쪽 인물
}


def check_positions(code, tape):
    if code in HEAD_REGIONS:
        start, end, axis, lo, hi = HEAD_REGIONS[code]
        primary = joints(tape, "n", [200, 112])
        for frame, pt in zip(tape["source"], primary):
            if start <= frame <= end and not lo <= pt["hd"][axis] <= hi:
                raise ValueError(f"{code} {frame} 주체의 화면 위치 확인 필요")
    if code == "195":
        primary, other = [joints(tape, actor, [200, 112]) for actor in "nf"]
        for frame, a, b in zip(tape["source"], primary, other):
            if b and not a["hd"][0] > b["hd"][0]:
                raise ValueError(f"{code} {frame} 두 인물의 좌우 배치 확인 필요")


def indices(spans):
    return [i for a, b in spans for i in range(a, b + 1)]


def validate_hands(track, count):
    if len(track) != count:
        raise ValueError("손 자세 프레임 수")
    for i, row in enumerate(track):
        if row == []:
            continue
        if len(row) != 16 or not all(map(math.isfinite, row)):
            raise ValueError(f"{i} 손 자세 수치")
        for side in (0, 8):
            if any(abs(x) > limit for x, limit in zip(row[side:side+3], (90, 65, 35))):
                raise ValueError(f"{i} 아래팔 또는 손목 각도")
            if not all(0 <= x <= 1 for x in row[side+3:side+8]):
                raise ValueError(f"{i} 손가락 굽힘")


def validate(code, tape):
    if code not in PRIMARY or tape["source"] != indices(PRIMARY[code]):
        raise ValueError("판독하지 않은 인물 또는 구간")
    src = tape["source"]
    if src != sorted(set(src)) or tape["cuts"] != [src.index(a) for a, _ in PRIMARY[code]]:
        raise ValueError("원본 컷과 일치하지 않음")
    if not 0 < tape["fps"] < math.inf:
        raise ValueError("재생 속도 오류")
    if "hands" in tape:
        validate_hands(tape["hands"], len(src))
    if "index" in tape:
        weights = tape["index"]
        if len(weights) != len(src) or not all(0 <= v <= 1 for v in weights):
            raise ValueError("검지 자세 오류")
    other = set(indices(SECONDARY.get(code, [])))
    for frame, actor, foe, camera in zip(src, tape["n"], tape["f"], tape["camera"], strict=True):
        if len(actor) != 51 or len(foe) != (51 if frame in other else 0):
            raise ValueError(f"{frame} 인물 배치 확인 필요")
        if len(camera) not in (7, 8) or not all(map(math.isfinite, actor + foe + camera)):
            raise ValueError(f"{frame} 수치 오류")
    check_positions(code, tape)


def path(code):
    folder = ROOT / "game/pixel/move/plays"
    kind = "kick" if code in KICKS else "study"
    return folder / f"{kind}_{int(code)}.json"


def export():
    prepared = {}
    for code in PRIMARY:
        raw = json.loads((WORK / "motion" / f"{code}.json").read_text())
        tape = {key: raw[key] for key in ("fps", "size", "source", "cuts", "camera", "n", "f")}
        for key in ("index", "hands"):
            if key in raw:
                tape[key] = raw[key]
        validate(code, tape)
        text = json.dumps(tape, allow_nan=False, separators=(",", ":"))
        prepared[path(code)] = text.replace("],[", "],\n[") + "\n"
    for output, text in prepared.items():
        output.write_text(text)


if __name__ == "__main__":
    export()
