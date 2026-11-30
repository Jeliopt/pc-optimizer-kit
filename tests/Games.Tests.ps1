#Requires -Version 5.1
# Tests for Get-Games.ps1 (read-only game detection).

BeforeAll {
    $script:Script = Join-Path $PSScriptRoot '..\scripts\Get-Games.ps1'
}

Describe 'Get-Games' {
    It 'writes games.json and games.md with the expected shape' {
        $out = Join-Path $TestDrive 'games'
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script:Script -OutputPath $out 2>&1 | Out-Null
        $LASTEXITCODE | Should -Be 0

        $jsonPath = Join-Path $out 'games.json'
        $mdPath = Join-Path $out 'games.md'
        Test-Path -LiteralPath $jsonPath | Should -BeTrue
        Test-Path -LiteralPath $mdPath | Should -BeTrue

        $json = Get-Content -LiteralPath $jsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $json.kind | Should -Be 'games'
        $json.steam -is [System.Array] | Should -BeTrue
        $json.riot -is [System.Array] | Should -BeTrue
        $json.prism -is [System.Array] | Should -BeTrue
        $json.gpuPreferences -is [System.Array] | Should -BeTrue
        (Get-Content -LiteralPath $mdPath -Raw -Encoding UTF8) | Should -Match 'Read-only'
    }
}
