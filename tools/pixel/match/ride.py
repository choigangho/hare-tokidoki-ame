"""오토바이를 탄 구간을 푼다. 두 손은 손잡이에, 두 발은 발판에, 골반은 안장에 고정한 채 차체와 상체만 움직인다.

작업 폴더의 JSON 하나가 한 샷이다.
{"tape":"study_34", "range":[0,47], "eye":1.2, "fov":14, "start":[0,-9,0], "lean":20, "marks":{"0":"lamp=.. nk=.. sL=.."}, "face":{"0":[0,8]}}
marks 는 재생 번호와 자료 size 기준 픽셀이다. 몸의 관절과 차체의 lamp(두 등 사이) tail(꼬리) fw rw(바퀴 축) gnd(앞바퀴가 닿은 바닥)를 쓸 수 있다.
값을 = 뒤에 하나만 쓴 yaw, roll, lean, twist 는 그 장의 각도(도)로 당긴다. yaw 는 0 이 카메라 쪽, + 가 화면 오른쪽이다.
eye 는 카메라 높이(m), start 는 차체의 첫 추정 [x, z, yaw], face 는 차가 향한 쪽에서 본 얼굴의 [돌림, 숙임]이다.
차는 늘 바닥(y=0)에 있고, 화면 위아래 자리는 카메라의 숙임으로 맞춘다. 결과의 bike 줄은 [x, z, yaw, roll]이다.
"""
import json
import sys
from pathlib import Path

import numpy as np

from fit import ap, eu, fk, pchip, pose, ry
from refit import PLAYS, euler, square_elbows

SEAT = np.array([0, .80, -.20])
GRIP = np.array([.30, .86, .40])
PEG = np.array([.17, .30, -.22])
PARTS = dict(lamp=[0, .74, .86], tail=[0, .84, -.78], fw=[0, .30, .82], rw=[0, .30, -.68], gnd=[0, 0, .82])
#             x    z   yaw roll 숙임 기울 비틂
SOFT = np.array([9., 9., .10, .05, 9., .07, .04])
LOOSE = dict(hd=.55, lamp=.6, fw=.4, rw=.5, tail=.6)
HARD = dict(yaw=2, roll=3, lean=5, twist=6)


def body(q, face, turns=5):
    """차체 [x,z,yaw,roll,_,숙임,비틂]에서 앉은 몸의 변수 40개를 만든다."""
    n = len(q)
    zero = np.zeros(n)
    frame = eu(np.stack([zero, q[:, 2], q[:, 3]], -1))
    root = np.stack([q[:, 0], zero, q[:, 1]], -1)
    at = lambda v: root + ap(frame, np.broadcast_to(np.asarray(v, float), (n, 3)))
    x = np.zeros((n, 40))
    seat = at(SEAT)
    x[:, 0], x[:, 1], x[:, 2], x[:, 3] = seat[:, 0], seat[:, 2], q[:, 2], seat[:, 1]
    x[:, 4], x[:, 5] = q[:, 5]*.45, q[:, 3]
    x[:, 6], x[:, 7] = q[:, 5]*.55, q[:, 6]
    x[:, 24:27], x[:, 27:30] = [.45, -1, -.2], [-.45, -1, -.2]
    x[:, 30:33], x[:, 33:36] = [.22, .1, 1], [-.22, .1, 1]
    x[:, 36] = x[:, 38] = .25
    x[:, 12:15], x[:, 15:18] = [.25, -.3, .4], [-.25, -.3, .4]
    want = {"hL": at(GRIP), "hR": at(GRIP*[-1, 1, 1]), "aL": at(PEG), "aR": at(PEG*[-1, 1, 1])}
    x[:, 18:21], x[:, 21:24] = want["aL"], want["aR"]
    for _ in range(turns):
        o = fk(x)
        for k, j in (("hL", 12), ("hR", 15)):
            x[:, j:j+3] += ap(np.swapaxes(o["ch"], -1, -2), want[k]-o[k])
        for k, j in (("aL", 18), ("aR", 21)):
            x[:, j:j+3] += want[k]-o[k]
    o = fk(x)
    for i in range(n):
        see = frame[i] @ eu(np.array([face[i][1], face[i][0], 0.]))
        x[i, 9:12] = euler(o["ch"][i].T @ see)
    o = fk(x)
    for k, v in PARTS.items():
        o[k] = at(v)
    return x, o, {k: np.linalg.norm(o[k]-v, axis=-1) for k, v in want.items()}


