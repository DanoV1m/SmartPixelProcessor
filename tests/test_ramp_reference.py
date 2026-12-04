"""Independent checks of the portable documentation example, not MATLAB UI tests."""
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path
import json
import runpy
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
EXAMPLE = ROOT / "examples" / "verify_ramp.py"


class RampReferenceTests(unittest.TestCase):
    def test_every_intensity_against_the_documented_formula(self):
        values, clipped = runpy.run_path(str(EXAMPLE))["ramp_preview"]()
        reference = [Decimal(level) * Decimal("1.5") + 20 for level in range(256)]
        expected = [
            int(min(Decimal(255), value).quantize(Decimal(1), rounding=ROUND_HALF_UP))
            for value in reference
        ]
        self.assertEqual(values, expected)
        self.assertEqual(clipped, sum(value > 255 for value in reference))

    def test_readme_command_from_the_repository_root(self):
        result = subprocess.check_output(
            [sys.executable, "examples/verify_ramp.py"], cwd=ROOT, text=True
        )
        self.assertEqual(
            json.loads(result),
            {
                "input_samples": [0, 64, 128, 192, 255],
                "output_samples": [20, 116, 212, 255, 255],
                "clipped_levels": 99,
                "total_levels": 256,
            },
        )

    def test_published_chart_matches_its_source_data(self):
        subprocess.run(
            [sys.executable, "scripts/render_research_evidence.py", "--check"],
            cwd=ROOT,
            check=True,
        )
