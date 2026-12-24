# Arabic notes - Pill Schedule & Dose Log

Read this before adding or changing an Arabic string in this app.

## What an audit found (19-20 December 2026)

Strings changed: 6 - 3 wrong word, 1 wrong name, 2 polish. A wrong word says something the English
does not. A wrong name is the same thing under two different words in one app.
Polish is grammar, agreement or case; it is not a defect and is counted apart.

## The words this app turns on

Use these, and only these, for the thing named. A second name for the same
thing teaches the reader the app does not know what it is talking about.

- record = السجل
- entry = تسجيلة (plural تسجيلات)
- dose = الجرعة
- missed dose = الجرعة الفائتة, and "skip it" = تخطَّها - never تجاوز, which reads as exceed
- schedule = الجدول
- medicine = الدواء

## How the audit was done, and what it did not do

Every UI string, screen title, button, label and short body was read against
its English source. For long body text the pass was structural - numbers
present in the English and missing in the Arabic, sentence counts differing by
two or more, English negation with no Arabic negation - which catches dropped
content and inverted negatives but CANNOT catch a wrong word inside an
otherwise well-formed sentence. Do not read that pass as "the bodies were
read".

## Open items
None left open. The reliever inhaler is بخاخ الإنقاذ, never المسعف (a paramedic).

## How much was looked at

274 pairs were extracted into the review set, out of 498 Arabic strings
in this repo - about 55%. The pair set was checked by rule - garbled words,
Latin letters inside Arabic, the same thing called two names - and every string
that failed a check was read against its English before it changed; those are
the ones in the sections above. The rest of the pair set, and every string
outside it, was not read by a reader.

## Second pass, 24 Dec: whole-surface read

Every pair was read this time, not sampled: 183 in lib/data/app_spec.dart, 76
in lib/core/l10n/strings.dart, and 134 inline `_ar ? ... : ...` pairs across
the screens, plus the remaining Arabic literals in report, program, trends,
home, clinic and the shared widgets. The app addresses a man (`feminine: false`
in lib/spec.dart); the notes above did not say so, and three strings had drifted
to the feminine.

### Fixed

- "skipped" was متجاوزة in ten places (report figures, the day rows, the
  program summary, the shared legend, the dose sheet and its button). The word
  list forbids it - تجاوز reads as exceed - and app_spec already said تخطيها in
  the missed-dose body. Now متخطّاة, and the button reads تخطّيتها.
- Feminine imperatives in a masculine app: حددي (home, start date) and اكتبي
  (trends, the note field). Now حدد and اكتب, matching the rest of each sentence.
- "take it to your doctor or nurse" said طبيبتك أو ممرضتك to a man. Now طبيبك أو
  إلى الممرضة.

### Left alone, deliberately

- لا في الحمام ولا في المطبخ, حبة مركبة and the storage strings are idiomatic and
  match the English.
- "leave them if you do not remember" is تجاهلها, which is stronger than
  "leave"; it reads correctly beside إن كنت لا تتذكر and was not changed.
- The trends page is shared chrome with the menstrual app, which is why its
  address had gone feminine; the shared page needs its own register switch if
  another app reuses it.
