# OZOJsonTask class

Module: [OZOTaskScheduler](../README.md)

Reads a JSON task definition and builds an `OZOTask` from it.

## Definition

```powershell
class OZOJsonTask
```

`OZOJsonTask` is an internal class. `New-OZOScheduledTask` and `Set-OZOScheduledTask` use it to read their `JsonFile` or `JsonString` parameter. It isn't returned by any function, and it isn't intended for direct use.

## Remarks

- Exactly one of `JsonFile` and `JsonString` must be provided. If both or neither are provided, or the JSON can't be read, an error is logged and `Task` stays null.
- The `OZOTask` is always created with `User` set to `SYSTEM`; see [Securing the files a task uses](about_OZOTaskDefinition.md#securing-the-files-a-task-uses).
- The `Disabled`, `AtLogon`, `AtReboot`, `Once` and `Scheduled` values are converted with `ConvertToBoolean()`, so the strings "true" and "false" are read correctly.
- `OZOJsonTask` checks only that the JSON can be read, and warns about those five keys when they hold any other string. The task definition itself is checked by `OZOTask.Validates()`.

## Constructors

| Name | Description |
|------|-------------|
| `OZOJsonTask(String, String)` | Reads the definition from a file path (first argument) or a JSON string (second argument), and creates the `OZOTask` in `Task`. Pass an empty string or null for the argument you don't use. |

## Properties

| Name | Type | Description |
|------|------|-------------|
| `Task` | [OZOTask](OZOTask.md) | The task built from the definition, or null if the JSON couldn't be read. |
| `Json` | PSCustomObject | (Hidden) The parsed JSON definition. |
| `ozoLogger` | PSCustomObject | (Hidden) The logger used to write errors and warnings. |

## Methods

| Name | Description |
|------|-------------|
| `ConvertToBoolean(Object, String)` | (Hidden) Converts a JSON value to a Boolean. JSON Booleans, numbers and null convert as usual; the strings "true" and "false" in any case become the matching Boolean; any other non-empty string becomes True and an empty string False, with a warning that names the key given as the second argument. |
| `ConvertToScheduleArray(Object)` | (Hidden) Returns the `Schedules` value as an array: a list unchanged, a single schedule object as a list of one, the `{"value":[...],"Count":1}` form that version 1.0.x of `Export-OZOScheduledTask` wrote in Windows PowerShell 5.1 as the schedules it holds, and null as an empty array. |
| `ReadUtf8JsonFile(String)` | (Hidden) Returns the file's text decoded as UTF-8 when the file has no byte order mark, holds non-ASCII bytes and is valid UTF-8; otherwise returns null, and `ValidateConfiguration()` reads the file with `Get-Content`, as earlier versions did. |
| `ValidateConfiguration(Object, Object)` | (Hidden) Reads the JSON from the file path or string into `Json`. Returns True if exactly one was provided and it could be read. |

## Related Links

- [New-OZOScheduledTask](New-OZOScheduledTask.md)
- [Set-OZOScheduledTask](Set-OZOScheduledTask.md)
- [OZOTask](OZOTask.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
