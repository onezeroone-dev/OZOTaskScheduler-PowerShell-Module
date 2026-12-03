<#
    .SYNOPSIS
    Runs the OZOTaskScheduler unit tests.
    .DESCRIPTION
    Imports Pester 5.5 or later explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, then runs every test in the Tests\Unit folder. The unit tests mock Task Scheduler and OZOLogger, so they need no elevation and change nothing on the computer. Run the script in both PowerShell 7 and Windows PowerShell 5.1.

    The script exits with the number of failed tests, so 0 means every test passed.
    .PARAMETER Output
    Specifies the Pester output verbosity: None, Normal, Detailed or Diagnostic. The default is Normal.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in PowerShell 7.
    .EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in Windows PowerShell 5.1.
#>
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $false)][ValidateSet("None", "Normal", "Detailed", "Diagnostic")][String]$Output = "Normal"
)
# Import Pester 5.5 or later; Windows PowerShell 5.1 ships with Pester 3.4
Import-Module -Name Pester -MinimumVersion 5.5.0 -ErrorAction Stop
# Configure Pester to run the unit tests
$Configuration = New-PesterConfiguration
$Configuration.Run.Path = (Join-Path -Path $PSScriptRoot -ChildPath "Unit")
$Configuration.Run.PassThru = $true
$Configuration.Output.Verbosity = $Output
# Run the tests
$Result = Invoke-Pester -Configuration $Configuration
# Report the PowerShell and Pester versions, then exit with the number of failed tests
Write-Verbose -Message ("PowerShell " + $PSVersionTable.PSVersion + ", Pester " + (Get-Module -Name Pester).Version)
exit $Result.FailedCount
