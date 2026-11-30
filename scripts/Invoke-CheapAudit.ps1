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
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch { Write-Verbose 'Could not set console encoding.' }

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
    & $scriptPath @arguments 6>$null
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

function Get-PcokValue {
    param($Object, [string]$Name, $Default = 'n/a')
    if ($null -eq $Object) { return $Default }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property -or $null -eq $property.Value) { return $Default }
    return $property.Value
}

$computer = Get-PcokValue -Object $audit -Name 'computer'
$cpu = Get-PcokValue -Object $audit -Name 'cpu'
$memory = Get-PcokValue -Object $baseline -Name 'memory'
$security = Get-PcokValue -Object $audit -Name 'security'
$temperatures = Get-PcokValue -Object $baseline -Name 'temperatures'
$startup = Get-PcokValue -Object $baseline -Name 'startup'
$battery = Get-PcokValue -Object $audit -Name 'battery'

$gpus = @()
if ($null -ne $audit.PSObject.Properties['gpus']) { $gpus = @($audit.gpus) }
$gpuNames = @($gpus | ForEach-Object { Get-PcokValue -Object $_ -Name 'name' }) -join '; '

$topProcesses = @()
if ($null -ne $baseline.PSObject.Properties['topProcesses']) { $topProcesses = @($baseline.topProcesses) }
$top = @($topProcesses | Select-Object -First 5 | ForEach-Object {
    '{0} {1} MB' -f (Get-PcokValue -Object $_ -Name 'name'), [math]::Round((Get-PcokValue -Object $_ -Name 'mb' -Default 0))
}) -join ', '

$startupItems = @()
if ($null -ne $audit.PSObject.Properties['startup']) { $startupItems = @($audit.startup) }
$enabledStartupNames = @($startupItems | Where-Object { (Get-PcokValue -Object $_ -Name 'state') -eq 'enabled' } |
    Select-Object -First 5 | ForEach-Object { Get-PcokValue -Object $_ -Name 'name' }) -join ', '

$hvci = if ((Get-PcokValue -Object $security -Name 'hvci' -Default $false) -eq $true) { 'on' } else { 'off/unknown' }
$vbs = Get-PcokValue -Object (Get-PcokValue -Object $security -Name 'vbs' -Default $null) -Name 'status' -Default 'n/a'
$defender = if ((Get-PcokValue -Object (Get-PcokValue -Object $security -Name 'defender' -Default $null) -Name 'enabled' -Default $false) -eq $true) { 'on' } else { 'off/unknown' }

$cpuTempObject = Get-PcokValue -Object $temperatures -Name 'cpu' -Default $null
$cpuTemp = if ($null -ne $cpuTempObject -and $null -ne $cpuTempObject.PSObject.Properties['tempC'] -and $null -ne $cpuTempObject.tempC) {
    '{0:N1} C' -f $cpuTempObject.tempC
} else { 'unavailable' }
$gpuTempObject = Get-PcokValue -Object $temperatures -Name 'gpu' -Default $null
$gpuTemp = if ($null -ne $gpuTempObject -and $null -ne $gpuTempObject.PSObject.Properties['tempC'] -and $null -ne $gpuTempObject.tempC) {
    '{0:N1} C' -f $gpuTempObject.tempC
} else { 'unavailable' }
$tempSource = Get-PcokValue -Object $temperatures -Name 'source' -Default 'n/a'

$volumes = @()
if ($null -ne $audit.PSObject.Properties['storage'] -and $null -ne $audit.storage.PSObject.Properties['volumes']) {
    $volumes = @($audit.storage.volumes)
}
$systemVolume = $volumes | Where-Object { (Get-PcokValue -Object $_ -Name 'driveLetter') -eq 'C' } | Select-Object -First 1
if ($null -eq $systemVolume) {
    $systemVolume = $volumes | Sort-Object { Get-PcokValue -Object $_ -Name 'sizeGb' -Default 0 } -Descending | Select-Object -First 1
}
$freeGb = Get-PcokValue -Object $systemVolume -Name 'freeGb' -Default $null

$relativeReport = $reportPath
if ($relativeReport.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
    $relativeReport = $relativeReport.Substring($root.Length).TrimStart([char[]]@('\', '/'))
}

$auditErrors = @()
if ($null -ne $audit.PSObject.Properties['errors']) { $auditErrors = @($audit.errors) }
$baselineErrors = @()
if ($null -ne $baseline.PSObject.Properties['errors']) { $baselineErrors = @($baseline.errors) }
$errorCount = $auditErrors.Count + $baselineErrors.Count

Write-Host ''
Write-Host 'PC Optimizer Kit - cheap audit summary' -ForegroundColor Cyan
Write-Host ("Computer : {0} {1}" -f (Get-PcokValue -Object $computer -Name 'manufacturer'), (Get-PcokValue -Object $computer -Name 'model'))
Write-Host ("CPU      : {0} ({1}C/{2}T)" -f (Get-PcokValue -Object $cpu -Name 'name'), (Get-PcokValue -Object $cpu -Name 'cores'), (Get-PcokValue -Object $cpu -Name 'threads'))
Write-Host ("GPU      : {0}" -f $gpuNames)
Write-Host ("RAM      : {0:N1}/{1:N1} GB ({2}% used)" -f (Get-PcokValue -Object $memory -Name 'usedGb' -Default 0), (Get-PcokValue -Object $memory -Name 'totalGb' -Default 0), (Get-PcokValue -Object $memory -Name 'usedPercent' -Default 0))
Write-Host ("Processes: {0}" -f (Get-PcokValue -Object $baseline -Name 'processCount' -Default 0))
Write-Host ("Top      : {0}" -f $top)
Write-Host ("Startup  : enabled={0} disabled={1} unknown={2}" -f (Get-PcokValue -Object $startup -Name 'enabled' -Default 0), (Get-PcokValue -Object $startup -Name 'disabled' -Default 0), (Get-PcokValue -Object $startup -Name 'unknown' -Default 0))
if ($enabledStartupNames) { Write-Host ("Startup  : {0}" -f $enabledStartupNames) }
Write-Host ("Security : HVCI={0} VBS={1} Defender={2}" -f $hvci, $vbs, $defender)
Write-Host ("Temps    : CPU={0} GPU={1} (source: {2})" -f $cpuTemp, $gpuTemp, $tempSource)
if ($null -ne $freeGb) {
    Write-Host ("Storage  : {0:N1} GB free" -f $freeGb)
}
Write-Host ("Battery  : {0} {1}%" -f (Get-PcokValue -Object $battery -Name 'status' -Default 'unknown'), (Get-PcokValue -Object $battery -Name 'chargePercent' -Default 'n/a'))
Write-Host ("Report   : {0}" -f $relativeReport)
if ($errorCount -gt 0) {
    Write-Host ("Warnings : {0} audit/baseline error(s); see the JSON files" -f $errorCount) -ForegroundColor Yellow
}
Write-Host ''
exit 0
