# -*- coding: utf-8 -*-
"""The Pill Schedule & Dose Log store set, frame by frame.

Every frame is a real capture from store/captures, written by the app's own
widget tests (test/store_shots_test.dart) at the head named in captures_commit.
Nothing here draws an app screen: a missing capture stops the build.

`offset` moves the capture up inside the card, in rows of the capture itself,
and the fifth value cuts the bottom off the same way, per store and per
language. Every number here was measured on this app's captures by finding the
blank bands between blocks: the top cut lands just under the page header (the
brand line above the card already carries the app name), and the bottom cut
lands in the gap where the visible window ends, so no row is sliced.
"""

APP = {
    "name_en": "Pill Schedule & Dose Log",
    "name_ar": "جدول الحبوب وسجل الجرعات",
    "palette": dict(primary="#1B6B5A", paper="#F4F7F5", accent="#0F4C40", ink="#12211C"),
    "motif": "checklist",
    # Store art lives here, not in test/goldens: these are frames, not
    # regression goldens.
    "captures_dir": "store/captures",
    "captures_commit": "9f07d16",
}

# capture, offset, caption en, caption ar, bottom cut {store: (en, ar)}
APPLE = [
    # The header is left out: the brand line above the card already says the
    # app's name, and a frame never prints it twice.
    ("home",    178, "The whole day's doses, and which ones are already taken",
                     "جرعات اليوم كاملة، وما أُخذ منها بالفعل",
                     {"apple": (2309, 2309), "play": (1800, 1800)}),
    ("log",     (178, 201), "Every entry keeps the side effects and the notes with it",
                     "كل تسجيل يحفظ الأعراض الجانبية والملاحظات معه",
                     {"apple": (2341, 2367), "play": (1731, 1731)}),
    # Cut in the gap after the day-by-day card: the by-medicine list below it
    # repeats rows the frame has no space for. The Arabic page runs taller (the
    # medicine cards wrap), so its gap sits ~85 rows higher than the English
    # one: at the English number the cut landed inside the closing paragraph
    # and sliced a line of text in half.
    ("program", 178, "Seven days of doses, counted the way they actually happened",
                     "سبعة أيام من الجرعات، محسوبة كما حدثت فعلًا",
                     {"apple": (2303, 2255), "play": (1824, 1826)}),
    ("report",  178, "The whole fortnight on one page, ready to read out",
                     "أسبوعان كاملان في صفحة واحدة، جاهزة لتقرأها بصوت مسموع",
                     {"apple": (2317, 2294), "play": (1815, 1872)}),
    # Opened in the gap under the search field and above the first entry: higher
    # up, the field's own bottom border is sliced by the card top, and a sliced
    # border reads as breakage. Checked by eye at three offsets before this one.
    ("guide",   (380, 380), "The rules that matter when a dose slips",
                     "القواعد التي تهمّ عندما تفوتك جرعة",
                     {"apple": (2514, 2514), "play": (1995, 1996)}),
]

PLAY = APPLE[:5]

SEARCH = {
    "capture": "home",
    "claim_en": "Every dose, every miss, one honest record",
    "claim_ar": "كل جرعة وكل تفويت في سجل واحد صادق",
    "phone_top": 1080,
    "headline_size": 124,
}

FEATURE = {
    "capture": "home",
    "promise_en": "The day's doses, the side effects, and a record you can hand to a doctor",
    "promise_ar": "جرعات اليوم والأعراض الجانبية وسجل تعرضه على الطبيب",
}
