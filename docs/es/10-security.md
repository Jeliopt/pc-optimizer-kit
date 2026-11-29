# 10 — Seguridad

La seguridad nunca se sacrifica por rendimiento. Este documento enumera qué debe
permanecer activo y cómo maneja los cambios riesgosos el módulo `advanced`. Vea
las reglas duras de `AGENTS.md` y `docs/design.md` §16.

## Qué no desactivar

- **HVCI** (Memory Integrity) y **VBS** (Virtualization-Based Security).
- **Defender** (incluida la Protección contra manipulación).
- **Mitigaciones Spectre/Meltdown**.
- **BitLocker** (cifrado de dispositivo).
- **Windows Update** (y las actualizaciones de seguridad automáticas).

Nunca desactive nada de esto sin consentimiento explícito y separado.

## HVCI / VBS

- Con VBS/HVCI activo, FIVR (undervolt de CPU) está bloqueado.
- El módulo `advanced` solo puede desactivarlos con consentimiento, restore point y ruta de rollback.
- El flujo automático nunca los desactiva.

## Defender y BitLocker

- Mantenga Defender activo; use exclusiones solo para carpetas de juego medidas y de confianza si hace falta.
- Mantenga BitLocker activo; anote la clave de recuperación antes de cualquier cambio mayor.

## Actualizaciones

- Mantenga Windows Update activo; perderse actualizaciones de seguridad es un riesgo mayor que unos pocos FPS.
- Actualice drivers solo desde fuentes oficiales (NVIDIA, AMD, Intel, OEM).

## Recuperación manual de advanced (v1)

- En v1 no hay auto-revert en el arranque. La recuperación es manual.
- Pasos: Safe Mode / WinRE → borrar `ThrottleStop.ini` → apagado en frío → reactivar HVCI.
- Si `Checkpoint-Computer` falla, bloquee los cambios riesgosos salvo `-AcceptNoRestorePoint`.
