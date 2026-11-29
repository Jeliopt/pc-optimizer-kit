# 02 — Diagnóstico

Cómo leer la salida del audit y del baseline y razonar sobre cuellos de botella.
Vea el flujo y la matriz de decisión de `AGENTS.md`.

## Leer el audit

- `scripts/Invoke-Audit.ps1` produce `audit.json` + `audit.md`: hardware, SO, drivers, discos, batería, inicio, energía, seguridad, periféricos, pantalla.
- Es de solo lectura: nunca cambia la máquina.
- Revise las secciones de "notes" y "limitations" para errores y datos faltantes.

## Leer el baseline

- `scripts/Invoke-Baseline.ps1` produce `baseline.json`: RAM en reposo, procesos, recuento de inicio, temperaturas idle, pantalla, plan de energía.
- RAM idle alta con muchas apps en segundo plano apunta a presión de memoria, no a una CPU rota.
- Compare contra los valores "antes" después de cada cambio; nunca de memoria.

## Razonar cuellos de botella

- Mapee el síntoma a la matriz de decisión de `AGENTS.md`.
- Throttling térmico → refrigeración primero. Throttling de power/PL → PL1/PL2. EDP → undervolt/turbo. VBS/HVCI → FIVR bloqueado.
- Use utilización de CPU vs GPU y los 1% lows para decidir qué componente es el límite.

## Qué NO concluir

- No afirme ganancias de FPS de una única corrida rápida (varianza > 5% = inconcluso).
- No concluya "hay que reinstalar" a partir de una sola métrica.
- No infiera problemas de drivers por una única caída en un benchmark.
- No invente ratings de inicio Low/Medium/High al estilo Task Manager.
- Sin baseline, no hay conclusión: mida siempre antes/después.
