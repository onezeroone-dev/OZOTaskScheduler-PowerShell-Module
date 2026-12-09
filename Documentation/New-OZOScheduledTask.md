# New-OZOScheduledTask

Module: [OZOTaskScheduler](../README.md)

Creates a scheduled task from a JSON definition.

## Syntax

### JsonFile

```Syntax
New-OZOScheduledTask
    -JsonFile <String>
    [-PassThru]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

### JsonString

```Syntax
New-OZOScheduledTask
    -JsonString <String>
    [-PassThru]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

## Description

The `New-OZOScheduledTask` function creates a Windows scheduled task from a JSON definition, supplied as a file or as a compressed JSON string. It runs `.ps1` scripts with `powershell.exe` and all other files with `cmd.exe`. If a task with the same name already exists, the function makes no change.

The definition must pass validation before the task is created; for example, the script must exist and at least one trigger must be set. For every key in the definition, see [about_OZOTaskDefinition](about_OZOTaskDefinition.md).

## Examples

### Example 1: Create a task from a JSON file

```powershell
New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json"
```

This command creates the task defined in the example file [OZOTaskScheduler-ScheduledTask-Example.json](OZOTaskScheduler-ScheduledTask-Example.json).

### Example 2: Create a task from a compressed JSON string

```powershell
New-OZOScheduledTask -JsonString '{"Name":"Example Scheduled Task","Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-ScheduledTask-Example.ps1","Parameters":"","Directory":"C:\\Program Files\\Example\\Scripts","Disabled":true,"Settings":{"AllowDemandStart":true,"AllowHardTerminate":true,"AllowStartOnRemoteAppSession":true,"Compatibility":"Win8","DeleteExpiredTaskAfter":"PT0S","DisallowStartIfOnBatteries":false,"DontStopIfGoingOnBatteries":true,"ExecutionTimeLimit":"PT0S","Hidden":false,"IdleSettings":{"StopOnIdleEnd":false,"RestartOnIdle":false},"MultipleInstances":"IgnoreNew","Priority":"Normal","RunOnlyIfNetworkAvailable":false,"WakeToRun":false},"AtLogon":false,"AtReboot":true,"Once":true,"OnceDateTime":{"DateTime":"2099-12-31T09:00:00","RandomDelay":0},"Scheduled":true,"Schedules":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Wednesday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}]}'
```

This command creates the same task from a compressed JSON string, enclosed in single quotation marks.

### Example 3: Create a task and inspect it

```powershell
$Task = New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json" -PassThru
$Task.OZOSchedules.Count
```

```Output
3
```

The `PassThru` parameter returns an `OZOTask` object for the new task. The example definition has three weekly schedules.

### Example 4: Show what would happen without creating the task

```powershell
New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json" -WhatIf
```

```Output
What if: Performing the operation "Create scheduled task" on target "Example Scheduled Task".
```

The `WhatIf` parameter shows the change that the function would make, without making it.

## Parameters

### -Confirm

Prompts you for confirmation before running the function.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |
| Aliases: | cf |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -JsonFile

Specifies the path to a JSON file that defines the task.

For the keys that the file can contain, see [about_OZOTaskDefinition](about_OZOTaskDefinition.md).

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

JsonFile

| | |
|---|---|
| Position: | Named |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -JsonString

Specifies a compressed JSON string that defines the task.

Enclose the string in single quotation marks. To create one from a file, see [Generating a compressed JSON string](about_OZOTaskDefinition.md#generating-a-compressed-json-string).

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

JsonString

| | |
|---|---|
| Position: | Named |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -PassThru

Returns an `OZOTask` object that represents the created task. By default, this function doesn't generate any output.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -WhatIf

Shows what would happen if the function runs. The function doesn't run.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |
| Aliases: | wi |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### None

By default, this function returns no output.

### OZOTask

When you use the `PassThru` parameter, this function returns an [OZOTask](OZOTask.md) object.

## Notes

- This function requires Administrator privileges. The module itself can be imported only in an elevated session.
- Errors and warnings are written through OZOLogger. In a user-interactive session, such as a console window, OZOLogger also writes them as PowerShell errors and warnings, but `-ErrorAction`, `-ErrorVariable` and `try`/`catch` on this function don't act on them. To see why the function made no change or failed, use the `Verbose` common parameter: the function writes a verbose message that says what it did, or why it made no change or failed. See [Logging](../README.md#logging).
- The task name in the definition is matched literally. If a task with that name already exists in any Task Scheduler folder, the function makes no change. New tasks are created in the root folder.
- The task runs `.ps1` scripts as `powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "<Script>" <Parameters>`, and all other files as `cmd.exe /Q /S /C ""<Script>" <Parameters>"`. Both programs are named by their full path in the System32 folder, such as `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` and `C:\Windows\System32\cmd.exe`, so the task depends on neither the search path nor an environment variable. With `/S`, `cmd.exe` removes only the outer pair of quotation marks, so a script path that contains spaces stays whole, even when `Parameters` contains quotation marks.
- `-ExecutionPolicy RemoteSigned` overrides a stricter execution policy set on the computer or for the user, but an execution policy set by Group Policy still applies.
- A task created by version 1.1.0 or earlier keeps its old action, which names `powershell.exe` or `cmd.exe` without a path and runs `cmd.exe /Q /C "<Script>" <Parameters>`, until `Set-OZOScheduledTask` replaces it. `Get-OZOScheduledTask` and `Export-OZOScheduledTask` read both forms.
- Tasks with `Scheduled`, `Once` or `AtReboot` triggers always run as the SYSTEM account; there is currently no JSON option to choose a different account. Only administrators should be able to change the script, its folders and the definition file; see [Securing the files a task uses](about_OZOTaskDefinition.md#securing-the-files-a-task-uses). To run a task as a different user, create it with this module first, then change its principal in Task Scheduler or with `Set-ScheduledTask`.
- A task with only an `AtLogon` trigger is registered for the built-in Users group, so it runs as whichever user logs on, without elevated privileges. Unless `Settings` sets `MultipleInstances`, such a task uses `Parallel`, so each user who logs on gets a run, even while another user's run is still going. See [Triggers](about_OZOTaskDefinition.md#triggers).

## Related Links

- [Set-OZOScheduledTask](Set-OZOScheduledTask.md)
- [Remove-OZOScheduledTask](Remove-OZOScheduledTask.md)
- [OZOTask](OZOTask.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
- [Register-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/register-scheduledtask)
