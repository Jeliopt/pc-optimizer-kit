# 01 — Hardware

Cómo modela el kit el hardware relevante: CPU, GPU, VRM y refrigeración. Vea
`docs/design.md` §11 y la matriz de decisión de `AGENTS.md`.

## CPU

- Ejemplo Intel: i7-11800H (8C/16T, 45 W, hasta 4,6 GHz).
- Respete PL1/PL2 y los límites de turbo ratio. Sin FIVR si la CPU está bloqueada.
- AMD: guía por plataforma de PBO / curve optimizer.

## GPU

- Ejemplo NVIDIA: RTX 3050 Ti Laptop (60 W, 4 GB GDDR6, GA107).
- Undervolt por curva primero; overclock leve de core/memory solo con headroom.
- Fuente de 150 W: planifique con cuidado la carga combinada de CPU+GPU.

## VRM y entrega de potencia

- El throttling de VRM (regulador de voltaje) aparece cuando la placa o el adaptador no pueden sostener potencia/corriente.
- Throttling de EDP/corriente: undervolt o reducir el turbo ratio.
- Throttling de power/PL: ajustar PL1/PL2 dentro del rango del OEM.

## Refrigeración

- El throttling térmico se arregla con limpieza, pasta y ventiladores antes de cualquier tuning.
- Throttling térmico sostenido = sin overclock; undervolt o límites de turbo en su lugar.
- Revise temperaturas idle (CPU/GPU > 60 °C) antes de cualquier test de carga.

## Tipos de throttling

| Tipo | Causa | Respuesta |
| --- | --- | --- |
| Térmico | calor | limpieza/pasta/ventiladores, luego undervolt/límites de turbo; nunca overclock |
| PL1/PL2 | límites de potencia | ajustar dentro del rango del OEM |
| EDP/corriente | límite de corriente | undervolt o reducir turbo ratio |
| VRM | potencia de placa/adaptador | reducir carga sostenida; revisar el adaptador |

## Laptop vs desktop

- Laptop: las térmicas son el límite; limpieza/pasta/ventiladores, luego límites turbo/EPP, luego undervolt; nunca overclock.
- Desktop: con headroom térmico, undervolt de GPU y luego overclock leve opcional.

## 4 GB de VRAM

- Use 1080p, texturas medias, DLSS/FSR. Evite 1440p.
- Baje ajustes pesados de textura/VRAM antes de perseguir clocks de CPU.
