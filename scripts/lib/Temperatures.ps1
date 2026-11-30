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
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokTemperatures', Justification = 'The API name describes the temperature collection returned.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'Result', Justification = 'Reserved for consistency with other probe functions; readings are returned directly.')]
    param([object]$Result)
    $cpu = $null
    $gpu = $null
    $sources = @()
    $notes = @()

    try {
        $line = @(Get-PcokNvidiaSmiOutput) | Select-Object -First 1
        $fields = if ($line) { @(([string]$line) -split ',' | ForEach-Object { $_.Trim() }) } else { @() }
        $gpuTemp = if ($fields.Count -ge 2) { ConvertTo-PcokTempNumber $fields[1] } else { $null }
        if ($null -ne $gpuTemp) {
            $gpu = [ordered]@{
                name     = $fields[0]
                tempC    = $gpuTemp
                powerW   = ConvertTo-PcokTempNumber $fields[2]
                clockMhz = ConvertTo-PcokTempNumber $fields[3]
            }
            $sources += 'nvidia-smi'
        }
        else {
            $notes += 'nvidia-smi no disponible o sin lectura de GPU.'
        }
    }
    catch {
        $notes += "nvidia-smi fallo: $($_.Exception.Message)"
    }

    try {
        $zones = @(Get-CimInstance -Namespace 'root\wmi' -ClassName MSAcpi_ThermalZoneTemperature)
        $temps = @($zones | Where-Object { $_.CurrentTemperature } | ForEach-Object { ([double]$_.CurrentTemperature / 10) - 273.15 })
        if ($temps.Count -gt 0) {
            $cpu = [ordered]@{ tempC = [math]::Round(($temps | Measure-Object -Maximum).Maximum, 1) }
            $sources += 'wmi-thermal-zone'
        }
        else {
            $notes += 'WMI MSAcpi_ThermalZoneTemperature sin zonas con lectura.'
        }
    }
    catch {
        $notes += "WMI MSAcpi_ThermalZoneTemperature no disponible: $($_.Exception.Message)"
    }

    if (Get-Process -Name LibreHardwareMonitor -ErrorAction SilentlyContinue) {
        try {
            $sensors = @(Get-CimInstance -Namespace 'root\LibreHardwareMonitor' -ClassName Sensor -Filter "SensorType='Temperature'" |
                Where-Object { $null -ne $_.Value })
            $cpuTemps = @($sensors | Where-Object { $_.Identifier -match '^/(intel|amd)?cpu' } | ForEach-Object { [double]$_.Value })
            $gpuTemps = @($sensors | Where-Object { $_.Identifier -match '^/((nvidia|amd|intel)?gpu|gpu-)' } | ForEach-Object { [double]$_.Value })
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
            if ($sensors.Count -eq 0) {
                $notes += 'LibreHardwareMonitor sin sensores de temperatura.'
            }
        }
        catch {
            $notes += "LibreHardwareMonitor no disponible: $($_.Exception.Message)"
        }
    }
    else {
        $notes += 'LibreHardwareMonitor no esta en ejecucion.'
    }

    if ($sources -contains 'wmi-thermal-zone') {
        $notes += 'La temperatura de WMI proviene de una zona termica ACPI; puede no corresponder al CPU.'
    }
    if ($null -eq $cpu -and $null -eq $gpu) {
        $notes += 'No hay sensores de temperatura disponibles.'
    }
    $notes += 'Lecturas best-effort; algunos sensores pueden faltar sin privilegios de administrador o sin drivers del fabricante.'

    [ordered]@{
        available = ($null -ne $cpu -or $null -ne $gpu)
        source    = $(if ($sources.Count -gt 0) { $sources -join ',' } else { $null })
        cpu       = $cpu
        gpu       = $gpu
        notes     = $notes
    }
}
