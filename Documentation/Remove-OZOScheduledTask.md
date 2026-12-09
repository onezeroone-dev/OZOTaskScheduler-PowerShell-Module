# Remove-OZOScheduledTask

Module: [OZOTaskScheduler](../README.md)

Disables and removes a scheduled task.

## Syntax

### Default (Default)

```Syntax
Remove-OZOScheduledTask
    [-TaskName] <String>
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

## Description

The `Remove-OZOScheduledTask` function disables a scheduled task and then unregisters it. It asks for confirmation by default. If no task with that name exists, the function makes no change and doesn't ask for confirmation.

## Examples

### Example 1: Remove a scheduled task

```powershell
Remove-OZOScheduledTask -TaskName "Example Scheduled Task"
```

This command asks for confirmation, then disables and removes the task named `Example Scheduled Task`.

### Example 2: Remove a task without confirmation

```powershell
Remove-OZOScheduledTask -TaskName "Example Scheduled Task" -Confirm:$false
```

This command disables and removes the task without asking for confirmation. Use this form in scripts that run unattended.

### Example 3: Show what would happen without removing the task

```powershell
Remove-OZOScheduledTask -TaskName "Example Scheduled Task" -WhatIf
```

```Output
What if: Performing the operation "Remove scheduled task" on target "Example Scheduled Task".
```

The `WhatIf` parameter shows the change that the function would make, without making it.

## Parameters

### -Confirm

Prompts you for confirmation before running the function. This function prompts by default; use `-Confirm:$false` to remove the task without prompting.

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

### -TaskName

Specifies the name of the scheduled task to remove.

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

This function returns no output.

## Notes

- This function requires Administrator privileges. The module itself can be imported only in an elevated session.
- Errors and warnings are written through OZOLogger. In a user-interactive session, such as a console window, OZOLogger also writes them as PowerShell errors and warnings, but `-ErrorAction`, `-ErrorVariable` and `try`/`catch` on this function don't act on them. To see why the function made no change or failed, use the `Verbose` common parameter: the function writes a verbose message that says what it did, or why it made no change or failed. See [Logging](../README.md#logging).
- The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder, including Windows' own folders under `\Microsoft\Windows\`, so check the name before you remove a task. If tasks with that name exist in more than one folder, the function logs an error and makes no change.
- The function has a `ConfirmImpact` of `High`, so it prompts unless `-Confirm:$false` is used or `$ConfirmPreference` is set to `None`.

## Related Links

- [New-OZOScheduledTask](New-OZOScheduledTask.md)
- [Disable-OZOScheduledTask](Disable-OZOScheduledTask.md)
- [Get-OZOScheduledTask](Get-OZOScheduledTask.md)
- [Unregister-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/unregister-scheduledtask)
