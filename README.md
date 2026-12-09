# OZOTaskScheduler

OZOTaskScheduler is a PowerShell module for managing Windows Task Scheduler tasks. Its functions create, update, enable, disable, export and remove tasks from simple JSON definitions, so a task can be kept in version control and deployed the same way on every computer. It's aimed at Windows administrators who schedule PowerShell or batch scripts.

- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Getting started](#getting-started)
- [Functions](#functions)
- [Classes](#classes)
- [Logging](#logging)
- [Running the tests](#running-the-tests)
- [Changelog](#changelog)
- [License](#license)
- [Trademarks](#trademarks)
- [Security](#security)
- [Acknowledgements](#acknowledgements)

## Prerequisites

- Windows, with the built-in ScheduledTasks module.
- Windows PowerShell 5.1 or PowerShell 7. The unit tests are run in Windows PowerShell 5.1 and PowerShell 7.6, and the integration test in Windows PowerShell 5.1 and PowerShell 7.7. Whichever edition creates a task, the task runs `.ps1` scripts with Windows PowerShell (`powershell.exe`).
- An elevated (Administrator) session. The module declares `#Requires -RunAsAdministrator`, so `Import-Module` fails in a session that isn't elevated.
- The [OZOLogger](https://www.powershellgallery.com/packages/OZOLogger) module, version 1.2.1 or later. `Install-Module` installs it with OZOTaskScheduler. If you copy the module by hand instead, install OZOLogger first: `Import-Module OZOTaskScheduler` fails without it.

## Installation

The module is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). In an elevated PowerShell session, run:

```powershell
Install-Module -Name OZOTaskScheduler
Import-Module -Name OZOTaskScheduler
```

Version 1.1.1 requires OZOLogger 1.2.1 or later, which is signed with a newer code-signing certificate than OZOLogger 1.1.0 and earlier. If an older OZOLogger is installed, update it first by following [Verified upgrade across the code-signing certificate change](Documentation/Verified-Upgrade.md). The [upgrading notes in the change log](CHANGELOG.md#upgrading-to-version-111) explain why.

## Getting started

Save the example definition [OZOTaskScheduler-ScheduledTask-Example.json](Documentation/OZOTaskScheduler-ScheduledTask-Example.json) and the script it runs, [OZOTaskScheduler-ScheduledTask-Example.ps1](Documentation/OZOTaskScheduler-ScheduledTask-Example.ps1), to `C:\Program Files\Example\Scripts`, then create the task. Create the folder in an elevated session, using your organisation's name in place of `Example`; only administrators should be able to change it (see [Security](#security)).

```powershell
New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json"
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

Log messages can include task names, script and export file paths, schedule times and error text from Task Scheduler; they don't include a task's parameters or the account it runs as. Paths often contain user names, such as `C:\Users\<name>\...`, so these events can contain personal data. They can be read by anyone who can read the event log; see [What not to log](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/blob/main/README.md#what-not-to-log) in the OZOLogger documentation for who that is, and check that your organisation's retention and privacy rules cover them.

In a user-interactive session (when `[Environment]::UserInteractive` is true, as in a console window), OZOLogger also writes each error with `Write-Error` and each warning with `Write-Warning`. They come from OZOLogger rather than from the OZOTaskScheduler function, so `-ErrorAction`, `-ErrorVariable` and `try`/`catch` on the function don't act on them; redirection such as `2>$null` does hide them. If `$ErrorActionPreference` is set to `Stop` in the global scope, an OZOLogger error stops the function at that point.

To see why a function made no change or failed, use the `Verbose` common parameter. Every function writes a verbose message when it makes no change (for example, because the task doesn't exist, already exists, exists in more than one folder or failed validation) and when Task Scheduler reports a failure. The functions that change a task also write one when they succeed:

```powershell
New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json" -Verbose
```

## Running the tests

The repository has two sets of tests: a unit test suite that runs anywhere, and an integration test that runs only on a test computer.

### Unit tests

The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. They replace Task Scheduler and OZOLogger with test doubles, so they don't need an elevated session, don't need the OZOLogger module, and don't change anything on the computer. From the repository root, run them in both PowerShell 7 and Windows PowerShell 5.1:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The script imports Pester explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, and exits with 0 only when the whole run passed; otherwise it exits with the number of failed tests, test files and blocks (at least 1), so a test file that fails to load also fails the run. It warns about each skipped test, and refuses to run in an elevated session. Add `-Output Detailed` to list every test. To install Pester, run `Install-Module -Name Pester -Scope CurrentUser -Force -SkipPublisherCheck`; `-Force` is needed beside the Pester 3.4.0 that comes with Windows.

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

## Trademarks

Microsoft, Windows and PowerShell are trademarks of the Microsoft group of companies. GitHub and GitHub Copilot are trademarks of GitHub, Inc. Claude and Claude Code are trademarks of Anthropic. This project isn't affiliated with, sponsored by or endorsed by any of these organisations; their names are used only to identify the software that the module works with or was built with.

## Security

To report a security problem, see [SECURITY.md](SECURITY.md).

Most tasks run as the SYSTEM account, and a task with only an `AtLogon` trigger runs as every user who logs on. Make sure that only Administrators, SYSTEM and TrustedInstaller can change the task's script, the folders above it, its working directory and its JSON definition file, including an exported one. `Set-OZOScheduledTask` and `Remove-OZOScheduledTask` match a task name in any Task Scheduler folder, including `\Microsoft\Windows\`. For details, see [Securing the files a task uses](Documentation/about_OZOTaskDefinition.md#securing-the-files-a-task-uses).

## Acknowledgements

Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who supports the growth of my PowerShell skillset and enables me to contribute portions of my work product to the PowerShell community. Thanks also to GitHub Copilot (Claude Sonnet 5), which assisted with this module by pairing on design reviews, the `Once`/`Settings` feature work, `GetExistingTask()`, and the integration test suite.

The maintainer wrote versions 1.0.0 and 1.0.1, with GitHub Copilot's help as described above.

Version 1.1.0 of this module, including its code changes, tests and documentation, was developed with Claude (Anthropic) through Claude Code, working as a consultant alongside the agents Pshelly (PowerShell code and tests) and Commela (comments and documentation). Version 1.1.1 was developed the same way, with Pshelly, Commela, Contesta (test audit), Lawra (licensing and privacy review) and PaulBlart (security review). The consultant and the agents are Claude, run with different instructions. The maintainer directed and reviewed all of this work and remains responsible for it.
