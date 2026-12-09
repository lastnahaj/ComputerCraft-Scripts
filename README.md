# IGS ComputerCraft Scripts

A collection of Lua utilities, dashboards and automation tools maintained by Infinite Gaming Servers for ComputerCraft and CC: Tweaked.

**Version:** 0.1.0 | **Status:** initial development release

## Install in Minecraft

On a CC: Tweaked computer with HTTP enabled, run:

```sh
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/main/installer.lua igs-install.lua
igs-install.lua
igs-scripts/launcher.lua
```

The installer stages and syntax-checks the downloads, then replaces the installation. Existing installations are retained in `igs-scripts.backup`. Move or remove the backup after checking the update before running the installer again. The installer does not touch startup files.

## Script library

| Program | Purpose |
| --- | --- |
| `energy/powah.lua` | Generic FE/Powah energy monitoring with stored energy, capacity, and net change per second |
| `storage/inventory.lua` | Counts items across attached inventories |
| `utilities/peripherals.lua` | Lists attached peripherals and methods |
| `monitors/clock.lua` | Minecraft world time and day |
| `networking/modems.lua` | Wired/wireless modem diagnostics |
| `turtles/status.lua` | Turtle fuel and inventory status |
| `automation/redstone-status.lua` | Reads local redstone input and output levels |

All starter programs are read-only with respect to machines, inventories, and redstone outputs. Energy monitoring is not reactor control. Energy delta measures net change, not separate input and output rates.

## Hardware

Connect machines directly or through wired modems. Right-click wired modems to expose attached peripherals. Advanced monitors support paging by touch; the computer keyboard also supports left/right arrows and Q to exit dashboards. Ctrl+T terminates programs.

For an explicit monitor, run `igs-scripts/energy/powah.lua monitor_0` (replace the name with your actual monitor name). Run `igs-scripts/utilities/peripherals.lua` to discover names, then pass one name to inspect methods.

## Compatibility

Designed for modern CC: Tweaked, including 1.21.1-era modpacks. Generic energy storage requires `getEnergy` and `getEnergyCapacity` (or compatible `getMaxEnergy`). Powah integration depends on the installed mod and exposed peripheral methods. Large energy values may be limited by the underlying peripheral implementation. Inventory results can double-count logical inventories exposed under multiple peripheral names. In-game testing is still required for each modpack.

References: [CC: Tweaked API](https://tweaked.cc/), [energy storage](https://tweaked.cc/generic_peripheral/energy_storage.html), [inventory](https://tweaked.cc/generic_peripheral/inventory.html), [Advanced Peripherals Powah energy cell](https://docs.advanced-peripherals.de/0.8/integrations/powah/energy_cell/).

## Contributing

Use pull requests for additions and bug fixes. Include Minecraft/mod versions, peripheral method lists, setup steps, and expected behavior. Keep new scripts independent of server-specific credentials. See [CONTRIBUTING.md](CONTRIBUTING.md).

[Infinite Gaming Servers](https://infinitegamingservers.com/)
