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
- `Valid` is set once, when the object is created. When a task is read from Task Scheduler after its one-time trigger has passed, `Valid` is False.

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
| `Validates()` | Returns True if `DateTime` and `RandomDelay` are valid and `DateTime` is not in the past. |

## Known issues

The following are bugs, not intended behaviour. Do not rely on them; they may change in a future version.

- After a task's one-time trigger has passed, a definition exported from that task can't be used with `Set-OZOScheduledTask` while `Once` is true, because a date in the past fails validation.

## Related Links

- [OZOTask](OZOTask.md)
- [OZOSchedule](OZOSchedule.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
