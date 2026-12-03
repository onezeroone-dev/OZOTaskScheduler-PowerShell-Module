BeforeAll {
    # Load the module under test and the test doubles
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOTaskSchedulerUnderTest.ps1")
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
}

# Each Describe block covers one bug from the review, and each test failed before the bug was fixed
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
}
