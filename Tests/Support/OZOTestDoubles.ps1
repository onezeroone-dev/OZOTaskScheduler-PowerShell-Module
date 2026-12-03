<#
    .SYNOPSIS
    Test doubles for the OZOTaskScheduler unit tests: a fake logger and an in-memory fake Task Scheduler.
    .DESCRIPTION
    Dot-source this script in a BeforeAll block after Import-OZOTaskSchedulerUnderTest.ps1, then call Add-OZOTestMock in a BeforeEach block.

    Add-OZOTestMock mocks New-OZOLogger and the ScheduledTasks commands that read or change registered tasks (Get-, Register-, Unregister-, Enable- and Disable-ScheduledTask). The mocks work on $script:OZOTestTasks, a list of fake task objects, so no real task is ever read or changed. New-ScheduledTaskAction, New-ScheduledTaskTrigger and New-ScheduledTaskSettingsSet are not mocked: they only build objects in memory and work without elevation.

    Like the real Get-ScheduledTask, the fake treats TaskName as a wildcard pattern and searches every folder.
#>

Function New-OZOTestLogger {
    <#
        .SYNOPSIS
        Creates a fake OZOLogger object that records messages instead of writing events.
        .DESCRIPTION
        The object has a Write(Message, Level) script method, like the real OZOLogger class, and a Messages list of PSCustomObjects with Level and Message properties.
        .EXAMPLE
        $Logger = New-OZOTestLogger
        Creates a fake logger.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Test helper; it builds objects in memory or files under the Pester TestDrive only.')]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    Param ()
    # Create the logger object with an empty message list
    $Logger = [PSCustomObject]@{
        Messages = [System.Collections.Generic.List[PSCustomObject]]::new()
    }
    # Add a Write method that records the message and level
    $Logger | Add-Member -MemberType ScriptMethod -Name Write -Value {
        Param ([String]$Message, [String]$Level)
        $this.Messages.Add([PSCustomObject]@{ Level = $Level; Message = $Message })
    }
    # Return the logger
    return $Logger
}

Function New-OZOTestScheduledTask {
    <#
        .SYNOPSIS
        Creates a fake object that looks like a registered task returned by Get-ScheduledTask.
        .DESCRIPTION
        The Action, Trigger and Settings values are real CimInstance objects from the New-ScheduledTask* commands, so the module reads them exactly as it reads a registered task.
        .PARAMETER TaskName
        Specifies the name of the fake task.
        .PARAMETER TaskPath
        Specifies the Task Scheduler folder of the fake task. The default is the root folder (\).
        .PARAMETER Action
        Specifies the task actions.
        .PARAMETER Trigger
        Specifies the task triggers.
        .PARAMETER Settings
        Specifies the task settings.
        .PARAMETER Principal
        The task principal, such as the object from New-ScheduledTaskPrincipal. When it is set, UserId is ignored.
        .PARAMETER UserId
        Specifies the account the task runs as. The default is SYSTEM.
        .EXAMPLE
        New-OZOTestScheduledTask -TaskName "Example" -Trigger (New-ScheduledTaskTrigger -AtStartup)
        Creates a fake task with a startup trigger, a cmd.exe action and default settings.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Test helper; it builds objects in memory or files under the Pester TestDrive only.')]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    Param (
        [Parameter(Mandatory = $true)][String]$TaskName,
        [Parameter(Mandatory = $false)][String]$TaskPath = "\",
        [Parameter(Mandatory = $false)][Object[]]$Action = @(New-ScheduledTaskAction -Execute "cmd.exe" -Argument '/Q /C "C:\Temp\Example.cmd" ' -WorkingDirectory "C:\Temp"),
        [Parameter(Mandatory = $false)][Object[]]$Trigger = @(New-ScheduledTaskTrigger -AtStartup),
        [Parameter(Mandatory = $false)][Object]$Settings = (New-ScheduledTaskSettingsSet),
        [Parameter(Mandatory = $false)][String]$UserId = "SYSTEM",
        [Parameter(Mandatory = $false)][Object]$Principal = $null
    )
    # Return the fake task
    return [PSCustomObject]@{
        TaskName  = $TaskName
        TaskPath  = $TaskPath
        Actions   = @($Action)
        Triggers  = @($Trigger)
        Settings  = $Settings
        Principal = $(If ($null -ne $Principal) { $Principal } Else { [PSCustomObject]@{ UserId = $UserId } })
    }
}

