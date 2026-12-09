[![IGS Control Suite](assets/hero.svg)](#quick-installation)

# IGS Control Suite

A modern, modular ComputerCraft and CC: Tweaked suite maintained by Infinite Gaming Servers. ATM10 is the first target.

**Version 0.2.0-dev** · Touchscreen edition · Experimental

## Quick installation

On a CC: Tweaked computer with HTTP enabled:

```sh
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/main/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
```

On a computer with an advanced monitor connected, use its actual peripheral name:

```sh
igs-control/launcher.lua monitor_0
```

A directly attached monitor may be named by its side (for example, `right`). Wired modems must expose devices. The installer stages and syntax-checks all Lua modules against the pinned revision before replacing /igs-control. An existing installation is retained as /igs-control.backup. If that backup already exists, inspect and move it before updating. The installer never changes startup files. To update, download install.lua again under a new filename or remove the old installer first.

## Touch controls

- Tap a program or peripheral to select it. Use the bottom navigation row to page, refresh, change the session polling rate or exit when available.
- On an advanced computer, mouse clicks work in the terminal. Arrow keys, Enter and Q provide keyboard navigation.
- Control Center has direct tab buttons and previous/next device buttons.
- The AE2 dashboard toggles the primary monitor between power and activity; dual screens are available on automatic monitor discovery.
- The Colony Preview has pageable request rows and an exit button.
- Search text and custom stock target paths use the computer keyboard. Poll-rate changes are session-only.
- Dedicated programs still need compatible peripheral hardware. A larger advanced monitor wall is recommended for the upstream AE2 graphical dashboard.

## Programs

The launcher marks modules with **+** when their files and detected peripherals are available, and **−** when a requirement is missing. Open an unavailable entry to see the first missing requirement. IGS Diagnostics lists connected peripheral types and methods.

| Application | Function |
| --- | --- |
| IGS Control Center | Power, storage bridge, fission and device-method tabs |
| IGS Energy | Generic energy buffer gauges and detected power devices |
| IGS Powah | Detected Powah energy and reactor telemetry |
| IGS Mekanism | Available fission, fusion, turbine and induction readings |
| AE2 Resource Monitor | Upstream graphical network dashboard with dual-monitor support |
| ME / RS Storage Browser | Search/filter item list by registry ID or display name |
| MineColonies Preview | Upstream colony request analysis, enforced dry-run |
| Extreme Reactors | Read-only reactor and turbine telemetry |
| Draconic Reactor | Local wired telemetry, field and saturation gauges |
| ME Stockpile Preview | Registry-ID stock target gauges, no craft submissions |
| Powah Orb Inventory | Generic inventory reader for exposed orb or output inventory |
| Apiary / Farm Output | Generic inventory reader for chosen farm output |
| IGS Inventory | Inventory contents and net snapshot changes |

Powah Orb Inventory and Apiary / Farm Output are presets for the generic inventory reader, not implementations of the upstream automation systems.

## Configuration and safety

Use Control Center > Devices to identify peripheral names and actual methods. Modern AP 0.7 for Minecraft 1.21.1 and AP 0.8 have different storage APIs from legacy builds. Method discovery and fallbacks are best-effort; exact installed versions are not confirmed. Failed calls should be treated as unavailable, not zero. Energy units follow each device API. Snapshot deltas are not gross throughput.

Stockpile targets: copy `/igs-control/stockpile/targets.example.json` to a separate file (outside /igs-control), edit registry IDs and counts, and select it when launching. Colony diagnostic files are stored in /igs-control-data/colony. The preview does not move items or submit crafts.

No reactor actuation or live automation is enabled. These dashboards are not safety systems. Keep independent interlocks. The original licenses and upstream notices remain intact.

[Changelog](atm10/CHANGELOG.md) · [Upstream audit](atm10/UPSTREAM-AUDIT.md) · [Source tree](atm10/)

## Remaining work

Complete upstream dependency audit and integration of Zonk's Powah automation, isolated SCADA integration testing, Productive Bees licensing verification, live crafting/export controls and Minecraft runtime tests. No unlicensed code is redistributed.

[Infinite Gaming Servers](https://infinitegamingservers.com/)
