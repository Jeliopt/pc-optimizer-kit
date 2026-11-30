[CmdletBinding()]
param(
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/Hardware.ps1"
. "$PSScriptRoot/lib/WindowsState.ps1"
. "$PSScriptRoot/lib/Temperatures.ps1"
. "$PSScriptRoot/lib/Reporting.ps1"

function Get-PcokBaselineMemory {
    param([object]$Result)
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        $totalKb = [double]$os.TotalVisibleMemorySize
        $freeKb = [double]$os.FreePhysicalMemory
        $usedKb = $totalKb - $freeKb
        $usedPercent = $null
        if ($totalKb -gt 0) {
            $usedPercent = [math]::Round([math]::Min(100, [math]::Max(0, $usedKb / $totalKb * 100)), 1)
        }
        [ordered]@{
            totalGb     = [math]::Round($totalKb / 1MB, 2)
            freeGb      = [math]::Round($freeKb / 1MB, 2)
            usedGb      = [math]::Round($usedKb / 1MB, 2)
            usedPercent = $usedPercent
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Invoke-Baseline.Get-PcokBaselineMemory' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokBaselineProcesses {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokBaselineProcesses', Justification = 'The API name describes the process collection returned.')]
    param([object]$Result)
    try {
        $procs = @(Get-Process)
        $rows = @($procs | Group-Object -Property Name | ForEach-Object {
            $sum = ($_.Group | Measure-Object -Property WorkingSet64 -Sum).Sum
            [pscustomobject]@{
                name  = $_.Name
                mb    = [math]::Round([double]$sum / 1MB, 1)
                count = $_.Count
            }
        })
        [ordered]@{
            processCount  = $procs.Count
            topProcesses  = @($rows | Sort-Object -Property mb -Descending | Select-Object -First 10)
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Invoke-Baseline.Get-PcokBaselineProcesses' -Message $_.Exception.Message
        [ordered]@{ processCount = 0; topProcesses = @() }
    }
}

function Get-PcokBaselineStartupCounts {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokBaselineStartupCounts', Justification = 'The API name describes the startup count collection returned.')]
    param([object[]]$Startup)
    [ordered]@{
        enabled  = @($Startup | Where-Object { $_.state -eq 'enabled' }).Count
        disabled = @($Startup | Where-Object { $_.state -eq 'disabled' }).Count
        unknown  = @($Startup | Where-Object { $_.state -eq 'unknown' }).Count
    }
}

function ConvertTo-PcokBaselineMarkdown {
    param([Parameter(Mandatory)][object]$Baseline)

    $memory  = Get-PcokMdProp $Baseline 'memory'
    $startup = Get-PcokMdProp $Baseline 'startup'
    $primary = Get-PcokMdProp $Baseline 'display'
    $power   = Get-PcokMdProp $Baseline 'power'
    $temps   = Get-PcokMdProp $Baseline 'temperatures'
    $top     = Get-PcokMdArray (Get-PcokMdProp $Baseline 'topProcesses')
    $notes   = Get-PcokMdArray (Get-PcokMdProp $Baseline 'notes')
    $errors  = Get-PcokMdArray (Get-PcokMdProp $Baseline 'errors')
    $cpu     = Get-PcokMdProp $temps 'cpu'
    $gpu     = Get-PcokMdProp $temps 'gpu'

    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('# PC Optimizer Kit - Baseline Report')
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Summary')
    [void]$sb.AppendLine('- Generated: ' + (Format-PcokMdValue (Get-PcokMdProp $Baseline 'generatedAt')))
    [void]$sb.AppendLine('- Tool version: ' + (Format-PcokMdValue (Get-PcokMdProp $Baseline 'toolVersion')))
    [void]$sb.AppendLine('- Running processes: ' + (Format-PcokMdValue (Get-PcokMdProp $Baseline 'processCount')))
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Memory')
    if ($null -ne $memory) {
        [void]$sb.AppendLine('- Total: ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'totalGb')) + ' GB')
        [void]$sb.AppendLine('- Free: ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'freeGb')) + ' GB')
        [void]$sb.AppendLine('- Used: ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'usedGb')) + ' GB (' + (Format-PcokMdValue (Get-PcokMdProp $memory 'usedPercent')) + '%)')
    }
    else {
        [void]$sb.AppendLine('- Not available')
    }
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Top processes')
    if ($top.Count -eq 0) {
        [void]$sb.AppendLine('- Not available')
    }
    else {
        [void]$sb.AppendLine('| Process | Memory (MB) | Instances |')
        [void]$sb.AppendLine('| --- | ---: | ---: |')
        foreach ($p in $top) {
            [void]$sb.AppendLine('| ' + (Format-PcokMdValue (Get-PcokMdProp $p 'name')) + ' | ' + (Format-PcokMdValue (Get-PcokMdProp $p 'mb')) + ' | ' + (Format-PcokMdValue (Get-PcokMdProp $p 'count')) + ' |')
        }
    }
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Startup')
    [void]$sb.AppendLine('- Enabled: ' + (Format-PcokMdValue (Get-PcokMdProp $startup 'enabled')))
    [void]$sb.AppendLine('- Disabled: ' + (Format-PcokMdValue (Get-PcokMdProp $startup 'disabled')))
    [void]$sb.AppendLine('- Unknown: ' + (Format-PcokMdValue (Get-PcokMdProp $startup 'unknown')))
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Display')
    if ($null -ne $primary) {
        [void]$sb.AppendLine('- Primary: ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'adapter')) + ' - ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'widthPx')) + 'x' + (Format-PcokMdValue (Get-PcokMdProp $primary 'heightPx')) + ' @ ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'refreshHz')) + ' Hz')
    }
    else {
        [void]$sb.AppendLine('- Not available')
    }
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Power')
    if ($null -ne $power) {
        [void]$sb.AppendLine('- Active scheme: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeScheme')))
        [void]$sb.AppendLine('- Scheme GUID: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeSchemeGuid')))
        [void]$sb.AppendLine('- AC overlay: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'acOverlay')))
        [void]$sb.AppendLine('- DC overlay: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'dcOverlay')))
    }
    else {
        [void]$sb.AppendLine('- Not available')
    }
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Temperatures')
    if ($null -ne $temps) {
        [void]$sb.AppendLine('- Available: ' + (Format-PcokMdValue (Get-PcokMdProp $temps 'available')))
        [void]$sb.AppendLine('- Source: ' + (Format-PcokMdValue (Get-PcokMdProp $temps 'source')))
        $cpuTemp = Get-PcokMdProp $cpu 'tempC'
        $gpuTemp = Get-PcokMdProp $gpu 'tempC'
        [void]$sb.AppendLine('- CPU: ' + (Format-PcokMdValue $cpuTemp) + $(if ($null -ne $cpuTemp) { ' C' } else { '' }))
        [void]$sb.AppendLine('- GPU: ' + (Format-PcokMdValue $gpuTemp) + $(if ($null -ne $gpuTemp) { ' C' } else { '' }))
    }
    else {
        [void]$sb.AppendLine('- Not available')
    }
    [void]$sb.AppendLine()

    [void]$sb.AppendLine('## Notes')
    [void]$sb.AppendLine('- Read-only; no system changes were applied.')
    foreach ($n in $notes) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue $n))
    }
    foreach ($e in $errors) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue (Get-PcokMdProp $e 'source')) + ': ' + (Format-PcokMdValue (Get-PcokMdProp $e 'message')))
    }

    return $sb.ToString()
}

