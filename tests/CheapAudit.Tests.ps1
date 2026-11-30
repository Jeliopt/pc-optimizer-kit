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

    It 'fails cleanly when the output path is a file' {
        $blocked = Join-Path $TestDrive 'blocked'
        Set-Content -LiteralPath $blocked -Value 'x'
        $summary = & powershell -NoProfile -ExecutionPolicy Bypass -File $script:Wrapper -OutputPath $blocked 2>&1 | Out-String
        $LASTEXITCODE | Should -Be 1
        $summary | Should -Match 'ERROR:'
        $summary | Should -Match 'output folder'
        $summary | Should -Not -Match [regex]::Escape($env:USERPROFILE)
    }

    It 'fails cleanly when a child script exits nonzero' {
        $sandbox = Join-Path $TestDrive 'wrapper-child-fail'
        $scripts = Join-Path $sandbox 'scripts'
        $lib = Join-Path $scripts 'lib'
        New-Item -ItemType Directory -Force -Path $lib | Out-Null
        Copy-Item -LiteralPath $script:Wrapper -Destination (Join-Path $scripts 'Invoke-CheapAudit.ps1')
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\scripts\lib\CheapSummary.ps1') -Destination (Join-Path $lib 'CheapSummary.ps1')
        Set-Content -LiteralPath (Join-Path $scripts 'Invoke-Audit.ps1') -Value 'exit 1' -Encoding ASCII
        $out = Join-Path $TestDrive 'child-fail-out'
        $summary = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $scripts 'Invoke-CheapAudit.ps1') -OutputPath $out 2>&1 | Out-String
        $LASTEXITCODE | Should -Be 1
        $summary | Should -Match "Step 'audit' failed"
        $summary | Should -Not -Match [regex]::Escape($env:USERPROFILE)
    }
}
