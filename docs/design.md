# PC Optimizer Kit — Diseño

**Fecha:** 2026-11-29
**Estado:** aprobado el 2026-11-29; listo para plan de implementación
**Origen:** análisis de APBOptimizer y de la MSI Sword 15 A11UD del usuario.

## 1. Intención y por qué

Crear un kit portable, bilingüe (ES/EN) y versionado en Git que permita a otra IA —o a un técnico— auditar una laptop gaming con Windows, medir su estabilidad y temperaturas, aplicar optimizaciones seguras y reversibles, y entregar un informe antes/después.

La prioridad es explícita: **primero estabilidad y temperatura; después rendimiento y limpieza del sistema**. El kit no es un "optimizador" de un clic ni una imagen modificada de Windows. Es un playbook ejecutable con reglas duras, scripts, perfiles y evidencia.

El caso que lo origina: una MSI Sword 15 A11UD con i7-11800H, RTX 3050 Ti de 60 W, 16 GB, SSD y panel de 144 Hz, con la RAM al 88% antes de abrir un juego y sin datos térmicos bajo carga. El kit debe generalizar ese diagnóstico a otras laptops gaming.

## 2. Objetivos

- **Auditoría read-only** en un comando: hardware, OS, drivers, discos, batería, inicio, energía, seguridad, periféricos y pantalla.
- **Baseline medible**: RAM en reposo, procesos, tiempo de arranque, temperaturas idle, refresco, plan de energía.
- **Protocolo térmico**: test de CPU, GPU y carga combinada con umbrales, registro CSV y detección de throttling.
- **Perfiles seguros aplicables** con `-WhatIf`, snapshot, restore point y rollback.
- **Guía térmica priorizada**: limpieza, pasta, ventiladores, turbo/EPP, undervolt de GPU y, opcionalmente, undervolt de CPU.
- **Módulos secundarios**: drivers/limpieza, almacenamiento/batería, red/latencia, periféricos, informes antes/después.
- **`AGENTS.md`** que otra IA pueda leer y seguir sin contexto previo.
- **Bilingüe**: documentación ES/EN; salida de scripts seleccionable.
- **Repositorio Git** con tests, CI y releases.
- **Cero binarios de terceros** en el repo: solo enlaces oficiales, versiones y SHA256.

## 3. No objetivos

- No es una ISO personalizada de Windows (AtlasOS, ReviOS, Tiny11).
- No es un "FPS booster" ni un limpiador de registro.
- No flashea BIOS ni desarma laptops.
- No promete overclock universal: cada silicio y cada chasis son distintos.
- No desactiva Defender, HVCI, mitigaciones Spectre/Meltdown, BitLocker ni Windows Update por defecto.
- No soporta Windows 7/8. Target: Windows 10 21H2+ y Windows 11.
- No redistribuye OCCT, Cinebench, HWiNFO, Afterburner, ThrottleStop ni otros binarios.

## 4. Anti-objetivos

- Un kit que rompa Windows Update o la seguridad para ganar 2 FPS.
- Un kit que aplique 20 cambios a la vez y no sepa cuál causó el problema.
- Un kit que declare mejoras sin medición reproducible.
- Un kit que bloquee el arranque por un undervolt inestable.
- Un kit que dependa de un modelo exacto de laptop.

## 5. Restricciones y supuestos

- Windows 10/11, PowerShell 5.1+ (compatible con 7).
- Algunas acciones requieren administrador; los scripts deben detectarlo y explicar por qué.
- Varias herramientas son GUI (Afterburner, FIVR de ThrottleStop, Cinebench, OCCT). No se promete automatización total: se entrega protocolo, monitoreo y comandos cuando existan.
- El hardware varía: TGP, límites PL1/PL2, BIOS bloqueado, curva de ventiladores, MUX, VRR.
- Puede no haber internet: el kit debe funcionar offline si las herramientas ya están descargadas.
- Privacidad: los informes no incluyen seriales, usuario ni rutas personales por defecto.
- El repo se crea localmente; no se publica en GitHub sin pedido explícito.
- Licencia MIT para el código y la documentación propia.

