# PC Optimizer Kit

Kit de auditoría y optimización para Windows 10/11. / Audit and optimization kit for Windows 10/11.

**Estado / Status:** Plan 1 — core read-only. Esta fase solo lee el estado del equipo y genera reportes; no modifica el registro, servicios, configuración de energía ni aplicaciones instaladas. / Plan 1 — read-only core. This phase only reads machine state and produces reports; it does not change the registry, services, power settings or installed apps.

## Empezar / Start here

- [START-HERE.md](START-HERE.md) — guía de 10 minutos, solo lectura / 10-minute read-only guide.
- [CHEAP-AGENT.md](CHEAP-AGENT.md) + [STATE.json](STATE.json) — runbook corto para una IA gratuita / short runbook for a free AI.

## Requisitos / Requirements

- Windows 10 o 11
- PowerShell 5.1 o superior
- Sin módulos externos ni binarios de terceros

## Documentación / Documentation

- [AGENTS.md](AGENTS.md) — contrato canónico para agentes (inglés) / canonical contract for agents (English).
- [AGENTS.es.md](AGENTS.es.md) — contrato canónico para agentes (español) / canonical contract for agents (Spanish).
- [docs/design.md](docs/design.md) — especificación de diseño aprobada / approved design spec.
- [docs/en/00-principles.md](docs/en/00-principles.md) — documentación en inglés / English documentation.
- [docs/es/00-principles.md](docs/es/00-principles.md) — documentación en español / Spanish documentation.

## Comandos / Commands

- `scripts/Invoke-CheapAudit.ps1` — auditoría + baseline + informe en un comando, con resumen corto / one-command audit + baseline + report with a short summary.
- `scripts/Invoke-Audit.ps1` — auditoría de solo lectura del equipo / read-only machine audit.
- `scripts/Invoke-Baseline.ps1` — captura de línea base del equipo / machine baseline capture.
- `scripts/New-Report.ps1` — informe antes/después / before/after report.

## Licencia / License

MIT. Ver [LICENSE](LICENSE). / See [LICENSE](LICENSE).
