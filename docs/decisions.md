# Engineering decisions

| Date | Decision | Effect |
|---|---|---|
| 2026-12-18 | A reminder app without a record is a timer, so the dose log and the report are core, not extras. | Log, summary and copy-to-clipboard on the home screen. |
| 2026-12-18 | The missed-dose rule is per medicine and entered by the user from their pharmacist's advice; the app never invents one. | Rule field on each medicine, shown when a dose is late. |
| 2026-12-18 | No account, no cloud, no analytics; one non-personalised banner, removed by Pro. | Everything in shared_preferences on device. |
| 2026-12-18 | Arabic and English with RTL and Latin digits, as the fleet guard requires. | Strings in data/app_spec.dart, digits normalised in core/l10n/digits.dart. |
| 2026-12-18 | Nothing is uploaded or signed here. Store copy lives in docs/store-copy.md. | No Play or Apple artefacts in the repo. |
| 2026-12-19 | The rail is where a dose is logged: a timeline that says "missed" and sends you to a form to type the medicine name back in is not usable. | Tap a dose for Taken/Skipped, tick for one tap; the entry carries the dose key. |
| 2026-12-19 | A medication app cannot claim its alarms fire until someone sees one fire. | Reminder check page: reads the scheduled alarms back, sends one test reminder, records the person's own answer. |
| 2026-12-19 | Two medicines with the same name at the same time must not share an alarm id. | Ids are handed out in sequence per sync instead of hashed from name and time. |
| 2026-12-19 | The language switch was a ListTile trailing widget and crashed the layout at 320 dp. | It sits on its own full-width row under its label. |
| 2026-12-19 | The log form's dropdown could not shrink at 320 dp with text at 1.3. | `isExpanded: true`, plus a layout sweep test over every screen at 320/360 dp. |

This log records product and engineering facts. Keep private correspondence and authorization records out of the repository, commit messages and build logs.
