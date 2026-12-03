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
- [~] **M6: Gallery release 1.1.0**: version chosen by the human
  2026-12-03; the manifest and CHANGELOG say 1.1.0, and a pull request is
  open. The human merges, creates the GitHub release, signs the module and
  publishes it to the PowerShell Gallery.

## Plan variants

- [unit-tests-and-fixes plan 1](plans/ozotaskscheduler-powershell-module-unit-tests-and-fixes-plan-1.md):
  selected and approved 2026-12-03 (covers M2-M4). No other variants.
