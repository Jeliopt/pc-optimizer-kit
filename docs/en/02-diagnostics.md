# 02 — Diagnostics

How to read the audit and baseline output and reason about bottlenecks.
See the workflow and decision matrix in `AGENTS.md`.

## Reading the audit

- `scripts/Invoke-Audit.ps1` produces `audit.json` + `audit.md`: hardware, OS, drivers, disks, battery, startup, power, security, peripherals, display.
- It is read-only: it never changes the machine.
- Check the "notes" and "limitations" sections for errors and missing data.

## Reading the baseline

- `scripts/Invoke-Baseline.ps1` produces `baseline.json`: RAM at idle, processes, startup counts, idle temperatures, display, power plan.
- High idle RAM with many background apps points at memory pressure, not a broken CPU.
- Compare against the "before" values after every change; never from memory.

## Bottleneck reasoning

- Map the symptom to the decision matrix in `AGENTS.md`.
- Thermal throttling → cooling first. Power/PL throttling → PL1/PL2. EDP → undervolt/turbo. VBS/HVCI → FIVR blocked.
- Use CPU vs GPU utilization and the 1% lows to decide which component is the limit.

## What NOT to conclude

- Do not claim FPS gains from a single quick run (variance > 5% = inconclusive).
- Do not conclude "reinstall needed" from a single metric.
- Do not infer driver problems from a single benchmark dip.
- Do not invent Task Manager-style Low/Medium/High startup ratings.
- No baseline, no conclusion: always measure before/after.
