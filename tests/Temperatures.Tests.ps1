BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    . "$PSScriptRoot/../scripts/lib/Temperatures.ps1"
}

Describe 'Temperature probe' {
    BeforeEach {
        $script:NvidiaLines = $null
        $script:NvidiaFail = $false
        $script:Thermal = @()
        $script:ThermalFail = $false
        $script:LhmSensors = @()
        $script:LhmRunning = $false

        Mock Get-PcokNvidiaSmiOutput {
            if ($script:NvidiaFail) { throw 'nvidia-smi fallo' }
            $script:NvidiaLines
        }
        Mock Get-CimInstance {
            param($ClassName, $Namespace, $Filter)
            if ($Namespace -eq 'root\wmi') {
                if ($script:ThermalFail) { throw 'Clase no disponible' }
                return $script:Thermal
            }
            if ($Namespace -eq 'root\LibreHardwareMonitor') { return $script:LhmSensors }
            @()
        }
        Mock Get-Process {
            if ($script:LhmRunning) { [pscustomobject]@{ Name = 'LibreHardwareMonitor' } }
        }
    }

    Context 'Sin sensores' {
        It 'devuelve available=false con notas y no lanza' {
            { Get-PcokTemperatures } | Should -Not -Throw
            $t = Get-PcokTemperatures
            $t.available | Should -BeFalse
            $t.cpu | Should -BeNullOrEmpty
            $t.gpu | Should -BeNullOrEmpty
            $t.notes.Count | Should -BeGreaterThan 0
        }

        It 'no consulta LibreHardwareMonitor si el proceso no corre' {
            Get-PcokTemperatures | Out-Null
            Should -Invoke Get-CimInstance -Times 0 -ParameterFilter { $Namespace -eq 'root\LibreHardwareMonitor' }
        }
    }

    Context 'nvidia-smi' {
        It 'CSV mockeado da gpu.tempC=55' {
            $script:NvidiaLines = @('NVIDIA GeForce RTX 3060, 55, 80.50, 1500')
            $t = Get-PcokTemperatures
            $t.available | Should -BeTrue
            $t.gpu.tempC | Should -Be 55
            $t.gpu.name | Should -Be 'NVIDIA GeForce RTX 3060'
            $t.gpu.powerW | Should -Be 80.5
            $t.gpu.clockMhz | Should -Be 1500
            $t.source | Should -Match 'nvidia-smi'
        }

        It 'power sin valor numerico queda en null' {
            $script:NvidiaLines = @('NVIDIA GeForce RTX 3060, 57, [N/A], 900')
            $t = Get-PcokTemperatures
            $t.gpu.tempC | Should -Be 57
            $t.gpu.powerW | Should -BeNullOrEmpty
        }

        It 'fallo de nvidia-smi registra error sin lanzar' {
            $script:NvidiaFail = $true
            $r = New-PcokResult -Kind 'temperatures'
            { Get-PcokTemperatures -Result $r } | Should -Not -Throw
            $r.errors.Count | Should -Be 1
            $r.errors[0].source | Should -Be 'Temperatures.NvidiaSmi'
        }
    }

    Context 'WMI MSAcpi_ThermalZoneTemperature' {
        It 'calcula cpu.tempC desde decimas de Kelvin' {
            $script:Thermal = @([pscustomobject]@{ CurrentTemperature = 3000 })
            $t = Get-PcokTemperatures
            $t.available | Should -BeTrue
            $t.cpu.tempC | Should -BeGreaterThan 26.7
            $t.cpu.tempC | Should -BeLessThan 27
            $t.source | Should -Match 'wmi'
        }

        It 'fallo de WMI registra error sin lanzar' {
            $script:ThermalFail = $true
            $r = New-PcokResult -Kind 'temperatures'
            { Get-PcokTemperatures -Result $r } | Should -Not -Throw
            $r.errors.Count | Should -Be 1
            $r.errors[0].source | Should -Be 'Temperatures.WmiThermalZone'
        }
    }

    Context 'LibreHardwareMonitor' {
        It 'lee cpu.tempC de sensores cuando el proceso corre' {
            $script:LhmRunning = $true
            $script:LhmSensors = @([pscustomobject]@{ Identifier = '/intelcpu/0/temperature/0'; Value = 70.0 })
            $t = Get-PcokTemperatures
            $t.cpu.tempC | Should -Be 70
            $t.source | Should -Match 'librehardwaremonitor'
        }
    }
}

Describe 'Get-Temperatures.ps1' {
    It 'imprime JSON valido y sale con 0 aunque no haya sensores' {
        $script = Join-Path $PSScriptRoot '../scripts/Get-Temperatures.ps1'
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $script
        $LASTEXITCODE | Should -Be 0
        $json = ($out | Out-String) | ConvertFrom-Json
        $json.kind | Should -Be 'temperatures'
        $json.temperatures.available | Should -BeIn @($true, $false)
    }
}
