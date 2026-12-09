# about_OZOTaskDefinition

Module: [OZOTaskScheduler](../README.md)

## Short description

Describes the JSON task definition that `New-OZOScheduledTask` and `Set-OZOScheduledTask` accept and that `Export-OZOScheduledTask` writes.

## Long description

An OZOTaskScheduler task is defined as a JSON object. The object names the task and the script it runs, sets its triggers, and holds its Task Scheduler settings. Pass the definition to `New-OZOScheduledTask` or `Set-OZOScheduledTask` as a file (`-JsonFile`) or as a compressed JSON string (`-JsonString`).

A definition file can be UTF-8, with or without a byte order mark, or UTF-16 with a byte order mark, in both PowerShell 7 and Windows PowerShell 5.1. A file that isn't valid UTF-8 and has no byte order mark is read as `Get-Content` reads it in the running edition: in the ANSI code page in Windows PowerShell 5.1, and as UTF-8 in PowerShell 7.

Before a task is registered, the definition is validated. If validation fails, the reason is logged through OZOLogger and no task is created or changed; with `-Verbose`, the function also says that validation failed. See [Logging](../README.md#logging).

## Example definitions

The following definition creates a task that runs on Monday, Wednesday and Friday at 8:00 AM, once on 31 December 2099, and at every startup. It's also available as [OZOTaskScheduler-ScheduledTask-Example.json](OZOTaskScheduler-ScheduledTask-Example.json).

```json
{
    "Name":"Example Scheduled Task",
    "Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-ScheduledTask-Example.ps1",
    "Parameters":"",
    "Directory":"C:\\Program Files\\Example\\Scripts",
    "Disabled":true,
    "Settings":{
        "AllowDemandStart":true,
        "AllowHardTerminate":true,
        "AllowStartOnRemoteAppSession":true,
        "Compatibility":"Win8",
        "DeleteExpiredTaskAfter":"PT0S",
        "DisallowStartIfOnBatteries":false,
        "DontStopIfGoingOnBatteries":true,
        "ExecutionTimeLimit":"PT0S",
        "Hidden":false,
        "IdleSettings":{
            "StopOnIdleEnd":false,
            "RestartOnIdle":false
        },
        "MultipleInstances":"IgnoreNew",
        "Priority":"Normal",
        "RunOnlyIfNetworkAvailable":false,
        "WakeToRun":false
    },
    "AtLogon":false,
    "AtReboot":true,
    "Once":true,
    "OnceDateTime":{
        "DateTime":"2099-12-31T09:00:00",
        "RandomDelay":0
    },
    "Scheduled":true,
    "Schedules":[
        {
            "WeekDay":"Monday",
            "StartTime":"8:00 AM",
            "RandomDelay":0
        },
        {
            "WeekDay":"Wednesday",
            "StartTime":"8:00 AM",
            "RandomDelay":0
        },
        {
            "WeekDay":"Friday",
            "StartTime":"8:00 AM",
            "RandomDelay":0
        }
    ]
}
```

The following definition creates a task that runs when a user logs on. It's also available as [OZOTaskScheduler-AtLogonTask-Example.json](OZOTaskScheduler-AtLogonTask-Example.json).

```json
{
    "Name":"Example AtLogon Task",
    "Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-AtLogonTask-Example.ps1",
    "Parameters":"",
    "Directory":"C:\\Program Files\\Example\\Scripts",
    "Disabled":true,
    "Settings":{
        "AllowDemandStart":true,
        "AllowHardTerminate":true,
        "AllowStartOnRemoteAppSession":true,
        "Compatibility":"Win8",
        "DeleteExpiredTaskAfter":"PT0S",
        "DisallowStartIfOnBatteries":false,
        "DontStopIfGoingOnBatteries":true,
        "ExecutionTimeLimit":"PT0S",
        "Hidden":false,
        "IdleSettings":{
            "StopOnIdleEnd":false,
            "RestartOnIdle":false
        },
        "MultipleInstances":"Parallel",
        "Priority":"Normal",
        "RunOnlyIfNetworkAvailable":false,
        "WakeToRun":false
    },
    "AtLogon":true,
    "AtReboot":false,
    "Once":false,
    "OnceDateTime":{},
    "Scheduled":false,
    "Schedules":[]
}
```

## Task keys

| Key | Description |
|-----|-------------|
| `Name` | The name of the scheduled task. Required. |
| `Script` | The full path of the script or program to run. Required; the file must exist when the task is created, and must be a file, not a folder. The path is literal, so wildcard characters such as `[` and `]` are ordinary characters. A relative path is replaced with the full path when the task is created. `.ps1` scripts run with `powershell.exe`; all other files run with `cmd.exe`. Both programs are named by their full path in the System32 folder, and `cmd.exe` runs the file as `/Q /S /C ""<Script>" <Parameters>"`, so a path that contains spaces stays whole. See the Notes in [New-OZOScheduledTask](New-OZOScheduledTask.md#notes). |
| `Parameters` | Arguments added after the script path. For a file run with `cmd.exe`, characters such as `&` and `|` in `Parameters` still separate commands, so `Parameters` must come only from the administrator who writes the definition. |
| `Directory` | The working directory of the task. If it's empty or omitted, the folder that contains `Script` is used. |
| `Disabled` | Whether the task is disabled when it's created. Allowed values are `true` and `false`. |
| `Settings` | Task Scheduler settings. See [Settings](#settings). If omitted, the defaults in the "If Settings is omitted" column apply. |
| `Scheduled` | Whether the task runs on the weekly schedules in `Schedules`. Allowed values are `true` and `false`. |
| `Schedules` | The weekly schedules. Required when `Scheduled` is `true`. See [Schedules](#schedules). |
| `Once` | Whether the task runs once, at the date and time in `OnceDateTime`. Allowed values are `true` and `false`. |
| `OnceDateTime` | The one-time trigger. Required when `Once` is `true`; ignored when `Once` is `false`. See [OnceDateTime](#oncedatetime). |
| `AtReboot` | Whether the task runs when the computer starts. Allowed values are `true` and `false`. |
| `AtLogon` | Whether the task runs when a user logs on. Allowed values are `true` and `false`. See [Triggers](#triggers). |

The keys whose allowed values are `true` and `false` also accept the strings `"true"` and `"false"`, in any case. Any other string is read as in earlier versions, with a warning: an empty string as `false`, and any other text, such as `"no"`, as `true`.

## Triggers

At least one of `Scheduled`, `Once`, `AtReboot` and `AtLogon` must be `true`.

- `Scheduled`, `Once` and `AtReboot` can be combined. Tasks with any of these triggers run as the SYSTEM account; see [Securing the files a task uses](#securing-the-files-a-task-uses).
- `AtLogon` is used only when `Scheduled`, `Once` and `AtReboot` are all `false`. When it's combined with any of them, the logon trigger isn't created, the other triggers are, and a warning is logged.
- A task with only an `AtLogon` trigger runs as the user who logs on. It's registered with the built-in Users group as its principal (the well-known SID `S-1-5-32-545`, so it works in every Windows language) and the `Limited` run level, so when a member of Users logs on, the task runs in that user's session, as that user, without elevated privileges. By default every account that can log on, administrators included, is a member of Users. In Task Scheduler the task shows the Users group as the account and "Run only when user is logged on".
- Task Scheduler counts a task's running instances per task, not per user. So that each user who logs on gets their own run, even while the task is still running for another user, the module sets [`MultipleInstances`](#settings) to `Parallel` for a task with only an `AtLogon` trigger, unless `Settings` sets it. If you set `MultipleInstances` to `IgnoreNew` for such a task, a user who logs on while another user's run is still going gets no run, and Task Scheduler logs event 322.
- A task with only an `AtLogon` trigger that was created by an earlier version of the module runs as the account that created it, and only while that account is logged on. `Set-OZOScheduledTask` replaces it with a task registered for the Users group.

Every task is created with Task Scheduler's "Run task as soon as possible after a scheduled start is missed" setting (`StartWhenAvailable`) turned on.

## Securing the files a task uses

A task with a `Scheduled`, `Once` or `AtReboot` trigger runs as the SYSTEM account, so anyone who can change the files it uses can run their own code as SYSTEM. A task with only an `AtLogon` trigger runs in the session of every user who logs on, administrators included, so the same applies to it.

Make sure that only Administrators, SYSTEM and TrustedInstaller can change:

- the `Script`, and every folder above it
- the `Directory`
- the JSON definition file, including a file written by `Export-OZOScheduledTask`

By default, standard users can't change a new folder under `C:\Program Files`, such as `C:\Program Files\Example\Scripts` in the examples (use your organisation's name in place of `Example`). They can create files in folders under `C:\ProgramData` and `C:\Temp`, so don't keep task files there.

`Export-OZOScheduledTask` overwrites an existing `OutFile` in place, so the file keeps the permissions it already has. Check them before you export over an existing file.

`.ps1` scripts run with `-ExecutionPolicy RemoteSigned`. That overrides a stricter execution policy set on the computer or for the user, such as `AllSigned`, but an execution policy set by Group Policy still applies.

`Set-OZOScheduledTask` and `Remove-OZOScheduledTask` find a task by name in any Task Scheduler folder, including Windows' own folders under `\Microsoft\Windows\`. Check the name before you replace or remove a task.

This section is guidance for your own deployment; how you secure these files is up to you.

## Settings

`Settings` is an object that holds Task Scheduler settings. The defaults depend on whether `Settings` is omitted entirely, or present with some keys left out.

| Key | Description | If Settings is omitted | If the key is omitted |
|-----|-------------|------------------------|-----------------------|
| `AllowDemandStart` | Whether the task can be started on demand, by hand or by another program. | `true` | `true` |
| `AllowHardTerminate` | Whether the task can be stopped by ending its process. | `true` | `true` |
| `AllowStartOnRemoteAppSession` | Whether the task can start from a Remote Desktop or RemoteApp session. | `true` | `true` |
| `Compatibility` | The task compatibility level: `At`, `V1`, `Vista`, `Win7` or `Win8`. Any other value is replaced with `Win8`. | `Win8` | `Win8` |
| `DeleteExpiredTaskAfter` | How long after the task expires Task Scheduler deletes it, as an ISO 8601 duration such as `P30D`. `PT0S`, or omitting the key, means the task is never deleted automatically. | Never deleted | Never deleted |
| `DisallowStartIfOnBatteries` | Whether the task is prevented from starting while the computer runs on battery power. | `false` | `true` |
| `DontStopIfGoingOnBatteries` | Whether a running task keeps running when the computer switches to battery power. | `true` | `false` |
| `ExecutionTimeLimit` | The longest the task may run, as an ISO 8601 duration such as `PT72H`. `PT0S` means no limit. | `PT0S` | `PT72H` |
| `Hidden` | Whether the task is hidden in the Task Scheduler window. | `false` | `false` |
| `IdleSettings` | Idle settings. See [IdleSettings](#idlesettings). | See below | See below |
| `MultipleInstances` | What happens when the task is started while it's already running: `IgnoreNew`, `Parallel` or `Queue`. Any other value is ignored with a warning, and the default applies. For a task with only an `AtLogon` trigger, the default is `Parallel`; see [Triggers](#triggers). | `IgnoreNew`, or `Parallel` for an `AtLogon`-only task | `IgnoreNew`, or `Parallel` for an `AtLogon`-only task |
| `Priority` | The process priority, from `0` (highest) to `10` (lowest), or `Normal`, which means `7`. Any other value is replaced with `7` and a warning is logged. | `7` | `7` |
| `RunOnlyIfNetworkAvailable` | Whether the task runs only when a network connection is available. | `false` | `false` |
| `WakeToRun` | Whether the computer wakes from sleep to run the task. | `false` | `false` |

The "If the key is omitted" values are the defaults of `New-ScheduledTaskSettingsSet`, which the module uses to build the settings, except `MultipleInstances` for a task with only an `AtLogon` trigger.

`PT0S` has a different meaning in Task Scheduler itself: there, a `DeleteExpiredTaskAfter` of `PT0S` means "delete the task as soon as it expires", and an empty setting means "never delete it". The module treats `PT0S` as "never" and leaves the setting empty, so a definition can't ask for a task to be deleted the moment it expires; use a short duration such as `PT1M` instead. When the module reads a task back, an empty `DeleteExpiredTaskAfter` is returned as an empty string. For details, see [TaskSettings.DeleteExpiredTaskAfter](https://learn.microsoft.com/windows/win32/taskschd/tasksettings-deleteexpiredtaskafter).

## IdleSettings

`IdleSettings` is an object inside `Settings`.

| Key | Description | If Settings is omitted | If the key is omitted |
|-----|-------------|------------------------|-----------------------|
| `StopOnIdleEnd` | Whether the task stops if the computer stops being idle before the task finishes. | `false` | `true` |
| `RestartOnIdle` | Whether a task stopped by `StopOnIdleEnd` starts again the next time the computer is idle. | `false` | `false` |

## Schedules

`Schedules` is a list of objects, one for each weekday the task runs on.

```json
[
    {
        "WeekDay":"Monday",
        "StartTime":"8:00 AM",
        "RandomDelay":0
    }
]
```

| Key | Description |
|-----|-------------|
| `WeekDay` | The day of the week: `Sunday`, `Monday`, `Tuesday`, `Wednesday`, `Thursday`, `Friday` or `Saturday`. |
| `StartTime` | The time of day the task starts, as a value PowerShell can convert to a `DateTime`, such as `8:00 AM` or `20:00`. PowerShell converts it in the invariant culture, so use English AM and PM or the 24-hour clock. |
| `RandomDelay` | The maximum number of seconds by which the start time is randomly delayed, from `0` to `3600`. A value that isn't a number makes the entry invalid. If the key is omitted or empty, the delay is `0`. |

Invalid entries are skipped, as long as at least one entry is valid. If `Scheduled` is `true` and no entry is valid, validation fails.

A single schedule object that isn't in a list is also accepted, and so is the `{"value":[...],"Count":1}` form that version 1.0.x of `Export-OZOScheduledTask` wrote for a single schedule in Windows PowerShell 5.1.

A `StartTime` with a time zone, such as `2099-12-31T20:00:00Z`, is converted to the computer's local time, in both PowerShell 7 and Windows PowerShell 5.1.

## OnceDateTime

`OnceDateTime` is an object that defines the one-time trigger.

```json
{
    "DateTime":"2099-12-31T09:00:00",
    "RandomDelay":0
}
```

| Key | Description |
|-----|-------------|
| `DateTime` | The date and time the task runs, as an ISO 8601 value. A value without a time zone is local time; a value with one, such as `2099-12-31T09:00:00Z` or `2099-12-31T09:00:00+02:00`, is registered for that moment, in both PowerShell 7 and Windows PowerShell 5.1. It must not be in the past, unless the definition also has a weekly or startup trigger; see below. |
| `RandomDelay` | The maximum number of seconds by which the start time is randomly delayed, from `0` to `3600`. A value that isn't a number makes the one-time trigger invalid. If the key is omitted or empty, the delay is `0`. |

When `Once` is `true` and `OnceDateTime` is in the past, but the definition also has a weekly (`Scheduled`) or startup (`AtReboot`) trigger, the one-time trigger is skipped with a warning and the other triggers are registered. A definition exported after its one-time trigger has passed can therefore still be used. When `Once` is the only such trigger, a past date fails validation.

## Generating a compressed JSON string

To pass a definition with `-JsonString`, convert it to a single line. [Convert-OZOJsonFileToString](https://github.com/onezeroone-dev/OZOStrings-PowerShell-Module/blob/main/Documentation/Convert-OZOJsonFileToString.md), from the OZOStrings module, does this for a file:

```powershell
Convert-OZOJsonFileToString -Path "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json"
```

```Output
{"Name":"Example Scheduled Task","Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-ScheduledTask-Example.ps1","Parameters":"","Directory":"C:\\Program Files\\Example\\Scripts","Disabled":true,"Settings":{"AllowDemandStart":true,"AllowHardTerminate":true,"AllowStartOnRemoteAppSession":true,"Compatibility":"Win8","DeleteExpiredTaskAfter":"PT0S","DisallowStartIfOnBatteries":false,"DontStopIfGoingOnBatteries":true,"ExecutionTimeLimit":"PT0S","Hidden":false,"IdleSettings":{"StopOnIdleEnd":false,"RestartOnIdle":false},"MultipleInstances":"IgnoreNew","Priority":"Normal","RunOnlyIfNetworkAvailable":false,"WakeToRun":false},"AtLogon":false,"AtReboot":true,"Once":true,"OnceDateTime":{"DateTime":"2099-12-31T09:00:00","RandomDelay":0},"Scheduled":true,"Schedules":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Wednesday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}]}
```

Enclose the result in single quotation marks (`'`) when you pass it as the value of `-JsonString`.

## See also

- [New-OZOScheduledTask](New-OZOScheduledTask.md)
- [Set-OZOScheduledTask](Set-OZOScheduledTask.md)
- [Export-OZOScheduledTask](Export-OZOScheduledTask.md)
- [OZOTask](OZOTask.md)
