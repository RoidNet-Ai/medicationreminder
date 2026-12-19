# -*- coding: utf-8 -*-
"""The Med Reminder store set, frame by frame.

Every frame is a real capture from store/captures, written by the app's own
widget tests (test/store_shots_test.dart). Nothing here draws an app screen.

Only two frames ship for now: this app's other screens do not earn a frame yet
(the Program tab renders empty because spec.weeks is empty, and the Dose summary
prints the raw field list). Frames are added here as those screens improve.
"""

APP = {
    "name_en": "Med Reminder & Pill Log",
    "name_ar": "تذكير الدواء وسجل الجرعات",
    "palette": dict(primary="#1B6B5A", paper="#F4F7F5", accent="#0F4C40", ink="#12211C"),
    "motif": "checklist",
    "captures_dir": "store/captures",
    "captures_commit": None,
}

# capture, offset, caption en, caption ar
APPLE = [
    ("home",  60, "Today's doses on one rail, at the times you set",
                    "جرعات اليوم على خط واحد، في الأوقات التي حددتها"),
    ("guide", 0, "What to write down, and what a missed dose actually means",
                    "ما تكتبه، وما تعنيه الجرعة الفائتة"),
]

PLAY = APPLE[:2]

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
