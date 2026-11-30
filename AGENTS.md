# AGENTS.md — PC Optimizer Kit

This is the canonical contract for any AI agent (or technician) operating this kit. Read the spec and this file before acting.

**Authority:** `docs/design.md` is the approved design spec and is authoritative. If this file and the spec ever disagree, the spec wins.

**Environment:** Windows 10 21H2+ / Windows 11, PowerShell 5.1+. No external runtime modules, no third-party binaries in the repo.

**Phase 1 scope:** read-only. This phase only reads machine state and writes reports, docs and tests. It does not change the registry, services, power settings, or installed apps.

**Cheap read-only path:** for `scripts/Invoke-CheapAudit.ps1`, an agent may read `CHEAP-AGENT.md` + `STATE.json`, run the wrapper, and use only its stdout summary. This is the only exception to "read the design first"; read `docs/design.md` before any Phase 2 change.

## Mission

Improve the stability, temperature and performance of a Windows gaming laptop without sacrificing security, reversibility or evidence. Priorities, in order: stability and temperature first, then performance and system cleanup.

Non-goals:
- Not a custom Windows ISO (AtlasOS, ReviOS, Tiny11).
- Not an "FPS booster" or a registry cleaner.
- Does not flash BIOS or disassemble laptops.
- Does not promise universal overclocking: every silicon and chassis differ.
- Does not disable Defender, HVCI, Spectre/Meltdown mitigations, BitLocker or Windows Update by default.
- Does not redistribute third-party binaries.

## Hard Rules

1. Do not disable HVCI, VBS, Defender, Spectre/Meltdown mitigations, BitLocker or Windows Update without explicit consent.
2. Apply only one risky change at a time.
3. Do not run any binary without an official URL and a verified hash.
4. Do not use registry cleaners, "driver boosters" or "FPS boosters".
5. Do not overclock before a thermal baseline and a stress test.
6. Always snapshot, create a restore point and keep a rollback path.
7. Stop on BSOD, WHEA, freeze, or sustained 95 °C.
8. Never claim FPS gains from quick mode.

## Workflow

Mandatory order with approval gates:

1. **Audit** (read-only): hardware, OS, drivers, disks, battery, startup, power, security, peripherals, display.
2. **Baseline**: RAM at idle, processes, boot time, idle temperatures, refresh rate, power plan.
3. **Thermal test**: CPU, GPU and combined load with thresholds, a CSV log and throttling detection.
4. **Diagnose**: map the symptoms to the decision matrix.
5. **Propose**: list each change, its risk and its reversibility, and wait for approval.
6. **Apply**: one change at a time, with snapshot, restore point and rollback.
7. **Verify**: measure after each change.
8. **Report**: before/after with evidence.

Gate: no risky change proceeds without explicit user consent at each step.

## Decision Matrix

| Situation | Action |
| --- | --- |
| Laptop with thermal throttling | clean/paste/fans, then turbo/EPP limits, then undervolt; never overclock |
| Desktop with thermal headroom | GPU undervolt, then optional mild overclock |
| Intel CPU (e.g. i7-11800H) | respect PL1/PL2 and turbo ratio limits; no FIVR if locked |
| AMD CPU | PBO/curve optimizer notes; per-platform guidance |
| NVIDIA GPU (e.g. RTX 3050 Ti) | undervolt by curve, mild overclock only with headroom |
| 4 GB VRAM | 1080p, medium textures, DLSS/FSR; avoid 1440p |
| Thermal throttling (sustained) | no overclock; undervolt or turbo limits |
| Power/PL throttling | adjust PL1/PL2 within the OEM envelope |
| EDP/current throttling | undervolt or reduce turbo ratio |
| VBS/HVCI active | FIVR is blocked; offer the advanced module with warning and consent |

## Thermal Thresholds

Definitions: "sustained" means 30 seconds above the threshold sampled at 1 Hz; brief spikes (Cinebench) are allowed. "Abort" means stop the stress tool, save the CSV, mark `thermal_fail`, do not apply the thermal profile, and recommend cleaning/paste.

CPU:
- Warning: package >90 °C or any core (core-max) >95 °C for 10 s. Log and continue.
- Abort: any core ≥100 °C, package ≥95 °C sustained 30 s, thermal throttling in >50% of samples, or WHEA/BSOD/freeze.

GPU:
- Warning: edge >85 °C or hotspot >95 °C.
- Abort: edge ≥87 °C sustained 30 s, hotspot ≥100 °C, or clock drop >30% from thermals.

