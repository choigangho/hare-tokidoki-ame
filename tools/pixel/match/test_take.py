"""원본 없이 샷 시간표와 두 사람의 투영을 확인한다."""
import unittest

from ann import N, F
from take import build


class ShotTest(unittest.TestCase):
    def test_hold_and_hidden_ankle(self):
        # 기존 측정값 일부에 시험용 카메라를 붙인다. 원본 카메라 측정값이 아니다.
        spec = {
            "fps": 30, "size": [498, 282], "range": [67, 74], "holds": [71],
            "camera": {67: [0, 1.25, 15, 0, 1.34, 0, 16],
                       74: [.04, 1.25, 15, .02, 1.34, 0, 16]},
        }
        for actor, marks in (("n", N), ("f", F)):
            spec[actor] = {"marks": {k: dict(marks[k]) for k in (67, 69, 72, 74)}}
        del spec["n"]["marks"][69]["aL"]
        track, errors = build(spec)
        self.assertIsNone(errors["n"][69]["aL"])
        self.assertLess(errors["n"][69]["hd"], 5)
        for name in ("camera", "n", "f"):
            rows = track[name]
            self.assertEqual(len(rows), 8)
            self.assertEqual(rows[3], rows[4])
            self.assertNotEqual(rows[4], rows[5])
        self.assertEqual(len(track["n"][0]), 51)
        self.assertAlmostEqual(track["camera"][3][0], .02)


if __name__ == "__main__":
    unittest.main()