Function New-OZOTestScriptFile {
    <#
        .SYNOPSIS
        Creates an empty script file under the Pester TestDrive and returns its path.
        .PARAMETER Name
        Specifies the file name.
        .EXAMPLE
        $Script = New-OZOTestScriptFile -Name "Example.ps1"
        Creates TestDrive:\Example.ps1 and returns its full path.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Test helper; it builds objects in memory or files under the Pester TestDrive only.')]
    [CmdletBinding()]
    [OutputType([String])]
    Param (
        [Parameter(Mandatory = $true)][String]$Name
    )
    # Create the file and return its full path
    $Path = Join-Path -Path $TestDrive -ChildPath $Name
    $null = New-Item -ItemType File -Path $Path -Force
    return $Path
}

Function New-OZOTestDefinition {
    <#
        .SYNOPSIS
        Returns a valid task definition, as a PSCustomObject, for tests to change and convert to JSON.
        .DESCRIPTION
        The definition has an AtReboot trigger only and no Settings, so the module defaults apply.
        .PARAMETER Name
        Specifies the task name.
        .PARAMETER Script
        Specifies the script path.
        .EXAMPLE
        New-OZOTestDefinition -Name "Example" -Script $Script | ConvertTo-Json -Depth 5 -Compress
        Returns a compressed JSON definition.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Test helper; it builds objects in memory or files under the Pester TestDrive only.')]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    Param (
        [Parameter(Mandatory = $true)][String]$Name,
        [Parameter(Mandatory = $true)][String]$Script
    )
    # Return the definition
    return [PSCustomObject]@{
        Name         = $Name
        Script       = $Script
        Parameters   = ""
        Directory    = ""
        Disabled     = $false
        AtLogon      = $false
        AtReboot     = $true
        Once         = $false
        OnceDateTime = [PSCustomObject]@{}
        Scheduled    = $false
        Schedules    = @()
    }
}

