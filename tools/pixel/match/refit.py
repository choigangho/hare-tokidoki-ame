"""재생 자료에서 틀린 구간만 다시 잰 자리로 푼다. 나머지 줄은 그대로 둔다.

작업 폴더의 JSON 하나가 한 구간이다.
{"tape":"study_13", "who":"n", "range":[12,31], "holds":[], "marks":{"20":"hd=.. cy=.. py=.."},
 "keep":[12,13,31], "air":{"L":[[20,22]]}, "pose":{"39":"rx=-1.4 hy=.2"}, "blend":[2,0]}
marks 는 재생 번호와 자료의 size 기준 픽셀이다. keep 은 지금 자료를 투영한 자리를 그대로 짚은 것으로 쓴다.
pose 는 눕거나 엎드린 몸처럼 선 자세에서 먼 때의 첫 추정(라디안, 미터)이다. blend 는 앞뒤로 옛 줄에 섞는 장수다.
keep 줄은 옛 자세를 첫 추정으로 쓰고 결과도 옛 줄 그대로 남긴다.
grasp 는 {"side":"L", "of":"L", "range":[20,20]} 처럼 상대의 손목을 쥔 채여야 하는 줄이다.
carry 는 {"R":[19,20,21]} 처럼 첫 줄의 팔을 가슴에 붙인 채 뒤 줄로 옮긴다. 몸에 붙인 손의 깊이를 모를 때 쓴다.
plant 는 "L" 처럼 한 발의 앞쪽을 구간 내내 같은 자리에 디딘 채 두고 발목만 그 둘레로 돌린다.
gaze 는 {"20":[15,3]} 처럼 얼굴이 향한 방향(도)이다. 0 이 카메라, + 가 화면 오른쪽, 둘째는 숙인 각도다.
"""
import json
import sys
from pathlib import Path

import numpy as np

from ann import P
from bones import joints, skeleton
from fit import KP, ap, eu, pchip, pose, ry, solve
from take import axes
from where import ROOT, WORK

PLAYS = ROOT / "game/pixel/move/plays"
NAMES = dict(x=0, z=1, yaw=2, hy=3, rx=4, rz=5, sx=6, sy=7, sz=8)


def variables(rows):
    """재생 줄 51칸을 푸는 변수 40개로 되돌린다."""
    a = np.array(rows, float)
    p = a[:, 3:]
    x = np.zeros((len(a), 40))
    x[:, :3] = a[:, :3]
    x[:, 3:6] = p[:, [1, 3, 5]]
    x[:, 6:36] = p[:, 6:36]
    x[:, 36:40] = p[:, [36, 37, 39, 40]]
    for j in (18, 21):
        x[:, j:j+3] = ap(ry(x[:, 2]), p[:, j:j+3])
        x[:, j] += x[:, 0]
        x[:, j+2] += x[:, 1]
    return x


def observed(tape, who, i):
    """지금 자료의 관절을 잰 자리처럼 꺼낸다."""
    row = tape[who][i]
    one = {"camera": [tape["camera"][i]], who: [row]}
    pts = joints(one, who, tape["size"])[0]
    sk = skeleton([row])
    out = {k: v for k, v in pts.items() if k in KP and k not in ("tL", "tR")}
    camera = np.array(one["camera"], float)
    r, u, f = axes(camera)
    lens = tape["size"][1]/2/np.tan(np.deg2rad(camera[:, 6])/2)
    v = sk["pv"] - camera[:, :3]
    dx, dy, dz = [(v*b).sum(1) for b in (r, u, f)]
    out["pv"] = (float(tape["size"][0]/2+dx[0]*lens[0]/dz[0]), float(tape["size"][1]/2-dy[0]*lens[0]/dz[0]))
    c = sk["ch"][0][:, 2]
    out["cy"] = float(np.degrees(np.arctan2(c[0], c[2])))
    out["py"] = float(np.degrees(row[2]))
    return out


def above_ground(rows):
    """발끝이 바닥 밑으로 들어간 줄은 발목 굽힘을 덜고, 모자라면 발을 든다."""
    for row in rows:
        for joint, pitch, height in (("tL", 39, 22), ("tR", 42, 25)):
            for _ in range(12):
                y = skeleton([row])[joint][0, 1]
                if y > .013:
                    break
                row[pitch] *= .75
            y = skeleton([row])[joint][0, 1]
            if y <= .013:
                row[height] = round(row[height] + .014 - float(y), 4)
    return rows


