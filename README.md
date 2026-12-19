# medicationreminder

Medication reminder and dose log: schedules, missed-dose rules, side-effect notes, caregiver list. Offline, English and Arabic.

- Package: `com.roidnet.medicationreminder`
- Name: Med Reminder & Pill Log / تذكير الدواء وسجل الجرعات
- Content: 60 guide entries in English and Arabic, 9 sections, 0 programme weeks, 5 log fields.
- Languages: English and Arabic, full RTL, Latin digits.
- Storage: on device only (shared_preferences). No account, no network calls, no analytics, no ads.

## Checks

```
flutter pub get
flutter analyze
flutter test
```

`test/owner_rules_guard_test.dart` is the fleet guard. `test/content_test.dart` fails when a section or entry is thin, when Arabic is missing, or when the sources and disclaimer are not there.

## Sources

- NHS: Medicines information: https://www.nhs.uk/conditions/medicines-information/
- NHS: Missed or extra doses: https://www.nhs.uk/conditions/medicines-information/
- FDA: Think it through, managing benefits and risks of medicines: https://www.fda.gov/drugs/resources-you-drugs/think-it-through-managing-benefits-and-risks-medicines
- WHO: Adherence to long-term therapies: https://www.who.int/chp/knowledge/publications/adherence_report/en/
- MHRA Yellow Card: report a side effect: https://yellowcard.mhra.gov.uk/

## Status

Built, analysed and tested locally. Not uploaded to Google Play or the App Store, not signed with his keys, not published. Store copy is in `docs/store-copy.md`.
