"""같은 팔 자세에서 아래팔 회전과 검지 굽힘을 따로 바꿔 Godot 출력으로 확인한다."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile

import numpy as np

from where import ROOT


def sample():
    row = [0.] * 51
    row[4] = .87
    row[15:21] = [.23, -.49, .04, -.14, 0., .68]
    row[21:27] = [.16, 0., 0., -.16, 0., 0.]
    row[27:39] = [.5, -.5, -1., -.08, -1., -.05, .12, 0., 1., -.12, 0., 1.]
    hands = [[0.] * 16 for _ in range(4)]
    hands[1][8] = 74.
    hands[2][8] = -74.
    hands[3][12] = .9
    return {"fps": 25, "cuts": [0], "n": [row] * 4, "hands": hands}


def check(rows):
    def poses(name):
        return np.array([r["bones"][name] for r in rows])

    for bone in ("upperarm_r", "lowerarm_r", "hand_r"):
        np.testing.assert_allclose(np.ptp(poses(bone)[:, :3], axis=0), 0., atol=1e-5)
    for bone in ("lowerarm_r", "hand_r"):
        rot = poses(bone)[:, 3:7]
        cosine = abs(rot[1] @ rot[2])
        np.testing.assert_allclose(2*np.degrees(np.arccos(cosine)), 148., atol=.01)
        np.testing.assert_allclose(abs(rot[0] @ rot[3]), 1., atol=1e-5)
    for bone in ("middle_03_r", "index_03_l"):
        np.testing.assert_allclose(poses(bone)[0, :3], poses(bone)[3, :3], atol=1e-5)
    tips = poses("index_03_r")
    if np.linalg.norm(tips[0, :3] - tips[3, :3]) < .03:
        raise AssertionError("오른쪽 검지 변화가 3cm 미만입니다.")


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--godot", default="godot")
    args.add_argument("--project", type=Path, default=ROOT / "game")
    options = args.parse_args()
    script = Path(__file__).resolve().with_name("angles.gd")
    with tempfile.TemporaryDirectory() as work:
        tape = Path(work) / "pose.json"
        dest = Path(work) / "bones.jsonl"
        tape.write_text(json.dumps(sample()), encoding="utf-8")
        subprocess.run([options.godot, "--headless", "--path", str(options.project),
                        "--script", str(script), "--", str(tape), str(dest)],
                       check=True, timeout=60)
        check([json.loads(line) for line in dest.read_text(encoding="utf-8").splitlines()])
    print("팔꿈치와 손목 위치, 아래팔 148도 회전, 오른손 검지 독립 굽힘 확인")


if __name__ == "__main__":
    main()
