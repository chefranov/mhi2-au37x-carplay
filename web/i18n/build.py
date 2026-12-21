#!/usr/bin/env python3
"""Build the translated landing pages from the English one.

    python3 web/i18n/build.py
    RELEASE_TAG=v1.2.8 RELEASE_DATE=2026-12-20 python3 web/i18n/build.py

web/index.html is the source.  Every language is a list of (English, translation)
pairs applied to it in order; the result goes to web/<lang>/index.html.  A pair
whose English text is not in the page stops the build, so an edit to the English
page cannot leave a translation silently behind: fix the pair and run it again.

The release written into the page (the version, its date, the download links) is a
fallback for when the GitHub API does not answer; with RELEASE_TAG and RELEASE_DATE
set (the Pages workflow takes them from the latest release) it is rewritten first,
and each language gets the date in its own words.

Text that is not translated on purpose (M.I.B. menu items, the Green Engineering
Menu, firmware names, file names) is simply not listed.
"""
import hashlib
import html
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
WEB = os.path.dirname(HERE)
SITE = "https://chefranov.github.io/mhi2-au37x-carplay/"

sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
from strings_uk import UK  # noqa: E402
from strings_ru import RU  # noqa: E402
from strings_zh import ZH  # noqa: E402

# en/ is the English page again, without the redirect, so a link to it opens
# in English whatever the browser's language; its canonical stays the root.
LANGS = {"en": [], "uk": UK, "ru": RU, "zh": ZH}
HTML_LANG = {"en": "en", "uk": "uk", "ru": "ru", "zh": "zh-CN"}
OG_LOCALE = {"en": "en_US", "uk": "uk_UA", "ru": "ru_RU", "zh": "zh_CN"}
REPO = "https://github.com/chefranov/mhi2-au37x-carplay"
AUTHOR = {"@type": "Person", "name": "Yevhen Chefranov", "url": "https://github.com/chefranov"}
RELEASE_RE = re.compile(r'data-released="(\d{4})-(\d\d)-(\d\d)">v(\d+\.\d+\.\d+)<')
MONTHS = {
    "en": "January February March April May June July August September October November December",
    "uk": "січня лютого березня квітня травня червня липня серпня вересня жовтня листопада грудня",
    "ru": "января февраля марта апреля мая июня июля августа сентября октября ноября декабря",
}


def long_date(y, m, d, lang):
    if lang == "zh":
        return "%s年%d月%d日" % (y, int(m), int(d))
    month = MONTHS[lang].split()[int(m) - 1]
    if lang == "en":
        return "%s %d, %s" % (month, int(d), y)
    return "%d %s %s %s" % (int(d), month, y, {"uk": "р.", "ru": "г."}[lang])


def release_of(page):
    m = RELEASE_RE.search(page)
    if not m:
        sys.exit("release: no data-released=\"YYYY-MM-DD\">vX.Y.Z< in the page")
    return m.groups()


def set_release(page, tag, date):
    """The page with another release written in: version, links, dates."""
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag) or not re.fullmatch(r"\d{4}-\d\d-\d\d", date):
        sys.exit("release: RELEASE_TAG must be vX.Y.Z and RELEASE_DATE YYYY-MM-DD")
    y, m, d, old = release_of(page)
    ny, nm, nd = date.split("-")
    page = page.replace("v" + old, tag)
    page = page.replace('data-released="%s-%s-%s"' % (y, m, d), 'data-released="%s"' % date)
    page = page.replace(long_date(y, m, d, "en"), long_date(ny, nm, nd, "en"))
    return page


SCHEMA_RE = re.compile(r"(<!-- schema:begin[^>]*-->\n).*?(<!-- schema:end -->)", re.S)


def plain(fragment):
    """Text of an HTML fragment: tags dropped, entities decoded, spaces folded."""
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", "", fragment))).strip()


