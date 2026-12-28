"""외부 영상 없이 동작 자료의 골격, 지지발과 손 접촉을 검사한다."""
import json
import unittest

import numpy as np

from bones import joints, skeleton
from fit import R
from where import ROOT


def read(number):
    path = ROOT / "game/pixel/move/plays" / f"study_{number}.json"
    return json.loads(path.read_text())


class StudyTest(unittest.TestCase):
    def test_timeline_and_bones(self):
        for number, count, fps in ((30,277,30), (13,97,15), (20,114,15), (127,205,25)):
            t = read(number)
            self.assertEqual(t["fps"], fps)
            self.assertEqual(len(t["camera"]), count)
            self.assertEqual(sorted(set(t["cuts"])), t["cuts"])
            self.assertEqual(t["cuts"][0], 0)
            self.assertLess(t["cuts"][-1], count)
            for who in "nf":
                self.assertEqual(len(t[who]), count)
                self.assertEqual(len(joints(t, who, t["size"])), count)
                rows = [r for r in t[who] if r]
                if not rows:
                    continue
                self.assertEqual(np.shape(rows), (len(rows),51))
                self.assertTrue(np.isfinite(rows).all())
                pts = skeleton(rows)
                for side in "LR":
                    for x, y, a, b, delta in [
                        ("s","e","upperarm","lowerarm",0),
                        ("e","h","lowerarm","hand",.07),
                        ("hip","k","thigh","calf",0),
                        ("k","a","calf","foot",0),
                    ]:
                        suffix = "_"+side.lower()
                        length = np.linalg.norm(R[a+suffix]-R[b+suffix])+delta
                        measured = np.linalg.norm(pts[x+side]-pts[y+side],axis=1)
                        with self.subTest(clip=number, actor=who, bone=x+side):
                            np.testing.assert_allclose(measured, length, atol=1e-5)

    def test_rival_only(self):
        # 두 시험본의 재생 번호에는 첫 장을 한 번 더 둔 길이가 포함된다.
        for number, start, end in [(13, 32, 34), (20, 103, 110)]:
            t = read(number)
            self.assertEqual([j for j, row in enumerate(t["n"]) if not row],
                             list(range(start, end + 1)))
            self.assertTrue(all(t["f"][start:end+1]))

    def test_support(self):
        groups = {
            127: [(51,132,"L"),(154,178,"L"),(201,204,"L"),
                  (35,105,"R"),(121,154,"R"),(178,200,"R")],
            30: [(140,145,"L"),(146,151,"R"),(164,180,"R"),(181,188,"L"),
                 (213,219,"L"),(220,226,"R"),(227,237,"L"),(238,243,"R")],
        }
        for number, spans in groups.items():
            t = read(number)
            for a,b,side in spans:
                o = skeleton(t["n"][a:b+1])
                with self.subTest(clip=number, start=a):
                    ankle = o["a"+side]
                    self.assertLess(np.ptp(ankle,axis=0).max(), .002)
                    if number==127:
                        self.assertLess(np.ptp(o["t"+side],axis=0).max(), .002)

    def test_contact(self):
        t = read(30)
        for i, hand in ((168,"hL"),(179,"hR"),(180,"hR")):
            pair = skeleton([t[k][i] for k in "nf"])[hand]
            self.assertLess(np.linalg.norm(pair[0]-pair[1]),.1)


if __name__ == "__main__":
    unittest.main()
