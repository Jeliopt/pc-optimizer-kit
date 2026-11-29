#Requires -Version 5.1
# Tests for the canonical agent contract (AGENTS.md / AGENTS.es.md) and the spec copy.
# This file contains non-ASCII literals and is intentionally saved as UTF-8 with BOM.

BeforeAll {
    $script:Repo = (Resolve-Path "$PSScriptRoot/..").Path
    $script:AgentsEn = Join-Path $script:Repo 'AGENTS.md'
    $script:AgentsEs = Join-Path $script:Repo 'AGENTS.es.md'
    $script:Design  = Join-Path $script:Repo 'docs/design.md'

    $script:En = Get-Content $script:AgentsEn -Raw -Encoding UTF8
    $script:Es = Get-Content $script:AgentsEs -Raw -Encoding UTF8

    $script:EnHeadings = @(
        'Mission', 'Hard Rules', 'Workflow', 'Decision Matrix', 'Thermal Thresholds',
        'Consent Protocol', 'Reporting', 'Tool Policy', 'App Replacement Policy',
        'Session and Scope', 'Stop Conditions', 'Glossary'
    )

    $script:EsHeadings = @(
        'Misión', 'Reglas duras', 'Flujo', 'Matriz de decisión', 'Umbrales térmicos',
        'Protocolo de consentimiento', 'Informe', 'Política de herramientas',
        'Política de reemplazo de apps', 'Sesión y alcance', 'Condiciones de stop', 'Glosario'
    )

    $script:EnMinimum = @(
        'Read the spec and this file before acting.',
        'Do not disable HVCI, VBS, Defender, Spectre/Meltdown mitigations, BitLocker or Windows Update without explicit consent.',
        'Run in the target user''s session.',
        'Gaming profile is one-shot; no resident agent.',
        'Advanced: manual recovery only in v1.',
        'If Checkpoint-Computer fails, block risky changes unless -AcceptNoRestorePoint.',
        'Measure before/after; 3 synthetic + 2 game runs; >5% variance = inconclusive.',
        'Never claim FPS gains from quick mode.'
    )

    $script:EsMinimum = @(
        'Lea la especificación y este archivo antes de actuar.',
        'No desactive HVCI, VBS, Defender, las mitigaciones Spectre/Meltdown, BitLocker ni Windows Update sin consentimiento explícito.',
        'Ejecute en la sesión del usuario objetivo.',
        'El perfil gaming es one-shot; no hay agente residente.',
        'Advanced: solo recuperación manual en v1.',
        'Si Checkpoint-Computer falla, bloquee los cambios riesgosos salvo -AcceptNoRestorePoint.',
        'Mida antes/después; 3 corridas sintéticas + 2 de juego; >5% de varianza = inconcluso.',
        'Nunca afirme ganancias de FPS del modo rápido.'
    )
}

Describe 'AGENTS.md canonical English contract' {
    It 'exists and is non-empty' {
        Test-Path $script:AgentsEn | Should -BeTrue
        $script:En | Should -Not -BeNullOrEmpty
    }

    It 'has every required English heading' {
        foreach ($heading in $script:EnHeadings) {
            $pattern = '(?m)^##\s+' + [regex]::Escape($heading) + '\s*$'
            $script:En | Should -Match $pattern
        }
    }

    It 'contains every required English minimum rule verbatim' {
        foreach ($line in $script:EnMinimum) {
            $script:En | Should -Match ([regex]::Escape($line))
        }
    }

    It 'references docs/design.md as the authority' {
        $script:En | Should -Match 'docs/design\.md'
    }

    It 'contains no ownerless TODO markers' {
        $script:En | Should -Not -Match '\bTODO\b'
    }
}