def ride(tape, spec):
    start, end = spec["range"]
    size = np.array(tape["size"], float)
    focal = size[1]/2/np.tan(np.radians(spec["fov"])/2)
    marks, pull = {}, {}
    for k, text in spec["marks"].items():
        k = int(k)
        marks[k], pull[k] = {}, {}
        for word in text.split():
            name, value = word.split("=")
            if name in HARD:
                pull[k][name] = np.radians(float(value))
            else:
                marks[k][name] = np.array([float(v) for v in value.split(",")])
    keys = sorted(marks)
    if keys[0] != start or keys[-1] != end:
        raise ValueError("구간의 처음과 끝을 재야 한다")
    face_keys = sorted(int(k) for k in spec.get("face", {"0": 0}))
    face = np.radians([spec.get("face", {"0": [0, 5]})[str(k)] for k in face_keys])
    seen = lambda frames: np.stack([np.interp(frames, face_keys, face[:, j]) for j in (0, 1)], -1)
    eye, far = spec["eye"], spec.get("far", 0.)

    def project(p, down):
        dy, dz = p[:, 1]-eye, far-p[:, 2]
        c, s = np.cos(down), np.sin(down)
        depth = np.maximum(dz*c-dy*s, .05)
        return np.stack([size[0]/2+focal*(p[:, 0])/depth, size[1]/2-focal*(dy*c+dz*s)/depth], -1)

    def res(q):
        _, o, gap = body(q, seen(keys))
        out = np.zeros((len(keys), 60))
        shots = {k: project(o[k], q[:, 4]) for m in marks.values() for k in m}
        for i, k in enumerate(keys):
            r = []
            for name, at in marks[k].items():
                r += list((shots[name][i]-at)*LOOSE.get(name, 1.))
            for name, value in pull[k].items():
                r.append((q[i, HARD[name]]-value)/.03)
            out[i, :len(r)] = r
            out[i, 40:47] = (q[i]-first[i])/SOFT
            out[i, 47:51] = [gap[n][i]/.004 for n in ("hL", "hR", "aL", "aR")]
        return out

    guess = [*spec["start"], 0., spec.get("down", 0.), np.radians(spec.get("lean", 25)), 0.]
    guess[2] = np.radians(guess[2])
    first = np.tile(guess, (len(keys), 1)).astype(float)
    q = first.copy()
    for i, k in enumerate(keys):
        for name, value in pull[k].items():
            first[i, HARD[name]] = q[i, HARD[name]] = value
    times = np.array(keys, float)
    # 이웃한 장끼리 흔들리지 않게 이차 차분을 누른다
    bend = np.zeros((max(len(keys)-2, 0), len(keys)))
    for i in range(1, len(keys)-1):
        a, b = times[i]-times[i-1], times[i+1]-times[i]
        bend[i-1, i-1:i+2] = b/(a+b), -1., a/(a+b)
    calm = np.array([.0, .15, .05, .06, .0, .05, .04])
    hess = np.zeros((q.size, q.size))
    for j in range(7):
        if calm[j]:
            hess[j::7, j::7] = bend.T@bend/calm[j]**2
    cost = lambda v: (res(v)**2).sum()+v.ravel()@hess@v.ravel()
    lam, best = 1e-2, cost(q)
    for _ in range(80):
        r = res(q)
        jac = np.stack([(res(q+np.eye(7)[j]*1e-5)-r)/1e-5 for j in range(7)], 1)
        a, g = hess.copy(), hess@q.ravel()
        for i in range(len(keys)):
            s = slice(i*7, i*7+7)
            a[s, s] += jac[i]@jac[i].T
            g[s] += jac[i]@r[i]
        for _ in range(9):
            new = q-np.linalg.solve(a+lam*np.diag(np.diag(a)+1e-9), g).reshape(q.shape)
            c = cost(new)
            if c < best:
                break
            lam *= 5
        else:
            break
        done, q, best, lam = best-c < best*1e-6, new, c, max(lam/4, 1e-8)
        if done:
            break
    _, o, _ = body(q, seen(keys))
    error = {k: {n: round(float(np.linalg.norm(project(o[n], q[:, 4])[i]-at)), 1) for n, at in marks[k].items()} for i, k in enumerate(keys)}
    frames = np.arange(start, end+1)
    every = pchip(times, q, frames.astype(float)) if len(keys) > 1 else q
    x, _, gap = body(every, seen(frames), 12)
    rows = square_elbows(pose(x))
    camera = [[0., eye, far, 0., round(eye-10*float(np.tan(v)), 5), far-10., spec["fov"]] for v in every[:, 4]]
    return rows, camera, [[round(float(v), 4) for v in e[:4]] for e in every], error, gap, every


def main(paths):
    for path in paths:
        spec = json.loads(Path(path).read_text())
        target = PLAYS/(spec["tape"]+".json")
        tape = json.loads(target.read_text())
        rows, camera, bike, error, gap, every = ride(tape, spec)
        s = slice(spec["range"][0], spec["range"][1]+1)
        tape.setdefault("bike", [[] for _ in tape["n"]])
        tape["n"][s], tape["camera"][s], tape["bike"][s] = rows, camera, bike
        target.write_text(json.dumps(tape, allow_nan=False, separators=(",", ":")).replace("],[", "],\n[")+"\n")
        flat = sorted((d, k, j) for k, r in error.items() for j, d in r.items())
        print(path, "평균 %.1fpx" % np.mean([d for d, *_ in flat]), "큰 것", flat[-4:],
              "손·발 틈 최대 %.3fm" % max(float(v.max()) for v in gap.values()))
        for i in range(0, len(every), max(1, len(every)//5)):
            print("  ", i+s.start, np.round([*every[i, :2], *np.degrees(every[i, 2:])], 2))


if __name__ == "__main__":
    main(sys.argv[1:])
