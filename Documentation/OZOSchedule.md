# OZOSchedule class

Module: [OZOTaskScheduler](../README.md)

Represents one weekly trigger of a scheduled task.

## Definition

```powershell
class OZOSchedule
```

The `OZOSchedules` property of an [OZOTask](OZOTask.md) holds one `OZOSchedule` object for each weekday the task runs on. `Import-Module` doesn't make PowerShell classes available to the caller; to create an `OZOSchedule` directly, load the module with `using module OZOTaskScheduler`.

## Examples

### Example 1: List the schedules of a task

```powershell
(Get-OZOScheduledTask -TaskName "Example Scheduled Task").OZOSchedules |
    Format-Table -Property WeekDay, StartTime, RandomDelay, Valid
```

This example lists the weekday, start time and random delay of each weekly trigger, and whether each one is valid.

## Remarks

- The constructor takes an object with `WeekDay`, `StartTime` and `RandomDelay` properties, such as one entry of the `Schedules` list in a [task definition](about_OZOTaskDefinition.md#schedules), and sets `Valid` by calling `Validates()`.
- A schedule is valid when `WeekDay` is a day name from Sunday to Saturday, `StartTime` can be converted to a `DateTime`, and `RandomDelay` is from 0 to `RandomDelayMax` (3600) seconds.
- A `RandomDelay` that isn't a number, such as `"abc"`, is stored as -1, so the schedule is invalid. A missing or empty `RandomDelay` is 0, and a number with a fraction is rounded to a whole number of seconds.
- A UTC `StartTime` that PowerShell 7's `ConvertFrom-Json` has turned into a `DateTime` is converted to local time before it's stored, as Windows PowerShell 5.1 does. The constructor converts `RandomDelay` and `StartTime` with the hidden static methods of [OZOOnceDateTime](OZOOnceDateTime.md#methods).
- When a task is registered, invalid schedules are skipped, as long as at least one schedule is valid.
- When a task is read from Task Scheduler, a weekly trigger that covers several days becomes one `OZOSchedule` per day, and `StartTime` is formatted as `h:mm tt` in the invariant culture, for example `8:00 PM`, whatever the computer's culture. The value can therefore be used in a definition on any computer.

## Constructors

| Name | Description |
|------|-------------|
| `OZOSchedule(Object)` | Creates a schedule from an object with `WeekDay`, `StartTime` and `RandomDelay` properties, and validates it. |

## Properties

| Name | Type | Description |
|------|------|-------------|
| `RandomDelay` | Int32 | The maximum number of seconds by which the start time is randomly delayed. |
| `RandomDelayMax` | Int32 | The largest allowed `RandomDelay`: 3600 seconds. |
| `StartTime` | String | The time of day the task starts. |
| `Valid` | Boolean | True if the schedule passed validation when it was created. |
| `WeekDay` | String | The day of the week the task runs on. |
| `Weekdays` | List[String] | (Hidden) The allowed `WeekDay` values, Sunday to Saturday. |

## Methods

| Name | Description |
|------|-------------|
| `Validates()` | Returns True if `WeekDay`, `StartTime` and `RandomDelay` are all valid. |

## Related Links

- [OZOTask](OZOTask.md)
- [OZOOnceDateTime](OZOOnceDateTime.md)
- [about_OZOTaskDefinition](about_OZOTaskDefinition.md)
