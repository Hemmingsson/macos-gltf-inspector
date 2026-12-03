"""Apply after SeeCode export: keep the Finder extension boxes 26px apart."""
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
svg = path.read_text()
# Keep absolute coordinates so the existing node reveal animation still works.
start = svg.index('<g class="sc-node', svg.index('data-sc-node="ql"'))
end = svg.index('</g>', start) + 4
node = svg[start:end]
if 'data-sc-node="thumb"' not in node:
    raise SystemExit('Expected thumbnail node after Quick Look')
node = re.sub(r' y="([\d.]+)"', lambda m: f' y="{float(m[1]) - 64:g}"', node)
svg = svg[:start] + node + svg[end:]
svg = svg.replace('L720,292.5 Q720,298 725.5,298 L731,298', 'L720,228.5 Q720,234 725.5,234 L731,234')
svg = svg.replace('M738,298 L730,301.2 L730,294.8 Z', 'M738,234 L730,237.2 L730,230.8 Z')
svg = svg.replace('x="722" y="120" width="164" height="220"', 'x="722" y="120" width="164" height="156"')
svg = svg.replace('height="432"', 'height="368"').replace('viewBox="-40 -52 964 432"', 'viewBox="-40 -52 964 368"')
path.write_text(svg)
