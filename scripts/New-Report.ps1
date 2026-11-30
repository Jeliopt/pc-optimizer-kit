[CmdletBinding()]
param(
    [string]$AuditPath,
    [string]$BaselinePath,
    [string]$OutputPath,
    [ValidateSet('en', 'es')][string]$Language = 'es'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. "$PSScriptRoot/lib/Common.ps1"
. "$PSScriptRoot/lib/Reporting.ps1"

$script:Root = Split-Path $PSScriptRoot -Parent

function Resolve-PcokReportPath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    if ([IO.Path]::IsPathRooted($Path)) { return [IO.Path]::GetFullPath($Path) }
    return [IO.Path]::GetFullPath((Join-Path $script:Root $Path))
}

function Get-PcokReportArray {
    param([object]$Value)
    if ($null -eq $Value) { return , @() }
    return , @($Value)
}

function ConvertTo-PcokReportCell {
    param([object]$Value)
    $s = Format-PcokMdValue $Value
    if ($s -ne '—') { $s = $s.Replace('|', '\|') }
    return $s
}

function Get-PcokReportTranslations {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', 'Get-PcokReportTranslations', Justification = 'The API name describes the translation collection returned.')]
    param([bool]$English)
    if ($English) {
        return [ordered]@{
            Title               = '# PC Optimizer Kit — Report'
            Summary             = 'Summary'
            Hardware            = 'Hardware'
            Storage             = 'Storage'
            Battery             = 'Battery'
            Display             = 'Display'
            Power               = 'Power'
            Startup             = 'Startup'
            Security            = 'Security'
            Peripherals         = 'Peripherals'
            Limitations         = 'Limitations'
            NextSteps           = 'Next steps'
            Generated           = 'Generated'
            ToolVersion         = 'Tool version'
            Computer            = 'Computer'
            Os                  = 'OS'
            Cpu                 = 'CPU'
            Memory              = 'Memory'
            Total               = 'total'
            Free                = 'free'
            Used                = 'used'
            RamUsed             = 'RAM used (baseline)'
            Processes           = 'Running processes (baseline)'
            Temperatures        = 'Temperatures (baseline)'
            CpuTemp             = 'CPU'
            GpuTemp             = 'GPU'
            Baseline            = 'Baseline'
            BaselineUnavailable = 'baseline not available'
            BaselineUnreadable  = 'baseline not available (JSON could not be read)'
            TopProcesses        = 'Top processes (baseline)'
            ProcessCol          = 'Process'
            MemoryCol           = 'Memory (MB)'
            InstancesCol        = 'Instances'
            Cores               = 'Cores'
            Threads             = 'Threads'
            MaxClock            = 'Max clock'
            Gpus                = 'GPUs'
            Volumes             = 'Volumes'
            PhysicalDisks       = 'Physical disks'
            Present             = 'Present'
            Charge              = 'Charge'
            Status              = 'Status'
            Primary             = 'Primary'
            Monitors            = 'Monitors'
            ActiveScheme        = 'Active scheme'
            SchemeGuid          = 'Scheme GUID'
            AcOverlay           = 'AC overlay'
            DcOverlay           = 'DC overlay'
            StartupCounts       = 'Startup counts (baseline)'
            Enabled             = 'enabled'
            Disabled            = 'disabled'
            Unknown             = 'unknown'
            Entries             = 'Entries'
            DefenderEnabled     = 'Defender enabled'
            RealTime            = 'Real-time protection'
            VbsAvailable        = 'VBS available'
            VbsStatus           = 'VBS status'
            Hvci                = 'HVCI'
            BitlockerAvailable  = 'BitLocker available'
            Keyboards           = 'Keyboards'
            Mice                = 'Mice'
            MouseAccel          = 'Mouse acceleration'
            KeyboardSpeed       = 'Keyboard speed'
            ReadOnly            = 'This report is read-only; no changes were applied.'
            NoErrors            = 'No errors recorded.'
            None                = 'None'
            Next1               = 'Phase 3 (thermal/stress) is not implemented in this package; hand off before load testing.'
            Next2               = 'Phase 2 (profiles/rollback) is not implemented in this package; do not apply changes from Phase 1.'
            Next3               = 'Review startup and background apps; disable only with explicit consent.'
            Next4               = 'A stock (pre-APB) baseline requires a separate pilot if a comparison is needed.'
            Fatal               = 'Fatal report error'
            MissingPath         = 'No {0} path was specified.'
            NotFound            = '{0} file not found: {1}'
            InvalidJson         = 'Invalid JSON in {0} ({1}): {2}'
            GeneratedMsg        = 'Report generated'
        }
    }
    return [ordered]@{
        Title               = '# PC Optimizer Kit — Informe'
        Summary             = 'Resumen'
        Hardware            = 'Hardware'
        Storage             = 'Almacenamiento'
        Battery             = 'Batería'
        Display             = 'Pantalla'
        Power               = 'Energía'
        Startup             = 'Inicio'
        Security            = 'Seguridad'
        Peripherals         = 'Periféricos'
        Limitations         = 'Limitaciones'
        NextSteps           = 'Próximos pasos'
        Generated           = 'Generado'
        ToolVersion         = 'Versión de la herramienta'
        Computer            = 'Equipo'
        Os                  = 'SO'
        Cpu                 = 'CPU'
        Memory              = 'Memoria'
        Total               = 'total'
        Free                = 'libre'
        Used                = 'usada'
        RamUsed             = 'RAM usada (baseline)'
        Processes           = 'Procesos en ejecución (baseline)'
        Temperatures        = 'Temperaturas (baseline)'
        CpuTemp             = 'CPU'
        GpuTemp             = 'GPU'
        Baseline            = 'Baseline'
        BaselineUnavailable = 'baseline no disponible'
        BaselineUnreadable  = 'baseline no disponible (no se pudo leer el JSON)'
        TopProcesses        = 'Procesos principales (baseline)'
        ProcessCol          = 'Proceso'
        MemoryCol           = 'Memoria (MB)'
        InstancesCol        = 'Instancias'
        Cores               = 'Núcleos'
        Threads             = 'Hilos'
        MaxClock            = 'Reloj máximo'
        Gpus                = 'GPUs'
        Volumes             = 'Volúmenes'
        PhysicalDisks       = 'Discos físicos'
        Present             = 'Presente'
        Charge              = 'Carga'
        Status              = 'Estado'
        Primary             = 'Principal'
        Monitors            = 'Monitores'
        ActiveScheme        = 'Esquema activo'
        SchemeGuid          = 'GUID del esquema'
        AcOverlay           = 'Overlay AC'
        DcOverlay           = 'Overlay DC'
        StartupCounts       = 'Recuento (baseline)'
        Enabled             = 'habilitados'
        Disabled            = 'deshabilitados'
        Unknown             = 'desconocidos'
        Entries             = 'Entradas'
        DefenderEnabled     = 'Defender habilitado'
        RealTime            = 'Protección en tiempo real'
        VbsAvailable        = 'VBS disponible'
        VbsStatus           = 'Estado de VBS'
        Hvci                = 'HVCI'
        BitlockerAvailable  = 'BitLocker disponible'
        Keyboards           = 'Teclados'
        Mice                = 'Ratones'
        MouseAccel          = 'Aceleración del ratón'
        KeyboardSpeed       = 'Velocidad del teclado'
        ReadOnly            = 'Este informe es read-only; no se aplicaron cambios.'
        NoErrors            = 'No se registraron errores.'
        None                = 'Ninguno'
        Next1               = 'La Fase 3 (térmica/estrés) no está implementada en este paquete; derivar antes de probar carga.'
        Next2               = 'La Fase 2 (perfiles/rollback) no está implementada en este paquete; no aplicar cambios desde la Fase 1.'
        Next3               = 'Revisar el inicio y las apps en segundo plano; deshabilitar solo con consentimiento explícito.'
        Next4               = 'Un baseline "stock" (pre-APB) requiere un piloto separado si se quiere comparar.'
        Fatal               = 'Error fatal del informe'
        MissingPath         = 'No se especificó la ruta de {0}.'
        NotFound            = 'No se encontró el archivo {0}: {1}'
        InvalidJson         = 'JSON inválido en {0} ({1}): {2}'
        GeneratedMsg        = 'Informe generado'
    }
}

