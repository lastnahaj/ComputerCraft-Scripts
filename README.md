# IGS Control Suite

A community-source-based ComputerCraft and CC: Tweaked suite maintained by Infinite Gaming Servers. ATM10 is the first target. This is a development edition; the exact installed mod versions and in-game runtime behavior have not yet been verified.

## Install in Minecraft

On a CC: Tweaked computer with HTTP enabled:

```sh
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/main/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
```

The installer uses a pinned source revision, stages and syntax-checks Lua files, then moves the staged directory to /igs-control. An existing /igs-control is moved to /igs-control.backup; if a backup already exists, the installer refuses to replace it. It does not touch startup files or execute any downloaded application. Use dedicated computers for long-running monitors.

## Programs

| IGS application | Source | Status |
| --- | --- | --- |
| Control Center | [control-center.lua](atm10/control-center.lua) | Generic power, storage, Mekanism fission telemetry and peripheral inspection |
| AE2 Resource Monitor | [monitor.lua](atm10/ae2-monitor/monitor.lua) | Adapted upstream dashboard; large network performance needs testing |
| Colony Export Preview | [exporter.lua](atm10/colony-exporter/exporter.lua) | Upstream adaptation, dry-run default; no live deployment |
| Extreme Reactors Monitor | [monitor.lua](atm10/extreme-reactors/monitor.lua) | Read-only ER2 telemetry; not controller |
| Draconic Reactor Monitor | [monitor.lua](atm10/draconic-monitor/monitor.lua) | Local wired telemetry; not reactor controller |
| ME Stockpile Preview | [preview.lua](atm10/stockpile/preview.lua) | Registry-ID stock targets; crafting disabled |
| Inventory Monitor | [inventory-monitor.lua](atm10/inventory-monitor.lua) | Original generic inventory telemetry for Powah/farm output; no dedicated automation |

The launcher asks for relevant peripheral names. Run Control Center > Devices to identify attached names and methods. Use wired modems and expose devices. Some upstream programs assume an advanced monitor; see the audit before deploying.

Stockpile example: copy `/igs-control/stockpile/targets.example.json` to a separate persistent file and edit registry IDs and quantities. The preview aggregates by registry ID, not component variant; no items are crafted.

## Upstream integration and licensing

[Audit of all nine selected projects](atm10/UPSTREAM-AUDIT.md). Each derivative retains its original license and attribution. Zonk's automation architecture informed the modular design, but its runtime and Powah automation dependency graph have not yet been imported. Mekanism SCADA stays separate pending full review. No Productive Bees source is redistributed because its license was not verified.

This is not an operational reactor safety system. Keep independent safety interlocks. No compatibility guarantee or live server testing is implied.

[Infinite Gaming Servers](https://infinitegamingservers.com/)
