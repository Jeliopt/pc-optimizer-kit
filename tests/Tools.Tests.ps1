BeforeAll {
    $script:ToolsPath = "$PSScriptRoot/../tools/tools.json"
    $script:Manifest = Get-Content $script:ToolsPath -Raw -Encoding UTF8 | ConvertFrom-Json
}

Describe 'tools/tools.json manifest' {
    It 'has schemaVersion, updatedAt and a non-empty tools array' {
        $script:Manifest.schemaVersion | Should -Not -BeNullOrEmpty
        $script:Manifest.updatedAt | Should -Not -BeNullOrEmpty
        @($script:Manifest.tools).Count | Should -BeGreaterThan 0
    }

    It 'every tool has the required fields' {
        $required = 'id', 'name', 'version', 'publisher', 'license', 'officialUrl', 'sha256', 'verified', 'platforms', 'purpose', 'automation', 'notes'
        foreach ($tool in $script:Manifest.tools) {
            foreach ($field in $required) {
                $tool.PSObject.Properties.Name | Should -Contain $field
            }
        }
    }

    It 'has unique IDs' {
        $ids = @($script:Manifest.tools | ForEach-Object { $_.id })
        ($ids | Select-Object -Unique).Count | Should -Be $ids.Count
    }

    It 'verified=true implies a 64-hex sha256' {
        foreach ($tool in $script:Manifest.tools) {
            if ($tool.verified -eq $true) {
                $tool.sha256 | Should -Match '^[0-9A-Fa-f]{64}$'
            }
        }
    }

    It 'officialUrl starts with https://' {
        foreach ($tool in $script:Manifest.tools) {
            $tool.officialUrl | Should -Match '^https://'
        }
    }

    It 'contains ThrottleStop 9.7 with the verified SHA256' {
        $ts = $script:Manifest.tools | Where-Object { $_.id -eq 'throttlestop' }
        $ts | Should -Not -BeNullOrEmpty
        $ts.version | Should -Be '9.7'
        $ts.verified | Should -BeTrue
        $ts.sha256 | Should -Be 'D83D3EDBD037A926D9319C6F4DB62F84657A39D47BD4FAE5FA26F692790E800D'
    }
}