function New-PcokReportMarkdown {
    param(
        [Parameter(Mandatory)][object]$Audit,
        [object]$Baseline,
        [Parameter(Mandatory)][hashtable]$T,
        [string]$BaselineUnavailable
    )

    $computer    = Get-PcokMdProp $Audit 'computer'
    $os          = Get-PcokMdProp $Audit 'os'
    $cpu         = Get-PcokMdProp $Audit 'cpu'
    $memory      = Get-PcokMdProp $Audit 'memory'
    $gpus        = Get-PcokReportArray (Get-PcokMdProp $Audit 'gpus')
    $storage     = Get-PcokMdProp $Audit 'storage'
    $battery     = Get-PcokMdProp $Audit 'battery'
    $display     = Get-PcokMdProp $Audit 'display'
    $power       = Get-PcokMdProp $Audit 'power'
    $startup     = Get-PcokReportArray (Get-PcokMdProp $Audit 'startup')
    $security    = Get-PcokMdProp $Audit 'security'
    $peripherals = Get-PcokMdProp $Audit 'peripherals'
    $errors      = Get-PcokReportArray (Get-PcokMdProp $Audit 'errors')
    $notes       = Get-PcokReportArray (Get-PcokMdProp $Audit 'notes')

    $hasBaseline = ($null -ne $Baseline)

    $bmemory = $null
    $bstartup = $null
    $btemps = $null
    $btop = @()
    $bnotes = @()
    $berrors = @()
    if ($hasBaseline) {
        $bmemory = Get-PcokMdProp $Baseline 'memory'
        $bstartup = Get-PcokMdProp $Baseline 'startup'
        $btemps = Get-PcokMdProp $Baseline 'temperatures'
        $btop = Get-PcokReportArray (Get-PcokMdProp $Baseline 'topProcesses')
        $bnotes = Get-PcokReportArray (Get-PcokMdProp $Baseline 'notes')
        $berrors = Get-PcokReportArray (Get-PcokMdProp $Baseline 'errors')
    }
    $bcpu = if ($null -ne $btemps) { Get-PcokMdProp $btemps 'cpu' } else { $null }
    $bgpu = if ($null -ne $btemps) { Get-PcokMdProp $btemps 'gpu' } else { $null }
    $btempnotes = if ($null -ne $btemps) { Get-PcokReportArray (Get-PcokMdProp $btemps 'notes') } else { @() }

    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine($T.Title)
    [void]$sb.AppendLine()

    # ----- Resumen -----
    [void]$sb.AppendLine('## ' + $T.Summary)
    [void]$sb.AppendLine('- ' + $T.Generated + ': ' + (Format-PcokMdValue (Get-PcokMdProp $Audit 'generatedAt')))
    [void]$sb.AppendLine('- ' + $T.ToolVersion + ': ' + (Format-PcokMdValue (Get-PcokMdProp $Audit 'toolVersion')))
    if ($null -ne $computer) {
        $comp = ((Format-PcokMdValue (Get-PcokMdProp $computer 'manufacturer')) + ' ' + (Format-PcokMdValue (Get-PcokMdProp $computer 'model'))).Trim()
        [void]$sb.AppendLine('- ' + $T.Computer + ': ' + $comp)
    }
    if ($null -ne $os) {
        [void]$sb.AppendLine('- ' + $T.Os + ': ' + (Format-PcokMdValue (Get-PcokMdProp $os 'caption')) + ' ' + (Format-PcokMdValue (Get-PcokMdProp $os 'version')) + ' (build ' + (Format-PcokMdValue (Get-PcokMdProp $os 'build')) + ')')
    }
    if ($null -ne $cpu) {
        [void]$sb.AppendLine('- ' + $T.Cpu + ': ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'name')))
    }
    if ($null -ne $memory) {
        [void]$sb.AppendLine('- ' + $T.Memory + ': ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'totalGb')) + ' GB ' + $T.Total)
    }
    if ($hasBaseline) {
        if ($null -ne $bmemory) {
            [void]$sb.AppendLine('- ' + $T.RamUsed + ': ' + (Format-PcokMdValue (Get-PcokMdProp $bmemory 'usedPercent')) + '%')
        }
        [void]$sb.AppendLine('- ' + $T.Processes + ': ' + (Format-PcokMdValue (Get-PcokMdProp $Baseline 'processCount')))
        $cpuv = Get-PcokMdProp $bcpu 'tempC'
        $gpuv = Get-PcokMdProp $bgpu 'tempC'
        $tempText = ($T.CpuTemp + ': ' + (Format-PcokMdValue $cpuv) + $(if ($null -ne $cpuv) { ' C' } else { '' })) + ', ' + ($T.GpuTemp + ': ' + (Format-PcokMdValue $gpuv) + $(if ($null -ne $gpuv) { ' C' } else { '' }))
        [void]$sb.AppendLine('- ' + $T.Temperatures + ': ' + $tempText)
    }
    else {
        [void]$sb.AppendLine('- ' + $T.Baseline + ': ' + (Format-PcokMdValue $BaselineUnavailable))
    }
    [void]$sb.AppendLine()

    # Top processes table (baseline)
    if ($hasBaseline -and $btop.Count -gt 0) {
        [void]$sb.AppendLine('### ' + $T.TopProcesses)
        [void]$sb.AppendLine('| ' + $T.ProcessCol + ' | ' + $T.MemoryCol + ' | ' + $T.InstancesCol + ' |')
        [void]$sb.AppendLine('| --- | ---: | ---: |')
        foreach ($p in $btop) {
            [void]$sb.AppendLine('| ' + (ConvertTo-PcokReportCell (Get-PcokMdProp $p 'name')) + ' | ' + (ConvertTo-PcokReportCell (Get-PcokMdProp $p 'mb')) + ' | ' + (ConvertTo-PcokReportCell (Get-PcokMdProp $p 'count')) + ' |')
        }
        [void]$sb.AppendLine()
    }

    # ----- Hardware -----
    [void]$sb.AppendLine('## ' + $T.Hardware)
    if ($null -ne $cpu) {
        [void]$sb.AppendLine('- ' + $T.Cpu + ': ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'name')))
        [void]$sb.AppendLine('  - ' + $T.Cores + ': ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'cores')))
        [void]$sb.AppendLine('  - ' + $T.Threads + ': ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'threads')))
        [void]$sb.AppendLine('  - ' + $T.MaxClock + ': ' + (Format-PcokMdValue (Get-PcokMdProp $cpu 'maxClockMhz')) + ' MHz')
    }
    else {
        [void]$sb.AppendLine('- ' + $T.Cpu + ': ' + $T.None)
    }
    if ($null -ne $memory) {
        [void]$sb.AppendLine('- ' + $T.Memory + ': ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'totalGb')) + ' GB ' + $T.Total + ', ' + (Format-PcokMdValue (Get-PcokMdProp $memory 'freeGb')) + ' GB ' + $T.Free + ' (' + (Format-PcokMdValue (Get-PcokMdProp $memory 'usedPercent')) + '% ' + $T.Used + ')')
        $modules = Get-PcokReportArray (Get-PcokMdProp $memory 'modules')
        foreach ($m in $modules) {
            [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $m 'slot')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $m 'capacityGb')) + ' GB @ ' + (Format-PcokMdValue (Get-PcokMdProp $m 'speedMhz')) + ' MHz')
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.Memory + ': ' + $T.None)
    }
    [void]$sb.AppendLine('- ' + $T.Gpus + ':')
    if ($gpus.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($g in $gpus) {
            [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $g 'name')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $g 'vramMb')) + ' MB VRAM, driver ' + (Format-PcokMdValue (Get-PcokMdProp $g 'driverVersion')))
        }
    }
    [void]$sb.AppendLine()

    # ----- Almacenamiento -----
    [void]$sb.AppendLine('## ' + $T.Storage)
    $volumes = Get-PcokReportArray (Get-PcokMdProp $storage 'volumes')
    [void]$sb.AppendLine('- ' + $T.Volumes + ':')
    if ($volumes.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($v in $volumes) {
            $letter = Format-PcokMdValue (Get-PcokMdProp $v 'driveLetter')
            [void]$sb.AppendLine('  - ' + $letter + ' (' + (Format-PcokMdValue (Get-PcokMdProp $v 'fileSystem')) + ') — ' + (Format-PcokMdValue (Get-PcokMdProp $v 'sizeGb')) + ' GB ' + $T.Total + ', ' + (Format-PcokMdValue (Get-PcokMdProp $v 'freeGb')) + ' GB ' + $T.Free + ' [' + (Format-PcokMdValue (Get-PcokMdProp $v 'health')) + ']')
        }
    }
    $disks = Get-PcokReportArray (Get-PcokMdProp $storage 'physicalDisks')
    [void]$sb.AppendLine('- ' + $T.PhysicalDisks + ':')
    if ($disks.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($d in $disks) {
            [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $d 'friendlyName')) + ' — ' + (Format-PcokMdValue (Get-PcokMdProp $d 'mediaType')) + ', ' + (Format-PcokMdValue (Get-PcokMdProp $d 'busType')) + ', ' + (Format-PcokMdValue (Get-PcokMdProp $d 'sizeGb')) + ' GB [' + (Format-PcokMdValue (Get-PcokMdProp $d 'health')) + ']')
        }
    }
    [void]$sb.AppendLine()

    # ----- Batería -----
    [void]$sb.AppendLine('## ' + $T.Battery)
    if ($null -ne $battery) {
        [void]$sb.AppendLine('- ' + $T.Present + ': ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'present')))
        [void]$sb.AppendLine('- ' + $T.Charge + ': ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'chargePercent')) + '%')
        [void]$sb.AppendLine('- ' + $T.Status + ': ' + (Format-PcokMdValue (Get-PcokMdProp $battery 'status')))
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ----- Pantalla -----
    [void]$sb.AppendLine('## ' + $T.Display)
    if ($null -ne $display) {
        $primary = Get-PcokMdProp $display 'primary'
        if ($null -ne $primary) {
            $res = (Format-PcokMdValue (Get-PcokMdProp $primary 'widthPx')) + 'x' + (Format-PcokMdValue (Get-PcokMdProp $primary 'heightPx')) + ' @ ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'refreshHz')) + ' Hz'
            [void]$sb.AppendLine('- ' + $T.Primary + ': ' + (Format-PcokMdValue (Get-PcokMdProp $primary 'adapter')) + ' — ' + $res)
        }
        $monitors = Get-PcokReportArray (Get-PcokMdProp $display 'monitors')
        [void]$sb.AppendLine('- ' + $T.Monitors + ':')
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

    # ----- Energía -----
    [void]$sb.AppendLine('## ' + $T.Power)
    if ($null -ne $power) {
        [void]$sb.AppendLine('- ' + $T.ActiveScheme + ': ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeScheme')))
        [void]$sb.AppendLine('- ' + $T.SchemeGuid + ': ' + (Format-PcokMdValue (Get-PcokMdProp $power 'activeSchemeGuid')))
        [void]$sb.AppendLine('- ' + $T.AcOverlay + ': ' + (Format-PcokMdValue (Get-PcokMdProp $power 'acOverlay')))
        [void]$sb.AppendLine('- ' + $T.DcOverlay + ': ' + (Format-PcokMdValue (Get-PcokMdProp $power 'dcOverlay')))
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ----- Inicio -----
    [void]$sb.AppendLine('## ' + $T.Startup)
    if ($hasBaseline -and $null -ne $bstartup) {
        [void]$sb.AppendLine('- ' + $T.StartupCounts + ': ' + $T.Enabled + ' ' + (Format-PcokMdValue (Get-PcokMdProp $bstartup 'enabled')) + ', ' + $T.Disabled + ' ' + (Format-PcokMdValue (Get-PcokMdProp $bstartup 'disabled')) + ', ' + $T.Unknown + ' ' + (Format-PcokMdValue (Get-PcokMdProp $bstartup 'unknown')))
    }
    [void]$sb.AppendLine('- ' + $T.Entries + ':')
    if ($startup.Count -eq 0) {
        [void]$sb.AppendLine('  - ' + $T.None)
    }
    else {
        foreach ($s in $startup) {
            [void]$sb.AppendLine('  - **' + (Format-PcokMdValue (Get-PcokMdProp $s 'name')) + '** [' + (Format-PcokMdValue (Get-PcokMdProp $s 'state')) + ']: ' + (Format-PcokMdValue (Get-PcokMdProp $s 'command')))
        }
    }
    [void]$sb.AppendLine()

    # ----- Seguridad -----
    [void]$sb.AppendLine('## ' + $T.Security)
    if ($null -ne $security) {
        $defender = Get-PcokMdProp $security 'defender'
        if ($null -ne $defender) {
            [void]$sb.AppendLine('- ' + $T.DefenderEnabled + ': ' + (Format-PcokMdValue (Get-PcokMdProp $defender 'enabled')))
            [void]$sb.AppendLine('- ' + $T.RealTime + ': ' + (Format-PcokMdValue (Get-PcokMdProp $defender 'realTimeProtection')))
        }
        $vbs = Get-PcokMdProp $security 'vbs'
        if ($null -ne $vbs) {
            [void]$sb.AppendLine('- ' + $T.VbsAvailable + ': ' + (Format-PcokMdValue (Get-PcokMdProp $vbs 'available')))
            [void]$sb.AppendLine('- ' + $T.VbsStatus + ': ' + (Format-PcokMdValue (Get-PcokMdProp $vbs 'status')))
        }
        [void]$sb.AppendLine('- ' + $T.Hvci + ': ' + (Format-PcokMdValue (Get-PcokMdProp $security 'hvci')))
        $bitlocker = Get-PcokMdProp $security 'bitlocker'
        if ($null -ne $bitlocker) {
            [void]$sb.AppendLine('- ' + $T.BitlockerAvailable + ': ' + (Format-PcokMdValue (Get-PcokMdProp $bitlocker 'available')))
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ----- Periféricos -----
    [void]$sb.AppendLine('## ' + $T.Peripherals)
    if ($null -ne $peripherals) {
        $keyboards = Get-PcokReportArray (Get-PcokMdProp $peripherals 'keyboards')
        [void]$sb.AppendLine('- ' + $T.Keyboards + ':')
        if ($keyboards.Count -eq 0) {
            [void]$sb.AppendLine('  - ' + $T.None)
        }
        else {
            foreach ($k in $keyboards) {
                [void]$sb.AppendLine('  - ' + (Format-PcokMdValue (Get-PcokMdProp $k 'name')))
            }
        }
        $mice = Get-PcokReportArray (Get-PcokMdProp $peripherals 'mice')
        [void]$sb.AppendLine('- ' + $T.Mice + ':')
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
            [void]$sb.AppendLine('- ' + $T.MouseAccel + ': ' + (Format-PcokMdValue (Get-PcokMdProp $mouseSettings 'accelerationEnabled')))
        }
        $keyboardSettings = Get-PcokMdProp $peripherals 'keyboardSettings'
        if ($null -ne $keyboardSettings) {
            [void]$sb.AppendLine('- ' + $T.KeyboardSpeed + ': ' + (Format-PcokMdValue (Get-PcokMdProp $keyboardSettings 'keyboardSpeed')))
        }
    }
    else {
        [void]$sb.AppendLine('- ' + $T.None)
    }
    [void]$sb.AppendLine()

    # ----- Limitaciones -----
    [void]$sb.AppendLine('## ' + $T.Limitations)
    [void]$sb.AppendLine('- ' + $T.ReadOnly)
    if (-not $hasBaseline) {
        [void]$sb.AppendLine('- ' + $T.Baseline + ': ' + (Format-PcokMdValue $BaselineUnavailable))
    }
    foreach ($n in $notes) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue $n))
    }
    foreach ($n in $bnotes) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue $n))
    }
    foreach ($n in $btempnotes) {
        [void]$sb.AppendLine('- ' + (Format-PcokMdValue $n))
    }
    $hasErrors = ($errors.Count -gt 0 -or $berrors.Count -gt 0)
    if (-not $hasErrors) {
        [void]$sb.AppendLine('- ' + $T.NoErrors)
    }
    else {
        foreach ($e in $errors) {
            [void]$sb.AppendLine('- ' + (Format-PcokMdValue (Get-PcokMdProp $e 'source')) + ': ' + (Format-PcokMdValue (Get-PcokMdProp $e 'message')))
        }
        foreach ($e in $berrors) {
            [void]$sb.AppendLine('- ' + (Format-PcokMdValue (Get-PcokMdProp $e 'source')) + ': ' + (Format-PcokMdValue (Get-PcokMdProp $e 'message')))
        }
    }
    [void]$sb.AppendLine()

    # ----- Próximos pasos -----
    [void]$sb.AppendLine('## ' + $T.NextSteps)
    [void]$sb.AppendLine('- ' + $T.Next1)
    [void]$sb.AppendLine('- ' + $T.Next2)
    [void]$sb.AppendLine('- ' + $T.Next3)
    [void]$sb.AppendLine('- ' + $T.Next4)

    return $sb.ToString()
}

