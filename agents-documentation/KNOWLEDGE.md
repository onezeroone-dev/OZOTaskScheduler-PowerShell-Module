# Knowledge

Labels: **Verified** (observed or tested, with evidence) | **Inferred**
(reasoned, not tested) | **Hypothesis** (to be tested)

## Environment and commands

- **Integration test:** `.\ozotaskscheduler-test.ps1` from the repo root, in
  an elevated Windows PowerShell 5.1 session with the `OZOLogger`
  module installed. It imports the module from the repo's
  `OZOTaskScheduler` folder, creates and removes real tasks named
  `OZOTaskScheduler Integration*`, and leaves staged files in
  `%SYSTEMDRIVE%\Temp`. Run it on a test machine, not the host. **Verified**
  (2026-12-03).
- **Unit tests:** from the repo root, unelevated, in both editions:
  `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`.
  The runner imports Pester 5.5+ explicitly (5.1 ships Pester 3.4; the
  workstation has 6.2.0). It exits 0 only when the whole run passed, otherwise with
  max(1, failed tests + failed containers + failed blocks), so a test file that
  fails to load fails the run (Contesta's M46, 2026-12-09); it warns about each
  skipped test and refuses an elevated session (the OZO Lab runner model). Add
  `-Output Detailed` for every test name. **Verified** (2026-12-03, Pshelly).
- **How the unit tests load the module:**
  `Tests/Support/Import-OZOTaskSchedulerUnderTest.ps1` strips only the
  `#Requires -RunAsAdministrator` line and imports the text as a dynamic
  module named `OZOTaskScheduler`, so `Mock -ModuleName OZOTaskScheduler`
  reaches commands called from class methods. `Module.Tests.ps1` guards that
  the `#Requires` line is still in the file. **Verified**.
- **Pitfall: import the module once per session.** In Windows PowerShell 5.1,
  methods of a class defined by a re-imported module stay bound to the
  first import, so mocks on the second import never reach them, and the
  real Task Scheduler and OZOLogger commands run. (It happened once on
  2026-12-03: real `Register-ScheduledTask` was refused because the session
  wasn't elevated, and the real OZOLogger wrote event 4100 entries. No task
  was created.) The import helper now loads the module only once, and
  `Add-OZOTestMock` runs a canary that throws if the class methods don't see
  the mocks. **Verified**.
- **Test doubles:** `Tests/Support/OZOTestDoubles.ps1` holds a fake
  OZOLogger and an in-memory fake Task Scheduler (`$script:OZOTestTasks`).
  Only Get-, Register-, Unregister-, Enable- and Disable-ScheduledTask are
  mocked; the `New-ScheduledTask*` builders run for real, because they only
  build CimInstance objects and work unelevated. Like the real command, the
  fake `Get-ScheduledTask` treats `TaskName` as a wildcard and searches every
  folder. **Verified**.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings
  .\PSScriptAnalyzerSettings.psd1` (Error and Warning). PSScriptAnalyzer
  barely inspects class method bodies, so the unit suite matters more.
- **Running the integration test unattended:** since bug 8 was fixed, the
  test passes `-Confirm:$false` to `Remove-OZOScheduledTask` and doesn't
  prompt. Still start it in a child process (see the lab file). **Verified**
  (2026-12-03).
- **Pitfall: a single CimInstance has no `.Count` in Windows PowerShell
  5.1.** `($Task.Triggers | Where-Object {...}).Count` is `$null` when
  exactly one trigger matches, so wrap such results in `@()`. The
  integration test's AtReboot check failed this way on 2026-12-03 although
  the boot trigger was registered. **Verified** in the lab.
- **Which tests to run where** (follows the global testing rules in
  `~/Git/Orchestrator/claude/CLAUDE.md`, decided 2026-12-03):
  - Documentation-only changes (comments, help, HelpMessage strings, `.md`
    files): no test run. Check that the .psm1 parses and links resolve, and
    say in the handoff that tests weren't run.
  - The Pester unit suite (`Tests/`): run it on the local workstation, in
    both pwsh 7 and powershell 5.1. It must not need elevation or the lab.
  - The integration test: run it in the lab, not on the workstation,
    because it creates real scheduled tasks and needs elevation.
- **Where to run the integration test:** the OZO AD lab Windows 11 client (OZO and OZOLogger
  are installed there). The full procedure is in
  `~/Git/Orchestrator/claude/labs/ozo-ad-lab.md`: copy `OZOTaskScheduler/`,
  `Documentation/` and `ozotaskscheduler-test.ps1` into the VM with
  PowerShell Direct, then run
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File <runner.ps1>`.
  **Verified** (2026-12-03).
- **Checking help without elevation:** `#Requires -RunAsAdministrator`
  blocks `Import-Module` unelevated. To check `Get-Help`, parse the .psm1
  with `[System.Management.Automation.Language.Parser]::ParseFile` and
  define only the function ASTs. **Verified** (2026-12-03, Commela).
- **Encodings:** `OZOTaskScheduler.psd1` is UTF-16 LE with a BOM; the other
  text files are ASCII with CRLF line endings. Keep them that way.
  **Verified** (2026-12-03).

## Code bugs: status

Bugs 1-11 were found by Commela on 2026-12-03 while documenting (line
numbers refer to version 1.0.1,
`git show 5c175d4:OZOTaskScheduler/OZOTaskScheduler.psm1`). C1, I1-I7 and
N1-N6 were found by Pshelly in the review on 2026-12-03 (see the plan in
`plans/`). "Commit N" in the table means step N of that plan. All are fixed
or settled on branch `pshelly/unit-tests-and-fixes`, so no *Known issues*
notes remain in `Documentation/`. Each fix has a regression test in
`Tests/Unit/Regression.Tests.ps1` (one `Describe` per item).

The integration test's PT0S failure (line 119) was the test's fault, not
the code's: Task Scheduler reads `DeleteExpiredTaskAfter` = `PT0S` as
"delete immediately" and an empty value as "never delete", and the module
deliberately leaves it empty for `PT0S`. The test now asserts an empty
value. **Verified** against Microsoft Learn (TaskSettings.DeleteExpiredTaskAfter).

| Item | Summary | Status |
|---|---|---|
| 1 | AtLogon + AtReboot loses the boot trigger | Fixed (commit 6) |
| 2 | Disable, Enable, Export and Remove act on a missing task | Fixed (commit 4) |
| 3 | Export's `-WhatIf` says "Remove scheduled task" | Fixed (commit 4) |
| 4 | Silent no-ops; failures invisible to the caller | Fixed (commit 11): Write-Verbose only, as decided; real Write-Error waits for 2.0.0 |
| 5 | `UpdateTask` removes the task before registering | Fixed (commit 8) |
| 6 | `GetExistingTask` logs `$_` outside a Catch; repeated Get calls | Fixed (commit 9) |
| 7 | `Validates` throws when Script and Directory are empty | Fixed (commit 5) |
| 8 | Integration test prompts at Remove | Fixed (commit 2) |
| 9 | AtLogon-only principal, and a second user's run | Fixed: explicit Users-group principal (`S-1-5-32-545`, `Limited`) in `fc3c4de`; `MultipleInstances` = `Parallel` for AtLogon-only tasks unless `Settings` sets it in `f628903` (bug 9b). Both approved by the human and verified in the lab with real logons by non-admin users, including two concurrent sessions |
| 10 | Past OnceDateTime blocks Set | Fixed (commit 12): warn and skip, as decided; still rejected when Once is the only weekly/one-time/startup trigger |
| 11 | Style nits; unused `OZO` in RequiredModules | Fixed (commit 14): `return` lowercase, `CmdletBinding`, no trailing whitespace, PascalCase locals, single space in the action argument (N3), `OZO` removed |
| C1 | `TaskName` is a wildcard and matches every folder (Critical) | Fixed (commit 3) |
| I1 | A `Settings` block without `Compatibility` throws | Fixed (commit 5) |
| I2 | Weekly `StartTime` read back in the current culture (5.1 de-DE: 8 PM becomes 8 AM) | Fixed (commit 7) |
| I3 | Script path treated as a wildcard; a folder accepted as a script | Fixed (commit 5; also N5, relative paths) |
| I4 | JSON string `"false"` becomes `$true` | Fixed (commit 5) |
| I5 | Export encoding differs by edition; implicit JSON depth | Fixed (commit 10) |
| I6 | `Validates()` runs twice, so warnings are logged twice | Fixed (commit 9) |
| I7 | 5.1: Export writes a single schedule as `{"value":[...],"Count":1}` | Fixed (commit 10) |

### Open code issues (found by Commela, 2026-12-03; D1 fixed)

- **D1: Export reports success after a failed write. Fixed** (Pshelly,
  2026-12-03, commit "save commit: D1 ..."). The write now happens in the
  hidden `OZOTask.WriteJsonFile()`, which returns the error record instead
  of throwing; Export then writes the failure verbose message, logs an
  OZOLogger error and re-emits the original record with
  `WriteError`, so `-ErrorAction Stop` still throws the same
  `MethodInvocationException`. Catching in the class method keeps the
  error to one `-ErrorVariable` entry (a `try`/`catch` in the function
  itself records it twice). Before the fix, the write error was a
  statement-terminating method error, so `-ErrorAction SilentlyContinue`
  didn't contain it when the caller's scope had
  `ErrorActionPreference` Stop (as in Pester). **Verified** (unit tests,
  pwsh 7 and 5.1).
- **D2: a global `$ErrorActionPreference = 'Stop'` breaks the methods.**
  OZOLogger's `Write-Error` then becomes terminating, so the first logged
  error aborts `Validates()` or a `Catch` block part-way through.
  **Inferred** from Commela's OZOLogger tests; the README Logging section
  mentions it. Belongs to a 2.0.0 logging redesign.
- **D3: a not-found or ambiguous name logs two errors.** `GetExistingTask()`
  logs its own error after `ResolveTask()` has already logged one. Minor.
  **Inferred** from the code.

### How OZOLogger errors behave (OZOLogger 1.1.0)

OZOLogger calls `Write-Error` and `Write-Warning` only when
`[Environment]::UserInteractive` is true, which includes a non-interactive
`pwsh -File` run from a console. The caller's `-ErrorAction`,
`-ErrorVariable` and `try`/`catch` with `-ErrorAction Stop` don't see these
errors; `2>$null` hides them; a global `$ErrorActionPreference = 'Stop'`
makes them terminating. Services and SYSTEM tasks get only the event log.
**Verified** (Commela, pwsh 7 and 5.1, 2026-12-03).

Refined for scripts (Commela, OZO-PowerShell-Script-Template, pwsh 7 and
5.1, 2026-12-05): a script started with `pwsh -File <script> -ErrorAction
Stop` (or `powershell.exe -File`) stops at the first OZOLogger error and
exits 1. Run in-session as `& <script> -ErrorAction Stop`, it does **not**
stop: both errors are written, the script finishes, and `$LASTEXITCODE` is
1. A caller's `$ErrorActionPreference = 'Stop'` makes the first error
terminating, and the caller can catch it. **Verified**.

### Licence and manifest findings (Lawra, 2026-12-05)

Found while reviewing OZO-PowerShell-Script-Template; not yet fixed. Fix
them at the next touch, following "Copyright notices" in the global
`CLAUDE.md` (GPL-2.0-only, a copyright line, a README License section).

- `OZOTaskScheduler/OZOTaskScheduler.psd1:19` says "GNU Public License";
  it should be "GNU General Public License, version 2 only (GPL-2.0-only)",
  and there's no copyright line. **Verified** (reading).
- `OZOTaskScheduler.psd1:15`: `Author` names "GitHub Copilot (Claude Sonnet
  5)" beside the human. Lawra suggests keeping `Author` human and crediting
  AI help only in the README Acknowledgements, since US copyright doesn't
  recognise AI authorship. Not urgent; the human decides. **Verified**
  (reading).

