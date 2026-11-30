. "$PSScriptRoot/Common.ps1"

function Resolve-PcokWindowsStateResult {
    param([object]$Result)
    if ($null -ne $Result) { return $Result }
    New-PcokResult -Kind 'windows-state'
}

function ConvertTo-PcokStartupState {
    param([object]$Bytes)
    if ($null -eq $Bytes) { return 'enabled' }
    $first = [int]$Bytes[0]
    switch ($first) {
        2 { 'enabled' }
        6 { 'enabled' }
        3 { 'disabled' }
        default { 'unknown' }
    }
}

function ConvertTo-PcokStartupCommand {
    param([string]$Command)
    if ($null -eq $Command) { return $null }
    $userProfile = $env:USERPROFILE
    if ($userProfile) {
        $pattern = [regex]::Escape($userProfile) + '(?=[\\/\s]|$)'
        $Command = [regex]::Replace($Command, $pattern, '%USERPROFILE%', [Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    return $Command
}

function ConvertTo-PcokStartupLocation {
    param([string]$Location)
    if ($null -eq $Location) { return $null }
    if ($Location -match '^HKU\\S-\d+(-\d+)*\\') {
        return $Location -replace '^HKU\\S-\d+(-\d+)*\\', 'HKCU\'
    }
    return $Location
}

function ConvertTo-PcokStartupUser {
    param([string]$Location)
    if ($null -eq $Location) { return $null }
    if ($Location -match 'HKLM|Common Startup') { return 'all users' }
    return 'current user'
}

function Resolve-PcokStartupState {
    param(
        [string]$Location,
        [string]$Name,
        [hashtable]$Approved
    )
    if ($null -eq $Location) { return 'unknown' }
    if ($Location -notmatch 'Run') {
        if ($Location -match 'Startup') {
            $hive = if ($Location -match 'Common') { 'HKLM' } else { 'HKCU' }
            $map = $Approved["$hive`:StartupFolder"]
            $value = $null
            foreach ($candidate in @($Name, ($Name + '.lnk'), ($Name -replace '(?i)\.lnk$', ''))) {
                if ($null -ne $map -and $map.ContainsKey($candidate)) {
                    $value = $map[$candidate]
                    break
                }
            }
            if ($null -eq $value) { return 'enabled' }
            return ConvertTo-PcokStartupState -Bytes $value
        }
        return 'enabled'
    }
    $hive = if ($Location -match 'HKCU|HKU') { 'HKCU' } else { 'HKLM' }
    $sub  = if ($Location -match 'Run32|Wow6432Node') { 'Run32' } else { 'Run' }
    $map = $Approved["$hive`:$sub"]
    if ($null -eq $map -or -not $map.ContainsKey($Name)) { return 'enabled' }
    ConvertTo-PcokStartupState -Bytes $map[$Name]
}

function Get-PcokStartup {
    param([object]$Result)
    $Result = Resolve-PcokWindowsStateResult $Result

    $startup = @()
    try {
        $rows = @(Get-CimInstance -ClassName Win32_StartupCommand)
        $approved = @{
            'HKCU:Run'           = @{}
            'HKCU:Run32'         = @{}
            'HKCU:StartupFolder' = @{}
            'HKLM:Run'           = @{}
            'HKLM:Run32'         = @{}
            'HKLM:StartupFolder' = @{}
        }
        $keys = @(
            @{ Id = 'HKCU:Run';           Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' }
            @{ Id = 'HKCU:Run32';         Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32' }
            @{ Id = 'HKCU:StartupFolder'; Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder' }
            @{ Id = 'HKLM:Run';           Path = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' }
            @{ Id = 'HKLM:Run32';         Path = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32' }
            @{ Id = 'HKLM:StartupFolder'; Path = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder' }
        )
        foreach ($k in $keys) {
            $props = Get-ItemProperty -LiteralPath $k.Path -ErrorAction SilentlyContinue
            if ($null -eq $props) { continue }
            $map = @{}
            foreach ($p in $props.PSObject.Properties) {
                if ($p.Name -like 'PS*') { continue }
                $map[$p.Name] = $p.Value
            }
            $approved[$k.Id] = $map
        }
        foreach ($r in $rows) {
            $location = ConvertTo-PcokStartupLocation -Location $r.Location
            $startup += [pscustomobject]@{
                name     = $r.Name
                command  = ConvertTo-PcokStartupCommand -Command $r.Command
                location = $location
                user     = ConvertTo-PcokStartupUser -Location $r.Location
                state    = Resolve-PcokStartupState -Location $location -Name $r.Name -Approved $approved
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokStartup' -Message $_.Exception.Message
        return , @()
    }
    return , @($startup)
}

function Get-PcokPower {
    param([object]$Result)
    $Result = Resolve-PcokWindowsStateResult $Result

    $activeScheme = $null
    $activeSchemeGuid = $null
    $acOverlay = $null
    $dcOverlay = $null

    try {
        $activeRaw = [string](& powercfg /getactivescheme | Out-String)
        $listRaw = [string](& powercfg /list | Out-String)
        $guidMatch = [regex]::Match($activeRaw, '[0-9a-fA-F-]{36}')
        if ($guidMatch.Success) { $activeSchemeGuid = $guidMatch.Value }
        if ($activeSchemeGuid) {
            foreach ($line in ($listRaw -split "\r?\n")) {
                if ($line -match [regex]::Escape($activeSchemeGuid)) {
                    $nameMatch = [regex]::Match($line, '\(([^)]*)\)')
                    if ($nameMatch.Success) { $activeScheme = $nameMatch.Groups[1].Value.Trim() }
                    break
                }
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokPower' -Message "powercfg: $($_.Exception.Message)"
    }

    try {
        $overlays = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' -ErrorAction Stop
        if ($null -ne $overlays) {
            $acOverlay = $overlays.ActiveOverlayAcPowerScheme
            $dcOverlay = $overlays.ActiveOverlayDcPowerScheme
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokPower' -Message "Overlay schemes: $($_.Exception.Message)"
    }

    [ordered]@{
        activeScheme     = $activeScheme
        activeSchemeGuid = $activeSchemeGuid
        acOverlay        = $acOverlay
        dcOverlay        = $dcOverlay
    }
}

function Get-PcokSecurity {
    param(
        [Parameter(Mandatory)][bool]$IsAdmin,
        [object]$Result
    )
    $Result = Resolve-PcokWindowsStateResult $Result

    $notes = @()
    if (-not $IsAdmin) {
        $notes += 'Not elevated: some security data may be unavailable.'
    }

    $defender = $null
    try {
        $mp = Get-MpComputerStatus
        $defender = [ordered]@{
            enabled            = [bool]$mp.AntivirusEnabled
            realTimeProtection = [bool]$mp.RealTimeProtectionEnabled
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokSecurity' -Message "Defender: $($_.Exception.Message)"
    }

    $vbs = $null
    try {
        $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard | Select-Object -First 1
        $vbs = [ordered]@{
            available       = $true
            status          = [int]$dg.VirtualizationBasedSecurityStatus
            servicesRunning = @($dg.SecurityServicesRunning)
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokSecurity' -Message "DeviceGuard: $($_.Exception.Message)"
        $vbs = [ordered]@{ available = $false; note = 'access denied' }
    }

    $hvci = $null
    try {
        $hv = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -ErrorAction Stop
        if ($null -ne $hv -and $null -ne $hv.Enabled) {
            $hvci = [bool]$hv.Enabled
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokSecurity' -Message "HVCI registry: $($_.Exception.Message)"
    }

    $bitlocker = $null
    try {
        if (Get-Command -Name Get-BitLockerVolume -ErrorAction SilentlyContinue) {
            $vols = @(Get-BitLockerVolume -ErrorAction Stop)
            $bitlocker = [ordered]@{
                available = $true
                volumes   = @($vols | ForEach-Object {
                    [ordered]@{
                        mountPoint = $_.MountPoint
                        protection = $(if ($null -ne $_.ProtectionStatus) { [string]$_.ProtectionStatus } else { $null })
                    }
                })
            }
        }
        else {
            $notes += 'BitLocker cmdlet not available on this edition.'
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokSecurity' -Message "BitLocker: $($_.Exception.Message)"
        $notes += 'BitLocker: access denied or unavailable.'
    }

    [ordered]@{
        defender  = $defender
        vbs       = $vbs
        hvci      = $hvci
        bitlocker = $bitlocker
        notes     = $notes
    }
}

function Get-PcokPeripherals {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokPeripherals', Justification = 'The API name describes the peripheral collection returned.')]
    param([object]$Result)
    $Result = Resolve-PcokWindowsStateResult $Result

    $keyboards = @()
    $mice = @()

    try {
        $devices = @(Get-PnpDevice -Class Keyboard, Mouse, HIDClass -PresentOnly -ErrorAction Stop | Where-Object { $_.FriendlyName })
        foreach ($d in $devices) {
            $name = $d.FriendlyName
            $cls = $d.Class
            $isKeyboard = ($cls -eq 'Keyboard') -or ($cls -eq 'HIDClass' -and $name -match '(?i)keyboard|teclado')
            $isMouse = ($cls -eq 'Mouse') -or ($cls -eq 'HIDClass' -and $name -match '(?i)mouse|rat[oó]n|touchpad|trackpad')
            $entry = [ordered]@{ name = $name; status = $d.Status }
            if ($isKeyboard) { $keyboards += $entry }
            if ($isMouse) { $mice += $entry }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokPeripherals' -Message "Get-PnpDevice: $($_.Exception.Message)"
    }

    $mouseSettings = $null
    try {
        $mouse = Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Mouse' -ErrorAction Stop
        if ($null -ne $mouse) {
            $accel = ($mouse.MouseSpeed -eq '1') -or ($mouse.MouseSpeed -eq '2')
            $mouseSettings = [ordered]@{
                accelerationEnabled = [bool]$accel
                mouseSpeed          = $mouse.MouseSpeed
                threshold1          = $mouse.MouseThreshold1
                threshold2          = $mouse.MouseThreshold2
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokPeripherals' -Message "Mouse settings: $($_.Exception.Message)"
    }

    $keyboardSettings = $null
    try {
        $kb = Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\Keyboard' -ErrorAction Stop
        if ($null -ne $kb) {
            $keyboardSettings = [ordered]@{
                keyboardDelay      = $kb.KeyboardDelay
                keyboardSpeed      = $kb.KeyboardSpeed
                initialIndicators  = $kb.InitialKeyboardIndicators
            }
        }
    }
    catch {
        Add-PcokError -Result $Result -Source 'WindowsState.Get-PcokPeripherals' -Message "Keyboard settings: $($_.Exception.Message)"
    }

    [ordered]@{
        keyboards        = $keyboards
        mice             = $mice
        mouseSettings    = $mouseSettings
        keyboardSettings = $keyboardSettings
    }
}
