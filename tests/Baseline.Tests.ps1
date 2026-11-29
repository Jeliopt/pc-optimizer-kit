BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    $script:InvokeBaseline = "$PSScriptRoot/../scripts/Invoke-Baseline.ps1"
}

Describe 'Invoke-Baseline (read-only integration)' {
    BeforeAll {
        $script:Out = Join-Path $TestDrive 'baseline'
        & $script:InvokeBaseline -OutputPath $script:Out
        $script:ExitCode = $LASTEXITCODE
        $script:JsonPath = Join-Path $script:Out 'baseline.json'
        $script:MdPath = Join-Path $script:Out 'baseline.md'
        $script:JsonRaw = Get-Content $script:JsonPath -Raw
        $script:Json = $script:JsonRaw | ConvertFrom-Json
        $script:Md = Get-Content $script:MdPath -Raw -Encoding UTF8
    }

    It 'captures RAM, processes, startup and display' {
        $script:ExitCode | Should -Be 0
        $script:Json.kind | Should -Be 'baseline'
        $script:Json.memory.totalGb | Should -BeGreaterThan 0
        $script:Json.processCount | Should -BeGreaterThan 0
        $script:Json.topProcesses.Count | Should -BeLessOrEqual 10
        $script:Json.startup | Should -Not -BeNullOrEmpty
        Test-Path $script:MdPath | Should -BeTrue
    }

    It 'records the required baseline fields' {
        $script:Json.schemaVersion | Should -Be '1.0'
        $script:Json.memory.usedGb | Should -Not -BeNullOrEmpty
        $script:Json.memory.usedPercent | Should -Not -BeNullOrEmpty
        ($script:Json.topProcesses -is [System.Array]) | Should -BeTrue
        $script:Json.startup.PSObject.Properties.Name | Should -Contain 'enabled'
        $script:Json.startup.PSObject.Properties.Name | Should -Contain 'disabled'
        $script:Json.startup.PSObject.Properties.Name | Should -Contain 'unknown'
        $script:Json.PSObject.Properties.Name | Should -Contain 'display'
        $script:Json.PSObject.Properties.Name | Should -Contain 'power'
        $script:Json.PSObject.Properties.Name | Should -Contain 'temperatures'
    }

    It 'serializes topProcesses entries as flat objects with name, mb and count' {
        foreach ($p in $script:Json.topProcesses) {
            ($p -is [System.Array]) | Should -BeFalse
            $p.PSObject.Properties.Name | Should -Contain 'name'
            $p.PSObject.Properties.Name | Should -Contain 'mb'
            $p.PSObject.Properties.Name | Should -Contain 'count'
        }
    }

    It 'sorts topProcesses by memory descending' {
        $mbs = @($script:Json.topProcesses | ForEach-Object { [double]$_.mb })
        for ($i = 1; $i -lt $mbs.Count; $i++) {
            $mbs[$i] | Should -BeLessOrEqual $mbs[$i - 1]
        }
    }

    It 'notes that boot time measurement is pending' {
        $script:Json.notes -join ' ' | Should -Match '(?i)boot time.*pending'
        $script:Md | Should -Match '(?i)boot time.*pending'
    }

    It 'writes baseline.json as UTF-8 without BOM' {
        $bytes = [IO.File]::ReadAllBytes($script:JsonPath)
        $bytes[0] | Should -Not -Be 0xEF
    }

    It 'writes baseline.md as UTF-8 without BOM' {
        $bytes = [IO.File]::ReadAllBytes($script:MdPath)
        $bytes[0] | Should -Not -Be 0xEF
    }

    It 'renders markdown sections for each captured area' {
        $script:Md | Should -Match '(?im)^#+ +Memory'
        $script:Md | Should -Match '(?im)^#+ +Top processes'
        $script:Md | Should -Match '(?im)^#+ +Startup'
        $script:Md | Should -Match '(?im)^#+ +Display'
        $script:Md | Should -Match '(?im)^#+ +Power'
        $script:Md | Should -Match '(?im)^#+ +Temperatures'
        $script:Md | Should -Match '(?im)^#+ +Notes'
    }

    It 'renders the primary display when one is detected' {
        if ($null -ne $script:Json.display) {
            $script:Md | Should -Match '(?m)^- Primary: .+ @ \d+ Hz'
        }
    }

    It 'does not leak the user profile path' {
        $profile = $env:USERPROFILE
        if ($profile) {
            $script:JsonRaw | Should -Not -Match ([regex]::Escape($profile))
            $script:Md | Should -Not -Match ([regex]::Escape($profile))
        }
    }
}

Describe 'Invoke-Baseline fatal error path' {
    It 'exits with code 1 and reports a clear error when the output path is invalid' {
        $blocked = Join-Path $TestDrive 'blocked-baseline'
        Set-Content -Path $blocked -Value 'not a directory'
        $captured = & $script:InvokeBaseline -OutputPath $blocked 2>&1
        $LASTEXITCODE | Should -Be 1
        $messages = @($captured | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] } | ForEach-Object { $_.Exception.Message })
        ($messages -join ' ') | Should -Match 'Fatal baseline error'
    }
}
