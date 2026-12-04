"""Check the generated graphic and every depicted intensity."""
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path
import subprocess
import sys
import unittest
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
ASSET = ROOT / "docs/assets/tone-ramp-comparison.svg"
SVG = "{http://www.w3.org/2000/svg}"


class RampComparisonTests(unittest.TestCase):
    def test_readme_asset_is_current(self):
        subprocess.run([sys.executable, "examples/render_ramp_comparison.py", "--check"],
                       cwd=ROOT, check=True)
        self.assertIn('src="docs/assets/tone-ramp-comparison.svg"',
                      (ROOT / "README.md").read_text(encoding="utf-8"))

    def test_svg_depicts_all_256_input_and_transformed_values(self):
        root = ElementTree.parse(ASSET).getroot()
        bands = root.find(f"{SVG}g[@shape-rendering='crispEdges']")
        expected = [int(min(Decimal(255), Decimal(i)*Decimal("1.5")+20)
                        .quantize(Decimal(1), rounding=ROUND_HALF_UP))
                    for i in range(256)]
        for y, values in ((99, list(range(256))), (195, expected)):
            swatches = [r for r in bands if r.get("y") == str(y)]
            left = 64
            actual = []
            for rect in swatches:
                width = int(rect.get("width"))
                self.assertEqual(int(rect.get("x")), left)
                self.assertEqual(width % 2, 0)
                channels = rect.get("fill")[1:]
                self.assertEqual(channels, channels[:2] * 3)
                actual.extend([int(channels[:2], 16)] * (width // 2))
                left += width
            self.assertEqual(actual, values)
            self.assertEqual(left, 576)
        self.assertIn("99 input levels from 157 through 255", root.find(f"{SVG}desc").text)
