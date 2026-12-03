# Plan

## Goal

A module that is a trustworthy exemplar for One Zero One projects: correct
code covered by an automated test suite, and documentation that a PowerShell
user finds instantly familiar because it follows Microsoft Learn.

## Milestones

Legend: `[x]` done | `[~]` in progress | `[ ]` pending | `[-]` dropped

- [~] **M1: Documentation to Microsoft Learn standard**: README landing
  page, per-function and per-class pages, about_ topic, comment-based help
  and comments all in house style. Work finished 2026-12-03 on branch
  `docs/microsoft-learn-style`; parse, manifest, Get-Help (5.1 and 7.6) and
  link checks passed. Waiting for the human's squash merge.
- [ ] **M2: Integration test passes**: fix the pre-existing
  `DeleteExpiredTaskAfter` failure (Pshelly).
- [ ] **M3: Unit test suite**: Pester, mocked ScheduledTasks and OZOLogger,
  runs unelevated on a dev machine. Critical under the testing standard
  (Pshelly).
- [ ] **M4: Fix the known code bugs**: the 11 in
  [KNOWLEDGE.md](KNOWLEDGE.md#known-code-bugs-for-pshelly) plus anything
  Pshelly finds, each with a regression test; docs updated alongside.
- [ ] **M5: PowerShell 7 verified**: then the README may claim support.
- [ ] **M6: Gallery release**: ships the new help and the fixes; version
  number is the human's decision.

## Plan variants

None yet.
