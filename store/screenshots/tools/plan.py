# -*- coding: utf-8 -*-
"""Plan every crop from the capture's own ink bands, and print the config numbers.

For each frame the card can be at most the canvas's cap (canvas2 puts it in the
HTML as data-card-cap). The tallest crop that fits is therefore a known height in
capture rows: cap * capture_w / (screen_w * phone_scale). This picks, for each
frame, the blank band nearest that height and prints the offset and the cut, so
no number is nudged by eye and every cut lands in a blank band.

    python3 plan.py [--profile apple|play|ipad] [--langs en,ar]

The output is a Python literal block, one line per frame, to paste into
set_config.py after reading it.
"""
import argparse
import os
import re
import sys
from collections import Counter

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

import canvas2  # noqa: E402
import set_config as cfg  # noqa: E402
from framelib import Pal  # noqa: E402
from bands import ink_rows, bands  # noqa: E402


def pal():
    p = cfg.APP["palette"]
    return Pal(p["primary"], p["paper"], p["accent"], ink=p["ink"])


def cap_for(profile, lang, capture, caption, name):
    html = canvas2.canvas_html(pal(), lang, name, caption, "", "", profile=profile)
    m = re.search(r'data-card-cap="([0-9.]+)"', html)
    return int(float(m.group(1)))


def capture_path(capture, lang, tablet):
    suffix = ("_ar" if lang == "ar" else "") + ("_tablet" if tablet else "")
    return os.path.join(ROOT, cfg.APP["captures_dir"], capture + suffix + ".png")


def plan(profile, lang, frame_cfg):
    capture, offset, cap_en, cap_ar = frame_cfg[:4]
    if isinstance(offset, (tuple, list)):
        offset = offset[0] if lang == "en" else offset[1]
    key = (profile, capture, lang)
    if key in getattr(cfg, "OFFSETS", {}):
        offset = cfg.OFFSETS[key]
    path = capture_path(capture, lang, tablet=(profile == "ipad"))
    ink, bg, (w, h) = ink_rows(path)
    pr = canvas2.PROFILES[profile]
    name = cfg.APP["name_en"] if lang == "en" else cfg.APP["name_ar"]
    caption = cap_en if lang == "en" else cap_ar
    cap = cap_for(profile, lang, capture, caption, name)
    # card_h = crop_h * screen_w * phone_scale / w, and card_h <= cap
    # 45 rows of headroom, not three. Three stopped the renderer refusing a crop
    # one pixel over the cap, and the frames still shipped a sliced row: a crop
    # that ends within a few rows of its blank band's edge puts that band's
    # neighbour inside the card's bleed. The headroom is padded back in the band's
    # own colour, which is the card's own paper.
    max_rows = int(cap * w / (pr["screen_w"] * pr["phone_scale"])) - 45
    all_bands = bands(ink)
    if not offset:
        # Cut under the app bar: the first blank band below the screen's own top
        # margin. The brand line above the card already carries the app's name, so
        # the app bar repeating it is the one thing a frame never needs.
        # 40 rows, not 13: the gap between two cards is wider than the gap
        # between two lines inside one, and a frame that opens on a line gap
        # slices the line above it - the log frame shipped that twice.
        floor = getattr(cfg, "MIN_OFFSET", {}).get((profile, capture), 60)
        below = [r for r in all_bands if r[0] > floor and (r[1] - r[0] + 1) >= 40]
        offset = below[0][0] if below else 0
    # RULES.md 19: canvas2 sizes the card's cap with a bleed past the canvas edge
    # (31px on a phone profile, 48px on the tablet one), so the crop owes that
    # many capture rows of paper under its last ink or the canvas cuts the row.
    bleed = int(30 * pr["W"] / 1290)
    reserve = int(-(-bleed // (pr["screen_w"] * pr["phone_scale"] / w))) + 6
    rs = [r for r in all_bands if r[0] > offset + 200 and (r[1] - r[0] + 1) >= reserve]
    # the band whose END is the tallest crop still inside the cap, and which is
    # at least 13 rows clear of ink on both sides (band length is that clearance)
    fit = [r for r in rs if r[0] - offset <= max_rows]
    if not fit:
        raise SystemExit("no blank band under the cap for %s/%s/%s (max %d rows)"
                         % (profile, capture, lang, max_rows))
    best = max(fit, key=lambda r: r[0])
    # Crop into the blank band as far as the cap allows: the band is empty, so
    # extending the crop inside it adds no content and the card reaches the
    # canvas's edge instead of stopping above it.
    cut = min(offset + max_rows, best[0] + reserve)
    return offset, cut, max_rows, cut - offset


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--profile", default="apple")
    ap.add_argument("--langs", default="en,ar")
    ap.add_argument("--frames", default="")
    ap.add_argument("--write", action="store_true",
                    help="write cuts.py for apple, play and ipad")
    args = ap.parse_args()
    langs = [x for x in args.langs.split(",") if x]
    profiles = ["apple", "play", "ipad"] if args.write else [args.profile]
    lines = []
    for profile in profiles:
        frames = cfg.APPLE if profile != "play" else cfg.PLAY
        if args.frames:
            frames = [f for f in frames if f[0] in args.frames.split(",")]
        for lang in langs:
            for f in frames:
                offset, cut, max_rows, rows = plan(profile, lang, f)
                print("%-6s %-14s %s offset=%-4d cut=%-5d rows=%-5d (cap allows %d)"
                      % (profile, f[0], lang, offset, cut, rows, max_rows))
                lines.append('    ("%s", "%s", "%s"): (%d, %d),'
                             % (profile, f[0], lang, offset, cut))
    if args.write:
        out = os.path.join(HERE, "cuts.py")
        with open(out, "w", encoding="utf-8") as fh:
            fh.write('# -*- coding: utf-8 -*-\n')
            fh.write('"""Every frame\'s crop, measured on the captures themselves.\n\n')
            fh.write('Written by plan.py --write from each capture\'s own ink bands: the\n')
            fh.write('offset is the blank band under the app bar, the cut is the last blank\n')
            fh.write('band that still fits the canvas cap for that caption. Do not edit by\n')
            fh.write('hand; re-run plan.py after a re-shoot.\n"""\n\n')
            fh.write("CUTS = {\n")
            fh.write("\n".join(lines))
            fh.write("\n}\n")
        print("wrote", out, len(lines), "cuts")


if __name__ == "__main__":
    main()
