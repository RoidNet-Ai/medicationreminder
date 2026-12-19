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
| 2026-12-20 | The programme tab had no weekly steps, so it opened on a blank page under a "3 / 0 completed" fraction. A medication app's week is its doses, not exercises. | The tab is now "This week": doses taken against doses due over seven days, a share of the doses logged, a labelled day-by-day bar, and a line saying the plan here is the doses themselves. With no times set it says so instead of counting zeros. |
| 2026-12-20 | The report tab printed the stored fields - an entry count and three unlabelled averages - which answers a question nobody asked. | It answers "am I taking what I am supposed to, and where am I slipping": taken, skipped, no record and due with labels, per medicine, day by day, the medicine skipped most, and the past doses with nothing logged. The share is of the doses logged, not of every time set, because a dose with no record is neither a failure nor a success. |
| 2026-12-20 | A bar built from zero-flex Row children draws nothing: a child with flex 0 is not laid out as a flex child, so it takes its own size and a bare ColoredBox has none. | Parts of a bar with no doses are left out of the Row, the rest are stretched, and test/day_bar_test.dart checks that every day row paints a bar with a height and a width. |
| 2026-12-20 | A date on an Arabic screen was the stored ISO string. The purity guard passes it because the digits are Latin in both languages, so nothing caught an untranslated date. | Dates print as "20 December 2026" / "20 ديسمبر 2026", and rows in a list use the short form "20 Dec" / "20 ديسمبر". The report, the log, the clinic sheet and the reminder check all use it, and test/date_format_test.dart fails on an ISO-shaped date on the Arabic report. |
| 2026-12-20 | The dose report covers two weeks, not four. A fresh install with a month-wide report is mostly "no record", which reads as an app nobody uses. | The report window is 14 days and the week tab stays 7. |

This log records product and engineering facts. Keep private correspondence and authorization records out of the repository, commit messages and build logs.
