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
import argparse, os, re, subprocess, sys, tempfile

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
    hp = path.replace(".png", ".html")
    with open(hp, "w", encoding="utf-8") as f:
        f.write(html)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-sandbox",
                    "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--window-size=%d,%d" % size, "--allow-file-access-from-files",
                    "--virtual-time-budget=1500", "--screenshot=" + path,
                    "file://" + hp], capture_output=True, text=True, timeout=180)
    if not os.path.exists(path):
        raise RuntimeError("render failed: " + path)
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
    # The planned crop wins: cuts.py is written by plan.py from the capture's own
    # ink bands, per store, language and layout, so no number here is nudged by
    # eye and a re-shoot cannot leave a stale one behind.
    key = (profile, capture, "en" if lang == "en" else "ar")
    planned = getattr(cfg, "CUTS", {})
    if key in planned:
        offset, bottom = planned[key]
    elif key in getattr(cfg, "OFFSETS", {}):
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
    shift = ""
    if offset or bottom:
        from PIL import Image
        cropped = os.path.join(tempfile.gettempdir(),
                               "crop_%s_%s_%d_%s.png" % (capture, lang, offset or 0, bottom))
        im = Image.open(src)
        im.crop((0, offset or 0, im.width, bottom or im.height)).save(cropped)
        src = cropped
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = cap_en if lang == "en" else cap_ar
    pr = canvas2.PROFILES[profile]

    def card_px(path):
        from PIL import Image as _I
        w, h = _I.open(path).size
        return int(round(h * pr["screen_w"] * pr["phone_scale"] / w))

    card_h = card_px(src)
    # The canvas's own cap, read back from the composer rather than estimated:
    # the cap moves with the headline, and a card sized past it is refused.
    probe = canvas2.canvas_html(pal(), lang, name, caption, "", "",
                                motif=cfg.APP["motif"], profile=profile)
    m = re.search(r'data-card-cap="([0-9.]+)"', probe)
    cap = int(float(m.group(1))) if m else None
    if cap and card_h < cap:
        # A card shorter than the cap leaves bare canvas under it, which reads as
        # an unfinished frame. Pad the crop to the cap with the colour of the band
        # it ends in (RULES.md 19): the bleed then falls inside paper, and nothing
        # in the app is cut to buy the height.
        from PIL import Image
        from collections import Counter
        im = Image.open(src).convert("RGB")
        need = int(round((cap - card_h) * im.width / (pr["screen_w"] * pr["phone_scale"])))
        tail = list(im.crop((0, max(0, im.height - 10), im.width, im.height)).getdata())
        colour = Counter(tail).most_common(1)[0][0]
        padded = os.path.join(tempfile.gettempdir(),
                              "pad_%s_%s_%s.png" % (capture, lang, profile))
        out_im = Image.new("RGB", (im.width, im.height + need), colour)
        out_im.paste(im, (0, 0))
        out_im.save(padded)
        src = padded
        card_h = card_px(src)
        # Rounding can land a row over the cap; take the padding back a row at a
        # time rather than refuse a frame whose art is right.
        for _ in range(4):
            if card_h <= cap:
                break
            out_im = out_im.crop((0, 0, out_im.width, out_im.height - 1))
            out_im.save(padded)
            card_h = card_px(src)
    # The capture is drawn at the width the profile expects: 396 logical px for a
    # phone capture, 1032 for a tablet one. A fixed width drew the tablet capture
    # as a postage stamp in the corner of its own card.
    inner = ("<div style='%sline-height:0'><img src='file://%s' "
             "style='display:block;width:%dpx'></div>" % (shift, src, pr["screen_w"]))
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

    # The two large creatives are their own compositions at their own sizes, not
    # the phone canvas enlarged: App Store Connect asks for 3840x2560 for the
    # search ad and 3840x1646 for the product-page header.
    banner(lang, os.path.join(os.path.dirname(out_dir), "search-ads", lang, "search.png"),
           cfg.SEARCH["size"], cfg.SEARCH["claim_en"], cfg.SEARCH["claim_ar"],
           head_px=int(cfg.SEARCH["size"][1] * 0.105), phone_frac=0.84)
    banner(lang, os.path.join(os.path.dirname(out_dir), "header", lang, "header.png"),
           cfg.HEADER["size"], cfg.HEADER["promise_en"], cfg.HEADER["promise_ar"],
           head_px=int(cfg.HEADER["size"][1] * 0.128), phone_frac=0.86)


def banner(lang, path, size, text_en, text_ar, head_px, phone_frac=0.86):
    """One large creative: brand line, one headline, and a real capture in a card.

    Written with f-strings rather than %-formatting: the first version mixed %d
    and %s and the arguments slid one place, so the headline printed the app's
    name and the card drew no image at all.
    """
    W, H = size
    s = W / 1024.0
    p = pal()
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    headline = text_en if lang == "en" else text_ar
    src = capture_path(cfg.SEARCH["capture"], lang)
    ph_h = int(H * phone_frac)
    ph_w = int(ph_h * 1170.0 / 2900.0)
    inset = int(96 * s)
    text_w = int(W * 0.44)
    kicker_gap = int(22 * s)
    icon_px = int(46 * s)
    brand_px = int(30 * s)
    html = f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head>
<meta charset="utf-8"><style>{fonts_css(rtl)}
*{{margin:0;padding:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;overflow:hidden;font-family:{fam}}}
.g{{position:relative;width:{W}px;height:{H}px;overflow:hidden;
  background:linear-gradient(140deg,{p.primary} 0%,{p.deep} 64%,{darken(p.deep, 0.22)} 100%);color:#fff}}
.txt{{position:absolute;inset-inline-start:{inset}px;top:0;bottom:0;width:{text_w}px;
  display:flex;flex-direction:column;justify-content:center}}
.kicker{{display:flex;flex-direction:row;align-items:center;gap:{kicker_gap}px;margin-bottom:{int(34 * s)}px}}
.icon{{width:{icon_px}px;height:{icon_px}px;border-radius:{int(15 * s)}px;background:rgba(255,255,255,.18);
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}}
.name{{font-size:{brand_px}px;font-weight:700;letter-spacing:.02em;color:rgba(255,255,255,.95);
  white-space:nowrap}}
h1{{font-size:{head_px}px;font-weight:800;line-height:1.12;letter-spacing:-.01em}}
.dev{{position:absolute;inset-inline-end:{inset}px;top:{int(H * 0.07)}px;width:{ph_w}px;height:{ph_h}px;
  border-radius:{int(30 * s)}px;overflow:hidden;background:{p.paper};
  box-shadow:0 {int(40 * s)}px {int(90 * s)}px rgba(0,0,0,.35)}}
.dev img{{display:block;width:{ph_w}px}}
</style></head><body><div class="g">
<div class="txt"><div class="kicker"><div class="icon">{icon(MOTIFS.get(cfg.APP["motif"], "list"), int(26 * s), "#fff")}</div>
<span class="name">{name}</span></div><h1>{headline}</h1></div>
<div class="dev"><img src="file://{src}"></div>
</div></body></html>"""
    return shot(html, path, (W, H))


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
    print("built %d files into %s (captures from %s)" % (made, args.out, cfg.APP["captures_commit"]))


if __name__ == "__main__":
    main()
