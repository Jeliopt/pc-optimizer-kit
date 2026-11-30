# Cheap Agent Runbook — PC Optimizer Kit

**For a free/cheap AI model.** Read this file and `STATE.json` first. Do not read the whole repo. The goal is a safe, read-only snapshot and a short report, not blind tweaking.

## Read only these first

1. `CHEAP-AGENT.md` (this file)
2. `STATE.json`

`AGENTS.md` holds the hard rules. The read-only cheap path below is an explicit exception to its "read the design first" rule; read `docs/design.md` only before any Phase 2 change.

## Hard rules (never break)

- Phase 1 is **read-only**. Do not change registry, services, power plans, drivers, BIOS, or installed apps.
- Never disable HVCI/VBS, Defender, Spectre/Meltdown mitigations, BitLocker, or Windows Update.
- Never install a third-party binary without an official URL and a verified SHA256 in `tools/tools.json`.
- Do not touch anti-cheat, DRM, or security tools.
- This package ships Phase 1 only. Phase 2 (profiles/rollback) and Phase 3 (thermal/stress) are **not implemented**; stop and hand off if asked for them.
- If WHEA/BSOD/freeze appears, stop and report.

## Procedure (survey first, then one command)

0. **Always survey first.** Run:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Start-Optimization.ps1
   ```
   Read `survey.json`, ask the user which startup apps to disable, which apps to close/optimize, which games and emulators to optimize, and whether to apply safe changes. Write `answers.json`, then apply only if they said yes:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Start-Optimization.ps1 -AnswersPath .\reports\optimization\answers.json -Apply
   ```
   This applies only HKCU startup/GPU changes and writes `rollback.ps1`.
1. Read `STATE.json`; note `phase`, `head`, `pending`.
2. Run the cheap wrapper:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Invoke-CheapAudit.ps1
   ```
3. Read **only the ~30-line stdout summary**. Do not open `audit.json`, `baseline.json`, or `report.md` unless the summary is missing a field you need.
4. Classify the snapshot:
   - CPU/GPU temperatures, with their source.
   - RAM used % and top 5 processes.
   - Startup counts and enabled names.
   - HVCI/VBS/Defender state.
   - Storage free space and battery charge/status.
5. Recommend, do not apply:
   - Temps high for a laptop snapshot → clean/repaste/fan profile first.
   - RAM >85% → close specific apps; do not disable services.
   - Startup bloat → list names; ask before disabling.
   - Audio/network/USB issues → check drivers, not registry.
5b. If the user asks about games, run `scripts/Get-Games.ps1` and read `reports/games/games.md`. Do not edit game configs; point to `docs/en/13-games.md` / `docs/es/13-games.md`.
6. Write a short report using the template below.
7. If details are needed, read only the specific JSON fields; never paste whole files. If a command fails, report the error and stop; do not debug the kit.

### What Phase 1 actually measures

- RAM, processes, startup, security, storage, battery, display, power plan and **point-in-time temperatures**.
- It does **not** run a thermal stress test. The 10 s / 30 s sustained thresholds apply only to Phase 3, which is not in this package.
- A CPU reading may come from the ACPI thermal zone, not a per-core sensor; the summary prints the source.

## Decision table

| Snapshot signal | Action |
|---|---|
| CPU package >90 °C or core-max >95 °C | Warn; recommend cleaning/repaste/fan. Snapshot only. |
| CPU core-max ≥100 °C or package ≥95 °C | Stop; no tuning; thermal fix first. |
| GPU edge >85 °C or hotspot >95 °C | Warn; check fan/repaste. |
| GPU edge ≥87 °C or hotspot ≥100 °C | Stop; no overclock. |
| RAM used >85% | Close named background apps; do not disable services. |
| Startup entries >10 enabled | List them; ask before disabling. |
| HVCI/VBS off or unknown | Do not change; report. |
| No battery/GPU/sensor | Say `unavailable`; do not guess. |
| Any WHEA/BSOD/freeze | Stop; report. |

## Report template

```markdown
# PC audit — <date>
## Summary
- Model:
- CPU / GPU:
- RAM / storage:
- Temps (snapshot + source):
## Findings
- ...
## Recommended actions (no changes applied)
1. ...
## Risks / limits
- ...
## Next step
- Phase 2/3 are not implemented in this package.
```

## Copy-paste prompt for a free AI

```text
You are a Windows optimization agent. Work read-only except for the safe changes the user explicitly selects.
Read only CHEAP-AGENT.md and STATE.json first.
Before optimizing, run: powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Start-Optimization.ps1
Ask the user which startup apps to disable, which apps to close/optimize, which games and emulators to optimize, and whether to apply safe changes.
Write answers.json, then apply only if they said yes:
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Start-Optimization.ps1 -AnswersPath .\reports\optimization\answers.json -Apply
Then run: powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Invoke-CheapAudit.ps1
Read only its ~30-line stdout summary.
Do not change the registry, services, power plans, drivers or apps beyond the safe startup/GPU changes the user approved.
Do not disable HVCI, Defender, BitLocker or Windows Update.
Do not run a thermal stress test; Phase 3 is not implemented.
Report findings and recommended actions only; ask before any other change.
Stop if CPU core-max >=100 °C or package >=95 °C, or GPU edge >=87 °C.
```

## Token budget

- Read at most 2 project files before running the wrapper.
- Use the stdout summary; do not open full JSON/Markdown unless a field is missing.
- Do not paste full command output; quote only the fields you need.
- If a command fails, report the error and stop; do not read the whole script.
- Stop after the report; do not explore the repo.

## Current state

See `STATE.json`. If it is stale, trust `git log --oneline -3` and the newest `reports/` folder. The APB/Spotifast/ThrottleStop notes in `STATE.json` are **local pilot context**, not kit functionality.
