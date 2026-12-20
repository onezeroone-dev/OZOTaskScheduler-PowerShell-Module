# Log

## 2026-12-19 (README credit: Claude only)

Agents: the consultant, Commela (README edit), Lawra (wording review).
- Acknowledgements in the root README now credits Claude (Anthropic) and Claude Code only,
  not individual agents (the human's decision; wording rules in Orchestrator
  `claude/agents/commela.md`). Contributors below stays the internal record.
- Documentation only; no tests run. Before a release, check the credit's versions
  ("Version N was" versus "and later") still match.

## 2026-12-09: 1.1.1 on the Gallery, verified

- Agents: consultant.
- The human published 1.1.1 with OZO-Publish-PowerShell 2.0.0. Tool
  `-VerifyOnly` (5.1): "Verified", with the GitHub archive (25 files), the
  Gallery package and the tag matching; exit 0. Independent check (the
  v1.1.1 Verified-Upgrade step 1 code, Save-Module into a fresh folder, 5.1):
  all 8 files Pass, OZOTaskScheduler and OZOLogger 1.2.1 `.psd1` and `.psm1`
  Valid and timestamped. The folder was deleted afterwards.

## 2026-12-09: Release v1.1.1

- Squash-merged PR #5 into `main` (`6901a13`); GitHub release
  [v1.1.1](https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/releases/tag/v1.1.1);
  `development` rebuilt from `main`. Next: the human publishes to the
  Gallery, the consultant verifies.

## 2026-12-08/09: the 1.1.1 cycle

- Agents: consultant, Pshelly, Commela, Lawra, PaulBlart, Contesta.
- Licence notices, UTF-8 manifest and the help fix (consultant); R1-R5
  fixed test-first (Pshelly); OZOLogger pinned to 1.2.1 by GUID (the human).
- PaulBlart: HIGH-1/2 (`C:\Temp` examples) became docs-only by the human's
  choice; MEDIUM-1 (cmd quoting) and L1 (full paths) fixed after
  before/after examples, and proven in the AD lab with a decoy.
- Verified-Upgrade synced to all seven module repos, with a free-reuse line.
- Contesta: the runner hid a failed test file (M46), now fixed. Final run
  green and sound, 208 passed in both editions; mutants in KNOWLEDGE.md.

## 2026-12-07

- Agents: consultant (Lawra and Commela findings recorded from other repos)
- Recorded that 1.1.0 is released and on the Gallery (2026-12-06), the
  human's decision that `Author` becomes human only, and Commela's
  suspected stray "Parameters" in help. Queued for the PowerShell modules
  pass; no code changed.

## 2026-12-03 (night): Follow-ups and release 1.1.0

- Pshelly fixed D1 (Export reported success after a failed write) and bug 9
  (AtLogon-only tasks now run as the user who logs on), both test-first.
- The two-user lab test found bug 9b (the second user's run was skipped
  under IgnoreNew); fixed with a Parallel default and re-verified.
- The integration test passed on PowerShell 7.7.0 and 5.1 in the lab; the
  module is now 1.1.0 with PowerShell 7 support. Unit suite: 152 passed.
- Commela reviewed the docs after each change. Lab credentials now come
  only from the write-up's Architecture page.

## 2026-12-03 (evening): Unit suite and code fixes on a branch

- Pshelly reviewed the module (read-only), found C1 (wildcard task names,
  Critical) and I1-I7; the human approved the plan and four decisions.
- Pshelly implemented it on `pshelly/unit-tests-and-fixes`: Pester suite
  (138 tests, both editions), all 11 known bugs plus C1 and I1-I7 fixed with
  regression tests; integration test passed in the lab; bug 9 verified.
- Commela reviewed and corrected the docs, help and comments on the branch
  and found three open code issues (D1-D3).
- A test-harness slip on 5.1 once let the real OZOLogger write ~54 event
  4100 entries on the workstation; fixed with a one-import rule and canary.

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
