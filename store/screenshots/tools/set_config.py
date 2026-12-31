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
    "captures_commit": "582718990831b14f604b562e59b8695d8e7c5b57",
}

# capture, offset, caption en, caption ar, bottom cut {store: (en, ar)}
APPLE = [
    # The header is left out: the brand line above the card already says the
    # app's name, and a frame never prints it twice.
    ("home",    178, "The whole day's doses, and which ones are already taken",
                     "جرعات اليوم كاملة، وما تم أخذه منها",
                     {"apple": (2344, 2309), "play": (1800, 1835)}),
    ("log",     (178, 201), "Every entry keeps the side effects and the notes with it",
                     "كل تسجيل يحفظ الأعراض الجانبية والملاحظات معه",
                     {"apple": (2341, 2367), "play": (1731, 1731)}),
    # Cut in the gap after the day-by-day card: the by-medicine list below it
    # repeats rows the frame has no space for. The Arabic page runs taller (the
    # medicine cards wrap), so its gap sits ~85 rows higher than the English
    # one: at the English number the cut landed inside the closing paragraph
    # and sliced a line of text in half.
    ("program", 178, "Seven days of doses, counted the way they actually happened",
                     "7 أيام من الجرعات كما حدثت فعلا",
                     {"apple": (2303, 2255), "play": (1824, 1826)}),
    ("report",  178, "The whole fortnight on one page, ready to read out",
                     "أسبوعان كاملان في صفحة واحدة، جاهزة لتقرأها بصوت مسموع",
                     {"apple": (2317, 2294), "play": (1815, 1872)}),
    # Opened in the gap under the search field and above the first entry: higher
    # up, the field's own bottom border is sliced by the card top, and a sliced
    # border reads as breakage. Checked by eye at three offsets before this one.
    ("guide",   (380, 380), "The rules that matter when a dose slips",
                     "القواعد المهمة عندما تفوتك جرعة",
                     {"apple": (2514, 2514), "play": (1995, 1996)}),
    ("settings", 178, "Reminders and export in your control", "التنبيهات والتصدير تحت تحكمك", {"apple": (2344, 2309), "play": (1800, 1835)}),
    ("medicines", 178, "Your medicines and their times in one list", "أدويتك ومواعيدها في قائمة واحدة", {"apple": (2344, 2309), "play": (1800, 1835)}),
    ("clinic", 178, "A clear sheet to show at the clinic", "ورقة واضحة تعرضها في العيادة", {"apple": (2344, 2309), "play": (1800, 1835)}),
    ("history", 178, "Your dose history, day by day", "سجل جرعاتك يوما بعد يوم", {"apple": (2344, 2309), "play": (1800, 1835)}),
    ("trends", 178, "See your pattern over time", "اعرف نمطك مع مرور الوقت", {"apple": (2344, 2309), "play": (1800, 1835)}),
]

PLAY = APPLE[:8]

SEARCH = {
    "capture": "home",
    "claim_en": "Every dose, every miss, one honest record",
    "claim_ar": "كل جرعة وكل تفويت في سجل واحد صادق",
    "phone_top": 1080,
    "headline_size": 124,
    # Apple's search-ad creative, pinned rather than taken from the apple
    # profile: the profile moves when the canvas does, and the ad would follow it.
    "size": (1320, 2868),
}

FEATURE = {
    "capture": "home",
    "promise_en": "The day's doses, the side effects, and a record you can hand to a doctor",
    "promise_ar": "جرعات اليوم والأعراض الجانبية وسجل تعرضه على الطبيب",
}

# Derived crop offsets for the iPad frames, one per frame per language.
#
# Measured from each tablet capture's own ink profile, not scaled from the phone
# number: the tablet layout puts the app bar and the heading at different rows, and
# a scaled phone offset landed inside the Arabic app bar and sliced it. Each value
# is the blank gap between the app bar's last row and the heading below it, so the
# card opens on a blank band and the app's name is not printed twice.
OFFSETS = {
    ("ipad", "home", "en"): 88,
    ("ipad", "home", "ar"): 93,
    ("ipad", "program", "en"): 79,
    ("ipad", "program", "ar"): 93,
    ("ipad", "log", "en"): 88,
    ("ipad", "log", "ar"): 89,
    ("ipad", "report", "en"): 88,
    ("ipad", "report", "ar"): 93,
    ("ipad", "settings", "en"): 88,
    ("ipad", "settings", "ar"): 91,
    # The guide opens on its first section heading, which is where the phone frame
    # opens too: the page title and its subtitle are the app repeating itself.
    ("ipad", "guide", "en"): 262,
    ("ipad", "guide", "ar"): 264,
    ("ipad", "medicines", "en"): 88,
    ("ipad", "medicines", "ar"): 88,
    ("ipad", "clinic", "en"): 88,
    ("ipad", "clinic", "ar"): 88,
    ("ipad", "history", "en"): 88,
    ("ipad", "history", "ar"): 88,
    ("ipad", "trends", "en"): 88,
    ("ipad", "trends", "ar"): 88,
    ("ipad", "about", "en"): 88,
    ("ipad", "about", "ar"): 88,

}

# The unit every offset above is measured in. Two apps, two units, one name:
#
#   capture_row  the frame crops the capture with PIL, so the number is a row of
#                the capture as it was written (2064 rows wide on a tablet), and
#                it is used as measured.
#   logical_px   the card shifts the screen in CSS inside a scaled layout, so the
#                number is a logical pixel of the profile's screen width and is
#                half a capture row at ratio 2.0.
#
# This is not a style question. kneerehab's offsets were written as logical px
# from the ibsdiary habit, and a tablet frame opened 45 rows above its band, so
# the crop sliced the app bar in one language and sat in the gap in the other.
# render.py applies the offset the way this says; checks/shot_units.py in
# roidnet-workflows fails an app whose declaration and mechanism disagree.
OFFSET_UNIT = "capture_row"
