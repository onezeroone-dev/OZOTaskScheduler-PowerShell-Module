# Log

## 2026-12-03 (later): Merged; testing guidance clarified

- The human squash-merged the docs branch into `main` ("documentation; no
  release"); this repo's `main` is now Commela's reference.
- The human ruled that docs-only changes need no test run, and that the
  lab is for tests that need it. The integration test run above wasn't
  needed for a docs-only change, though it did find the existing failure.
  KNOWLEDGE.md now says which tests run where.

## 2026-12-03: Documentation brought to Microsoft Learn standard

- Commela reviewed and then rewrote all comments, help and docs on branch
  `docs/microsoft-learn-style`, after the human approved ten decisions (see
  DECISIONS.md). Added `Documentation/about_OZOTaskDefinition.md`.
- Checks passed: parse, token comparison (only 14 HelpMessage strings
  differ), `Test-ModuleManifest`, Get-Help in 5.1 and 7.6, link check.
- The integration test, run in the OZO AD lab client, fails at line 119
  (`DeleteExpiredTaskAfter`) both on 1.0.1 and on the branch: a
  pre-existing problem, left for Pshelly with 11 code bugs.
- Created this `agents-documentation/` folder.