## 6. Enfoques considerados

### A. Solo auditoría e informe
Scripts read-only, informe y recomendaciones. Riesgo mínimo, pero el humano aplica todo y la barrera de entrada sigue alta.

### B. Auditoría + perfiles seguros + rollback (elegido)
Incluye A, suma perfiles declarativos y aplicación con confirmación, snapshot, restore point y rollback. Es el equilibrio entre utilidad y seguridad. Lo térmico se guía; lo automatizable se automatiza.

### C. B + undervolt/overclock automático
Incluye automatización de curvas de GPU y FIVR, y desactivación de HVCI cuando haga falta. Es potente pero frágil, dependiente del modelo y con riesgo de inestabilidad. **No se adopta como default**; se incluye como módulo `advanced` bloqueado por consentimiento explícito, porque el usuario pidió la opción de undervolt de CPU y desactivar HVCI si es necesario.

## 7. Arquitectura

```text
pc-optimizer-kit/
  AGENTS.md                  # contrato canónico para la IA (inglés)
  AGENTS.es.md               # traducción al español
  README.md                  # entrada bilingüe
  START-HERE.md              # guía humana en 10 minutos
  CHANGELOG.md
  LICENSE
  .gitignore
  docs/
    en/
      00-principles.md
      01-hardware.md
      02-diagnostics.md
      03-thermal-testing.md
      04-cpu-tuning.md
      05-gpu-tuning.md
      06-windows.md
      07-drivers.md
      08-peripherals.md
      09-storage-battery-network.md
      10-security.md
      11-references.md
      12-apps.md
    es/
      (mismos archivos, traducidos)
  scripts/
    Invoke-Audit.ps1
    Invoke-Baseline.ps1
    Invoke-ThermalTest.ps1
    Invoke-Optimize.ps1
    Invoke-Rollback.ps1
    New-Report.ps1
    Get-Peripherals.ps1
    Get-Temperatures.ps1
    Get-StorageBattery.ps1
    Get-NetworkLatency.ps1
    Get-AppMemory.ps1
    Show-AppAlternatives.ps1
    lib/
      Common.ps1
      Hardware.ps1
      Registry.ps1
      Profiling.ps1
      Reporting.ps1
  apps/
    catalog.json              # alternativas open source, licencia, RAM, caveats
    README.md
  profiles/
    safe.json
    gaming.json
    thermal.json
    advanced.json
  tools/
    tools.json               # nombre, versión, URL oficial, SHA256, licencia
    README.md
  templates/
    report.md
    questionnaire.md
  tests/
    *.Tests.ps1
  reports/
    .gitkeep
```

### Flujo de datos

1. `Invoke-Audit.ps1` → `reports/<timestamp>/audit.json` + `audit.md`.
2. `Invoke-Baseline.ps1` → `baseline.json` (RAM, procesos, inicio, temps idle, pantalla, energía).
3. `Invoke-ThermalTest.ps1` → `thermal.csv` + `thermal.json` (CPU/GPU/carga combinada, clocks, power, throttling, WHEA).
4. `Invoke-Optimize.ps1 -Profile safe -WhatIf` → muestra el diff; sin `-WhatIf` aplica, guarda `changes.json`, exports `.reg` y restore point si hay admin.
5. `Invoke-Rollback.ps1` → revierte el último cambio o uno por ID.
6. `New-Report.ps1` → `report.md` (y HTML opcional) con antes/después.

## 8. Contrato de `AGENTS.md`

Debe permitir que otra IA actúe sin contexto previo. Secciones mínimas:

