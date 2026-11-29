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

        It 'fallo de nvidia-smi va a notes sin lanzar ni agregar errores' {
            $script:NvidiaFail = $true
            Mock Add-PcokError {}
            { Get-PcokTemperatures } | Should -Not -Throw
            $t = Get-PcokTemperatures
            ($t.notes -join ' ') | Should -Match 'nvidia-smi fallo'
            Should -Invoke Add-PcokError -Times 0
        }
    }

    Context 'WMI MSAcpi_ThermalZoneTemperature' {
        It 'calcula cpu.tempC desde decimas de Kelvin' {
            $script:Thermal = @([pscustomobject]@{ CurrentTemperature = 3000 })
            $t = Get-PcokTemperatures
            $t.available | Should -BeTrue
            [math]::Abs($t.cpu.tempC - 26.85) | Should -BeLessThan 0.1
            $t.source | Should -Match 'wmi'
        }

        It 'acceso denegado a WMI da available=false, notes no vacias y errors vacio' {
            $script:ThermalFail = $true
            Mock Add-PcokError {}
            { Get-PcokTemperatures } | Should -Not -Throw
            $t = Get-PcokTemperatures
            $t.available | Should -BeFalse
            $t.notes.Count | Should -BeGreaterThan 0
            ($t.notes -join ' ') | Should -Match 'MSAcpi_ThermalZoneTemperature no disponible'
            Should -Invoke Add-PcokError -Times 0
            $r = New-PcokResult -Kind 'temperatures'
            $r.temperatures = $t
            $r.errors.Count | Should -Be 0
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

        It 'rellena gpu.tempC desde LHM sin nvidia-smi (<Identifier>)' -ForEach @(
            @{ Identifier = '/nvidiagpu/0/temperature/0' }
            @{ Identifier = '/amdgpu/0/temperature/0' }
            @{ Identifier = '/intelgpu/0/temperature/0' }
            @{ Identifier = '/gpu-nvidia/0/temperature/0' }
        ) {
            $script:NvidiaLines = $null
            $script:LhmRunning = $true
            $script:LhmSensors = @([pscustomobject]@{ Identifier = $Identifier; Value = 61.0 })
            $t = Get-PcokTemperatures
            $t.available | Should -BeTrue
            $t.gpu.tempC | Should -Be 61
            $t.source | Should -Match 'librehardwaremonitor'
        }

        It 'no toma sensores de CPU como GPU' {
            $script:LhmRunning = $true
            $script:LhmSensors = @([pscustomobject]@{ Identifier = '/intelcpu/0/temperature/0'; Value = 70.0 })
            $t = Get-PcokTemperatures
            $t.gpu | Should -BeNullOrEmpty
        }
    }
}

Describe 'Get-Temperatures.ps1' {
    BeforeAll {
        $script:TempScript = Join-Path $PSScriptRoot '../scripts/Get-Temperatures.ps1'
    }

    It 'imprime JSON valido y sale con 0 aunque no haya sensores' {
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $script:TempScript
        $LASTEXITCODE | Should -Be 0
        $json = ($out | Out-String) | ConvertFrom-Json
        $json.kind | Should -Be 'temperatures'
        $json.temperatures.available | Should -BeIn @($true, $false)
    }

    It '-OutputPath escribe UTF-8 sin BOM y JSON valido' {
        $path = Join-Path $TestDrive 'temps out/temperatures.json'
        & powershell -NoProfile -ExecutionPolicy Bypass -File $script:TempScript -OutputPath $path
        $LASTEXITCODE | Should -Be 0
        Test-Path -LiteralPath $path | Should -BeTrue
        $bytes = [IO.File]::ReadAllBytes($path)
        $bytes[0] | Should -Not -Be 0xEF
        $json = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json
        $json.kind | Should -Be 'temperatures'
        $json.temperatures.available | Should -BeIn @($true, $false)
    }
}
