# Changelog

## [0.1.2] - 2026-11-30

- Fix strict-mode registry reads in `Start-Optimization.ps1` apply mode.
- Add apply-mode plan test and local game-optimization report.

## [0.1.1] - 2026-11-30

- Read-only game detection (`scripts/Get-Games.ps1`) for Steam, Riot, Prism/Epic and GPU preferences.
- Emulator detection (RetroArch, Dolphin, PCSX2, RPCS3, Ryujinx, yuzu, Cemu, DuckStation, PPSSPP, MAME, BlueStacks, LDPlayer, GameLoop).
- Pre-optimization survey (`scripts/Start-Optimization.ps1`) with startup/apps/games/emulators questions and safe HKCU apply + rollback.
- Bilingual games guide (`docs/en|es/13-games.md`) for Valorant, Minecraft, Project Zomboid and Steam.
- Local pilot: Valorant capped at 144 FPS and set to NVIDIA High Performance (backup in `game-optimizations/`).

## [0.1.0] - 2026-11-29

- Core audit, baseline and report.
- CI, PSScriptAnalyzer and no-destructive guard; tag `v0.1.0`.
- Cheap one-command wrapper and free-agent handoff (`CHEAP-AGENT.md`, `STATE.json`).
- Pilot audit/baseline run on MSI Sword 15 A11UD; reports local-only.