- **Misión**: mejorar estabilidad, temperaturas y rendimiento sin sacrificar seguridad.
- **Reglas duras**:
  - No desactivar HVCI, VBS, Defender, mitigaciones, BitLocker ni updates sin consentimiento explícito y registro.
  - No aplicar más de un cambio riesgoso por vez.
  - No ejecutar binarios sin URL oficial y hash verificado.
  - No usar limpiadores de registro, "driver boosters" ni "FPS boosters".
  - No hacer overclock antes de un baseline térmico y un test de estrés.
  - Siempre snapshot, restore point y rollback.
  - Detenerse ante BSOD, WHEA, freeze o 95 °C sostenidos.
- **Flujo obligatorio**: auditoría → baseline → test térmico → diagnóstico → propuesta → aprobación → aplicar → verificar → informe.
- **Árbol de decisión**:
  - Laptop con throttling térmico → limpieza/pasta/ventiladores → turbo/EPP → undervolt → nunca OC.
  - Laptop con headroom → undervolt de GPU → OC leve opcional.
  - CPU bloqueada → turbo limits; no FIVR.
  - VBS activo → FIVR bloqueado; ofrecer módulo avanzado con advertencia.
  - 4 GB VRAM → 1080p, texturas medias, DLSS/FSR.
- **Protocolo de consentimiento**: explicar qué cambia, riesgo, reversibilidad y cómo revertir; pedir confirmación por cambio.
- **Plantilla de informe** y **glosario**.
- **Política de herramientas**: solo oficial, hash, sin binarios en el repo.
- **Privacidad**: redactar seriales/usuarios por defecto.

## 9. Perfiles

### `safe`
Cambios reversibles y de bajo riesgo:
- Game Mode ON, Game DVR OFF.
- Auditoría de inicio con selección opt-in.
- Plan de energía y overlay de rendimiento.
- Efectos visuales, aceleración del mouse, repetición de teclado.
- USB selective suspend off (si el usuario lo aprueba).
- Limpieza de temporales y auditoría de almacenamiento.
- No toca drivers ni servicios críticos.

### `gaming`
`safe` +:
- Cerrar apps de fondo seleccionadas (Brave, Discord, Spotify, Medal, etc.), solo con confirmación y nunca con `-Force` sobre apps con trabajo sin guardar.
- Preferencia de GPU por juego.
- Verificación de 144 Hz y VRR.
- Fullscreen optimizations por ejecutable (opt-in).
- Guía de NVIDIA Reflex / low latency.
- `gaming` es **one-shot**: no hay agente residente ni watcher. Escribe `session.json` con las apps cerradas; la restauración es explícita con `Invoke-Rollback -SessionId` y relanza procesos, no ventanas ni pestañas.

### `thermal`
- Verificación de perfil de ventiladores y Cooler Boost.
- Turbo Ratio Limits y Speed Shift EPP vía ThrottleStop si está disponible.
- Alternativa sin ThrottleStop: `powercfg` boost mode.
- Guía de undervolt de GPU con Afterburner.
- No desactiva HVCI.

### `advanced`
Bloqueado por `-IUnderstandTheRisk`:
- Undervolt de CPU vía ThrottleStop/FIVR.
- Desactivación de HVCI/VBS si el usuario lo confirma.
- Overclock de GPU con curva y test de estabilidad.
- Nunca se aplica en el flujo automático; requiere intervención humana y backup.
- **v1: recuperación manual documentada** (Safe Mode/WinRE, borrar `ThrottleStop.ini`, apagado frío, reactivar HVCI). No hay auto-revert en boot; si se pide, es una fase posterior.
- Si `Checkpoint-Computer` falla, los cambios riesgosos se bloquean salvo `-AcceptNoRestorePoint` explícito.

## 10. Protocolo térmico

### Duraciones
- **Quick (10-15 min)**: idle 2, CPU 5, GPU 5, juego 5.
- **Standard (30 min)**: idle 3, CPU 10, GPU 10, juego 10.
- **Deep (60 min)**: idle 5, CPU 20, GPU 20, juego 20.

### Métricas
- CPU: temperatura por core/package, clock efectivo, power, PL1/PL2, throttle reasons.
- GPU: temperatura, hotspot si está disponible, clock, power, VRAM, utilización.
- Sistema: WHEA, BSOD, fan RPM, temperatura ambiente si se conoce.
- Juego: FPS promedio, 1% lows, frametime, GPU/CPU bottleneck.

