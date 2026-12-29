"""화면 관측이 부족하거나 배역이 바뀐 손을 걸러 내고 자세 회귀를 확인한다."""
import importlib.util
import json
import unittest

import numpy as np

from bones import skeleton
from roles import path


def tape(code):
    return json.loads(path(code).read_text())


class StanceTest(unittest.TestCase):
    def test_back_view(self):
        # 등판을 계속 보여 주는 구간. 화면 밖의 발 위치는 고정으로 추정했다.
        pose = skeleton(tape("020")["n"][18:34])
        self.assertTrue((pose["ch"][:, 2, 2] < 0).all())
        for foot in ("aL", "aR", "tL", "tR"):
            self.assertLess(np.ptp(pose[foot], axis=0).max(), .00001)

    def test_kick_hold(self):
        shot = tape("089")
        for i in (41, 51):
            for key in ("n", "camera", "hands"):
                self.assertEqual(shot[key][i], shot[key][i-1])
        pts = skeleton(shot["n"])
        u, v = (pts[name][42] - pts["kR"][42] for name in ("hipR", "aR"))
        self.assertGreater(u @ v / (np.linalg.norm(u) * np.linalg.norm(v)), .4)


@unittest.skipUnless(importlib.util.find_spec("scipy"), "손 맞춤 도구에 SciPy 필요")
class EvidenceTest(unittest.TestCase):
    def test_distant_or_missing_wrist(self):
        from handfit import candidate

        class Sample:
            wrist = np.array([45., 60.])

        a = np.tile([45., 60., 4.], (21, 1))
        a[17, 0] += 12
        for b, ok in [(a, [False]*6), (a+[70, 0, 0], [True]*6)]:
            self.assertIsNone(candidate(Sample(), np.asarray, a, b, ok))
        self.assertIsNone(candidate(Sample(), np.asarray, a+80, a+80, [True]*6))

    @unittest.skipUnless(importlib.util.find_spec("cv2"), "왕복 추적에 OpenCV 필요")
    def test_motion_with_wrong_endpoint(self):
        from handfit import track
        img = np.random.default_rng(123).integers(0, 256, (160, 160), dtype=np.uint8)
        xy = np.array([[62., 60.], [95., 95.]])
        current = np.roll(img, (1, 2), axis=(0, 1))
        good = track(img, current, xy, xy + [[2, 1], [22, 1]])
        np.testing.assert_array_equal(good, [True, False])

    def test_stationary_arm_can_twist(self):
        from handfit import DIGITS, Hand, fit, project
        # 합성한 손에 대해 손목을 옮기지 않고도 회전 부호가 복원되는지 본다.
        q = [2**-.5, 0., 0., 2**-.5]  # 손의 로컬 Y축이 아래팔을 따라 카메라를 향한다.
        bones = {"hand_r": [0., 0., 0.] + q, "lowerarm_r": [0., 0., -.25] + q}
        for d, name in enumerate(DIGITS):
            for j, joint in enumerate(("01", "02", "03", "04_leaf")):
                bones[f"{name}_{joint}_r"] = [(d-2)*.022, 0., .09+j*.025] + q
        hand = Hand(bones, "R", [0.]*8)
        pixels = project([0, 0, 2, 0, 0, 0, 20], [640, 360])
        for roll in (-39, 39):
            pose = hand.pose([roll]+[0.]*7)
            np.testing.assert_allclose(pose[0], hand.wrist)
            estimate = fit(hand, pixels, pixels(pose))
            self.assertAlmostEqual(estimate[0], roll, delta=2.0)


if __name__ == "__main__":
    unittest.main()
