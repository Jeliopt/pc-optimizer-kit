# Cheap, read-only audit wrapper.
# Runs audit -> baseline -> report and prints a compact summary (~30 lines)
# so a free/cheap AI does not have to read the full JSON/Markdown files.
# No system changes. Phase 1 only.

[CmdletBinding()]
param(
    [string]$OutputPath,
    [ValidateSet('en', 'es')][string]$Language = 'es'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = Join-Path $root 'reports\cheap-audit'
}
$OutputPath = [IO.Path]::GetFullPath($OutputPath)
New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null

$auditPath = Join-Path $OutputPath 'audit.json'
$baselinePath = Join-Path $OutputPath 'baseline.json'
$reportPath = Join-Path $OutputPath 'report.md'

$steps = @(
    @{ Name = 'audit'; Script = 'Invoke-Audit.ps1'; Args = @{ OutputPath = $OutputPath; SkipSlow = $true; Language = $Language } },
    @{ Name = 'baseline'; Script = 'Invoke-Baseline.ps1'; Args = @{ OutputPath = $OutputPath } },
    @{ Name = 'report'; Script = 'New-Report.ps1'; Args = @{ AuditPath = $auditPath; BaselinePath = $baselinePath; OutputPath = $reportPath; Language = $Language } }
)

foreach ($step in $steps) {
    $scriptPath = Join-Path $PSScriptRoot $step.Script
    $arguments = $step.Args
    & $scriptPath @arguments
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Step '$($step.Name)' failed with exit code $LASTEXITCODE." -ErrorAction Continue
        exit 1
    }
}

try {
    $audit = Get-Content -LiteralPath $auditPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $baseline = Get-Content -LiteralPath $baselinePath -Raw -Encoding UTF8 | ConvertFrom-Json
}
catch {
    Write-Error "Could not read the generated JSON: $($_.Exception.Message)" -ErrorAction Continue
    exit 1
}

$gpuNames = @($audit.gpus | ForEach-Object { $_.name }) -join '; '
$top = @($baseline.topProcesses | Select-Object -First 3 | ForEach-Object {
    '{0} {1} MB' -f $_.name, [math]::Round($_.mb)
}) -join ', '

$hvci = if ($audit.security.hvci -eq $true) { 'on' } else { 'off/unknown' }
$defender = if ($audit.security.defender.enabled -eq $true) { 'on' } else { 'off/unknown' }

$cpuTemp = if ($null -ne $baseline.temperatures.cpu -and $null -ne $baseline.temperatures.cpu.tempC) {
    '{0:N1} C' -f $baseline.temperatures.cpu.tempC
} else { 'unavailable' }
$gpuTemp = if ($null -ne $baseline.temperatures.gpu -and $null -ne $baseline.temperatures.gpu.tempC) {
    '{0:N1} C' -f $baseline.temperatures.gpu.tempC
} else { 'unavailable' }

$systemVolume = $audit.storage.volumes | Where-Object { $_.driveLetter -eq 'C' } | Select-Object -First 1
if ($null -eq $systemVolume) {
    $systemVolume = $audit.storage.volumes | Sort-Object sizeGb -Descending | Select-Object -First 1
}
$freeGb = if ($null -ne $systemVolume) { $systemVolume.freeGb } else { $null }

Write-Host ''
Write-Host 'PC Optimizer Kit - cheap audit summary' -ForegroundColor Cyan
Write-Host ("Computer : {0} {1}" -f $audit.computer.manufacturer, $audit.computer.model)
Write-Host ("CPU      : {0} ({1}C/{2}T)" -f $audit.cpu.name, $audit.cpu.cores, $audit.cpu.threads)
Write-Host ("GPU      : {0}" -f $gpuNames)
Write-Host ("RAM      : {0:N1}/{1:N1} GB ({2}% used)" -f $baseline.memory.usedGb, $baseline.memory.totalGb, $baseline.memory.usedPercent)
Write-Host ("Processes: {0}" -f $baseline.processCount)
Write-Host ("Top      : {0}" -f $top)
Write-Host ("Startup  : enabled={0} disabled={1} unknown={2}" -f $baseline.startup.enabled, $baseline.startup.disabled, $baseline.startup.unknown)
Write-Host ("Security : HVCI={0} Defender={1}" -f $hvci, $defender)
Write-Host ("Temps    : CPU={0} GPU={1}" -f $cpuTemp, $gpuTemp)
if ($null -ne $freeGb) {
    Write-Host ("Storage  : C: {0:N1} GB free" -f $freeGb)
}
Write-Host ("Battery  : {0} {1}%" -f $audit.battery.status, $audit.battery.chargePercent)
Write-Host ("Report   : {0}" -f $reportPath)
$errorCount = @($audit.errors).Count
if ($errorCount -gt 0) {
    Write-Host ("Warnings : {0} audit error(s); see audit.json" -f $errorCount) -ForegroundColor Yellow
}
Write-Host ''
exit 0
