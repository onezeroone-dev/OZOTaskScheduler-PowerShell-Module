BeforeAll {
    # Get the paths of the module files and read the manifest
    $script:ModuleFolder = Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZOTaskScheduler"
    $script:Psm1Path = (Resolve-Path -LiteralPath (Join-Path -Path $script:ModuleFolder -ChildPath "OZOTaskScheduler.psm1")).ProviderPath
    $script:Psd1Path = (Resolve-Path -LiteralPath (Join-Path -Path $script:ModuleFolder -ChildPath "OZOTaskScheduler.psd1")).ProviderPath
    $script:Manifest = Import-PowerShellDataFile -LiteralPath $script:Psd1Path
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOTaskSchedulerUnderTest.ps1")
}

Describe "Module files" {
    It "keeps #Requires -RunAsAdministrator as the first line of the .psm1" {
        (Get-Content -LiteralPath $script:Psm1Path -TotalCount 1) | Should -BeExactly "#Requires -RunAsAdministrator"
    }
    It "parses the .psm1 without errors" {
        $Tokens = $null
        $ParseErrors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($script:Psm1Path, [ref]$Tokens, [ref]$ParseErrors)
        $ParseErrors | Should -BeNullOrEmpty
    }
    It "keeps the .psd1 encoded as UTF-8 with a byte order mark" {
        $Bytes = [System.IO.File]::ReadAllBytes($script:Psd1Path)
        $Bytes[0] | Should -Be 0xEF
        $Bytes[1] | Should -Be 0xBB
        $Bytes[2] | Should -Be 0xBF
        @($Bytes | Where-Object { $_ -eq 0 }).Count | Should -Be 0
    }
    It "keeps the .psd1 and .psm1 content ASCII after any byte order mark" {
        ForEach ($Path in @($script:Psd1Path, $script:Psm1Path)) {
            $Bytes = [System.IO.File]::ReadAllBytes($Path)
            $Start = 0
            If ($Bytes.Count -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) { $Start = 3 }
            @($Bytes[$Start..($Bytes.Count - 1)] | Where-Object { $_ -gt 127 }).Count | Should -Be 0 -Because $Path
        }
    }
    It "carries the GPL-2.0-only notice and SPDX identifier right after the #Requires line" {
        $Head = @(Get-Content -LiteralPath $script:Psm1Path -TotalCount 7)
        $Head[1] | Should -Match '^# Copyright \(C\) 2026(-\d{4})? Andy Lievertz$'
        ($Head -join "`n") | Should -Match 'version 2 only \(GPL-2\.0-only\)'
        $Head[6] | Should -BeExactly '# SPDX-License-Identifier: GPL-2.0-only'
    }
    It "ships a copy of the repository LICENSE in the module folder" {
        $ModuleLicense = Join-Path -Path $script:ModuleFolder -ChildPath "LICENSE"
        $RootLicense = Join-Path -Path $script:ModuleFolder -ChildPath "..\LICENSE"
        Test-Path -LiteralPath $ModuleLicense -PathType Leaf | Should -BeTrue
        (Get-FileHash -LiteralPath $ModuleLicense).Hash | Should -Be (Get-FileHash -LiteralPath $RootLicense).Hash
    }
    It "has no trailing whitespace in the .psm1" {
        @(Get-Content -LiteralPath $script:Psm1Path | Where-Object { $_ -match '[ \t]+$' }).Count | Should -Be 0
    }
    It "spells the CmdletBinding attribute consistently" {
        (Get-Content -LiteralPath $script:Psm1Path -Raw) | Should -Not -MatchExactly 'CmdLetBinding'
    }
    It "spells every return keyword in lowercase" {
        $Tokens = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile($script:Psm1Path, [ref]$Tokens, [ref]$null)
        @($Tokens | Where-Object { $_.Kind -eq [System.Management.Automation.Language.TokenKind]::Return -and $_.Text -cne "return" }).Count | Should -Be 0
    }
}

Describe "Module manifest" {
    It "has an explicit FunctionsToExport list with no wildcards" {
        $script:Manifest.FunctionsToExport | Should -Not -Contain "*"
        @($script:Manifest.FunctionsToExport).Count | Should -BeGreaterThan 0
    }
    It "exports exactly the functions that the module defines and exports" {
        $Exported = (Get-Module -Name OZOTaskScheduler).ExportedFunctions.Keys | Sort-Object
        $Exported | Should -Be ($script:Manifest.FunctionsToExport | Sort-Object)
    }
    It "requires the OZOLogger module by GUID, version 1.2.1 or later" {
        $Required = @($script:Manifest.RequiredModules | Where-Object { $_ -is [Hashtable] -and $_.ModuleName -eq "OZOLogger" })
        $Required.Count | Should -Be 1
        $Required[0].GUID | Should -Be "bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3"
        $Required[0].ModuleVersion | Should -Be "1.2.1"
        @($script:Manifest.RequiredModules).Count | Should -Be 1
    }
    It "doesn't require the OZO module, which the code doesn't use" {
        $script:Manifest.RequiredModules | Should -Not -Contain "OZO"
    }
    It "declares both Windows PowerShell (Desktop) and PowerShell 7 (Core) and still supports 5.1" {
        $script:Manifest.CompatiblePSEditions | Should -Contain "Desktop"
        $script:Manifest.CompatiblePSEditions | Should -Contain "Core"
        $script:Manifest.PowerShellVersion | Should -Be "5.1"
    }
    It "states the copyright holder and GPL-2.0-only" {
        $script:Manifest.Copyright | Should -Match '^Copyright \(C\) 2026(-\d{4})? Andy Lievertz\.'
        $script:Manifest.Copyright | Should -Match 'GNU General Public License, version 2 only \(GPL-2\.0-only\)'
    }
    It "names only the human as Author" {
        $script:Manifest.Author | Should -BeExactly 'Andy Lievertz <alievertz@onezeroone.dev>'
    }
    It "uses OZOTaskScheduler.psm1 as the root module" {
        $script:Manifest.RootModule | Should -Be "OZOTaskScheduler.psm1"
    }
}

Describe "Comment-based help" {
    It "<_> has a synopsis, a description, an example and a link" -ForEach @(
        "Disable-OZOScheduledTask", "Enable-OZOScheduledTask", "Export-OZOScheduledTask", "Get-OZOScheduledTask",
        "New-OZOScheduledTask", "Remove-OZOScheduledTask", "Set-OZOScheduledTask"
    ) {
        $Help = Get-Help -Name $_ -Full
        $Help.Synopsis | Should -Not -BeNullOrEmpty
        $Help.Synopsis | Should -Not -Match "See description"
        ($Help.Description | Out-String) | Should -Not -BeNullOrEmpty
        @($Help.Examples.Example).Count | Should -BeGreaterThan 0
        ($Help.relatedLinks | Out-String) | Should -Match "github.com/onezeroone-dev/OZOTaskScheduler-PowerShell-Module"
    }
    It "<_> doesn't end its notes with the '# Parameters' comment that follows the help block" -ForEach @(
        "Disable-OZOScheduledTask", "Enable-OZOScheduledTask", "Export-OZOScheduledTask", "Get-OZOScheduledTask",
        "New-OZOScheduledTask", "Remove-OZOScheduledTask", "Set-OZOScheduledTask"
    ) {
        $Notes = ((Get-Help -Name $_ -Full).alertSet | Out-String).Trim()
        $Notes | Should -Not -BeNullOrEmpty
        $Notes | Should -Not -Match '(?s)Parameters$'
    }
}
