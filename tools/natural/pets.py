"""평지 직진용 고양이와 개 4초 단일 클립 생성. 입력 조건은 pets.md 참고."""
from argparse import ArgumentParser
from math import sin, pi, sqrt
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation as R
from glb import GLB, mul, rot


def cat_pose(g, t):
    # 기존 0.22 주기 간격에서 앞다리 사슬만 0.02 주기 앞당긴다.
    phase = 6 * t + .08 * sin(2 * pi * t)
    pose = g.sample(g.original["walk"], phase % 1)
    early = g.sample(g.original["walk"], (phase + .02) % 1)
    for key in pose:
        if key[0].startswith(("scapula", "arm", "forearm", "hand", "fingers")):
            pose[key] = early[key]
    pose["root", "translation"] = [0, 0, -.25 * phase]
    look = sin(pi * np.clip((t - .18) / .49, 0, 1)) ** 2
    for name, twist in [
        ("neck", rot(-3 * look, -5 * look)),
        ("head", rot(5 * look, -9 * look, -2 * look)),
        ("earL", rot(-13 * sin(pi * np.clip((t - .28) / .09, 0, 1)) ** 2)),
        ("tail1", rot(4 * sin(4 * pi * t), 7 * sin(2 * pi * t))),
    ]:
        pose[name, "rotation"] = mul(twist, pose[name, "rotation"])
    return pose


def dog_solver(g):
    # 바인드 자세를 월드 공간으로 누적. Shiba의 관절에 스케일이 없어야 한다.
    rest, origin = {}, {}
    def visit(i, parent, xyz):
        node = g.nodes[i]
        name = node["name"]
        rest[name] = parent * R.from_quat(node.get("rotation", [0, 0, 0, 1]))
        origin[name] = xyz + parent.apply(node.get("translation", [0, 0, 0]))
        for child in node.get("children", []):
            visit(child, rest[name], origin[name])
    visit(g.ids["Shiba"], R.identity(), np.zeros(3))

    def frame(t):
        phase = 6 * t + .07 * sin(2 * pi * t)
        angle = 2 * pi * phase
        stride = .38
        sway = np.array([.009 * sin(angle), -.016 + .004 * sin(2 * angle), 0])
        pose = {("root", "translation"): sway + [0, 0, stride * phase]}
        for name, twist in [
            ("neck", rot(5 + 2 * sin(2 * angle))),
            ("head", rot(2 * sin(2 * angle - 1), 7 * sin(2 * pi * t))),
            ("tail1", rot(4 * sin(angle), 0, 14 * sin(angle - .7))),
            ("tail2", rot(3 * sin(angle - .6), 0, 8 * sin(angle - 1.3))),
        ]:
            local = g.nodes[g.ids[name]].get("rotation", [0, 0, 0, 1])
            pose[name, "rotation"] = mul(local, twist)

        for side, delay in ((".L", 0), (".R", .5)):
            for front in (True, False):
                chain = ("fore", "wrist", "paw_front") if front else ("thigh", "shin", "hock")
                a, b, c = [joint + side for joint in chain]
                p = (phase - delay - (.20 if front else 0)) % 1
                duty = .60
                u = max(0, (p - duty) / (1 - duty))
                # 지지 중 월드 좌표 고정. 유각기에만 다음 발판으로 전진.
                travel = stride * (.5 * duty - p + u * u * (3 - 2 * u))
                lift = (.052 if front else .038) * sin(pi * u) ** 2
                start = origin[a] + sway
                target = origin[c] + [0, lift, travel]
                ab, bc = origin[b] - origin[a], origin[c] - origin[b]
                delta = target - start
                length = np.linalg.norm(delta)
                axis = delta / length
                pole = np.array([0, -axis[2], axis[1]]) * (1 if front else -1)
                along = (ab @ ab - bc @ bc + length ** 2) / (2 * length)
                elbow = start + along * axis + pole / np.linalg.norm(pole) * sqrt(max(0, ab @ ab - along ** 2))
                parent = rest["spine" if front else "pelvis"]
                for joint, vec, aim in ((a, ab, elbow - start), (b, bc, target - elbow)):
                    delta_rot, _ = R.align_vectors([aim], [vec])
                    world = delta_rot * rest[joint]
                    pose[joint, "rotation"] = (parent.inv() * world).as_quat()
                    parent = world
                pose[c, "rotation"] = (parent.inv() * rest[c]).as_quat()
        return pose
    return frame


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("pet", choices=["cat", "dog"])
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("입력과 출력은 다른 파일이어야 합니다")
    g = GLB(args.source)
    pose = (lambda t: cat_pose(g, t)) if args.pet == "cat" else dog_solver(g)
    g.bake(args.pet + "_walk", pose, duration=4, fps=48)
    g.save(args.output)


if __name__ == "__main__":
    main()