Describe 'AGENTS.md decision matrix' {
    It 'covers laptop and desktop' {
        $script:En | Should -Match '(?i)laptop'
        $script:En | Should -Match '(?i)desktop'
    }

    It 'covers Intel, AMD and NVIDIA' {
        $script:En | Should -Match '(?i)Intel'
        $script:En | Should -Match '(?i)AMD'
        $script:En | Should -Match '(?i)NVIDIA'
    }

    It 'covers thermal, power and EDP throttling' {
        $script:En | Should -Match '(?i)thermal throttling'
        $script:En | Should -Match '(?i)power'
        $script:En | Should -Match '(?i)EDP'
    }

    It 'covers VBS/HVCI interaction with FIVR' {
        $script:En | Should -Match '(?i)VBS'
        $script:En | Should -Match '(?i)HVCI'
        $script:En | Should -Match '(?i)FIVR'
    }
}

Describe 'AGENTS.md thermal thresholds' {
    It 'records the exact CPU warning thresholds' {
        $script:En | Should -Match '>90 °C'
        $script:En | Should -Match '>95 °C'
        $script:En | Should -Match '10 s'
    }

    It 'records the exact CPU abort thresholds' {
        $script:En | Should -Match '≥100 °C'
        $script:En | Should -Match '≥95 °C'
        $script:En | Should -Match '30 s'
    }

    It 'records the exact GPU warning thresholds' {
        $script:En | Should -Match '>85 °C'
        $script:En | Should -Match '>95 °C'
    }

    It 'records the exact GPU abort thresholds' {
        $script:En | Should -Match '≥87 °C'
        $script:En | Should -Match '≥100 °C'
    }
}

Describe 'AGENTS.md stop conditions' {
    It 'lists WHEA, BSOD and freeze' {
        $script:En | Should -Match '(?i)WHEA'
        $script:En | Should -Match '(?i)BSOD'
        $script:En | Should -Match '(?i)freeze'
    }

    It 'lists the 95/100 °C abort temperatures' {
        $script:En | Should -Match '95 °C'
        $script:En | Should -Match '100 °C'
    }
}

Describe 'AGENTS.md app replacement policy' {
    It 'requires measuring, license, active repo and signature/hash' {
        $script:En | Should -Match '(?i)measure'
        $script:En | Should -Match '(?i)license'
        $script:En | Should -Match '(?i)active repo'
        $script:En | Should -Match '(?i)signature'
        $script:En | Should -Match '(?i)hash'
    }

    It 'requires a 3-7 day trial, data export and no anti-cheat/DRM/security' {
        $script:En | Should -Match '3-7 day'
        $script:En | Should -Match '(?i)export'
        $script:En | Should -Match '(?i)anti-cheat'
        $script:En | Should -Match '(?i)DRM'
        $script:En | Should -Match '(?i)security'
    }
}

Describe 'AGENTS.es.md faithful Spanish translation' {
    It 'exists and is non-empty' {
        Test-Path $script:AgentsEs | Should -BeTrue
        $script:Es | Should -Not -BeNullOrEmpty
    }

    It 'has every required Spanish heading' {
        foreach ($heading in $script:EsHeadings) {
            $pattern = '(?m)^##\s+' + [regex]::Escape($heading) + '\s*$'
            $script:Es | Should -Match $pattern
        }
    }

    It 'translates every required English minimum rule' {
        foreach ($line in $script:EsMinimum) {
            $script:Es | Should -Match ([regex]::Escape($line))
        }
    }

    It 'references docs/design.md as the authority' {
        $script:Es | Should -Match 'docs/design\.md'
    }

    It 'contains no ownerless TODO markers' {
        $script:Es | Should -Not -Match '\bTODO\b'
    }
}

Describe 'docs/design.md spec copy' {
    It 'exists and is non-empty' {
        Test-Path $script:Design | Should -BeTrue
        (Get-Content $script:Design -Raw -Encoding UTF8) | Should -Not -BeNullOrEmpty
    }

    It 'matches the approved design spec' {
        $design = Get-Content $script:Design -Raw -Encoding UTF8
        $design | Should -Match 'PC Optimizer Kit'
        $design | Should -Match '(?i)aprobado'
        $design | Should -Match '(?i)AGENTS\.md'
    }
}
