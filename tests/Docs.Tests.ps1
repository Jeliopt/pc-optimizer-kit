#Requires -Version 5.1
# Tests for the bilingual base documentation (docs/en, docs/es), START-HERE.md and README.md.
# Kept ASCII-only on purpose so PowerShell 5.1 parses it identically with or without a BOM.

BeforeAll {
    $script:Repo      = (Resolve-Path "$PSScriptRoot/..").Path
    $script:Readme    = Join-Path $script:Repo 'README.md'
    $script:StartHere = Join-Path $script:Repo 'START-HERE.md'
    $script:EnDir     = Join-Path $script:Repo 'docs/en'
    $script:EsDir     = Join-Path $script:Repo 'docs/es'

    $script:DocNames = @(
        '00-principles.md'
        '01-hardware.md'
        '02-diagnostics.md'
        '10-security.md'
        '11-references.md'
        '13-games.md'
    )

    $script:EnPaths  = @($script:DocNames | ForEach-Object { Join-Path $script:EnDir $_ })
    $script:EsPaths  = @($script:DocNames | ForEach-Object { Join-Path $script:EsDir $_ })
    $script:AllPaths = @($script:EnPaths) + @($script:EsPaths)

    function Get-DocRaw([string]$Path) {
        return (Get-Content -LiteralPath $Path -Raw -Encoding UTF8)
    }
}

Describe 'docs/en and docs/es base documentation' {
    It 'contains the five English documents' {
        foreach ($p in $script:EnPaths) {
            Test-Path -LiteralPath $p -PathType Leaf | Should -BeTrue
        }
    }

    It 'contains the five Spanish documents' {
        foreach ($p in $script:EsPaths) {
            Test-Path -LiteralPath $p -PathType Leaf | Should -BeTrue
        }
    }

    It 'every document has an H1 heading' {
        foreach ($p in $script:AllPaths) {
            $raw = Get-DocRaw $p
            @([regex]::Matches($raw, '(?m)^#\s+\S')).Count | Should -BeGreaterThan 0
        }
    }

    It 'every document has at least three H2 sections' {
        foreach ($p in $script:AllPaths) {
            $raw = Get-DocRaw $p
            @([regex]::Matches($raw, '(?m)^##\s+\S')).Count | Should -BeGreaterOrEqual 3
        }
    }

    It 'contains no ownerless TODO markers' {
        foreach ($p in $script:AllPaths) {
            $raw = Get-DocRaw $p
            # Case-sensitive on purpose: the Spanish word "todo" must not trip this check.
            $raw | Should -Not -Match '(?-i)\bTODO\b'
        }
    }
}

Describe 'README.md links the documentation' {
    It 'links AGENTS.md, START-HERE.md and docs/design.md' {
        $readme = Get-DocRaw $script:Readme
        $readme | Should -Match '\]\(AGENTS\.md\)'
        $readme | Should -Match '\]\(START-HERE\.md\)'
        $readme | Should -Match '\]\(docs/design\.md\)'
    }

    It 'links the English and Spanish docs' {
        $readme = Get-DocRaw $script:Readme
        $readme | Should -Match '\]\(docs/en/'
        $readme | Should -Match '\]\(docs/es/'
    }
}

Describe 'START-HERE.md' {
    It 'exists and is non-empty' {
        Test-Path -LiteralPath $script:StartHere -PathType Leaf | Should -BeTrue
        Get-DocRaw $script:StartHere | Should -Not -BeNullOrEmpty
    }

    It 'has numbered steps' {
        $raw = Get-DocRaw $script:StartHere
        @([regex]::Matches($raw, '(?m)^\d+\.\s+\S')).Count | Should -BeGreaterOrEqual 3
    }

    It 'warns that Phase 1 is read-only' {
        $raw = Get-DocRaw $script:StartHere
        $raw | Should -Match '(?i)Phase 1'
        $raw | Should -Match '(?i)read-only'
    }

    It 'contains no ownerless TODO markers' {
        Get-DocRaw $script:StartHere | Should -Not -Match '(?-i)\bTODO\b'
    }
}