def euler(m):
    """eu 의 반대. Godot 의 YXZ 순서다."""
    return [np.arcsin(np.clip(-m[1, 2], -1, 1)), np.arctan2(m[0, 2], m[2, 2]), np.arctan2(m[1, 0], m[1, 1])]


def look_at(rows, frames, gaze):
    """머리 자리 하나로는 고개 방향을 알 수 없어, 따로 본 방향으로 돌린다."""
    keys = sorted(gaze)
    yaw = np.degrees(np.unwrap(np.radians([gaze[k][0] for k in keys])))
    pitch = [gaze[k][1] for k in keys]
    for row, k in zip(rows, frames):
        if keys[0] <= k <= keys[-1]:
            a, b = np.radians(np.interp(k, keys, yaw)), np.radians(np.interp(k, keys, pitch))
            chest = skeleton([row])["ch"][0]
            row[12:15] = [round(float(v), 4) for v in euler(chest.T @ eu(np.array([b, a, 0.])))]
    return rows


def unit(v):
    return v / max(float(np.linalg.norm(v)), 1e-6)


def grasp(rows, others, frames, spec):
    """손바닥을 상대 손목에 붙인다. 손목 자리만 옮기므로 몸은 그대로다."""
    a, of = spec["side"], spec["of"]
    j = 15 if a == "L" else 18
    for row, k in zip(rows, frames):
        if not spec["range"][0] <= k <= spec["range"][1]:
            continue
        o = skeleton([others[k]])
        want = o["h"+of][0] - .077 * unit(o["h"+of][0]-o["e"+of][0])
        for _ in range(40):
            s = skeleton([row])
            gap = want - s["h"+a][0] - .024 * unit(s["h"+a][0]-s["e"+a][0])
            row[j:j+3] = [float(v) for v in np.array(row[j:j+3]) + s["ch"][0].T @ gap * .7]
        row[j:j+3] = [round(v, 4) for v in row[j:j+3]]
        print(k, "쥔 손과 손목 사이 %.3fm" % np.linalg.norm(gap))
    return rows


def plant(rows, side):
    toe, j = "t"+side, 21 if side == "L" else 24
    spot = np.median(skeleton(rows)[toe], axis=0)
    spot[1] = .024
    for row in rows:
        turn = ry(np.array(row[2])).T
        for _ in range(12):
            gap = spot - skeleton([row])[toe][0]
            row[j:j+3] = [float(v) for v in np.array(row[j:j+3]) + turn @ gap]
            gap = spot - skeleton([row])[toe][0]
            if np.linalg.norm(gap) < 1e-7:
                break
            # 다리가 모자라면 골반을 그만큼 당기고 발은 제자리에 둔다
            for i, v in zip((0, 4, 1), gap*1.05):
                row[i] += float(v)
            row[j:j+3] = [float(v) for v in np.array(row[j:j+3]) - turn @ (gap*[1.05, 0, 1.05])]
    return rows


def square_elbows(rows):
    """굽힘 축을 어깨와 손목을 잇는 선에 직각으로 둔다. 자세는 바뀌지 않는다."""
    for row in rows:
        s = skeleton([row])
        for side, j in (("L", 27), ("R", 30)):
            wrist = s["h"+side][0] - .07 * unit(s["h"+side][0]-s["e"+side][0])
            axis = unit(wrist - s["s"+side][0])
            pole = s["ch"][0] @ np.array(row[j:j+3])
            row[j:j+3] = [round(float(v), 5) for v in s["ch"][0].T @ unit(pole - axis*(axis@pole))]
    return rows