$T = Get-PcokReportTranslations -English ($Language -eq 'en')

try {
    $auditFile = Resolve-PcokReportPath -Path $AuditPath
    $baselineFile = Resolve-PcokReportPath -Path $BaselinePath
    $outFile = Resolve-PcokReportPath -Path $OutputPath
    if ($null -eq $outFile) {
        $outFile = [IO.Path]::GetFullPath((Join-Path (Join-Path (Join-Path $script:Root 'reports') (Get-PcokTimestamp)) 'report.md'))
    }

    if ([string]::IsNullOrWhiteSpace($auditFile)) {
        throw ($T.MissingPath -f 'audit')
    }
    if (-not (Test-Path -LiteralPath $auditFile -PathType Leaf)) {
        throw ($T.NotFound -f 'audit', [IO.Path]::GetFileName($auditFile))
    }

    $audit = $null
    try {
        $audit = Get-Content -LiteralPath $auditFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        $safeMessage = $_.Exception.Message.Replace($auditFile, [IO.Path]::GetFileName($auditFile))
        throw ($T.InvalidJson -f 'audit', [IO.Path]::GetFileName($auditFile), $safeMessage)
    }
    if ($null -eq $audit) {
        throw ($T.InvalidJson -f 'audit', [IO.Path]::GetFileName($auditFile), 'empty document')
    }

    $baseline = $null
    $baselineUnavailable = $null
    if ([string]::IsNullOrWhiteSpace($baselineFile)) {
        $baselineUnavailable = $T.BaselineUnavailable
    }
    elseif (-not (Test-Path -LiteralPath $baselineFile -PathType Leaf)) {
        $baselineUnavailable = $T.BaselineUnavailable
    }
    else {
        try {
            $baseline = Get-Content -LiteralPath $baselineFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($null -eq $baseline) {
                $baseline = $null
                $baselineUnavailable = $T.BaselineUnreadable
            }
        }
        catch {
            $baseline = $null
            $baselineUnavailable = $T.BaselineUnreadable
        }
    }

    $content = New-PcokReportMarkdown -Audit $audit -Baseline $baseline -T $T -BaselineUnavailable $baselineUnavailable

    Write-PcokMarkdown -Content $content -Path $outFile | Out-Null
    Write-Host ($T.GeneratedMsg + ': ' + [IO.Path]::GetFileName($outFile))
    exit 0
}
catch {
    Write-Error -ErrorAction Continue ($T.Fatal + ': ' + $_.Exception.Message)
    exit 1
}
