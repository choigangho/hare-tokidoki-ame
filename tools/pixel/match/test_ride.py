"""오토바이를 탄 줄에서 손은 손잡이에, 발은 발판에, 골반은 안장에 있는지 본다."""
import json
import unittest

import numpy as np

from bones import skeleton
from fit import eu
from refit import PLAYS
from ride import GRIP, PEG, SEAT

SIDE = [-1, 1, 1]


class Ride(unittest.TestCase):
    def test_rider_stays_on_bike(self):
        seen = 0
        for path in sorted(PLAYS.glob("*.json")):
            tape = json.loads(path.read_text())
            if "bike" not in tape:
                continue
            self.assertEqual(len(tape["bike"]), len(tape["n"]))
            at = [i for i, b in enumerate(tape["bike"]) if b]
            seen += len(at)
            bike = np.array([tape["bike"][i] for i in at])
            body = skeleton([tape["n"][i] for i in at])
            for k, (x, z, yaw, roll) in enumerate(bike):
                turn = eu(np.array([0., yaw, roll]))
                for joint, spot in (("hL", GRIP), ("hR", GRIP*SIDE), ("aL", PEG), ("aR", PEG*SIDE), ("pel", SEAT)):
                    gap = np.linalg.norm(body[joint][k] - turn@spot - [x, 0, z])
                    self.assertLess(gap, .02, (path.name, at[k], joint))
        self.assertGreater(seen, 400)

    def test_ride_is_smooth(self):
        for path in sorted(PLAYS.glob("*.json")):
            tape = json.loads(path.read_text())
            rows = tape.get("bike", [])
            for i in range(1, len(rows)):
                if i in tape["cuts"] or not rows[i] or not rows[i-1]:
                    continue
                step = np.abs(np.array(rows[i])-rows[i-1])
                self.assertLess(step[2:].max(), np.radians(6), (path.name, i))
                self.assertLess(step[:2].max(), .9, (path.name, i))


if __name__ == "__main__":
    unittest.main()
