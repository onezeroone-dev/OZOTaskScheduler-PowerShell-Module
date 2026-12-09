#Requires -RunAsAdministrator
# Copyright (C) 2026 Andy Lievertz
# This module is free software, released under the GNU General Public License,
# version 2 only (GPL-2.0-only). It comes with no warranty, to the extent permitted
# by law; see sections 11 and 12 of the licence:
# https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# SPDX-License-Identifier: GPL-2.0-only

# CLASSES
# OZOOnceDateTime class
Class OZOOnceDateTime {
    # PROPERTIES: Booleans
    [Boolean] $Valid = $false
    # PROPERTIES: Int32s
    [Int32] $RandomDelay    = 0
    [Int32] $RandomDelayMax = 3600
    # PROPERTIES: Strings
    [String] $DateTime = $null
    # METHODS: Constructor method
    OZOOnceDateTime($OnceDateTime) {
        # Set properties; convert a UTC date to local time, and a RandomDelay that isn't a number to -1 so that Validates rejects it
        $this.DateTime    = [OZOOnceDateTime]::ConvertToLocalTime($OnceDateTime.DateTime)
        $this.RandomDelay = [OZOOnceDateTime]::ConvertToRandomDelay($OnceDateTime.RandomDelay)
        # Call Validates to set Valid
        $this.Valid = $this.Validates()
    }
    # METHODS: ConvertToLocalTime static method
    Hidden static [Object] ConvertToLocalTime([Object]$Value) {
        # Determine if Value is a UTC DateTime; PowerShell 7's ConvertFrom-Json turns ISO 8601 strings into DateTime objects, and a UTC one loses its Z as a string and is then read as local time
        If ($Value -is [DateTime] -And $Value.Kind -eq [DateTimeKind]::Utc) {
            # Value is a UTC DateTime; return the same moment in local time
            return $Value.ToLocalTime()
        }
        # Return any other value unchanged
        return $Value
    }
    # METHODS: ConvertToRandomDelay static method
    Hidden static [Int32] ConvertToRandomDelay([Object]$Value) {
        # Determine if Value is null
        If ($null -eq $Value) {
            # Value is null; a missing RandomDelay is 0, as in earlier versions
            return 0
        }
        # Convert Value to a whole number of seconds, as assigning it to an Int32 property does
        $Delay = $Value -As [Int32]
        # Determine if Value couldn't be converted
        If ($null -eq $Delay) {
            # Value couldn't be converted; return -1, which is outside the allowed range, so that Validates rejects it instead of the constructor throwing
            return -1
        }
        # Return
        return $Delay
    }
    # METHODS: Validates method
    [Boolean] Validates() {
        # Control variable
        [Boolean] $Return = $true
        # Determine if RandomDelay is outside of range
        If ($this.RandomDelay -lt 0 -Or $this.RandomDelay -gt $this.RandomDelayMax) {
            # RandomDelay is outside of range
            $Return = $false
        }
        # Determine if DateTime cannot be expressed as a DateTime
        If ([Boolean]($this.DateTime -As [DateTime]) -eq $false) {
            # DateTime cannot be expressed as a DateTime
            $Return = $false
        } Else {
            # DateTime can be expressed as a DateTime; determine if DateTime is in the past
            If ([DateTime]$this.DateTime -lt (Get-Date)) {
                # DateTime is in the past
                $Return = $false
            }
        }
        # Return
        return $Return
    }
    # METHODS: IsExpired method
    Hidden [Boolean] IsExpired() {
        # Return true if DateTime is a date in the past and RandomDelay is in range, so the past date is the only problem
        return ([Boolean]($this.DateTime -As [DateTime]) -eq $true -And [DateTime]$this.DateTime -lt (Get-Date) -And $this.RandomDelay -ge 0 -And $this.RandomDelay -le $this.RandomDelayMax)
    }
}
# OZOSchedule class
Class OZOSchedule {
    # PROPERTIES: Booleans
    [Boolean] $Valid = $false
    # PROPERTIES: Int32s
    [Int32] $RandomDelay    = 0
    [Int32] $RandomDelayMax = 3600
    # PROPERTIES: Strings
    [String] $StartTime = $null
    [String] $WeekDay   = $null
    # PROPERTIES: Hidden String Lists
    Hidden [System.Collections.Generic.List[String]] $Weekdays = @("Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday")
    # METHODS: Constructor method
    OZOSchedule($Schedule) {
        # Set properties; convert a RandomDelay that isn't a number to -1 so that Validates rejects it, and a UTC start time to local time
        $this.RandomDelay = [OZOOnceDateTime]::ConvertToRandomDelay($Schedule.RandomDelay)
        $this.StartTime   = [OZOOnceDateTime]::ConvertToLocalTime($Schedule.StartTime)
        $this.WeekDay     = $Schedule.WeekDay
        # Call Validates to set Valid
        $this.Valid = $this.Validates()
    }
    # METHODS: Validates method
    [Boolean] Validates() {
        # Control variable
        [Boolean] $Return = $true
        # Determine if RandomDelay is outside of range
        If ($this.RandomDelay -lt 0 -Or $this.RandomDelay -gt $this.RandomDelayMax) {
            # RandomDelay is outside of range
            $Return = $false
        }
        # Determine if StartTime cannot be expressed as a DateTime
        If ([Boolean]($this.StartTime -As [DateTime]) -eq $false) {
            # StartTime cannot be expressed as a DateTime
            $Return = $false
        }
        # Determine if WeekDay is not found in WeekDays
        If ($this.WeekDays -NotContains $this.WeekDay) {
            # WeekDay is not found in WeekDays
            $Return = $false
        }
        # Return
        return $Return
    }
}
# OZOTask class
Class OZOTask {
    # PROPERTIES: Booleans
    [Boolean] $Disabled  = $false
    [Boolean] $Scheduled = $false
    [Boolean] $Once      = $false
    [Boolean] $AtReboot  = $false
    [Boolean] $AtLogon   = $false
    # PROPERTIES: OZOOnceDateTimes
    [OZOOnceDateTime] $OnceDateTime = $null
    # PROPERTIES: Hidden PSCustomObjects
    Hidden [PSCustomObject] $ozoLogger = $null
    # PROPERTIES: Hidden Booleans
    Hidden [Boolean] $DefaultSettingsApplied = $false
    # PROPERTIES: Hidden Strings
    Hidden [String] $TaskPath = $null
    # PROPERTIES: PSCustomObjects
    [PSCustomObject] $Settings  = $null
    # PROPERTIES: OZOSchedule Lists
    [System.Collections.Generic.List[OZOSchedule]] $OZOSchedules = @()
    # PROPERTIES: Strings
    [String] $Name       = $null
    [String] $Script     = $null
    [String] $Parameters = $null
    [String] $Directory  = $null
    [String] $User       = $null
    # PROPERTIES: String Lists
    [System.Collections.Generic.List[String]] $Compatibilities = @("At","V1","Vista","Win7","Win8")
    [System.Collections.Generic.List[String]] $MultipleInstancesValues = @("IgnoreNew","Parallel","Queue")
    # METHODS: Constructor method (by name; populates from an existing task)
    OZOTask([String]$Name) {
        # Set properties
        $this.Name = $Name
        # Create a logger object
        $this.ozoLogger = (New-OZOLogger)
        # Get the task, if its name is unique; this is the only Task Scheduler lookup
        $ScheduledTask = $this.ResolveTask()
        # Determine if the task was found
        If ($null -ne $ScheduledTask) {
            # Task was found; populate from it
            $this.PopulateFromTask($ScheduledTask)
        }
    }
    # METHODS: Constructor method (full definition)
    OZOTask([String]$Name,[String]$Script,[String]$Parameters,[String]$Directory,[Boolean]$Disabled,[PSCustomObject]$Settings,[String]$User,[Boolean]$AtLogon,[Boolean]$AtReboot,[Boolean]$Once,[PSCustomObject]$OnceDateTime,[Boolean]$Scheduled,[System.Collections.Generic.List[PSCustomObject]]$Schedules) {
        # Set properties
        $this.Name       = $Name
        $this.Script     = $Script
        $this.Parameters = $Parameters
        $this.Directory  = $Directory
        $this.Disabled   = $Disabled
        $this.Settings   = $Settings
        $this.User       = $User
        $this.AtLogon    = $AtLogon
        $this.AtReboot   = $AtReboot
        $this.Once       = $Once
        $this.Scheduled  = $Scheduled
        # Create a logger object
        $this.ozoLogger = (New-OZOLogger)
        # Iterate over Schedules
        ForEach ($Schedule in $Schedules) {
            # Instantiate an OZOSchedule object and add it to OZOSchedules
            $this.OZOSchedules.Add(([OZOSchedule]::new($Schedule)))
        }
        # Determine if Once is set
        If ($this.Once -eq $true) {
            # Once is set; instantiate the OnceDateTime object
            $this.OnceDateTime = [OZOOnceDateTime]::new($OnceDateTime)
        }
    }
    # METHODS: Validates method
    [Boolean] Validates() {
        # Control variable
        [Boolean] $Return = $true
        # Determine if the Name property is null or empty
        If ([String]::IsNullOrEmpty($this.Name) -eq $true) {
            # Name is null or empty; log an error
            $this.ozoLogger.Write("Missing value for Name.","Error")
            $Return = $false
        } Else {
            # Determine if the Script property is null or empty
            If ([String]::IsNullOrEmpty($this.Script) -eq $true) {
                # Script is null or empty; log an error
                $this.ozoLogger.Write(($this.Name + " Script value is missing."),"Error")
                $Return = $false
            } Else {
                # Determine if the script is a file; the path is literal, so wildcard characters in it are ordinary characters
                If ((Test-Path -LiteralPath $this.Script -PathType Leaf) -eq $true) {
                    # Script is a file; determine if the path is relative
                    If ([System.IO.Path]::IsPathRooted($this.Script) -eq $false) {
                        # Path is relative; replace it with the full path, because a task doesn't run in the current folder
                        $this.Script = (Resolve-Path -LiteralPath $this.Script).ProviderPath
                    }
                    # Determine if Directory is null or empty
                    If ([String]::IsNullOrEmpty($this.Directory)) {
                        # Directory is null or empty; set to parent of script
                        $this.Directory = (Split-Path -Path $this.Script -Parent)
                    }
                # ElseIf determine if the script is a folder
                } ElseIf ((Test-Path -LiteralPath $this.Script -PathType Container) -eq $true) {
                    # Script is a folder; log an error
                    $this.ozoLogger.Write(($this.Name + " Script value '" + $this.Script + "' is a folder, not a file."),"Error")
                    $Return = $false
                } Else {
                    # Script does not exist; log an error
                    $this.ozoLogger.Write(($this.Name + " script does not exist."),"Error")
                    $Return = $false
                }
            }
            # Determine if Scheduled is set and no schedule is valid
            If ($this.Scheduled -eq $true -And ($this.OZOSchedules | Where-Object {$_.Valid -eq $true}).Count -eq 0) {
                # Scheduled is set and no schedule is valid; log an error
                $this.ozoLogger.Write(($this.Name + " Scheduled is enabled but no valid schedules were found."),"Error")
                $Return = $false
            }
            # Determine if Once is true and OnceDateTime is null
            If ($this.Once -eq $true -And $null -eq $this.OnceDateTime) {
                # Once is true and OnceDateTime is null; log an error
                $this.ozoLogger.Write(($this.Name + " Once is enabled but OnceDateTime is null."),"Error")
                $Return = $false
            }
            # Determine if Once is true and OnceDateTime is invalid
            If ($this.Once -eq $true -And $null -ne $this.OnceDateTime -And $this.OnceDateTime.Valid -eq $false) {
                # Once is true and OnceDateTime is invalid; determine if the only problem is a date in the past and a startup or weekly trigger will still be created
                If ($this.OnceDateTime.IsExpired() -eq $true -And ($this.AtReboot -eq $true -Or ($this.Scheduled -eq $true -And @($this.OZOSchedules | Where-Object {$_.Valid -eq $true}).Count -gt 0))) {
                    # Date is in the past and another trigger remains; log a warning (GetRegistrationParameters skips the invalid one-time trigger)
                    $this.ozoLogger.Write(($this.Name + " OnceDateTime '" + $this.OnceDateTime.DateTime + "' is in the past, so the one-time trigger will be skipped."),"Warning")
                } Else {
                    # OnceDateTime can't be used and no other trigger remains, or it isn't a valid date; log an error
                    $this.ozoLogger.Write(($this.Name + " Once is enabled but OnceDateTime is not valid."),"Error")
                    $Return = $false
                }
            }
            # Determine if no triggers are set
            If ($this.AtLogon -eq $false -And $this.Scheduled -eq $false -And $this.Once -eq $false -And $this.AtReboot -eq $false) {
                # No triggers are set; log an error
                $this.ozoLogger.Write(($this.Name + " No triggers are set."),"Error")
                $Return = $false
            }
            # Determine if AtLogon is set and any other trigger is set
            If ($this.AtLogon -eq $true -And ($this.Scheduled -eq $true -Or $this.Once -eq $true -Or $this.AtReboot -eq $true)) {
                # AtLogon and another trigger are set; log a warning that the logon trigger will not be created
                $this.ozoLogger.Write(($this.Name + " AtLogon is enabled but Scheduled, Once or AtReboot is also set, so the logon trigger won't be created."),"Warning")
            }
            # Determine if Settings is null
            If ($null -eq $this.Settings) {
                # Settings is null; record that the module defaults are applied, then set them
                $this.DefaultSettingsApplied = $true
                $this.Settings = [PSCustomObject]@{
                    AllowDemandStart             = $true
                    AllowHardTerminate           = $true
                    AllowStartOnRemoteAppSession = $true
                    Compatibility                = "Win8"
                    DeleteExpiredTaskAfter       = "PT0S"
                    DisallowStartIfOnBatteries   = $false
                    DontStopIfGoingOnBatteries   = $true
                    ExecutionTimeLimit           = "PT0S"
                    Hidden                       = $false
                    IdleSettings = [PSCustomObject]@{
                        StopOnIdleEnd = $false
                        RestartOnIdle = $false
                    }
                    MultipleInstances            = "IgnoreNew"
                    Priority                      = "Normal"
                    RunOnlyIfNetworkAvailable     = $false
                    WakeToRun                     = $false
                }
            }
            # Determine if Compatibility is missing or not found in Compatibilities
            If ($this.Compatibilities -NotContains $this.Settings.Compatibility) {
                # Compatibility is missing or not found in Compatibilities; set it to Win8, adding the key if the Settings object doesn't have it
                $this.Settings | Add-Member -NotePropertyName "Compatibility" -NotePropertyValue "Win8" -Force
            }
            # Determine if MultipleInstances is set and not found in MultipleInstancesValues
            If ([String]::IsNullOrEmpty($this.Settings.MultipleInstances) -eq $false -And $this.MultipleInstancesValues -NotContains $this.Settings.MultipleInstances) {
                # MultipleInstances is set to an unsupported value; log a warning and clear it so the default is used
                $this.ozoLogger.Write(($this.Name + " Settings.MultipleInstances value '" + $this.Settings.MultipleInstances + "' is not supported and will be ignored."), "Warning")
                $this.Settings.MultipleInstances = $null
            }
            # Determine if Directory is null or empty and Script is set
            If ([String]::IsNullOrEmpty($this.Directory) -And [String]::IsNullOrEmpty($this.Script) -eq $false) {
                # Directory is null or empty and Script is set; set Directory to the parent of the script
                $this.Directory = (Split-Path -Path $this.Script -Parent)
            }
        }
        # Return
        return $Return
    }
    # METHODS: Exists method
    [Boolean] Exists() {
        # Return true if a task with this name is registered in any folder
        return ($this.FindTasks().Count -gt 0)
    }
    # METHODS: FindTasks method
    Hidden [Object[]] FindTasks() {
        # Local variables
        [String] $LiteralName = $this.Name
        # Determine if Name is null or empty
        If ([String]::IsNullOrEmpty($LiteralName) -eq $true) {
            # Name is null or empty; return an empty list, since no task can match
            return @()
        }
        # Get the tasks with this exact name in every folder; escape wildcard characters so the name isn't treated as a pattern, and compare names exactly as well
        return @(Get-ScheduledTask -TaskName ([WildcardPattern]::Escape($LiteralName)) -ErrorAction SilentlyContinue | Where-Object {$_.TaskName -eq $LiteralName})
    }
    # METHODS: ResolveTask method
    Hidden [Object] ResolveTask() {
        # Get the tasks with this exact name in every folder
        [Object[]] $Tasks = $this.FindTasks()
        # Determine if the name exists in more than one folder
        If ($Tasks.Count -gt 1) {
            # Name exists in more than one folder; log an error and return null so that no task is changed
            $this.ozoLogger.Write(($this.Name + " exists in more than one Task Scheduler folder (" + (($Tasks | ForEach-Object {$_.TaskPath}) -join ", ") + "), so no change was made. Task names must be unique to be managed by this module."),"Error")
            # Return
            return $null
        }
        # Determine if exactly one task was found
        If ($Tasks.Count -eq 1) {
            # One task was found; remember its folder and return it
            $this.TaskPath = $Tasks[0].TaskPath
            # Return
            return $Tasks[0]
        }
        # No task was found; return null
        return $null
    }
    # METHODS: IsResolved method
    Hidden [Boolean] IsResolved() {
        # Return true if the task was found by name in exactly one folder when the object was created
        return ([String]::IsNullOrEmpty($this.TaskPath) -eq $false)
    }
    # METHODS: GetExistingTask method
    Hidden [Void] GetExistingTask() {
        # Get the task, if its name is unique
        $ScheduledTask = $this.ResolveTask()
        # Determine if the task was found
        If ($null -ne $ScheduledTask) {
            # Task was found; populate from it
            $this.PopulateFromTask($ScheduledTask)
        } Else {
            # Task wasn't found in exactly one folder; log an error
            $this.ozoLogger.Write(("Failed to get the " + $this.Name + " task: no task with that name was found in exactly one Task Scheduler folder."), "Error")
        }
    }
    # METHODS: PopulateFromTask method
    Hidden [Void] PopulateFromTask([Object]$ScheduledTask) {
        # Determine if the task is not null
        If ($null -ne $ScheduledTask) {
            # Task is not null; populate Disabled
            $this.Disabled = -Not [Boolean]$ScheduledTask.Settings.Enabled
            # Populate Settings
            $this.Settings = [PSCustomObject]@{
                AllowDemandStart             = [Boolean]$ScheduledTask.Settings.AllowDemandStart
                AllowHardTerminate           = [Boolean]$ScheduledTask.Settings.AllowHardTerminate
                AllowStartOnRemoteAppSession = -Not [Boolean]$ScheduledTask.Settings.DisallowStartOnRemoteAppSession
                Compatibility                = [String]$ScheduledTask.Settings.Compatibility
                DeleteExpiredTaskAfter       = [String]$ScheduledTask.Settings.DeleteExpiredTaskAfter
                DisallowStartIfOnBatteries   = [Boolean]$ScheduledTask.Settings.DisallowStartIfOnBatteries
                DontStopIfGoingOnBatteries   = -Not [Boolean]$ScheduledTask.Settings.StopIfGoingOnBatteries
                ExecutionTimeLimit           = [String]$ScheduledTask.Settings.ExecutionTimeLimit
                Hidden                       = [Boolean]$ScheduledTask.Settings.Hidden
                IdleSettings                 = [PSCustomObject]@{
                    StopOnIdleEnd = [Boolean]$ScheduledTask.Settings.IdleSettings.StopOnIdleEnd
                    RestartOnIdle = [Boolean]$ScheduledTask.Settings.IdleSettings.RestartOnIdle
                }
                MultipleInstances            = [String]$ScheduledTask.Settings.MultipleInstances
                Priority                     = [Int32]$ScheduledTask.Settings.Priority
                RunOnlyIfNetworkAvailable    = [Boolean]$ScheduledTask.Settings.RunOnlyIfNetworkAvailable
                WakeToRun                    = [Boolean]$ScheduledTask.Settings.WakeToRun
            }
            # Populate User (handling user will be introduced in a future update)
            #$this.User = [String]$ScheduledTask.Principal.UserId
            # Get the first action; it holds Directory, Script and Parameters
            $Action = $ScheduledTask.Actions | Select-Object -First 1
            # Determine if Action is not null
            If ($null -ne $Action) {
                # Action is not null; set Directory
                $this.Directory = [String]$Action.WorkingDirectory
                # Determine if the action is a PowerShell executable
                If ($Action.Execute -match 'powershell\.exe$') {
                    # Action is a PowerShell executable; match the script and parameters
                    $ActionMatch = [Regex]::Match([String]$Action.Arguments, '-File\s+"(?<Script>[^"]+)"\s*(?<Parameters>.*)$')
                    # Determine if the PowerShell action matches the expected format
                    If ($ActionMatch.Success) {
                        # PowerShell action matches the expected format
                        $this.Script = $ActionMatch.Groups['Script'].Value
                        $this.Parameters = $ActionMatch.Groups['Parameters'].Value
                    } Else {
                        # PowerShell action does not match the expected format; log a warning
                        $this.ozoLogger.Write(($this.Name + " uses an unsupported PowerShell action format."), "Warning")
                    }
                # ElseIf determine if the action is a CMD executable
                } ElseIf ($Action.Execute -match 'cmd\.exe$') {
                    # Action is a CMD executable; match the script and parameters in the current format, /Q /S /C ""<Script>" <Parameters>"
                    $ActionMatch = [Regex]::Match([String]$Action.Arguments, '^/Q\s+/S\s+/C\s+""(?<Script>[^"]+)" ?(?<Parameters>.*)"$')
                    # Determine if the action doesn't match the current format
                    If ($ActionMatch.Success -eq $false) {
                        # Action doesn't match the current format; match the format of version 1.1.0 and earlier, /Q /C "<Script>" <Parameters>
                        $ActionMatch = [Regex]::Match([String]$Action.Arguments, '/Q\s+/C\s+"(?<Script>[^"]+)"\s*(?<Parameters>.*)$')
                    }
                    # Determine if the CMD action matches the expected format
                    If ($ActionMatch.Success) {
                        # CMD action matches the expected format
                        $this.Script = $ActionMatch.Groups['Script'].Value
                        $this.Parameters = $ActionMatch.Groups['Parameters'].Value
                    } Else {
                        # CMD action does not match the expected format; log a warning
                        $this.ozoLogger.Write(($this.Name + " uses an unsupported CMD action format."), "Warning")
                    }
                } Else {
                    # Action is an unsupported executable; log a warning
                    $this.ozoLogger.Write(($this.Name + " uses an unsupported action executable."), "Warning")
                }
            }
            # Reset trigger state before mapping supported Task Scheduler triggers
            $this.AtLogon = $false
            $this.AtReboot = $false
            $this.Once = $false
            $this.OnceDateTime = $null
            $this.Scheduled = $false
            $this.OZOSchedules.Clear()
            # Iterate over the triggers to map them to properties
            ForEach ($Trigger in $ScheduledTask.Triggers) {
                # Set default RandomDelay to 0
                $RandomDelay = 0
                # Determine if the trigger has a RandomDelay
                If ([String]::IsNullOrEmpty([String]$Trigger.RandomDelay) -eq $false) {
                    # Trigger has a RandomDelay; convert it to seconds
                    $RandomDelay = [Int32][System.Xml.XmlConvert]::ToTimeSpan([String]$Trigger.RandomDelay).TotalSeconds
                }
                # Switch on the trigger's CimClassName to map to properties
                Switch ($Trigger.CimClass.CimClassName) {
                    'MSFT_TaskWeeklyTrigger' {
                        # Trigger is MSFT_TaskWeeklyTrigger; set Scheduled to true
                        $this.Scheduled = $true
                        # Set StartTime from the trigger's StartBoundary; format it in the invariant culture so it reads back the same on every computer
                        $StartTime = ([DateTime]$Trigger.StartBoundary).ToString("h:mm tt", [System.Globalization.CultureInfo]::InvariantCulture)
                        # Define the weekdays and their DaysOfWeek bit values
                        $Weekdays = @(
                            [PSCustomObject]@{ Name = "Sunday";    Value = 1  },
                            [PSCustomObject]@{ Name = "Monday";    Value = 2  },
                            [PSCustomObject]@{ Name = "Tuesday";   Value = 4  },
                            [PSCustomObject]@{ Name = "Wednesday"; Value = 8  },
                            [PSCustomObject]@{ Name = "Thursday";  Value = 16 },
                            [PSCustomObject]@{ Name = "Friday";    Value = 32 },
                            [PSCustomObject]@{ Name = "Saturday";  Value = 64 }
                        )
                        # Iterate over Weekdays
                        ForEach ($Weekday in $Weekdays) {
                            # Determine if the weekday is in the trigger's DaysOfWeek
                            If (([Int32]$Trigger.DaysOfWeek -band $Weekday.Value) -ne 0) {
                                # Weekday is in DaysOfWeek; add an OZOSchedule for it
                                $this.OZOSchedules.Add([OZOSchedule]::new([PSCustomObject]@{
                                    WeekDay = $Weekday.Name
                                    StartTime = $StartTime
                                    RandomDelay = $RandomDelay
                                }))
                            }
                        }
                        # Break
                        break
                    }
                    'MSFT_TaskTimeTrigger' {
                        # Trigger is MSFT_TaskTimeTrigger; set Once to true
                        $this.Once = $true
                        # Create an OZOOnceDateTime object and set it to OnceDateTime
                        $this.OnceDateTime = [OZOOnceDateTime]::new([PSCustomObject]@{
                            DateTime = ([DateTime]$Trigger.StartBoundary).ToString("o")
                            RandomDelay = $RandomDelay
                        })
                        # Break
                        break
                    }
                    'MSFT_TaskBootTrigger' {
                        # Trigger is MSFT_TaskBootTrigger; set AtReboot to true
                        $this.AtReboot = $true
                        # Break
                        break
                    }
                    'MSFT_TaskLogonTrigger' {
                        # Trigger is MSFT_TaskLogonTrigger; set AtLogon to true
                        $this.AtLogon = $true
                        # Break
                        break
                    }
                    Default {
                        # Trigger is an unsupported type; log a warning
                        $this.ozoLogger.Write(($this.Name + " uses an unsupported trigger type: " + $Trigger.CimClass.CimClassName + "."), "Warning")
                        # Break
                        break
                    }
                }
            }
        }
    }
    # METHODS: GetPriorityValue method
    Hidden [Int32] GetPriorityValue() {
        # Local variables
        [Int32] $Priority = 7
        [Int32] $ParsedPriority = 0
        # Determine if Priority can be parsed as an integer
        If ([Int32]::TryParse([String]$this.Settings.Priority, [ref]$ParsedPriority) -eq $true) {
            # Priority is an integer; use it
            $Priority = $ParsedPriority
        # ElseIf determine if Priority is the friendly value "Normal"
        } ElseIf ([String]$this.Settings.Priority -eq "Normal") {
            # Priority is "Normal"; use the default value
            $Priority = 7
        # ElseIf determine if Priority is set to an unrecognized value
        } ElseIf ($null -ne $this.Settings.Priority) {
            # Priority is set to an unrecognized value; log a warning and use the default value
            $this.ozoLogger.Write(($this.Name + " Settings.Priority value '" + $this.Settings.Priority + "' is not recognized; using 7."), "Warning")
        }
        # Determine if Priority is outside of the supported range
        If ($Priority -lt 0 -Or $Priority -gt 10) {
            # Priority is outside of the supported range; log a warning and use the default value
            $this.ozoLogger.Write(($this.Name + " Settings.Priority value " + $Priority + " is outside the supported range (0-10); using 7."), "Warning")
            $Priority = 7
        }
        # Return
        return $Priority
    }
    # METHODS: GetSettingsParameters method
    Hidden [Hashtable] GetSettingsParameters() {
        # Control variable; Compatibility and StartWhenAvailable are always set
        [Hashtable] $SettingsParameters = @{
            Compatibility      = $this.Settings.Compatibility
            StartWhenAvailable = $true
        }
        # Determine if AllowDemandStart is false
        If ($this.Settings.AllowDemandStart -eq $false) {
            # AllowDemandStart is false; set DisallowDemandStart
            $SettingsParameters.DisallowDemandStart = $true
        }
        # Determine if AllowHardTerminate is false
        If ($this.Settings.AllowHardTerminate -eq $false) {
            # AllowHardTerminate is false; set DisallowHardTerminate
            $SettingsParameters.DisallowHardTerminate = $true
        }
        # Determine if AllowStartOnRemoteAppSession is false
        If ($this.Settings.AllowStartOnRemoteAppSession -eq $false) {
            # AllowStartOnRemoteAppSession is false; set DisallowStartOnRemoteAppSession
            $SettingsParameters.DisallowStartOnRemoteAppSession = $true
        }
        # Determine if DeleteExpiredTaskAfter is set
        If ([String]::IsNullOrEmpty($this.Settings.DeleteExpiredTaskAfter) -eq $false) {
            # DeleteExpiredTaskAfter is set; determine if it is not zero (PT0S)
            If ($this.Settings.DeleteExpiredTaskAfter -ne "PT0S") {
                # DeleteExpiredTaskAfter is not zero; try to convert it to a TimeSpan
                Try {
                    $SettingsParameters.DeleteExpiredTaskAfter = [System.Xml.XmlConvert]::ToTimeSpan([String]$this.Settings.DeleteExpiredTaskAfter)
                    # Success
                } Catch {
                    # Failure; log a warning
                    $this.ozoLogger.Write(($this.Name + " Settings.DeleteExpiredTaskAfter value '" + $this.Settings.DeleteExpiredTaskAfter + "' is not a valid duration and will be ignored."), "Warning")
                }
            }
        }
        # Determine if DisallowStartIfOnBatteries is false
        If ($this.Settings.DisallowStartIfOnBatteries -eq $false) {
            # DisallowStartIfOnBatteries is false; set AllowStartIfOnBatteries
            $SettingsParameters.AllowStartIfOnBatteries = $true
        }
        # Determine if DontStopIfGoingOnBatteries is true
        If ($this.Settings.DontStopIfGoingOnBatteries -eq $true) {
            # DontStopIfGoingOnBatteries is true; set DontStopIfGoingOnBatteries
            $SettingsParameters.DontStopIfGoingOnBatteries = $true
        }
        # Determine if ExecutionTimeLimit is set
        If ([String]::IsNullOrEmpty($this.Settings.ExecutionTimeLimit) -eq $false) {
            # ExecutionTimeLimit is set; try to convert it to a TimeSpan
            Try {
                $SettingsParameters.ExecutionTimeLimit = [System.Xml.XmlConvert]::ToTimeSpan([String]$this.Settings.ExecutionTimeLimit)
                # Success
            } Catch {
                # Failure; log a warning
                $this.ozoLogger.Write(($this.Name + " Settings.ExecutionTimeLimit value '" + $this.Settings.ExecutionTimeLimit + "' is not a valid duration and will be ignored."), "Warning")
            }
        }
        # Determine if Hidden is true
        If ($this.Settings.Hidden -eq $true) {
            # Hidden is true; set Hidden
            $SettingsParameters.Hidden = $true
        }
        # Determine if IdleSettings is set and StopOnIdleEnd is false
        If ($null -ne $this.Settings.IdleSettings -And $this.Settings.IdleSettings.StopOnIdleEnd -eq $false) {
            # StopOnIdleEnd is false; set DontStopOnIdleEnd
            $SettingsParameters.DontStopOnIdleEnd = $true
        }
        # Determine if IdleSettings is set and RestartOnIdle is true
        If ($null -ne $this.Settings.IdleSettings -And $this.Settings.IdleSettings.RestartOnIdle -eq $true) {
            # RestartOnIdle is true; set RestartOnIdle
            $SettingsParameters.RestartOnIdle = $true
        }
        # Determine if MultipleInstances is set
        If ([String]::IsNullOrEmpty($this.Settings.MultipleInstances) -eq $false) {
            # MultipleInstances is set; pass it through
            $SettingsParameters.MultipleInstances = $this.Settings.MultipleInstances
        }
        # Determine if Priority is set
        If ($null -ne $this.Settings.Priority) {
            # Priority is set; call GetPriorityValue to resolve it
            $SettingsParameters.Priority = $this.GetPriorityValue()
        }
        # Determine if RunOnlyIfNetworkAvailable is true
        If ($this.Settings.RunOnlyIfNetworkAvailable -eq $true) {
            # RunOnlyIfNetworkAvailable is true; set RunOnlyIfNetworkAvailable
            $SettingsParameters.RunOnlyIfNetworkAvailable = $true
        }
        # Determine if WakeToRun is true
        If ($this.Settings.WakeToRun -eq $true) {
            # WakeToRun is true; set WakeToRun
            $SettingsParameters.WakeToRun = $true
        }
        # Return
        return $SettingsParameters
    }
    # METHODS: AddTask method
    [Void] AddTask() {
        # Determine if the task does not exist and is valid
        If ($this.Exists() -eq $false -And $this.Validates() -eq $true) {
            # Task does not exist and is valid; register it
            $null = $this.RegisterTask($false)
        }
    }
    # METHODS: GetRegistrationParameters method
    Hidden [Hashtable] GetRegistrationParameters() {
        # Local variables
        [System.Collections.Generic.List[Microsoft.Management.Infrastructure.CimInstance]] $Triggers = @()
        $ActionParameters = @{}
        $SettingsParameters = @{}
        $ScheduledTaskParameters = @{}
        # Build the action, settings and triggers; the definition has already been validated
        ## ACTION PARAMETERS
        # Get the System32 folder; the actions name powershell.exe and cmd.exe by full path, expanded now, so they depend neither on the search path nor on an environment variable that the task's account could change
        [String] $SystemFolder = [Environment]::GetFolderPath("System")
        # Determine if the script is a PowerShell script
        If ([System.IO.Path]::GetExtension($this.Script) -eq ".ps1") {
            # Script is PowerShell; set action parameters for powershell.exe
            $ActionParameters = @{
                Execute = (Join-Path -Path $SystemFolder -ChildPath "WindowsPowerShell\v1.0\powershell.exe")
                Argument = ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "' + $this.Script + '" ' + $this.Parameters)
                WorkingDirectory = $this.Directory
            }
        } Else {
            # Script is not PowerShell; set action parameters for cmd.exe, with /S and the whole command in one pair of outer quotes, which are the only quotes cmd removes, so a script path with spaces stays whole even when Parameters holds quotes
            $ActionParameters = @{
                Execute = (Join-Path -Path $SystemFolder -ChildPath "cmd.exe")
                Argument = ('/Q /S /C ""' + $this.Script + '" ' + $this.Parameters + '"')
                WorkingDirectory = $this.Directory
            }
        }
        ## SETTINGS PARAMETERS
        # Build settings parameters from Settings
        $SettingsParameters = $this.GetSettingsParameters()
        # Determine if Disabled is set
        If ($this.Disabled -eq $true) {
            # Disabled is set; add the Disable parameter
            $SettingsParameters.Disable = $true
        }
        ## TRIGGERS AND SCHEDULED TASK PARAMETERS
        # Determine if at least one of Scheduled, Once or AtReboot is true
        If ($this.Scheduled -eq $true -Or $this.Once -eq $true -Or $this.AtReboot -eq $true) {
            # At least one of Scheduled, Once or AtReboot is true; determine if Scheduled is true and at least one schedule is valid
            If ($this.Scheduled -eq $true -And ($this.OZOSchedules | Where-Object {$_.Valid -eq $true}).Count -gt 0) {
                # Scheduled is true and at least one schedule is valid; iterate over the valid schedules
                ForEach ($Schedule in ($this.OZOSchedules | Where-Object {$_.Valid -eq $true})) {
                    # Try to create a weekly trigger and add it to Triggers
                    Try {
                        $Triggers.Add((New-ScheduledTaskTrigger -Weekly -DaysOfWeek $Schedule.Weekday -At $Schedule.StartTime -RandomDelay (New-TimeSpan -Start ([DateTime]$Schedule.StartTime) -End (([DateTime]$Schedule.StartTime).AddSeconds($Schedule.RandomDelay)))))
                        # Success
                    } Catch {
                        # Failure; log an error
                        $this.ozoLogger.Write(("Failed to add schedule for weekday " + $Schedule.Weekday + " with start time " + $Schedule.StartTime + " and random delay " + $Schedule.RandomDelay + " with error " + $_.Exception.Message + "."),"Error")
                    }
                }
            }
            # Determine if Once is true and OnceDateTime is valid
            If ($this.Once -eq $true -And $null -ne $this.OnceDateTime -And $this.OnceDateTime.Valid -eq $true) {
                # Once is true and OnceDateTime is valid; try to create a one-time trigger
                Try {
                    $Triggers.Add((New-ScheduledTaskTrigger -Once -At $this.OnceDateTime.DateTime -RandomDelay (New-TimeSpan -Start ([DateTime]$this.OnceDateTime.DateTime) -End (([DateTime]$this.OnceDateTime.DateTime).AddSeconds($this.OnceDateTime.RandomDelay)))))
                    # Success
                } Catch {
                    # Failure; log an error
                    $this.ozoLogger.Write(("Failed to add once schedule with start time " + $this.OnceDateTime.DateTime + " and random delay " + $this.OnceDateTime.RandomDelay + " with error " + $_.Exception.Message + "."),"Error")
                }
            }
            # Determine if AtReboot is true
            If ($this.AtReboot -eq $true) {
                # AtReboot is true; create a boot trigger and add it to Triggers
                $Triggers.Add((New-ScheduledTaskTrigger -AtStartup))
            }
            # Set Register-ScheduledTask parameters, including User
            $ScheduledTaskParameters = @{
                TaskName = $this.Name
                User     = $this.User
                Action   = (New-ScheduledTaskAction @actionParameters)
                Trigger  = $Triggers
                Settings = (New-ScheduledTaskSettingsSet @settingsParameters)
            }
        # ElseIf determine if AtLogon is true and Scheduled, Once and AtReboot are false
        } ElseIf ($this.AtLogon -eq $true -And $this.Scheduled -eq $false -And $this.Once -eq $false -And $this.AtReboot -eq $false) {
            # AtLogon is the only trigger; create a logon trigger and add it to Triggers
            $Triggers.Add((New-ScheduledTaskTrigger -AtLogOn))
            # Determine if the definition doesn't set MultipleInstances itself (Settings omitted, or the key omitted or unsupported)
            If ($this.DefaultSettingsApplied -eq $true -Or [String]::IsNullOrEmpty($this.Settings.MultipleInstances) -eq $true) {
                # MultipleInstances isn't set by the definition; use Parallel, because instances are counted per task, not per user, so with IgnoreNew a second user who logs on during the first user's run gets no run
                $SettingsParameters.MultipleInstances = "Parallel"
            }
            # Set Register-ScheduledTask parameters with the Users group as principal, so the task runs unelevated as whichever user logs on; the well-known SID works in every Windows language
            $ScheduledTaskParameters = @{
                TaskName  = $this.Name
                Action    = (New-ScheduledTaskAction @actionParameters)
                Trigger   = $Triggers
                Settings  = (New-ScheduledTaskSettingsSet @settingsParameters)
                Principal = (New-ScheduledTaskPrincipal -GroupId "S-1-5-32-545" -RunLevel Limited)
            }
        }
        # Determine if DeleteExpiredTaskAfter is set
        If ($SettingsParameters.ContainsKey("DeleteExpiredTaskAfter") -eq $true) {
            # DeleteExpiredTaskAfter is set; iterate over Triggers, since registration fails unless every trigger has an EndBoundary
            ForEach ($Trigger in $Triggers) {
                # Determine if the trigger does not already have an EndBoundary
                If ([String]::IsNullOrEmpty($Trigger.EndBoundary) -eq $true) {
                    # EndBoundary is not set; set it 99 years ahead so the schedule is unchanged
                    $Trigger.EndBoundary = (Get-Date).AddYears(99).ToString("yyyy-MM-ddTHH:mm:ss", [System.Globalization.CultureInfo]::InvariantCulture)
                }
            }
        }
        # Determine if no trigger is defined
        If ($Triggers.Count -eq 0) {
            # No trigger is defined; log an error and return null
            $this.ozoLogger.Write("No triggers were defined.","Error")
            # Return
            return $null
        }
        # Return the Register-ScheduledTask parameters
        return $ScheduledTaskParameters
    }
    # METHODS: RegisterTask method
    Hidden [Boolean] RegisterTask([Boolean]$Replace) {
        # Build the Register-ScheduledTask parameters
        [Hashtable] $ScheduledTaskParameters = $this.GetRegistrationParameters()
        # Determine if the parameters couldn't be built
        If ($null -eq $ScheduledTaskParameters) {
            # Parameters couldn't be built; return false, since the reason is already logged
            return $false
        }
        # Determine if an existing task is being replaced
        If ($Replace -eq $true) {
            # Task is being replaced; overwrite it in place, in its own folder, so it is never removed first
            $ScheduledTaskParameters.Force = $true
            # Determine if the task's folder is known
            If ([String]::IsNullOrEmpty($this.TaskPath) -eq $false) {
                # Folder is known; register the task in that folder
                $ScheduledTaskParameters.TaskPath = $this.TaskPath
            }
        }
        # Try to register the task
        Try {
            $null = Register-ScheduledTask @ScheduledTaskParameters -ErrorAction Stop
            # Success; return true
            return $true
        } Catch {
            # Failure; log an error and return false
            $this.ozoLogger.Write(("Failed to register the " + $this.Name + " task with error " + $_ + "."),"Error")
            # Return
            return $false
        }
    }
    # METHODS: EnableTask method
    [Void] EnableTask() {
        # Call SetTaskEnabled to enable the task
        $null = $this.SetTaskEnabled($true)
    }
    # METHODS: DisableTask method
    [Void] DisableTask() {
        # Call SetTaskEnabled to disable the task
        $null = $this.SetTaskEnabled($false)
    }
    # METHODS: SetTaskEnabled method
    Hidden [Boolean] SetTaskEnabled([Boolean]$Enabled) {
        # Local variables
        [String] $Verb = "disable"
        # Determine if the task is to be enabled
        If ($Enabled -eq $true) {
            # Task is to be enabled; set the verb for the error message
            $Verb = "enable"
        }
        # Get the task, if its name is unique
        $ScheduledTask = $this.ResolveTask()
        # Determine if the task wasn't found
        If ($null -eq $ScheduledTask) {
            # Task wasn't found; return false
            return $false
        }
        # Try to enable or disable the task
        Try {
            # Determine if the task is to be enabled
            If ($Enabled -eq $true) {
                # Task is to be enabled; enable it
                $null = Enable-ScheduledTask -InputObject $ScheduledTask -ErrorAction Stop
            } Else {
                # Task is to be disabled; disable it
                $null = Disable-ScheduledTask -InputObject $ScheduledTask -ErrorAction Stop
            }
            # Success; return true
            return $true
        } Catch {
            # Failure; log an error and return false
            $this.ozoLogger.Write(("Failed to " + $Verb + " the " + $this.Name + " task with error " + $_ + "."),"Error")
            # Return
            return $false
        }
    }
    # METHODS: RemoveTask method
    [Void] RemoveTask() {
        # Call UnregisterTask to disable and remove the task
        $null = $this.UnregisterTask()
    }
    # METHODS: UnregisterTask method
    Hidden [Boolean] UnregisterTask() {
        # Get the task, if its name is unique
        $ScheduledTask = $this.ResolveTask()
        # Determine if the task wasn't found
        If ($null -eq $ScheduledTask) {
            # Task wasn't found; return false
            return $false
        }
        # Try to disable the task first, so it can't start while it's being removed
        Try {
            $null = Disable-ScheduledTask -InputObject $ScheduledTask -ErrorAction Stop
            # Success
        } Catch {
            # Failure; log an error and continue to remove the task
            $this.ozoLogger.Write(("Failed to disable the " + $this.Name + " task with error " + $_ + "."), "Error")
        }
        # Try to unregister the task
        Try {
            Unregister-ScheduledTask -InputObject $ScheduledTask -Confirm:$false -ErrorAction Stop
            # Success; return true
            return $true
        } Catch {
            # Failure; log an error and return false
            $this.ozoLogger.Write(("Failed to remove the " + $this.Name + " task with error " + $_ + "."), "Error")
            # Return
            return $false
        }
    }
    # METHODS: WriteJsonFile method
    Hidden [System.Management.Automation.ErrorRecord] WriteJsonFile([String]$Path,[String]$Json) {
        # Try to write the file as UTF-8 with a byte order mark, in both editions, so that Windows PowerShell 5.1 reads it back correctly
        Try {
            [System.IO.File]::WriteAllText($Path, $Json, [System.Text.UTF8Encoding]::new($true))
            # Success; return null
            return $null
        } Catch {
            # Failure; return the error record so the calling function can write it once, as an ordinary error
            return $_
        }
    }
    # METHODS: WriteJsonFile method (path resolved against the caller's location)
    Hidden [System.Management.Automation.ErrorRecord] WriteJsonFile([String]$Path,[String]$Json,[System.Management.Automation.PathIntrinsics]$PathIntrinsics) {
        # Local variables
        [String] $FullPath = $null
        # Try to resolve the path literally, against the caller's location
        Try {
            # Resolve the path; the resolver returns the provider and drive through the reference variables
            [System.Management.Automation.ProviderInfo] $Provider = $null
            [System.Management.Automation.PSDriveInfo] $Drive = $null
            $FullPath = $PathIntrinsics.GetUnresolvedProviderPathFromPSPath($Path, [ref]$Provider, [ref]$Drive)
            # Determine if the path is outside the file system
            If ($Provider.Name -ne "FileSystem") {
                # Path is outside the file system, such as Variable:\; throw, so that nothing is written to a relative path in the process's folder
                throw [System.ArgumentException]::new(("The path '" + $Path + "' is in the " + $Provider.Name + " provider; the JSON file must be written to the file system."), "Path")
            }
            # Success
        } Catch {
            # Failure, such as a drive that doesn't exist; return the error record so the calling function can write it once, as an ordinary error
            return $_
        }
        # Write the file to the resolved path; returns null on success, or the error record of a failed write
        return $this.WriteJsonFile($FullPath, $Json)
    }
    # METHODS: UpdateTask method
    [Void] UpdateTask() {
        # Determine if no task with this name exists
        If ($this.Exists() -eq $false) {
            # No task exists; call AddTask to add it, as earlier versions did
            $this.AddTask()
        # ElseIf determine if the name is unique and the definition is valid
        } ElseIf ($null -ne $this.ResolveTask() -And $this.Validates() -eq $true) {
            # Name is unique and the definition is valid; replace the task in place, so a failed registration leaves the original task unchanged
            $null = $this.RegisterTask($true)
        }
    }
}
# OZOJsonTask class
Class OZOJsonTask {
    # PROPERTIES: Hidden PSCustomObjects
    Hidden [PSCustomObject] $Json      = $null
    Hidden [PSCustomObject] $ozoLogger = $null
    # PROPERTIES: OZOTasks
    [OZOTask] $Task = $null
    # METHODS: Constructor method
    OZOJsonTask([String]$JsonFile,[String]$JsonString) {
        # Create a logger object
        $this.ozoLogger = (New-OZOLogger)
        # Determine if the configuration validates
        If ($this.ValidateConfiguration($JsonFile,$JsonString) -eq $true) {
            # Configuration validates; determine if JSON is not null
            If ($null -ne $this.Json) {
                # JSON is not null; instantiate an OZOTask object with User set to SYSTEM
                $this.Task = [OZOTask]::new(
                    $this.Json.Name,
                    $this.Json.Script,
                    $this.Json.Parameters,
                    $this.Json.Directory,
                    $this.ConvertToBoolean($this.Json.Disabled,"Disabled"),
                    $this.Json.Settings,
                    "SYSTEM",
                    $this.ConvertToBoolean($this.Json.AtLogon,"AtLogon"),
                    $this.ConvertToBoolean($this.Json.AtReboot,"AtReboot"),
                    $this.ConvertToBoolean($this.Json.Once,"Once"),
                    $this.Json.OnceDateTime,
                    $this.ConvertToBoolean($this.Json.Scheduled,"Scheduled"),
                    $this.ConvertToScheduleArray($this.Json.Schedules)
                )
            }
        }
    }
    # METHODS: ConvertToBoolean method
    Hidden [Boolean] ConvertToBoolean([Object]$Value,[String]$Key) {
        # Determine if Value is null, a Boolean or a number
        If ($null -eq $Value -Or $Value -is [Boolean] -Or $Value -is [ValueType]) {
            # Value is null, a Boolean or a number; convert it as earlier versions did
            return [Boolean]$Value
        }
        # Determine if Value is the string "true" or "false", in any case
        If (@("true","false") -Contains ([String]$Value).Trim()) {
            # Value is "true" or "false"; return the matching Boolean
            return (([String]$Value).Trim() -eq "true")
        }
        # Value is some other string; log a warning and convert it as earlier versions did, where any non-empty string is true
        $this.ozoLogger.Write(($this.Json.Name + " " + $Key + " value '" + $Value + "' is not true or false; using " + [Boolean]$Value + "."),"Warning")
        # Return
        return [Boolean]$Value
    }
    # METHODS: ConvertToScheduleArray method
    Hidden [Object[]] ConvertToScheduleArray([Object]$Schedules) {
        # Determine if Schedules is null
        If ($null -eq $Schedules) {
            # Schedules is null; return an empty array
            return @()
        }
        # Determine if Schedules is already an array
        If ($Schedules -is [Array]) {
            # Schedules is an array; return it unchanged
            return $Schedules
        }
        # Determine if Schedules is the {"value":[...],"Count":n} wrapper that version 1.0.x of Export-OZOScheduledTask wrote in Windows PowerShell 5.1 for a single schedule
        If (@($Schedules.PSObject.Properties.Name) -Contains "value" -And @($Schedules.PSObject.Properties.Name) -Contains "Count") {
            # Schedules is the wrapper; return the schedules it holds
            return @($Schedules.value)
        }
        # Schedules is a single schedule that isn't in a list; return it as a list of one
        return @($Schedules)
    }
    # METHODS: ReadUtf8JsonFile method
    Hidden [Object] ReadUtf8JsonFile([String]$JsonFile) {
        # Try to read the file as UTF-8 when it has no byte order mark and holds non-ASCII bytes; Windows PowerShell 5.1's Get-Content reads such a file in the ANSI code page and garbles it
        Try {
            # Get the file
            $JsonItem = Get-Item -LiteralPath $JsonFile -Force -ErrorAction Stop
            # Determine if the item isn't a file
            If ($JsonItem -IsNot [System.IO.FileInfo]) {
                # Item isn't a file; return null so that the caller reads it with Get-Content, as earlier versions did
                return $null
            }
            # Read the bytes
            [Byte[]] $Bytes = [System.IO.File]::ReadAllBytes($JsonItem.FullName)
            # Determine if the file starts with a UTF-8 or UTF-16 byte order mark
            If (($Bytes.Length -ge 3 -And $Bytes[0] -eq 0xEF -And $Bytes[1] -eq 0xBB -And $Bytes[2] -eq 0xBF) -Or ($Bytes.Length -ge 2 -And (($Bytes[0] -eq 0xFF -And $Bytes[1] -eq 0xFE) -Or ($Bytes[0] -eq 0xFE -And $Bytes[1] -eq 0xFF)))) {
                # File has a byte order mark; return null, because Get-Content reads it correctly in both editions
                return $null
            }
            # Control variable
            [Boolean] $NonAscii = $false
            # Iterate over the bytes to find a non-ASCII byte
            ForEach ($Byte in $Bytes) {
                # Determine if the byte is outside ASCII
                If ($Byte -gt 0x7F) {
                    # Byte is outside ASCII; record it and stop looking
                    $NonAscii = $true
                    break
                }
            }
            # Determine if every byte is ASCII
            If ($NonAscii -eq $false) {
                # Every byte is ASCII; return null, because Get-Content reads it the same in every encoding
                return $null
            }
            # Success; return the text, decoded strictly so that bytes that aren't valid UTF-8 throw to Catch
            return [System.Text.UTF8Encoding]::new($false, $true).GetString($Bytes)
        } Catch {
            # Failure; the file couldn't be read or isn't valid UTF-8, so return null and let the caller read it with Get-Content and report any error, as earlier versions did
            return $null
        }
    }
    # METHODS: ValidateConfiguration method
    Hidden [Boolean] ValidateConfiguration($JsonFile,$JsonString) {
        # Control variable
        [Boolean] $Return = $true
        # Determine if both JsonFile and JsonString are provided
        If ([String]::IsNullOrEmpty($JsonFile) -eq $false -And [String]::IsNullOrEmpty($JsonString) -eq $false) {
            # Both are provided; log an error and return false
            $this.ozoLogger.Write("Specify either JsonFile or JsonString, not both.", "Error")
            # Return
            return $false
        }
        # Determine if neither JsonFile nor JsonString is provided
        If ([String]::IsNullOrEmpty($JsonFile) -eq $true -And [String]::IsNullOrEmpty($JsonString) -eq $true) {
            # Neither is provided; log an error and return false
            $this.ozoLogger.Write("Either JsonFile or JsonString is required.", "Error")
            # Return
            return $false
        }
        # Try to get the JSON content from the provided file or string
        Try {
            # Determine if JsonFile is not null or empty
            If ([String]::IsNullOrEmpty($JsonFile) -eq $false) {
                # JsonFile is provided; try to read it as UTF-8 without a byte order mark
                $Utf8Text = $this.ReadUtf8JsonFile($JsonFile)
                # Determine if the file was read as UTF-8
                If ($null -ne $Utf8Text) {
                    # File was read as UTF-8; convert the text
                    $this.Json = ($Utf8Text | ConvertFrom-Json -ErrorAction Stop)
                } Else {
                    # File wasn't read as UTF-8; read and convert it with Get-Content, as earlier versions did
                    $this.Json = (Get-Content -LiteralPath $JsonFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop)
                }
            # ElseIf determine if JsonString is not null or empty
            } ElseIf ([String]::IsNullOrEmpty($JsonString) -eq $false) {
                # JsonString is provided; convert it
                $this.Json = ($JsonString | ConvertFrom-Json -ErrorAction Stop)
            }
            # Success
        } Catch {
            # Failure; log an error, clear Json and return false
            $this.ozoLogger.Write(("Failed to import JSON."), "Error")
            $this.Json = $null
            # Return
            return $false
        }
        # Determine if JSON is null
        If ($null -eq $this.Json) {
            # JSON is null; log an error and return false
            $this.ozoLogger.Write("JSON content is null or empty.", "Error")
            # Return
            return $false
        }
        # Return
        return $Return
    }
}
# FUNCTIONS
# Disable-OZOScheduledTask function
Function Disable-OZOScheduledTask {
    <#
        .SYNOPSIS
        Disables a scheduled task.
        .DESCRIPTION
        The Disable-OZOScheduledTask function disables a Windows scheduled task by name, so that its triggers no longer start it. If no task with that name exists, the function makes no change and returns no output, even when you use the PassThru parameter.
        .PARAMETER TaskName
        Specifies the name of the scheduled task to disable.
        .PARAMETER PassThru
        Returns an OZOTask object that represents the disabled task. By default, this function doesn't generate any output.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function.
        .EXAMPLE
        Disable-OZOScheduledTask -TaskName "Example Scheduled Task"
        This command disables the task named Example Scheduled Task.
        .INPUTS
        None
        .OUTPUTS
        None. By default, this function returns no output.
        .OUTPUTS
        OZOTask. When you use the PassThru parameter, this function returns an OZOTask object.
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Disable-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and makes no change. Errors and warnings are written through OZOLogger; use -Verbose to see why the function made no change or failed.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true)] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the scheduled task to disable.")][String]$TaskName,
        [Parameter(Mandatory=$false,HelpMessage="Returns an OZOTask object that represents the disabled task. By default, this function doesn't generate any output.")][Switch]$PassThru
    )
    # Get the task
    [PSCustomObject] $ozoGetScheduledTask = [OZOTask]::new($TaskName)
    # Determine if the task wasn't found in exactly one folder
    If ($ozoGetScheduledTask.IsResolved() -eq $false) {
        # Task wasn't found; explain the no-op
        Write-Verbose -Message ("No task named '" + $TaskName + "' was found in exactly one Task Scheduler folder, so no change was made.")
    # ElseIf determine if ShouldProcess confirms disabling the task
    } ElseIf ($PSCmdlet.ShouldProcess($TaskName, "Disable scheduled task")) {
        # ShouldProcess confirms; determine if disabling the task succeeds
        If ($ozoGetScheduledTask.SetTaskEnabled($false) -eq $true) {
            # Task is disabled; write a verbose message
            Write-Verbose -Message ("Disabled the task '" + $TaskName + "'.")
        } Else {
            # Task is not disabled; write a verbose message, since OZOLogger has the error
            Write-Verbose -Message ("Failed to disable the task '" + $TaskName + "'. The error is written through OZOLogger.")
        }
        # Determine if PassThru is set
        If ($PassThru.IsPresent -eq $true) {
            # PassThru is set; return the disabled task
            $PSCmdlet.WriteObject((Get-OZOScheduledTask -TaskName $TaskName))
        }
    }
}
# Enable-OZOScheduledTask function
Function Enable-OZOScheduledTask {
    <#
        .SYNOPSIS
        Enables a scheduled task.
        .DESCRIPTION
        The Enable-OZOScheduledTask function enables a Windows scheduled task by name, so that its triggers start it again. If no task with that name exists, the function makes no change and returns no output, even when you use the PassThru parameter.
        .PARAMETER TaskName
        Specifies the name of the scheduled task to enable.
        .PARAMETER PassThru
        Returns an OZOTask object that represents the enabled task. By default, this function doesn't generate any output.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function.
        .EXAMPLE
        Enable-OZOScheduledTask -TaskName "Example Scheduled Task"
        This command enables the task named Example Scheduled Task.
        .INPUTS
        None
        .OUTPUTS
        None. By default, this function returns no output.
        .OUTPUTS
        OZOTask. When you use the PassThru parameter, this function returns an OZOTask object.
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Enable-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and makes no change. Errors and warnings are written through OZOLogger; use -Verbose to see why the function made no change or failed.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true)] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the scheduled task to enable.")][String] $TaskName,
        [Parameter(Mandatory=$false,HelpMessage="Returns an OZOTask object that represents the enabled task. By default, this function doesn't generate any output.")][Switch]$PassThru
    )
    # Get the task
    [PSCustomObject] $ozoGetScheduledTask = [OZOTask]::new($TaskName)
    # Determine if the task wasn't found in exactly one folder
    If ($ozoGetScheduledTask.IsResolved() -eq $false) {
        # Task wasn't found; explain the no-op
        Write-Verbose -Message ("No task named '" + $TaskName + "' was found in exactly one Task Scheduler folder, so no change was made.")
    # ElseIf determine if ShouldProcess confirms enabling the task
    } ElseIf ($PSCmdlet.ShouldProcess($TaskName, "Enable scheduled task")) {
        # ShouldProcess confirms; determine if enabling the task succeeds
        If ($ozoGetScheduledTask.SetTaskEnabled($true) -eq $true) {
            # Task is enabled; write a verbose message
            Write-Verbose -Message ("Enabled the task '" + $TaskName + "'.")
        } Else {
            # Task is not enabled; write a verbose message, since OZOLogger has the error
            Write-Verbose -Message ("Failed to enable the task '" + $TaskName + "'. The error is written through OZOLogger.")
        }
        # Determine if PassThru is set
        If ($PassThru.IsPresent -eq $true) {
            # PassThru is set; return the enabled task
            $PSCmdlet.WriteObject((Get-OZOScheduledTask -TaskName $TaskName))
        }
    }
}
# Export-OZOScheduledTask function
Function Export-OZOScheduledTask {
    <#
        .SYNOPSIS
        Exports a scheduled task to a JSON definition file.
        .DESCRIPTION
        The Export-OZOScheduledTask function writes the definition of a scheduled task to a JSON file, in the format that New-OZOScheduledTask and Set-OZOScheduledTask accept. If no task with that name exists, the function doesn't write a file.
        .PARAMETER OutFile
        Specifies the path of the JSON file to write. An existing file is overwritten.
        .PARAMETER TaskName
        Specifies the name of the scheduled task to export.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function.
        .EXAMPLE
        Export-OZOScheduledTask -TaskName "Example Scheduled Task" -OutFile "C:\Program Files\Example\Scripts\Example-Scheduled-Task.json"
        This command writes the definition of the task named Example Scheduled Task to C:\Program Files\Example\Scripts\Example-Scheduled-Task.json.
        .INPUTS
        None
        .OUTPUTS
        None. This function writes a file and returns no output.
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Export-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and doesn't write a file. Errors and warnings are written through OZOLogger; use -Verbose to see why the function wrote no file. An error writing the file itself is an ordinary PowerShell error; the function also logs it through OZOLogger, and its verbose message reports the failure. An OutFile outside the file system, such as Variable:\Export.json, or on a drive that doesn't exist, is reported the same way, and no file is written.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true)] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the path of the JSON file to write. An existing file is overwritten.")][String]$OutFile,
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the scheduled task to export.")][String]$TaskName
    )
    # Get the task
    [PSCustomObject] $ozoGetScheduledTask = [OZOTask]::new($TaskName)
    # Determine if the task wasn't found in exactly one folder
    If ($ozoGetScheduledTask.IsResolved() -eq $false) {
        # Task wasn't found; explain the no-op
        Write-Verbose -Message ("No task named '" + $TaskName + "' was found in exactly one Task Scheduler folder, so no file was written.")
    # ElseIf determine if ShouldProcess confirms exporting the task
    } ElseIf ($PSCmdlet.ShouldProcess($TaskName, "Export scheduled task")) {
        # ShouldProcess confirms; get the OnceDateTime
        [PSCustomObject] $OnceDateTime = @{DateTime=$ozoGetScheduledTask.OnceDateTime.DateTime;RandomDelay=$ozoGetScheduledTask.OnceDateTime.RandomDelay}
        # Get the Schedules as a plain array; in Windows PowerShell 5.1, converting a single schedule to a typed list nests it, and ConvertTo-Json then writes it as {"value":[...],"Count":1}
        [Object[]] $Schedules = @($ozoGetScheduledTask.OZOSchedules | Select-Object -Property WeekDay,StartTime,RandomDelay)
        # Build the task definition
        [PSCustomObject] $Task = [PSCustomObject]@{
            Name = $ozoGetScheduledTask.Name
            Script = $ozoGetScheduledTask.Script
            Parameters = $ozoGetScheduledTask.Parameters
            Directory = $ozoGetScheduledTask.Directory
            Disabled = $ozoGetScheduledTask.Disabled
            Settings = $ozoGetScheduledTask.Settings
            AtLogon = $ozoGetScheduledTask.AtLogon
            AtReboot = $ozoGetScheduledTask.AtReboot
            Once = $ozoGetScheduledTask.Once
            OnceDateTime = $OnceDateTime
            Scheduled = $ozoGetScheduledTask.Scheduled
            Schedules = $Schedules
        }
        # Convert the definition to JSON; the depth covers Settings.IdleSettings
        [String] $Json = ($Task | ConvertTo-Json -Depth 5)
        # Write the file; WriteJsonFile resolves OutFile against the current location and returns null on success, or the error record of a path that can't be used or a failed write
        [System.Management.Automation.ErrorRecord] $WriteError = $ozoGetScheduledTask.WriteJsonFile($OutFile, $Json, $PSCmdlet.SessionState.Path)
        # Determine if the file was written
        If ($null -eq $WriteError) {
            # File was written; report the result
            Write-Verbose -Message ("Exported the task '" + $TaskName + "' to '" + $OutFile + "'.")
        } Else {
            # File was not written; report the failure
            Write-Verbose -Message ("Failed to export the task '" + $TaskName + "' to '" + $OutFile + "'. The error follows.")
            # Try to log the failure through OZOLogger, like the module's other failures
            Try {
                $ozoGetScheduledTask.ozoLogger.Write(("Failed to write the " + $TaskName + " task to " + $OutFile + " with error " + $WriteError.Exception.Message + "."),"Error")
                # Success
            } Catch {
                # Failure; OZOLogger's error is terminating when $ErrorActionPreference is Stop, so note it and continue to the write error the caller sees
                Write-Verbose -Message ("OZOLogger reported the failure as a terminating error: " + $_.Exception.Message)
            }
            # Write the original error as an ordinary error, so -ErrorAction, -ErrorVariable and try/catch with -ErrorAction Stop work as before
            $PSCmdlet.WriteError($WriteError)
        }
    }
}
# Get-OZOScheduledTask function
Function Get-OZOScheduledTask {
    <#
        .SYNOPSIS
        Gets an object that represents a scheduled task.
        .DESCRIPTION
        The Get-OZOScheduledTask function returns an OZOTask object that represents the named scheduled task, populated from Task Scheduler. If no task with that name exists, the object has only its Name property set; use its Exists() method to check.
        .PARAMETER TaskName
        Specifies the name of the scheduled task to get.
        .EXAMPLE
        $Task = Get-OZOScheduledTask -TaskName "Example Scheduled Task"
        This command gets an OZOTask object for the task named Example Scheduled Task and stores it in the $Task variable.
        .INPUTS
        None
        .OUTPUTS
        OZOTask
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Get-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and returns an object with only its Name property set. Errors and warnings are written through OZOLogger; use -Verbose to see when no single task with that name was found.
    #>

    # Parameters
    [CmdletBinding()] Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the scheduled task to get.")][String] $TaskName
    )
    # Get the task
    [PSCustomObject] $ozoGetScheduledTask = [OZOTask]::new($TaskName)
    # Determine if the task wasn't found in exactly one folder
    If ($ozoGetScheduledTask.IsResolved() -eq $false) {
        # Task wasn't found; explain the result
        Write-Verbose -Message ("No task named '" + $TaskName + "' was found in exactly one Task Scheduler folder, so the object has only its Name property set.")
    }
    # Return the OZOTask object
    $PSCmdlet.WriteObject($ozoGetScheduledTask)
}
# New-OZOScheduledTask function
Function New-OZOScheduledTask {
    <#
        .SYNOPSIS
        Creates a scheduled task from a JSON definition.
        .DESCRIPTION
        The New-OZOScheduledTask function creates a Windows scheduled task from a JSON definition, supplied as a file or as a compressed JSON string. It runs .ps1 scripts with powershell.exe and all other files with cmd.exe. If a task with the same name already exists, the function makes no change.
        .PARAMETER JsonFile
        Specifies the path to a JSON file that defines the task.
        .PARAMETER JsonString
        Specifies a compressed JSON string that defines the task.
        .PARAMETER PassThru
        Returns an OZOTask object that represents the created task. By default, this function doesn't generate any output.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function.
        .EXAMPLE
        New-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json"
        This command creates the task defined in C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json.
        .EXAMPLE
        New-OZOScheduledTask -JsonString '{"Name":"Example Scheduled Task","Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-ScheduledTask-Example.ps1","Parameters":"","Directory":"C:\\Program Files\\Example\\Scripts","Disabled":true,"Settings":{"AllowDemandStart":true,"AllowHardTerminate":true,"AllowStartOnRemoteAppSession":true,"Compatibility":"Win8","DeleteExpiredTaskAfter":"PT0S","DisallowStartIfOnBatteries":false,"DontStopIfGoingOnBatteries":true,"ExecutionTimeLimit":"PT0S","Hidden":false,"IdleSettings":{"StopOnIdleEnd":false,"RestartOnIdle":false},"MultipleInstances":"IgnoreNew","Priority":"Normal","RunOnlyIfNetworkAvailable":false,"WakeToRun":false},"AtLogon":false,"AtReboot":true,"Once":true,"OnceDateTime":{"DateTime":"2099-12-31T09:00:00","RandomDelay":0},"Scheduled":true,"Schedules":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Wednesday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}]}'
        This command creates the task defined in a compressed JSON string.
        .INPUTS
        None
        .OUTPUTS
        None. By default, this function returns no output.
        .OUTPUTS
        OZOTask. When you use the PassThru parameter, this function returns an OZOTask object.
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/New-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name in the definition is matched literally. If a task with that name already exists in any Task Scheduler folder, the function makes no change. New tasks are created in the root folder. Only administrators should be able to change the script, its folders and the definition file; see about_OZOTaskDefinition. Errors and warnings are written through OZOLogger; use -Verbose to see why the function made no change or failed. Tasks with Scheduled, Once or AtReboot triggers run as SYSTEM. A task with only an AtLogon trigger is registered for the built-in Users group (S-1-5-32-545), so it runs as whichever user logs on, without elevated privileges. Unless Settings sets MultipleInstances, such a task uses Parallel, so each user who logs on gets a run, even while another user's run is still going.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true)]Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the path to a JSON file that defines the task.",ParameterSetName="JsonFile")][String]$JsonFile,
        [Parameter(Mandatory=$true,HelpMessage="Specifies a compressed JSON string that defines the task.",ParameterSetName="JsonString")][String]$JsonString,
        [Parameter(Mandatory=$false,HelpMessage="Returns an OZOTask object that represents the created task. By default, this function doesn't generate any output.")][Switch]$PassThru
    )
    # Instantiate an OZOJsonTask object
    [PSCustomObject] $ozoJsonTask = ([OZOJsonTask]::new($JsonFile,$JsonString))
    # Determine if the definition couldn't be read
    If ($null -eq $ozoJsonTask.Task) {
        # Definition couldn't be read; explain the no-op
        Write-Verbose -Message "The task definition couldn't be read, so no task was created. The error is written through OZOLogger."
    # ElseIf determine if a task with this name already exists
    } ElseIf ($ozoJsonTask.Task.Exists() -eq $true) {
        # Task already exists; explain the no-op
        Write-Verbose -Message ("A task named '" + $ozoJsonTask.Task.Name + "' already exists, so no change was made. Use Set-OZOScheduledTask to replace it.")
    # ElseIf determine if the definition fails validation
    } ElseIf ($ozoJsonTask.Task.Validates() -eq $false) {
        # Definition fails validation; explain the no-op
        Write-Verbose -Message ("The definition for '" + $ozoJsonTask.Task.Name + "' failed validation, so no task was created. The reasons are written through OZOLogger.")
    # ElseIf determine if ShouldProcess confirms creating the task
    } ElseIf ($PSCmdlet.ShouldProcess($ozoJsonTask.Task.Name, "Create scheduled task")) {
        # ShouldProcess confirms; determine if registering the task, which was already checked and validated above, succeeds
        If ($ozoJsonTask.Task.RegisterTask($false) -eq $true) {
            # Task is created; write a verbose message
            Write-Verbose -Message ("Created the task '" + $ozoJsonTask.Task.Name + "'.")
        } Else {
            # Task is not created; write a verbose message, since OZOLogger has the error
            Write-Verbose -Message ("Failed to create the task '" + $ozoJsonTask.Task.Name + "'. The error is written through OZOLogger.")
        }
        # Determine if PassThru is set
        If ($PassThru.IsPresent -eq $true) {
            # PassThru is set; return the created task
            $PSCmdlet.WriteObject((Get-OZOScheduledTask -TaskName $ozoJsonTask.Task.Name))
        }
    }
}
# Remove-OZOScheduledTask function
Function Remove-OZOScheduledTask {
    <#
        .SYNOPSIS
        Disables and removes a scheduled task.
        .DESCRIPTION
        The Remove-OZOScheduledTask function disables a scheduled task and then unregisters it. It asks for confirmation by default. If no task with that name exists, the function makes no change and doesn't ask for confirmation.
        .PARAMETER TaskName
        Specifies the name of the scheduled task to remove.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function. This function prompts by default; use -Confirm:$false to remove the task without prompting.
        .EXAMPLE
        Remove-OZOScheduledTask -TaskName "Example Scheduled Task"
        This command asks for confirmation, then disables and removes the task named Example Scheduled Task.
        .EXAMPLE
        Remove-OZOScheduledTask -TaskName "Example Scheduled Task" -Confirm:$false
        This command disables and removes the task without asking for confirmation.
        .INPUTS
        None
        .OUTPUTS
        None
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Remove-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name is matched literally; wildcard characters aren't supported. The task can be in any Task Scheduler folder. If tasks with that name exist in more than one folder, the function logs an error and makes no change. Errors and warnings are written through OZOLogger; use -Verbose to see why the function made no change or failed.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact="High")]Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the name of the scheduled task to remove.")][String]$TaskName
    )
    # Get the task
    [PSCustomObject] $ozoGetScheduledTask = [OZOTask]::new($TaskName)
    # Determine if the task wasn't found in exactly one folder
    If ($ozoGetScheduledTask.IsResolved() -eq $false) {
        # Task wasn't found; explain the no-op
        Write-Verbose -Message ("No task named '" + $TaskName + "' was found in exactly one Task Scheduler folder, so no change was made.")
    # ElseIf determine if ShouldProcess confirms removing the task
    } ElseIf ($PSCmdlet.ShouldProcess($TaskName, "Remove scheduled task")) {
        # ShouldProcess confirms; determine if disabling and removing the task succeeds
        If ($ozoGetScheduledTask.UnregisterTask() -eq $true) {
            # Task is removed; write a verbose message
            Write-Verbose -Message ("Removed the task '" + $TaskName + "'.")
        } Else {
            # Task is not removed; write a verbose message, since OZOLogger has the error
            Write-Verbose -Message ("Failed to remove the task '" + $TaskName + "'. The error is written through OZOLogger.")
        }
    }
}
# Set-OZOScheduledTask function
Function Set-OZOScheduledTask {
    <#
        .SYNOPSIS
        Replaces a scheduled task with a new JSON definition.
        .DESCRIPTION
        The Set-OZOScheduledTask function replaces an existing scheduled task with a JSON definition, supplied as a file or as a compressed JSON string. The task is replaced in place, in its own Task Scheduler folder, so if the new definition can't be registered, the existing task is left unchanged. It runs .ps1 scripts with powershell.exe and all other files with cmd.exe. If no task with that name exists, the function makes no change; use New-OZOScheduledTask to create it.
        .PARAMETER JsonFile
        Specifies the path to a JSON file that defines the task.
        .PARAMETER JsonString
        Specifies a compressed JSON string that defines the task.
        .PARAMETER PassThru
        Returns an OZOTask object that represents the updated task. By default, this function doesn't generate any output.
        .PARAMETER WhatIf
        Shows what would happen if the function runs. The function doesn't run.
        .PARAMETER Confirm
        Prompts you for confirmation before running the function.
        .EXAMPLE
        Set-OZOScheduledTask -JsonFile "C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json"
        This command replaces the task named in C:\Program Files\Example\Scripts\OZOTaskScheduler-ScheduledTask-Example.json with the definition in that file.
        .EXAMPLE
        Set-OZOScheduledTask -JsonString '{"Name":"Example Scheduled Task","Script":"C:\\Program Files\\Example\\Scripts\\OZOTaskScheduler-ScheduledTask-Example.ps1","Parameters":"","Directory":"C:\\Program Files\\Example\\Scripts","Disabled":true,"Settings":{"AllowDemandStart":true,"AllowHardTerminate":true,"AllowStartOnRemoteAppSession":true,"Compatibility":"Win8","DeleteExpiredTaskAfter":"PT0S","DisallowStartIfOnBatteries":false,"DontStopIfGoingOnBatteries":true,"ExecutionTimeLimit":"PT0S","Hidden":false,"IdleSettings":{"StopOnIdleEnd":false,"RestartOnIdle":false},"MultipleInstances":"IgnoreNew","Priority":"Normal","RunOnlyIfNetworkAvailable":false,"WakeToRun":false},"AtLogon":false,"AtReboot":true,"Once":true,"OnceDateTime":{"DateTime":"2099-12-31T09:00:00","RandomDelay":0},"Scheduled":true,"Schedules":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Wednesday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}]}'
        This command replaces the task named in a compressed JSON string with the definition in that string.
        .INPUTS
        None
        .OUTPUTS
        None. By default, this function returns no output.
        .OUTPUTS
        OZOTask. When you use the PassThru parameter, this function returns an OZOTask object.
        .LINK
        https://github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module/blob/main/Documentation/Set-OZOScheduledTask.md
        .NOTES
        This function requires Administrator privileges. The task name in the definition is matched literally, and the task can be in any Task Scheduler folder, including \Microsoft\Windows\. Only administrators should be able to change the script, its folders and the definition file; see about_OZOTaskDefinition. If tasks with that name exist in more than one folder, the function logs an error and makes no change. Errors and warnings are written through OZOLogger; use -Verbose to see why the function made no change or failed. Tasks with Scheduled, Once or AtReboot triggers run as SYSTEM. A task with only an AtLogon trigger is registered for the built-in Users group (S-1-5-32-545), so it runs as whichever user logs on, without elevated privileges. Unless Settings sets MultipleInstances, such a task uses Parallel, so each user who logs on gets a run, even while another user's run is still going. An AtLogon task created by an earlier version of the module runs as the account that created it until this function replaces it.
    #>

    # Parameters
    [CmdletBinding(SupportsShouldProcess=$true)]Param (
        [Parameter(Mandatory=$true,HelpMessage="Specifies the path to a JSON file that defines the task.",ParameterSetName="JsonFile")][String]$JsonFile,
        [Parameter(Mandatory=$true,HelpMessage="Specifies a compressed JSON string that defines the task.",ParameterSetName="JsonString")][String]$JsonString,
        [Parameter(Mandatory=$false,HelpMessage="Returns an OZOTask object that represents the updated task. By default, this function doesn't generate any output.")][Switch]$PassThru
    )
    # Instantiate an OZOJsonTask object
    [PSCustomObject] $ozoJsonTask = ([OZOJsonTask]::new($JsonFile,$JsonString))
    # Determine if the definition couldn't be read
    If ($null -eq $ozoJsonTask.Task) {
        # Definition couldn't be read; explain the no-op
        Write-Verbose -Message "The task definition couldn't be read, so no change was made. The error is written through OZOLogger."
    # ElseIf determine if the task wasn't found in exactly one folder
    } ElseIf ($null -eq $ozoJsonTask.Task.ResolveTask()) {
        # Task wasn't found in exactly one folder; explain the no-op
        Write-Verbose -Message ("No task named '" + $ozoJsonTask.Task.Name + "' was found in exactly one Task Scheduler folder, so no change was made. Use New-OZOScheduledTask to create it.")
    # ElseIf determine if the definition fails validation
    } ElseIf ($ozoJsonTask.Task.Validates() -eq $false) {
        # Definition fails validation; explain the no-op
        Write-Verbose -Message ("The definition for '" + $ozoJsonTask.Task.Name + "' failed validation, so no change was made. The reasons are written through OZOLogger.")
    # ElseIf determine if ShouldProcess confirms updating the task
    } ElseIf ($PSCmdlet.ShouldProcess($ozoJsonTask.Task.Name, "Update scheduled task")) {
        # ShouldProcess confirms; determine if replacing the task in place, which was already found and validated above, succeeds
        If ($ozoJsonTask.Task.RegisterTask($true) -eq $true) {
            # Task is replaced; write a verbose message
            Write-Verbose -Message ("Replaced the task '" + $ozoJsonTask.Task.Name + "'.")
        } Else {
            # Task is not replaced and the existing task is unchanged; write a verbose message, since OZOLogger has the error
            Write-Verbose -Message ("Failed to replace the task '" + $ozoJsonTask.Task.Name + "', so the existing task is unchanged. The error is written through OZOLogger.")
        }
        # Determine if PassThru is set
        If ($PassThru.IsPresent -eq $true) {
            # PassThru is set; return the updated task
            $PSCmdlet.WriteObject((Get-OZOScheduledTask -TaskName $ozoJsonTask.Task.Name))
        }
    }
}

# Export the public functions
Export-ModuleMember -Function `
    Disable-OZOScheduledTask,
    Enable-OZOScheduledTask,
    Export-OZOScheduledTask,
    Get-OZOScheduledTask,
    New-OZOScheduledTask,
    Remove-OZOScheduledTask,
    Set-OZOScheduledTask