Function Add-OZOTestMock {
    <#
        .SYNOPSIS
        Mocks New-OZOLogger and the ScheduledTasks commands with an in-memory fake Task Scheduler.
        .DESCRIPTION
        Call it in a BeforeEach block. It resets $script:OZOTestTasks (the registered fake tasks) and $script:OZOTestLogger (the fake logger every OZOTask uses).
        .EXAMPLE
        BeforeEach { Add-OZOTestMock }
        Resets the fake Task Scheduler and logger before each test.
    #>
    [CmdletBinding()]
    Param ()
    # Reset the fake Task Scheduler and the fake logger
    $script:OZOTestTasks = [System.Collections.Generic.List[Object]]::new()
    $script:OZOTestLogger = New-OZOTestLogger
    # Mock the logger
    Mock -ModuleName OZOTaskScheduler -CommandName New-OZOLogger -MockWith { $script:OZOTestLogger }
    # Mock Get-ScheduledTask; TaskName is a wildcard pattern and every folder is searched, as in the real command
    Mock -ModuleName OZOTaskScheduler -CommandName Get-ScheduledTask -MockWith {
        # Determine if TaskName was not supplied
        If ($null -eq $TaskName -or $TaskName.Count -eq 0) {
            # TaskName was not supplied; return every task
            return $script:OZOTestTasks.ToArray()
        }
        # Return the tasks whose name matches the pattern
        $Pattern = [String]@($TaskName)[0]
        return @($script:OZOTestTasks | Where-Object { [String]::IsNullOrEmpty($Pattern) -eq $false -and $_.TaskName -like $Pattern })
    }
    # Mock Register-ScheduledTask; it adds a fake task built from the real Action, Trigger and Settings objects
    Mock -ModuleName OZOTaskScheduler -CommandName Register-ScheduledTask -MockWith {
        # Default to the root folder, as the real command does
        $Path = "\"
        # Determine if TaskPath was supplied; use it
        If ([String]::IsNullOrEmpty($TaskPath) -eq $false) { $Path = $TaskPath }
        # Find an existing task with the same name in the same folder
        $Existing = @($script:OZOTestTasks | Where-Object { $_.TaskName -eq $TaskName -and $_.TaskPath -eq $Path })
        # Determine if the task exists and Force is not set
        If ($Existing.Count -gt 0 -and $Force.IsPresent -eq $false) {
            # Task exists and Force is not set; throw as the real command does
            throw "Cannot create a file when that file already exists."
        }
        # Remove the existing task, then add the new one
        ForEach ($Task in $Existing) { $null = $script:OZOTestTasks.Remove($Task) }
        $NewTask = New-OZOTestScheduledTask -TaskName $TaskName -TaskPath $Path -Action $Action -Trigger $Trigger -Settings $Settings -UserId $User -Principal $Principal
        $script:OZOTestTasks.Add($NewTask)
        # Return the new task
        return $NewTask
    }
    # Mock Unregister-ScheduledTask; it removes the input object, or every task whose name matches the pattern
    Mock -ModuleName OZOTaskScheduler -CommandName Unregister-ScheduledTask -RemoveParameterType InputObject -MockWith {
        # Determine if an input object was supplied
        If ($null -ne $InputObject) {
            # Input object was supplied; target it
            $Targets = @($InputObject)
        } Else {
            # No input object was supplied; target every task whose name matches the pattern
            $Targets = @($script:OZOTestTasks | Where-Object { $_.TaskName -like [String]@($TaskName)[0] })
        }
        # Iterate over the targets to remove them
        ForEach ($Task in $Targets) { $null = $script:OZOTestTasks.Remove($Task) }
    }
    # Mock Enable-ScheduledTask; it sets Settings.Enabled to true on the input object or the tasks whose name matches
    Mock -ModuleName OZOTaskScheduler -CommandName Enable-ScheduledTask -RemoveParameterType InputObject -MockWith {
        If ($null -ne $InputObject) { $Targets = @($InputObject) } Else { $Targets = @($script:OZOTestTasks | Where-Object { $_.TaskName -like [String]@($TaskName)[0] }) }
        ForEach ($Task in $Targets) { $Task.Settings.Enabled = $true }
    }
    # Mock Disable-ScheduledTask; it sets Settings.Enabled to false on the input object or the tasks whose name matches
    Mock -ModuleName OZOTaskScheduler -CommandName Disable-ScheduledTask -RemoveParameterType InputObject -MockWith {
        If ($null -ne $InputObject) { $Targets = @($InputObject) } Else { $Targets = @($script:OZOTestTasks | Where-Object { $_.TaskName -like [String]@($TaskName)[0] }) }
        ForEach ($Task in $Targets) { $Task.Settings.Enabled = $false }
    }
    # Check that the class methods see the mocks before any test runs; otherwise a test could reach the real Task Scheduler
    $script:OZOTestTasks.Add((New-OZOTestScheduledTask -TaskName "OZOTestCanary"))
    $Reached = InModuleScope OZOTaskScheduler { ([OZOTask]::new("OZOTestCanary")).Exists() }
    $script:OZOTestTasks.Clear()
    $script:OZOTestLogger.Messages.Clear()
    # Determine if the mocks didn't reach the class methods
    If ($Reached -ne $true) {
        # Mocks didn't reach the class methods; stop before any test can call the real commands
        throw "The ScheduledTasks mocks don't reach the OZOTaskScheduler class methods. Run the tests in a new session."
    }
}

Function Get-OZOTestLogMessage {
    <#
        .SYNOPSIS
        Returns the messages that the fake logger recorded, optionally only those of one level.
        .PARAMETER Level
        Specifies the level to return: Information, Warning or Error. By default, messages of every level are returned.
        .EXAMPLE
        Get-OZOTestLogMessage -Level Error
        Returns the error messages.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    Param (
        [Parameter(Mandatory = $false)][ValidateSet("Information", "Warning", "Error")][String]$Level
    )
    # Return the matching messages
    $script:OZOTestLogger.Messages | Where-Object { [String]::IsNullOrEmpty($Level) -or $_.Level -eq $Level } | ForEach-Object { $_.Message }
}
