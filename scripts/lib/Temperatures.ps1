. "$PSScriptRoot/Common.ps1"

function ConvertTo-PcokTempNumber {
    param([string]$Text)
    $value = 0.0
    if ([double]::TryParse($Text, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$value)) {
        return $value
    }
    $null
}

function Get-PcokNvidiaSmiOutput {
    $cmd = Get-Command nvidia-smi -ErrorAction SilentlyContinue
    if (-not $cmd) { return $null }
    $lines = & $cmd.Source --query-gpu=name,temperature.gpu,power.draw,clocks.gr --format=csv,noheader,nounits
    if ($LASTEXITCODE -ne 0) { throw "nvidia-smi salio con codigo $LASTEXITCODE" }
    $lines
}

function Get-PcokTemperatures {
    param([object]$Result)
    if ($null -eq $Result) { $Result = New-PcokResult -Kind 'temperatures' }
    $cpu = $null
    $gpu = $null
    $sources = @()

    try {
        $line = @(Get-PcokNvidiaSmiOutput) | Select-Object -First 1
        if ($line) {
            $fields = @(([string]$line) -split ',' | ForEach-Object { $_.Trim() })
            $gpuTemp = ConvertTo-PcokTempNumber $fields[1]
            if ($null -ne $gpuTemp) {
                $gpu = [ordered]@{
                    name     = $fields[0]
                    tempC    = $gpuTemp
                    powerW   = ConvertTo-PcokTempNumber $fields[2]
                    clockMhz = ConvertTo-PcokTempNumber $fields[3]
                }
                $sources += 'nvidia-smi'
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Temperatures.NvidiaSmi' -Message $_.Exception.Message
    }

    try {
        $zones = @(Get-CimInstance -Namespace 'root\wmi' -ClassName MSAcpi_ThermalZoneTemperature)
        $temps = @($zones | Where-Object { $_.CurrentTemperature } | ForEach-Object { ([double]$_.CurrentTemperature / 10) - 273.15 })
        if ($temps.Count -gt 0 -and $null -eq $cpu) {
            $cpu = [ordered]@{ tempC = [math]::Round(($temps | Measure-Object -Maximum).Maximum, 1) }
            $sources += 'wmi-thermal-zone'
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Temperatures.WmiThermalZone' -Message $_.Exception.Message
    }

    if (Get-Process -Name LibreHardwareMonitor -ErrorAction SilentlyContinue) {
        try {
            $sensors = @(Get-CimInstance -Namespace 'root\LibreHardwareMonitor' -ClassName Sensor -Filter "SensorType='Temperature'" |
                Where-Object { $null -ne $_.Value })
            $cpuTemps = @($sensors | Where-Object { $_.Identifier -match '^/(intel|amd)?cpu' } | ForEach-Object { [double]$_.Value })
            $gpuTemps = @($sensors | Where-Object { $_.Identifier -match '^/gpu' } | ForEach-Object { [double]$_.Value })
            if ($cpuTemps.Count -gt 0 -and $null -eq $cpu) {
                $cpu = [ordered]@{ tempC = [math]::Round(($cpuTemps | Measure-Object -Maximum).Maximum, 1) }
                $sources += 'librehardwaremonitor'
            }
            if ($gpuTemps.Count -gt 0 -and $null -eq $gpu) {
                $gpu = [ordered]@{
                    name     = $null
                    tempC    = [math]::Round(($gpuTemps | Measure-Object -Maximum).Maximum, 1)
                    powerW   = $null
                    clockMhz = $null
                }
                $sources += 'librehardwaremonitor'
            }
        }
        catch {
            Add-PcokError -Result $Result -Source 'Temperatures.LibreHardwareMonitor' -Message $_.Exception.Message
        }
    }

    $notes = @(
        'Lecturas de temperatura best-effort; algunos sensores pueden faltar sin privilegios de administrador o sin drivers del fabricante.'
    )
    if ($null -eq $cpu -and $null -eq $gpu) {
        $notes += 'No hay sensores de temperatura disponibles (nvidia-smi, WMI termico o LibreHardwareMonitor).'
    }
    if ($null -ne $cpu -and $sources -contains 'wmi-thermal-zone') {
        $notes += 'La temperatura de WMI proviene de una zona termica ACPI; puede no corresponder al CPU.'
    }

    [ordered]@{
        available = ($null -ne $cpu -or $null -ne $gpu)
        source    = $(if ($sources.Count -gt 0) { $sources -join ',' } else { $null })
        cpu       = $cpu
        gpu       = $gpu
        notes     = $notes
    }
}
