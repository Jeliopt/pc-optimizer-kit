BeforeAll {
    $script:Wrapper = Join-Path $PSScriptRoot '..\scripts\Invoke-CheapAudit.ps1'
}

Describe 'Invoke-CheapAudit wrapper' {
    It 'runs read-only and prints the compact summary' {
        $out = Join-Path $TestDrive 'cheap-audit'
        $summary = & powershell -NoProfile -ExecutionPolicy Bypass -File $script:Wrapper -OutputPath $out 2>&1 | Out-String
        $LASTEXITCODE | Should -Be 0
        $summary | Should -Match 'PC Optimizer Kit'
        $summary | Should -Match 'CPU'
        $summary | Should -Match 'RAM'
        $summary | Should -Match 'Startup'
        $summary | Should -Match 'Security'
        $summary | Should -Match 'Report'
        Test-Path (Join-Path $out 'audit.json') | Should -BeTrue
        Test-Path (Join-Path $out 'baseline.json') | Should -BeTrue
        Test-Path (Join-Path $out 'report.md') | Should -BeTrue
    }
}
