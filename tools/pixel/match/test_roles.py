"""외부 영상 없이 승인한 구간과 지지점, 타점 좌표를 검사한다."""
import json
import unittest

import numpy as np

from bones import head_basis, joints, skeleton
from roles import HEAD_REGIONS, PRIMARY, path, validate


def read(code):
    return json.loads(path(code).read_text())


class RolesTest(unittest.TestCase):
    def test_all(self):
        for code in PRIMARY:
            with self.subTest(code=code):
                validate(code, read(code))

    def test_excluded_people(self):
        for code, start, end in [
            ("006", 297, 341), ("024", 35, 50), ("029", 184, 201),
            ("029", 247, 318), ("031", 162, 329), ("035", 0, 55),
            ("035", 111, 124), ("036", 340, 354), ("046", 257, 313),
            ("103", 9, 59), ("114", 77, 180), ("116", 110, 198),
            ("157", 212, 261), ("167", 53, 121), ("189", 0, 22),
            ("219", 166, 182), ("043", 131, 144), ("132", 124, 144),
            ("132", 184, 252), ("237", 107, 153), ("249", 345, 379),
            ("251", 56, 94), ("256", 184, 243), ("272", 128, 143),
            ("272", 179, 197), ("282", 65, 85), ("431", 0, 53),
        ]:
            with self.subTest(code=code, start=start):
                t = read(code)
                self.assertTrue(set(t["source"]).isdisjoint(range(start, end+1)))
                t["source"][-1] = start
                with self.assertRaises(ValueError):
                    validate(code, t)

    def test_wrong_actor_in_valid_frame(self):
        t = read("195")
        i = t["source"].index(77)
        t["n"][i], t["f"][i] = t["f"][i], t["n"][i]
        with self.assertRaisesRegex(ValueError, "좌우"):
            validate("195", t)
        for code, (start, _, axis, *_) in HEAD_REGIONS.items():
            with self.subTest(code=code):
                t = read(code)
                frame = t["source"].index(start)
                t["n"][frame][0 if axis == 0 else 4] += 5
                with self.assertRaisesRegex(ValueError, "화면 위치"):
                    validate(code, t)

    def test_multiple_people_in_frame(self):
        # 200×112 기준. 전경 인물, 아래 매달린 사람, 왼쪽 전투원으로 옮겨가지 않는다.
        for code, start, end, axis, lo, hi in [
            ("006", 276, 296, 0, 0, 61),
            ("037", 61, 145, 1, 10, 39),
            ("209", 0, 254, 0, 135, 159),
        ]:
            t = read(code)
            points = joints(t, "n", [200, 112])
            selected = [pt["hd"][axis] for frame, pt in zip(t["source"], points)
                        if start <= frame <= end]
            self.assertGreaterEqual(min(selected), lo)
            self.assertLessEqual(max(selected), hi)

    def test_approach_from_left(self):
        t = read("195")
        n, f = [joints(t, who, [200, 112]) for who in "nf"]
        for a, b in zip(n, f):
            if b:
                self.assertGreater(a["hd"][0], b["hd"][0])
        # 원본 77번에서 상대의 주먹이 나기의 가슴 앞면에 닿는다. 나기의 손은 그보다 아래에 있다.
        # 화면상 가로 거리만 본다. 9픽셀은 목 중심에서 가슴 앞면과 주먹 두께까지다.
        first = next(frame for frame, a, b in zip(t["source"], n, f)
                     if b and a["nk"][0] - b["hR"][0] < 9)
        self.assertLessEqual(abs(first - 77), 1)
        t["f"][t["source"].index(77)] = []
        with self.assertRaises(ValueError):
            validate("195", t)

    def test_return_roll_and_cuts(self):
        self.assertEqual(read("159")["source"], list(range(26)))
        t = read("040")
        self.assertEqual([t["source"][i] for i in t["cuts"]], [24, 44, 56, 78, 109, 150, 175])
        t["cuts"][1] -= 1
        with self.assertRaises(ValueError):
            validate("040", t)

    def test_index(self):
        t = read("169")
        self.assertAlmostEqual(max(t["index"]), .98)
        for value in (-.01, 1.01, float("nan")):
            t["index"][0] = value
            with self.assertRaises(ValueError):
                validate("169", t)
        t["index"].pop()
        with self.assertRaises(ValueError):
            validate("169", t)

    def test_unknown(self):
        with self.assertRaises(ValueError):
            validate("198", read("189"))

    def test_skip_must_start_a_cut(self):
        t = read("029")
        t["cuts"].remove(t["source"].index(202))
        with self.assertRaises(ValueError):
            validate("029", t)

    def test_support(self):
        for code, start, end in [("089", 38, 55), ("074", 188, 196), ("074", 205, 217)]:
            t = read(code)
            toe = skeleton(t["n"])["tL"]
            held = toe[t["source"].index(start):t["source"].index(end)+1]
            self.assertLess(np.ptp(held, axis=0).max(), 1e-5)
            np.testing.assert_allclose(held[:, 1], .024, atol=1e-5)

    def test_punch(self):
        points = joints(read("167"), "n", [200, 112])
        for i, pos in enumerate([(149, 56), (143, 60), (115, 90), (128, 95),
                                 (128, 91), (124, 85), (126, 84), (126, 84)], 36):
            self.assertLess(np.linalg.norm(np.array(points[i]["hR"]) - pos), 2.1)

    def test_turn_without_moving_shoulders(self):
        rows = read("117")["n"]
        pts = skeleton(rows)
        self.assertLess(np.ptp(pts["ch"], axis=0).max(), 1e-5)
        front = head_basis(pts, rows)[:, :, 2]
        yaw = np.degrees(np.arctan2(front[:, 0], front[:, 2]))
        self.assertGreater(yaw[0] - yaw[-1], 55)
        self.assertLess(np.abs(np.diff(yaw)).max(), 8)

    def test_roll_clearance(self):
        for code in ("290", "282", "255"):
            with self.subTest(code=code):
                pts = skeleton(read(code)["n"])
                self.assertGreaterEqual(pts["hd"][:, 1].min(), .17)

    def test_pivot_ankle(self):
        # 발을 돌리는 동안 발끝은 움직일 수 있으므로 발목의 이동량을 잰다.
        for code, start, end, side in [
            ("272", 31, 47, "L"), ("272", 144, 154, "R"), ("443", 9, 31, "L"),
            ("239", 62, 79, "L"), ("279", 195, 213, "L"), ("446", 179, 200, "L"),
        ]:
            with self.subTest(code=code, start=start):
                t = read(code)
                first, last = (t["source"].index(v) for v in (start, end))
                ankle = skeleton(t["n"][first:last+1])["a"+side]
                self.assertLess(np.ptp(ankle, axis=0).max(), .002)
                np.testing.assert_allclose(ankle[:, 1], .1037, atol=.001)


if __name__ == "__main__":
    unittest.main()
