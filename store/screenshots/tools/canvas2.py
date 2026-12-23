# -*- coding: utf-8 -*-
"""Canvas layouts per store: Apple 6.7in 1290x2796, Google Play 1080x1920 (9:16)."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from framelib import fonts_css, icon, MOTIFS, darken

_BASE = {
    # Every number of the frame lives here: change a canvas by changing these,
    # never by editing the CSS strings below.
    "apple": dict(W=1290, H=2796, brand_top=104, brand_size=34, dot=64, icon=34, inset=96,
                  head_top=250, steps=(104, 92, 84, 76), sub=44, sub_small=40, sub_w=1000,
                  sub_gap=84, head_gap=110, phone_inset=66, phone_w=1158,
                  phone_scale=2.9242, screen_w=396, dot_radius=20, screen_min=700, floor=1700, radius=66, cap_lo=660, cap_hi=1120),
    "play": dict(W=1080, H=1920, brand_top=74, brand_size=26, dot=48, icon=26, inset=70,
                 head_top=170, steps=(84, 74, 68, 62), sub=33, sub_small=29, sub_w=817,
                 sub_gap=56, head_gap=77, phone_inset=48, phone_w=969,
                 phone_scale=969/396.0, screen_w=396, dot_radius=14, screen_min=440, floor=980, radius=46, cap_lo=540, cap_hi=800),
}

# The canvases the two stores actually ask for.
#
# These are recomposed, not padded: every number of the layout scales with the
# canvas, so the frame is drawn at the size it ships at and nothing is stretched or
# cropped to fit. The heights are the stores' exact numbers; where the scaled height
# differs from the store's by a pixel or two the difference goes into the
# background, never into the layout.
CANVAS = {
    "apple": (1320, 2868),   # App Store iPhone, large display
    "play": (1350, 2400),    # Play phone, 9:16
    "ipad": (2064, 2752),    # App Store iPad, 13-inch
}

# The tablet frame is its own composition, not the phone one enlarged: a 3:4 canvas
# with a 3:4 card in it, a headline with room to breathe across the width, and a
# capture taken at tablet size (1032 logical px wide at 2x).
TABLET = dict(W=2064, H=2752, brand_top=150, brand_size=46, dot=88, icon=48, inset=152,
              head_top=372, steps=(150, 136, 122, 108), sub=58, sub_small=52, sub_w=1560,
              sub_gap=70, head_gap=120, phone_inset=232, phone_w=1405,
              phone_scale=1405/1032.0, screen_w=1032, dot_radius=26, screen_min=1180,
              floor=1900, radius=44, cap_lo=980, cap_hi=1560)

# screen_w and screen_min are the inner capture's own logical size, never canvas
# measurements: scaling them with the canvas factor drew the capture wider than the
# card and cut the page's sides.
_LOGICAL = ("screen_w", "screen_min")


def _scaled(name):
    base = _BASE[name]
    W, H = CANVAS[name]
    s = W / float(base["W"])
    out = {}
    for k, v in base.items():
        if k in _LOGICAL:
            out[k] = v
        elif isinstance(v, bool):
            out[k] = v
        elif isinstance(v, (int, float)):
            out[k] = v * s
        elif isinstance(v, tuple):
            out[k] = tuple(x * s for x in v)
        else:
            out[k] = v
    out["W"], out["H"] = W, H
    return out


PROFILES = {name: _scaled(name) for name in _BASE}
PROFILES["ipad"] = TABLET


def canvas_html(p, lang, app_name, headline, sub, phone_inner, motif="list",
                phone_top="auto", phone_scale=None, headline_size=None, profile="apple",
                phone_h=None):
    pr = PROFILES[profile]
    W, H = pr["W"], pr["H"]
    if phone_scale is None:
        phone_scale = pr["phone_scale"]
    rtl = lang == "ar"
    fam = "'Almarai', sans-serif" if rtl else "'Noto Sans', 'Almarai', sans-serif"
    hlen = len(headline) * (0.95 if rtl else 1.0)
    hlen = max(hlen, 12)
    steps = pr["steps"]
    if headline_size is not None:
        size = headline_size
    elif hlen > 56:
        size = steps[3]
    elif hlen > 44:
        size = steps[2]
    elif hlen > 34:
        size = steps[1]
    else:
        size = steps[0]
    sub_size = pr["sub"] if len(sub or "") < 78 else pr["sub_small"]
    nlines = headline.count("\n") + 1
    sub_top = pr["head_top"] + int(size * 1.09) * nlines + int(pr["inset"] * 0.42)
    text_w = pr["sub_w"]
    sub_html = ""
    lines = 0
    if sub:
        per_line = max(16, int(text_w / (sub_size * 0.52)))
        lines = max(1, -(-len(sub) // per_line))
        sub_html = (f"<div class='sub' style='top:{sub_top}px;font-size:{sub_size}px;"
                    f"max-width:{text_w}px;color:rgba(255,255,255,.88)'>{sub}</div>")
    if sub:
        auto_top = sub_top + int(lines * sub_size * 1.38) + pr["sub_gap"]
    else:
        auto_top = pr["head_top"] + int(size * 1.09) * nlines + pr["head_gap"]
    if phone_top == "auto":
        phone_top = min(pr["cap_hi"], max(pr["cap_lo"], auto_top))
    cap = H - phone_top + int(30 * W / 1290)
    # Card height: the build fills this in from a measurement pass. Left as the
    # frame-bottom cap here so the HTML renders sensibly on its own.
    # A card that does not fit is refused, not fitted; the message names the profile.
    if phone_h is None:
        phone_h = cap
    else:
        phone_h = int(phone_h)
        if phone_h > cap:
            over = phone_h - cap
            raise SystemExit(
                "card height (%s): the crop needs %d px, this canvas has %d - over by "
                "%d. Narrow %s's phone_w from %d to %d px, or shorten the caption by "
                "%d px." % (profile, phone_h, cap, over, profile, int(pr["phone_w"]),
                            int(pr["phone_w"] * cap / float(phone_h)), over))
    k = W / 1290.0
    return f"""<!doctype html><html lang="{lang}" dir="{'rtl' if rtl else 'ltr'}"><head>
