"""Render the README comparison from the portable SmartPixel ramp reference."""
import argparse
from itertools import groupby
from pathlib import Path

from verify_ramp import ramp_preview

ASSET = Path(__file__).resolve().parents[1] / "docs/assets/tone-ramp-comparison.svg"
X, STEP = 64, 2


def swatches(values, y):
    left = X
    for value, run in groupby(values):
        width = STEP * sum(1 for _ in run)
        shade = f"{value:02x}" * 3
        yield f'<rect x="{left}" y="{y}" width="{width}" height="36" fill="#{shade}"/>'
        left += width


def render():
    reference = list(range(256))
    output, clipped = ramp_preview()
    cutoff = X + STEP * (len(reference) - clipped)
    before = "\n".join(swatches(reference, 99))
    after = "\n".join(swatches(output, 195))
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="640" height="307" viewBox="0 0 640 307" role="img" aria-labelledby="title desc">
<title id="title">Brightness and contrast: before and after</title>
<desc id="desc">Two grayscale ramps use the same input positions from 0 to 255. The input progresses from black to white; the transformed ramp starts at 20 and clips all {clipped} input levels from 157 through 255.</desc>
<rect width="640" height="307" rx="16" fill="#0f172a"/>
<g font-family="system-ui,sans-serif" fill="#e2e8f0">
<text x="64" y="43" font-size="27" font-weight="700">Brightness + contrast</text>
<text x="64" y="80" font-size="21" font-weight="650">Before · grayscale input</text>
<text x="64" y="176" font-size="21" font-weight="650">After · gain 1.5, offset +20</text>
<text x="64" y="276" font-size="17">Input 0</text>
<text x="576" y="276" font-size="17" text-anchor="end">Input 255</text>
<text x="{cutoff + 9}" y="176" font-size="18" fill="#67e8f9">{clipped} clipped levels</text>
</g>
<g shape-rendering="crispEdges">
{before}
{after}
</g>
<rect x="63.5" y="98.5" width="513" height="37" fill="none" stroke="#64748b"/>
<rect x="63.5" y="194.5" width="513" height="37" fill="none" stroke="#64748b"/>
<path d="M{cutoff} 189V244H576V235" stroke="#67e8f9" stroke-width="2" fill="none"/>
</svg>
'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare the checked-in graphic")
    args = parser.parse_args()
    data = render().encode("utf-8")
    if args.check:
        if ASSET.read_bytes() != data:
            parser.exit(1, "Regenerate the tone-ramp comparison with this command without --check.\n")
        print("Tone-ramp comparison matches.")
    else:
        ASSET.write_bytes(data)
        print("Wrote docs/assets/tone-ramp-comparison.svg")


if __name__ == "__main__":
    main()
