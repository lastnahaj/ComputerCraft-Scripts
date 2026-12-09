[![IGS Control Suite](assets/hero.svg)](#install)

# IGS Control Suite

Watch power, storage, machines, and colony requests from an in-game ComputerCraft terminal or monitor. The suite targets All the Mods 10. Peripheral support depends on the installed mod builds, and live ATM10 validation is pending.

[Install](#install) · [Screen previews](docs/screens.md) · [Launcher controls](#launcher-controls) · [Modules](#modules) · [Validation](docs/validation.md) · [Changelog](atm10/CHANGELOG.md)

## Install

Run these commands on a CC: Tweaked computer with HTTP enabled.

```text
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/main/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
```

For a monitor, pass its peripheral name as the first argument, for example `igs-control/launcher.lua monitor_0`. A directly attached monitor can use a side such as `right`. For wired devices, enable peripheral access on each modem and use **Diagnostics** to check their names.

<details>
<summary>Update or restore an installation</summary>

Download the installer again under a fresh filename and run it. It checks the files from a pinned revision before replacing `/igs-control` and keeps the previous install at `/igs-control.backup`. Move an existing backup before updating. Launcher favorites and Colony logs live under `/igs-control-data`, outside the installed files.

Run `igs-install.lua rollback` to restore the backup. The newer copy moves to `/igs-control.rollback`. If a failed download left `/igs-control.stage`, move that folder first.

</details>

## Launcher controls

| Action | Touch or mouse | Keyboard |
| --- | --- | --- |
| Browse a category | Tap the sidebar or the category at the top | Tab |
| Open a module | Tap its name | Arrow keys, then Enter |
| Save or remove a favorite | Tap the `+` or `*` at the end of its row | F on the selected row |
| Close the launcher | Exit | Q |

Favorites are stored per computer. A minus sign before a module name means a file or peripheral is missing. Select that row to see which requirement is missing. Use the dashboard buttons to scan or change views. Storage opens its search prompt with **Find** or F. Enter search text and stockpile paths on the computer keyboard.

## Modules

| Module | What it shows | Hardware |
| --- | --- | --- |
| Control Center | Power, storage, fission, and device overview | CC: Tweaked computer |
| Energy, Powah, Mekanism | Energy buffers, measured FE/t, and available machine readings | Compatible energy device, Advanced Peripherals Energy Detector, or machine port |
| Storage | Searchable item counts | Bridge with `getItems` or `listItems` |
| Storage / AE2 | Power, storage, and crafting with an optional second screen | ME Bridge. An advanced monitor supports the wide layout. |
| Stockpile | Inventory counts against targets in a JSON file | Bridge with `getItems` or `listItems` |
| Stockpile Restock | Optional crafting against stock targets | ME or RS Bridge with crafting and job status methods |
| Fluid Inventory | Tank contents and low coolant or fluid levels | Peripheral exposing `tanks` |
| Factory Alerts | Low stock, power, disconnect, and SCADA rules | Peripherals named in your rules, plus an optional Chat Box |
| Create | Station arrivals, RPM, and stress | Create Train Station, Speedometer, or Stressometer |
| Colony | Request preview and opt-in deliveries | Colony Integrator and readable ME Bridge. Live mode also needs a wired delivery inventory. |
| Powah Orb Automation | Queued recipes and output collection | Wired input and output inventories and an exposed Energizing Orb |
| Factory History | Retained power and inventory trends | Energy Detector, energy storage, or output inventory |
| Turtle Fleet | Fuel, inventory slots, and job progress | Modem-equipped turtles running the telemetry agent |
| [Mekanism SCADA](docs/scada.md) | Facility alarm and matrix signals | SCADA outputs wired to a CC: Tweaked Redstone Relay |
| Reactor, Draconic | Read-only reactor and turbine telemetry | Extreme Reactors computer port or Draconic device with `getReactorInfo` |
| Inventory, Orb Inventory, Apiary / Output | Contents and changes between scans | Exposed inventory with `list` |
| Diagnostics | Peripheral names, types, and callable methods | CC: Tweaked computer |

Run `igs-control/setup.lua` to list available configuration templates. For example, `igs-control/setup.lua restock` creates the preview configuration in `/igs-control-data`. See the [factory setup guide](docs/factory.md) before enabling transfers.

For Stockpile, copy [the example targets](atm10/stockpile/targets.example.json) outside `/igs-control` and edit the item IDs and amounts. Inventory presets work with exposed output inventories. Snapshot changes measure net stock movement between scans.

Powah and Mekanism run as profiles of [the power monitor](atm10/power-monitor.lua). Orb Inventory and Apiary Output are presets of [the inventory monitor](atm10/inventory-monitor.lua).

The [upstream audit](atm10/UPSTREAM-AUDIT.md) covers the bundled adaptations and external projects, including the separate Powah Orb automation, Mekanism SCADA, and Productive Bees monitor.

Maintained by [Infinite Gaming Servers](https://infinitegamingservers.com/).
