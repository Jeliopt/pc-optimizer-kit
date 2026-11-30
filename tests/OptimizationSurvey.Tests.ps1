#Requires -Version 5.1
# Tests for the pre-optimization survey (read-only mode).

BeforeAll {
    $script:Script = Join-Path $PSScriptRoot '..\scripts\Start-Optimization.ps1'
}

Describe 'Start-Optimization survey' {
    It 'writes survey.json with startup, apps, games, emulators and questions' {
        $out = Join-Path $TestDrive 'survey'
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script:Script -OutputPath $out 2>&1 | Out-Null
        $LASTEXITCODE | Should -Be 0

        $surveyPath = Join-Path $out 'survey.json'
        Test-Path -LiteralPath $surveyPath | Should -BeTrue
        $survey = Get-Content -LiteralPath $surveyPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $survey.kind | Should -Be 'optimization-survey'
        $survey.startup -is [System.Array] | Should -BeTrue
        $survey.apps -is [System.Array] | Should -BeTrue
        $survey.games.emulators -is [System.Array] | Should -BeTrue
        @($survey.questions | ForEach-Object { $_.id }) | Should -Contain 'disableStartup'
        @($survey.questions | ForEach-Object { $_.id }) | Should -Contain 'optimizeGames'
        @($survey.questions | ForEach-Object { $_.id }) | Should -Contain 'optimizeEmulators'
        @($survey.questions | ForEach-Object { $_.id }) | Should -Contain 'applySafeChanges'
    }
}
