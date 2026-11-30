. "$PSScriptRoot/Common.ps1"

function Resolve-PcokHardwareResult {
    param([object]$Result)
    if ($null -ne $Result) { return $Result }
    New-PcokResult -Kind 'hardware'
}

function Format-PcokIsoDate {
    param([object]$Value)
    if ($null -eq $Value) { return $null }
    ([datetime]$Value).ToString('yyyy-MM-dd')
}

function Get-PcokBattery {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $batteries = @(Get-CimInstance -ClassName Win32_Battery)
        if ($batteries.Count -eq 0) {
            return [ordered]@{ present = $false; chargePercent = $null; status = $null }
        }
        $b = $batteries[0]
        [ordered]@{
            present       = $true
            chargePercent = $b.EstimatedChargeRemaining
            status        = switch ([int]$b.BatteryStatus) {
                1 { 'discharging' }
                2 { 'ac' }
                3 { 'charged' }
                4 { 'low' }
                5 { 'critical' }
                6 { 'charging' }
                7 { 'charging' }
                8 { 'charging' }
                9 { 'charging' }
                default { 'unknown' }
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokBattery' -Message $_.Exception.Message
        [ordered]@{ present = $null; chargePercent = $null; status = $null }
    }
}

function Get-PcokComputer {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $sys = Get-CimInstance -ClassName Win32_ComputerSystem
        $battery = Get-PcokBattery -Result $Result
        $hasBattery = [bool]($battery -and $battery.present)
        [ordered]@{
            manufacturer = $sys.Manufacturer
            model        = $sys.Model
            systemType   = $sys.PCSystemType
            isLaptop     = (($sys.PCSystemType -eq 2) -or $hasBattery)
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokComputer' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokOs {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokOs', Justification = 'OS is the established domain abbreviation.')]
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        $reg = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
        $displayVersion = if ($reg -and $reg.PSObject.Properties['DisplayVersion']) { $reg.DisplayVersion } else { $null }
        [ordered]@{
            caption        = $os.Caption
            version        = $os.Version
            build          = $os.BuildNumber
            displayVersion = $displayVersion
            architecture   = $os.OSArchitecture
            uptimeHours    = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours, 2)
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokOs' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokCpu {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        if (-not $cpu) { throw 'Win32_Processor sin resultados' }
        [ordered]@{
            name        = $cpu.Name
            cores       = $cpu.NumberOfCores
            threads     = $cpu.NumberOfLogicalProcessors
            maxClockMhz = $cpu.MaxClockSpeed
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokCpu' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokGpu {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $controllers = @(Get-CimInstance -ClassName Win32_VideoController)
        $gpus = foreach ($c in $controllers) {
            [ordered]@{
                name          = $c.Name
                driverVersion = $c.DriverVersion
                driverDate    = Format-PcokIsoDate $c.DriverDate
                vramMb        = $(if ($null -ne $c.AdapterRAM) { [int64]([int64]$c.AdapterRAM / 1MB) } else { $null })
                status        = $c.Status
            }
        }
        return , @($gpus)
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokGpu' -Message $_.Exception.Message
        return , @()
    }
}

function Get-PcokMemory {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        $sticks = @(Get-CimInstance -ClassName Win32_PhysicalMemory)
        $totalKb = [double]$os.TotalVisibleMemorySize
        $freeKb = [double]$os.FreePhysicalMemory
        $usedPercent = $null
        if ($totalKb -gt 0) {
            $raw = ($totalKb - $freeKb) / $totalKb * 100
            $usedPercent = [math]::Round([math]::Min(100, [math]::Max(0, $raw)), 1)
        }
        [ordered]@{
            totalGb     = [math]::Round($totalKb / 1MB, 2)
            freeGb      = [math]::Round($freeKb / 1MB, 2)
            usedPercent = $usedPercent
            modules     = @($sticks | ForEach-Object {
                [ordered]@{
                    slot       = $_.DeviceLocator
                    capacityGb = [math]::Round([double]$_.Capacity / 1GB, 2)
                    speedMhz   = $_.Speed
                }
            })
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokMemory' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokStorage {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    $volumes = @()
    $physicalDisks = @()
    try {
        $volumes = @(Get-Volume | ForEach-Object {
            [ordered]@{
                driveLetter = $(if ($_.DriveLetter) { [string]$_.DriveLetter } else { $null })
                label       = $_.FileSystemLabel
                fileSystem  = $_.FileSystem
                sizeGb      = [math]::Round([double]$_.Size / 1GB, 2)
                freeGb      = [math]::Round([double]$_.SizeRemaining / 1GB, 2)
                health      = $_.HealthStatus
            }
        })
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokStorage' -Message "Get-Volume: $($_.Exception.Message)"
    }
    try {
        $physicalDisks = @(Get-PhysicalDisk | ForEach-Object {
            [ordered]@{
                friendlyName      = $_.FriendlyName
                mediaType         = $_.MediaType
                busType           = $_.BusType
                sizeGb            = [math]::Round([double]$_.Size / 1GB, 2)
                health            = $_.HealthStatus
                operationalStatus = (@($_.OperationalStatus) -join ', ')
            }
        })
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokStorage' -Message "Get-PhysicalDisk: $($_.Exception.Message)"
    }
    [ordered]@{
        volumes       = $volumes
        physicalDisks = $physicalDisks
    }
}

function Get-PcokDisplay {
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    try {
        $controllers = @(Get-CimInstance -ClassName Win32_VideoController | Where-Object { $_.CurrentHorizontalResolution })
        $active = $controllers | Select-Object -First 1
        $monitors = @()
        try {
            $monitors = @(Get-CimInstance -Namespace 'root/wmi' -ClassName WmiMonitorID | ForEach-Object {
                $name = -join @($_.UserFriendlyName | Where-Object { [int]$_ -ne 0 } | ForEach-Object { [char][int]$_ })
                [ordered]@{ name = $(if ($name) { $name } else { $null }) }
            })
        }
        catch {
            Add-PcokError -Result $Result -Source 'Hardware.Get-PcokDisplay' -Message "WmiMonitorID: $($_.Exception.Message)"
        }
        [ordered]@{
            monitors = $monitors
            primary  = $(if ($active) {
                [ordered]@{
                    adapter   = $active.Name
                    widthPx   = $active.CurrentHorizontalResolution
                    heightPx  = $active.CurrentVerticalResolution
                    refreshHz = $active.CurrentRefreshRate
                }
            } else { $null })
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokDisplay' -Message $_.Exception.Message
        $null
    }
}

function Get-PcokDrivers {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokDrivers', Justification = 'The API name describes the driver collection returned.')]
    param([object]$Result)
    $Result = Resolve-PcokHardwareResult $Result
    $classes = @('Display', 'Net', 'Media', 'System', 'USB')
    try {
        $rows = @(Get-CimInstance -ClassName Win32_PnPSignedDriver |
            Where-Object { $_.DeviceClass -in $classes } |
            Select-Object -First 80 |
            ForEach-Object {
                [ordered]@{
                    deviceName    = $_.DeviceName
                    driverVersion = $_.DriverVersion
                    driverDate    = Format-PcokIsoDate $_.DriverDate
                    provider      = $_.DriverProviderName
                }
            })
        return , $rows
    }
    catch {
        Add-PcokError -Result $Result -Source 'Hardware.Get-PcokDrivers' -Message $_.Exception.Message
        return , @()
    }
}