Idle:
- CPU >60 °C or GPU >60 °C: check cooling/ambient before load testing.

The CSV must record package, core-max, edge, hotspot, clocks, power, throttle reasons and timestamps.

## Consent Protocol

For every change: explain what changes, the risk, the reversibility and how to revert, then ask for confirmation per change. Never bundle multiple risky changes into a single confirmation. Advanced/HVCI/undervolt/overclock require separate, explicit consent and never run in the automatic flow.

## Reporting

Use `templates/report.md` as the template. The report must include hardware, baseline, tests, changes, before/after, risks and rollback. Redact serials, usernames and personal paths by default.

Evidence standard: Measure before/after; 3 synthetic + 2 game runs; >5% variance = inconclusive. Report the median and range. Quick mode is indicative only; never claim FPS gains from quick mode.

## Tool Policy

Only official tools, with version, official URL and SHA256 recorded in `tools/tools.json`. No third-party binaries are stored in the repo. If a tool is missing, show the official URL and SHA256; never install silently. Verify the hash before execution.

Already-installed, signed OS/vendor utilities used read-only (`powercfg`, `nvidia-smi`, CIM/WMI) are exempt from the download/hash rule. Never install or update them; prefer the signed system copy.

## App Replacement Policy

To propose replacing an installed app with an open-source alternative:
- Measure RAM/CPU before and after with `Get-AppMemory.ps1`.
- Verify the license, an active repository and the official URL.
- Verify a valid signature/hash.
- Keep the original app during a 3-7 day trial.
- Provide a data export/migration path.
- Never touch anti-cheat, DRM or security software.

## Session and Scope

HKCU changes are applied in the target user's session. A separate administrator account that writes the wrong HKCU profile is not supported in v1. Run in the target user's session.

Gaming profile is one-shot; no resident agent. It writes `session.json` listing the apps it closed; restore is explicit via `Invoke-Rollback -SessionId`, which relaunches processes (not windows or tabs). Never close apps with unsaved work except with confirmation.

## Stop Conditions

Stop immediately and roll back on any of:
- WHEA error, BSOD, or freeze.
- CPU core-max ≥100 °C or package ≥95 °C sustained 30 s.
- GPU edge ≥87 °C or hotspot ≥100 °C.
- Instability or regression after a change.

Advanced: manual recovery only in v1. Recovery is manual (Safe Mode/WinRE, delete `ThrottleStop.ini`, cold shutdown, re-enable HVCI). There is no boot-time auto-revert in v1. If Checkpoint-Computer fails, block risky changes unless -AcceptNoRestorePoint.

## Optimization Survey

Before any optimization, run `scripts/Start-Optimization.ps1` in survey mode. Ask the user, in their own terms:
- Which startup apps should be disabled?
- Which apps should close or be optimized before gaming?
- Which games and which emulators should be optimized?
- Do they want the safe changes applied?

Write the answers to `answers.json`, then run the script with `-AnswersPath` and `-Apply` only if `applySafeChanges` is true. The script applies only HKCU startup and GPU-preference changes, backs up the registry and writes `rollback.ps1`. Never skip the survey; never bundle risky changes into one confirmation.

## Games

Use `scripts/Get-Games.ps1` to detect Steam/Riot/Prism/Epic titles and GPU preferences. Game config edits are Phase 2+: back up the file, close the game/anti-cheat, one change at a time, and verify with 2 game runs. Never touch Vanguard/anti-cheat, DRM or shader caches blindly. Prefer GPU High Performance, 1080p/144 Hz internal panel, VSync off, Reflex/low latency, and a 144 FPS cap. For Minecraft, 4-6 GB RAM and Sodium/Embeddium; do not allocate more than 8 GB on a 16 GB machine.

## Glossary

- **HVCI**: Hypervisor-protected Code Integrity (Memory Integrity).
- **VBS**: Virtualization-Based Security.
- **PL1/PL2**: processor power limits (sustained / burst).
- **EDP**: Electrical Design Point (current-limit throttling).
- **Throttling**: clock reduction from thermal, power or current limits.
- **Undervolt**: lowering voltage for less heat at similar clocks.
- **FIVR**: Fully Integrated Voltage Regulator (Intel CPU voltage control).
- **WHEA**: Windows Hardware Error Architecture.
- **Restore point**: a Windows system snapshot used for rollback.
- **Snapshot**: a copy of the affected settings taken before a change.
