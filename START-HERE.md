# START HERE - PC Optimizer Kit

Start here. / Empieza aqui.

> **Phase 1 is read-only.** This guide takes about 10 minutes and does not
> change your machine. It only reads the current state and writes reports.
>
> **La Fase 1 es de solo lectura.** Esta guia tarda unos 10 minutos y no cambia
> tu equipo. Solo lee el estado actual y genera informes.

## One command (recommended)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Invoke-CheapAudit.ps1
```

This runs audit -> baseline -> report and prints a compact summary (~30 lines).
Use it if you are a free/cheap AI or you just want the short version.
Details are written to `reports/cheap-audit/`.

## The 10-minute path (read-only)

1. **Audit** - run `scripts/Invoke-Audit.ps1` to collect hardware, OS, drivers, disks, battery, startup, power, security, peripherals and display.
2. **Baseline** - run `scripts/Invoke-Baseline.ps1` to capture RAM, running processes, startup counts, temperatures, display and power plan.
3. **Report** - run `scripts/New-Report.ps1 -AuditPath <audit.json> -BaselinePath <baseline.json>` to generate a report.

No change is applied during Phase 1. The kit only reads the machine and writes
docs and reports.

## What you get

- `reports/<timestamp>/audit.json` and `audit.md`
- `reports/<timestamp>/baseline.json` and `baseline.md`
- `reports/<timestamp>/report.md`

## Next

Read `CHEAP-AGENT.md` and `STATE.json` if you are an AI agent.
Read `docs/en/00-principles.md` (or `docs/es/00-principles.md`) and `AGENTS.md`
before doing anything that changes the machine.
