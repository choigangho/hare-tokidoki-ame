import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

import zone_review as review


class ReviewTest(unittest.TestCase):
    def test_log(self):
        good = "F6 routes 5 failures 0\n"
        self.assertEqual(review.analyze(good)[0], 0)
        for bad in ["", good * 2, "ERROR\n" + good, "F6 routes 5 failures 1",
                    "F6 routes 0 failures 0"]:
            self.assertEqual(review.analyze(bad)[0], 1)

    def test_resume(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(review, "CACHE", Path(tmp)), \
                patch.object(review, "WORLD", Path(tmp)), \
                patch.object(review, "fingerprint", return_value="old") as fingerprint, \
                patch.object(review.subprocess, "run") as run, redirect_stdout(io.StringIO()) as out:
            (Path(tmp) / "coverage.csv").write_text(
                "구간,상태,촬영후보,대조기록\nRD044,미착수,,\n", encoding="utf-8")
            run.return_value.stdout = b"F6 routes 5 failures 0\n"
            run.return_value.returncode = 0
            self.assertEqual(review.check("RD044", "H225"), 0)
            fingerprint.return_value = "new"
            review.resume("RD044")
            self.assertIn("재검사 필요", out.getvalue())
            run.return_value.returncode = 1
            self.assertEqual(review.check("RD044", None), 1)
            folder = review.history("RD044")
            entry = json.loads((folder / "check.json").read_text())
            self.assertTrue(entry["failed"])
            self.assertEqual(entry["next"], "H225")
            self.assertEqual(len((folder / "metrics.jsonl").read_text().splitlines()), 2)


if __name__ == "__main__":
    unittest.main()
