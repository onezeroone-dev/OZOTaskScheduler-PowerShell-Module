# OZOOnceDateTime class

Module: [OZOTaskScheduler](../README.md)

Represents the one-time trigger of a scheduled task.

## Definition

```powershell
class OZOOnceDateTime
```

The `OnceDateTime` property of an [OZOTask](OZOTask.md) holds an `OZOOnceDateTime` object when the task's `Once` property is true. `Import-Module` doesn't make PowerShell classes available to the caller; to create an `OZOOnceDateTime` directly, load the module with `using module OZOTaskScheduler`.

## Examples

### Example 1: Show when a task runs once

```powershell
(Get-OZOScheduledTask -TaskName "Example Scheduled Task").OnceDateTime |
    Format-List -Property DateTime, RandomDelay, Valid
```

This example shows the date and time of the task's one-time trigger, its random delay, and whether it is valid.

## Remarks

- The constructor takes an object with `DateTime` and `RandomDelay` properties, such as the `OnceDateTime` value in a [task definition](about_OZOTaskDefinition.md#oncedatetime), and sets `Valid` by calling `Validates()`.
- The one-time trigger is valid when `DateTime` can be converted to a `DateTime`, is not in the past, and `RandomDelay` is from 0 to `RandomDelayMax` (3600) seconds. Use an ISO 8601 value such as `2099-12-31T09:00:00`.
- A `RandomDelay` that isn't a number, such as `"abc"`, is stored as -1, so the trigger is invalid. A missing or empty `RandomDelay` is 0, and a number with a fraction is rounded to a whole number of seconds.
- In PowerShell 7, `ConvertFrom-Json` turns an ISO 8601 `DateTime` into a `DateTime` object. A UTC value (ending in `Z`) is converted to local time before it's stored, so it's registered for the same moment in both PowerShell 7 and Windows PowerShell 5.1.
- `Valid` is set once, when the object is created. When a task is read from Task Scheduler after its one-time trigger has passed, `Valid` is False.
- When `Once` is `true` and `OnceDateTime` is in the past, but the definition also has a weekly (`Scheduled`) or startup (`AtReboot`) trigger, the one-time trigger is skipped with a warning and the other triggers are registered. A definition exported after its one-time trigger has passed can therefore still be used. When `Once` is the only such trigger, a past date fails validation.

## Constructors

| Name | Description |
|------|-------------|
| `OZOOnceDateTime(Object)` | Creates a one-time trigger from an object with `DateTime` and `RandomDelay` properties, and validates it. |

## Properties

| Name | Type | Description |
|------|------|-------------|
| `DateTime` | String | The date and time the task runs. |
| `RandomDelay` | Int32 | The maximum number of seconds by which the start time is randomly delayed. |
| `RandomDelayMax` | Int32 | The largest allowed `RandomDelay`: 3600 seconds. |
| `Valid` | Boolean | True if the trigger passed validation when it was created. |

## Methods

| Name | Description |
|------|-------------|
| `ConvertToLocalTime(Object)` | (Hidden, static) Returns a UTC `DateTime` as local time, and any other value unchanged. `OZOSchedule` uses it too. |
| `ConvertToRandomDelay(Object)` | (Hidden, static) Returns the value as a whole number of seconds: 0 for null, and -1 for a value that can't be converted. `OZOSchedule` uses it too. |
| `IsExpired()` | (Hidden) Returns True if `DateTime` is a valid date in the past and `RandomDelay` is in range, so that the past date is the only reason the trigger isn't valid. |
| `Validates()` | Returns True if `DateTime` and `RandomDelay` are valid and `DateTime` is not in the past. |

## Related Links

- [OZOTask](OZOTask.md)
- [OZOSchedule](OZOSchedule.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
