# Export-OZOScheduledTask

Module: [OZOTaskScheduler](../README.md)

Exports a scheduled task to a JSON definition file.

## Syntax

### Default (Default)

```Syntax
Export-OZOScheduledTask
    [-OutFile] <String>
    [-TaskName] <String>
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

## Description

The `Export-OZOScheduledTask` function writes the definition of a scheduled task to a JSON file, in the format that `New-OZOScheduledTask` and `Set-OZOScheduledTask` accept. If no task with that name exists, the function doesn't write a file.

Use it to copy a task to another computer, or to keep a task that was created by hand in version control.

## Examples

### Example 1: Export a task to a file

```powershell
Export-OZOScheduledTask -TaskName "Example Scheduled Task" -OutFile "C:\Program Files\Example\Scripts\Example-Scheduled-Task.json"
```

This command writes the definition of the task named `Example Scheduled Task` to `C:\Program Files\Example\Scripts\Example-Scheduled-Task.json`.

### Example 2: Copy a task to another computer

```powershell
# On the source computer
Export-OZOScheduledTask -TaskName "Example Scheduled Task" -OutFile "C:\Program Files\Example\Scripts\Example-Scheduled-Task.json"
# On the destination computer, after copying the JSON file and the script it runs
New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\Example-Scheduled-Task.json"
```

The first command exports the task. After the JSON file and the script it names are copied to the same paths on the other computer, the second command creates the same task there.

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

### -OutFile

Specifies the path of the JSON file to write. An existing file is overwritten.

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

### -TaskName

Specifies the name of the scheduled task to export.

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
| Position: | 1 |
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

This function writes a file and returns no output.

## Notes

- This function requires Administrator privileges. The module itself can be imported only in an elevated session.
- Errors and warnings are written through OZOLogger. In a user-interactive session, such as a console window, OZOLogger also writes them as PowerShell errors and warnings, but `-ErrorAction`, `-ErrorVariable` and `try`/`catch` on this function don't act on them. To see why the function wrote no file, use the `Verbose` common parameter. An error writing the file itself, such as a folder that doesn't exist, is an ordinary PowerShell error, so `-ErrorAction Stop` and `try`/`catch` do act on it. When the write fails, the function also logs the error through OZOLogger, and its verbose message reports the failure instead of success. An `OutFile` on a drive that doesn't exist, or outside the file system (such as `Variable:\Export.json`), is reported the same way, and no file is written. See [Logging](../README.md#logging).
- The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and doesn't write a file.
- The file contains every key described in [about_OZOTaskDefinition](about_OZOTaskDefinition.md) except the account; a task created from the file runs as SYSTEM unless it has only an `AtLogon` trigger. Keep the file where only administrators can change it. An existing `OutFile` is overwritten in place and keeps its permissions; see [Securing the files a task uses](about_OZOTaskDefinition.md#securing-the-files-a-task-uses).
- The file is written as UTF-8 with a byte order mark, in both PowerShell 7 and Windows PowerShell 5.1, so `New-OZOScheduledTask` and `Set-OZOScheduledTask` read it correctly in either edition.
- Weekly start times are written in the `h:mm tt` format with English AM and PM, for example `8:00 PM`, whatever the computer's culture, so the file can be used on a computer with any culture.
- A task whose one-time trigger has passed is exported with `Once` set to `true` and the past `OnceDateTime`. When the file is used again, the one-time trigger is skipped with a warning, as long as the task also has a weekly or startup trigger. See [OnceDateTime](about_OZOTaskDefinition.md#oncedatetime).

## Related Links

- [Get-OZOScheduledTask](Get-OZOScheduledTask.md)
- [New-OZOScheduledTask](New-OZOScheduledTask.md)
- [Set-OZOScheduledTask](Set-OZOScheduledTask.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
- [Export-ScheduledTask](https://learn.microsoft.com/powershell/module/scheduledtasks/export-scheduledtask)