## Architecture and key facts

- Public functions: Disable-, Enable-, Export-, Get-, New-, Remove- and
  Set-OZOScheduledTask. Classes: `OZOTask` (returned by Get and by
  `-PassThru`), `OZOSchedule`, `OZOOnceDateTime`, and the internal
  `OZOJsonTask`. **Verified**.
- When `Settings` is omitted entirely, the module applies its own defaults;
  when one key is omitted, Task Scheduler's default applies. The two
  differ. See `Documentation/about_OZOTaskDefinition.md`. **Verified** by
  Commela from the code.
- **`Set-OZOScheduledTask` replaces in place (since commit 8).** It calls
  `Register-ScheduledTask -Force` with the task's own `TaskPath`, and never
  unregisters. In the lab on 2026-12-03, a task's `LastRunTime` and
  `LastTaskResult` (Get-ScheduledTaskInfo) and a custom ACE added to its
  security descriptor (via the Schedule.Service COM object) were all
  unchanged after `Set`. **Verified** (OZO AD lab client, 5.1).
- **AtLogon-only tasks (bug 9, fixed).** Registered with
  `New-ScheduledTaskPrincipal -GroupId "S-1-5-32-545" -RunLevel Limited` (the
  Users group by SID, so it works in any Windows language). In the lab on
  2026-12-03: the task XML holds `<GroupId>S-1-5-32-545</GroupId>`, and
  `Get-ScheduledTask` shows `LogonType` Group, `RunLevel` Limited and no
  `UserId`. When the non-admin `CONTOSO\gkaplan` logged on at the console,
  Task Scheduler logged "launched ... due to user CONTOSO\gkaplan logon" and
  "started ... for user CONTOSO\gkaplan"; the task's `whoami.exe` wrote
  `contoso\gkaplan` at Medium integrity (S-1-16-8192), with no Administrators
  group, and the result was 0. **Verified** (real interactive logon via
  one-time autologon; Windows PowerShell 5.1). Before the fix, the task ran as
  the registering account (`InteractiveToken`), only while that account was
  logged on. `New-ScheduledTaskPrincipal` shows `GroupId` as the localized
  name ("Users"), so tests compare by translated SID.
