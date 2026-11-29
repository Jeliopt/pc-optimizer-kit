BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    $script:NewReport = "$PSScriptRoot/../scripts/New-Report.ps1"
    $script:Fixtures = "$PSScriptRoot/fixtures"
    $script:AuditMin = Join-Path $script:Fixtures 'audit.min.json'
    $script:BaselineMin = Join-Path $script:Fixtures 'baseline.min.json'
}

Describe 'New-Report with audit and baseline fixtures' {
    BeforeAll {
        $script:Out = Join-Path $TestDrive 'report.md'
        & $script:NewReport -AuditPath $script:AuditMin -BaselinePath $script:BaselineMin -OutputPath $script:Out
        $script:ExitCode = $LASTEXITCODE
        $script:Report = Get-Content $script:Out -Raw -Encoding UTF8
    }

    It 'exits with code 0 and writes report.md' {
        $script:ExitCode | Should -Be 0
        Test-Path $script:Out | Should -BeTrue
    }

    It 'renders the required sections in Spanish by default' {
        $script:Report | Should -Match '(?im)^#+ +Resumen'
        $script:Report | Should -Match '(?im)^#+ +Hardware'
        $script:Report | Should -Match '(?im)^#+ +Almacenamiento'
        $script:Report | Should -Match '(?im)^#+ +Bater.a'
        $script:Report | Should -Match '(?im)^#+ +Pantalla'
        $script:Report | Should -Match '(?im)^#+ +Energ.a'
        $script:Report | Should -Match '(?im)^#+ +Inicio'
        $script:Report | Should -Match '(?im)^#+ +Seguridad'
        $script:Report | Should -Match '(?im)^#+ +Perif.ricos'
        $script:Report | Should -Match '(?im)^#+ +Limitaciones'
        $script:Report | Should -Match '(?im)^#+ +Pr.ximos pasos'
    }

    It 'includes CPU and hardware data' {
        $script:Report | Should -Match 'CPU'
        $script:Report | Should -Match 'i7-11800H'
    }

    It 'includes baseline data and does not mark the baseline as unavailable' {
        $script:Report | Should -Match 'RAM usada'
        $script:Report | Should -Match '250'
        $script:Report | Should -Match '51.9'
        $script:Report | Should -Not -Match 'baseline no disponible'
    }

    It 'escapes pipes in markdown tables' {
        $script:Report.Contains('demo\|pipe') | Should -BeTrue
        $script:Report.Contains('demo|pipe') | Should -BeFalse
    }

    It 'is read-only and does not leak profile paths' {
        $script:Report | Should -Match 'Este informe es read-only'
        $profile = $env:USERPROFILE
        if ($profile) {
            $script:Report | Should -Not -Match ([regex]::Escape($profile))
        }
    }
}

Describe 'New-Report with -Language en' {
    BeforeAll {
        $script:EnOut = Join-Path $TestDrive 'report-en.md'
        & $script:NewReport -AuditPath $script:AuditMin -BaselinePath $script:BaselineMin -OutputPath $script:EnOut -Language en
        $script:EnExit = $LASTEXITCODE
        $script:EnReport = Get-Content $script:EnOut -Raw -Encoding UTF8
    }

    It 'renders English sections' {
        $script:EnExit | Should -Be 0
        $script:EnReport | Should -Match '(?im)^#+ +Summary'
        $script:EnReport | Should -Match '(?im)^#+ +Hardware'
        $script:EnReport | Should -Match '(?im)^#+ +Limitations'
        $script:EnReport | Should -Match '(?im)^#+ +Next steps'
        $script:EnReport | Should -Match 'This report is read-only'
    }
}

Describe 'New-Report with a missing baseline' {
    BeforeAll {
        $script:NoBaseOut = Join-Path $TestDrive 'report-nobase.md'
        & $script:NewReport -AuditPath $script:AuditMin -OutputPath $script:NoBaseOut
        $script:NoBaseExit = $LASTEXITCODE
        $script:NoBaseReport = Get-Content $script:NoBaseOut -Raw -Encoding UTF8
    }

    It 'still generates the report' {
        $script:NoBaseExit | Should -Be 0
        Test-Path $script:NoBaseOut | Should -BeTrue
    }

    It 'states the baseline is unavailable' {
        $script:NoBaseReport | Should -Match 'baseline no disponible'
    }
}

Describe 'New-Report with invalid audit JSON' {
    It 'exits 1 with a clear message and no stack trace, without writing output' {
        $bad = Join-Path $TestDrive 'bad-audit.json'
        Set-Content -Path $bad -Value '{ this is not valid json'
        $badOut = Join-Path $TestDrive 'report-bad.md'

        $captured = & $script:NewReport -AuditPath $bad -OutputPath $badOut 2>&1
        $LASTEXITCODE | Should -Be 1

        $messages = @($captured | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } | ForEach-Object { $_.Exception.Message })
        ($messages -join ' ') | Should -Match 'Error fatal del informe'
        ($messages -join ' ') | Should -Match 'JSON'

        Test-Path $badOut | Should -BeFalse

        $text = @($captured | ForEach-Object { [string]$_ }) -join "`n"
        $text | Should -Not -Match '(?i)at .+:line|en l[ií]nea|:l[ií]nea|ScriptStackTrace|CategoryInfo|FullyQualifiedErrorId'
    }
}

Describe 'templates/report.md documents the expected structure' {
    It 'lists the required report sections' {
        $template = Get-Content "$PSScriptRoot/../templates/report.md" -Raw -Encoding UTF8
        $template | Should -Match 'Resumen'
        $template | Should -Match 'Pr.ximos pasos'
        $template | Should -Match 'Limitaciones'
        $template | Should -Match 'read-only'
    }
}