### Umbrales y aborto
Definiciones:
- **Sostenido** = 30 segundos por encima del umbral, muestreado a 1 Hz. Se permiten picos breves (Cinebench suele tocar 95 °C al inicio).
- **Abortar** = detener la herramienta de estrés, guardar el CSV, marcar `thermal_fail`, no aplicar el perfil térmico y recomendar limpieza/pasta.

CPU:
- **Aviso**: package > 90 °C o cualquier core > 95 °C durante 10 s. Registrar y continuar.
- **Aborto**: cualquier core ≥ 100 °C, package ≥ 95 °C sostenido 30 s, throttling térmico en > 50% de las muestras, o WHEA/BSOD/freeze.

GPU:
- **Aviso**: edge > 85 °C u hotspot > 95 °C.
- **Aborto**: edge ≥ 87 °C sostenido 30 s, hotspot ≥ 100 °C, o caída de clocks > 30% por térmica.

Idle:
- CPU > 60 °C o GPU > 60 °C: revisar refrigeración/ambiente antes de testear carga.

Otras reglas:
- Throttling térmico sostenido: no overclock; undervolt/turbo limits.
- WHEA/BSOD/freeze: rollback inmediato y no volver a aplicar el cambio.
- El CSV debe guardar package, core-max, edge, hotspot, clocks, power, throttle reasons y timestamps para poder auditar el aborto.

### Herramientas
- HWiNFO64 (CSV/sensores), OCCT, y-cruncher, Cinebench 2024/R23, FurMark/3DMark, CapFrameX/PresentMon, LatencyMon, nvidia-smi, ThrottleStop.
- Si falta una herramienta, el kit muestra URL oficial y SHA256; no la instala en silencio.

## 11. CPU y GPU

### CPU
- i7-11800H: 8C/16T, 45 W, hasta 4,6 GHz. Referencia MSI Sword 15: ~1.512 single / 11.132 multi en Cinebench R23 enchufada.
- Tipos de throttling: térmico, PL1/PL2, EDP/current, VRM/adaptador.
- Orden: limpieza/pasta → ventiladores → turbo limits/EPP → undervolt si el BIOS lo permite.
- VBS/HVCI bloquea FIVR; el módulo avanzado lo advierte y pide confirmación.

### GPU
- RTX 3050 Ti Laptop, 60 W, 4 GB GDDR6, GA107. Fuente de 150 W: carga combinada ajustada.
- Orden: limpieza/pasta → undervolt por curva → OC leve de core/memory solo con headroom.
- 4 GB VRAM: 1080p, texturas medias, DLSS/FSR; evitar 1440p.
- Afterburner: curva estable, test con FurMark/OCCT y juego; +50 MHz por paso, no +250 de golpe.

## 12. Drivers y sistema

- Solo drivers oficiales: NVIDIA Game Ready/Studio, AMD Adrenalin, Intel DSA, chipset y Wi-Fi del OEM.
- DDU para limpieza de GPU; NVCleanstall para instalación mínima; no drivers moddeados.
- Auditoría de versiones/fechas; actualizar solo si hay problema o versión muy vieja.
- Windows: WinUtil/Optimizer/Sophia como referencia, no como ejecución ciega.
- No AtlasOS/ReviOS por defecto.
- Inicio: auditar impacto; deshabilitar con consentimiento.
- Servicios: no deshabilitar a ciegas; solo los que documentadamente no afectan.

## 13. Periféricos

- Detectar HID y software del fabricante.
- Mouse: polling rate (1000 Hz si es estable), DPI, aceleración off, raw input, lift-off.
- Teclado: polling, repetición, filtros/sticky keys off, N-key rollover.
- USB: puertos directos, evitar hubs, selective suspend off si hay drops.
- Wireless: 2.4 GHz cerca del equipo; evitar Bluetooth para competitivo.
- Pantalla: 144 Hz, VRR, modo fullscreen, Reflex.
- Herramientas: MouseTester, USB Device Tree Viewer, software del fabricante.
- En el equipo actual: Corsair Slipstream, "Gaming KB", receptor 2.4G; modelos exactos a detectar/preguntar.

