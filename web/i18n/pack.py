#!/usr/bin/env python3
"""Pack the hero animation of the assembled site.

    python3 web/i18n/pack.py _site

Runs on the copy that is published (.github/workflows/pages.yml), never on web/.
In every page the content of <svg id="hero-svg"> is minified and its characters
swapped by a table made from the svg's own data-copyright, and a few lines of
script put it back while the page loads.  So the drawing is not in the page
source, and it only unpacks with the copyright notice in place.  This keeps it
from being lifted in passing; it is not a protection against somebody who runs
the page.  A swap of characters, and not a cipher, because it still compresses.
"""
import json
import os
import re
import sys

HERO_RE = re.compile(r'(<svg id="hero-svg"[^>]*\sdata-copyright="([^"]+)"[^>]*>)(.*?)</svg>(?=\s*</div>)', re.S)

# the same table as in table(); H is where the site lives
LOADER = """<script>(function(s,p){\
var k=s.getAttribute("data-copyright")||"",h=2166136261,t=[],i,j,c;\
for(i=0;i<k.length;i++)h=Math.imul(h^k.charCodeAt(i),16777619)>>>0;\
for(i=0;i<95;i++)t[i]=i;\
for(i=94;i>0;i--){h=(Math.imul(h,1664525)+1013904223)>>>0;j=(h>>>8)%(i+1);c=t[i];t[i]=t[j];t[j]=c}\
var r=[];for(i=0;i<95;i++)r[t[i]]=i;\
var o="";for(i=0;i<p.length;i++){c=p.charCodeAt(i);o+=c>31&&c<127?String.fromCharCode(r[c-32]+32):p[i]}\
s.innerHTML=o;\
if(!/^(chefranov\\.github\\.io|localhost|127\\.0\\.0\\.1|)$/.test(location.hostname)){\
c=document.createElementNS(s.namespaceURI,"text");c.setAttribute("x","415");c.setAttribute("y","20");\
c.setAttribute("text-anchor","middle");c.setAttribute("font-size","14");c.setAttribute("fill","#fff");\
c.textContent=k;s.appendChild(c)}\
})(document.getElementById("hero-svg"),%s)</script>"""


def table(key):
    h = 2166136261
    for ch in key:
        h = ((h ^ ord(ch)) * 16777619) & 0xffffffff
    t = list(range(95))
    for i in range(94, 0, -1):
        h = (h * 1664525 + 1013904223) & 0xffffffff
        j = (h >> 8) % (i + 1)
        t[i], t[j] = t[j], t[i]
    return t


def pack(page, name):
    m = HERO_RE.search(page)
    if not m:
        sys.exit("%s: no <svg id=\"hero-svg\" data-copyright=...>" % name)
    svg = re.sub(r"<!--.*?-->", "", m.group(3), flags=re.S)
    svg = re.sub(r">\s*\n\s*<", "><", svg)
    svg = re.sub(r"\s*\n\s*", " ", svg).strip()
    t = table(m.group(2))
    swapped = "".join(chr(t[ord(c) - 32] + 32) if " " <= c <= "~" else c for c in svg)
    data = json.dumps(swapped, ensure_ascii=False).replace("<", "\\u003c")
    return page[:m.start()] + m.group(1) + "</svg>" + LOADER.replace("%s", data) + page[m.end():]


def main():
    site = sys.argv[1]
    for sub in ("", "en", "uk", "ru", "zh"):
        path = os.path.join(site, sub, "index.html")
        with open(path, encoding="utf-8") as f:
            page = f.read()
        out = pack(page, path)
        with open(path, "w", encoding="utf-8") as f:
            f.write(out)
        print("%s: hero packed, %d -> %d characters" % (path, len(page), len(out)))


if __name__ == "__main__":
    main()