try {
    if ([string]::IsNullOrWhiteSpace($OutputPath)) {
        $OutputPath = Join-Path 'reports' (Get-PcokTimestamp)
    }

    $result = New-PcokResult -Kind 'baseline'

    $result.memory = Get-PcokBaselineMemory -Result $result
    $processes = Get-PcokBaselineProcesses -Result $result
    $result.processCount = $processes.processCount
    $result.topProcesses = $processes.topProcesses

    $startupRows = Get-PcokStartup -Result $result
    $result.startup = Get-PcokBaselineStartupCounts -Startup $startupRows

    $display = Get-PcokDisplay -Result $result
    $result.display = $(if ($null -ne $display) { $display.primary } else { $null })

    $result.power = Get-PcokPower -Result $result
    $result.temperatures = Get-PcokTemperatures -Result $result

    $result.notes += 'Boot time: measurement pending (requires reboot or ETW tracing); not measured in this baseline.'

    $out = Resolve-PcokOutputPath -Path $OutputPath -Root (Split-Path $PSScriptRoot -Parent)
    $jsonPath = Join-Path $out 'baseline.json'
    $mdPath = Join-Path $out 'baseline.md'

    Write-PcokJson -InputObject $result -Path $jsonPath | Out-Null
    Write-PcokMarkdown -Content (ConvertTo-PcokBaselineMarkdown -Baseline $result) -Path $mdPath | Out-Null

    Write-Host "Baseline generated: $jsonPath"
    exit 0
}
catch {
    Write-Error -ErrorAction Continue "Fatal baseline error: $($_.Exception.Message)"
    exit 1
}
