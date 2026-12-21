# medicationreminder

Medication reminder and dose log: schedules, missed-dose rules, side-effect notes, caregiver list. Offline, English and Arabic.

- Package: `com.roidnet.medicationreminder`
- Name: Pill Schedule & Dose Log / جدول الحبوب وسجل الجرعات
- Content: 70 guide entries in English and Arabic, 11 sections, 0 programme weeks, 5 log fields.
- Languages: English and Arabic, full RTL, Latin digits.
- Storage: on device only (shared_preferences). No account, no network calls, no analytics, no ads.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

`test/owner_rules_guard_test.dart` is the fleet guard. `test/adherence_test.dart` holds the dose arithmetic behind the week and the report; `test/summary_screens_test.dart` holds the two screens to what they say - the headline is how much of the window carries a record, no bare percentage, both day lists run the same way, and a dose counted but not placed is said in words; `test/pre_update_log_test.dart` builds entries in the shape the log form and every version before 2026-12-19 wrote - medicine, taken, missed, no dose key - and fails if one of them stops being counted, if a "taken: 2" entry stops answering both of that day's doses, or if a dose an entry answers starts being named as one with no record; `test/day_bar_test.dart` checks the day bars actually paint, and `test/date_format_test.dart` checks dates are written out rather than printed from the stored string. `test/content_test.dart` fails when a section or entry is thin, when Arabic is missing, or when the sources and disclaimer are not there.

## Sources

- NHS: Medicines information: https://www.nhs.uk/conditions/medicines-information/
- NHS: Missed or extra doses: https://www.nhs.uk/conditions/medicines-information/
- FDA: Think it through, managing benefits and risks of medicines: https://www.fda.gov/drugs/resources-you-drugs/think-it-through-managing-benefits-and-risks-medicines
- WHO: Adherence to long-term therapies: https://www.who.int/chp/knowledge/publications/adherence_report/en/
- MHRA Yellow Card: report a side effect: https://yellowcard.mhra.gov.uk/

## The dose rail and the reminder check

- A dose on today's rail can be logged where it is: tap the row for Taken and
  Skipped, or tap the tick to record Taken in one tap. The entry carries the
  dose's own key (`HH:mm|medicine`), so the row that answers it is the row it
  was written for, not whichever entry landed nearest in time.
- Tapping a dose reminder opens that dose, not the home screen.
- `Reminder check` (the alarm icon on the medicines screen) reads back the
  alarms the operating system is holding, shows whether notifications are
  allowed, and sends one real reminder a minute from now so the person can see
  it arrive. It cannot prove delivery by itself: only the person holding the
  phone can, which is why the page asks them and records the answer.

## Status

Built, analysed and tested locally. Not uploaded to Google Play or the App Store, not signed with his keys, not published. Store copy is in `docs/store-copy.md`.