## 14. Almacenamiento, batería y red

- SSD: SMART, salud, espacio libre, TRIM, pagefile; no desfragmentar SSD.
- Batería: `powercfg /batteryreport`, desgaste, ciclos, plan DC.
- Red: Ethernet vs Wi-Fi, driver, bufferbloat, LatencyMon; no tweaks TCP placebo.
- DNS: solo si hay evidencia de latencia; no por defecto.

## 15. Informes

- `report.md`: hardware, baseline, tests, cambios, antes/después, riesgos, rollback.
- `report.html` opcional, sin dependencias externas.
- Tablas de FPS/1% lows y temperaturas; gráficos simples desde CSV.
- Redacción de seriales/usuarios.
- Comparación contra referencias conocidas (Cinebench, Timespy si está disponible).
- **Estándar de evidencia**: mínimo 3 corridas sintéticas y 2 de juego; reportar mediana y rango. Si la varianza entre corridas > 5%, marcar "inconcluso" y no reclamar mejora. El modo Quick es indicativo y no puede afirmar ganancia de FPS.

## 16. Seguridad y privacidad

- Default: no tocar HVCI, VBS, Defender, mitigaciones, BitLocker ni updates.
- `advanced` con HVCI off: advertencia, confirmación separada, restore point, instrucciones de reversión.
- Sin telemetría; todo local.
- Sin binarios de terceros en el repo.
- Hash de herramientas y verificación antes de ejecutar.
- Reportes sin datos personales por defecto.

## 17. Testing y CI

- Pester: esquema JSON, `-WhatIf`, idempotencia, rollback, portabilidad de rutas, ausencia de comandos destructivos.
- PSScriptAnalyzer.
- GitHub Actions `windows-latest`: lint + tests.
- Matriz manual: Windows 10/11, laptop/desktop, NVIDIA/AMD/Intel.
- Los cambios HKCU se aplican **en la sesión del usuario objetivo**. No se soporta en v1 una cuenta de administrador separada que escriba el perfil equivocado.
- La auditoría de inicio es inventario (nombre, publisher, ruta, estado, último arranque) más heurísticas; no se inventan ratings Low/Medium/High de Task Manager. Boot tracing con WPR/xbootmgr queda para una fase posterior.
- Smoke test en una VM antes de recomendar en hardware real.

## 18. Entrega

- Repo Git local en `pc-optimizer-kit/`.
- `main` con commits pequeños; tags `v0.1.0`, etc.
- Release zip generado por CI (opcional).
- `README.md` bilingüe y `START-HERE.md` para humanos.
- `AGENTS.md` canónico en inglés; `AGENTS.es.md` en español.
- **Piloto aprobado** en esta laptop con informe antes/después. Baseline: estado actual post-APB; se documenta qué ya estaba aplicado. Un baseline "stock" requiere revertir APB primero y se trata como un piloto separado.

## 19. Fases

1. **Fase 1**: auditoría, baseline, informe y `AGENTS.md`.
2. **Fase 2**: perfiles `safe`/`gaming` + rollback.
3. **Fase 3**: test térmico + guía CPU/GPU.
4. **Fase 4**: drivers, almacenamiento/batería, red, periféricos.
5. **Fase 5**: módulo `advanced` (HVCI/undervolt/OC) con gates y **recuperación manual**; auto-revert en boot queda para fase 6+.
6. **Fase 6**: bilingüe completo, CI, release, piloto medido si se aprueba.

## 20. Decisiones tomadas

