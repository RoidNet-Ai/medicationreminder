# Engineering decisions

| Date | Decision | Effect |
|---|---|---|
| 2026-12-18 | A reminder app without a record is a timer, so the dose log and the report are core, not extras. | Log, summary and copy-to-clipboard on the home screen. |
| 2026-12-18 | The missed-dose rule is per medicine and entered by the user from their pharmacist's advice; the app never invents one. | Rule field on each medicine, shown when a dose is late. |
| 2026-12-18 | No account, no cloud, no analytics; one non-personalised banner, removed by Pro. | Everything in shared_preferences on device. |
| 2026-12-18 | Arabic and English with RTL and Latin digits, as the fleet guard requires. | Strings in data/app_spec.dart, digits normalised in core/l10n/digits.dart. |
| 2026-12-18 | Nothing is uploaded or signed here. Store copy lives in docs/store-copy.md. | No Play or Apple artefacts in the repo. |

This log records product and engineering facts. Keep private correspondence and authorization records out of the repository, commit messages and build logs.
