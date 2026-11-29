# 00 — Principios

Las prioridades del kit, en orden: **estabilidad > temperatura > rendimiento**.
Toda otra regla deriva de este orden. Lea la especificación (`docs/design.md`)
y `AGENTS.md` antes de actuar.

## Primero la estabilidad

- Una máquina rápida pero inestable es peor que una más lenta y estable.
- Deténgase ante cualquier error WHEA, BSOD, freeze o regresión: revierta de inmediato.
- Nunca cambie estabilidad por unos pocos FPS.

## Temperatura antes que rendimiento

- Mida temperaturas antes y después de cualquier cambio.
- Respete los umbrales térmicos de `AGENTS.md` (aviso y aborto).
- Arregle la refrigeración (limpieza, pasta, ventiladores) antes de tocar clocks o potencia.

## Mida antes y después

- Cada cambio debe medirse: baseline primero, y luego tras cada cambio individual.
- Reporte la mediana y el rango; al menos 3 corridas sintéticas + 2 de juego.
- Más de 5% de varianza entre corridas = inconcluso: no afirme una mejora.

## Un cambio a la vez

- Aplique un único cambio riesgoso, verifíquelo y luego continúe.
- Nunca agrupe varios cambios riesgosos en una sola confirmación.
- Así es posible saber qué cambio causó un problema.

## Rollback

- Siempre snapshot, restore point y una ruta de rollback.
- Registre cada cambio para poder revertirlo por ID (`Invoke-Rollback`).
- Si el rollback no es posible, no aplique el cambio.

## Seguridad

- Nunca desactive HVCI, VBS, Defender, las mitigaciones Spectre/Meltdown, BitLocker ni Windows Update sin consentimiento explícito.
- Solo herramientas oficiales, con URL y SHA256 verificado (`tools/tools.json`).
- No redistribuya binarios de terceros.
