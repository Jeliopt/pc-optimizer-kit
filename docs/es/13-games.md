# Juegos — guía de optimización segura

La Fase 1 detecta juegos; no modifica archivos de juego. Cualquier cambio de abajo es Fase 2+ y requiere consentimiento y backup.

## General

- Cerrá Brave, Discord, Spotify y lanzadores antes de jugar; estaban usando varios GB de RAM.
- Mantené Game Mode encendido y Game DVR apagado.
- Usá el panel interno 1080p 144 Hz; el ARZOPA externo es 1440p 60 Hz.
- Poné el ejecutable del juego en Alto rendimiento en Gráficos de Windows (NVIDIA).
- Limitá FPS a 144 (o 120) si la GPU está cerca del 100% o las temperaturas son altas.
- Medí con 3 corridas sintéticas + 2 de juego; no confíes en una sola.

## Valorant

- 1920x1080, pantalla completa, VSync off, NVIDIA Reflex on, modo de baja latencia.
- Limitá FPS a 144/160; sin límite solo agrega calor en un panel de 144 Hz.
- Desactivá overlays de Discord/Medal mientras jugás.
- Config: `%LOCALAPPDATA%\VALORANT\Saved\Config\<cuenta>\WindowsClient\GameUserSettings.ini`.
- Hacé backup antes de editar. No toques Riot Vanguard.

## Minecraft / PrismLauncher

- 4-6 GB de RAM alcanzan para la mayoría de modpacks en una laptop de 16 GB; más puede empeorar.
- Usá Sodium (Fabric/Quilt) o Embeddium (Forge) para render; Iris para shaders.
- Distancia de render 8-12, simulación 6-8, VSync off, FPS máximo 144.
- Cerrá el launcher cuando el juego ya arrancó si la RAM está justa.
- Cada instancia vive en `%APPDATA%\PrismLauncher\instances\<nombre>`; hacé backup de `instance.cfg` antes de editar.

## Project Zomboid

- 1920x1080, VSync off, compresión de texturas on, menos zombis si el CPU es el límite.
- Cerrá el navegador y Discord antes de jugar; el juego consume CPU/RAM.
- Hacé backup de `%USERPROFILE%\Zomboid` antes de cambiar ajustes.

## Steam / otros juegos

- Usá opciones de lanzamiento por juego solo si están documentadas; evitá flags mágicos de "FPS boost".
- Verificá archivos después de un crash; actualizá drivers desde NVIDIA, no con "driver boosters".
- No desactives anti-cheat, DRM ni herramientas de seguridad.

## Qué no hacer

- No edites configs con el juego o el anti-cheat corriendo.
- No borres cachés de shaders a ciegas; se reconstruyen y pueden causar stutter.
- No apliques un overclock universal porque un juego ganó FPS.
