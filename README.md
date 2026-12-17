# IGS Control Suite

[![Control Suite compact launcher rendered from terminal output with sample data](assets/control-suite.png)](docs/screens.md)

A factory console for All the Mods 10. See what's connected, then add the panels and automation you need. Control Suite runs on CC:Tweaked computers and Advanced Monitors, without an extra Minecraft client mod.

[Program reference](docs/module-reference.md) · [Factory setup](docs/factory.md) · [Coverage](docs/coverage.md) · [Media Room](docs/media.md) · [Terminal captures](docs/screens.md) · [Releases](https://github.com/lastnahaj/ComputerCraft-Scripts/releases)

## Get running

Download the installer for [v0.4.1](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/tag/v0.4.1). Use the matching release; older tags can't install later modules. Before updating, stop running apps and services and back up `/igs-control-data`, `/igs-control` and any IGS startup entry.

On the computer terminal with CC:Tweaked HTTP enabled:

~~~text
wget https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.4.1/install.lua igs-install.lua
igs-install.lua
~~~

The installer only fetches its fixed source revision. It does not start a service, copy media fixtures or enable automation. If HTTP is disabled, use the same tagged ZIP and copy its `atm10/` contents into `/igs-control/` after backing up and moving the previous program folder out of the way.

1. Attach wired modems to your machines and enable their peripheral access. On a spare computer, use `peripherals` or **Diagnostics** to see the names the computer actually sees.
2. Run `igs-control/launcher.lua` on the terminal. For an Advanced Monitor, pass its name: `igs-control/launcher.lua monitor_0`. Use the attached side such as `top` for a direct connection. An Advanced Monitor supports touch; the terminal supports keyboard controls.
3. In **Diagnostics**, check the device's type and available methods. **Coverage** can suggest an app or generic route from those names; it can't see a device that hasn't been exposed.
4. Open **Control Center** for an overview or choose one app. For example, `igs-control/setup.lua restock` creates a preview template. Review the proposed orders before allowing writes.

| Need | Open |
|---|---|
| Find devices and check actual worker status | Diagnostics, Coverage, Coverage → Services |
| Watch energy, flow, reactor telemetry and trends | Energy, Powah, Mekanism, Flow Meters, Reactor, Draconic, Factory History |
| Browse storage, target shortages, tanks and output | Storage, Storage / AE2, Stockpile, Fluid Inventory, Inventory, Orb Inventory, Apiary Output |
| Maintain stock, run known Orb recipes and feed a colony | Stockpile Restock, Powah Orb Automation, Colony |
| Check miner, train/gauge and site sensor readings | Digital Miner, Create, Site Sensors |
| Monitor facility alarms, low levels and turtles | Mekanism SCADA, Factory Alerts, Turtle Fleet |
| Play local converted media | Media Room |

<details>
<summary>Launcher controls</summary>

Select a category with **Tab** or a touch. Use the arrow keys and **Enter** or tap an app. Use **+**, **`*`** or **F** to manage favorites. Select an unavailable module to see what it requires.

</details>

## Know when it writes

**Coverage → Services** separates configured settings from the actual worker status and its last sample. It doesn't start a worker. Press **S** or tap the mode button. It shows the next mode: **REVIEW**, **GENERIC**, **SERVICES**, then **ALL**. An enabled setting can have a missing or stale worker; a running worker can still be in Preview.

Crafting and item-transfer apps are experimental and start in preview unless your existing configuration already enables writes. Verify each source, recipe and destination before changing that setting. Keep the Orb and Colony ledgers, and reconcile any pending transfer before trying again. Chat Box notifications and startup services are separate opt-ins.

Media Room plays small IGSV1 clips and DFPWM audio. Copy media you can lawfully use, or the optional synthetic [Playback Test](samples/README.md) from the matching release. Omit `speakers` to discover speakers. An explicit empty list, `null`, invalid list or list with no connected speakers stays silent instead of playing through other devices. A valid movie can keep playing silently. Detected endpoints do not mean an audience heard sound.

## Update without losing state

Existing module paths remain available. Use `igs-control/services.lua status`, `start`, `stop` or `headless` as before. `igs-control/setup.lua boot` adds one optional IGS startup entry; it doesn't bypass the individual module settings. Stop workers before rollback and preserve local ledgers and settings. After a successful update, the installer keeps the previous programs under `/igs-control.backup`; save that separately before another update. Run `igs-install.lua rollback` (or use the actual saved installer filename) to restore it. Remove just the IGS startup entry if you no longer want it to start on boot.

Pack reference: Minecraft **1.21.1**, NeoForge **21.1.268**, ATM10 **8.7**. The official client manifest lists CC:Tweaked **1.113.1**; the server archive includes **1.113.1** and **1.120.2**. Run only the correct build and confirm the actual server startup log. AP-specific views use Advanced Peripherals **0.8.2a**. Coverage is based on advertised APIs, not a test of every installed mod. [Compatibility and validation](docs/validation.md)

Factory History supports optional [fluid and chemical flow channels](docs/factory.md#factory-history) on compatible Advanced Peripherals detectors. It preserves measured zeroes without treating missing data as zero or a stalled line.

The image shows the compact v0.4.0 launcher, rendered from Control Suite output with sample data. It is not an in-world screenshot. [Open the wide layout and the three-screen workflow gallery](docs/screens.md).

[Changelog](atm10/CHANGELOG.md) · [SCADA setup](docs/scada.md) · [Upstream credits and licenses](atm10/UPSTREAM-AUDIT.md)

Copyright © 2026 [Infinite Gaming Servers](https://infinitegamingservers.com/). By LastNahaj. Upstream adaptations retain their original licenses and attribution.
