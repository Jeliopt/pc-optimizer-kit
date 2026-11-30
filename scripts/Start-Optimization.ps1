# Pre-optimization survey and safe apply.
# Survey mode (default): writes survey.json with startup apps, apps, games and emulators.
# Answers mode (-AnswersPath ...): writes a plan; with -Apply, applies HKCU startup/GPU changes only.
# Read-only unless -Apply is explicit.

[CmdletBinding()]
param(
    [string]$AnswersPath,
    [switch]$Apply,
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/WindowsState.ps1"

$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = 'reports\optimization'
}
$out = Resolve-PcokOutputPath -Path $OutputPath -Root $root
$surveyPath = Join-Path $out 'survey.json'
$answersFile = if ($AnswersPath) { [IO.Path]::GetFullPath($AnswersPath) } else { Join-Path $out 'answers.json' }

function Get-PcokRegValue {
    param([string]$Path, [string]$Name)
    $item = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $null }
    $property = $item.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Get-PcokTopApp {
    Get-Process | Group-Object Name | ForEach-Object {
        $sum = ($_.Group | Measure-Object WorkingSet64 -Sum).Sum
        [pscustomobject]@{
            name  = $_.Name
            mb    = [math]::Round($sum / 1MB)
            count = $_.Count
        }
    } | Sort-Object mb -Descending | Select-Object -First 15
}