- **Two users and an AtLogon-only task (bug 9b, fixed).** Instances are
  counted per task, not per user. In the lab on 2026-12-03, with the module
  default `MultipleInstances` = `IgnoreNew`, gkaplan's run (150 s) started at
  22:56:23; bwalter logged on at 22:56:52 while gkaplan stayed logged on
  (disconnected), and Task Scheduler logged event 322 "did not launch ...
  because instance ... of the same task is already running": bwalter got no
  run. **Verified**. After the fix (`Parallel` unless `Settings` sets
  `MultipleInstances`), the same scenario gave two overlapping instances:
  gkaplan 23:01:38-23:04:16 as `contoso\gkaplan`, bwalter 23:01:51-23:04:24
  as `contoso\bwalter`, two event 119/100 pairs, no 322. **Verified**
  (Windows PowerShell 5.1 on the client). The two concurrent sessions were
  real console logons: autologon as A at boot, then autologon set to B with
  `ForceAutoLogon` = 1 and A's session disconnected with `tsdiscon`, so
  Winlogon logged B on in a new console session (see the lab file).
- Tasks created from JSON with a `Scheduled`, `Once` or `AtReboot` trigger
  run as `SYSTEM`, and every task gets
  `StartWhenAvailable`. **Verified** by Commela from the code.

### Help: possible stray "Parameters" in .NOTES (Commela, 2026-12-07)

Found in OZOLogger: a `# Parameters` comment directly after a help block's
`#>` is appended to `.NOTES` by Get-Help (a known pitfall in
`claude/knowledge/powershell-pitfalls.md`). OZOTaskScheduler's functions
have the same adjacency, so their help probably ends `.NOTES` with a stray
"Parameters". **Inferred**, not checked (the module needs elevation to
import). Fix: a blank line between `#>` and the comment; confirm in an
elevated session during the next pass.
