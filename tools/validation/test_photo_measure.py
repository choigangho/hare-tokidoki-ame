import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np

from photo_measure import cached, ground, rays, signature, triangulate


class PhotoMeasureTest(unittest.TestCase):
    def test_ground(self):
        center = [[319.5, 319.5]]
        a = rays(center, 0, -45)
        np.testing.assert_allclose(ground(a, 1.6, [0, .2]), [[0, -.4, -2]], atol=1e-10)
        with self.assertRaises(ValueError):
            ground(rays(center, 0, 0), 1.6, [0, 0])

    def test_pair(self):
        a = rays([[319.5, 319.5]], 0, 0)
        b = rays([[159.5, 319.5]], 0, 0)
        points, gaps = triangulate(a, b, np.array([1, 0, 0]))
        np.testing.assert_allclose(points, [[0, 0, -2]], atol=1e-10)
        np.testing.assert_allclose(gaps, [0], atol=1e-10)
        with self.assertRaises(ValueError):
            triangulate(a, a, np.array([1, 0, 0]))

    def test_cache(self):
        with TemporaryDirectory() as name:
            folder = Path(name)
            f = folder / "input"
            f.write_bytes(b"1")
            key = signature([f])
            cached("test", key, lambda: (3,), folder)
            self.assertEqual(cached("test", key, self.fail, folder)[0], 3)
            f.write_bytes(b"2")
            self.assertEqual(cached("test", signature([f]), lambda: (4,), folder)[0], 4)
            (folder / "test.npz").write_bytes(b"broken")
            self.assertEqual(cached("test", signature([f]), lambda: (5,), folder)[0], 5)


if __name__ == "__main__":
    unittest.main()
