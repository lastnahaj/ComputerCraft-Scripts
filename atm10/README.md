# ATM10 Control Center

Early development build for the supplied All the Mods 10 mod list, using CC: Tweaked and Advanced Peripherals. No extra mods required for the supported screens, provided their peripherals are enabled in the server configuration.

## Install

```sh
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/main/atm10/control-center.lua atm10.lua
atm10.lua
```

For a monitor, use `atm10.lua monitor_0` (substitute your monitor's peripheral name). A directly attached monitor can be addressed by its side. Use a wired modem network to connect remote devices, and enable each wired modem.

## Controls

- Number keys 1–4 select Power, Storage, Fission, and Devices.
- Tab cycles pages; left/right selects a device; up/down scrolls.
- On an advanced monitor, touch the bottom navigation row: left third cycles tabs, middle third cycles devices, right third scrolls.
- Q on the computer exits. Ctrl+T terminates.
- Device telemetry refreshes every five seconds.

## Features

- Power: generic energy buffer and Powah reactor fuel, carbon, redstone, temperature and running state.
- Storage: ME/RS bridge availability, energy telemetry and internal item storage capacity when exposed. No automatic full-network item scanning.
- Fission: Mekanism reactor status, temperature, reported damage, actual burn rate, fuel, coolant and waste.
- Devices: inspect peripheral types and exposed method names.
- Missing or failing API values display N/A.

This application only reads machine state. It does not start reactors, alter burn rates, transfer items, request crafts, or emit redstone. It is not a reactor safety system. Energy units follow the peripheral API, and a buffer is not a measurement of production or consumption. Exact mod versions were not included in the supplied list; test in-game before relying on telemetry.

## Next development priorities

1. Dedicated Powah dashboard with individual device history and explicitly measured generation/consumption.
2. ME/RS searchable inventory and crafting monitor with configurable polling.
3. Mekanism fission, fusion, induction and turbine pages.
4. Extreme Reactors and Draconic Evolution telemetry after API verification.
5. Create, Industrial Foregoing, Productive Bees and Mystical Agriculture production monitoring via supported machines or output inventories.
6. Energy Detector-based throughput measurement and configurable local alerts.

## API references

- https://tweaked.cc/mc-1.21.x/generic_peripheral/energy_storage.html
- https://docs.advanced-peripherals.de/0.8/integrations/powah/reactor/
- https://docs.advanced-peripherals.de/0.7/guides/storage_system_functions/
- https://mekanism.github.io/computer_data/10.7.0.html
- https://wiki.aidancbrady.com/wiki/Fission_Reactor_Logic_Adapter
