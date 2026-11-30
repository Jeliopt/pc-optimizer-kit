# Detects installed games and current per-game GPU preferences.
# Read-only. Phase 1 only.

[CmdletBinding()]
param(
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/lib/Common.ps1"

$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = Join-Path $root 'reports\games'
}
$OutputPath = [IO.Path]::GetFullPath($OutputPath)
New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null

$result = [ordered]@{
    schemaVersion  = '1.0'
    kind           = 'games'
    generatedAt    = (Get-Date).ToString('o')
    steam          = @()
    riot           = @()
    prism          = @()
    epic           = @()
    emulators      = @()
    gpuPreferences = @()
    notes          = @()
}

$steamRoot = 'C:\Program Files (x86)\Steam'
$libraries = @($steamRoot)
$vdf = Join-Path $steamRoot 'steamapps\libraryfolders.vdf'
if (Test-Path -LiteralPath $vdf) {
    $pathMatches = [regex]::Matches((Get-Content -LiteralPath $vdf -Raw -Encoding UTF8), '"path"\s+"([^"]+)"')
    foreach ($match in $pathMatches) {
        $path = $match.Groups[1].Value -replace '\\\\', '\'
        if (Test-Path -LiteralPath $path) { $libraries += $path }
    }
}
$libraries = $libraries | Select-Object -Unique

foreach ($library in $libraries) {
    $common = Join-Path $library 'steamapps\common'
    if (-not (Test-Path -LiteralPath $common)) { continue }
    Get-ChildItem -LiteralPath $common -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch '^(Steamworks Shared|Steam Controller Configs)$' } |
        ForEach-Object {
            $result.steam += [pscustomobject]@{
                name    = $_.Name
                path    = $_.FullName
                library = $library
            }
        }
}

$riotRoot = 'C:\Riot Games'
if (Test-Path -LiteralPath $riotRoot) {
    Get-ChildItem -LiteralPath $riotRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $result.riot += [pscustomobject]@{ name = $_.Name; path = $_.FullName }
    }
}

$prismRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
if (Test-Path -LiteralPath $prismRoot) {
    Get-ChildItem -LiteralPath $prismRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $mods = @(Get-ChildItem -LiteralPath (Join-Path $_.FullName 'mods') -File -ErrorAction SilentlyContinue)
        $result.prism += [pscustomobject]@{ name = $_.Name; path = $_.FullName; mods = $mods.Count }
    }
}

$epicRoot = 'C:\Program Files\Epic Games'
if (Test-Path -LiteralPath $epicRoot) {
    Get-ChildItem -LiteralPath $epicRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $result.epic += [pscustomobject]@{ name = $_.Name; path = $_.FullName }
    }
}

$emulatorCandidates = @(
    @{ Name = 'RetroArch'; Paths = @("$env:APPDATA\RetroArch", 'C:\RetroArch-Win64', 'C:\RetroArch') },
    @{ Name = 'Dolphin'; Paths = @("$env:APPDATA\Dolphin Emulator", 'C:\Program Files\Dolphin') },
    @{ Name = 'PCSX2'; Paths = @("$env:APPDATA\PCSX2", 'C:\Program Files\PCSX2') },
    @{ Name = 'RPCS3'; Paths = @("$env:APPDATA\rpcs3", 'C:\Program Files\RPCS3') },
    @{ Name = 'Ryujinx'; Paths = @("$env:APPDATA\Ryujinx", 'C:\Program Files\Ryujinx') },
    @{ Name = 'yuzu'; Paths = @("$env:APPDATA\yuzu", 'C:\Program Files\yuzu') },
    @{ Name = 'Cemu'; Paths = @("$env:APPDATA\Cemu", 'C:\Program Files\Cemu') },
    @{ Name = 'DuckStation'; Paths = @("$env:APPDATA\DuckStation", 'C:\Program Files\DuckStation') },
    @{ Name = 'PPSSPP'; Paths = @("$env:APPDATA\PPSSPP", 'C:\Program Files\PPSSPP') },
    @{ Name = 'MAME'; Paths = @('C:\MAME', 'C:\Program Files\MAME') },
    @{ Name = 'BlueStacks'; Paths = @('C:\Program Files\BlueStacks_nxt', 'C:\Program Files\BlueStacks') },
    @{ Name = 'LDPlayer'; Paths = @('C:\LDPlayer', 'C:\Program Files\LDPlayer') },
    @{ Name = 'GameLoop'; Paths = @('C:\Program Files\GameLoop') }
)
foreach ($candidate in $emulatorCandidates) {
    $found = @($candidate.Paths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
    if ($found.Count -gt 0) {
        $result.emulators += [pscustomobject]@{ name = $candidate.Name; path = $found[0] }
    }
}

$gpuKey = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$preferences = Get-ItemProperty -Path $gpuKey -ErrorAction SilentlyContinue
if ($null -ne $preferences) {
    $preferences.PSObject.Properties |
        Where-Object { $_.Name -notmatch '^PS' } |
        ForEach-Object {
            $result.gpuPreferences += [pscustomobject]@{ executable = $_.Name; value = $_.Value }
        }
}

$jsonPath = Join-Path $OutputPath 'games.json'
$mdPath = Join-Path $OutputPath 'games.md'
Write-PcokJson -InputObject $result -Path $jsonPath | Out-Null

$lines = @(
    '# Games detected',
    '',
    "Generated: $($result.generatedAt)",
    '',
    '## Steam',
    ''
)
if (@($result.steam).Count -eq 0) { $lines += '_None detected._' }
foreach ($game in $result.steam) { $lines += "- $($game.name) - ``$($game.path)``" }
$lines += @('', '## Riot', '')
if (@($result.riot).Count -eq 0) { $lines += '_None detected._' }
foreach ($game in $result.riot) { $lines += "- $($game.name) - ``$($game.path)``" }
$lines += @('', '## Minecraft / Prism', '')
if (@($result.prism).Count -eq 0) { $lines += '_None detected._' }
foreach ($game in $result.prism) { $lines += "- $($game.name) - ``$($game.path)`` ($($game.mods) mods)" }
$lines += @('', '## Epic', '')
if (@($result.epic).Count -eq 0) { $lines += '_None detected._' }
foreach ($game in $result.epic) { $lines += "- $($game.name) - ``$($game.path)``" }
$lines += @('', '## Emulators', '')
if (@($result.emulators).Count -eq 0) { $lines += '_None detected._' }
foreach ($emulator in $result.emulators) { $lines += "- $($emulator.name) - ``$($emulator.path)``" }
$lines += @('', '## GPU preferences', '')
if (@($result.gpuPreferences).Count -eq 0) { $lines += '_None configured._' }
foreach ($pref in $result.gpuPreferences) { $lines += "- ``$($pref.executable)`` = ``$($pref.value)``" }
$lines += @('', 'Read-only: no game files or system settings were changed.')

Write-PcokMarkdown -Content ($lines -join "`r`n") -Path $mdPath | Out-Null
Write-Host "Games detected: $($result.steam.Count) Steam, $($result.riot.Count) Riot, $($result.prism.Count) Prism, $($result.epic.Count) Epic, $($result.emulators.Count) emulators"
Write-Host "JSON: $jsonPath"
Write-Host "Markdown: $mdPath"
exit 0
