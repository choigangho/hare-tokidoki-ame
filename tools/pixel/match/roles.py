"""수동으로 인물을 분리한 시험 재생본만 내보낸다. 원본 번호는 양 끝 포함."""
import json
import math

from where import ROOT, WORK

# 인물은 촬영 컷별로 판독한다. 화면상 크기나 검출 순번으로 배역을 지정하지 않는다.
PRIMARY = {
    "029": [(0, 97), (125, 132), (136, 183), (202, 223)],
    "039": [(0, 140), (269, 351)],
    "040": [(24, 199)],
    "089": [(17, 63)],
    "090": [(54, 102)],
    "100": [(9, 18)],
    "159": [(0, 13)],
    "167": [(0, 52)],
    "178": [(0, 74)],
    "179": [(0, 95)],
    "189": [(24, 50)],
}
SECONDARY = {"029": [(136, 183), (202, 223)], "040": [(56, 77), (111, 149)]}


def indices(spans):
    return [i for a, b in spans for i in range(a, b + 1)]


def validate(code, tape):
    if code not in PRIMARY or tape["source"] != indices(PRIMARY[code]):
        raise ValueError("판독하지 않은 인물 또는 구간")
    src = tape["source"]
    cuts = tape["cuts"]
    if cuts != sorted(set(cuts)) or not cuts or cuts[0] != 0 or cuts[-1] >= len(src):
        raise ValueError("컷 범위 오류")
    if any(b != a+1 and i not in cuts for i, (a, b) in enumerate(zip(src, src[1:]), 1)):
        raise ValueError("제외 구간을 넘어 보간할 수 없음")
    other = set(indices(SECONDARY.get(code, [])))
    for frame, actor, foe, camera in zip(src, tape["n"], tape["f"], tape["camera"], strict=True):
        if len(actor) != 51 or len(foe) != (51 if frame in other else 0):
            raise ValueError(f"{frame} 인물 배치 확인 필요")
        if len(camera) not in (7, 8) or not all(map(math.isfinite, actor + foe + camera)):
            raise ValueError(f"{frame} 수치 오류")


def path(code):
    folder = ROOT / "game/pixel/move/plays"
    return folder / ("kick_89.json" if code == "089" else f"study_{int(code)}.json")


if __name__ == "__main__":
    for code in PRIMARY:
        raw = json.loads((WORK / "motion" / f"{code}.json").read_text())
        tape = {key: raw[key] for key in ("fps", "size", "source", "cuts", "camera", "n", "f")}
        validate(code, tape)
        text = json.dumps(tape, allow_nan=False, separators=(",", ":"))
        path(code).write_text(text.replace("],[", "],\n[") + "\n")
