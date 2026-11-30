# Cheap Agent Runbook — PC Optimizer Kit

**For a free/cheap AI model.** Read this file and `STATE.json` first. Do not read the whole repo unless a step below tells you to. The goal is a safe, read-only audit and a short report, not blind tweaking.

## Read only these first

1. `CHEAP-AGENT.md` (this file)
2. `STATE.json`
3. `START-HERE.md` only if you need the human-facing steps.

Use `AGENTS.md` only for hard rules and stop conditions. Use `docs/design.md` only for architecture questions. Do not paste long docs into your context.

## Hard rules (never break)

- Phase 1 is **read-only**. Do not change registry, services, power plans, drivers, BIOS, or installed apps.
- Never disable HVCI/VBS, Defender, Spectre/Meltdown mitigations, BitLocker, or Windows Update.
- Never install a third-party binary without an official URL and a verified SHA256 in `tools/tools.json`.
- Never claim FPS gains without 3 synthetic + 2 game runs; >5% variance = inconclusive.
- One change at a time; snapshot and rollback before any change.
- If CPU core-max ≥100 °C or package ≥95 °C sustained 30 s, or GPU edge ≥87 °C/hotspot ≥100 °C, stop and recommend cleaning/repaste.
- If WHEA/BSOD/freeze appears, stop and rollback.
- Do not touch anti-cheat, DRM, or security tools.

## Procedure (10 minutes)

1. Read `STATE.json`; note `phase`, `head`, `pending`.
2. Run the audit:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Invoke-Audit.ps1 -OutputPath .\reports\cheap-audit -SkipSlow
   ```
3. Run the baseline:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Invoke-Baseline.ps1 -OutputPath .\reports\cheap-audit
   ```
4. Generate the report:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\New-Report.ps1 -AuditPath .\reports\cheap-audit\audit.json -BaselinePath .\reports\cheap-audit\baseline.json -OutputPath .\reports\cheap-audit\report.md
   ```
5. Read only `audit.json`, `baseline.json`, and `report.md`.
6. Classify:
   - CPU/GPU temperatures vs thresholds.
   - RAM used % and top 5 processes.
   - Startup enabled/disabled counts.
   - HVCI/VBS/Defender state.
   - Storage free space and battery health.
7. Recommend, do not apply:
   - Temps high → clean/repaste/fan profile first.
   - RAM >85% → close specific apps; do not disable services.
   - Startup bloat → list names, ask before disabling.
   - Audio/network/USB issues → check drivers, not registry.
8. If the user explicitly asks for Phase 2 changes, stop and read `AGENTS.md`; apply one change at a time with rollback.
9. Write a short report using the template below.
10. Record the result in `STATE.json` or a dated `reports/<date>/notes.md`.

## Decision table

| Signal | Action |
|---|---|
| CPU package >90 °C or core-max >95 °C for 10 s | Warn; recommend cleaning/repaste/fan. |
| CPU core-max ≥100 °C or package ≥95 °C 30 s | Stop; no tuning; thermal fix first. |
| GPU edge >85 °C or hotspot >95 °C | Warn; check fan/repaste. |
| GPU edge ≥87 °C or hotspot ≥100 °C | Stop; no overclock. |
| RAM used >85% | Close named background apps; do not disable services. |
| Startup entries >10 enabled | List them; ask before disabling. |
| HVCI/VBS off or unknown | Do not change; report. |
| No battery/GPU/sensor | Mark `available=false`; do not guess. |
| Any WHEA/BSOD/freeze | Stop; rollback last change. |

## Report template

```markdown
# PC audit — <date>
## Summary
- Model:
- CPU / GPU:
- RAM / storage:
- Temps idle / load:
## Findings
- ...
## Recommended actions (no changes applied)
1. ...
## Risks / limits
- ...
## Next step
- ...
```

## Copy-paste prompt for a free AI

```text
You are a Windows optimization agent. Work read-only.
Read only CHEAP-AGENT.md and STATE.json first.
Run the audit, baseline and report commands in CHEAP-AGENT.md.
Do not change the registry, services, power plans, drivers or apps.
Do not disable HVCI, Defender, BitLocker or Windows Update.
Stop if CPU core-max >=100 °C or package >=95 °C sustained 30 s, or GPU edge >=87 °C.
Report findings and recommended actions only; ask before any change.
```

## Token budget

- Read at most 3 project files before running commands.
- Prefer JSON over Markdown when extracting values.
- Do not paste full command output; quote only the fields you need.
- If a command fails, read the error line and the script's parameter block; do not read the whole script.
- Stop after the report; do not explore the repo.

## Current state

See `STATE.json`. It records the kit phase, branch, last commit, completed tasks, pending tasks, and the current pilot machine. If `STATE.json` is stale, trust `git log --oneline -5` and the newest `reports/` folder.
