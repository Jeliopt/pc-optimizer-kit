Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-PcokMdProp {
    param([object]$Object, [string]$Name)
    if ($null -eq $Object) { return $null }
    if ($Object -is [System.Collections.IDictionary]) {
        if ($Object.Contains($Name)) { return $Object[$Name] }
        return $null
    }
    $prop = $Object.PSObject.Properties[$Name]
    if ($null -eq $prop) { return $null }
    return $prop.Value
}

function Format-PcokMdValue {
    param([object]$Value)
    if ($null -eq $Value) { return '—' }
    if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }
    $s = [string]$Value
    if ([string]::IsNullOrWhiteSpace($s)) { return '—' }
    return $s
}

function Get-PcokMdArray {
    param([object]$Value)
    if ($null -eq $Value) { return , @() }
    return , @($Value)
}

function ConvertTo-PcokAuditMarkdown {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Audit,
        [ValidateSet('en', 'es')][string]$Language = 'en'
    )

    $en = ($Language -eq 'en')

    $T = if ($en) {
        [ordered]@{
            Title        = '# PC Optimizer Kit — Audit Report'
            Summary      = 'Summary'
            Hardware     = 'Hardware'
            Storage      = 'Storage'
            Battery      = 'Battery'
            Display      = 'Display'
            Power        = 'Power'
            Startup      = 'Startup'
            Security     = 'Security'
            Peripherals  = 'Peripherals'
            Drivers      = 'Drivers'
            Limitations  = 'Limitations'
            ReadOnly     = 'This audit is read-only; no system changes were applied.'
            None         = 'None'
            NoErrors     = 'No errors recorded.'
        }
    }
    else {
        [ordered]@{
            Title        = '# PC Optimizer Kit — Informe de auditoría'
            Summary      = 'Resumen'
            Hardware     = 'Hardware'
            Storage      = 'Almacenamiento'
            Battery      = 'Batería'
            Display      = 'Pantalla'
            Power        = 'Energía'
            Startup      = 'Inicio'
            Security     = 'Seguridad'
            Peripherals  = 'Periféricos'
            Drivers      = 'Drivers'
            Limitations  = 'Limitaciones'
            ReadOnly     = 'Esta auditoría es de solo lectura; no se aplicaron cambios al sistema.'
            None         = 'Ninguno'
            NoErrors     = 'No se registraron errores.'
        }
    }

    $computer    = Get-PcokMdProp $Audit 'computer'
    $os          = Get-PcokMdProp $Audit 'os'
    $cpu         = Get-PcokMdProp $Audit 'cpu'
    $memory      = Get-PcokMdProp $Audit 'memory'
    $gpus        = Get-PcokMdArray (Get-PcokMdProp $Audit 'gpus')
    $storage     = Get-PcokMdProp $Audit 'storage'
    $battery     = Get-PcokMdProp $Audit 'battery'
    $display     = Get-PcokMdProp $Audit 'display'
    $power       = Get-PcokMdProp $Audit 'power'
    $startup     = Get-PcokMdArray (Get-PcokMdProp $Audit 'startup')
    $security    = Get-PcokMdProp $Audit 'security'
    $peripherals = Get-PcokMdProp $Audit 'peripherals'
    $drivers     = Get-PcokMdArray (Get-PcokMdProp $Audit 'drivers')
    $errors      = Get-PcokMdArray (Get-PcokMdProp $Audit 'errors')
    $notes       = Get-PcokMdArray (Get-PcokMdProp $Audit 'notes')

    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine($T.Title)
    [void]$sb.AppendLine()

    # ---- Summary ----
    [void]$sb.AppendLine('## ' + $T.Summary)
    [void]$sb.AppendLine('- Generated: ' + (Format-PcokMdValue (Get-PcokMdProp $Audit 'generatedAt')))
    [void]$sb.AppendLine('- Tool version: ' + (Format-PcokMdValue (Get-PcokMdProp $Audit 'toolVersion')))
    if ($null -ne $computer) {
        $computerLabel = (Format-PcokMdValue (Get-PcokMdProp $computer 'manufacturer')) + ' ' + (Format-PcokMdValue (Get-PcokMdProp $computer 'model'))
        [void]$sb.AppendLine('- Computer: ' + $computerLabel.Trim())
        [void]$sb.AppendLine('- Is laptop: ' + (Format-PcokMdValue (Get-PcokMdProp $computer 'isLaptop')))
    }
    if ($null -ne $os) {
        $osLabel = (Format-PcokMdValue (Get-PcokMdProp $os 'caption')) + ' ' + (Format-PcokMdValue (Get-PcokMdProp $os 'version')) + ' (build ' + (Format-PcokMdValue (Get-PcokMdProp $os 'build')) + ')'
        [void]$sb.AppendLine('- OS: ' + $osLabel)
    }
    if ($null -ne $cpu) {
        [void]$sb.AppendLine('- CPU: ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'name')))
    }
    if ($null -ne $memory) {
        [void]$sb.AppendLine('- Memory: ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'totalGb')) + ' GB total')
    }
    [void]$sb.AppendLine()

    # ---- Hardware ----
    [void]$sb.AppendLine('## ' + $T.Hardware)
    if ($null -ne $cpu) {
        [void]$sb.AppendLine('- CPU: ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'name')))
        [void]$sb.AppendLine('  - Cores: ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'cores')))
        [void]$sb.AppendLine('  - Threads: ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'threads')))
        [void]$sb.AppendLine('  - Max clock: ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'maxClockMhz')) + ' MHz')
    }
    else {
        [void]$sb.AppendLine('- CPU: ' + $T.None)
    }
    if ($null -ne $memory) {
        [void]$sb.AppendLine('- Memory: ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'totalGb')) + ' GB total, ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'freeGb')) + ' GB free (' + (Format-PcokMdValue (Get-PcokMdProp $memory 'usedPercent')) + '% used)')
        $modules = Get-PcokMdArray (Get-PcokMdProp $memory 'modules')
        foreach ($m in $modules) {
            $modLabel = (Format-PcokMdValue (Get-PcokMdProp $m 'slot')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $m 'capacityGb')) + ' GB @ ' + (Format-PcokMdValue (Get-PcokMdProp $m 'speedMhz')) + ' MHz'
            [void]$sb.AppendLine('  - ' + $modLabel)
        }
    }
    else {
        [void]$sb.AppendLine('- Memory: ' + $T.None)
    }
    [void]$sb.AppendLine('- GPUs:')
    if ($gpus.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($g in $gpus) {
            $gpuLabel = (Format-PcokMdValue (Get-PcokMdProp $g 'name')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $g 'vramMb')) + ' MB VRAM, driver ' + (Format-PcokMdValue (Get-PcokMdProp $g 'driverVersion'))
            [void]$sb.AppendLine('  - ' + $gpuLabel)
        }
    }
    [void]$sb.AppendLine()

    # ---- Storage ----
    [void]$sb.AppendLine('## ' + $T.Storage)
    $volumes = Get-PcokMdArray (Get-PcokMdProp $storage 'volumes')
    [void]$sb.AppendLine('- Volumes:')
    if ($volumes.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($v in $volumes) {
            $letter = Format-PcokMdValue (Get-PcokMdProp $v 'driveLetter')
            $volLabel = $letter + ' (' + (Format-PcokMdValue (Get-PcokMdProp $v 'fileSystem')) + ') — ' + (Format-PcokMdValue (Get-PcokMdProp $v 'freeGb')) + ' GB free of ' + (Format-PcokMdValue (Get-PcokMdProp $v 'sizeGb')) + ' GB [' + (Format-PcokMdValue (Get-PcokMdProp $v 'health')) + ']'
            [void]$sb.AppendLine('  - ' + $volLabel)
        }
    }
    $physicalDisks = Get-PcokMdArray (Get-PcokMdProp $storage 'physicalDisks')
    [void]$sb.AppendLine('- Physical disks:')
    if ($physicalDisks.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($d in $physicalDisks) {
            $diskLabel = (Format-PcokMdValue (Get-PcokMdProp $d 'friendlyName')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $d 'mediaType')) + ', ' + (Format-PcokMdValue (Get-PcokMdProp $d 'busType')) + ', ' + (Format-PcokMdValue (Get-PcokMdProp $d 'sizeGb')) + ' GB [' + (Format-PcokMdValue (Get-PcokMdProp $d 'health')) + ']'
            [void]$sb.AppendLine('  - ' + $diskLabel)
        }
    }
    [void]$sb.AppendLine()

    # ---- Battery ----
    [void]$sb.AppendLine('## ' + $T.Battery)
    if ($null -ne $battery) {
        [void]$sb.AppendLine('- Present: ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'present')))
        [void]$sb.AppendLine('- Charge: ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'chargePercent')) + '%')
        [void]$sb.AppendLine('- Status: ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'status')))
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ---- Display ----
    [void]$sb.AppendLine('## ' + $T.Display)
    if ($null -ne $display) {
        $primary = Get-PcokMdProp $display 'primary'
        if ($null -ne $primary) {
            $resLabel = (Format-PcokMdValue (Get-PcokMdProp $primary 'widthPx')) + 'x' + (Format-PcokMdValue (Get-PcokMdProp $primary 'heightPx')) + ' @ ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'refreshHz')) + ' Hz'
            [void]$sb.AppendLine('- Primary: ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'adapter')) + ' — ' + $resLabel)
        }
        $monitors = Get-PcokMdArray (Get-PcokMdProp $display 'monitors')
        [void]$sb.AppendLine('- Monitors:')
        if ($monitors.Count -eq 0) {
            [void]$sb.AppendLine('  - ' + $T.None)
        }
        else {
            foreach ($m in $monitors) {
                [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $m 'name')))
            }
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ---- Power ----
    [void]$sb.AppendLine('## ' + $T.Power)
    if ($null -ne $power) {
        [void]$sb.AppendLine('- Active scheme: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeScheme')))
        [void]$sb.AppendLine('- Scheme GUID: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeSchemeGuid')))
        [void]$sb.AppendLine('- AC overlay: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'acOverlay')))
        [void]$sb.AppendLine('- DC overlay: ' + (Format-PcokMdValue (Get-PcokMdProp $power 'dcOverlay')))
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ---- Startup ----
    [void]$sb.AppendLine('## ' + $T.Startup)
    if ($startup.Count -eq 0) {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    else {
        foreach ($s in $startup) {
            $name = Format-PcokMdValue (Get-PcokMdProp $s 'name')
            $state = Format-PcokMdValue (Get-PcokMdProp $s 'state')
            $command = Format-PcokMdValue (Get-PcokMdProp $s 'command')
            [void]$sb.AppendLine('- **' + $name + '** [' + $state + ']: ' + $command)
        }
    }
    [void]$sb.AppendLine()

    # ---- Security ----
    [void]$sb.AppendLine('## ' + $T.Security)
    if ($null -ne $security) {
        $defender = Get-PcokMdProp $security 'defender'
        if ($null -ne $defender) {
            [void]$sb.AppendLine('- Defender enabled: ' + (Format-PcokMdValue (Get-PcokMdProp $defender 'enabled')))
            [void]$sb.AppendLine('- Defender real-time protection: ' + (Format-PcokMdValue (Get-PcokMdProp $defender 'realTimeProtection')))
        }
        $vbs = Get-PcokMdProp $security 'vbs'
        if ($null -ne $vbs) {
            [void]$sb.AppendLine('- VBS available: ' + (Format-PcokMdValue (Get-PcokMdProp $vbs 'available')))
            [void]$sb.AppendLine('- VBS status: ' + (Format-PcokMdValue (Get-PcokMdProp $vbs 'status')))
        }
        [void]$sb.AppendLine('- HVCI: ' + (Format-PcokMdValue (Get-PcokMdProp $security 'hvci')))
        $bitlocker = Get-PcokMdProp $security 'bitlocker'
        if ($null -ne $bitlocker) {
            [void]$sb.AppendLine('- BitLocker available: ' + (Format-PcokMdValue (Get-PcokMdProp $bitlocker 'available')))
            $bitvolumes = Get-PcokMdArray (Get-PcokMdProp $bitlocker 'volumes')
            foreach ($bv in $bitvolumes) {
                [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $bv 'mountPoint')) + ': ' + (Format-PcokMdValue (Get-PcokMdProp $bv 'protection')))
            }
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ---- Peripherals ----
    [void]$sb.AppendLine('## ' + $T.Peripherals)
    if ($null -ne $peripherals) {
        $keyboards = Get-PcokMdArray (Get-PcokMdProp $peripherals 'keyboards')
        [void]$sb.AppendLine('- Keyboards:')
        if ($keyboards.Count -eq 0) {
            [void]$sb.AppendLine('  - ' + $T.None)
        }
        else {
            foreach ($k in $keyboards) {
                [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $k 'name')))
            }
        }
        $mice = Get-PcokMdArray (Get-PcokMdProp $peripherals 'mice')
        [void]$sb.AppendLine('- Mice:')
        if ($mice.Count -eq 0) {
            [void]$sb.AppendLine('  - ' + $T.None)
        }
        else {
            foreach ($m in $mice) {
                [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $m 'name')))
            }
        }
        $mouseSettings = Get-PcokMdProp $peripherals 'mouseSettings'
        if ($null -ne $mouseSettings) {
            [void]$sb.AppendLine('- Mouse acceleration: ' + (Format-PcokMdValue (Get-PcokMdProp $mouseSettings 'accelerationEnabled')))
        }
        $keyboardSettings = Get-PcokMdProp $peripherals 'keyboardSettings'
        if ($null -ne $keyboardSettings) {
            [void]$sb.AppendLine('- Keyboard speed: ' + (Format-PcokMdValue (Get-PcokMdProp $keyboardSettings 'keyboardSpeed')))
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ---- Drivers ----
    [void]$sb.AppendLine('## ' + $T.Drivers)
    if ($drivers.Count -eq 0) {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    else {
        foreach ($drv in $drivers) {
            $drvLabel = (Format-PcokMdValue (Get-PcokMdProp $drv 'deviceName')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $drv 'driverVersion')) + ' (' + (Format-PcokMdValue (Get-PcokMdProp $drv 'driverDate')) + ')'
            [void]$sb.AppendLine('- ' + $drvLabel)
        }
    }
    [void]$sb.AppendLine()

    # ---- Limitations ----
    [void]$sb.AppendLine('## ' + $T.Limitations)
    [void]$sb.AppendLine('- ' + $T.ReadOnly)
    foreach ($n in $notes) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue $n))
    }
    if ($errors.Count -eq 0) {
        [void]$sb.AppendLine('- ' + $T.NoErrors)
    }
    else {
        foreach ($e in $errors) {
            $errLabel = (Format-PcokMdValue (Get-PcokMdProp $e 'source')) + ': ' + (Format-PcokMdValue (Get-PcokMdProp $e 'message'))
            [void]$sb.AppendLine('- ' + $errLabel)
        }
    }

    return $sb.ToString()
}
