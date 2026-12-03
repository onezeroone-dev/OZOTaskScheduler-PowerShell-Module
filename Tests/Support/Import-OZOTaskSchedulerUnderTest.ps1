<#
    .SYNOPSIS
    Loads the OZOTaskScheduler module source for unit tests, without elevation.
    .DESCRIPTION
    The module declares #Requires -RunAsAdministrator, so Import-Module fails in a session that isn't elevated. This script reads OZOTaskScheduler.psm1, removes only that #Requires line, and imports the rest as a dynamic module named OZOTaskScheduler, so Pester can mock commands with -ModuleName OZOTaskScheduler. The module file itself is not changed; Module.Tests.ps1 checks that the #Requires line is still there.

    If the OZOLogger module isn't installed, a stub New-OZOLogger function is defined so that the tests can mock it. The tests always mock New-OZOLogger, so the real logger never writes to the event log.
    .EXAMPLE
    . "$PSScriptRoot\..\Support\Import-OZOTaskSchedulerUnderTest.ps1"
    Dot-source this script in a BeforeAll block to load the module under test.
#>
# Determine the path of the module source
$ModuleSourcePath = Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZOTaskScheduler\OZOTaskScheduler.psm1"
$ModuleSourcePath = (Resolve-Path -LiteralPath $ModuleSourcePath).ProviderPath
# Read the module source and remove only the #Requires -RunAsAdministrator line
$ModuleSourceText = (Get-Content -LiteralPath $ModuleSourcePath -Raw) -replace '(?m)^#Requires -RunAsAdministrator[ \t]*\r?$', ''
# Determine if New-OZOLogger is unavailable
If ($null -eq (Get-Command -Name New-OZOLogger -ErrorAction SilentlyContinue)) {
    # New-OZOLogger is unavailable; define a stub so that the tests can mock it
    Function global:New-OZOLogger {
        # Stub; every test mocks this function
    }
}
# Determine if the module is already loaded in this session
If ($null -eq (Get-Module -Name OZOTaskScheduler)) {
    # Module isn't loaded; import the module source as a dynamic module. It is imported only once per session: in Windows PowerShell 5.1, the methods of a class defined by a re-imported module stay bound to the first import, so mocks on a second import never reach them.
    New-Module -Name OZOTaskScheduler -ScriptBlock ([ScriptBlock]::Create($ModuleSourceText)) | Import-Module -Global
}