def refit(tape, spec):
    who = spec["who"]
    start, end = spec["range"]
    holds = set(spec.get("holds", []))
    frames = [k for k in range(start, end+1) if k not in holds]
    marks = {int(k): P(v) for k, v in spec["marks"].items()}
    for k in spec.get("keep", []):
        marks.setdefault(k, observed(tape, who, k))
    keys = sorted(marks)
    if keys[0] != start or keys[-1] != frames[-1]:
        raise ValueError("구간의 처음과 끝을 재거나 keep 에 넣는다")
    camera = np.array([tape["camera"][k] for k in keys], float)
    right, up, front = axes(camera)
    center = np.array(tape["size"], float)/2
    focal = center[1]/np.tan(np.deg2rad(camera[:, 6])/2)

    def project(pos):
        delta = pos - camera[:, :3]
        a, b, c = [(delta * v).sum(-1) for v in (right, up, front)]
        return center + np.stack([a, -b], -1) * (focal / np.maximum(c, .01))[..., None]

    known = [k for k in range(start, end+1) if tape[who][k]]
    old = dict(zip(known, variables([tape[who][k] for k in known])))

    def seed(i, mark, x):
        near = old[min(known, key=lambda k: abs(k-keys[i]))]
        x[[0, 1, 18, 19, 20, 21, 22, 23]] = near[[0, 1, 18, 19, 20, 21, 22, 23]]
        point = mark.get("pv", mark.get("hd"))
        x[0] = camera[i, 0] + (point[0]-center[0])/focal[i]*(camera[i, 2]-x[1]) + (
            camera[i, 3]-camera[i, 0])*(camera[i, 2]-x[1])/max(camera[i, 2]-camera[i, 5], .1)
        for side, j in (("L", 18), ("R", 21)):
            x[j] = x[0] + (near[j]-near[0])

    def extra(fr, m, x):
        for i, k in enumerate(fr):
            if k in spec.get("keep", []):
                m[i] = x[i] = old[k]
            for word in spec.get("pose", {}).get(str(k), "").split():
                name, value = word.split("=")
                m[i, NAMES[name]] = x[i, NAMES[name]] = float(value)
            x[i, 2] = m[i, 2] if "yaw" in spec.get("pose", {}).get(str(k), "") else x[i, 2]
        return m, x

    air = {(k, s) for s, spans in spec.get("air", {}).items() for a, b in spans for k in keys if a <= k <= b}
    times = np.array([frames.index(k) for k in keys])/tape["fps"]
    _, _, x, _, error = solve(marks, air, clock=times, project=project, seed=seed, extra=extra)
    solved = pose(pchip(times, x, np.arange(len(frames))/tape["fps"]) if len(keys) > 1 else x)
    if spec.get("gaze"):
        solved = look_at(solved, frames, {int(k): v for k, v in spec["gaze"].items()})
    for side, (first, *rest) in spec.get("carry", {}).items():
        for k in rest:
            for j in (15, 27) if side == "L" else (18, 30):
                solved[frames.index(k)][j:j+3] = tape[who][first][j:j+3]
    if spec.get("grasp"):
        solved = grasp(solved, tape["f" if who == "n" else "n"], frames, spec["grasp"])
    solved = square_elbows(above_ground(solved))
    if spec.get("plant"):
        solved = plant(solved, spec["plant"])
    for i, k in enumerate(frames):
        if k in spec.get("keep", []):
            solved[i] = list(tape[who][k])
    look = np.searchsorted(frames, np.arange(start, end+1), side="right")-1
    fresh = [list(solved[i]) for i in look]
    before, after = spec.get("blend", [0, 0])
    for i, row in enumerate(fresh):
        weight = min(1., (i+1)/(before+1), (len(fresh)-i)/(after+1))
        if weight < 1. and tape[who][start+i]:
            was = np.array(tape[who][start+i], float)
            now = np.array(row)
            now[2] = was[2] + (now[2]-was[2]+np.pi) % (2*np.pi) - np.pi
            fresh[i] = [round(float(v), 6) for v in was+(now-was)*weight]
    report = {k: {j: round(float(d), 1) for j, d in zip(KP, e) if np.isfinite(d)} for k, e in zip(keys, error)}
    return fresh, {k: v for k, v in report.items() if str(k) in spec["marks"]}


def main(paths):
    for path in paths:
        spec = json.loads(Path(path).read_text())
        target = PLAYS / (spec["tape"]+".json")
        tape = json.loads(target.read_text())
        rows, report = refit(tape, spec)
        start = spec["range"][0]
        tape[spec["who"]][start:start+len(rows)] = rows
        target.write_text(json.dumps(tape, allow_nan=False, separators=(",", ":")).replace("],[", "],\n[")+"\n")
        flat = sorted((d, k, j) for k, r in report.items() for j, d in r.items())
        print(path, "평균 %.1fpx" % np.mean([d for d, *_ in flat]), "큰 것", flat[-5:])


if __name__ == "__main__":
    main(sys.argv[1:])
