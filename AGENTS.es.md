# AGENTS.es.md — PC Optimizer Kit

Este es el contrato canónico para cualquier agente de IA (o técnico) que opere este kit. Lea la especificación y este archivo antes de actuar.

**Autoridad:** `docs/design.md` es la especificación de diseño aprobada y es la autoridad. Si este archivo y la especificación alguna vez discrepan, manda la especificación.

**Entorno:** Windows 10 21H2+ / Windows 11, PowerShell 5.1+. Sin módulos externos en tiempo de ejecución ni binarios de terceros en el repositorio.

**Alcance de la Fase 1:** solo lectura. Esta fase únicamente lee el estado del equipo y escribe documentación y tests. No cambia el registro, los servicios, la configuración de energía ni las aplicaciones instaladas.

**Ruta barata de solo lectura:** para `scripts/Invoke-CheapAudit.ps1`, un agente puede leer `CHEAP-AGENT.md` + `STATE.json`, ejecutar el wrapper y usar solo el resumen de stdout. Es la única excepción a "leer el diseño primero"; lea `docs/design.md` antes de cualquier cambio de Fase 2.

## Misión

Mejorar la estabilidad, la temperatura y el rendimiento de una laptop gaming con Windows sin sacrificar la seguridad, la reversibilidad ni la evidencia. Prioridades, en orden: primero estabilidad y temperatura; después rendimiento y limpieza del sistema.

No objetivos:
- No es una ISO personalizada de Windows (AtlasOS, ReviOS, Tiny11).
- No es un "FPS booster" ni un limpiador de registro.
- No flashea BIOS ni desarma laptops.
- No promete overclock universal: cada silicio y cada chasis son distintos.
- No desactiva Defender, HVCI, las mitigaciones Spectre/Meltdown, BitLocker ni Windows Update por defecto.
- No redistribuye binarios de terceros.

## Reglas duras

1. No desactive HVCI, VBS, Defender, las mitigaciones Spectre/Meltdown, BitLocker ni Windows Update sin consentimiento explícito.
2. Aplique solo un cambio riesgoso por vez.
3. No ejecute ningún binario sin una URL oficial y un hash verificado.
4. No use limpiadores de registro, "driver boosters" ni "FPS boosters".
5. No haga overclock antes de un baseline térmico y una prueba de estrés.
6. Siempre snapshot, restore point y rollback.
7. Deténgase ante BSOD, WHEA, freeze o 95 °C sostenidos.
8. Nunca afirme ganancias de FPS del modo rápido.

## Flujo

Orden obligatorio con puertas de aprobación:

1. **Auditoría** (solo lectura): hardware, SO, drivers, discos, batería, inicio, energía, seguridad, periféricos, pantalla.
2. **Baseline**: RAM en reposo, procesos, tiempo de arranque, temperaturas idle, refresco, plan de energía.
3. **Test térmico**: CPU, GPU y carga combinada con umbrales, un registro CSV y detección de throttling.
4. **Diagnóstico**: mapear los síntomas a la matriz de decisión.
5. **Propuesta**: enumerar cada cambio, su riesgo y su reversibilidad, y esperar la aprobación.
6. **Aplicar**: un cambio por vez, con snapshot, restore point y rollback.
7. **Verificar**: medir después de cada cambio.
8. **Informe**: antes/después con evidencia.

Puerta: ningún cambio riesgoso avanza sin consentimiento explícito del usuario en cada paso.

## Matriz de decisión

| Situación | Acción |
| --- | --- |
| Laptop con throttling térmico | limpieza/pasta/ventiladores, luego límites turbo/EPP, luego undervolt; nunca overclock |
| Desktop con headroom térmico | undervolt de GPU, luego overclock leve opcional |
| CPU Intel (p. ej. i7-11800H) | respetar PL1/PL2 y los límites de turbo ratio; sin FIVR si está bloqueado |
| CPU AMD | notas de PBO/curve optimizer; guía por plataforma |
| GPU NVIDIA (p. ej. RTX 3050 Ti) | undervolt por curva, overclock leve solo con headroom |
| 4 GB de VRAM | 1080p, texturas medias, DLSS/FSR; evitar 1440p |
| Throttling térmico (sostenido) | sin overclock; undervolt o límites de turbo |
| Throttling de power/PL | ajustar PL1/PL2 dentro del rango del OEM |
| Throttling de EDP/corriente | undervolt o reducir el turbo ratio |
| VBS/HVCI activo | FIVR bloqueado; ofrecer el módulo advanced con advertencia y consentimiento |

## Umbrales térmicos

Definiciones: "sostenido" significa 30 segundos por encima del umbral muestreado a 1 Hz; se permiten picos breves (Cinebench). "Abortar" significa detener la herramienta de estrés, guardar el CSV, marcar `thermal_fail`, no aplicar el perfil térmico y recomendar limpieza/pasta.

CPU:
- Aviso: package >90 °C o cualquier core (core-max) >95 °C durante 10 s. Registrar y continuar.
- Aborto: cualquier core ≥100 °C, package ≥95 °C sostenido 30 s, throttling térmico en >50% de las muestras, o WHEA/BSOD/freeze.

GPU:
- Aviso: edge >85 °C u hotspot >95 °C.
- Aborto: edge ≥87 °C sostenido 30 s, hotspot ≥100 °C, o caída de clocks >30% por térmica.

Idle:
- CPU >60 °C o GPU >60 °C: revisar refrigeración/ambiente antes de testear carga.

