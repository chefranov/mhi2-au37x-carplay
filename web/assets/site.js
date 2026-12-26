/* MHI2 AU37x CarPlay patches - landing page.  Shared by every language.
 * (c) 2026 Yevhen Chefranov, github.com/chefranov/mhi2-au37x-carplay.  All rights
 * reserved: the cluster animation is the author's own work, ask before reusing it. */
(function () {
  "use strict";

  var REPO = "chefranov/mhi2-au37x-carplay";
  var lang = document.documentElement.lang || "en";

  /* ---------------------------------------------------------- latest release
   * The page ships with the last release written in; the API only refreshes
   * it, so the buttons work without JavaScript or when the API says no. */
  function setText(sel, text) {
    var els = document.querySelectorAll(sel);
    for (var i = 0; i < els.length; i++) els[i].textContent = text;
  }
  function setHref(sel, href) {
    var els = document.querySelectorAll(sel);
    for (var i = 0; i < els.length; i++) els[i].href = href;
  }
  function mb(bytes) {
    var dot = lang === "en" || lang.slice(0, 2) === "zh";
    return (bytes / 1048576).toFixed(1).replace(".", dot ? "." : ",") + (dot ? " MB" : " МБ");
  }

  /* vX.Y.Z as a number to compare; the page's own release is the floor:
   * a release remembered from an earlier visit, or an API answer from a
   * cache, never writes an older one over it. */
  function rank(tag) {
    var m = /^v(\d+)\.(\d+)\.(\d+)$/.exec(tag || "");
    return m ? (+m[1]) * 1e6 + (+m[2]) * 1e3 + (+m[3]) : -1;
  }
  var pageEl = document.querySelector("[data-released]");
  var pageRank = rank(pageEl && pageEl.textContent.trim());

  function applyRelease(rel) {
    if (!rel || !rel.tag_name || rank(rel.tag_name) < pageRank) return;
    setText("[data-version]", rel.tag_name);
    if (rel.published_at) {
      var d = new Date(rel.published_at);
      try {
        setText("[data-date]", d.toLocaleDateString(lang, { year: "numeric", month: "long", day: "numeric" }));
      } catch (e) {
        setText("[data-date]", d.toISOString().slice(0, 10));
      }
    }
    setHref("[data-release-page]", rel.html_url);
    var assets = rel.assets || [];
    for (var i = 0; i < assets.length; i++) {
      var a = assets[i];
      if (/-uninstall-sd\.zip$/.test(a.name)) {
        setHref("[data-asset-uninstall]", a.browser_download_url);
        setText("[data-size-uninstall]", mb(a.size));
      } else if (/-sd\.zip$/.test(a.name)) {
        setHref("[data-asset-sd]", a.browser_download_url);
        setText("[data-size-sd]", mb(a.size));
      } else if (a.name === "SHA256SUMS") {
        setHref("[data-asset-sums]", a.browser_download_url);
      }
    }
  }

  /* ------------------------------------------------------ hero points
   * Never a lone label on a second line: one row, or (with five or more)
   * three over two, or a column, whichever is the first that fits. */
  var points = document.querySelector(".hero-points");
  function rowsOf(ul) {
    var tops = [], li = ul.children;
    for (var i = 0; i < li.length; i++)
      if (tops.indexOf(li[i].offsetTop) < 0) tops.push(li[i].offsetTop);
    return tops.length;
  }
  function layoutPoints() {
    if (!points) return;
    points.className = "hero-points";
    if (rowsOf(points) <= 1) return;
    if (points.children.length >= 5) {
      points.className = "hero-points two";
      if (rowsOf(points) <= 2) return;
    }
    points.className = "hero-points col";
  }
  layoutPoints();
  window.addEventListener("resize", layoutPoints);
  window.addEventListener("load", layoutPoints);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(layoutPoints);

  var CACHE = "mhi2cp-release";
  try {
    var cached = JSON.parse(sessionStorage.getItem(CACHE) || "null");
    if (cached) applyRelease(cached);
  } catch (e) { /* private mode */ }
  if (window.fetch) {
    fetch("https://api.github.com/repos/" + REPO + "/releases/latest", {
      headers: { Accept: "application/vnd.github+json" }
    }).then(function (r) { return r.ok ? r.json() : null; })
      .then(function (rel) {
        if (!rel) return;
        var slim = { tag_name: rel.tag_name, published_at: rel.published_at, html_url: rel.html_url,
          assets: (rel.assets || []).map(function (a) {
            return { name: a.name, size: a.size, browser_download_url: a.browser_download_url };
          }) };
        applyRelease(slim);
        layoutPoints();
        try { sessionStorage.setItem(CACHE, JSON.stringify(slim)); } catch (e) { }
      })["catch"](function () { });
  }

  /* ---------------------------------------------------------- hero maneuver
   * One loop, read off the SVG's own clock so it stays in step with the
   * scrolling map: the distance counts down on the card, the tile and the
   * phone, and the tile's bar empties as the turn gets closer. */
  var reduce = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  var svg = document.getElementById("hero-svg");
  var card = document.getElementById("c-dist");
  var dists = [card, document.getElementById("t-dist"), document.getElementById("m-dist")];
  var bars = document.querySelectorAll("#t-bars rect");
  /* the tile's frames: 135 of them (15 fps over the loop), 9 to a row,
   * 315x230 each, captured from native/maneuver_render */
  var tframes = document.getElementById("t-frames");
  var FRAMES = 135, COLS = 9, FW = 315, FH = 230, lastFrame = -1;
  var spd = document.getElementById("spd");
  var needle = document.getElementById("spd-needle");
  var pneedle = document.getElementById("pwr-needle");
  /* speed over the loop: cruise, brake for the turn, hold through it, then
   * pick up again so the loop joins without a jump */
  function ease(t) { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); }
  function speedAt(p) {
    if (p < 0.45) return 48 + 0.6 * Math.sin(p * Math.PI * 6 / 0.45);
    if (p < 0.88) return 48 - 26 * ease((p - 0.45) / 0.43);
    if (p < 0.92) return 22;
    return 22 + 26 * ease((p - 0.92) / 0.08);
  }
  /* on the song and call screens (NAV..LOOP s) the car keeps going: a slow
   * wander round 48, faded in and out so both ends join the drive without a
   * jump in speed or in its rate */
  function speedT(lt) {
    if (lt <= NAV) return speedAt(lt / NAV);
    var u = (lt - NAV) / (LOOP - NAV), w = ease((lt - NAV) / 1.5) * ease((LOOP - lt) / 1.5);
    return 48 + w * (3.5 * Math.sin(2 * Math.PI * 2.5 * u) + 2 * Math.sin(2 * Math.PI * 4 * u + 1));
  }
  var shownV = -1, ang = 135 + 48 * 1.05, pang = 196, lastT = 0;
  var unit = card ? card.getAttribute("data-unit") || " m" : " m";
  var nowWord = card ? card.getAttribute("data-now") || "Now" : "Now";
  /* 30 s: the drive takes the first 9, the media screen with the cover art
   * 9 to 19.5, the call list the rest (index.html); the track clock runs from
   * 1:24 of a 3:31 track */
  var LOOP = 30, NAV = 9, START = 400, last = "";
  var mEl = document.getElementById("m-elapsed"), mLeft = document.getElementById("m-left"), lastSec = -1;
  function mmss(s) { return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60); }
  /* the cluster's clock shows the visitor's own time, and the two calls of
   * "today" were 13 and 45 minutes ago (left as written just after midnight,
   * when they would fall on yesterday) */
  var clock = document.getElementById("vc-clock"), lastMin = -1;
  var calls = [[document.getElementById("call-t0"), 13], [document.getElementById("call-t1"), 45]];
  function hhmm(d) { return d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes(); }
  function tick() {
    var now = new Date(), min = now.getHours() * 60 + now.getMinutes();
    if (min === lastMin) return;
    lastMin = min;
    if (clock) clock.textContent = hhmm(now);
    for (var c = 0; c < calls.length; c++) {
      if (calls[c][0] && min >= calls[c][1]) calls[c][0].textContent = hhmm(new Date(now.getTime() - calls[c][1] * 60000));
    }
  }
  tick();
  setInterval(tick, 1000);
  function frame() {
    var lt = svg.getCurrentTime() % LOOP;
    /* the drive is back at its start under the call list (from 29.1 s), so the
     * distances and the tile are reset before that screen fades out */
    var p = lt > LOOP - 0.9 ? 0 : Math.min(1, lt / NAV);
    var sec = 84 + Math.max(0, Math.min(10, Math.floor(lt - NAV)));
    if (mEl && sec !== lastSec) {
      lastSec = sec;
      mEl.textContent = mmss(sec);
      if (mLeft) mLeft.textContent = "-" + mmss(211 - sec);
    }
    /* distance over the drive (0..0.92); the frames were captured on the
     * same timeline, the fill running 0.22..0.92 */
    var k = Math.min(1, p / 0.92);
    var m = Math.max(0, Math.round(START * (1 - k) / 10) * 10);
    var text = m > 0 ? m + unit : nowWord;
    var n = Math.min(FRAMES - 1, Math.floor(p * FRAMES));
    if (tframes && n !== lastFrame) {
      lastFrame = n;
      tframes.setAttribute("viewBox", (n % COLS) * FW + " " + Math.floor(n / COLS) * FH + " " + FW + " " + FH);
    }
    if (text !== last) {
      last = text;
      for (var i = 0; i < dists.length; i++) if (dists[i]) dists[i].textContent = text;
      var lit = Math.ceil(bars.length * (1 - k));
      for (var b = 0; b < bars.length; b++) bars[b].setAttribute("opacity", b >= bars.length - lit ? "1" : ".15");
    }
    /* the needles every frame: speed straight off the profile, the power
     * needle off the acceleration (down into charge when braking), both
     * eased a little so they move like the cluster's, not in steps */
    var t = svg.getCurrentTime(), dt = Math.min(0.1, Math.max(0, t - lastT)); lastT = t;
    /* acc in km/h per drive (NAV s), the scale the power needle was tuned on */
    var v = speedT(lt), acc = (speedT(Math.min(LOOP, lt + 0.036)) - speedT(Math.max(0, lt - 0.036))) / 0.072 * NAV;
    var f = 1 - Math.exp(-dt * 12);
    ang += (135 + v * 1.05 - ang) * f;
    pang += (Math.max(150, Math.min(250, 196 + acc * 0.35)) - pang) * (1 - Math.exp(-dt * 5));
    if (needle) needle.setAttribute("transform", "rotate(" + ang.toFixed(2) + ")");
    if (pneedle) pneedle.setAttribute("transform", "rotate(" + pang.toFixed(2) + ")");
    var rv = Math.round((ang - 135) / 1.05);
    if (spd && rv !== shownV) { shownV = rv; spd.textContent = String(rv); }
    requestAnimationFrame(frame);
  }
  if (!reduce && svg && svg.getCurrentTime && card) requestAnimationFrame(frame);

  /* ---------------------------------------------------------- install route
   * Laid out top to bottom, the road has to end at the last stop's centre;
   * how far that is from the bottom depends on the wrapped text. */
  var route = document.querySelector(".route");
  function routeEnd() {
    var stops = route.querySelectorAll(".stop");
    var last = stops[stops.length - 1], node = last && last.querySelector(".node");
    if (!node) return;
    route.style.setProperty("--route-end", (last.offsetHeight - node.offsetHeight / 2) + "px");
  }
  if (route) { routeEnd(); window.addEventListener("resize", routeEnd); }

  /* ---------------------------------------------------------- lightbox
   * A screenshot opens full size over the page; a click anywhere or Esc
   * closes it.  Without <dialog> the link simply opens the image. */
  var box = document.querySelector(".lightbox");
  if (box && typeof box.showModal === "function") {
    var big = box.querySelector("img");
    var zooms = document.querySelectorAll(".shot .zoom");
    for (var z = 0; z < zooms.length; z++) {
      zooms[z].addEventListener("click", function (e) {
        e.preventDefault();
        var img = this.querySelector("img");
        big.src = this.getAttribute("href");
        big.alt = img ? img.alt : "";
        box.showModal();
      });
    }
    box.addEventListener("click", function () { box.close(); });
    box.addEventListener("close", function () { big.removeAttribute("src"); });
  }

  /* ---------------------------------------------------------- reveal */
  var items = document.querySelectorAll(".reveal");
  if (reduce || !("IntersectionObserver" in window)) {
    for (var j = 0; j < items.length; j++) items[j].classList.add("in");
  } else {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) {
        if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
      });
    }, { rootMargin: "0px 0px -8% 0px" });
    for (var n = 0; n < items.length; n++) io.observe(items[n]);
  }
})();
