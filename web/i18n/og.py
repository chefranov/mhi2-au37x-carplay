#!/usr/bin/env python3
"""Render the social preview images, web/assets/img/og-<lang>.png (1200x630).

    python3 web/i18n/build.py && python3 web/i18n/og.py

Each image is the page's own hero, frozen: the eyebrow, the headline and the
cluster SVG taken from web/index.html and web/<lang>/index.html
(so the street names on the cluster are translated too), laid out on a 1200x630
card and screenshotted with headless Chrome.  CHROME overrides the browser path.
"""
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
WEB = os.path.dirname(HERE)
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
PAGES = {"en": "index.html", "uk": "uk/index.html", "ru": "ru/index.html", "zh": "zh/index.html"}

# the tile's frame to freeze on: the arrow has turned and is half filled
FRAME = 100
COLS, FW, FH = 9, 315, 230

CARD = """<!DOCTYPE html>
<html lang="{lang}"><head><meta charset="utf-8">
<link rel="stylesheet" href="file://{docs}/assets/site.css">
<style>
  html, body {{ margin: 0; width: 1200px; height: 630px; overflow: hidden; background: #0a0c0f; }}
  .og {{
    position: relative; width: 1200px; height: 630px; box-sizing: border-box;
    padding: 34px 60px 0; text-align: center;
    background:
      radial-gradient(560px 300px at 18% 8%, rgba(48, 209, 88, .16), transparent 70%),
      radial-gradient(620px 340px at 84% 14%, rgba(61, 155, 255, .18), transparent 70%),
      #0a0c0f;
  }}
  .og .brand {{ justify-content: center; font-size: 22px; margin-bottom: 14px; }}
  .og .brand-mark {{ width: 34px; height: 34px; border-radius: 9px; }}
  .og h1 {{ font-size: 50px; line-height: 1.08; margin: 0 0 10px; }}
  .og .eyebrow {{ margin: 0 0 18px; }}
  .og svg#hero-svg {{ width: 860px; height: auto; display: block; margin: 0 auto; }}
</style></head>
<body><div class="og hero">
  <div class="brand">{brand}</div>
  <h1>{h1}</h1>
  <p class="eyebrow">{eyebrow}</p>
  {svg}
</div>
<script>
  var svg = document.getElementById("hero-svg");
  svg.pauseAnimations();
  svg.setCurrentTime(5.4);
  var t = document.getElementById("t-frames");
  if (t) t.setAttribute("viewBox", "{vb}");
  /* the distance that goes with that frame, as site.js would count it */
  var c = document.getElementById("c-dist");
  var unit = c ? c.getAttribute("data-unit") : " m";
  ["c-dist", "t-dist"].forEach(function (id) {{
    var e = document.getElementById(id); if (e) e.textContent = "{dist}" + unit;
  }});
  var spd = document.getElementById("spd"); if (spd) spd.textContent = "38";
  var n = document.getElementById("spd-needle"); if (n) n.setAttribute("transform", "rotate(" + (135 + 38 * 1.05) + ")");
</script>
</body></html>
"""


def one(pattern, page, what):
    m = re.search(pattern, page, re.S)
    if not m:
        sys.exit("og: %s not found" % what)
    return m.group(1)


def main():
    out_dir = os.path.join(WEB, "assets", "img")
    vb = "%d %d %d %d" % ((FRAME % COLS) * FW, (FRAME // COLS) * FH, FW, FH)
    # site.js: p = frame/135, k = p/0.92, distance = 400 * (1 - k) rounded to 10
    k = min(1.0, FRAME / 135.0 / 0.92)
    dist = int(round(400 * (1 - k) / 10.0) * 10)
    with tempfile.TemporaryDirectory() as tmp:
        for lang, rel in PAGES.items():
            with open(os.path.join(WEB, rel), encoding="utf-8") as f:
                page = f.read()
            svg = one(r'(<svg id="hero-svg".*?</svg>\s*</div>)', page, "hero svg")
            svg = svg[:svg.rindex("</div>")]
            # the frames image and other relative paths, from the card's point of view
            svg = re.sub(r'href="(?:\.\./)?assets/', 'href="file://%s/assets/' % WEB, svg)
            html = CARD.format(
                lang=lang, docs=WEB, vb=vb, svg=svg, dist=dist,
                brand=one(r'<a class="brand" href="#">(.*?)</a>', page, "brand"),
                h1=one(r"<h1>(.*?)</h1>", page, "h1"),
                eyebrow=one(r'<p class="eyebrow">(Audi A3 8V[^<]*)</p>', page, "eyebrow"))
            card = os.path.join(tmp, "og-%s.html" % lang)
            with open(card, "w", encoding="utf-8") as f:
                f.write(html)
            png = os.path.join(out_dir, "og-%s.png" % lang)
            subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                            "--allow-file-access-from-files", "--window-size=1200,630",
                            "--virtual-time-budget=3000", "--screenshot=" + png, "file://" + card],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print(os.path.relpath(png, os.path.dirname(WEB)))


if __name__ == "__main__":
    main()
