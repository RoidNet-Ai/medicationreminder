# -*- coding: utf-8 -*-
"""Ink bands of a capture, so a crop cut is chosen from the pixels.

A row carries ink when it holds at least three dark or strongly coloured pixels.
A hairline divider, a card's tinted edge and the page's own background do not
count: they are the surfaces a crop may end on. That distinction is the whole
point - a detector that counts a 1px rule as content reports every table as
unbroken and forces a cut through a row.

    python3 bands.py store/captures/home.png [--around 2300]
"""
import sys
from collections import Counter

from PIL import Image

DARK = 140          # luma below this is a glyph, not a surface
SAT = 0.35          # or a strongly coloured pixel (a chip, a bar, a dot)
MIN_PIXELS = 3


def _luma(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def _is_ink(p):
    if _luma(p) < DARK:
        return True
    mx, mn = max(p), min(p)
    return mx > 40 and (mx - mn) / float(mx) > SAT


def ink_rows(path):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    px = im.load()
    c = Counter()
    for y in range(0, min(40, h), 2):
        for x in range(0, w, 7):
            c[px[x, y]] += 1
    bg = c.most_common(1)[0][0]
    out = []
    for y in range(h):
        n = 0
        for x in range(0, w, 2):
            if _is_ink(px[x, y]):
                n += 1
                if n >= MIN_PIXELS:
                    break
        out.append(n >= MIN_PIXELS)
    return out, bg, (w, h)


def bands(ink, min_len=13):
    runs, start = [], None
    for y, v in enumerate(ink):
        if not v and start is None:
            start = y
        elif v and start is not None:
            if y - start >= min_len:
                runs.append((start, y - 1))
            start = None
    if start is not None and len(ink) - start >= min_len:
        runs.append((start, len(ink) - 1))
    return runs


def main():
    path = sys.argv[1]
    around = None
    args = sys.argv[2:]
    for i, a in enumerate(args):
        if a == "--around":
            around = int(args[i + 1])
        elif a.startswith("--around="):
            around = int(a.split("=")[1])
    ink, bg, size = ink_rows(path)
    rs = bands(ink)
    first = next((y for y, v in enumerate(ink) if v), None)
    last = next((y for y in range(len(ink) - 1, -1, -1) if ink[y]), None)
    print("%s %s bg=%s first ink %s last ink %s" % (path, size, bg, first, last))
    for s, e in rs:
        print("  blank %5d..%5d  (%3d rows)" % (s, e, e - s + 1))
    if around is not None:
        cand = min(rs, key=lambda r: abs((r[0] + r[1]) / 2 - around))
        print("nearest band to %d: %d..%d" % (around, cand[0], cand[1]))


if __name__ == "__main__":
    main()
