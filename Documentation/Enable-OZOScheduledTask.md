# Enable-OZOScheduledTask

Module: [OZOTaskScheduler](../README.md)

Enables a scheduled task.

## Syntax

### Default (Default)

```Syntax
Enable-OZOScheduledTask
    [-TaskName] <String>
    [-PassThru]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

## Description

The `Enable-OZOScheduledTask` function enables a Windows scheduled task by name, so that its triggers start it again. If no task with that name exists, the function makes no change and returns no output, even when you use the `PassThru` parameter.

## Examples

### Example 1: Enable a scheduled task

```powershell
Enable-OZOScheduledTask -TaskName "Example Scheduled Task"
```

This command enables the task named `Example Scheduled Task`.

### Example 2: Enable a task and confirm the result

```powershell
$Task = Enable-OZOScheduledTask -TaskName "Example Scheduled Task" -PassThru
$Task.Disabled
```

```Output
False
```

The `PassThru` parameter returns an `OZOTask` object for the task. Its `Disabled` property is `False` once the task is enabled.

### Example 3: Show what would happen without enabling the task

```powershell
Enable-OZOScheduledTask -TaskName "Example Scheduled Task" -WhatIf
```

```Output
What if: Performing the operation "Enable scheduled task" on target "Example Scheduled Task".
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

### -PassThru

Returns an `OZOTask` object that represents the enabled task. By default, this function doesn't generate any output.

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

### -TaskName

Specifies the name of the scheduled task to enable.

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
- The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and makes no change.

## Related Links

- [Disable-OZOScheduledTask](Disable-OZOScheduledTask.md)
- [Get-OZOScheduledTask](Get-OZOScheduledTask.md)
- [Enable-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/enable-scheduledtask)
