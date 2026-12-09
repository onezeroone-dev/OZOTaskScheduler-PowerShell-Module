BeforeAll {
    # Load the module under test and the test doubles
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOTaskSchedulerUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
}

# Each Describe block covers one finding from the review; its tests failed before the fix, except those that guard behaviour the fix had to keep (such as "still rejects")
Describe "Regression tests" {
    BeforeEach {
        # Reset the fake Task Scheduler and logger, and create a script for definitions to point at
        Add-OZOTestMock
        $script:Script = New-OZOTestScriptFile -Name "Example.ps1"
        $script:Definition = New-OZOTestDefinition -Name "Example" -Script $script:Script
    }

    Describe "C1: task names are matched literally, and a name in more than one folder is refused" {
        BeforeEach {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Backup" -TaskPath "\Microsoft\Windows\AppListBackup\"))
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Backup" -TaskPath "\Microsoft\Windows\CloudRestore\"))
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Other"))
        }
        It "Remove-OZOScheduledTask -TaskName '*' removes nothing" {
            Remove-OZOScheduledTask -TaskName "*" -Confirm:$false
            $script:OZOTestTasks.Count | Should -Be 3
        }
        It "Disable-OZOScheduledTask -TaskName 'Oth*' disables nothing" {
            Disable-OZOScheduledTask -TaskName "Oth*"
            @($script:OZOTestTasks | Where-Object { $_.Settings.Enabled -eq $false }).Count | Should -Be 0
        }
        It "Get-OZOScheduledTask -TaskName '*' finds no task" {
            (Get-OZOScheduledTask -TaskName "*").Exists() | Should -BeFalse
        }
        It "Remove-OZOScheduledTask refuses a name that exists in more than one folder, and logs why" {
            Remove-OZOScheduledTask -TaskName "Backup" -Confirm:$false
            $script:OZOTestTasks.Count | Should -Be 3
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "Backup exists in more than one Task Scheduler folder"
        }
        It "Disable-OZOScheduledTask refuses a name that exists in more than one folder" {
            Disable-OZOScheduledTask -TaskName "Backup"
            @($script:OZOTestTasks | Where-Object { $_.Settings.Enabled -eq $false }).Count | Should -Be 0
        }
        It "finds a task whose name contains wildcard characters" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Report [Daily]"))
            $Task = Get-OZOScheduledTask -TaskName "Report [Daily]"
            $Task.Exists() | Should -BeTrue
            $Task.Script | Should -Be "C:\Temp\Example.cmd"
            Disable-OZOScheduledTask -TaskName "Report [Daily]"
            ($script:OZOTestTasks | Where-Object { $_.TaskName -eq "Report [Daily]" }).Settings.Enabled | Should -BeFalse
        }
        It "still manages a task with a unique name in a subfolder" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Nested" -TaskPath "\Contoso\"))
            Remove-OZOScheduledTask -TaskName "Nested" -Confirm:$false
            $script:OZOTestTasks.TaskName | Should -Not -Contain "Nested"
            $script:OZOTestTasks.Count | Should -Be 3
        }
    }

    Describe "Bug 2: functions don't act on a task that doesn't exist" {
        It "Export-OZOScheduledTask writes no file for a missing task" {
            $OutFile = Join-Path -Path $TestDrive -ChildPath "Missing.json"
            Export-OZOScheduledTask -TaskName "Missing" -OutFile $OutFile
            Test-Path -LiteralPath $OutFile | Should -BeFalse
        }
        It "<Command> -PassThru returns nothing for a missing task" -ForEach @(
            @{ Command = "Disable-OZOScheduledTask" }
            @{ Command = "Enable-OZOScheduledTask" }
        ) {
            & $Command -TaskName "Missing" -PassThru | Should -BeNullOrEmpty
        }
        It "Disable-OZOScheduledTask -PassThru returns nothing for a name that exists in more than one folder" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Backup" -TaskPath "\A\"))
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Backup" -TaskPath "\B\"))
            Disable-OZOScheduledTask -TaskName "Backup" -PassThru | Should -BeNullOrEmpty
        }
    }

    Describe "Bug 3: Export-OZOScheduledTask describes its operation correctly" {
        It "passes 'Export scheduled task' to ShouldProcess" {
            # WhatIf messages go to the host and can't be captured in Windows PowerShell 5.1, so read the action text from the source
            $Psm1Path = Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZOTaskScheduler\OZOTaskScheduler.psm1"
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath $Psm1Path).ProviderPath, [ref]$null, [ref]$null)
            $Export = $Ast.Find({ Param ($Node) $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $Node.Name -eq "Export-OZOScheduledTask" }, $true)
            $Call = $Export.Find({ Param ($Node) $Node -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and $Node.Member.Value -eq "ShouldProcess" }, $true)
            $Call.Arguments[1].Value | Should -BeExactly "Export scheduled task"
        }
    }

    Describe "Bug 7: validation logs a missing Script instead of throwing" {
        It "logs the error and registers nothing when Script and Directory are both empty" {
            $script:Definition.Script = ""
            { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -ErrorAction Stop } | Should -Not -Throw
            Get-OZOTestLogMessage -Level Error | Should -Contain "Example Script value is missing."
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
    }

    Describe "I1: a Settings block without Compatibility is accepted" {
        It "registers the task with Compatibility Win8" {
            $script:Definition | Add-Member -NotePropertyName Settings -NotePropertyValue ([PSCustomObject]@{ Hidden = $true })
            { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -ErrorAction Stop } | Should -Not -Throw
            $script:OZOTestTasks.Count | Should -Be 1
            [String]$script:OZOTestTasks[0].Settings.Compatibility | Should -Be "Win8"
            $script:OZOTestTasks[0].Settings.Hidden | Should -BeTrue
        }
    }

    Describe "I3: script paths are literal paths to a file" {
        It "accepts a script in a folder whose name contains wildcard characters" {
            $Folder = Join-Path -Path $TestDrive -ChildPath "[Prod]"
            # Create the folder and file with .NET, which never treats brackets as wildcards
            $null = [System.IO.Directory]::CreateDirectory($Folder)
            $script:Definition.Script = Join-Path -Path $Folder -ChildPath "Example.ps1"
            [System.IO.File]::WriteAllText($script:Definition.Script, "")
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            $script:OZOTestTasks[0].Actions[0].WorkingDirectory | Should -Be $Folder
        }
        It "rejects a folder as the script" {
            $script:Definition.Script = [String]$TestDrive
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "is a folder, not a file"
        }
        It "registers a relative script path as a full path" {
            Push-Location -LiteralPath $TestDrive
            Try {
                $script:Definition.Script = ".\Example.ps1"
                New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            } Finally {
                Pop-Location
            }
            $script:OZOTestTasks[0].Actions[0].Arguments | Should -Match ([Regex]::Escape('-File "' + $script:Script + '"'))
        }
    }

    Describe "I4: Boolean keys accept the strings true and false" {
        It "creates an enabled task for ""Disabled"":""false""" {
            $Json = ($script:Definition | ConvertTo-Json -Depth 5 -Compress).Replace('"Disabled":false', '"Disabled":"false"')
            New-OZOScheduledTask -JsonString $Json
            $script:OZOTestTasks[0].Settings.Enabled | Should -BeTrue
        }
        It "reads ""AtReboot"":""False"" as false" {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 })
            $Json = ($script:Definition | ConvertTo-Json -Depth 5 -Compress).Replace('"AtReboot":true', '"AtReboot":"False"')
            New-OZOScheduledTask -JsonString $Json
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 0
        }
        It "warns about any other string and keeps the earlier conversion" {
            $Json = ($script:Definition | ConvertTo-Json -Depth 5 -Compress).Replace('"Disabled":false', '"Disabled":"yes"')
            New-OZOScheduledTask -JsonString $Json
            $script:OZOTestTasks[0].Settings.Enabled | Should -BeFalse
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "Disabled value 'yes' is not true or false"
        }
    }

    Describe "Bug 1: AtLogon combined with AtReboot keeps the startup trigger" {
        BeforeEach {
            $script:Definition.AtLogon = $true
            $script:Definition.AtReboot = $true
        }
        It "registers a task with a startup trigger, running as SYSTEM, when AtLogon and AtReboot are the only triggers" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 1
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskLogonTrigger" }).Count | Should -Be 0
            $script:OZOTestTasks[0].Principal.UserId | Should -Be "SYSTEM"
        }
        It "keeps the startup trigger when Scheduled is also set" {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 1
        }
        It "warns that the logon trigger won't be created" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "the logon trigger won't be created"
        }
    }

    Describe "I2: a weekly StartTime is read back the same in every culture" {
        It "reads an 8 PM weekly trigger as 8:00 PM in the <Culture> culture" -ForEach @(
            @{ Culture = "ja-JP" }
            @{ Culture = "de-DE" }
        ) {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Trigger (New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday -At "8:00 PM")))
            $Original = [System.Threading.Thread]::CurrentThread.CurrentCulture
            Try {
                [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::new($Culture)
                $Task = Get-OZOScheduledTask -TaskName "Example"
            } Finally {
                [System.Threading.Thread]::CurrentThread.CurrentCulture = $Original
            }
            $Task.OZOSchedules[0].StartTime | Should -Be "8:00 PM"
            $Task.OZOSchedules[0].Valid | Should -BeTrue
        }
    }

    Describe "Bug 5: Set-OZOScheduledTask replaces the task in place" {
        BeforeEach {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:Definition.Parameters = "-Changed"
        }
        It "keeps the original task when registering the new definition fails" {
            Mock -ModuleName OZOTaskScheduler -CommandName Register-ScheduledTask -MockWith { throw "Registration failed." }
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "Failed to register the Example task"
        }
        It "doesn't unregister the task" {
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Unregister-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
            (Get-OZOScheduledTask -TaskName "Example").Parameters | Should -Be "-Changed"
        }
        It "replaces a task in a subfolder in that folder" {
            $script:OZOTestTasks.Clear()
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -TaskPath "\Contoso\"))
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            $script:OZOTestTasks[0].TaskPath | Should -Be "\Contoso\"
            (Get-OZOScheduledTask -TaskName "Example").Parameters | Should -Be "-Changed"
        }
        It "changes nothing when the name exists in more than one folder" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -TaskPath "\Contoso\"))
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 2
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly
        }
        It "OZOTask.UpdateTask() validates before changing anything" {
            InModuleScope OZOTaskScheduler {
                $Task = [OZOTask]::new("Example", "C:\DoesNotExist\Missing.ps1", "", "", $false, $null, "SYSTEM", $false, $true, $false, $null, $false, $null)
                $Task.UpdateTask()
            }
            $script:OZOTestTasks.Count | Should -Be 1
        }
    }

    Describe "Bug 6 and I6: one lookup per read, one validation per change" {
        It "Get-OZOScheduledTask calls Get-ScheduledTask once for an existing task" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            $null = Get-OZOScheduledTask -TaskName "Example"
            Should -Invoke Get-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter { @($TaskName)[0] -eq "Example" }
        }
        It "Get-OZOScheduledTask logs one error for a name that exists in more than one folder" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -TaskPath "\A\"))
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -TaskPath "\B\"))
            $null = Get-OZOScheduledTask -TaskName "Example"
            @(Get-OZOTestLogMessage -Level Error).Count | Should -Be 1
        }
        It "GetExistingTask() names the task in its message when the task isn't found" {
            InModuleScope OZOTaskScheduler {
                ([OZOTask]::new("Missing")).GetExistingTask()
            }
            $Messages = @(Get-OZOTestLogMessage -Level Error)
            $Messages.Count | Should -Be 1
            $Messages[0] | Should -Not -Match "with error \.$"
            $Messages[0] | Should -Match "Missing"
        }
        It "<Command> logs a validation warning once" -ForEach @(
            @{ Command = "New-OZOScheduledTask" }
            @{ Command = "Set-OZOScheduledTask" }
        ) {
            # Create the task first for Set-OZOScheduledTask, then clear the log
            If ($Command -eq "Set-OZOScheduledTask") { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) }
            $script:OZOTestLogger.Messages.Clear()
            $script:Definition.AtLogon = $true
            & $Command -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            @(Get-OZOTestLogMessage -Level Warning).Count | Should -Be 1
        }
    }

    Describe "I5 and I7: Export writes the same JSON in both editions" {
        BeforeEach {
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OutFile = Join-Path -Path $TestDrive -ChildPath "Export.json"
        }
        It "writes a single weekly schedule as a list of one schedule" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile
            $Exported = Get-Content -LiteralPath $script:OutFile -Raw | ConvertFrom-Json
            @($Exported.Schedules).Count | Should -Be 1
            @($Exported.Schedules)[0].WeekDay | Should -Be "Monday"
            @($Exported.Schedules)[0].StartTime | Should -Be "8:00 AM"
        }
        It "writes UTF-8 with a byte order mark" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile
            $Bytes = [System.IO.File]::ReadAllBytes($script:OutFile)
            $Bytes[0..2] | Should -Be @(0xEF, 0xBB, 0xBF)
        }
        It "writes to a relative path in the current location" {
            Push-Location -LiteralPath $TestDrive
            Try {
                Export-OZOScheduledTask -TaskName "Example" -OutFile ".\Relative.json"
            } Finally {
                Pop-Location
            }
            Test-Path -LiteralPath (Join-Path -Path $TestDrive -ChildPath "Relative.json") | Should -BeTrue
        }
        It "round-trips a single schedule through New-OZOScheduledTask" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile
            $script:OZOTestTasks.Clear()
            New-OZOScheduledTask -JsonFile $script:OutFile
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 1
        }
    }

    Describe "Bug 4: every no-op and failure writes a verbose message" {
        It "<Command> explains a no-op for a missing task" -ForEach @(
            @{ Command = "Disable-OZOScheduledTask"; Pattern = "no change was made" }
            @{ Command = "Enable-OZOScheduledTask"; Pattern = "no change was made" }
            @{ Command = "Remove-OZOScheduledTask"; Pattern = "no change was made" }
            @{ Command = "Get-OZOScheduledTask"; Pattern = "only its Name property set" }
        ) {
            $Verbose = & $Command -TaskName "Missing" -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }
            ($Verbose.Message -join "`n") | Should -Match $Pattern
        }
        It "Export-OZOScheduledTask explains why it wrote no file" {
            $Verbose = Export-OZOScheduledTask -TaskName "Missing" -OutFile (Join-Path -Path $TestDrive -ChildPath "Missing.json") -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "no file was written"
        }
        It "New-OZOScheduledTask explains a no-op for a task that already exists" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            $Verbose = New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "already exists"
        }
        It "<Command> explains a definition that fails validation" -ForEach @(
            @{ Command = "New-OZOScheduledTask" }
            @{ Command = "Set-OZOScheduledTask" }
        ) {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Other"))
            If ($Command -eq "Set-OZOScheduledTask") { $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example")) }
            $script:Definition.AtReboot = $false
            $Verbose = & $Command -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "failed validation"
        }
        It "<Command> explains unreadable JSON" -ForEach @(
            @{ Command = "New-OZOScheduledTask" }
            @{ Command = "Set-OZOScheduledTask" }
        ) {
            $Verbose = & $Command -JsonString "{ not json" -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "couldn't be read"
        }
        It "Set-OZOScheduledTask explains a no-op for a missing task" {
            $Verbose = Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "no change was made"
        }
        It "<Command> explains a failed registration" -ForEach @(
            @{ Command = "New-OZOScheduledTask" }
            @{ Command = "Set-OZOScheduledTask" }
        ) {
            If ($Command -eq "Set-OZOScheduledTask") { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) }
            Mock -ModuleName OZOTaskScheduler -CommandName Register-ScheduledTask -MockWith { throw "Registration failed." }
            $Verbose = & $Command -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "Failed to"
        }
        It "<Command> explains a failure from Task Scheduler" -ForEach @(
            @{ Command = "Disable-OZOScheduledTask"; Mocked = "Disable-ScheduledTask" }
            @{ Command = "Enable-OZOScheduledTask"; Mocked = "Enable-ScheduledTask" }
            @{ Command = "Remove-OZOScheduledTask"; Mocked = "Unregister-ScheduledTask" }
        ) {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            Mock -ModuleName OZOTaskScheduler -CommandName $Mocked -RemoveParameterType InputObject -MockWith { throw "Access is denied." }
            $Verbose = & $Command -TaskName "Example" -Confirm:$false -Verbose 4>&1
            ($Verbose.Message -join "`n") | Should -Match "Failed to"
        }
        It "writes nothing to the output stream without -PassThru" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) -Verbose 4>$null | Should -BeNullOrEmpty
            Disable-OZOScheduledTask -TaskName "Example" -Verbose 4>$null | Should -BeNullOrEmpty
        }
    }

    Describe "Bug 10: a past OnceDateTime is skipped with a warning when another trigger remains" {
        BeforeEach {
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = "2000-01-01T09:00:00"; RandomDelay = 0 }
        }
        It "registers the startup trigger and skips the one-time trigger" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:OZOTestTasks.Count | Should -Be 1
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskTimeTrigger" }).Count | Should -Be 0
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 1
            (Get-OZOTestLogMessage -Level Warning) -join "`n" | Should -Match "is in the past, so the one-time trigger will be skipped"
        }
        It "registers the weekly triggers and skips the one-time trigger" {
            $script:Definition.AtReboot = $false
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = 0 })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 1
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskTimeTrigger" }).Count | Should -Be 0
        }
        It "still rejects a past date when Once is the only trigger" {
            $script:Definition.AtReboot = $false
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "OnceDateTime is not valid"
        }
        It "still rejects a OnceDateTime that isn't a date, even with other triggers" {
            $script:Definition.OnceDateTime.DateTime = "someday"
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 0 -Exactly
        }
        It "lets an exported task whose one-time trigger has passed be set again" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Action (New-ScheduledTaskAction -Execute "cmd.exe" -Argument ('/Q /C "' + $script:Script + '" ') -WorkingDirectory ([String]$TestDrive)) -Trigger @((New-ScheduledTaskTrigger -AtStartup), (New-ScheduledTaskTrigger -Once -At "2000-01-01T09:00:00"))))
            $OutFile = Join-Path -Path $TestDrive -ChildPath "Expired.json"
            Export-OZOScheduledTask -TaskName "Example" -OutFile $OutFile
            Set-OZOScheduledTask -JsonFile $OutFile
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskBootTrigger" }).Count | Should -Be 1
        }
    }

    Describe "D1: Export reports a failed write as a failure" {
        BeforeEach {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            $script:OutFile = Join-Path -Path $TestDrive -ChildPath "MissingFolder\Export.json"
        }
        It "writes the failure verbose message, not the success message" {
            $Verbose = Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile -Verbose -ErrorAction SilentlyContinue 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }
            ($Verbose.Message -join "`n") | Should -Not -Match "Exported the task"
            ($Verbose.Message -join "`n") | Should -Match "Failed to export the task 'Example'"
        }
        It "logs an error through OZOLogger" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile -ErrorAction SilentlyContinue
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "Failed to write the Example task to"
        }
        It "still writes the write error to the error stream, once" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile -ErrorAction SilentlyContinue -ErrorVariable WriteErrors
            @($WriteErrors).Count | Should -Be 1
            $WriteErrors[0].Exception.InnerException | Should -BeOfType [System.IO.DirectoryNotFoundException]
        }
        It "still lets -ErrorAction Stop and try/catch catch the write error" {
            { Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile -ErrorAction Stop } | Should -Throw -ExceptionType ([System.Management.Automation.MethodInvocationException])
        }
        It "writes nothing to the output stream" {
            Export-OZOScheduledTask -TaskName "Example" -OutFile $script:OutFile -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }
    }
    Describe "Bug 9: an AtLogon-only task runs as the user who logs on" {
        BeforeAll {
            # Convert a principal's GroupId, which may be a SID or a localized account name, to a SID
            Function ConvertTo-OZOTestSid {
                Param ([String]$Account)
                If ($Account -match '^S-1-') { return $Account }
                return ([System.Security.Principal.NTAccount]$Account).Translate([System.Security.Principal.SecurityIdentifier]).Value
            }
        }
        BeforeEach {
            $script:Definition.AtReboot = $false
            $script:Definition.AtLogon = $true
        }
        It "registers the task for the Users group (S-1-5-32-545), not as the registering account" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter { $null -ne $Principal -and [String]::IsNullOrEmpty($User) }
            $Registered = $script:OZOTestTasks[0].Principal
            ConvertTo-OZOTestSid -Account $Registered.GroupId | Should -Be "S-1-5-32-545"
            [String]$Registered.LogonType | Should -Be "Group"
            [String]$Registered.RunLevel | Should -Be "Limited"
        }
        It "keeps the Users principal when Set-OZOScheduledTask replaces the task" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $script:Definition.Parameters = "-Changed"
            Set-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            ConvertTo-OZOTestSid -Account $script:OZOTestTasks[0].Principal.GroupId | Should -Be "S-1-5-32-545"
        }
        It "still runs a task with other triggers as SYSTEM" {
            $script:Definition.AtReboot = $true
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            Should -Invoke Register-ScheduledTask -ModuleName OZOTaskScheduler -Times 1 -Exactly -ParameterFilter { $User -eq "SYSTEM" -and $null -eq $Principal }
        }
    }
    Describe "Bug 9b: each user who logs on gets a run of an AtLogon-only task" {
        BeforeEach {
            $script:Definition.AtReboot = $false
            $script:Definition.AtLogon = $true
        }
        It "uses MultipleInstances Parallel when Settings is omitted" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Settings.MultipleInstances | Should -Be "Parallel"
        }
        It "uses MultipleInstances Parallel when Settings doesn't set it" {
            $script:Definition | Add-Member -NotePropertyName Settings -NotePropertyValue ([PSCustomObject]@{ Compatibility = "Win8"; Hidden = $true })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Settings.MultipleInstances | Should -Be "Parallel"
        }
        It "respects an explicit MultipleInstances value <Value>" -ForEach @(
            @{ Value = "Queue" }
            @{ Value = "IgnoreNew" }
        ) {
            $script:Definition | Add-Member -NotePropertyName Settings -NotePropertyValue ([PSCustomObject]@{ Compatibility = "Win8"; MultipleInstances = $Value })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Settings.MultipleInstances | Should -Be $Value
        }
        It "keeps the module default IgnoreNew for a task with other triggers" {
            $script:Definition.AtLogon = $false
            $script:Definition.AtReboot = $true
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Settings.MultipleInstances | Should -Be "IgnoreNew"
        }
    }
    # Review 2026-12-08 (Pshelly): R1-R5
    Describe "R1: a RandomDelay that isn't a number makes that trigger invalid instead of throwing" {
        It "OZOSchedule is invalid, and doesn't throw, when RandomDelay is 'abc'" {
            InModuleScope OZOTaskScheduler {
                ([OZOSchedule]::new([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = "abc" })).Valid | Should -BeFalse
            }
        }
        It "OZOOnceDateTime is invalid, and doesn't throw, when RandomDelay is 'abc'" {
            InModuleScope OZOTaskScheduler {
                ([OZOOnceDateTime]::new([PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = "abc" })).Valid | Should -BeFalse
            }
        }
        It "still reads a RandomDelay given as a numeric string" {
            InModuleScope OZOTaskScheduler {
                $Schedule = [OZOSchedule]::new([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = "30" })
                $Schedule.Valid | Should -BeTrue
                $Schedule.RandomDelay | Should -Be 30
            }
        }
        It "still treats a missing RandomDelay as 0" {
            InModuleScope OZOTaskScheduler {
                $Schedule = [OZOSchedule]::new([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM" })
                $Schedule.Valid | Should -BeTrue
                $Schedule.RandomDelay | Should -Be 0
            }
        }
        It "still converts RandomDelay <Value> to <Expected>, as assigning it to an Int32 property did in version 1.1.0" -ForEach @(
            @{ Value = ""; Expected = 0 }
            @{ Value = "30.6"; Expected = 31 }
        ) {
            InModuleScope OZOTaskScheduler -Parameters $_ {
                Param ($Value, $Expected)
                $Schedule = [OZOSchedule]::new([PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = $Value })
                $Schedule.RandomDelay | Should -Be $Expected
                $Schedule.Valid | Should -BeTrue
            }
        }
        It "New-OZOScheduledTask registers the valid schedules and skips the one with a bad RandomDelay" {
            $script:Definition.AtReboot = $false
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @(
                [PSCustomObject]@{ WeekDay = "Monday"; StartTime = "8:00 AM"; RandomDelay = "abc" }
                [PSCustomObject]@{ WeekDay = "Friday"; StartTime = "8:00 AM"; RandomDelay = 0 }
            )
            { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) } | Should -Not -Throw
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 1
        }
        It "New-OZOScheduledTask logs an error and creates nothing when Once is the only trigger and its RandomDelay is bad" {
            $script:Definition.AtReboot = $false
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = "abc" }
            { New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress) } | Should -Not -Throw
            $script:OZOTestTasks.Count | Should -Be 0
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "OnceDateTime is not valid"
        }
    }
    Describe "R2: Schedules given as one object, or as version 1.0.x's 5.1 export wrapper, are read" {
        BeforeEach {
            $script:Definition.AtReboot = $false
            $script:Definition.Scheduled = $true
            $script:Json = $script:Definition | ConvertTo-Json -Depth 5 -Compress
        }
        It "reads a single schedule object that isn't in a list" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0}'
            $Json | Should -Match '"Schedules":\{'
            { New-OZOScheduledTask -JsonString $Json } | Should -Not -Throw
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 1
        }
        It "reads the {value, Count} wrapper that version 1.0.x wrote in Windows PowerShell 5.1" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":{"value":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0}],"Count":1}'
            $Json | Should -Match '"value":\['
            { New-OZOScheduledTask -JsonString $Json } | Should -Not -Throw
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 1
        }
        It "reads a wrapper that holds two schedules as two weekly triggers" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":{"value":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}],"Count":2}'
            $Json | Should -Match '"Count":2'
            New-OZOScheduledTask -JsonString $Json
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 2
        }
        It "treats an empty wrapper as no schedules: no error thrown, nothing registered, the no-valid-schedules error logged" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":{"value":[],"Count":0}'
            $Json | Should -Match '"Count":0'
            { New-OZOScheduledTask -JsonString $Json } | Should -Not -Throw
            $script:OZOTestTasks.Count | Should -Be 0
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "no valid schedules were found"
        }
        It "treats Schedules null as no schedules: no error thrown, nothing registered" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":null'
            $Json | Should -Match '"Schedules":null'
            { New-OZOScheduledTask -JsonString $Json } | Should -Not -Throw
            $script:OZOTestTasks.Count | Should -Be 0
        }
        It "still reads a list of schedules" {
            $Json = $script:Json -replace '"Schedules":\[\]', '"Schedules":[{"WeekDay":"Monday","StartTime":"8:00 AM","RandomDelay":0},{"WeekDay":"Friday","StartTime":"8:00 AM","RandomDelay":0}]'
            New-OZOScheduledTask -JsonString $Json
            @($script:OZOTestTasks[0].Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskWeeklyTrigger" }).Count | Should -Be 2
        }
    }
    Describe "R3: a UTC date or time is registered at the right moment in PowerShell 7" {
        BeforeEach {
            # A machine on UTC can't tell the right moment from the wrong one
            $script:LocalOffsetIsZero = ([TimeZoneInfo]::Local.GetUtcOffset([DateTime]::new(2099, 12, 31)) -eq [TimeSpan]::Zero)
            $script:Definition.AtReboot = $false
        }
        It "registers a OnceDateTime of <DateTime> at <ExpectedUtc> UTC" -ForEach @(
            @{ DateTime = "2099-12-31T09:00:00Z"; ExpectedUtc = "2099-12-31 09:00" }
            @{ DateTime = "2099-12-31T09:00:00+02:00"; ExpectedUtc = "2099-12-31 07:00" }
        ) {
            If ($script:LocalOffsetIsZero) { Set-ItResult -Skipped -Because "the local time zone is UTC" }
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = $DateTime; RandomDelay = 0 }
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $StartBoundary = [String]$script:OZOTestTasks[0].Triggers[0].StartBoundary
            $StartBoundary | Should -Not -BeNullOrEmpty
            [DateTimeOffset]::Parse($StartBoundary, [System.Globalization.CultureInfo]::InvariantCulture).UtcDateTime.ToString("yyyy-MM-dd HH:mm", [System.Globalization.CultureInfo]::InvariantCulture) | Should -Be $ExpectedUtc
        }
        It "registers a weekly StartTime given in UTC at the matching local time" {
            If ($script:LocalOffsetIsZero) { Set-ItResult -Skipped -Because "the local time zone is UTC" }
            $script:Definition.Scheduled = $true
            $script:Definition.Schedules = @([PSCustomObject]@{ WeekDay = "Friday"; StartTime = "2099-12-31T20:00:00Z"; RandomDelay = 0 })
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $StartBoundary = [String]$script:OZOTestTasks[0].Triggers[0].StartBoundary
            $StartBoundary | Should -Not -BeNullOrEmpty
            $Expected = [DateTimeOffset]::Parse("2099-12-31T20:00:00Z", [System.Globalization.CultureInfo]::InvariantCulture).LocalDateTime.ToString("HH:mm", [System.Globalization.CultureInfo]::InvariantCulture)
            [DateTimeOffset]::Parse($StartBoundary, [System.Globalization.CultureInfo]::InvariantCulture).LocalDateTime.ToString("HH:mm", [System.Globalization.CultureInfo]::InvariantCulture) | Should -Be $Expected
        }
        It "still registers a OnceDateTime without an offset in local time" {
            $script:Definition.Once = $true
            $script:Definition.OnceDateTime = [PSCustomObject]@{ DateTime = "2099-12-31T09:00:00"; RandomDelay = 0 }
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $StartBoundary = [String]$script:OZOTestTasks[0].Triggers[0].StartBoundary
            [DateTimeOffset]::Parse($StartBoundary, [System.Globalization.CultureInfo]::InvariantCulture).LocalDateTime.ToString("yyyy-MM-dd HH:mm", [System.Globalization.CultureInfo]::InvariantCulture) | Should -Be "2099-12-31 09:00"
        }
    }
    Describe "R4: a JSON file in UTF-8 without a byte order mark is read as UTF-8 (Windows PowerShell 5.1)" {
        BeforeEach {
            $script:JsonFile = Join-Path -Path $TestDrive -ChildPath "Definition.json"
            $script:Name = "Sauvegarde nocturne " + [Char]0x00E9 + "t" + [Char]0x00E9
        }
        It "reads a non-ASCII task name from a UTF-8 file without a BOM" {
            $script:Definition.Name = $script:Name
            [System.IO.File]::WriteAllText($script:JsonFile, ($script:Definition | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
            New-OZOScheduledTask -JsonFile $script:JsonFile
            $script:OZOTestTasks[0].TaskName | Should -BeExactly $script:Name
        }
        It "Set-OZOScheduledTask updates the existing task named in a UTF-8 file without a BOM" {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName $script:Name))
            $script:Definition.Name = $script:Name
            $script:Definition.Parameters = "-Changed"
            [System.IO.File]::WriteAllText($script:JsonFile, ($script:Definition | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
            Set-OZOScheduledTask -JsonFile $script:JsonFile
            @($script:OZOTestTasks).Count | Should -Be 1
            $script:OZOTestTasks[0].TaskName | Should -BeExactly $script:Name
            [String]$script:OZOTestTasks[0].Actions[0].Arguments | Should -Match ([Regex]::Escape('" -Changed'))
        }
        It "still reads a UTF-16LE file with a BOM" {
            $script:Definition.Name = $script:Name
            [System.IO.File]::WriteAllText($script:JsonFile, ($script:Definition | ConvertTo-Json -Depth 5), [System.Text.UnicodeEncoding]::new($false, $true))
            [System.IO.File]::ReadAllBytes($script:JsonFile)[0..1] | Should -Be @(0xFF, 0xFE)
            New-OZOScheduledTask -JsonFile $script:JsonFile
            $script:OZOTestTasks[0].TaskName | Should -BeExactly $script:Name
        }
        It "still reads a UTF-8 file with a BOM" {
            $script:Definition.Name = $script:Name
            [System.IO.File]::WriteAllText($script:JsonFile, ($script:Definition | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($true))
            New-OZOScheduledTask -JsonFile $script:JsonFile
            $script:OZOTestTasks[0].TaskName | Should -BeExactly $script:Name
        }
        It "still reads a file that isn't valid UTF-8 as Get-Content does in this edition" {
            # Write the name with the single byte 0xE9, as a Windows-1252 editor would; it isn't valid UTF-8
            $script:Definition.Name = "Sauvegarde #"
            [Byte[]] $Bytes = [System.Text.Encoding]::ASCII.GetBytes(($script:Definition | ConvertTo-Json -Depth 5))
            $Index = [Array]::IndexOf($Bytes, [Byte]0x23)
            $Index | Should -BeGreaterThan 0
            $Bytes[$Index] = 0xE9
            [System.IO.File]::WriteAllBytes($script:JsonFile, $Bytes)
            $Expected = (Get-Content -LiteralPath $script:JsonFile -Raw | ConvertFrom-Json).Name
            New-OZOScheduledTask -JsonFile $script:JsonFile
            $script:OZOTestTasks[0].TaskName | Should -BeExactly $Expected
        }
    }
    Describe "R5: Export reports a bad OutFile path as an ordinary error and writes nothing elsewhere" {
        BeforeEach {
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example"))
            $script:MissingDrive = [String](@([Char[]](90..68) | Where-Object { $null -eq (Get-PSDrive -Name ([String]$_) -ErrorAction SilentlyContinue) })[0])
            $script:MissingDrive | Should -Not -BeNullOrEmpty
        }
        It "-ErrorAction SilentlyContinue contains the error for a drive that doesn't exist" {
            { Export-OZOScheduledTask -TaskName "Example" -OutFile ($script:MissingDrive + ":\Export.json") -ErrorAction SilentlyContinue } | Should -Not -Throw
        }
        It "still lets -ErrorAction Stop and try/catch catch the error for a drive that doesn't exist" {
            $Caught = $null
            Try {
                Export-OZOScheduledTask -TaskName "Example" -OutFile ($script:MissingDrive + ":\Export.json") -ErrorAction Stop
            } Catch {
                $Caught = $_
            }
            $Caught | Should -Not -BeNullOrEmpty
            $Caught.Exception.GetBaseException() | Should -BeOfType ([System.Management.Automation.DriveNotFoundException])
            $Caught.Exception.Message | Should -BeLike ("*drive with the name '" + $script:MissingDrive + "' does not exist*")
        }
        It "still writes to a PowerShell drive path such as TestDrive:\, with no error and the success verbose message" {
            $Verbose = Export-OZOScheduledTask -TaskName "Example" -OutFile "TestDrive:\Export.json" -Verbose -ErrorVariable WriteErrors 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }
            @($WriteErrors).Count | Should -Be 0
            Test-Path -LiteralPath (Join-Path -Path $TestDrive -ChildPath "Export.json") | Should -BeTrue
            ($Verbose.Message -join "`n") | Should -Match "Exported the task 'Example'"
        }
        It "writes one error, the failure verbose message and an OZOLogger error for a drive that doesn't exist" {
            $Verbose = Export-OZOScheduledTask -TaskName "Example" -OutFile ($script:MissingDrive + ":\Export.json") -Verbose -ErrorAction SilentlyContinue -ErrorVariable WriteErrors 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }
            @($WriteErrors).Count | Should -Be 1
            ($Verbose.Message -join "`n") | Should -Match "Failed to export the task 'Example'"
            (Get-OZOTestLogMessage -Level Error) -join "`n" | Should -Match "Failed to write the Example task to"
        }
        It "refuses a path outside the file system, such as Variable:\, and writes no file in the process folder" {
            $ProcessFolder = [Environment]::CurrentDirectory
            [Environment]::CurrentDirectory = (Get-PSDrive -Name TestDrive).Root
            Try {
                $Verbose = Export-OZOScheduledTask -TaskName "Example" -OutFile "Variable:\OZOExport.json" -Verbose -ErrorAction SilentlyContinue -ErrorVariable WriteErrors 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }
            } Finally {
                [Environment]::CurrentDirectory = $ProcessFolder
            }
            Test-Path -LiteralPath (Join-Path -Path (Get-PSDrive -Name TestDrive).Root -ChildPath "OZOExport.json") | Should -BeFalse
            @($WriteErrors).Count | Should -Be 1
            ($Verbose.Message -join "`n") | Should -Not -Match "Exported the task"
        }
    }
    # Security review 2026-12-08 (PaulBlart): MEDIUM-1 and L1
    Describe "MEDIUM-1: cmd.exe actions quote the whole command line with /S, so a spaced script path can't split" {
        BeforeEach {
            $script:SpacedScript = New-OZOTestScriptFile -Name "My Scripts\Example.cmd"
            $script:Definition.Script = $script:SpacedScript
        }
        It "builds the Argument as /Q /S /C with the script and quoted Parameters inside one pair of outer quotes" {
            $script:Definition.Parameters = '"x y"'
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Actions[0].Arguments | Should -BeExactly ('/Q /S /C ""' + $script:SpacedScript + '" "x y""')
        }
        It "builds the Argument as /Q /S /C when Parameters is empty" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Actions[0].Arguments | Should -BeExactly ('/Q /S /C ""' + $script:SpacedScript + '" "')
        }
        It "reads back Script and Parameters from a new-format action, with Parameters <Parameters>" -ForEach @(
            @{ Parameters = '"x y"' }
            @{ Parameters = 'plain -Switch' }
            @{ Parameters = '' }
        ) {
            $Action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument ('/Q /S /C ""' + $script:SpacedScript + '" ' + $Parameters + '"') -WorkingDirectory ([String]$TestDrive)
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Action $Action))
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Script | Should -BeExactly $script:SpacedScript
            $Task.Parameters | Should -BeExactly $Parameters
            (Get-OZOTestLogMessage -Level Warning) | Should -BeNullOrEmpty
        }
        It "still reads back Script and Parameters from an old-format action" {
            $Action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument ('/Q /C "' + $script:SpacedScript + '" "x y"') -WorkingDirectory ([String]$TestDrive)
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Action $Action))
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Script | Should -BeExactly $script:SpacedScript
            $Task.Parameters | Should -BeExactly '"x y"'
        }
        It "round-trips Script and Parameters through New, Export and New again" {
            $script:Definition.Parameters = '"x y" -Flag'
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $OutFile = Join-Path -Path $TestDrive -ChildPath "RoundTrip.json"
            Export-OZOScheduledTask -TaskName "Example" -OutFile $OutFile
            $Exported = Get-Content -LiteralPath $OutFile -Raw | ConvertFrom-Json
            $Exported.Script | Should -BeExactly $script:SpacedScript
            $Exported.Parameters | Should -BeExactly '"x y" -Flag'
            $script:OZOTestTasks.Clear()
            New-OZOScheduledTask -JsonFile $OutFile
            [String]$script:OZOTestTasks[0].Actions[0].Arguments | Should -BeExactly ('/Q /S /C ""' + $script:SpacedScript + '" "x y" -Flag"')
        }
        It "runs the real script, not a decoy named after the first word of its path, when cmd.exe gets the registered Argument" {
            # The split happens at the first space of the full path, so the TestDrive path itself must have none
            If ([String]$TestDrive -match " ") { Set-ItResult -Skipped -Because "the TestDrive path contains a space" }
            $RealMarker = Join-Path -Path $TestDrive -ChildPath "real-marker.txt"
            $DecoyMarker = Join-Path -Path $TestDrive -ChildPath "decoy-marker.txt"
            $Job = New-OZOTestScriptFile -Name "My Scripts\job.cmd"
            [System.IO.File]::WriteAllText($Job, ('@echo REAL %*>"' + $RealMarker + '"' + "`r`n"), [System.Text.Encoding]::ASCII)
            [System.IO.File]::WriteAllText((Join-Path -Path $TestDrive -ChildPath "My.cmd"), ('@echo DECOY %*>"' + $DecoyMarker + '"' + "`r`n"), [System.Text.Encoding]::ASCII)
            $script:Definition.Script = $Job
            $script:Definition.Parameters = '"x y"'
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            $Argument = [String]$script:OZOTestTasks[0].Actions[0].Arguments
            $Argument | Should -Not -BeNullOrEmpty
            # Start cmd.exe with ProcessStartInfo.Arguments, which passes the string to the process unchanged, as Task Scheduler does; the call operator would re-quote it
            $StartInfo = [System.Diagnostics.ProcessStartInfo]::new((Join-Path -Path $env:SystemRoot -ChildPath "System32\cmd.exe"), $Argument)
            $StartInfo.UseShellExecute = $false
            $StartInfo.CreateNoWindow = $true
            $StartInfo.WorkingDirectory = [String]$TestDrive
            $Process = [System.Diagnostics.Process]::Start($StartInfo)
            $Process.WaitForExit(30000) | Should -BeTrue
            Test-Path -LiteralPath $DecoyMarker | Should -BeFalse
            Test-Path -LiteralPath $RealMarker | Should -BeTrue
            ([System.IO.File]::ReadAllText($RealMarker)).Trim() | Should -BeExactly 'REAL "x y"'
        }
        It "leaves the PowerShell action's Argument unchanged" {
            $script:Definition.Script = New-OZOTestScriptFile -Name "My Scripts\Example.ps1"
            $script:Definition.Parameters = '"x y"'
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Actions[0].Arguments | Should -BeExactly ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "' + $script:Definition.Script + '" "x y"')
        }
    }
    Describe "L1: actions name powershell.exe and cmd.exe by their full System32 path" {
        BeforeEach {
            $script:SystemFolder = [Environment]::GetFolderPath("System")
            $script:SystemFolder | Should -Not -BeNullOrEmpty
        }
        It "registers a .ps1 task with the full path of Windows PowerShell" {
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Actions[0].Execute | Should -BeExactly (Join-Path -Path $script:SystemFolder -ChildPath "WindowsPowerShell\v1.0\powershell.exe")
        }
        It "registers other files with the full path of cmd.exe" {
            $script:Definition.Script = New-OZOTestScriptFile -Name "Example.cmd"
            New-OZOScheduledTask -JsonString ($script:Definition | ConvertTo-Json -Depth 5 -Compress)
            [String]$script:OZOTestTasks[0].Actions[0].Execute | Should -BeExactly (Join-Path -Path $script:SystemFolder -ChildPath "cmd.exe")
        }
        It "still reads back a PowerShell action whose Execute is <Execute>" -ForEach @(
            @{ Execute = "powershell.exe" }
            @{ Execute = "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" }
            @{ Execute = "C:\WINDOWS\System32\WindowsPowerShell\v1.0\powershell.exe" }
        ) {
            $Action = New-ScheduledTaskAction -Execute $Execute -Argument ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "' + $script:Script + '" -X 1') -WorkingDirectory ([String]$TestDrive)
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Action $Action))
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Script | Should -BeExactly $script:Script
            $Task.Parameters | Should -BeExactly "-X 1"
        }
        It "still reads back a cmd.exe action whose Execute is <Execute>" -ForEach @(
            @{ Execute = "cmd.exe" }
            @{ Execute = "%SystemRoot%\System32\cmd.exe" }
            @{ Execute = "C:\WINDOWS\system32\cmd.exe" }
        ) {
            $Action = New-ScheduledTaskAction -Execute $Execute -Argument '/Q /C "C:\Temp\Example.cmd" -X 1' -WorkingDirectory "C:\Temp"
            $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "Example" -Action $Action))
            $Task = Get-OZOScheduledTask -TaskName "Example"
            $Task.Script | Should -BeExactly "C:\Temp\Example.cmd"
            $Task.Parameters | Should -BeExactly "-X 1"
        }
    }
}