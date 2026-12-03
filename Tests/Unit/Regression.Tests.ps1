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
}