if (-not $AnswersPath) {
    $result = New-PcokResult -Kind 'optimization-survey'
    $startup = Get-PcokStartup -Result $result
    $gamesDir = Join-Path $out 'games'
    try {
        & (Join-Path $PSScriptRoot 'Get-Games.ps1') -OutputPath $gamesDir | Out-Null
        $games = Get-Content -LiteralPath (Join-Path $gamesDir 'games.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        $games = [pscustomobject]@{ steam = @(); riot = @(); prism = @(); epic = @(); emulators = @() }
        Add-PcokError -Result $result -Source 'Start-Optimization.Get-Games' -Message $_.Exception.Message
    }

    $enabledStartup = @($startup | Where-Object { $_.state -eq 'enabled' })
    $apps = @(Get-PcokTopApp)
    $survey = [ordered]@{
        schemaVersion = '1.0'
        kind          = 'optimization-survey'
        generatedAt   = (Get-Date).ToString('o')
        startup       = $enabledStartup
        apps          = $apps
        games         = $games
        questions     = @(
            [ordered]@{ id = 'disableStartup'; prompt = 'Which startup apps should be disabled?'; options = @($enabledStartup | ForEach-Object { $_.name }) }
            [ordered]@{ id = 'closeApps'; prompt = 'Which apps should close before gaming?'; options = @($apps | ForEach-Object { $_.name }) }
            [ordered]@{ id = 'optimizeGames'; prompt = 'Which games should be optimized?'; options = @(@($games.steam | ForEach-Object { $_.name }) + @($games.riot | ForEach-Object { $_.name }) + @($games.prism | ForEach-Object { $_.name }) + @($games.epic | ForEach-Object { $_.name })) }
            [ordered]@{ id = 'optimizeEmulators'; prompt = 'Which emulators should be optimized?'; options = @($games.emulators | ForEach-Object { $_.name }) }
            [ordered]@{ id = 'applySafeChanges'; prompt = 'Apply safe startup/GPU changes?'; type = 'bool' }
            [ordered]@{ id = 'notes'; prompt = 'Anything else the agent should know?'; type = 'string' }
        )
        errors        = @($result.errors)
        notes         = @('Survey only. No changes applied. Fill answers.json, then rerun with -AnswersPath and -Apply.')
    }
    Write-PcokJson -InputObject $survey -Path $surveyPath | Out-Null
    Write-Host "Survey written: $surveyPath"
    Write-Host "Next: answer the questions in $answersFile, then run:"
    Write-Host "  powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Start-Optimization.ps1 -AnswersPath `"$answersFile`" -Apply"
    exit 0
}

if (-not (Test-Path -LiteralPath $answersFile -PathType Leaf)) {
    throw "Answers file not found: $(Split-Path -Leaf $answersFile)"
}
$answers = Get-Content -LiteralPath $answersFile -Raw -Encoding UTF8 | ConvertFrom-Json
$startup = Get-PcokStartup
$shouldApply = $Apply -and ($answers.applySafeChanges -eq $true)

$backupDir = Join-Path $out 'backup'
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$approvedRun = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$approvedRun32 = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
$gpuKeyPath = 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
$regRun = Join-Path $backupDir 'StartupApproved-Run.reg'
$regRun32 = Join-Path $backupDir 'StartupApproved-Run32.reg'
$regGpu = Join-Path $backupDir 'UserGpuPreferences.reg'

function Export-PcokRegKey {
    param([string]$KeyPath, [string]$FilePath)
    $psPath = $KeyPath -replace '^HKCU\\', 'HKCU:\'
    if (-not (Test-Path -LiteralPath $psPath)) { return $null }
    & reg.exe export $KeyPath $FilePath /y 2>$null | Out-Null
    if (Test-Path -LiteralPath $FilePath) { return $FilePath }
    return $null
}

$backups = @()
$backupPairs = @(
    @{ Key = $approvedRun; File = $regRun }
    @{ Key = $approvedRun32; File = $regRun32 }
    @{ Key = $gpuKeyPath; File = $regGpu }
)
foreach ($pair in $backupPairs) {
    $file = Export-PcokRegKey -KeyPath $pair.Key -FilePath $pair.File
    if ($file) { $backups += $file }
}

$changes = [ordered]@{
    schemaVersion = '1.0'
    kind          = 'optimization-plan'
    generatedAt   = (Get-Date).ToString('o')
    applied       = $false
    disableStartup = @()
    gpuPreference = @()
    closeApps     = @($answers.closeApps)
    optimizeGames = @($answers.optimizeGames)
    optimizeEmulators = @($answers.optimizeEmulators)
    notes         = @()
    backup        = $backups
}

$approvedPaths = @{
    'HKCU:Run'   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    'HKCU:Run32' = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
}
foreach ($name in @($answers.disableStartup)) {
    $entry = $startup | Where-Object { $_.name -eq $name -and $_.location -match '^HKCU' } | Select-Object -First 1
    if ($null -eq $entry) {
        $changes.notes += "Startup '$name' not found in HKCU; skipped (HKLM needs admin)."
        continue
    }
    $sub = if ($entry.location -match 'Run32') { 'HKCU:Run32' } else { 'HKCU:Run' }
    $approvedKey = $approvedPaths[$sub]
    $existing = Get-PcokRegValue -Path $approvedKey -Name $name
    if ($null -eq $existing) {
        $bytes = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    }
    else {
        $bytes = [byte[]]$existing.Clone()
        $bytes[0] = 3
    }
    if ($shouldApply) { New-ItemProperty -Path $approvedKey -Name $name -PropertyType Binary -Value $bytes -Force | Out-Null }
    $changes.disableStartup += $name
}

if ($null -ne $answers.gpuPreference) {
    $gpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    foreach ($exe in @($answers.gpuPreference)) {
        if ([string]::IsNullOrWhiteSpace($exe)) { continue }
        $existing = Get-PcokRegValue -Path $gpuKey -Name $exe
        if ($null -eq $existing) { $existing = '' }
        if ($existing -notmatch 'GpuPreference=2') {
            $new = if ($existing) { 'GpuPreference=2;' + $existing } else { 'GpuPreference=2;' }
            if ($shouldApply) { New-ItemProperty -Path $gpuKey -Name $exe -PropertyType String -Value $new -Force | Out-Null }
            $changes.gpuPreference += $exe
        }
    }
}

if ($shouldApply) {
    $changes.applied = $true
}

$changesPath = Join-Path $out 'changes.json'
Write-PcokJson -InputObject $changes -Path $changesPath | Out-Null

$rollback = @('# Roll back the safe changes made by Start-Optimization.ps1')
foreach ($backupFile in $backups) {
    $rollback += "reg import `"$backupFile`""
}
$rollback += 'Write-Host "Rollback complete. Sign out or restart for startup changes to take effect."'
Write-PcokMarkdown -Content ($rollback -join "`r`n") -Path (Join-Path $out 'rollback.ps1') | Out-Null

Write-Host "Plan: $changesPath"
Write-Host "Applied: $($changes.applied)"
if ($changes.disableStartup.Count -gt 0) { Write-Host "Startup: $($changes.disableStartup -join ', ')" }
if ($changes.gpuPreference.Count -gt 0) { Write-Host "GPU high performance: $($changes.gpuPreference -join ', ')" }
if (-not $shouldApply) { Write-Host 'No changes applied. Re-run with -Apply after reviewing the plan.' }
exit 0
