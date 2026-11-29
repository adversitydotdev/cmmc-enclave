"""Tests for scripts/time-stages."""

import importlib.machinery
import importlib.util
import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
_loader = importlib.machinery.SourceFileLoader("time_stages", str(REPO / "scripts/time-stages"))
_spec = importlib.util.spec_from_loader("time_stages", _loader)
ts = importlib.util.module_from_spec(_spec)
sys.modules["time_stages"] = ts
_loader.exec_module(ts)


class TestTimeStages(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp, ignore_errors=True)
        self.cfg = self.tmp / "config"
        self.cfg.mkdir()
        state = {
            "stages": {
                "org": {"status": "complete", "duration_s": 10, "start": "t0", "end": "t1"},
                "manual-workspace": {"status": "complete", "duration_s": 100, "start": "t2", "end": "t3"},
            }
        }
        (self.cfg / ".bootstrap-state.json").write_text(json.dumps(state))

    def test_csv_categories(self):
        out = self.cfg / "out.csv"
        ts.write_csv(ts.rows_from_state(ts.load_state(self.cfg), wizard_seconds=5), out)
        lines = out.read_text().strip().splitlines()
        self.assertEqual(lines[0], "stage,category,status,duration_s,start,end")
        self.assertIn("wizard-fill,on_clock", lines[1])
        self.assertIn("org,on_clock", lines[2])
        self.assertIn("manual-workspace,vendor_wait", lines[3])


if __name__ == "__main__":
    unittest.main()