# medicationreminder

Medication reminder and dose log: profiles, schedules, stock/expiry, calendar/streak, export/import. English and Arabic.

- Package: `com.roidnet.medicationreminder`
- Name: Medication Reminder: Pill Log / منبه الدواء: سجل الجرعات
- Content: app-use guide only (3 sections, 9 items, EN+AR). Reminder/record only, no medical advice.
- Languages: English and Arabic, full RTL, Latin digits.
- Storage: medicines/records on device only (shared_preferences). No account. Ads (5 formats, non-personalised) and RevenueCat purchases use their SDKs.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

`test/owner_rules_guard_test.dart` is the fleet guard. `test/adherence_test.dart` holds the dose arithmetic behind the week and the report; `test/summary_screens_test.dart` holds the two screens to what they say - the headline is how much of the window carries a record, no bare percentage, both day lists run the same way, and a dose counted but not placed is said in words; `test/pre_update_log_test.dart` builds entries in the shape the log form and every version before 2026-12-19 wrote - medicine, taken, missed, no dose key - and fails if one of them stops being counted, if a "taken: 2" entry stops answering both of that day's doses, or if a dose an entry answers starts being named as one with no record; `test/day_bar_test.dart` checks the day bars actually paint, and `test/date_format_test.dart` checks dates are written out rather than printed from the stored string. `test/content_test.dart` fails when a section or entry is thin, when Arabic is missing, or when the sources and disclaimer are not there.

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

1.1.0+2 complete rebuild. No store submission before Muhammad APK test. Store copy is in `docs/store-copy.md`.
