BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    . "$PSScriptRoot/../scripts/lib/Reporting.ps1"
    $script:InvokeAudit = "$PSScriptRoot/../scripts/Invoke-Audit.ps1"
}

Describe 'Invoke-Audit (read-only integration)' {
    BeforeAll {
        $script:Out = Join-Path $TestDrive 'audit'
        & $script:InvokeAudit -OutputPath $script:Out -SkipSlow
        $script:ExitCode = $LASTEXITCODE
        $script:JsonPath = Join-Path $script:Out 'audit.json'
        $script:MdPath = Join-Path $script:Out 'audit.md'
        $script:JsonRaw = Get-Content $script:JsonPath -Raw
        $script:Json = $script:JsonRaw | ConvertFrom-Json
        $script:Md = Get-Content $script:MdPath -Raw -Encoding UTF8
    }

    It 'exits with code 0' {
        $script:ExitCode | Should -Be 0
    }

    It 'creates audit.json and audit.md with required fields' {
        $script:Json.schemaVersion | Should -Be '1.0'
        $script:Json.kind | Should -Be 'audit'
        $script:Json.cpu.name | Should -Not -BeNullOrEmpty
        ($script:Json.startup -is [System.Array]) | Should -BeTrue
        Test-Path $script:MdPath | Should -BeTrue
    }

    It 'serializes gpus and startup as flat arrays (not nested)' {
        ($script:Json.gpus -is [System.Array]) | Should -BeTrue
        if ($script:Json.gpus.Count -gt 0) {
            ($script:Json.gpus[0] -is [System.Array]) | Should -BeFalse
        }
        if ($script:Json.startup.Count -gt 0) {
            ($script:Json.startup[0] -is [System.Array]) | Should -BeFalse
        }
    }

    It 'writes audit.json as UTF-8 without BOM' {
        $bytes = [IO.File]::ReadAllBytes($script:JsonPath)
        $bytes[0] | Should -Not -Be 0xEF
    }

    It 'writes audit.md as UTF-8 without BOM' {
        $bytes = [IO.File]::ReadAllBytes($script:MdPath)
        $bytes[0] | Should -Not -Be 0xEF
    }

    It 'skips drivers when -SkipSlow is set' {
        ($script:Json.drivers -is [System.Array]) | Should -BeTrue
        $script:Json.drivers.Count | Should -Be 0
    }

    It 'renders markdown sections in English by default' {
        $script:Md | Should -Match '(?im)^#+ +Summary'
        $script:Md | Should -Match '(?im)^#+ +Hardware'
        $script:Md | Should -Match '(?im)^#+ +Limitations'
    }

    It 'does not leak the user profile path' {
        $profile = $env:USERPROFILE
        if ($profile) {
            $script:JsonRaw | Should -Not -Match ([regex]::Escape($profile))
            $script:Md | Should -Not -Match ([regex]::Escape($profile))
        }
    }
}

Describe 'Invoke-Audit -Language es' {
    BeforeAll {
        $script:EsOut = Join-Path $TestDrive 'audit-es'
        & $script:InvokeAudit -OutputPath $script:EsOut -SkipSlow -Language es
        $script:EsExit = $LASTEXITCODE
        $script:EsMd = Get-Content (Join-Path $script:EsOut 'audit.md') -Raw -Encoding UTF8
    }

    It 'exits with code 0' {
        $script:EsExit | Should -Be 0
    }

    It 'renders markdown sections in Spanish' {
        $script:EsMd | Should -Match '(?im)^#+ +Resumen'
        $script:EsMd | Should -Match '(?im)^#+ +Almacenamiento'
        $script:EsMd | Should -Match '(?im)^#+ +Limitaciones'
    }

    It 'localizes the -SkipSlow note in Spanish' {
        $script:EsMd | Should -Match 'controladores omitida'
        $script:EsMd | Should -Not -Match 'Drivers audit skipped'
    }
}

Describe 'Invoke-Audit -IncludeSerials' {
    BeforeAll {
        $script:SerialsOut = Join-Path $TestDrive 'audit-serials'
        & $script:InvokeAudit -OutputPath $script:SerialsOut -SkipSlow -IncludeSerials
        $script:SerialsExit = $LASTEXITCODE
        $script:SerialsJson = Get-Content (Join-Path $script:SerialsOut 'audit.json') -Raw | ConvertFrom-Json
    }

    It 'exits successfully and documents that serial collection is reserved' {
        $script:SerialsExit | Should -Be 0
        ($script:SerialsJson.notes -join ' ') | Should -Match 'serial collection is reserved'
    }
}