def schema(page, url, lang):
    """JSON-LD for Google, read off the page itself so it always says what the
    page says: the program (a free SoftwareApplication with the release written
    into the page), the questions and answers, and the site."""
    def one(pattern):
        m = re.search(pattern, page, re.S)
        if not m:
            sys.exit("schema: %r not found in the page" % pattern)
        return m.group(1)

    desc = html.unescape(one(r'<meta name="description" content="([^"]*)"'))
    version = one(r'<div class="version" data-version[^>]*>([^<]+)</div>').strip()
    download = one(r'<a class="btn btn-primary" data-asset-sd href="([^"]+)"')
    image = one(r'<meta property="og:image" content="([^"]+)"')
    released = one(r'data-released="(\d{4}-\d{2}-\d{2})"')
    title = plain(one(r"<title>(.*?)</title>"))
    faq = [{"@type": "Question", "name": plain(q),
            "acceptedAnswer": {"@type": "Answer", "text": plain(a)}}
           for q, a in re.findall(r"<summary>(.*?)</summary><p>(.*?)</p>", page, re.S)]
    if not faq:
        sys.exit("schema: no questions found in the page")

    graph = [
        {"@type": "WebSite", "@id": SITE + "#site", "url": SITE,
         "name": "A3/Q2 CarPlay Patches", "inLanguage": ["en", "uk", "ru", "zh-CN"]},
        {"@type": "WebPage", "@id": url + "#page", "url": url, "name": title,
         "description": desc, "inLanguage": lang, "isPartOf": {"@id": SITE + "#site"},
         "primaryImageOfPage": image, "mainEntity": {"@id": url + "#app"}},
        {"@type": "SoftwareApplication", "@id": url + "#app",
         "name": "A3/Q2 CarPlay Patches", "alternateName": "mhi2-au37x-carplay",
         "description": desc, "url": url, "image": image,
         "applicationCategory": "UtilitiesApplication",
         "operatingSystem": "Audi MHI2 (MIB2 High) head unit, QNX",
         "softwareVersion": version.lstrip("v"), "datePublished": released,
         "downloadUrl": download, "installUrl": url + "#install",
         "releaseNotes": REPO + "/releases/tag/" + version,
         "license": REPO + "/blob/main/LICENSE", "sameAs": REPO,
         "isAccessibleForFree": True, "inLanguage": lang,
         "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
         "author": AUTHOR, "publisher": AUTHOR},
        {"@type": "FAQPage", "@id": url + "#faq", "inLanguage": lang, "mainEntity": faq},
    ]
    data = json.dumps({"@context": "https://schema.org", "@graph": graph},
                      ensure_ascii=False, indent=1)
    return '<script type="application/ld+json">\n%s\n</script>\n' % data


def with_schema(page, url, lang):
    block = schema(page, url, lang)
    out, n = SCHEMA_RE.subn(lambda m: m.group(1) + block + m.group(2), page)
    if n != 1:
        sys.exit("schema: the schema:begin/end markers are missing from the page")
    return out


def build(lang, pairs, src):
    out = src
    missing = []
    for en, tr in pairs:
        if en not in out:
            missing.append(en)
            continue
        out = out.replace(en, tr)
    if missing:
        sys.exit("%s: %d string(s) not found in index.html:\n  %s"
                 % (lang, len(missing), "\n  ".join(repr(m[:90]) for m in missing)))

    y, m, d, _ = release_of(out)
    out = out.replace(long_date(y, m, d, "en"), long_date(y, m, d, lang))

    # one level down: shared files are in the parent directory
    out = out.replace('<html lang="en">', '<html lang="%s">' % HTML_LANG[lang], 1)
    out = re.sub(r'(href|src)="(assets/|shots/)',
                 r'\1="../\2', out)
    # only the English page redirects by browser language
    out = re.sub(r"<!-- lang-redirect:start -->.*?<!-- lang-redirect:end -->\n", "", out, flags=re.S)
    out = out.replace('<meta property="og:type" content="website">',
                      '<meta property="og:type" content="website">\n'
                      '<meta property="og:locale" content="%s">' % OG_LOCALE[lang])
    if lang == "en":
        return with_schema(out, SITE, "en")
    out = out.replace('<meta property="og:url" content="%s">' % SITE,
                      '<meta property="og:url" content="%s%s/">' % (SITE, lang))
    out = out.replace(SITE + "assets/img/og-en.png", SITE + "assets/img/og-%s.png" % lang)
    out = out.replace('<link rel="canonical" href="%s">' % SITE,
                      '<link rel="canonical" href="%s%s/">' % (SITE, lang))
    return with_schema(out, "%s%s/" % (SITE, lang), HTML_LANG[lang])


def with_asset_versions(page):
    """?v= on the stylesheet and the script is a hash of the file, so a
    change to either reaches visitors past their cache and the CDN's."""
    for name in ("site.css", "site.js"):
        with open(os.path.join(WEB, "assets", name), "rb") as f:
            h = hashlib.sha1(f.read()).hexdigest()[:10]
        page = re.sub(r"assets/%s\?v=[0-9a-z]+" % re.escape(name), "assets/%s?v=%s" % (name, h), page)
    return page


def main():
    path = os.path.join(WEB, "index.html")
    with open(path, encoding="utf-8") as f:
        src = f.read()
    tag, date = os.environ.get("RELEASE_TAG"), os.environ.get("RELEASE_DATE")
    if tag or date:
        src = set_release(src, tag or "", date or "")
        print("release %s, %s" % (tag, date))
    # the English page gets its JSON-LD and asset versions written in place
    src = with_asset_versions(with_schema(src, SITE, "en"))
    with open(path, "w", encoding="utf-8") as f:
        f.write(src)
    print("web/index.html (schema)")
    for lang, pairs in LANGS.items():
        page = build(lang, pairs, src)
        os.makedirs(os.path.join(WEB, lang), exist_ok=True)
        with open(os.path.join(WEB, lang, "index.html"), "w", encoding="utf-8") as f:
            f.write(page)
        print("web/%s/index.html" % lang)


if __name__ == "__main__":
    main()
