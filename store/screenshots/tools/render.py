# -*- coding: utf-8 -*-
"""Build the Rent Ledger store set from the app's own captures.

    python3 render.py                # everything, into ./out
    python3 render.py --langs ar     # one language
    python3 render.py --profile play # one store
    python3 render.py --out /tmp/x   # somewhere else

Reads captures from the app's captures_dir (store/captures here) and fonts from <repo>/assets/fonts,
writes the frames into --out. The repo root is found from this file's path
(store/screenshots/tools/render.py -> three levels up), or pass --repo.
"""
import argparse, os, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

ROOT = None
import set_config as cfg
import canvas2
from framelib import Pal, icon, darken, fonts_css, MOTIFS

CHROME = os.environ.get("CHROME", "google-chrome")


def repo_root(explicit=None):
    if explicit:
        return os.path.abspath(explicit)
    return os.path.abspath(os.path.join(HERE, "..", "..", ".."))


def shot(html, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # Remove the old frame first. chrome can fail and write nothing, and the
    # existence check below then passes on last run's PNG - a render that
    # silently changes nothing while reporting success.
    if os.path.exists(path):
        os.remove(path)
    hp = os.path.abspath(path.replace(".png", ".html"))
    with open(hp, "w", encoding="utf-8") as f:
        f.write(html)
    import shutil as _shutil
    _prof = tempfile.mkdtemp(prefix="chrome-shot-")
    _result = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1", "--user-data-dir=" + _prof,
                    "--window-size=%d,%d" % size, "--allow-file-access-from-files",
                    "--virtual-time-budget=1500", "--screenshot=" + path,
                    "file://" + hp], capture_output=True, text=True, timeout=180)
    _shutil.rmtree(_prof, ignore_errors=True)
    if not os.path.exists(path):
        raise RuntimeError("render failed: %s rc=%s stderr=%s" % (path, _result.returncode, _result.stderr[-1000:]))
    return path


def pal():
    p = cfg.APP["palette"]
    return Pal(p["primary"], p["paper"], p["accent"], ink=p["ink"])


def capture_path(name, lang, tablet=False):
    """Where the store captures live: the app's own captures dir, never test/goldens.

    A tablet frame takes the capture drawn at tablet size. A phone capture scaled
    up is not a tablet layout: the rows, the columns and the type are a different
    composition, and the iPad frame is built for the one taken at 1032 logical px.
    """
    d = cfg.APP.get("captures_dir") or os.path.join("test", "goldens")
    suffix = ("_ar" if lang == "ar" else "") + ("_tablet" if tablet else "")
    return os.path.join(ROOT, d, name + suffix + ".png")


def frame(shot_cfg, lang, out, profile="apple"):
    capture, offset, cap_en, cap_ar = shot_cfg[:4]
    bottom = shot_cfg[4] if len(shot_cfg) > 4 else None
    if isinstance(offset, (tuple, list)):
        offset = offset[0] if lang == "en" else offset[1]
    # A derived offset from set_config.OFFSETS wins: it was computed from where
    # this language's rows leave a blank band, not nudged until it looked right.
    key = (profile, capture, "en" if lang == "en" else "ar")
    if key in getattr(cfg, "OFFSETS", {}):
        offset = cfg.OFFSETS[key]
    # A cut can also be per store: the Play canvas is shorter than the App Store
    # one, so the same screen stops at a different row before its edge. A dict
    # keyed by profile gives each store its own band; anything else is shared.
    if isinstance(bottom, dict):
        bottom = bottom.get(profile)
    if isinstance(bottom, (tuple, list)):
        bottom = bottom[0] if lang == "en" else bottom[1]
    src = capture_path(capture, lang, tablet=(profile == "ipad"))
    if not os.path.exists(src):
        raise SystemExit("missing capture: " + src)
    # offset is a row in the capture itself, cropped with PIL before the card is
    # built. Cropping in css px with a negative margin put the cut at a position
    # that depended on the card's scale, so the same number landed inside the
    # app's heading in one language and in the gap above it in the other.
    # `bottom` is the matching cut at the other end, for a screen whose lower
    # half repeats rows already shown above: the card stops where the section
    # that would duplicate them begins.
    shift = ""
    if offset or bottom:
        from PIL import Image
        cropped = os.path.join(tempfile.gettempdir(),
                               "crop_%s_%s_%d_%s.png" % (capture, lang, offset or 0, bottom))
        im = Image.open(src)
        im.crop((0, offset or 0, im.width, bottom or im.height)).save(cropped)
        src = cropped
    # The card is exactly as tall as the screen it shows. Left to the canvas
    # default it runs to the bottom edge, and a capture shorter than that leaves
    # a strip of blank paper under the app's own tab bar.
    from PIL import Image as _Image
    _w, _h = _Image.open(src).size
    pr = canvas2.PROFILES[profile]
    _scale = pr["phone_scale"]
    card_h = int(round(_h * pr["screen_w"] / _w * _scale))
    # The capture is drawn at the width the profile expects: 396 logical px for a
    # phone capture, 1032 for a tablet one. A fixed width drew the tablet capture
    # as a postage stamp in the corner of its own card.
    inner = ("<div style='%sline-height:0'><img src='file://%s' "
             "style='display:block;width:%dpx'></div>" % (shift, src, pr["screen_w"]))
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = cap_en if lang == "en" else cap_ar
    html = canvas2.canvas_html(pal(), lang, name, caption, "", inner,
                               motif=cfg.APP["motif"], profile=profile, phone_h=card_h)
    size = (canvas2.PROFILES[profile]["W"], canvas2.PROFILES[profile]["H"])
    return shot(html, out, size)