- Enfoque B: auditoría + perfiles seguros + rollback.
- Target: laptops gaming (con notas para desktop).
- Herramientas: enlaces oficiales + SHA256; descarga opcional.
- Undervolt de CPU incluido como módulo avanzado; HVCI desactivable solo con consentimiento explícito.
- Prioridades: térmicas/stress, almacenamiento/batería, informes antes/después, drivers/limpieza, red/latencia. Periféricos como módulo secundario (pedido previo del usuario).
- Bilingüe ES/EN; repo Git local; licencia MIT.
- **Perfiles one-shot**: `gaming` no deja un agente residente; restaurar apps es explícito vía rollback.
- **Umbrales**: aviso a 95 °C core / 90 °C package; aborto a 100 °C core / 95 °C package sostenido 30 s; GPU edge 87 °C / hotspot 100 °C.
- **Evidencia**: 3 corridas sintéticas + 2 de juego, mediana y rango; varianza > 5% = inconcluso.
- **Sesión**: los cambios HKCU se aplican en la sesión del usuario objetivo; no se soporta una cuenta admin separada en v1.
- **Inicio**: inventario + heurísticas; sin ratings falsos de Task Manager ni boot tracing en v1.
- **Advanced**: recuperación manual documentada; sin auto-revert en v1.

## 21. Lo que queda al builder

- Versiones y hashes exactos de cada herramienta al momento del build.
- Formato de gráficos sin dependencias (SVG generado o HTML simple).
- Parser robusto de HWiNFO CSV y alternativas si falta.
- Detección de throttling sin HWiNFO (ThrottleStop log, nvidia-smi, contadores).
- Nivel de automatización de GUI (no prometido; documentar límites).
- Estructura final de tests y CI.
- Redacción bilingüe final.

## 22. Respuestas del humano

- **Piloto**: sí, **kit + piloto medido** en esta laptop.
- **Baseline**: **estado actual post-APB**; se documenta qué ya estaba aplicado.
- **Validación**: **sí** a UAC, reinicios y tests de estrés; el usuario está presente para aprobar cada paso.
- **Recuperación advanced**: **manual aceptada** (Safe Mode/WinRE, borrar `ThrottleStop.ini`, apagado frío, reactivar HVCI).
- **Entrega**: repo Git local por defecto; publicación en GitHub se decide después.

Parámetros que se preguntan en runtime y no cambian la arquitectura: modelos exactos de periféricos, juegos de prueba, duración quick/standard/deep e idioma de la salida.

## 23. Respuestas a la revisión del builder

La revisión independiente planteó ocho preguntas. Estas son las decisiones; las que dependen del humano quedan en §22.

### 23.1 Límites térmicos (decidido)
- CPU: se reporta **package** y **core-max**. Aviso a package > 90 °C o core-max > 95 °C durante 10 s; aborto a core-max ≥ 100 °C o package ≥ 95 °C **sostenido 30 s**.
- GPU: se reporta **edge** y **hotspot** si existe. Aviso a edge > 85 °C u hotspot > 95 °C; aborto a edge ≥ 87 °C sostenido 30 s u hotspot ≥ 100 °C.
- "Sostenido" = 30 s a 1 Hz; los picos breves de Cinebench no abortan.
- Abortar = detener la herramienta, guardar CSV, marcar `thermal_fail`, no aplicar perfil térmico y recomendar limpieza/pasta.
- El CSV guarda package, core-max, edge, hotspot, clocks, power, throttle reasons y timestamps.

### 23.2 Permisos de validación (decidido)
- El kit soporta `-NoReboot` y un token de reanudación; si no se permite reiniciar, se salta el baseline de arranque y el módulo HVCI queda "deferred".
- **Aprobado para el piloto**: UAC, reinicios y tests de estrés, con el usuario presente para aprobar cada paso.

### 23.3 Perfil one-shot vs sesión (decidido)
- No hay agente residente en v1. `gaming` cierra apps seleccionadas, escribe `session.json` y termina.
- La restauración es explícita: `Invoke-Rollback -SessionId` relanza procesos, no ventanas/pestañas.
- Nunca se cierran apps con trabajo sin guardar salvo `-Force` y confirmación.

