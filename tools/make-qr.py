#!/usr/bin/env python3
"""Make print-ready QR codes for every home and every "available" link.

Reads qr/targets.json (written by `node tools/build-home-pages.mjs`) and writes, into qr/:
  <name>.svg   vector, for printers and signboards (scales to any size)
  <name>.png   1200 x 1200 px, for social posts, flyers and WhatsApp
  index.html   a printable sheet with every code, its label and where it points today

Each code encodes the page URL plus ?utm_source=qr, so scans can be told apart once analytics is added.

  pip install qrcode==8.0 pillow
  python3 tools/make-qr.py

Re-run after changing SITE in tools/build-home-pages.mjs (for example when the own domain is ready).
Codes for /available/... links never need reprinting: the build re-points those links whenever availability changes.
"""
import html, json, pathlib
import qrcode
import qrcode.image.svg

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "qr"
NAVY = "#142235"
data = json.loads((OUT / "targets.json").read_text(encoding="utf-8"))


def make(url):
    q = qrcode.QRCode(error_correction=qrcode.constants.ERROR_CORRECT_Q, border=4, box_size=10)
    q.add_data(url)
    q.make(fit=True)
    return q


cards = []
for t in data["targets"]:
    url = t["url"] + "?utm_source=qr"
    q = make(url)
    svg = q.make_image(image_factory=qrcode.image.svg.SvgPathFillImage).to_string(encoding="unicode")
    svg = svg.replace('fill="#000000"', f'fill="{NAVY}"')
    (OUT / f"{t['name']}.svg").write_text(svg, encoding="utf-8")
    n = q.modules_count + 2 * q.border
    q.box_size = max(1, 1200 // n)
    q.make_image(fill_color=NAVY, back_color="white").convert("RGB").resize((1200, 1200)).save(OUT / f"{t['name']}.png")
    cards.append(
        f'<figure><img src="{t["name"]}.svg" alt="QR code for {html.escape(t["label"])}">'
        f'<figcaption><b>{html.escape(t["label"])}</b><span>{html.escape(url)}</span>'
        f'<em>Points to now: {html.escape(t["now"])}</em>'
        f'<span class="dl"><a href="{t["name"]}.svg" download>SVG</a> · <a href="{t["name"]}.png" download>PNG</a></span></figcaption></figure>'
    )

test = "netlify.app" in data["site"]
(OUT / "index.html").write_text(f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow"><title>Mativio QR codes</title>
<style>
body{{font:15px/1.5 "DM Sans",system-ui,sans-serif;color:{NAVY};background:#fff;margin:24px}}
h1{{font:500 32px "Cormorant Garamond",Georgia,serif;margin:0 0 6px}}
.warn{{background:#fff4dc;border:1px solid #e3c79d;border-radius:10px;padding:10px 14px;max-width:70ch}}
main{{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:20px;margin-top:20px}}
figure{{margin:0;border:1px solid #e7dac6;border-radius:14px;padding:14px;break-inside:avoid;text-align:center}}
figure img{{width:100%;max-width:200px;height:auto}}
figcaption{{display:grid;gap:2px;font-size:13px}}figcaption b{{font-size:15px}}figcaption span{{word-break:break-all;color:#525A58}}
figcaption em{{font-style:normal;color:#80613C}}a{{color:#80613C}}.dl{{margin-top:4px;color:#80613C}}
@media print{{.warn,.dl{{display:none}}body{{margin:0}}}}
</style></head><body>
<h1>Mativio QR codes</h1>
<p>Home codes go straight to that home. "Best available" codes always go to whichever home is available, so they never need reprinting.</p>
{'<p class="warn"><b>Test domain.</b> These codes point to ' + html.escape(data["site"]) + '. Don&#39;t print them for real use until the own domain is set; then re-run the build and this tool.</p>' if test else ''}
<main>{''.join(cards)}</main>
</body></html>
""", encoding="utf-8")
print(f"Wrote {len(cards)} QR codes (SVG + PNG) and qr/index.html for {data['site']}")
