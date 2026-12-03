BeforeAll {
    # Load the module under test and the test doubles
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOTaskSchedulerUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
}

Describe "OZOTaskScheduler classes" {
    BeforeEach {
        # Reset the fake Task Scheduler and logger
        Add-OZOTestMock
    }

    Describe "OZOSchedule" {
        It "is valid for a weekday, a start time and a delay in range" {
            InModuleScope OZOTaskScheduler {
                ([OZOSchedule]::new([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 60 })).Valid | Should -BeTrue
            }
        }
        It "is invalid when <Case>" -ForEach @(
            @{ Case = "WeekDay is unknown"; WeekDay = "Funday"; StartTime = "8:00 AM"; RandomDelay = 0 }
            @{ Case = "StartTime isn't a time"; WeekDay = "Monday"; StartTime = "breakfast"; RandomDelay = 0 }
            @{ Case = "RandomDelay is negative"; WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = -1 }
            @{ Case = "RandomDelay is over 3600"; WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 3601 }
        ) {
            InModuleScope OZOTaskScheduler -Parameters $_ {
                Param ($WeekDay, $StartTime, $RandomDelay)
                ([OZOSchedule]::new([PSCustomObject]@{ WeekDay = $WeekDay; StartTime = $StartTime; RandomDelay = $RandomDelay })).Valid | Should -BeFalse
            }
        }
    }

    Describe "OZOOnceDateTime" {
        It "is valid for a future date" {
            InModuleScope OZOTaskScheduler {
                ([OZOOnceDateTime]::new([PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = 0 })).Valid | Should -BeTrue
            }
        }
        It "is invalid when <Case>" -ForEach @(
            @{ Case = "the date is in the past"; DateTime = "2000-01-01T09:00:00"; RandomDelay = 0 }
            @{ Case = "the date isn't a date"; DateTime = "someday"; RandomDelay = 0 }
            @{ Case = "RandomDelay is over 3600"; DateTime = "2099-12-31T09:00:00"; RandomDelay = 3601 }
        ) {
            InModuleScope OZOTaskScheduler -Parameters $_ {
                Param ($DateTime, $RandomDelay)
                ([OZOOnceDateTime]::new([PSCustomObject]@{ DateTime = $DateTime; RandomDelay = $RandomDelay })).Valid | Should -BeFalse
            }
        }
    }

    Describe "OZOTask.Validates()" {
        BeforeEach {
            $script:Script = New-OZOTestScriptFile -Name "Example.ps1"
        }
        It "accepts a definition with a script that exists and one trigger" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.Validates() | Should -BeTrue
            }
        }
        It "fills Directory with the script's folder when it's empty" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $null = $Task.Validates()
                $Task.Directory | Should -Be (Split-Path -Path $Script -Parent)
            }
        }
        It "applies the module's default Settings when Settings is null" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $null = $Task.Validates()
                $Task.Settings.Compatibility | Should -Be "Win8"
                $Task.Settings.ExecutionTimeLimit | Should -Be "PT0S"
                $Task.Settings.MultipleInstances | Should -Be "IgnoreNew"
            }
        }
        It "rejects a definition with no name" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("", $Script, "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.Validates() | Should -BeFalse
            }
            Get-OZOTestLogMessage -Level Error | Should -Contain "Missing value for Name."
        }
        It "rejects a script that doesn't exist" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "C:\DoesNotExist\Missing.ps1", "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.Validates() | Should -BeFalse
            }
            Get-OZOTestLogMessage -Level Error | Should -Contain "Example script does not exist."
        }
        It "rejects a definition with no triggers" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $false, $false, $null, $false, $null)
                $Task.Validates() | Should -BeFalse
            }
            Get-OZOTestLogMessage -Level Error | Should -Contain "Example No triggers are set."
        }
        It "rejects Scheduled with no valid schedules" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Schedules = [System.Collections.Generic.List[PSCustomObject]]@([PSCustomObject]@{ WeekDay = "Funday"; StartTime = "8:00 AM"; RandomDelay = 0 })
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $false, $false, $null, $true, $Schedules)
                $Task.Validates() | Should -BeFalse
            }
        }
        It "rejects Once with an invalid OnceDateTime when Once is the only trigger" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, $null, "SYSTEM", $false, $false, $true, [PSCustomObject]@{ DateTime = "someday"; RandomDelay = 0 }, $false, $null)
                $Task.Validates() | Should -BeFalse
            }
        }
        It "replaces an unknown Compatibility with Win8" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, [PSCustomObject]@{ Compatibility = "Win95" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $null = $Task.Validates()
                $Task.Settings.Compatibility | Should -Be "Win8"
            }
        }
        It "clears an unsupported MultipleInstances and logs a warning" {
            InModuleScope OZOTaskScheduler -Parameters @{ Script = $script:Script } {
                Param ($Script)
                $Task = [OZOTask]::new("Example", $Script, "", "", $false, [PSCustomObject]@{ Compatibility = "Win8"; MultipleInstances = "Sometimes" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.Validates() | Should -BeTrue
                $Task.Settings.MultipleInstances | Should -BeNullOrEmpty
            }
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "MultipleInstances value 'Sometimes' is not supported"
        }
    }

    Describe "OZOTask.GetPriorityValue()" {
        It "returns <Expected> for Priority <Priority>" -ForEach @(
            @{ Priority = "Normal"; Expected = 7 }
            @{ Priority = "3"; Expected = 3 }
            @{ Priority = 0; Expected = 0 }
            @{ Priority = "High"; Expected = 7 }
            @{ Priority = 11; Expected = 7 }
        ) {
            InModuleScope OZOTaskScheduler -Parameters $_ {
                Param ($Priority, $Expected)
                $Task = [OZOTask]::new("Example", "", "", "", $false, [PSCustomObject]@{ Priority = $Priority }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.GetPriorityValue() | Should -Be $Expected
            }
        }
    }

    Describe "OZOTask.GetSettingsParameters()" {
        It "always sets Compatibility and StartWhenAvailable" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "", "", "", $false, [PSCustomObject]@{ Compatibility = "Win7" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Parameters = $Task.GetSettingsParameters()
                $Parameters.Compatibility | Should -Be "Win7"
                $Parameters.StartWhenAvailable | Should -BeTrue
            }
        }
        It "leaves DeleteExpiredTaskAfter unset for PT0S, so the task is never deleted" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "", "", "", $false, [PSCustomObject]@{ Compatibility = "Win8"; DeleteExpiredTaskAfter = "PT0S" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.GetSettingsParameters().ContainsKey("DeleteExpiredTaskAfter") | Should -BeFalse
            }
        }
        It "converts a DeleteExpiredTaskAfter duration to a TimeSpan" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "", "", "", $false, [PSCustomObject]@{ Compatibility = "Win8"; DeleteExpiredTaskAfter = "P30D" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.GetSettingsParameters().DeleteExpiredTaskAfter | Should -Be ([TimeSpan]::FromDays(30))
            }
        }
        It "ignores an invalid ExecutionTimeLimit with a warning" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "", "", "", $false, [PSCustomObject]@{ Compatibility = "Win8"; ExecutionTimeLimit = "forever" }, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.GetSettingsParameters().ContainsKey("ExecutionTimeLimit") | Should -BeFalse
            }
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "ExecutionTimeLimit value 'forever' is not a valid duration"
        }
        It "maps the Allow* and Dont* keys to the New-ScheduledTaskSettingsSet switches" {
            InModuleScope OZOTaskScheduler {
                $Settings = [PSCustomObject]@{
                    Compatibility = "Win8"; AllowDemandStart = $false; AllowHardTerminate = $false; AllowStartOnRemoteAppSession = $false
                    DisallowStartIfOnBatteries = $false; DontStopIfGoingOnBatteries = $true; Hidden = $true
                    IdleSettings = [PSCustomObject]@{ StopOnIdleEnd = $false; RestartOnIdle = $true }
                    RunOnlyIfNetworkAvailable = $true; WakeToRun = $true
                }
                $Task = [OZOTask]::new("Example", "", "", "", $false, $Settings, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Parameters = $Task.GetSettingsParameters()
                $Parameters.DisallowDemandStart | Should -BeTrue
                $Parameters.DisallowHardTerminate | Should -BeTrue
                $Parameters.DisallowStartOnRemoteAppSession | Should -BeTrue
                $Parameters.AllowStartIfOnBatteries | Should -BeTrue
                $Parameters.DontStopIfGoingOnBatteries | Should -BeTrue
                $Parameters.Hidden | Should -BeTrue
                $Parameters.DontStopOnIdleEnd | Should -BeTrue
                $Parameters.RestartOnIdle | Should -BeTrue
                $Parameters.RunOnlyIfNetworkAvailable | Should -BeTrue
                $Parameters.WakeToRun | Should -BeTrue
            }
        }
    }
}
