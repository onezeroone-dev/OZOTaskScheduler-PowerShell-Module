# OZOTaskScheduler: unit tests and code fixes (Pshelly review)

Status: **Done** 2026-12-03. M2 to M4 finished; v1.1.0 released.

## Context

Commela's documentation pass (merged 2026-12-03) left the code work to Pshelly. The work is in `agents-documentation/STATUS.md` and `KNOWLEDGE.md`:

- the integration test fails on `PT0S`;
- there's no unit suite (a Critical gap);
- there are 11 known bugs.

Pshelly reviewed the module read-only on 2026-12-03:

- **Known bugs:** confirmed 10 of the 11. Bug 9 still needs the lab, and bug 4 is partly different than described.
- **New bugs:** found 1 new Critical bug, 6 Important bugs and 6 nits.
- **Test harness:** proved that a Pester harness works unelevated on PowerShell 7.6 and 5.1.

The goal is to fix the bugs in a published module without breaking existing callers, with a regression test for every fix and the docs kept in step.

## Decisions (the human, 2026-12-03)

- **C1 (wildcard names):** match names literally. If a name exists in more than one folder, log an error and do nothing.
- **Bug 4 (errors):** add `Write-Verbose` only this round. Real `Write-Error` waits for a future 2.0.0.
- **Bug 10 (past Once date):** warn and skip the Once trigger. If Once is the only trigger, still reject the definition.
- **`OZO` in `RequiredModules`:** remove it, with a CHANGELOG line.
- **Bug 1 (confirmed by the human, 2026-12-03):** AtLogon + AtReboot now registers a boot-trigger task. It used to register nothing.
- **Still open, at merge time:**
  - the version number (Pshelly suggests 1.1.0);
  - bug 9 (set an explicit principal or just document it, after the lab check);
  - whether to add a GitHub Actions CI job.

## Step 0: Branch first

From a clean, up-to-date `main`:

```
git switch -c pshelly/unit-tests-and-fixes
```

Commits on the branch can be "save commit". The consultant drafts the squash message at merge time.

## Commit plan

Rules for every fix commit:

- Start with a regression test that fails on the old code.
- In the same commit, update the .psm1 help, the matching `Documentation/` page, the README command table (if a synopsis changes), the *Known issues* note and the CHANGELOG "Unreleased" entry.
- Commela checks the docs after the fix commits.

1. **Test harness**
   - Add `Tests/Support/Import-OZOTaskSchedulerUnderTest.ps1`. It strips only the `#Requires -RunAsAdministrator` line and loads the module with `New-Module -Name OZOTaskScheduler`. The module itself keeps the `#Requires` line.
   - Add a guard test that the `#Requires` line is still there, plus manifest tests (export list, UTF-16 LE encoding).
   - Mock `New-OZOLogger` with a fake logger that records messages. Mock `Get-ScheduledTask`, `Register-`, `Unregister-`, `Enable-` and `Disable-ScheduledTask`.
   - Add characterisation tests in `Tests/Unit/*.Tests.ps1` and a `PSScriptAnalyzerSettings.psd1`.
   - Use Pester 5 syntax with a minimum version of 5.5 (6.2 is installed). The test command imports Pester explicitly, because 5.1 ships with Pester 3.4.
   - **Docs:** update README "Running the tests" and KNOWLEDGE.md.
2. **Integration test fixes**
   - Bug 8: add `-Confirm:$false` to the five `Remove-OZOScheduledTask` calls.
   - PT0S: the test is wrong (see Microsoft Learn on `DeleteExpiredTaskAfter`). Assert an empty value at line 119.
   - Clear the 2 analyser warnings.
   - Run it in the OZO AD lab; that closes PLAN milestone M2.
   - **Docs:** remove the "Pre-existing test failure" section from KNOWLEDGE.md, and add a PT0S sentence to `about_OZOTaskDefinition.md`.
3. **C1:** match names literally (`[WildcardPattern]::Escape`), refuse names that exist in more than one folder, and pass the resolved `TaskPath` to every call (`Exists`, `GetExistingTask`, `EnableTask`, `DisableTask`, `RemoveTask`). **Docs:** all 7 function pages and `OZOTask.md`.
4. **Bugs 2 and 3:** use `.Exists()` for the existence checks in Disable, Enable, Export and Remove. Correct Export's `ShouldProcess` action text. **Docs:** change the "makes no change" wording on the Disable, Enable, Export, Remove and Get pages.
5. **Bug 7, I1, I3, I4:** harden `Validates` and input parsing:
   - bug 7: no throw from `Split-Path` when Script and Directory are both empty;
   - I1: a `Settings` block without `Compatibility` no longer throws;
   - I3: use `-LiteralPath` and `-PathType Leaf` for script paths;
   - I4: parse Booleans strictly, so the string "false" no longer becomes `$true`.

   **Docs:** `OZOTask.md`, `about_OZOTaskDefinition.md`, and the New and Set pages.
6. **Bug 1:** always add the boot trigger and correct the warning text. The human confirmed this behaviour change on 2026-12-03.
7. **I2:** format and parse the Weekly `StartTime` with `InvariantCulture`. **Docs:** `OZOSchedule.md` and the Get and Export pages.
8. **Bug 5:** build everything first, then replace the task with `Register-ScheduledTask -Force`. Check in the lab that task history and permissions survive. **Docs:** Set page and `OZOTask.md`.
9. **Bug 6 and I6:** call `Get-ScheduledTask` once and validate once, so warnings aren't logged twice.
10. **I5:** give Export an explicit encoding (UTF-8) and an explicit `ConvertTo-Json -Depth`. **Docs:** Export page.
11. **Bug 4:** add `Write-Verbose` at every no-op and failure. **Docs:** Notes on every function page.
12. **Bug 10:** warn and skip a past Once trigger. **Docs:** `OZOOnceDateTime.md` and the Set and Export pages.
13. **Bug 9:** check in the lab which account an AtLogon-only task runs as, then document it (or set a principal, if the human chooses that).
14. **Bug 11 and the manifest:** style nits, and remove `OZO` from `RequiredModules`, keeping the manifest's UTF-16 LE encoding. **Docs:** CHANGELOG.

The nits N1 to N6 from Pshelly's review can go into the relevant commits when they touch the same code. N6 (`Set-StrictMode`) is deferred until I1 is fixed.

## Verification

- **Unit suite:** run it on the workstation, unelevated, in both `pwsh` 7.6 and `powershell` 5.1. Record the command in the README and KNOWLEDGE.md.
- **Integration test:** run it in the OZO AD lab Windows 11 client after commits 2, 8 and 13. That client's evaluation expires on **2026-12-27**, so do the lab work before then.
- **Static checks:** run `Invoke-ScriptAnalyzer` with the repo settings and a parser check of the .psm1. Check that the .psd1 is still UTF-16 LE and the other files are still ASCII with CRLF line endings.
- **Docs:** Commela reviews the docs. Then run `handoff`, and move this plan to `agents-documentation/plans/ozotaskscheduler-powershell-module-unit-tests-and-fixes-plan-1.md`.
