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

    It 'writes a plan in answers mode without applying changes' {
        $out = Join-Path $TestDrive 'apply-plan'
        New-Item -ItemType Directory -Force -Path $out | Out-Null
        $answers = [ordered]@{
            disableStartup    = @('NonexistentStartup')
            closeApps         = @()
            optimizeGames     = @()
            optimizeEmulators = @()
            gpuPreference     = @('C:\Nonexistent\fake.exe')
            applySafeChanges  = $false
            notes             = 'test'
        }
        $answersPath = Join-Path $out 'answers.json'
        $answers | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $answersPath -Encoding UTF8
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script:Script -AnswersPath $answersPath -OutputPath $out 2>&1 | Out-Null
        $LASTEXITCODE | Should -Be 0
        $changes = Get-Content -LiteralPath (Join-Path $out 'changes.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        $changes.kind | Should -Be 'optimization-plan'
        $changes.applied | Should -BeFalse
        Test-Path -LiteralPath (Join-Path $out 'rollback.ps1') | Should -BeTrue
    }
}
