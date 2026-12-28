"""외부 영상 없이 승인한 구간과 지지점, 타점 좌표를 검사한다."""
import json
import unittest

import numpy as np

from bones import joints, skeleton
from roles import PRIMARY, path, validate


def read(code):
    return json.loads(path(code).read_text())


class RolesTest(unittest.TestCase):
    def test_all(self):
        for code in PRIMARY:
            with self.subTest(code=code):
                validate(code, read(code))

    def test_foreground_and_reverse(self):
        for code, excluded in [
            ("029", range(184, 202)), ("159", range(14, 26)),
            ("167", range(53, 122)), ("189", range(24)),
        ]:
            t = read(code)
            self.assertTrue(set(t["source"]).isdisjoint(excluded))
            t["source"][-1] = excluded.start
            with self.assertRaises(ValueError):
                validate(code, t)

    def test_unknown(self):
        with self.assertRaises(ValueError):
            validate("198", read("189"))

    def test_skip_must_start_a_cut(self):
        t = read("029")
        t["cuts"].remove(t["source"].index(202))
        with self.assertRaises(ValueError):
            validate("029", t)

    def test_support(self):
        t = read("089")
        toe = skeleton(t["n"])["tL"]
        held = toe[t["source"].index(38):t["source"].index(55)+1]
        self.assertLess(np.ptp(held, axis=0).max(), 1e-5)
        np.testing.assert_allclose(held[:, 1], .024, atol=1e-5)

    def test_punch(self):
        points = joints(read("167"), "n", [200, 112])
        for i, pos in enumerate([(149, 56), (143, 60), (115, 90), (128, 95),
                                 (128, 91), (124, 85), (126, 84), (126, 84)], 36):
            self.assertLess(np.linalg.norm(np.array(points[i]["hR"]) - pos), 2.1)


if __name__ == "__main__":
    unittest.main()
