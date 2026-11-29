BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
}

Describe 'Common helpers' {
    It 'generates a sortable timestamp' {
        Get-PcokTimestamp | Should -Match '^\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}$'
    }

    It 'creates an output path with spaces and accents' {
        $root = Join-Path $TestDrive 'Reportes de prueba'
        $path = Resolve-PcokOutputPath -Path (Join-Path $root 'Sesión 01') -Root $root
        Test-Path $path | Should -BeTrue
        $path | Should -Be (Join-Path $root 'Sesión 01')
    }

    It 'writes JSON as UTF-8 without BOM' {
        $path = Join-Path $TestDrive 'audit.json'
        Write-PcokJson -InputObject ([ordered]@{ nombre = 'ñandú' }) -Path $path | Out-Null
        $bytes = [IO.File]::ReadAllBytes($path)
        $bytes[0] | Should -Not -Be 0xEF
        (Get-Content $path -Raw -Encoding UTF8) | Should -Match 'ñandú'
    }

    It 'adds errors without throwing' {
        $r = New-PcokResult -Kind 'audit'
        Add-PcokError -Result $r -Source 'test' -Message 'fallo'
        $r.errors.Count | Should -Be 1
        $r.errors[0].source | Should -Be 'test'
    }
}
