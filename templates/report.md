# PC Optimizer Kit — Informe (plantilla de referencia)

> Este archivo documenta la estructura esperada de `report.md`, que genera
> `scripts/New-Report.ps1` a partir de `audit.json` y `baseline.json`.
> No es una plantilla ejecutable: el script construye el Markdown con un
> `StringBuilder` y usa este documento solo como referencia del contrato.

## Resumen / Summary

- Fecha de generación y versión de la herramienta (de `audit.json`).
- Equipo, SO, CPU y memoria total.
- Si hay `baseline.json`: RAM usada, procesos en ejecución y temperaturas.
- Si no hay baseline: `baseline no disponible`.

## Hardware

- CPU (nombre, núcleos, hilos, reloj máximo).
- Memoria (total, libre, porcentaje usado, módulos).
- GPUs (nombre, VRAM, driver).

## Almacenamiento / Storage

- Volúmenes (letra, sistema de archivos, espacio libre/total, salud).
- Discos físicos (nombre, tipo, bus, tamaño, salud).

## Batería / Battery

- Presente, carga y estado.

## Pantalla / Display

- Monitor principal (adaptador, resolución, refresco).
- Lista de monitores.

## Energía / Power

- Esquema activo, GUID y overlays AC/DC.

## Inicio / Startup

- Recuento por estado (baseline): habilitados, deshabilitados, desconocidos.
- Inventario de entradas (nombre, estado, comando).

## Seguridad / Security

- Defender, VBS, HVCI y BitLocker.

## Periféricos / Peripherals

- Teclados, ratones, aceleración del ratón y velocidad del teclado.

## Limitaciones / Limitations

- Nota obligatoria: este informe es read-only; no se aplicaron cambios.
- Notas del audit y del baseline; errores recopilados.
- Si falta baseline: `baseline no disponible`.

## Próximos pasos / Next steps

- Protocolo térmico, perfiles seguros con rollback, revisión del inicio,
  y baseline "stock" como piloto separado.

## Reglas

- **Read-only:** el informe nunca modifica el sistema; solo lee JSON.
- **Sin datos personales:** no se incluyen seriales, usuarios ni rutas de perfil.
- **Sin métricas inventadas:** un campo ausente se muestra como `—` (y se añade
  una nota cuando corresponde, por ejemplo, baseline no disponible).
- **Tablas:** los valores que contienen `|` se escapan como `\|`.
- **Salida:** `report.md` se escribe en UTF-8 sin BOM.
- **Idioma:** `-Language es` (por defecto) produce las secciones en español;
  `-Language en` produce los equivalentes en inglés.
