# Games — safe optimization guide

Phase 1 detects games; it does not modify game files. Any change below is Phase 2+ and needs consent and a backup.

## General

- Close Brave, Discord, Spotify and launchers before gaming; they were using several GB of RAM.
- Keep Game Mode on and Game DVR off.
- Use the internal 1080p 144 Hz panel; the external ARZOPA is 1440p 60 Hz.
- Set the game executable to High Performance in Windows Graphics settings (NVIDIA).
- Cap FPS to 144 (or 120) if the GPU is near 100% or temperatures are high.
- Measure with 3 synthetic + 2 game runs; do not trust one run.

## Valorant

- 1920x1080, Fullscreen, VSync off, NVIDIA Reflex on, low-latency mode.
- Cap FPS at 144/160; uncapped FPS adds heat without visible benefit on a 144 Hz panel.
- Disable Discord/Medal overlays while playing.
- Config: `%LOCALAPPDATA%\VALORANT\Saved\Config\<account>\WindowsClient\GameUserSettings.ini`.
- Back up the file before editing. Do not touch Riot Vanguard.

## Minecraft / PrismLauncher

- 4-6 GB RAM is enough for most modpacks on a 16 GB laptop; more can hurt.
- Use Sodium (Fabric/Quilt) or Embeddium (Forge) for rendering; Iris for shaders.
- Render distance 8-12, simulation distance 6-8, VSync off, max framerate 144.
- Close the launcher after the game starts if RAM is tight.
- Each instance lives under `%APPDATA%\PrismLauncher\instances\<name>`; back up `instance.cfg` before edits.

## Project Zomboid

- 1920x1080, VSync off, texture compression on, lower zombie count if CPU-bound.
- Close the browser and Discord before playing; the game is CPU/RAM heavy.
- Back up `%USERPROFILE%\Zomboid` before changing settings.

## Steam / other games

- Use per-game launch options only when documented; avoid random "FPS boost" flags.
- Verify game files after a crash; update GPU drivers from NVIDIA, not driver boosters.
- Do not disable anti-cheat, DRM or security tools.

## What not to do

- Do not edit game configs while the game or anti-cheat is running.
- Do not delete shader caches blindly; they rebuild and can cause stutter.
- Do not apply a universal overclock because one game gained FPS.
