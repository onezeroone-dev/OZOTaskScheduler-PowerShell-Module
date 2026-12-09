# OZOTaskScheduler

OZOTaskScheduler is a PowerShell module for managing Windows Task Scheduler tasks. Its functions create, update, enable, disable, export and remove tasks from simple JSON definitions, so a task can be kept in version control and deployed the same way on every computer. It's aimed at Windows administrators who schedule PowerShell or batch scripts.

## Prerequisites

- Windows, with the built-in ScheduledTasks module.
- Windows PowerShell 5.1 or PowerShell 7. The unit tests are run in Windows PowerShell 5.1 and PowerShell 7.6, and the integration test in Windows PowerShell 5.1 and PowerShell 7.7. Whichever edition creates a task, the task runs `.ps1` scripts with Windows PowerShell (`powershell.exe`).
- An elevated (Administrator) session. The module declares `#Requires -RunAsAdministrator`, so `Import-Module` fails in a session that isn't elevated.
- The [OZOLogger](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module) module. `Install-Module` installs it automatically.

## Installation

The module is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). In an elevated PowerShell session, run:

```powershell
Install-Module -Name OZOTaskScheduler
Import-Module -Name OZOTaskScheduler
```

## Getting started

Save the example definition [OZOTaskScheduler-ScheduledTask-Example.json](Documentation/OZOTaskScheduler-ScheduledTask-Example.json) and the script it runs, [OZOTaskScheduler-ScheduledTask-Example.ps1](Documentation/OZOTaskScheduler-ScheduledTask-Example.ps1), to `C:\Temp`, then create the task:

```powershell
New-OZOScheduledTask -JsonFile "C:\Temp\OZOTaskScheduler-ScheduledTask-Example.json"
```

The example definition creates the task disabled. To turn it on, run `Enable-OZOScheduledTask -TaskName "Example Scheduled Task"`.

[about_OZOTaskDefinition](Documentation/about_OZOTaskDefinition.md) describes every key in a task definition, its allowed values and its defaults.

## Functions

| Function | Description |
|----------|-------------|
| [Disable-OZOScheduledTask](Documentation/Disable-OZOScheduledTask.md) | Disables a scheduled task. |
| [Enable-OZOScheduledTask](Documentation/Enable-OZOScheduledTask.md) | Enables a scheduled task. |
| [Export-OZOScheduledTask](Documentation/Export-OZOScheduledTask.md) | Exports a scheduled task to a JSON definition file. |
| [Get-OZOScheduledTask](Documentation/Get-OZOScheduledTask.md) | Gets an object that represents a scheduled task. |
| [New-OZOScheduledTask](Documentation/New-OZOScheduledTask.md) | Creates a scheduled task from a JSON definition. |
| [Remove-OZOScheduledTask](Documentation/Remove-OZOScheduledTask.md) | Disables and removes a scheduled task. |
| [Set-OZOScheduledTask](Documentation/Set-OZOScheduledTask.md) | Replaces a scheduled task with a new JSON definition. |

## Classes

`Get-OZOScheduledTask` and the `PassThru` parameter return these objects. To create them directly, load the module with `using module OZOTaskScheduler`.

| Class | Description |
|-------|-------------|
| [OZOTask](Documentation/OZOTask.md) | Represents a Windows scheduled task and manages its lifecycle. |
| [OZOSchedule](Documentation/OZOSchedule.md) | Represents one weekly trigger of a scheduled task. |
| [OZOOnceDateTime](Documentation/OZOOnceDateTime.md) | Represents the one-time trigger of a scheduled task. |
| [OZOJsonTask](Documentation/OZOJsonTask.md) | Reads a JSON task definition and builds an `OZOTask` from it. Used internally by `New-OZOScheduledTask` and `Set-OZOScheduledTask`. |

## Logging

The functions write errors and warnings through [OZOLogger](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module). When the One Zero One event provider is available, messages go there; otherwise they're written to the *Microsoft-Windows-PowerShell* provider as *Information* events with event ID 4100.

In a user-interactive session (when `[Environment]::UserInteractive` is true, as in a console window), OZOLogger also writes each error with `Write-Error` and each warning with `Write-Warning`. They come from OZOLogger rather than from the OZOTaskScheduler function, so `-ErrorAction`, `-ErrorVariable` and `try`/`catch` on the function don't act on them; redirection such as `2>$null` does hide them. If `$ErrorActionPreference` is set to `Stop` in the global scope, an OZOLogger error stops the function at that point.

To see why a function made no change or failed, use the `Verbose` common parameter. Every function writes a verbose message when it makes no change (for example, because the task doesn't exist, already exists, exists in more than one folder or failed validation) and when Task Scheduler reports a failure. The functions that change a task also write one when they succeed:

```powershell
New-OZOScheduledTask -JsonFile "C:\Temp\OZOTaskScheduler-ScheduledTask-Example.json" -Verbose
```

## Running the tests

The repository has two sets of tests: a unit test suite that runs anywhere, and an integration test that runs only on a test computer.

### Unit tests

The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. They replace Task Scheduler and OZOLogger with test doubles, so they don't need an elevated session, don't need the OZOLogger module, and don't change anything on the computer. From the repository root, run them in both PowerShell 7 and Windows PowerShell 5.1:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The script imports Pester explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, and exits with the number of failed tests. Add `-Output Detailed` to list every test. To install Pester, run `Install-Module -Name Pester -Scope CurrentUser -SkipPublisherCheck`.

To check the code with [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview), run:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

### Integration test

The integration test, `ozotaskscheduler-test.ps1`, creates, changes and removes **real scheduled tasks** on the computer it runs on, so run it on a test computer or virtual machine. From the repository root, in an elevated session with the OZOLogger module installed, run:

```powershell
.\ozotaskscheduler-test.ps1
```

The test:

- imports the module from the repository's `OZOTaskScheduler` folder, not from an installed copy
- copies the example scripts and its test definitions to `%SYSTEMDRIVE%\Temp`, where they're left afterwards
- creates tasks whose names start with `OZOTaskScheduler Integration`, and removes them when it finishes or fails
- prints `OZOTaskScheduler integration tests passed.` on success, or stops with the message of the first check that failed

The test calls `Remove-OZOScheduledTask` with `-Confirm:$false`, so it runs without prompting.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

Copyright (C) 2026 Andy Lievertz.

This module is free software, released under the [GNU General Public License, version 2 only (GPL-2.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 11 and 12 of the licence.

## Security

To report a security problem, see [SECURITY.md](SECURITY.md).

## Acknowledgements

Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who supports the growth of my PowerShell skillset and enables me to contribute portions of my work product to the PowerShell community. Thanks also to GitHub Copilot (Claude Sonnet 5), which assisted with this module by pairing on design reviews, the `Once`/`Settings` feature work, `GetExistingTask()`, and the integration test suite.