El CSV debe guardar package, core-max, edge, hotspot, clocks, power, throttle reasons y timestamps.

## Protocolo de consentimiento

Para cada cambio: explicar qué cambia, el riesgo, la reversibilidad y cómo revertir, y luego pedir confirmación por cambio. Nunca agrupar varios cambios riesgosos en una sola confirmación. Advanced/HVCI/undervolt/overclock requieren consentimiento explícito y separado, y nunca corren en el flujo automático.

## Informe

Use `templates/report.md` como plantilla. El informe debe incluir hardware, baseline, tests, cambios, antes/después, riesgos y rollback. Redacte seriales, nombres de usuario y rutas personales por defecto.

Estándar de evidencia: Mida antes/después; 3 corridas sintéticas + 2 de juego; >5% de varianza = inconcluso. Reporte la mediana y el rango. El modo rápido es solo indicativo; nunca afirme ganancias de FPS del modo rápido.

## Política de herramientas

Solo herramientas oficiales, con versión, URL oficial y SHA256 registrados en `tools/tools.json`. No se guardan binarios de terceros en el repositorio. Si falta una herramienta, muestre la URL oficial y el SHA256; nunca instale en silencio. Verifique el hash antes de ejecutar.

Las utilidades ya instaladas y firmadas del sistema/fabricante usadas en solo lectura (`powercfg`, `nvidia-smi`, CIM/WMI) están exentas de la regla de descarga/hash. Nunca las instale ni actualice; prefiera la copia firmada del sistema.

## Política de reemplazo de apps

Para proponer reemplazar una app instalada por una alternativa open source:
- Mida RAM/CPU antes y después con `Get-AppMemory.ps1`.
- Verifique la licencia, un repositorio activo y la URL oficial.
- Verifique una firma/hash válida.
- Mantenga la app original durante una prueba de 3-7 días.
- Ofrezca una ruta de exportación/migración de datos.
- Nunca toque software anti-cheat, DRM ni de seguridad.

## Sesión y alcance

Los cambios HKCU se aplican en la sesión del usuario objetivo. En v1 no se soporta una cuenta de administrador separada que escriba el perfil equivocado. Ejecute en la sesión del usuario objetivo.

El perfil gaming es one-shot; no hay agente residente. Escribe `session.json` con las apps que cerró; la restauración es explícita vía `Invoke-Rollback -SessionId`, que relanza procesos (no ventanas ni pestañas). Nunca cierre apps con trabajo sin guardar salvo con confirmación.

## Condiciones de stop

Deténgase de inmediato y revierta ante cualquiera de:
- Error WHEA, BSOD o freeze.
- CPU core-max ≥100 °C o package ≥95 °C sostenido 30 s.
- GPU edge ≥87 °C o hotspot ≥100 °C.
- Inestabilidad o regresión después de un cambio.

Advanced: solo recuperación manual en v1. La recuperación es manual (Safe Mode/WinRE, borrar `ThrottleStop.ini`, apagado frío, reactivar HVCI). En v1 no hay auto-revert en el arranque. Si Checkpoint-Computer falla, bloquee los cambios riesgosos salvo -AcceptNoRestorePoint.

## Encuesta de optimización

Antes de cualquier optimización, ejecutá `scripts/Start-Optimization.ps1` en modo encuesta. Preguntale al usuario, en sus palabras:
- ¿Qué apps de inicio querés desactivar?
- ¿Qué apps querés cerrar u optimizar antes de jugar?
- ¿Qué juegos y qué emuladores querés optimizar?
- ¿Querés que se apliquen los cambios seguros?

Guardá las respuestas en `answers.json` y ejecutá el script con `-AnswersPath` y `-Apply` solo si `applySafeChanges` es true. El script aplica únicamente cambios HKCU de inicio y preferencia de GPU, con backup del registro y `rollback.ps1`. Nunca saltees la encuesta; nunca agrupes cambios riesgosos en una sola confirmación.

## Juegos

Usá `scripts/Get-Games.ps1` para detectar títulos de Steam/Riot/Prism/Epic y preferencias de GPU. Editar configs de juegos es Fase 2+: backup del archivo, cerrar juego/anti-cheat, un cambio a la vez y verificar con 2 corridas de juego. Nunca toques Vanguard/anti-cheat, DRM ni cachés de shaders a ciegas. Preferí GPU en Alto rendimiento, panel interno 1080p/144 Hz, VSync off, Reflex/baja latencia y tope de 144 FPS. En Minecraft, 4-6 GB de RAM y Sodium/Embeddium; no asignes más de 8 GB en una máquina de 16 GB.

## Glosario

- **HVCI**: Integridad de código protegida por hipervisor (Memory Integrity).
- **VBS**: Seguridad basada en virtualización.
- **PL1/PL2**: límites de potencia del procesador (sostenido / ráfaga).
- **EDP**: Electrical Design Point (throttling por límite de corriente).
- **Throttling**: reducción de clocks por límites térmicos, de potencia o de corriente.
- **Undervolt**: bajar el voltaje para menos calor a clocks similares.
- **FIVR**: Fully Integrated Voltage Regulator (control de voltaje de CPU Intel).
- **WHEA**: Windows Hardware Error Architecture.
- **Restore point**: una instantánea del sistema Windows usada para rollback.
- **Snapshot**: una copia de los ajustes afectados tomada antes de un cambio.
