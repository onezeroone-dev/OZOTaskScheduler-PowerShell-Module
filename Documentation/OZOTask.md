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
- `AddTask()` runs `.ps1` scripts with `powershell.exe` and all other files with `cmd.exe`. Tasks with `Scheduled`, `Once` or `AtReboot` triggers run as `User`. A task with only an `AtLogon` trigger is registered for the built-in Users group (`S-1-5-32-545`) with the `Limited` run level, so it runs as whichever user logs on, and `User` isn't used. Unless the definition sets `Settings.MultipleInstances`, such a task gets `MultipleInstances` = `Parallel`, so each user who logs on gets a run (see [Triggers](about_OZOTaskDefinition.md#triggers)). When `AtLogon` is combined with `Scheduled`, `Once` or `AtReboot`, the logon trigger isn't created; the other triggers are.
- The task name is matched literally; wildcard characters aren't supported. `Exists()` looks in every Task Scheduler folder. `DisableTask()`, `EnableTask()` and `RemoveTask()`, and reading a task by name, act only when the name exists in exactly one folder; when it exists in more than one, they log an error and change nothing.
- `RemoveTask()` and `UpdateTask()` don't ask for confirmation; `Remove-OZOScheduledTask` does.
- Errors and warnings are written through OZOLogger. `AddTask()`, `DisableTask()`, `EnableTask()`, `RemoveTask()` and `UpdateTask()` return nothing; the functions call the hidden `RegisterTask()`, `SetTaskEnabled()` and `UnregisterTask()` methods instead, which return True on success, so that they can write their verbose messages.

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
| `DefaultSettingsApplied` | Boolean | (Hidden) True if `Validates()` applied the module's default `Settings` because the definition had none; `AddTask()` then treats `MultipleInstances` as not set by the definition. |
| `TaskPath` | String | (Hidden) The Task Scheduler folder of the registered task, set when the task is found by name. |
| `ozoLogger` | PSCustomObject | (Hidden) The logger used to write errors and warnings. |

## Methods

| Name | Description |
|------|-------------|
| `AddTask()` | Registers the task if it doesn't exist and `Validates()` returns True. Returns nothing. |
| `DisableTask()` | Disables the task if its name exists in exactly one folder. |
| `EnableTask()` | Enables the task if its name exists in exactly one folder. |
| `Exists()` | Returns True if a task with this exact name is registered in any Task Scheduler folder. |
| `FindTasks()` | (Hidden) Returns the registered tasks with this exact name, from every folder. |
| `GetExistingTask()` | (Hidden) Finds the registered task by name and populates the properties from it. Logs an error if the name isn't found in exactly one folder. |
| `GetPriorityValue()` | (Hidden) Returns `Settings.Priority` as an Int32 from 0 to 10. `Normal`, a missing value and an unrecognized value all become 7. |
| `GetRegistrationParameters()` | (Hidden) Returns a Hashtable of parameters for `Register-ScheduledTask`, built from the definition, or null if no trigger could be built. |
| `GetSettingsParameters()` | (Hidden) Returns a Hashtable of parameters for `New-ScheduledTaskSettingsSet`. |
| `IsResolved()` | (Hidden) Returns True if the task was found by name in exactly one folder when the object was created. The functions use it to decide whether to act on the task. |
| `PopulateFromTask(Object)` | (Hidden) Populates the properties from a task object returned by `Get-ScheduledTask`. |
| `RegisterTask(Boolean)` | (Hidden) Registers the task and returns True on success. When the argument is True, it replaces an existing task in place, in its folder (`TaskPath`). |
| `RemoveTask()` | Disables and unregisters the task if its name exists in exactly one folder, without prompting. |
| `ResolveTask()` | (Hidden) Returns the registered task when its name exists in exactly one folder, and sets `TaskPath`. Logs an error and returns null when the name exists in more than one folder. |
| `SetTaskEnabled(Boolean)` | (Hidden) Enables (True) or disables (False) the task if its name exists in exactly one folder. Returns True on success. |
| `UnregisterTask()` | (Hidden) Disables and unregisters the task if its name exists in exactly one folder. Returns True if the task was unregistered. |
| `UpdateTask()` | Replaces the registered task in place, in its own folder, with `Register-ScheduledTask -Force`, if its name exists in exactly one folder and `Validates()` returns True. The task isn't removed first, so a failed registration leaves it unchanged. If no task with this name exists, calls `AddTask()`. |
| `Validates()` | Returns True if the definition can be registered. Also fills defaults; see Remarks. |
| `WriteJsonFile(String, String)` | (Hidden) Writes JSON text to a file path as UTF-8 with a byte order mark. Returns null on success, or the error record of a failed write, which `Export-OZOScheduledTask` then writes once as an ordinary error. |
| `WriteJsonFile(String, String, PathIntrinsics)` | (Hidden) Resolves the path literally against the caller's location (the third argument is the caller's `SessionState.Path`), then calls `WriteJsonFile(String, String)`. Returns the error record, without writing, for a drive that doesn't exist or a path outside the file system. `Export-OZOScheduledTask` uses this overload. |

## Related Links

- [Get-OZOScheduledTask](Get-OZOScheduledTask.md)
- [OZOSchedule](OZOSchedule.md)
- [OZOOnceDateTime](OZOOnceDateTime.md)
- [OZOJsonTask](OZOJsonTask.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
