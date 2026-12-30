# -*- coding: utf-8 -*-
"""The Pill Schedule & Dose Log store set, frame by frame.

Every frame is a real capture from store/captures, written by the app's own
widget test (test/store_shots_test.dart). Nothing here draws an app screen: a
missing capture stops the build.

`offset` moves the capture up inside the card, in rows of the capture itself, and
the cut at the other end closes it. Both numbers are measured on this app's
captures, in `cuts.py`, which `plan.py` writes from the captures' own ink bands:
the top cut lands just under the page header (the brand line above the card
already carries the app name), and the bottom cut lands in a blank band, so no
row is sliced. Nothing here is nudged by eye.
"""

APP = {
    "name_en": "Pill Schedule & Dose Log",
    "name_ar": "جدول الحبوب وسجل الجرعات",
    "palette": dict(primary="#1B6B5A", paper="#F4F7F5", accent="#0F4C40", ink="#12211C"),
    "motif": "checklist",
    # Store art lives here, not in test/goldens: these are frames, not
    # regression goldens.
    "captures_dir": "store/captures",
    "captures_commit": "5f57dd0",
}

# capture, caption en, caption ar. The crop numbers are not here: they are
# per store, per language and per layout, and they live in cuts.py.
APPLE = [
    # The header is left out: the brand line above the card already says the
    # app's name, and a frame never prints it twice.
    ("home", 0, "The whole day's doses, and which ones are already taken",
     "جرعات اليوم كاملة، وما أُخذ منها بالفعل"),
    ("report", 0, "The whole fortnight on one page, ready to read out",
     "أسبوعان كاملان في صفحة واحدة، جاهزة لتقرأها بصوت مسموع"),
    ("program", 0, "Seven days of doses, counted the way they actually happened",
     "سبعة أيام من الجرعات، محسوبة كما حدثت فعلًا"),
    ("clinic", 0, "The appointment sheet: one page to hand to the pharmacist",
     "ورقة الموعد: صفحة واحدة تعرضها على الصيدلي"),
    ("medicines", 0, "A missed-dose rule for every medicine, in its own words",
     "قاعدة للجرعة الفائتة لكل دواء، بكلماته هو"),
    ("medicines_add", 0, "A medicine added in one step, with its rule and its times",
     "أضف الدواء في خطوة واحدة، مع قاعدته ومواعيده"),
    ("log", 0, "Every entry keeps the side effects and the notes with it",
     "كل تسجيل يحفظ الأعراض الجانبية والملاحظات معه"),
    ("guide", 0, "The rules that matter when a dose slips",
     "القواعد التي تهمّ عندما تفوتك جرعة"),
    ("settings", 0, "Your language, your record, and nothing leaving the phone",
     "لغتك وسجلك، ولا شيء يخرج من الهاتف"),
]

# Play carries eight: the settings list is the one screen a store page can lose
# without losing anything a person is choosing the app for.
PLAY = [f for f in APPLE if f[0] != "settings"]

SEARCH = {
    "capture": "home",
    "claim_en": "Every dose, every miss, one honest record",
    "claim_ar": "كل جرعة وكل تفويت في سجل واحد صادق",
    "phone_top": 1080,
    "headline_size": 124,
    # Apple's search-ad creative, pinned rather than taken from the apple
    # profile: the profile moves when the canvas does, and the ad would follow it.
    "size": (3840, 2560),
}

FEATURE = {
    "capture": "home",
    "promise_en": "The day's doses, the side effects, and a record you can hand to a doctor",
    "promise_ar": "جرعات اليوم والأعراض الجانبية وسجل تعرضه على الطبيب",
}

# The App Store product-page header, its own size and its own composition.
HEADER = {
    "capture": "home",
    "promise_en": "Every dose on time, and a record that holds up",
    "promise_ar": "كل جرعة في وقتها، وسجل يصمد أمام الطبيب",
    "size": (3840, 1646),
}

# Frames whose first visible block is not a whole one: the log capture scrolls to
# the history, so the card at its top is cut by the scroll and a crop that opens
# in that card's own padding slices it. These floors push the crop past the cut
# card, to the first real gap under it. Measured on this app's captures.
MIN_OFFSET = {
    ("apple", "log"): 940,
    ("play", "log"): 940,
    ("ipad", "log"): 900,
}

# The unit every offset in cuts.py is measured in: a row of the capture as it was
# written. render.py crops the capture with PIL before the card is built, so the
# number is used as measured and is never a logical pixel.
OFFSET_UNIT = "capture_row"

# Written by plan.py from the captures' own ink bands, per store, language and
# layout. Imported rather than pasted so a re-shoot cannot leave a stale number
# behind in a second copy.
try:
    from cuts import CUTS  # noqa: E402,F401
except ImportError:  # a checkout without a plan yet: the build refuses by name
    CUTS = {}
