"""동작 자료의 깊이, 굽힘 방향, 지지점과 손 자세를 별도로 확인한다."""
import json
import unittest

import numpy as np

from bones import skeleton
from roles import path, validate_hands


def read(code):
    return json.loads(path(code).read_text())


def unit(x):
    return x / np.linalg.norm(x, axis=-1, keepdims=True)


def knee(points):
    a = unit(points["hipR"] - points["kR"])
    b = unit(points["aR"] - points["kR"])
    return np.rad2deg(np.arccos(np.clip((a*b).sum(axis=1), -1, 1)))


class ArticulationTest(unittest.TestCase):
    def test_hands(self):
        for code in ("030", "013", "020"):
            tape = read(code)
            hands = np.asarray(tape["hands"])
            validate_hands(tape["hands"], len(tape["n"]))
            self.assertGreater(np.ptp(hands[:, 8]), 20)
            self.assertFalse(np.array_equal(hands[:, :8], hands[:, 8:]))
            for i, row in enumerate(tape["n"]):
                if i in tape["cuts"] or not row:
                    continue
                if row == tape["n"][i-1] and tape["camera"][i] == tape["camera"][i-1]:
                    np.testing.assert_array_equal(hands[i-1], hands[i])

    def test_invalid_hand_controls(self):
        for track in ([], [[0]*15], [[95]+[0]*15], [[0]*15+[-.1]], [[0]*7+[float("nan")]+[0]*8]):
            with self.assertRaises(ValueError):
                validate_hands(track, 1)
        validate_hands([[]], 1)

    def test_wrist_grasp(self):
        # hL은 손목보다 7cm 앞이다. 접촉하는 두 표면의 근삿값을 비교한다.
        tape = read("013")
        a, b = [skeleton(tape[actor][:21]) for actor in "nf"]
        palm = a["hL"] + .024 * unit(a["hL"] - a["eL"])
        wrist = b["hL"] - .077 * unit(b["hL"] - b["eL"])
        self.assertLess(np.linalg.norm(palm - wrist, axis=1).max(), .026)

    def test_elbow_plane(self):
        # 거의 편 팔도 회전축이 사라지지 않아야 한다.
        for code in ("030", "013", "020"):
            rows = np.array([row for row in read(code)["n"] if row])
            pts = skeleton(rows)
            for side, j in (("L", 27), ("R", 30)):
                hand = pts["h"+side]
                wrist = hand - .07 * unit(hand - pts["e"+side])
                axis = unit(wrist - pts["s"+side])
                pole = (pts["ch"] @ rows[:, j:j+3, None])[:, :, 0]
                self.assertGreater(np.linalg.norm(np.cross(axis, pole), axis=1).min(), .99)
        rows = read("030")["n"][167:170]
        pts = skeleton(rows)
        normal = unit(np.cross(pts["eL"]-pts["sL"], pts["hL"]-pts["eL"]))
        self.assertTrue(((normal[:-1]*normal[1:]).sum(axis=1) > .7).all())

    def test_duck(self):
        row = read("030")["n"][222]
        self.assertGreater(row[6], np.deg2rad(7))
        self.assertGreater(row[9], np.deg2rad(10))
        for code in ("030", "013", "020"):
            points = skeleton([r for r in read(code)["n"] if r])
            for side in "LR":
                self.assertGreater(points["t"+side][:, 1].min(), .01)

    def test_extension(self):
        # 가장 높이 올라간 발만 검사하면 회수 동작을 놓친다.
        peaks = {"074":194, "089":45, "099":214, "104":35, "132":183, "181":78,
                 "219":104, "239":79, "277":54, "279":211, "443":31, "446":198}
        for code, frame in peaks.items():
            with self.subTest(code=code):
                tape = read(code)
                pts = skeleton(tape["n"])
                index = tape["source"].index(frame)
                self.assertEqual(len(tape["hands"][index]), 16)
                self.assertGreater(knee(pts)[index], 163)
                self.assertGreater(pts["tR"][:, 1].min(), .01)
        tape = read("443")
        self.assertEqual(tape["source"][:51], list(range(9, 60)))
        pts = skeleton(tape["n"][:51])
        angles = knee(pts)
        self.assertLess(angles[26-9], 75)
        self.assertGreater(angles[29-9:35-9].min(), 160)
        self.assertLess(angles[39-9], 75)
        self.assertLess(np.ptp(pts["aL"], axis=0).max(), .002)
        self.assertLess(np.ptp(pts["aR"][44-9:], axis=0).max(), .002)

    def test_roll_on_ground(self):
        tape = read("290")
        a = tape["source"].index(115)
        b = tape["source"].index(136)
        pts = skeleton(tape["n"][a:b+1])
        for side in "LR":
            reach = np.linalg.norm(pts["hip"+side]-pts["a"+side], axis=1)
            self.assertGreater(reach.min(), .24)
            step = np.linalg.norm(np.diff(pts["k"+side], axis=0), axis=1)
            self.assertLess(step.max(), .28)

    def test_roll_moves_ankle_offset(self):
        # 발목 위치가 같아도 발의 장축 회전은 달라질 수 있다.
        row = read("089")["n"][45]
        other = list(row)
        other[44] += .6
        pts = skeleton([row, other])
        d = pts["tR"] - pts["aR"]
        self.assertGreater(np.linalg.norm(d[0] - d[1]), .04)
        np.testing.assert_allclose(np.linalg.norm(d[0]), np.linalg.norm(d[1]), atol=1e-6)


if __name__ == "__main__":
    unittest.main()
