BeforeAll {
    function script:Find-PcokForbiddenCommand {
        param(
            [string]$Text
        )

        $patterns = @(
            @{ Name = 'Set-ItemProperty';    Pattern = '(?i)\bSet-ItemProperty\b' }
            @{ Name = 'New-ItemProperty';    Pattern = '(?i)\bNew-ItemProperty\b' }
            @{ Name = 'Remove-ItemProperty'; Pattern = '(?i)\bRemove-ItemProperty\b' }
            @{ Name = 'Set-Service';         Pattern = '(?i)\bSet-Service\b' }
            @{ Name = 'Stop-Service';        Pattern = '(?i)\bStop-Service\b' }
            @{ Name = 'Start-Service';       Pattern = '(?i)\bStart-Service\b' }
            @{ Name = 'Checkpoint-Computer'; Pattern = '(?i)\bCheckpoint-Computer\b' }
            @{ Name = 'bcdedit';             Pattern = '(?i)\bbcdedit\b' }
            @{ Name = 'reg add';             Pattern = '(?i)\breg\s+add\b' }
            @{ Name = 'reg delete';          Pattern = '(?i)\breg\s+delete\b' }
            @{ Name = 'powercfg /set';       Pattern = '(?i)\bpowercfg\b[^\r\n]*?/set' }
        )

        $found = [Collections.Generic.List[string]]::new()

        foreach ($line in ($Text -split '\r?\n')) {
            $trimmed = $line.Trim()
            if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith('#')) {
                continue
            }

            foreach ($entry in $patterns) {
                if ($line -match $entry.Pattern) {
                    [void]$found.Add($entry.Name)
                }
            }

            # Remove-Item is only acceptable when scoped to a test scratch
            # area or to one of the kit's own output locations.
            if ($line -match '(?i)\bRemove-Item\b' -and
                $line -notmatch '(?i)(\$TestDrive|\$OutputPath|\$OutFile|\boutput\b|\breports\b)') {
                [void]$found.Add('Remove-Item')
            }
        }

        return ,([string[]]@($found | Sort-Object -Unique))
    }

    $script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    $script:Phase1Scripts = @(
        Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'scripts') -Filter '*.ps1' -File
        Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'scripts/lib') -Filter '*.ps1' -File
    )
}

Describe 'Find-PcokForbiddenCommand detector self-test' {
    It 'detects Set-ItemProperty in a fixture and ignores comment-only lines' {
        $fixture = @'
# Set-ItemProperty -Path HKCU:\Foo -Name Bar -Value 1
$readOnly = Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Mouse'
Set-ItemProperty -Path HKCU:\Foo -Name Bar -Value 1
'@
        $found = Find-PcokForbiddenCommand -Text $fixture
        ($found -contains 'Set-ItemProperty') | Should -BeTrue
        @($found).Count | Should -Be 1
    }

    It 'detects every other forbidden write command family' {
        $fixture = @'
New-ItemProperty -Path HKCU:\Foo -Name A -Value 1
Remove-ItemProperty -Path HKCU:\Foo -Name A
Set-Service -Name Spooler -StartupType Automatic
Stop-Service -Name Spooler
Start-Service -Name Spooler
bcdedit /set testsigning on
reg add HKCU\Foo /v A /d 1
reg delete HKCU\Foo /v A
powercfg /setactive 11111111-2222-3333-4444-555555555555
Checkpoint-Computer -Description 'fixture'
Remove-Item -Path C:\important -Recurse -Force
'@
        $found = Find-PcokForbiddenCommand -Text $fixture
        $expected = @(
            'New-ItemProperty', 'Remove-ItemProperty', 'Set-Service',
            'Stop-Service', 'Start-Service', 'bcdedit', 'reg add',
            'reg delete', 'powercfg /set', 'Checkpoint-Computer', 'Remove-Item'
        )
        foreach ($name in $expected) {
            ($found -contains $name) | Should -BeTrue -Because "detector must flag $name"
        }
    }

    It 'ignores the allowed read-only commands' {
        $fixture = @'
Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
Write-PcokJson -InputObject $result -Path $path
powercfg /getactivescheme
powercfg /list
nvidia-smi --query-gpu=name,temperature.gpu --format=csv,noheader
'@
        (Find-PcokForbiddenCommand -Text $fixture).Count | Should -Be 0
    }

    It 'allows Remove-Item only inside TestDrive or an output path' {
        (Find-PcokForbiddenCommand -Text 'Remove-Item -LiteralPath $TestDrive/old.json -Force').Count | Should -Be 0
        (Find-PcokForbiddenCommand -Text 'Remove-Item -LiteralPath $OutputPath -Force').Count | Should -Be 0
    }
}

Describe 'Phase 1 scripts are read-only' {
    It 'finds the scripts to scan' {
        $script:Phase1Scripts.Count | Should -BeGreaterThan 0
    }

    It 'contains no forbidden write commands in scripts or scripts/lib' {
        $violations = @()
        foreach ($file in $script:Phase1Scripts) {
            $lineNumber = 0
            foreach ($line in @(Get-Content -LiteralPath $file.FullName)) {
                $lineNumber++
                $found = Find-PcokForbiddenCommand -Text $line
                foreach ($name in $found) {
                    $violations += ('{0}:{1}: {2}' -f $file.FullName, $lineNumber, $name)
                }
            }
        }

        $message = if ($violations.Count -gt 0) {
            "Forbidden write commands found:`n$($violations -join "`n")"
        }
        else {
            'Phase 1 scripts must remain read-only.'
        }
        $violations.Count | Should -Be 0 -Because $message
    }
}