def graphics(lang, out_dir):
    # The search-ads asset is 1290x2796, a phone frame. Writing it into graphics/ put a
    # 1290x2796 image in the folder whose only uploadable file is the 1024x500 feature
    # graphic, so it goes to its own folder where no store upload looks for it.
    cap = cfg.FEATURE["capture"] + ("_ar" if lang == "ar" else "")
    src = capture_path(cap, "en")
    p = pal()
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    promise = cfg.FEATURE["promise_en"] if lang == "en" else cfg.FEATURE["promise_ar"]
    nsize = 27 if len(name) < 30 else 24
    size = 46 if len(promise) < 34 else (40 if len(promise) < 46 else 35)
    html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:1024px;height:500px;overflow:hidden;font-family:%s}
.g{position:relative;width:1024px;height:500px;overflow:hidden;
  background:linear-gradient(135deg,%s 0%%,%s 72%%,%s 100%%);color:#fff}
.txt{position:absolute;inset-inline-start:64px;top:0;bottom:0;width:560px;
  display:flex;flex-direction:column;justify-content:center}
.kicker{display:flex;align-items:center;gap:14px;margin-bottom:20px}
.icon{width:46px;height:46px;border-radius:15px;background:rgba(255,255,255,.18);
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}
.name{font-size:%dpx;font-weight:700;letter-spacing:.01em;color:rgba(255,255,255,.95)}
h1{font-size:%dpx;font-weight:800;line-height:1.14;letter-spacing:-.01em}
.dev{position:absolute;inset-inline-end:58px;top:52px;width:224px;height:448px;
  border-radius:26px;overflow:hidden;background:%s;box-shadow:0 30px 70px rgba(0,0,0,.35)}
.dev img{display:block;width:224px}
</style></head><body><div class="g">
<div class="txt"><div class="kicker"><div class="icon">%s</div>
<span class="name">%s</span></div><h1>%s</h1></div>
<div class="dev"><img src="file://%s"></div>
</div></body></html>""" % (
        lang, "rtl" if rtl else "ltr", fonts_css(rtl), fam,
        p.primary, p.deep, darken(p.deep, 0.22),
        nsize, size, p.paper,
        icon(MOTIFS.get(cfg.APP["motif"], "list"), 26, "#fff"), name, promise, src)
    shot(html, os.path.join(out_dir, lang, "feature.png"), (1024, 500))

    claim = cfg.SEARCH["claim_en"] if lang == "en" else cfg.SEARCH["claim_ar"]
    inner = "<div style='line-height:0'><img src='file://%s' style='display:block;width:396px'></div>" % src
    html = canvas2.canvas_html(p, lang, name, claim, "", inner, motif=cfg.APP["motif"],
                               phone_top=cfg.SEARCH["phone_top"],
                               headline_size=cfg.SEARCH["headline_size"])
    os.makedirs(os.path.join(os.path.dirname(out_dir), "search-ads", lang), exist_ok=True)
    shot(html, os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png"),
         cfg.SEARCH["size"])


def check_freshness(root):
    """A set is only as current as the last commit on the branch.

    captures_commit names the head the captures were shot at. A commit after it
    that can move a pixel - a lib change, a dependency bump, a new asset, a
    change to the capture harness - means these frames may certify a tree that no
    longer exists, and nothing else here would notice: the captures still match
    the commit they came from, because that commit is in the past. Refuse to
    build and say how far behind the set is.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        return
    # captures_dir is deliberately absent: the capture workflow commits the set
    # on top of the head it ran on, so that commit always sits after
    # captures_commit and would make every freshly shot set look stale. The set
    # is checked against captures_commit instead, by check_captures.
    paths = ["lib", "pubspec.yaml", "pubspec.lock", "assets", "test"]
    r = subprocess.run(["git", "-C", root, "rev-list", "--count", "%s..HEAD" % commit, "--"] + paths,
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit("captures_commit %s is not a commit in this clone: %s"
                         % (commit, r.stderr.strip()))
    behind = int(r.stdout.strip() or "0")
    if behind:
        log = subprocess.run(["git", "-C", root, "log", "--oneline", "%s..HEAD" % commit, "--"] + paths,
                             capture_output=True, text=True).stdout.strip()
        raise SystemExit(
            "%d commit(s) after captures_commit (%s) can move a pixel:\n%s\n"
            "Re-run the store-captures workflow at head and put that head in "
            "captures_commit. If the captures come back byte-identical the set "
            "stands, and the bump records that it was checked at that head."
            % (behind, commit, log))


def check_captures(root):
    """The captures must be the ones the config says they are.

    captures_commit is a claim about provenance: this set was cut from captures
    written at that head. Nothing enforced it, so a re-shot capture with an
    unbumped field made the frames look unchanged and correct while certifying
    the wrong commit. Compare every capture against that commit and refuse to
    build when one differs.
    """
    commit = cfg.APP.get("captures_commit")
    if not commit:
        return
    capdir = cfg.APP["captures_dir"]
    names = sorted({s[0] for s in cfg.APPLE} | {s[0] for s in cfg.PLAY})
    stale = []
    for name in names:
        for suffix in ("", "_ar"):
            rel = os.path.join(capdir, name + suffix + ".png")
            path = os.path.join(root, rel)
            if not os.path.exists(path):
                stale.append("%s is missing" % rel)
                continue
            want = subprocess.run(["git", "-C", root, "rev-parse", "%s:%s" % (commit, rel)],
                                  capture_output=True, text=True)
            if want.returncode != 0:
                stale.append("%s is not in %s" % (rel, commit))
                continue
            got = subprocess.run(["git", "-C", root, "hash-object", path],
                                 capture_output=True, text=True).stdout.strip()
            if got != want.stdout.strip():
                stale.append("%s is not the file %s holds" % (rel, commit))
    if stale:
        raise SystemExit(
            "the captures do not match captures_commit (%s): %s. Re-shoot them "
            "and bump captures_commit to the head they were shot at, or the set "
            "will certify a commit it was not cut from." % (commit, "; ".join(stale)))



def creatives(lang, out_dir):
    """Apple header 3840x1646 and search 3840x2560 from a real capture."""
    cap_name = (getattr(cfg, "SEARCH", {}) or {}).get("capture") or cfg.FEATURE["capture"]
    # capture_path signatures differ by app; try profile-aware then plain.
    try:
        src = capture_path(cap_name, lang, "apple")
    except TypeError:
        try:
            src = capture_path(cap_name, lang)
        except TypeError:
            src = capture_path(cap_name + ("_ar" if lang == "ar" else ""), lang)
    if not os.path.exists(src):
        # Some harnesses prefix language instead of suffixing it.
        d = os.path.dirname(src)
        for cand in (os.path.join(d, lang + "_" + cap_name + ".png"),
                     os.path.join(d, cap_name + ("_ar" if lang == "ar" else "") + ".png")):
            if os.path.exists(cand):
                src = cand; break
    src = os.path.abspath(src)
    p = pal(); rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    search = getattr(cfg, "SEARCH", {}) or {}
    headline = search.get("claim_en" if lang == "en" else "claim_ar") or cfg.FEATURE["promise_en" if lang == "en" else "promise_ar"]
    made = 0
    for kind, (W, H) in (("header", (3840, 1646)), ("search", (3840, 2560))):
        phone_h = int(H * (0.80 if kind == "header" else 0.62))
        phone_w = int(phone_h * 1170 / 2532.0)
        head_size = 150 if len(headline) < 46 else (128 if len(headline) < 62 else 108)
        html = """<!doctype html><html lang="%s" dir="%s"><head><meta charset="utf-8">
<style>%s
*{margin:0;padding:0;box-sizing:border-box}
body{width:%dpx;height:%dpx;overflow:hidden;font-family:%s}
.g{position:relative;width:%dpx;height:%dpx;overflow:hidden;background:linear-gradient(135deg,%s 0%%,%s 70%%,%s 100%%);color:#fff}
.brand{position:absolute;inset-inline-start:220px;top:150px;display:flex;align-items:center;gap:26px}
.dot{width:96px;height:96px;border-radius:30px;background:rgba(255,255,255,.18);display:flex;align-items:center;justify-content:center}
.bname{font-size:56px;font-weight:700;color:rgba(255,255,255,.95)}
h1{position:absolute;inset-inline-start:220px;top:330px;width:%dpx;font-size:%dpx;font-weight:800;line-height:1.18}
.dev{position:absolute;inset-inline-end:220px;top:%dpx;width:%dpx;height:%dpx;border-radius:64px;overflow:hidden;background:%s;box-shadow:0 60px 160px rgba(0,0,0,.38)}
.dev img{display:block;width:%dpx}
</style></head><body><div class="g">
<div class="brand"><div class="dot">%s</div><span class="bname">%s</span></div>
<h1>%s</h1><div class="dev"><img src="file://%s"></div>
</div></body></html>""" % (
            lang, "rtl" if rtl else "ltr", fonts_css(rtl), W, H, fam, W, H,
            p.primary, p.deep, darken(p.deep, 0.22), int(W * 0.44), head_size,
            int((H - phone_h) / 2) if kind == "header" else 900, phone_w, phone_h,
            p.paper, phone_w, icon(MOTIFS.get(cfg.APP["motif"], "list"), 52, "#fff"), name, headline, src)
        if kind == "header":
            out = os.path.join(os.path.dirname(out_dir), "header", lang, "header.png")
        else:
            out = os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png")
        shot(html, out, (W, H)); made += 1
    return made

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo")
    ap.add_argument("--out", default=os.path.join(HERE, "out"))
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--profile", default="both", choices=["apple", "play", "ipad", "both"])
    ap.add_argument("--skip-graphics", action="store_true")
    args = ap.parse_args()
    global ROOT
    root = repo_root(args.repo)
    ROOT = root
    fonts = os.path.join(root, "assets", "fonts", "almarai")
    if os.path.isdir(fonts):
        os.environ["APP_FONT_DIR"] = fonts
    check_freshness(root)
    check_captures(root)
    langs = [x for x in args.langs.split(",") if x]
    made = 0
    for lang in langs:
        if args.profile in ("apple", "both"):
            for i, s in enumerate(cfg.APPLE, start=1):
                frame(s, lang, os.path.join(args.out, "app-store", lang, "%02d.png" % i))
                made += 1
        if args.profile in ("play", "both"):
            for i, s in enumerate(cfg.PLAY, start=1):
                frame(s, lang, os.path.join(args.out, "google-play", lang, "%02d.png" % i),
                      profile="play")
                made += 1
        if args.profile in ("ipad", "both"):
            for i, s in enumerate(cfg.APPLE, start=1):
                frame(s, lang, os.path.join(args.out, "ipad", lang, "%02d.png" % i),
                      profile="ipad")
                made += 1
        if not args.skip_graphics and args.profile in ("apple", "play", "both"):
            # search and feature belong beside the frames they ship with:
            # app-store/<lang>/search.png and feature.png is where the committed
            # set keeps them, and a second copy under graphics/ is two sources of
            # truth for one asset.
            graphics(lang, os.path.join(args.out, "graphics"))
            made += 2
            made += creatives(lang, os.path.join(args.out, "graphics"))
    print("built %d files into %s (captures from %s)" % (made, args.out, cfg.APP["captures_commit"]))


if __name__ == "__main__":
    main()
