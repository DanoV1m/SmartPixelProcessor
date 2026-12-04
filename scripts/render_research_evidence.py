"""Render the checked-in chart from archived, aggregate measurements."""
from csv import DictReader
from html import escape
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
CSV = ROOT / 'docs/research/segmentation-holdout.csv'
SVG = ROOT / 'docs/assets/segmentation-holdout.svg'


def render():
    with CSV.open(encoding='utf-8', newline='') as f:
        rows = list(DictReader(f))
    groups = list(dict.fromkeys((r['subset'], r['frames']) for r in rows))
    if len(groups) != 2 or len(rows) != 4:
        raise ValueError('Expected two methods on each of two subsets')
    items = []
    for i, (subset, frames) in enumerate(groups):
        top = 110 + 100 * i
        items.append(f'<text x="30" y="{top - 12}" class="section">{escape(subset)} · {int(frames)} frames</text>')
        scores = {r['method']: float(r['mean_iou']) for r in rows if r['subset'] == subset}
        for j, (name, color) in enumerate((('Selector', '#64748b'), ('Global Otsu', '#0e7490'))):
            y, value = top + 30 * j, scores[name]
            if not 0 <= value <= 1:
                raise ValueError('IoU must be between zero and one')
            width = 470 * value
            items.append(f'<text x="30" y="{y + 15}">{name}</text><rect x="155" y="{y}" width="{width:.1f}" height="18" rx="5" fill="{color}"/><text x="{164 + width:.1f}" y="{y + 15}">{value:.3f}</text>')
    parts = '\n'.join(items)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 740 337" role="img" aria-labelledby="title" aria-describedby="desc">
<title id="title">Global Otsu beats the automatic selector on both holdout subsets</title>
<desc id="desc">Horizontal bars display mean intersection over union from zero to one. Exact values are also available as a table.</desc>
<style>text{{font:15px system-ui,sans-serif;fill:#0f172a}}.headline{{font-size:24px;font-weight:700}}.section{{font-weight:650}}.muted{{fill:#334155}}</style>
<rect width="740" height="337" rx="16" fill="#f1f5f9"/>
<text x="30" y="44" class="headline">Two microscopy holdouts, same winner</text>
<text x="30" y="67" class="muted">Mean mask IoU · higher is better · exploratory research only</text>
{parts}
<path d="M155 289H625m-470-4v8m235-8v8m235-8v8" stroke="#475569" fill="none"/>
<text x="155" y="314" text-anchor="middle">0</text><text x="390" y="314" text-anchor="middle">0.5</text><text x="625" y="314" text-anchor="middle">1.0</text>
</svg>
'''


if __name__ == '__main__':
    chart = render()
    if sys.argv[1:] == ['--check']:
        if SVG.read_text(encoding='utf-8') != chart:
            raise SystemExit('Chart differs from the aggregate data')
    elif not sys.argv[1:]:
        SVG.write_text(chart, encoding='utf-8', newline='\n')
    else:
        raise SystemExit('Usage: render_research_evidence.py [--check]')