### 23.4 Kit vs piloto (decidido)
- **Aprobado: kit + piloto medido** en esta laptop.
- Baseline: **estado actual post-APB**. Se documenta que Game Mode, Game DVR y cuatro entradas de inicio ya fueron cambiados hoy.
- Un baseline stock queda como piloto separado si se pide más adelante.

### 23.5 Recuperación advanced (decidido)
- v1 usa **recuperación manual** documentada: Safe Mode/WinRE, borrar `ThrottleStop.ini`, apagado frío y reactivar HVCI.
- No hay auto-revert en boot en v1; si se exige, el módulo advanced se bloquea hasta implementarlo.
- **Aprobado por el humano**: recuperación manual aceptada.
- Si `Checkpoint-Computer` falla, los cambios riesgosos se bloquean salvo `-AcceptNoRestorePoint` explícito.
- El módulo advanced nunca corre en el flujo automático.

### 23.6 Sesión del usuario (decidido)
- Los cambios HKCU se aplican en la sesión del usuario objetivo.
- No se soporta en v1 una cuenta de administrador separada que escriba el perfil equivocado; `AGENTS.md` lo prohíbe explícitamente.

### 23.7 Impacto de inicio (decidido)
- v1 entrega inventario (nombre, publisher, ruta, estado, último arranque) y heurísticas.
- No se inventan ratings Low/Medium/High de Task Manager. Boot tracing con WPR/xbootmgr queda para una fase posterior.

### 23.8 Estándar de evidencia (decidido)
- Mínimo 3 corridas sintéticas y 2 de juego; se reporta mediana y rango.
- Si la varianza entre corridas > 5%, el resultado se marca "inconcluso" y no se reclama mejora.
- Quick mode es indicativo y no puede afirmar ganancia de FPS.

## 24. Módulo apps (open source, bajo consumo)

Agregado a pedido del usuario después de la revisión. No cambia las fases 1-5; se suma a la fase 4.

### Entregables
- `apps/catalog.json`: id, nombre, reemplaza, categoría, licencia, repo, URL oficial, asset de Windows, requisitos, RAM estimada, caveats y notas de migración.
- `docs/en/12-apps.md` y `docs/es/12-apps.md`.
- `scripts/Get-AppMemory.ps1`: mide RAM/CPU por app antes y después, agrupa procesos y exporta CSV/Markdown.
- `scripts/Show-AppAlternatives.ps1`: cruza apps instaladas con el catálogo; no instala nada.
- `AGENTS.md`: política de reemplazo (medir, licencia, repo activo, firma/hash, prueba 3-7 días, exportar datos, no tocar anti-cheat/DRM/seguridad).

### Catálogo inicial
- Spotify: Spotifast, Spotatui, psst, ncspot, spotify-qt, Spotube.
- Clips: OBS Studio (Replay Buffer), ShareX, Cap (solo grabación tipo Loom, no clips de juego), Steam Game Recording, NVIDIA Instant Replay.
- Voz: Mumble.
- Navegador: qutebrowser, Firefox/LibreWolf.
- Media/utilidades: mpv, SumatraPDF, Strawberry/Audacious/MPD, 7-Zip/NanaZip, ShareX/Flameshot, Flow Launcher.

### Evidencia inicial
- Spotifast 0.17.3: SHA256 coincide con GitHub, firma Authenticode válida (`PlentyLabs UG`), **195 MB** en login vs Spotify **742 MB**.
- Reproducción activa pendiente de login con Client ID. El informe vive en `spotifast-test/report.md`.
- Prioridad del usuario: Spotify, Medal/clips y apps de fondo.

### Reglas
- No se redistribuyen binarios; solo URL oficial, versión y SHA256.
- No se instala en silencio; se requiere consentimiento y se mantiene la app original durante la prueba.
- Open source no es sinónimo de seguro: se verifica actividad, release, firma/hash y se documentan caveats (Premium, ToS, instaladores sin firma).