<meta charset="utf-8"><style>{fonts_css(rtl)}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:{W}px;height:{H}px;overflow:hidden;background:#000}}
.canvas{{position:relative;width:{W}px;height:{H}px;overflow:hidden;
  background:linear-gradient(163deg, {p.primary} 0%, {p.deep} 62%, {darken(p.deep,0.25)} 100%);
  font-family:{fam};color:#fff}}
.glow{{position:absolute;border-radius:50%;
  background:radial-gradient(circle, rgba(255,255,255,.18) 0%, rgba(255,255,255,0) 70%)}}
.brand{{position:absolute;top:{pr['brand_top']}px;inset-inline-start:{pr['inset']}px;
  inset-inline-end:{pr['inset']}px;display:flex;align-items:center;gap:{int(24*k)}px;
  font-size:{pr['brand_size']}px;font-weight:700;letter-spacing:.06em;text-transform:uppercase}}
.brand .dot{{width:{pr['dot']}px;height:{pr['dot']}px;border-radius:{pr['dot_radius']}px;
  display:flex;align-items:center;justify-content:center;flex:0 0 auto}}
.headline{{position:absolute;top:{pr['head_top']}px;inset-inline-start:{pr['inset']}px;
  inset-inline-end:{pr['inset']}px;font-weight:800;line-height:1.09;letter-spacing:-0.01em}}
.sub{{position:absolute;inset-inline-start:{pr['inset']}px;inset-inline-end:{pr['inset']}px;
  font-weight:400;line-height:1.36}}
.phone{{position:absolute;left:{(W - pr['phone_w']) / 2:.1f}px;right:auto;width:{pr['phone_w']}px;
  top:{phone_top}px;height:{phone_h}px;border-radius:{pr['radius']}px;overflow:hidden;background:{p.paper};
  box-shadow:0 50px 130px rgba(0,0,0,.34)}}
.scaler{{position:absolute;top:0;left:0;width:{pr["screen_w"]}px;transform-origin:top left;transform:scale({phone_scale})}}
.screen{{width:{pr["screen_w"]}px;min-height:{pr['screen_min']}px;position:relative}}
</style></head><body data-card-scale="{phone_scale}" data-card-floor="{pr['floor']}" data-card-cap="{cap}"><div class="canvas">
<div class="glow" style="width:{int(1200*k)}px;height:{int(1200*k)}px;top:-{int(520*k)}px;inset-inline-end:-{int(380*k)}px"></div>
<div class="glow" style="width:{int(900*k)}px;height:{int(900*k)}px;top:{int(120*k)}px;inset-inline-start:-{int(420*k)}px;opacity:.55"></div>
<div class="brand" style="color:rgba(255,255,255,.94)">
  <span class="dot" style="background:rgba(255,255,255,.16)">{icon(MOTIFS.get(motif,'list'),pr['icon'],'#fff')}</span>
  <span>{app_name}</span>
</div>
<div class="headline" style="font-size:{size}px">{headline}</div>
{sub_html}
<div class="phone"><div class="scaler">
<div class="screen" style="background:{p.paper}">{phone_inner}</div>
</div></div>
</div>

</body></html>"""
