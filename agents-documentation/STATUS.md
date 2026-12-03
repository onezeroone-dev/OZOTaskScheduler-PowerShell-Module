# Status: resume here

Last handoff: 2026-12-03

Version **1.1.0** is ready on branch `pshelly/unit-tests-and-fixes` and is
waiting for the human to open or review the pull request and squash-merge
it. The branch carries the
[unit-tests-and-fixes plan](plans/ozotaskscheduler-powershell-module-unit-tests-and-fixes-plan-1.md)
and its follow-ups:

- a Pester unit suite;
- fixes for all 11 known bugs, the Critical wildcard-name bug C1, I1-I7, D1,
  bug 9 (AtLogon-only tasks run as the user who logs on) and bug 9b (a
  second user's AtLogon run is no longer skipped), each with a regression
  test that failed on the old code;
- PowerShell 7 support;
- Commela's docs reviews after each change.

Per-bug status is in [KNOWLEDGE.md](KNOWLEDGE.md#code-bugs-status). The
milestones are in [PLAN.md](PLAN.md): M1 to M5 are done and M6 (the
release) is in progress.

## Test results (2026-12-03, final code)

- **Unit suite:** 152 passed, 0 failed, unelevated, in PowerShell 7.6.10 and
  Windows PowerShell 5.1 (Pester 6.2.0). Run by the consultant after
  Commela's last commit.
- **Integration test:** passed in the OZO AD lab client under PowerShell
  7.7.0 and Windows PowerShell 5.1.26100.9711. No leftover tasks.
- **Lab proofs:**
  - AtLogon-only tasks run as non-admin `CONTOSO\gkaplan`, unelevated.
  - With two concurrent real logons (gkaplan, then `CONTOSO\bwalter`), both
    users got overlapping runs. Before the bug 9b fix, the second user's run
    was skipped (event 322).
  - Set replaces a task in place, keeping its history and permissions.
- **Static checks:** PSScriptAnalyzer clean with the repo settings; parser
  clean; `Test-ModuleManifest` reports 1.1.0, Desktop and Core.

## Blocker

None. The rest is the human's: merge, release, signing and publishing.

## Next steps

1. **The human** reviews the pull request for `pshelly/unit-tests-and-fixes`
   and squash-merges it. The consultant drafted the squash message in the
   session; if it's lost, summarise the CHANGELOG 1.1.0 rows.
2. **The human** creates the GitHub release 1.1.0 from `main`, signs the
   module and publishes it to the PowerShell Gallery. Then mark PLAN M6
   done, with the date and the Gallery version as evidence.
3. **After the release:** delete the merged branch, and check that
   `Install-Module OZOTaskScheduler -RequiredVersion 1.1.0` no longer pulls
   in the `OZO` module.
4. **Later, optional:**
   - D3: a not-found name logs two errors. It's minor; see
     [KNOWLEDGE.md](KNOWLEDGE.md#open-code-issues-found-by-commela-2026-12-03-d1-fixed).
   - 2.0.0: real `Write-Error` that honours `-ErrorAction` (bug 4
     follow-up, D2).
   - A CI job for the unit suite.
5. **Lab:** the Windows 11 client evaluation expires 2026-12-27, and the
   human plans to rebuild the lab soon. Expired domain passwords (21 users)
   should be fixed in the OZO-AD-Lab build; see the lab file. Lab
   credentials come only from the write-up's Architecture page.

## Done but unverified

- A user who logs on after another user's run has finished got a run even
  before the bug 9b fix (inferred: `IgnoreNew` applies only while an
  instance is running).
- The `### Default (Default)` Syntax heading and the `WhatIf` example
  outputs on the docs pages (carried over from the docs pass).

## Open questions

- Add a `windows-latest` GitHub Actions job for the unit suite?
- When to plan 2.0.0 (error-stream redesign, D2)?
