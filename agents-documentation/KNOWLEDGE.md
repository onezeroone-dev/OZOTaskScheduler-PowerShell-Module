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
  workstation has 6.2.0) and exits with the failed-test count. Add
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
`plans/`). The user-facing ones are described under *Known issues* on the
relevant `Documentation/` pages until they're fixed. Each fix commit on
branch `pshelly/unit-tests-and-fixes` adds a unit test that failed before
the fix.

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
| 9 | AtLogon-only principal unverified | Verified and documented (commit 13); whether to set a principal is still the human's decision |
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
- **AtLogon-only tasks (bug 9).** Registered without `-User`, so Task
  Scheduler uses the registering account: in the lab on 2026-12-03, as
  `CONTOSO\Administrator` from an elevated session, the task got
  `Principal.UserId` = Administrator (SID ...-500), `LogonType`
  `InteractiveToken` ("Run only when user is logged on"), `RunLevel`
  `Limited`, and a `LogonTrigger` with no `UserId` (any user's logon).
  **Verified**. Consequence: it fires at any user's logon but runs as the
  registering admin, only while that admin is logged on, not as the user who
  logged on. **Inferred** (no second-user logon was tested). Setting an
  explicit principal (for example `GroupId` BUILTIN\Users, `LogonType`
  Interactive) is an open decision for the human.
- Tasks created from JSON with a `Scheduled`, `Once` or `AtReboot` trigger
  run as `SYSTEM`, and every task gets
  `StartWhenAvailable`. **Verified** by Commela from the code.
