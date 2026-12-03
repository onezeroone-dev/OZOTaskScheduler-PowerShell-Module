# OZOTaskScheduler PowerShell Module Change Log
|Date|Version|Comment|
|----|-------|-------|
|Unreleased|-|Fixed: task names are now matched literally. Before, a name was treated as a wildcard pattern and matched tasks in every Task Scheduler folder, so `Remove-OZOScheduledTask -TaskName "*"` could remove every task on the computer. A name that exists in more than one folder is now refused with a logged error.|
|Unreleased|-|Fixed: `Set-OZOScheduledTask` now replaces the task in place, in its own Task Scheduler folder. Before, it removed the task first, so a definition that then failed to register left no task, and a task in a subfolder was recreated in the root folder.|
|Unreleased|-|Fixed: `Disable-`, `Enable-`, `Export-` and `Remove-OZOScheduledTask` no longer act on a task that doesn't exist: `-PassThru` returns nothing, Export writes no file, and Remove doesn't prompt.|
|Unreleased|-|Fixed: `Export-OZOScheduledTask -WhatIf` now describes the operation as "Export scheduled task".|
|Unreleased|-|Fixed: validation no longer stops with a terminating error when `Script` and `Directory` are both empty, or when a `Settings` block has no `Compatibility` key (it now defaults to `Win8`, as documented).|
|Unreleased|-|Fixed: the `Script` path is now literal, so a path that contains `[` or `]` works; a folder is rejected as the script; and a relative path is registered as the full path. `-JsonFile` paths are also literal.|
|Unreleased|-|Fixed: the strings "true" and "false" are now read correctly for `Disabled`, `AtLogon`, `AtReboot`, `Once` and `Scheduled`; before, "false" was read as true.|
|Unreleased|-|Fixed: a definition that combines `AtLogon` with `AtReboot` now gets its startup trigger. Before, the startup trigger was dropped, so a definition with only those two triggers created no task. The logon trigger is still not created when other triggers are set, as documented.|
|Unreleased|-|Fixed: `Get-OZOScheduledTask` and `Export-OZOScheduledTask` now write weekly start times in the invariant culture. Before, an 8 PM start time was read back as 8 AM on Windows PowerShell 5.1 with a culture such as de-DE, and couldn't be read back at all in a culture such as ja-JP.|
|Unreleased|-|Fixed: a definition whose `OnceDateTime` has passed is now accepted when it also has a weekly or startup trigger; the one-time trigger is skipped with a warning. Before, the whole definition failed validation, so a task exported after its one-time trigger ran couldn't be set again.|
|Unreleased|-|Fixed: in Windows PowerShell 5.1, a task with exactly one weekly schedule was exported as `{"value":[...],"Count":1}`, which couldn't be imported again.|
|Unreleased|-|Fixed: `Get-OZOScheduledTask` now reads Task Scheduler once instead of three times, and `New-` and `Set-OZOScheduledTask` validate a definition once, so validation warnings are no longer logged twice.|
|Unreleased|-|Fixed: `Export-OZOScheduledTask` no longer reports success when the file can't be written, for example because the folder doesn't exist. The verbose message now reports the failure and the error is also logged through OZOLogger. The write error is still an ordinary PowerShell error, now written once and controlled by `-ErrorAction`.|
|Unreleased|-|Added: every function writes a verbose message when it makes no change or Task Scheduler reports a failure; use `-Verbose` to see them. Output and error behaviour are otherwise unchanged.|
|Unreleased|-|Changed: `Export-OZOScheduledTask` now writes UTF-8 with a byte order mark in both editions; Windows PowerShell 5.1 used to write UTF-16.|
|Unreleased|-|Changed: the module no longer lists the unused `OZO` module in `RequiredModules`; it still requires `OZOLogger`.|
|Unreleased|-|Changed: the PowerShell action argument no longer has a double space before `-File`.|
|Unreleased|-|Documented which account a task with only an `AtLogon` trigger runs as.|
|Unreleased|-|Tests: added a Pester unit test suite (`Tests\Invoke-UnitTests.ps1`) that runs without elevation in PowerShell 7 and Windows PowerShell 5.1, and PSScriptAnalyzer settings. The integration test no longer prompts, and expects `DeleteExpiredTaskAfter` = `PT0S` to leave the setting empty.|
|Unreleased|-|Code style tidied (keyword casing, trailing whitespace, variable names).|
|Unreleased|-|Documentation and help only; no change in behaviour. Rewrote the function and class pages in the Microsoft Learn reference style, moved the JSON definition reference to a new about_OZOTaskDefinition page, and made the README a landing page with prerequisites and test instructions. Corrected the documented Settings defaults, the StartTime format and several inaccurate class descriptions, and listed known issues. Rewrote the comment-based help (synopsis, description, parameters including WhatIf and Confirm, examples, inputs and outputs) and the HelpMessage strings, corrected and completed the code comments, and fixed the repository URLs in the help and the module manifest.|
|2026-Sep-18|1.0.1|Documentation updates.|
|2026-Sep-17|1.0.0|Initial release.|
