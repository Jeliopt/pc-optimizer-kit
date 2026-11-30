BeforeAll {
    function script:Find-PcokForbiddenCommand {
        param(
            [string]$Text
        )

        $tokens = $null
        $parseErrors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$tokens, [ref]$parseErrors)
        if ($parseErrors.Count -gt 0) {
            throw "Cannot analyze invalid PowerShell: $($parseErrors[0].Message)"
        }

        $forbiddenCmdlets = @(
            'Set-ItemProperty'
            'New-ItemProperty'
            'Remove-ItemProperty'
            'Set-Service'
            'Stop-Service'
            'Start-Service'
            'Checkpoint-Computer'
            'Remove-Item'
            'bcdedit'
        )
        $found = [Collections.Generic.List[string]]::new()
        $commands = $ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.CommandAst]
        }, $true)

        foreach ($command in $commands) {
            $name = $command.GetCommandName()
            if ([string]::IsNullOrWhiteSpace($name)) { continue }
            $name = ($name -split '\\')[-1]

            if ($forbiddenCmdlets -contains $name) {
                [void]$found.Add($name)
                continue
            }

            $arguments = @($command.CommandElements |
                Select-Object -Skip 1 |
                Where-Object { $_ -is [System.Management.Automation.Language.StringConstantExpressionAst] } |
                ForEach-Object { $_.Value })

            if ($name -eq 'reg' -and $arguments.Count -gt 0 -and $arguments[0] -in @('add', 'delete')) {
                [void]$found.Add("reg $($arguments[0])")
            }
            if ($name -eq 'powercfg' -and @($arguments | Where-Object { $_ -like '/set*' }).Count -gt 0) {
                [void]$found.Add('powercfg /set')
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

    It 'ignores a forbidden command name inside a string literal' {
        $fixture = @'
$example = 'Set-ItemProperty -Path HKCU:\Foo -Name Bar -Value 1'
'@
        (Find-PcokForbiddenCommand -Text $fixture).Count | Should -Be 0
    }

    It 'ignores a forbidden command name in an inline comment' {
        $fixture = @'
$readOnly = Get-ItemProperty -LiteralPath 'HKCU:\Foo' # Set-ItemProperty -Name Bar -Value 1
'@
        (Find-PcokForbiddenCommand -Text $fixture).Count | Should -Be 0
    }

    It 'ignores forbidden command names in a block comment' {
        $fixture = @'
<#
Set-ItemProperty -Path HKCU:\Foo -Name Bar -Value 1
Remove-Item -Path C:\important
#>
$readOnly = Get-ItemProperty -LiteralPath 'HKCU:\Foo'
'@
        (Find-PcokForbiddenCommand -Text $fixture).Count | Should -Be 0
    }

    It 'flags Remove-Item even when followed by output' {
        $found = Find-PcokForbiddenCommand -Text "Remove-Item C:\important; Write-Output 'done'"
        ($found -contains 'Remove-Item') | Should -BeTrue
        @($found).Count | Should -Be 1
    }
}

Describe 'Phase 1 scripts are read-only' {
    It 'finds the scripts to scan' {
        $script:Phase1Scripts.Count | Should -BeGreaterThan 0
    }

    It 'contains no forbidden write commands in scripts or scripts/lib' {
        $violations = @()
        foreach ($file in $script:Phase1Scripts) {
            $text = [IO.File]::ReadAllText($file.FullName)
            $found = Find-PcokForbiddenCommand -Text $text
            foreach ($name in $found) {
                $violations += ('{0}: {1}' -f $file.FullName, $name)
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
