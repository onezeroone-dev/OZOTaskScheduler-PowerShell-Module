# Plan

## Goal

A module that is a trustworthy exemplar for One Zero One projects: correct
code covered by an automated test suite, and documentation that a PowerShell
user finds instantly familiar because it follows Microsoft Learn.

## Milestones

Legend: `[x]` done | `[~]` in progress | `[ ]` pending | `[-]` dropped

- [x] **M1: Documentation to Microsoft Learn standard**: README landing
  page, per-function and per-class pages, about_ topic, comment-based help
  and comments all in house style. Done 2026-12-03; evidence: parse,
  manifest, Get-Help (5.1 and 7.6) and link checks passed; squash-merged
  into `main` as "documentation; no release".
- [x] **M2: Integration test passes**: the `DeleteExpiredTaskAfter` (PT0S)
  failure was the test's fault; fixed. Done 2026-12-03; evidence: passed in
  the OZO AD lab client (5.1) after plan steps 2b, 8, 12 and 14.
- [x] **M3: Unit test suite**: Pester, mocked ScheduledTasks and OZOLogger,
  runs unelevated on a dev machine. Done 2026-12-03 (Pshelly); evidence: 138
  passed, 0 failed in pwsh 7.6 and powershell 5.1. Command in
  [KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands).
- [x] **M4: Fix the known code bugs**: all 11, plus C1 and I1-I7 from
  Pshelly's review, each with a regression test; docs reviewed by Commela.
  Done 2026-12-03 on branch `pshelly/unit-tests-and-fixes`, awaiting the
  human's merge. Status table and open follow-ups (D1-D3) in
  [KNOWLEDGE.md](KNOWLEDGE.md#code-bugs-status).
- [x] **M5: PowerShell 7 verified**: done 2026-12-03; evidence: unit suite
  passes on 7.6 (workstation), integration test passes on 7.7.0 in the OZO
  AD lab client. The README and manifest (`CompatiblePSEditions` Desktop and
  Core) now claim support.
- [x] **M6: Gallery release 1.1.0**: merged (PR #4) 2026-12-03, GitHub
  release v1.1.0, published to the PowerShell Gallery 2026-12-06 (checked
  with `Find-Module` 2026-12-07).
- [x] **M7: Bring up to the 2026-12-07 standard**: licence notices,
  UTF-8 manifest, SECURITY.md, `.gitattributes`, help fix, Pshelly's
  review (R1-R5), PaulBlart's security review (MEDIUM-1, L1-L6; the Highs
  as docs), Lawra, Commela. Done 2026-12-09; evidence: Contesta's final run
  green and sound, 208 passed in pwsh 7 and 5.1, 43 of 46 mutants killed
  (3 equivalent); the AD lab check of the new actions and the integration
  test passed in 5.1 and 7 (KNOWLEDGE.md).
- [x] **M8: Release 1.1.1**: merged (PR #5) and released (GitHub v1.1.1)
  2026-12-09; the human signed and published it with OZO-Publish-PowerShell
  2.0.0. Verified 2026-12-09 by the consultant: the tool's `-VerifyOnly`
  passed, and the independent Verified-Upgrade check gave Pass for every
  file, with both the `.psd1` and the `.psm1` Valid, signed by `19427FB7...529D`
  and timestamped, and RequiredModules OZOLogger 1.2.1 by GUID.

## Plan variants

- [unit-tests-and-fixes plan 1](plans/ozotaskscheduler-powershell-module-unit-tests-and-fixes-plan-1.md):
  approved 2026-12-03 (covers M2-M4); Done 2026-12-03. No other variants.
