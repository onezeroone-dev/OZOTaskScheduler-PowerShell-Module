# OZOTask class

Module: [OZOTaskScheduler](../README.md)

Represents a Windows scheduled task and manages its lifecycle.

## Definition

```powershell
class OZOTask
```

`Get-OZOScheduledTask`, and the `PassThru` parameter of `Disable-OZOScheduledTask`, `Enable-OZOScheduledTask`, `New-OZOScheduledTask` and `Set-OZOScheduledTask`, return `OZOTask` objects. `Import-Module` doesn't make PowerShell classes available to the caller; to create an `OZOTask` directly, load the module with `using module OZOTaskScheduler`.

## Examples

### Example 1: List the weekly schedules of a task

```powershell
$Task = Get-OZOScheduledTask -TaskName "Example Scheduled Task"
$Task.OZOSchedules | Format-Table -Property WeekDay, StartTime, RandomDelay
```

This example gets the task and lists one row for each weekday it's scheduled on.

### Example 2: Check whether a task exists

```powershell
(Get-OZOScheduledTask -TaskName "Example Scheduled Task").Exists()
```

`Get-OZOScheduledTask` returns an object even when no task with that name exists. The `Exists()` method returns `True` only if the task is registered.

## Remarks

- When you create an `OZOTask` by name, the constructor reads the registered task, if there is one, into the object's properties. Only the first action, and weekly, one-time, startup and logon triggers, are read; other trigger types are skipped with a warning. `User` isn't read yet.
- `Validates()` checks the definition and also fills gaps in it: it replaces a relative `Script` path with the full path, sets `Directory` to the script's folder when it's empty, applies the default `Settings` when `Settings` is null, sets a missing or unknown `Compatibility` to `Win8`, and clears an unsupported `MultipleInstances`. `Script` is treated as a literal path, so wildcard characters in it are ordinary characters, and it must be a file, not a folder.
- `AddTask()` runs `.ps1` scripts with `powershell.exe` and all other files with `cmd.exe`. Tasks with `Scheduled`, `Once` or `AtReboot` triggers run as `User`. A task with only an `AtLogon` trigger is registered without a user. When `AtLogon` is combined with `Scheduled` or `Once`, the logon trigger isn't created.
- The task name is matched literally; wildcard characters aren't supported. `Exists()` looks in every Task Scheduler folder. `DisableTask()`, `EnableTask()` and `RemoveTask()`, and reading a task by name, act only when the name exists in exactly one folder; when it exists in more than one, they log an error and change nothing.
- Errors and warnings are written through OZOLogger, not to the PowerShell error stream.

## Constructors

| Name | Description |
|------|-------------|
| `OZOTask(String)` | Creates an object for the named task and, if the task exists, populates it from Task Scheduler. |
| `OZOTask(String, String, String, String, Boolean, PSCustomObject, String, Boolean, Boolean, Boolean, PSCustomObject, Boolean, List[PSCustomObject])` | Creates an object from a full definition. The arguments are, in order: `Name`, `Script`, `Parameters`, `Directory`, `Disabled`, `Settings`, `User`, `AtLogon`, `AtReboot`, `Once`, `OnceDateTime`, `Scheduled` and `Schedules`. Each `Schedules` entry becomes an `OZOSchedule`; `OnceDateTime` becomes an `OZOOnceDateTime` when `Once` is true. |

## Properties

| Name | Type | Description |
|------|------|-------------|
| `AtLogon` | Boolean | True if the task runs when a user logs on. |
| `AtReboot` | Boolean | True if the task runs when the computer starts. |
| `Compatibilities` | List[String] | The allowed values for `Settings.Compatibility`: At, V1, Vista, Win7 and Win8. |
| `Directory` | String | The working directory of the task's action. |
| `Disabled` | Boolean | True if the task is disabled. |
| `MultipleInstancesValues` | List[String] | The allowed values for `Settings.MultipleInstances`: IgnoreNew, Parallel and Queue. |
| `Name` | String | The name of the task. |
| `Once` | Boolean | True if the task has a one-time trigger. |
| `OnceDateTime` | [OZOOnceDateTime](OZOOnceDateTime.md) | The one-time trigger, or null when `Once` is false. |
| `OZOSchedules` | List[[OZOSchedule](OZOSchedule.md)] | The weekly triggers, one per weekday. |
| `Parameters` | String | The arguments passed to the script. |
| `Scheduled` | Boolean | True if the task has weekly triggers. |
| `Script` | String | The full path of the script or program that the task runs. |
| `Settings` | PSCustomObject | The Task Scheduler settings. See [Settings](about_OZOTaskDefinition.md#settings). |
| `User` | String | The account that tasks with `Scheduled`, `Once` or `AtReboot` triggers run as. Tasks created from JSON use `SYSTEM`. |
| `ozoLogger` | PSCustomObject | (Hidden) The logger used to write errors and warnings. |

## Methods

| Name | Description |
|------|-------------|
| `AddTask()` | Registers the task if it doesn't exist and `Validates()` returns True. Returns nothing. |
| `DisableTask()` | Disables the task if its name exists in exactly one folder. |
| `EnableTask()` | Enables the task if its name exists in exactly one folder. |
| `Exists()` | Returns True if a task with this exact name is registered in any Task Scheduler folder. |
| `GetExistingTask()` | (Hidden) Populates the properties from the registered task. |
| `GetPriorityValue()` | (Hidden) Returns `Settings.Priority` as an Int32 from 0 to 10. `Normal`, a missing value and an unrecognized value all become 7. |
| `IsResolved()` | (Hidden) Returns True if the task was found by name in exactly one folder when the object was created. The functions use it to decide whether to act on the task. | (Hidden) Returns a Hashtable of parameters for `New-ScheduledTaskSettingsSet`. |
| `RemoveTask()` | Disables and unregisters the task if its name exists in exactly one folder, without prompting. |
| `UpdateTask()` | Calls `RemoveTask()` and then `AddTask()`. |
| `Validates()` | Returns True if the definition can be registered. Also fills defaults; see Remarks. |

## Known issues

The following are bugs, not intended behaviour. Do not rely on them; they may change in a future version.

- When `AtLogon` and `AtReboot` are both true, `AddTask()` creates neither a logon trigger nor a startup trigger.
- `UpdateTask()` removes the task before registering the new definition. If registration fails, the original task is gone.

## Related Links

- [Get-OZOScheduledTask](Get-OZOScheduledTask.md)
- [OZOSchedule](OZOSchedule.md)
- [OZOOnceDateTime](OZOOnceDateTime.md)
- [OZOJsonTask](OZOJsonTask.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
