[CmdletBinding()]
param(
    [string]$OutputPath,
    [switch]$SkipSlow,
    [switch]$IncludeSerials,
    [ValidateSet('en', 'es')][string]$Language = 'en'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/Hardware.ps1"
. "$PSScriptRoot/lib/WindowsState.ps1"
. "$PSScriptRoot/lib/Reporting.ps1"

try {
    if ([string]::IsNullOrWhiteSpace($OutputPath)) {
        $OutputPath = Join-Path 'reports' (Get-PcokTimestamp)
    }

    $result = New-PcokResult -Kind 'audit'

    if ($IncludeSerials) {
        if ($Language -eq 'es') {
            $result.notes += 'La recopilación de números de serie está reservada para una fase posterior.'
        }
        else {
            $result.notes += 'Serial collection is reserved for a later phase.'
        }
    }

    $isAdmin = Get-PcokAdminState

    $result.computer    = Get-PcokComputer -Result $result
    $result.os          = Get-PcokOs -Result $result
    $result.cpu         = Get-PcokCpu -Result $result
    $result.gpus        = Get-PcokGpu -Result $result
    $result.memory      = Get-PcokMemory -Result $result
    $result.storage     = Get-PcokStorage -Result $result
    $result.battery     = Get-PcokBattery -Result $result
    $result.display     = Get-PcokDisplay -Result $result

    if ($SkipSlow) {
        $result.drivers = @()
        if ($Language -eq 'es') {
            $result.notes += 'Auditoría de controladores omitida (-SkipSlow).'
        }
        else {
            $result.notes += 'Drivers audit skipped (-SkipSlow).'
        }
    }
    else {
        $result.drivers = Get-PcokDrivers -Result $result
    }

    $result.startup     = Get-PcokStartup -Result $result
    $result.power       = Get-PcokPower -Result $result
    $result.security    = Get-PcokSecurity -IsAdmin $isAdmin -Result $result
    $result.peripherals = Get-PcokPeripherals -Result $result

    $out = Resolve-PcokOutputPath -Path $OutputPath -Root (Split-Path $PSScriptRoot -Parent)
    $jsonPath = Join-Path $out 'audit.json'
    $mdPath = Join-Path $out 'audit.md'

    Write-PcokJson -InputObject $result -Path $jsonPath | Out-Null
    Write-PcokMarkdown -Content (ConvertTo-PcokAuditMarkdown -Audit $result -Language $Language) -Path $mdPath | Out-Null

    if ($Language -eq 'es') {
        Write-Host "Auditoría generada: $jsonPath"
    }
    else {
        Write-Host "Audit generated: $jsonPath"
    }
    exit 0
}
catch {
    $message = $_.Exception.Message
    if ($Language -eq 'es') {
        Write-Error -ErrorAction Continue "Error fatal de la auditoría: $message"
    }
    else {
        Write-Error -ErrorAction Continue "Fatal audit error: $message"
    }
    exit 1
}
