# Security

Type: reference

MacDatePicker's answer to each item of the
[application-security standard](https://github.com/martonpaulo/workbench/blob/main/skills/bench-project-standards/references/security-standard.md),
one row per item, as `AGENTS.md` asks. Checked on 2026-12-08 against `0e1658e`, after the audit of
[#5](https://github.com/martonpaulo/MacDatePicker/issues/5) found each applicable item met.

MacDatePicker is a library: a date picker that an app embeds. Its one surface of the standard is
the **native app** it becomes part of. It has no web app, API, database, CLI or server: it opens no
network connection, stores no data of its own and holds no secret. The Python and shell scripts
under `scripts/` are development tools that run on a Mac and in CI, never in an app.

| # | Item | Applies | Status | Evidence | Smallest fix |
| --- | --- | --- | --- | --- | --- |
| 1 | No hard-coded key | Yes: every repository | Met | The item 1 scan over `git grep`: 0 token or private-key findings; 0 keys in a URL query | None |
| 2 | No secret in Git history | Yes: every repository | Met | The item 2 scan over `git log -p --all`: 0 token or private-key findings | None |
| 3 | No privileged key in a client | Yes: a native app | Met | The package holds no key of any kind (items 1 and 2) | None |
| 4 | A public database key reaches only what row-level security allows | No: no database | Not applicable | No database or database client | None |
| 5 | Row-level security on every table with personal data | No: no database | Not applicable | No database | None |
| 6 | No open policy in a multi-tenant project | No: no database | Not applicable | No database | None |
| 7 | Least privilege for every role and service | Yes: the CI workflows | Met | Each workflow sets `permissions: contents: read`; only the `publish` job of `release.yml` has `contents: write`, the least a release needs | None |
| 8 | No mass assignment | No: no API or database | Not applicable | No route or model that a request writes | None |
| 9 | Parameterized queries | No: no database | Not applicable | No query | None |
| 10 | Validate every input from outside | Yes: a native app | Met | The one outside input is pasted text: `DateFieldView+Pasteboard.swift` accepts only a date the field's format or ISO 8601 reads, kept inside the limits, and `CopyPasteTests` refuses a text that is no date | None |
| 11 | No sensitive screen without authentication | No: no account or sensitive screen | Not applicable | The control shows a date that the app gives it | None |
| 12 | Validate the session on the server | No: no session or server | Not applicable | No session | None |
| 13 | `HttpOnly`, `Secure` and `SameSite` cookies | No: no web app | Not applicable | No cookie | None |
| 14 | Hashed passwords and limited sign-in attempts | No: no sign-in | Not applicable | No password | None |
| 15 | HTTPS everywhere | No: no network | Not applicable | No `URLSession` or other network call in `Sources/` | None |
| 16 | Security headers | No: no web app or server | Not applicable | No HTTP response | None |
| 17 | Rate limits on AI routes and sensitive endpoints | No: no endpoint | Not applicable | No endpoint | None |
| 18 | Bot protection on public forms | No: no public form | Not applicable | No web form | None |
| 19 | Restricted uploads | No: no upload | Not applicable | No upload | None |
| 20 | Trimmed API responses | No: no API | Not applicable | No API | None |
| 21 | No leak in errors or logs | Yes: a native app | Met | No log call in `Sources/MacDatePicker` or `Sources/MacDatePickerKit`, and no `privacy: .public` | None |
| 22 | Check a package before installing it | Yes: every repository | Met | No package dependency: `scripts/validate.sh` fails on a `.package(` in `Package.swift`; the CI actions are pinned by commit | None |
| 23 | Sensitive data encrypted at rest | No: stores no data | Not applicable | The one `UserDefaults` read (`PickerFormatter.swift`) reads the system's clock setting and writes nothing | None |
| 24 | Audit row-level security before delivery | No: no database | Not applicable | No database | None |

GitHub's security settings: this public repository has secret scanning and push protection on, as
`AGENTS.md` records. They were not read again for this table.
