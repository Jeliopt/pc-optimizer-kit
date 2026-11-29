# 01 — Hardware

How the kit models the relevant hardware: CPU, GPU, VRM and cooling. See
`docs/design.md` §11 and the decision matrix in `AGENTS.md`.

## CPU

- Intel example: i7-11800H (8C/16T, 45 W, up to 4.6 GHz).
- Respect PL1/PL2 and turbo ratio limits. No FIVR if the CPU is locked.
- AMD: per-platform PBO / curve optimizer guidance.

## GPU

- NVIDIA example: RTX 3050 Ti Laptop (60 W, 4 GB GDDR6, GA107).
- Undervolt by curve first; a mild core/memory overclock only with headroom.
- 150 W power supply: budget the combined CPU+GPU load carefully.

## VRM and power delivery

- VRM (voltage regulator module) throttling appears when the board or adapter cannot sustain power/current.
- EDP/current throttling: undervolt or reduce the turbo ratio.
- Power/PL throttling: adjust PL1/PL2 within the OEM envelope.

## Cooling

- Thermal throttling is fixed by cleaning, paste and fans before any tuning.
- Sustained thermal throttling = no overclock; undervolt or turbo limits instead.
- Check idle temperatures (CPU/GPU > 60 °C) before any load test.

## Throttling types

| Type | Cause | Response |
| --- | --- | --- |
| Thermal | heat | clean/paste/fans, then undervolt/turbo limits; never overclock |
| PL1/PL2 | power limits | adjust within the OEM envelope |
| EDP/current | current limit | undervolt or reduce turbo ratio |
| VRM | board/adapter power | reduce sustained load; check the adapter |

## Laptop vs desktop

- Laptop: thermals are the limit; clean/paste/fans, then turbo/EPP limits, then undervolt; never overclock.
- Desktop: with thermal headroom, GPU undervolt then optional mild overclock.

## 4 GB VRAM

- Use 1080p, medium textures, DLSS/FSR. Avoid 1440p.
- Lower texture/VRAM-heavy settings before chasing CPU clocks.
