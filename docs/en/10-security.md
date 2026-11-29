# 10 — Security

Security is never traded for performance. This doc lists what must stay
enabled and how the `advanced` module handles risky changes. See the hard
rules in `AGENTS.md` and `docs/design.md` §16.

## What not to disable

- **HVCI** (Memory Integrity) and **VBS** (Virtualization-Based Security).
- **Defender** (including Tamper Protection).
- **Spectre/Meltdown mitigations**.
- **BitLocker** device encryption.
- **Windows Update** (and automatic security updates).

Never disable any of these without explicit, separate consent.

## HVCI / VBS

- With VBS/HVCI active, FIVR (CPU undervolt) is blocked.
- The `advanced` module can disable them only with consent, a restore point and a rollback path.
- The automatic flow never disables them.

## Defender and BitLocker

- Keep Defender on; use exclusions only for measured, trusted game folders if needed.
- Keep BitLocker on; record the recovery key before any major change.

## Updates

- Keep Windows Update on; missing security updates are a bigger risk than a few FPS.
- Update drivers only from official sources (NVIDIA, AMD, Intel, OEM).

## Advanced manual recovery (v1)

- v1 has no boot-time auto-revert. Recovery is manual.
- Recovery steps: Safe Mode / WinRE → delete `ThrottleStop.ini` → cold shutdown → re-enable HVCI.
- If `Checkpoint-Computer` fails, block risky changes unless `-AcceptNoRestorePoint`.
