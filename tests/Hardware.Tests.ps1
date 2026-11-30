BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    . "$PSScriptRoot/../scripts/lib/Hardware.ps1"
    function Get-PhysicalDisk { }
    function Get-Volume { }
}

Describe 'Hardware audit' {
    BeforeEach {
        $script:Cim = @{}
        $script:CimFail = @()
        $script:Phys = @()
        $script:PhysFail = $false
        $script:Vols = @()
        $script:VolFail = $false

        Mock Get-CimInstance {
            param($ClassName, $Namespace)
            if ($script:CimFail -contains $ClassName) { throw "Acceso denegado: $ClassName" }
            $script:Cim[$ClassName]
        }
        Mock Get-PhysicalDisk {
            if ($script:PhysFail) { throw 'Get-PhysicalDisk no disponible' }
            $script:Phys
        }
        Mock Get-Volume {
            if ($script:VolFail) { throw 'Get-Volume no disponible' }
            $script:Vols
        }
    }

    Context 'Batería' {
        It 'sin batería devuelve present=$false y no lanza' {
            $script:Cim['Win32_Battery'] = @()
            { Get-PcokBattery } | Should -Not -Throw
            $b = Get-PcokBattery
            $b.present | Should -BeFalse
        }

        It 'con batería mapea carga y estado' {
            $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 80; BatteryStatus = 2 }
            $b = Get-PcokBattery
            $b.present | Should -BeTrue
            $b.chargePercent | Should -Be 80
            $b.status | Should -Be 'ac'
        }

        It 'mapea BatteryStatus según la tabla completa' {
            $expected = @{
                1 = 'discharging'; 2 = 'ac'; 3 = 'charged'; 4 = 'low'; 5 = 'critical'
                6 = 'charging'; 7 = 'charging'; 8 = 'charging'; 9 = 'charging'
                10 = 'unknown'; 11 = 'unknown'; 0 = 'unknown'; 12 = 'unknown'
            }
            foreach ($code in $expected.Keys) {
                $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 50; BatteryStatus = $code }
                (Get-PcokBattery).status | Should -Be $expected[$code] -Because "BatteryStatus=$code"
            }
        }

        It 'BatteryStatus 4 y 5 mapean a low y critical' {
            $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 5; BatteryStatus = 4 }
            (Get-PcokBattery).status | Should -Be 'low'
            $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 2; BatteryStatus = 5 }
            (Get-PcokBattery).status | Should -Be 'critical'
        }

        It 'BatteryStatus 6 a 9 mapean a charging' {
            foreach ($code in 6..9) {
                $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 60; BatteryStatus = $code }
                (Get-PcokBattery).status | Should -Be 'charging' -Because "BatteryStatus=$code"
            }
        }
    }

    Context 'Computadora' {
        It 'isLaptop es true cuando PCSystemType=2' {
            $script:Cim['Win32_ComputerSystem'] = [pscustomobject]@{ Manufacturer = 'Acer'; Model = 'Nitro'; PCSystemType = 2; SerialNumber = 'SN-TEST-123' }
            $script:Cim['Win32_Battery'] = @()
            (Get-PcokComputer).isLaptop | Should -BeTrue
        }

        It 'isLaptop es true con batería aunque PCSystemType no sea 2' {
            $script:Cim['Win32_ComputerSystem'] = [pscustomobject]@{ Manufacturer = 'X'; Model = 'Y'; PCSystemType = 1 }
            $script:Cim['Win32_Battery'] = [pscustomobject]@{ EstimatedChargeRemaining = 90; BatteryStatus = 2 }
            (Get-PcokComputer).isLaptop | Should -BeTrue
        }

        It 'no expone seriales ni DeviceID' {
            $script:Cim['Win32_ComputerSystem'] = [pscustomobject]@{ Manufacturer = 'Acer'; Model = 'Nitro'; PCSystemType = 2; SerialNumber = 'SN-TEST-123' }
            $script:Cim['Win32_Battery'] = @()
            $script:Cim['Win32_PnPSignedDriver'] = @([pscustomobject]@{ DeviceName = 'Drv'; DeviceClass = 'DISPLAY'; DriverVersion = '1'; DriverDate = [datetime]'2025-01-01'; DriverProviderName = 'P'; DeviceID = 'PCI\VEN_TEST' })
            $json = @((Get-PcokComputer), (Get-PcokDrivers)) | ConvertTo-Json -Depth 10
            $json | Should -Not -Match 'SN-TEST-123'
            $json | Should -Not -Match 'DeviceID'
            $json | Should -Not -Match 'PCI\\VEN_TEST'
        }
    }

    Context 'Sistema operativo y CPU' {
        It 'calcula uptimeHours desde LastBootUpTime' {
            $script:Cim['Win32_OperatingSystem'] = [pscustomobject]@{
                Caption = 'Microsoft Windows 11 Pro'; Version = '10.0.22631'; BuildNumber = '22631'
                OSArchitecture = '64-bit'; LastBootUpTime = (Get-Date).AddHours(-5)
            }
            $os = Get-PcokOs
            $os.caption | Should -Be 'Microsoft Windows 11 Pro'
            $os.build | Should -Be '22631'
            $os.uptimeHours | Should -BeGreaterThan 4.9
            $os.uptimeHours | Should -BeLessThan 5.1
        }

        It 'devuelve nombre y núcleos de la CPU' {
            $script:Cim['Win32_Processor'] = [pscustomobject]@{ Name = 'Intel(R) Core(TM) i7-11800H'; NumberOfCores = 8; NumberOfLogicalProcessors = 16; MaxClockSpeed = 2300 }
            $cpu = Get-PcokCpu
            $cpu.name | Should -Be 'Intel(R) Core(TM) i7-11800H'
            $cpu.cores | Should -Be 8
            $cpu.threads | Should -Be 16
            $cpu.maxClockMhz | Should -Be 2300
        }
    }

    Context 'GPU' {
        It 'sin GPU dedicada devuelve array con la iGPU' {
            $script:Cim['Win32_VideoController'] = @([pscustomobject]@{ Name = 'Intel UHD Graphics'; DriverVersion = '31.0.1'; DriverDate = [datetime]'2024-03-15'; AdapterRAM = [uint32]134217728; Status = 'OK' })
            $gpus = Get-PcokGpu
            $gpus.GetType().IsArray | Should -BeTrue
            $gpus.Count | Should -Be 1
            $gpus[0].name | Should -Be 'Intel UHD Graphics'
            $gpus[0].vramMb | Should -Be 128
            $gpus[0].driverDate | Should -Be '2024-03-15'
        }

        It 'sin controladores devuelve array vacío' {
            $script:Cim['Win32_VideoController'] = @()
            $gpus = Get-PcokGpu
            $gpus.GetType().IsArray | Should -BeTrue
            $gpus.Count | Should -Be 0
        }

        It 'acceso denegado devuelve array vacío y agrega error' {
            $script:CimFail = @('Win32_VideoController')
            $r = New-PcokResult -Kind 'hardware'
            $gpus = Get-PcokGpu -Result $r
            $gpus.GetType().IsArray | Should -BeTrue
            $gpus.Count | Should -Be 0
            $r.errors.Count | Should -Be 1
            $r.errors[0].source | Should -Be 'Hardware.Get-PcokGpu'
        }
    }

    Context 'Memoria' {
        It 'calcula usedPercent entre 0 y 100' {
            $script:Cim['Win32_OperatingSystem'] = [pscustomobject]@{ TotalVisibleMemorySize = 16384000; FreePhysicalMemory = 4096000; LastBootUpTime = (Get-Date) }
            $script:Cim['Win32_PhysicalMemory'] = @([pscustomobject]@{ DeviceLocator = 'ChannelA-DIMM0'; Capacity = [uint64]8589934592; Speed = 3200 })
            $mem = Get-PcokMemory
            $mem.usedPercent | Should -Be 75
            $mem.usedPercent | Should -BeGreaterOrEqual 0
            $mem.usedPercent | Should -BeLessOrEqual 100
            $mem.totalGb | Should -BeGreaterThan 15.6
            $mem.modules.Count | Should -Be 1
            $mem.modules[0].capacityGb | Should -Be 8
        }

        It 'usedPercent nunca supera 100 aunque la memoria libre reporte de más' {
            $script:Cim['Win32_OperatingSystem'] = [pscustomobject]@{ TotalVisibleMemorySize = 1000; FreePhysicalMemory = 0; LastBootUpTime = (Get-Date) }
            $script:Cim['Win32_PhysicalMemory'] = @()
            $mem = Get-PcokMemory
            $mem.usedPercent | Should -BeGreaterOrEqual 0
            $mem.usedPercent | Should -BeLessOrEqual 100
        }
    }

    Context 'Almacenamiento' {
        It 'devuelve arrays aunque Get-PhysicalDisk falle' {
            $script:Vols = @([pscustomobject]@{ DriveLetter = 'C'; FileSystemLabel = 'Windows'; FileSystem = 'NTFS'; Size = [uint64]512000000000; SizeRemaining = [uint64]256000000000; HealthStatus = 'Healthy' })
            $script:PhysFail = $true
            $r = New-PcokResult -Kind 'hardware'
            $st = Get-PcokStorage -Result $r
            $st.volumes.Count | Should -Be 1
            $st.volumes[0].driveLetter | Should -Be 'C'
            $st.physicalDisks.GetType().IsArray | Should -BeTrue
            $st.physicalDisks.Count | Should -Be 0
            $r.errors.Count | Should -Be 1
        }

        It 'devuelve arrays vacíos si Get-Volume falla' {
            $script:VolFail = $true
            $r = New-PcokResult -Kind 'hardware'
            $st = Get-PcokStorage -Result $r
            $st.volumes.GetType().IsArray | Should -BeTrue
            $st.volumes.Count | Should -Be 0
            $r.errors.Count | Should -Be 1
        }
    }

    Context 'Pantalla' {
        It 'decodifica el nombre del monitor y toma la resolución primaria' {
            $script:Cim['Win32_VideoController'] = @([pscustomobject]@{ Name = 'Intel UHD'; CurrentHorizontalResolution = 1920; CurrentVerticalResolution = 1080; CurrentRefreshRate = 60 })
            $script:Cim['WmiMonitorID'] = @([pscustomobject]@{ UserFriendlyName = [uint16[]]@(76, 71, 0, 0); SerialNumberID = [uint16[]]@(49, 50, 51) })
            $d = Get-PcokDisplay
            $d.monitors[0].name | Should -Be 'LG'
            $d.primary.widthPx | Should -Be 1920
            $d.primary.heightPx | Should -Be 1080
            $d.primary.refreshHz | Should -Be 60
        }
    }

    Context 'Drivers' {
        It 'filtra clases, limita a 80 filas y mapea provider' {
            $rows = @([pscustomobject]@{ DeviceName = 'NVIDIA GeForce'; DeviceClass = 'DISPLAY'; DriverVersion = '31.0'; DriverDate = [datetime]'2025-01-10'; DriverProviderName = 'NVIDIA'; DeviceID = 'PCI\X' })
            $rows += @([pscustomobject]@{ DeviceName = 'Impresora'; DeviceClass = 'PRINTQUEUE'; DriverVersion = '1'; DriverDate = [datetime]'2020-01-01'; DriverProviderName = 'HP' })
            for ($i = 0; $i -lt 100; $i++) {
                $rows += [pscustomobject]@{ DeviceName = "Net $i"; DeviceClass = 'NET'; DriverVersion = '1'; DriverDate = [datetime]'2024-01-01'; DriverProviderName = 'Vendor' }
            }
            $script:Cim['Win32_PnPSignedDriver'] = $rows
            $drivers = Get-PcokDrivers
            $drivers.GetType().IsArray | Should -BeTrue
            $drivers.Count | Should -Be 80
            $drivers[0].deviceName | Should -Be 'NVIDIA GeForce'
            $drivers[0].driverDate | Should -Be '2025-01-10'
            $drivers[0].provider | Should -Be 'NVIDIA'
            ($drivers | Where-Object { $_.deviceName -eq 'Impresora' }) | Should -BeNullOrEmpty
        }

        It 'acceso denegado agrega error y devuelve array vacío' {
            $script:CimFail = @('Win32_PnPSignedDriver')
            $r = New-PcokResult -Kind 'hardware'
            $drivers = Get-PcokDrivers -Result $r
            $drivers.GetType().IsArray | Should -BeTrue
            $drivers.Count | Should -Be 0
            $r.errors.Count | Should -Be 1
            $r.errors[0].source | Should -Be 'Hardware.Get-PcokDrivers'
        }
    }
}
