BeforeAll {
    # Load the module under test and the test doubles
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOTaskSchedulerUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
}

Describe "OZOTaskScheduler functions" {
    BeforeEach {
        # Reset the fake Task Scheduler and logger, and create a script for definitions to point at
        Add-OZOTestMock
        $script:Script = New-OZOTestScriptFile -Name "Example.ps1"
        $script:Definition = New-OZOTestDefinition -Name "Example" -Script $script:Script
    }

    Describe "New-OZOScheduledTask" {
        It "registers a task from a JSON string, running a .ps1 with powershell.exe as SYSTEM" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter {
                $TaskName -eq "Example" -and $User -eq "SYSTEM" -and (Split-Path -Path $Action.Execute -Leaf) -eq "powershell.exe" -and $Action.Arguments -match [Regex]::Escape('-File "' + $script:Script + '"')
            }
        }
        It "registers a task from a JSON file" {
            $JsonFile = Join-Path -Path $TestDrive -ChildPath "Example.json"
            $script:Definition | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $JsonFile
            New-OZOScheduledTask -JsonFile $JsonFile
            $script:OZOTestTasks.TaskName | Should -Contain "Example"
        }
        It "runs files other than .ps1 with cmd.exe" {
            $script:Definition.Script = New-OZOTestScriptFile -Name "Example.cmd"
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter { (Split-Path -Path $Action.Execute -Leaf) -eq "cmd.exe" }
        }
        It "creates one weekly trigger for each valid schedule, plus Once and AtReboot triggers" {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @(
                [PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 }
                [PSCustomObject]@{ WeekDay = "Friday"; StartTime = "8:00 AM"; RandomDelay = 0 }
                [PSCustomObject]@{ WeekDay = "Funday"; StartTime = "8:00 AM"; RandomDelay = 0 }
            )
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = 0 }
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $Triggers = $script:OZOTestTasks[0].Triggers
            @($Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 2
            @($Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskTimeTrigger" }).Count | Should -Be 1
            @($Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 1
        }
        It "registers an AtLogon-only task without a user" {
            $script:Definition.AtReboot = $false
            $script:Definition.AtLogon = $true
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter {
                [String]::IsNullOrEmpty($User) -and $Trigger[0].CimClass.CimClassName -eq "MSFT_TaskLogonTrigger"
            }
        }
        It "ignores AtLogon when Scheduled is also set" {
            $script:Definition.AtReboot = $false
            $script:Definition.AtLogon = $true
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskLogonTrigger" }).Count | Should -Be 0
        }
        It "gives every trigger an end boundary when DeleteExpiredTaskAfter is set" {
            $script:Definition | Add-Member -NotePropertyName Settings -NotePropertyValue ([PSCustomObject]@{ Compatibility = "Win8"; DeleteExpiredTaskAfter = "P1D" })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks[0].Triggers[0].EndBoundary | Should -Not -BeNullOrEmpty
        }
        It "creates the task disabled when Disabled is true" {
            $script:Definition.Disabled = $true
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks[0].Settings.Enabled | Should -BeFalse
        }
        It "doesn't register anything with -WhatIf" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -WhatIf
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
        It "doesn't register a definition that fails validation" {
            $script:Definition.AtReboot = $false
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
        It "doesn't change a task that already exists" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
        It "logs an error for JSON that can't be read" {
            New-OZOScheduledTask -JsonString "{ not json"
            Get-OZOTestLogMessage -Level Error | Should -Contain "Failed to import JSON."
        }
        It "returns an OZOTask for the new task with -PassThru" {
            $Result = New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -PassThru
            $Result.GetType().Name | Should -Be "OZOTask"
            $Result.Name | Should -Be "Example"
            $Result.AtReboot | Should -BeTrue
        }
    }

    Describe "Get-OZOScheduledTask" {
        It "reads a registered task's script, triggers and settings" {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Wednesday"; StartTime = "8:00 AM"; RandomDelay = 30 })
            $script:Definition.Parameters = "-Example 1"
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Script | Should -Be $script:Script
            $Task.Parameters | Should -Be "-Example 1"
            $Task.AtReboot | Should -BeTrue
            $Task.Scheduled | Should -BeTrue
            $Task.OZOSchedules[0].WeekDay | Should -Be "Wednesday"
            $Task.OZOSchedules[0].StartTime | Should -Be "8:00 AM"
            $Task.OZOSchedules[0].RandomDelay | Should -Be 30
            $Task.Settings.Compatibility | Should -Be "Win8"
        }
        It "reads a one-time trigger" {
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = 0 }
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Once | Should -BeTrue
            ([DateTime]$Task.OnceDateTime.DateTime) | Should -Be ([DateTime]"2099-12-31T09:00:00")
        }
        It "reads a cmd.exe action" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            (Get-OZOScheduledTask -TaskName "Example").Script | Should -Be "C:\Temp\Example.cmd"
        }
        It "warns about an unsupported trigger type" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Trigger ([PSCustomObject]@{ CimClass = [PSCustomObject]@{ CimClassName = "MSFT_TaskIdleTrigger" }; RandomDelay = $null })))
            $null = Get-OZOScheduledTask -TaskName "Example"
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "unsupported trigger type: MSFT_TaskIdleTrigger"
        }
        It "returns an object whose Exists() is false for a task that doesn't exist" {
            $Task = Get-OZOScheduledTask -TaskName "Missing"
            $Task.Name | Should -Be "Missing"
            $Task.Exists() | Should -BeFalse
        }
    }

    Describe "Enable-OZOScheduledTask and Disable-OZOScheduledTask" {
        BeforeEach {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
        }
        It "disables and enables an existing task" {
            Disable-OZOScheduledTask -TaskName "Example"
            $script:OZOTestTasks[0].Settings.Enabled | Should -BeFalse
            Enable-OZOScheduledTask -TaskName "Example"
            $script:OZOTestTasks[0].Settings.Enabled | Should -BeTrue
        }
        It "returns the task with -PassThru" {
            (Disable-OZOScheduledTask -TaskName "Example" -PassThru).Disabled | Should -BeTrue
            (Enable-OZOScheduledTask -TaskName "Example" -PassThru).Disabled | Should -BeFalse
        }
        It "doesn't change the task with -WhatIf" {
            Disable-OZOScheduledTask -TaskName "Example" -WhatIf
            Should -Invoke Disable-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
    }

    Describe "Remove-OZOScheduledTask" {
        It "disables and unregisters an existing task" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            Remove-OZOScheduledTask -TaskName "Example" -Confirm:$false
            Should -Invoke Disable-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly
            $script:OZOTestTasks.Count | Should -Be 0
        }
        It "doesn't remove the task with -WhatIf" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            Remove-OZOScheduledTask -TaskName "Example" -WhatIf
            $script:OZOTestTasks.Count | Should -Be 1
        }
    }

    Describe "Set-OZOScheduledTask" {
        It "replaces an existing task with the new definition" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:Definition.Parameters = "-Changed"
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            (Get-OZOScheduledTask -TaskName "Example").Parameters | Should -Be "-Changed"
        }
        It "returns the updated task with -PassThru" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            (Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -PassThru).Name | Should -Be "Example"
        }
        It "doesn't create a task that doesn't exist" {
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
        It "doesn't change the task with -WhatIf" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -WhatIf
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly
        }
    }

    Describe "Export-OZOScheduledTask" {
        It "writes a definition that New-OZOScheduledTask accepts" {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @(
                [PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 }
                [PSCustomObject]@{ WeekDay = "Friday"; StartTime = "8:00 AM"; RandomDelay = 0 }
            )
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $OutFile = Join-Path -Path $TestDrive -ChildPath "Export.json"
            Export-OZOScheduledTask -TaskName "Example" -OutFile $OutFile
            $Exported = Get-Content -LiteralPath $OutFile -Raw | ConvertFrom-Json
            $Exported.Name | Should -Be "Example"
            $Exported.Script | Should -Be $script:Script
            $Exported.AtReboot | Should -BeTrue
            @($Exported.Schedules.WeekDay | Sort-Object) | Should -Be @("Friday", "Monday")
            $Exported.Settings.Compatibility | Should -Be "Win8"
            $Exported.Settings.IdleSettings.StopOnIdleEnd | Should -BeFalse
            # Check that the exported file creates the same task again under a new name
            $script:OZOTestTasks.Clear()
            $Exported.Name = "Example Copy"
            New-OZOScheduledTask -JsonString ($Exported | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.TaskName | Should -Contain "Example Copy"
        }
        It "doesn't write a file with -WhatIf" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            $OutFile = Join-Path -Path $TestDrive -ChildPath "WhatIf.json"
            Export-OZOScheduledTask -TaskName "Example" -OutFile $OutFile -WhatIf
            Test-Path -LiteralPath $OutFile | Should -BeFalse
        }
    }
}