Describe 'Invoke-Audit fatal error path' {
    It 'exits with code 1 and reports a clear error when the output path is invalid' {
        $blocked = Join-Path $TestDrive 'blocked'
        Set-Content -Path $blocked -Value 'not a directory'
        $captured = & $script:InvokeAudit -OutputPath $blocked -SkipSlow 2>&1
        $LASTEXITCODE | Should -Be 1
        $messages = @($captured | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } | ForEach-Object { $_.Exception.Message })
        ($messages -join ' ') | Should -Match 'Fatal audit error'
    }
}

Describe 'ConvertTo-PcokAuditMarkdown' {
    It 'renders all required sections from a synthetic audit object' {
        $audit = New-PcokResult -Kind 'audit'
        $audit.computer = [ordered]@{ manufacturer = 'MSI'; model = 'Sword 15 A11UD'; systemType = 2; isLaptop = $true }
        $audit.os = [ordered]@{ caption = 'Microsoft Windows 11 Pro'; version = '10.0.22631'; build = '22631'; displayVersion = '23H2'; architecture = '64-bit'; uptimeHours = 1.5 }
        $audit.cpu = [ordered]@{ name = 'Intel(R) Core(TM) i7-11800H'; cores = 8; threads = 16; maxClockMhz = 2300 }
        $audit.gpus = @([ordered]@{ name = 'NVIDIA GeForce RTX 3050 Ti Laptop GPU'; driverVersion = '31.0.1'; driverDate = '2025-01-01'; vramMb = 4096; status = 'OK' })
        $audit.memory = [ordered]@{ totalGb = 16; freeGb = 4; usedPercent = 75; modules = @() }
        $audit.storage = [ordered]@{ volumes = @(); physicalDisks = @() }
        $audit.battery = [ordered]@{ present = $true; chargePercent = 80; status = 'charging' }
        $audit.display = [ordered]@{ monitors = @(); primary = $null }
        $audit.drivers = @()
        $audit.startup = @([pscustomobject]@{ name = 'Discord'; command = '"%USERPROFILE%\AppData\Discord.exe"'; location = 'HKCU\...\Run'; user = 'current user'; state = 'disabled' })
        $audit.power = [ordered]@{ activeScheme = 'Balanced'; activeSchemeGuid = '381b4222-f694-41f0-9685-ff5bb260df2e'; acOverlay = $null; dcOverlay = $null }
        $audit.security = [ordered]@{ defender = [ordered]@{ enabled = $true; realTimeProtection = $true }; vbs = $null; hvci = $true; bitlocker = $null; notes = @() }
        $audit.peripherals = [ordered]@{ keyboards = @(); mice = @(); mouseSettings = $null; keyboardSettings = $null }

        $md = ConvertTo-PcokAuditMarkdown -Audit $audit
        $md | Should -Match '(?im)^#+ +Summary'
        $md | Should -Match '(?im)^#+ +Hardware'
        $md | Should -Match '(?im)^#+ +Storage'
        $md | Should -Match '(?im)^#+ +Battery'
        $md | Should -Match '(?im)^#+ +Display'
        $md | Should -Match '(?im)^#+ +Power'
        $md | Should -Match '(?im)^#+ +Startup'
        $md | Should -Match '(?im)^#+ +Security'
        $md | Should -Match '(?im)^#+ +Peripherals'
        $md | Should -Match '(?im)^#+ +Drivers'
        $md | Should -Match '(?im)^#+ +Limitations'
    }

    It 'renders Spanish section headings with -Language es' {
        $audit = New-PcokResult -Kind 'audit'
        $md = ConvertTo-PcokAuditMarkdown -Audit $audit -Language es
        $md | Should -Match '(?im)^#+ +Resumen'
        $md | Should -Match '(?im)^#+ +Seguridad'
        $md | Should -Match '(?im)^#+ +Limitaciones'
    }

    It 'renders empty sections as placeholders without throwing' {
        $audit = New-PcokResult -Kind 'audit'
        $md = ConvertTo-PcokAuditMarkdown -Audit $audit
        $md | Should -Not -BeNullOrEmpty
        $md | Should -Match '(?im)^#+ +Limitations'
    }
}

Describe 'audit schema' {
    It 'parses as JSON and documents the required top-level fields' {
        $schema = Get-Content "$PSScriptRoot/../schemas/audit.schema.json" -Raw | ConvertFrom-Json
        $schema.'$schema' | Should -Match 'json-schema'
        $schema.title | Should -Not -BeNullOrEmpty
        $schema.properties.schemaVersion | Should -Not -BeNullOrEmpty
        $schema.properties.kind | Should -Not -BeNullOrEmpty
        $schema.properties.cpu | Should -Not -BeNullOrEmpty
        $schema.properties.startup | Should -Not -BeNullOrEmpty
    }
}
