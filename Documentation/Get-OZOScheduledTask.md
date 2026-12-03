# Get-OZOScheduledTask

Module: [OZOTaskScheduler](../README.md)

Gets an object that represents a scheduled task.

## Syntax

### Default (Default)

```Syntax
Get-OZOScheduledTask
    [-TaskName] <String>
    [<CommonParameters>]
```

## Description

The `Get-OZOScheduledTask` function returns an `OZOTask` object that represents the named scheduled task, populated from Task Scheduler. If no task with that name exists, the object has only its `Name` property set; use its `Exists()` method to check.

The object describes the task in the same terms as a JSON definition: its script, triggers and settings. See [OZOTask](OZOTask.md).

## Examples

### Example 1: Get a task and show its triggers

```powershell
Get-OZOScheduledTask -TaskName "Example Scheduled Task" |
    Select-Object -Property Name, Disabled, Scheduled, Once, AtReboot, AtLogon
```

This command gets the task named `Example Scheduled Task` and shows whether it is disabled and which triggers it has.

### Example 2: Check whether a task exists

```powershell
(Get-OZOScheduledTask -TaskName "Example Scheduled Task").Exists()
```

The `Exists()` method returns `True` only if a task with that name is registered.

## Parameters

### -TaskName

Specifies the name of the scheduled task to get.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 0 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### OZOTask

This function returns an [OZOTask](OZOTask.md) object.

## Notes

- This function requires Administrator privileges. The module itself can be imported only in an elevated session.
- Errors and warnings are written through OZOLogger. In an interactive session, OZOLogger also shows them as errors and warnings, but `-ErrorAction` and `try`/`catch` on this function don't act on them. To see why the function made no change or failed, use the `Verbose` common parameter: the function writes a verbose message for each no-op and each failure. See [Logging](../README.md#logging).
- The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and returns an object with only its Name property set.
- Only the first action, and weekly, one-time, startup and logon triggers, are read. Other trigger types are skipped with a warning.
- Weekly start times are returned in the `h:mm tt` format with English AM and PM, for example `8:00 PM`, whatever the computer's culture.
- The function returns an object even when no task with the specified name exists. Check the result with its `Exists()` method rather than comparing it with `$null`.

## Related Links

- [OZOTask](OZOTask.md)
- [Export-OZOScheduledTask](Export-OZOScheduledTask.md)
- [Get-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/get-scheduledtask)
