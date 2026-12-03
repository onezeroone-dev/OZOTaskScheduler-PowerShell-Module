# Knowledge

Labels: **Verified** (observed or tested, with evidence) | **Inferred**
(reasoned, not tested) | **Hypothesis** (to be tested)

## Environment and commands

- **Integration test:** `.\ozotaskscheduler-test.ps1` from the repo root, in
  an elevated Windows PowerShell 5.1 session with the `OZO` and `OZOLogger`
  modules installed. It imports the module from the repo's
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
- **Running the test unattended:** `Remove-OZOScheduledTask` has
  `ConfirmImpact="High"`, so the test prompts. Use a runner script that sets
  `$global:ConfirmPreference = 'None'` first, and start it in a child
  process. **Verified** (2026-12-03).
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

## Pre-existing test failure

`ozotaskscheduler-test.ps1` stops at line 119 with
`New-OZOScheduledTask did not apply Settings.DeleteExpiredTaskAfter.`

- It fails the same way on version 1.0.1 and on the docs branch, so the
  docs pass didn't cause it. **Verified** (2026-12-03, OZO AD lab client,
  Windows PowerShell 5.1).
- The test expects the registered task's `Settings.DeleteExpiredTaskAfter`
  to be `"PT0S"`. The code (`GetSettingsParameters`, around the "not zero
  (PT0S)" check) deliberately skips the setting when the value is `PT0S`,
  so Task Scheduler leaves it empty. **Inferred** from the code; the test
  and the code disagree on which is intended.
- The test's cleanup still worked; no test tasks were left behind.
  **Verified**.

## Known code bugs (for Pshelly)

Found by Commela on 2026-12-03 while documenting; none fixed. Line numbers
refer to version 1.0.1
(`git show 5c175d4:OZOTaskScheduler/OZOTaskScheduler.psm1`); comments
have moved since. Each is **Inferred** from reading the code unless noted.
The user-facing ones are described under *Known issues* on the relevant
`Documentation/` pages; remove those notes when fixing.

1. **AtLogon + AtReboot loses the boot trigger** (`AddTask`, ~602). The
   boot trigger is only added when AtLogon is false, but the first trigger
   branch already ignores AtLogon. A definition with only AtReboot and
   AtLogon ends with no triggers. The warning (~210) says "AtLogon will be
   ignored", which is also wrong.
2. **`Get-OZOScheduledTask` never returns `$null`** (~932), so the
   `$null -ne` checks in Disable, Enable, Export and Remove are always
   true. Exporting a missing task writes a JSON file of nulls.
3. **Export's `ShouldProcess` action says "Remove scheduled task"** (~886),
   so `-WhatIf` reports the wrong operation.
4. **Silent no-ops and no error stream.** New does nothing if the task
   exists (~964), Set does nothing if it doesn't (~1038), and neither logs.
   All failures go only to OZOLogger, so `$?`, `-ErrorAction` and
   try/catch don't see them.
5. **`UpdateTask` isn't atomic** (~697-704): it removes the task first, so
   a failed `AddTask` leaves no task.
6. **`GetExistingTask` logs `$_` outside a Catch** (~414), so the message
   is empty; it also calls `Get-ScheduledTask` twice (~270, ~272).
7. **`Validates` may throw** (~247-249) when Script and Directory are both
   empty: `Split-Path -Path ""` throws instead of logging.
8. **The test prompts** at each `Remove-OZOScheduledTask` call (lines 104,
   166, 172, 193, 209), so it can't run unattended without the
   `ConfirmPreference` workaround above. **Verified** (2026-12-03).
9. **AtLogon-only principal unverified** (~619-624): registered without
   `-User`; which account it runs as hasn't been checked. Test in the lab.
10. **OnceDateTime round-trip breaks after the date passes**: validation
    rejects past dates (~36), so an exported Once task can't be fed back to
    `Set-OZOScheduledTask`.
11. **Code-style nits:** mixed `Return`/`return`, `CmdLetBinding`
    capitalisation, trailing whitespace (~138), camelCase locals in
    `AddTask` (~543-545). `OZO` is in `RequiredModules` but appears unused.

When fixing bugs 2 and 4, the "makes no change" wording in the Disable,
Enable, Export, Get, New and Set help and docs pages must change too.

## Architecture and key facts

- Public functions: Disable-, Enable-, Export-, Get-, New-, Remove- and
  Set-OZOScheduledTask. Classes: `OZOTask` (returned by Get and by
  `-PassThru`), `OZOSchedule`, `OZOOnceDateTime`, and the internal
  `OZOJsonTask`. **Verified**.
- When `Settings` is omitted entirely, the module applies its own defaults;
  when one key is omitted, Task Scheduler's default applies. The two
  differ. See `Documentation/about_OZOTaskDefinition.md`. **Verified** by
  Commela from the code.
- Tasks created from JSON always run as `SYSTEM` and always get
  `StartWhenAvailable`. **Verified** by Commela from the code.
