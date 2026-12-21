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
