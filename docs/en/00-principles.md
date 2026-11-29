# 00 — Principles

The kit's priorities, in order: **stability > temperature > performance**.
Every other rule follows from this order. Read the spec (`docs/design.md`) and
`AGENTS.md` before acting.

## Stability first

- A fast but unstable machine is worse than a slower, stable one.
- Stop on any WHEA error, BSOD, freeze or regression: roll back immediately.
- Never trade stability for a few FPS.

## Temperature before performance

- Measure temperatures before and after any change.
- Respect the thermal thresholds in `AGENTS.md` (warning and abort).
- Fix cooling (cleaning, paste, fans) before touching clocks or power.

## Measure before and after

- Every change must be measured: baseline first, then after each single change.
- Report the median and the range; at least 3 synthetic + 2 game runs.
- More than 5% variance between runs = inconclusive: do not claim an improvement.

## One change at a time

- Apply a single risky change, verify it, then move on.
- Never bundle several risky changes into one confirmation.
- This is what makes it possible to know which change caused a problem.

## Rollback

- Always snapshot, create a restore point and keep a rollback path.
- Record every change so it can be reverted by ID (`Invoke-Rollback`).
- If rollback is not possible, do not apply the change.

## Security

- Never disable HVCI, VBS, Defender, Spectre/Meltdown mitigations, BitLocker or Windows Update without explicit consent.
- Only official tools, with URL and verified SHA256 (`tools/tools.json`).
- Do not redistribute third-party binaries.
