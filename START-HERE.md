# START HERE — PC Optimizer Kit

Empieza aquí. / Start here.

> **Phase 1 is read-only.** This guide takes about 10 minutes and does not
> change your machine. It only reads the current state and writes reports.
>
> **La Fase 1 es de solo lectura.** Esta guía tarda unos 10 minutos y no cambia
> tu equipo. Solo lee el estado actual y genera informes.

## The 10-minute path (read-only)

1. **Audit** — run `scripts/Invoke-Audit.ps1` to collect hardware, OS, drivers, disks, battery, startup, power, security, peripherals and display.
2. **Baseline** — run `scripts/Invoke-Baseline.ps1` to capture idle RAM, running processes, startup counts, idle temperatures, display and power plan.
3. **Report** — run `scripts/New-Report.ps1 -AuditPath <audit.json> -BaselinePath <baseline.json>` to generate a before/after report.

No change is applied during Phase 1. The kit only reads the machine and writes
docs and reports.

## What you get

- `reports/<timestamp>/audit.json` and `audit.md`
- `reports/<timestamp>/baseline.json` and `baseline.md`
- `reports/<timestamp>/report.md`

## Next

Read `docs/en/00-principles.md` (or `docs/es/00-principles.md`) and `AGENTS.md`
before doing anything that changes the machine.
