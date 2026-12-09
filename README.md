<p align="center">
  <img src="assets/hero.svg" alt="IGS Control Suite — Monitor. Automate. Control." width="100%">
</p>

# IGS Control Suite

**A factory console for All the Mods 10.** See where power is going, keep your storage stocked, and catch problems before they stall a production line. Run it on a CC: Tweaked computer, an Advanced Monitor, or a monitor wall.

[**Quick install**](#quick-install) · [**Configure your factory**](docs/factory.md) · [**Connect SCADA**](docs/scada.md) · [**Releases**](https://github.com/lastnahaj/ComputerCraft-Scripts/releases)

| Monitor | Automate | Keep watch |
| :--- | :--- | :--- |
| Energy, tanks, storage, Create stations, and reactors | Restock AE2 or Refined Storage, queue Powah Orb recipes, and route colony deliveries | Run alerts and history in the background. Check Turtle Fleet status and SCADA alarm signals. |

## Quick install

On a CC: Tweaked computer with HTTP enabled, run:

```text
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.3.0-beta.1/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
```

1. **Connect your gear.** Attach a wired modem to each peripheral and enable access. Open **Diagnostics** to see the names your computer can reach.
2. **Pick a display.** Run `igs-control/launcher.lua monitor_0` with your monitor's actual name. A directly attached monitor may be named after its side, such as `right`.
3. **Configure a module.** Run `igs-control/setup.lua` for available templates. For example, `igs-control/setup.lua restock` creates a preview configuration under `/igs-control-data`.

> [!NOTE]
> **0.3.0 Beta 1** targets ATM10 on Minecraft 1.21.1. Lua CI and CraftOS installer tests cover the build. In-world checks for live mod peripherals remain open. Item-moving modules start in preview. [Compatibility and validation](docs/validation.md)

## Find the right module

| I want to… | Open |
| :--- | :--- |
| Check factory status and connected devices | **Control Center**, **Diagnostics** |
| Track FE/t, stored energy, and trends | **Energy**, **Powah**, **Mekanism**, **Factory History** |
| Browse AE2 or RS, organize stock, or check coolant | **Storage**, **Storage / AE2**, **Stockpile**, **Fluid Inventory** |
| Maintain stock or complete configured jobs | **Stockpile Restock**, **Powah Orb Automation**, **Colony** |
| See a stalled line or low inventory | **Factory Alerts**, **Inventory**, **Orb Inventory**, **Apiary / Output** |
| Track trains or turtles | **Create**, **Turtle Fleet** |
| Watch reactor readings and facility alarms | **Reactor**, **Draconic**, **Mekanism SCADA** |

## Leave the factory running

- **Background jobs.** Create a services config with `igs-control/setup.lua services`, then enable the services you need. On an Advanced Computer, `igs-control/services.lua start` opens a background tab.
- **Alerts.** Use `igs-control/setup.lua edit alerts` to select devices and edit thresholds or the private Chat Box recipient. Tap **Log** in Factory Alerts to see recent changes.
- **Startup.** Run `igs-control/setup.lua boot` to add an IGS startup entry. Enable writes in each module's own config when you're ready. [Service and module setup](docs/factory.md)

<details>
<summary>Launcher controls</summary>

Tap the category sidebar or use **Tab** to browse. Tap an app or use the arrow keys and **Enter** to open it. Use **+**, **`*`**, or **F** to manage favorites. Select an unavailable module to see what it requires.

</details>

<details>
<summary>Updates and rollback</summary>

Download the installer from the release you want, using a fresh filename. The installer checks the pinned files and saves the previous program directory at `/igs-control.backup`. Move an existing backup before installing again.

Run `igs-install.lua rollback` to restore the previous copy. An interrupted install can leave `/igs-control.stage`. Your module settings and history are kept under `/igs-control-data`.

</details>

[Changelog](atm10/CHANGELOG.md) · [Upstream credits and licenses](atm10/UPSTREAM-AUDIT.md) · [Validation](docs/validation.md)

Maintained by [Infinite Gaming Servers](https://infinitegamingservers.com/).
