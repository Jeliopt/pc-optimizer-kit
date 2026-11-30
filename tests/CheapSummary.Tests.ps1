BeforeAll {
    . "$PSScriptRoot/../scripts/lib/CheapSummary.ps1"
}

Describe 'Get-PcokValue' {
    It 'returns the default for a null object' {
        Get-PcokValue -Object $null -Name 'x' -Default 'n/a' | Should -Be 'n/a'
    }

    It 'returns the default for a missing property' {
        Get-PcokValue -Object ([pscustomobject]@{ a = 1 }) -Name 'x' -Default 'n/a' | Should -Be 'n/a'
    }

    It 'returns the default for a null property' {
        Get-PcokValue -Object ([pscustomobject]@{ x = $null }) -Name 'x' -Default 'n/a' | Should -Be 'n/a'
    }

    It 'returns the value when present' {
        Get-PcokValue -Object ([pscustomobject]@{ x = 42 }) -Name 'x' -Default 0 | Should -Be 42
    }
}
