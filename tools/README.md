# Herramientas externas

`tools.json` es el manifest de herramientas de terceros que el kit recomienda. Describe cada herramienta, su versión, su URL oficial y su hash SHA256 cuando se ha verificado.

## Política

- **Solo URL oficial.** Cada entrada apunta a la página del autor o del distribuidor oficial. No se usan réplicas, mirrors ni repositorios de terceros.
- **Verificar el hash antes de ejecutar.** Compara el SHA256 del instalador o ejecutable descargado con el valor de `sha256`. Si no coincide, no lo ejecutes.
- **Sin binarios en el repo.** El repositorio no almacena ejecutables, instaladores ni archivos comprimidos de herramientas.
- **Entradas no verificadas.** Las entradas con `verified: false` y `sha256: null` no tienen hash comprobado. Sus hashes se completarán en Plan 3.
- **Sin inventar datos.** Un hash solo se registra cuando se ha obtenido y comprobado frente a la descarga oficial.

## Formato

Campos de cada entrada en `tools[]`: `id`, `name`, `version`, `publisher`, `license`, `officialUrl`, `sha256`, `verified`, `platforms`, `purpose`, `automation`, `notes`.

`verified: true` implica un `sha256` de 64 caracteres hexadecimales.
