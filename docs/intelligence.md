# Factory Intelligence

Open **Diagnostics** and record the names and methods of the devices you can reach. In Launcher, press **/** to search by app name. For direct launch, run `igs-control/intelligence.lua "" town`. Replace `town` with an ID below. For a monitor use its name in the first argument, for example `igs-control/intelligence.lua monitor_0 grid`.

| App | ID | What it uses |
| --- | --- | --- |
| Colony Manager | `town` | [Colony Integrator](https://docs.advanced-peripherals.de/0.8/peripherals/colony_integrator/) for citizen needs, happiness, work orders and threats. Read only. Colony remains the separate exporter. |
| Crafting Center | `craft` | Search craftable items on a [storage bridge](https://docs.advanced-peripherals.de/0.8/peripherals/base_storage_bridge/). Check active jobs and CPU status where supported. Review the bridge, item and quantity before confirming a single request of 1 to 1,024 items. |
| Chemical Inventory | `chemicals` | A bridge exposing `getChemicals`. Set warning levels in `chemicalMinimum`. Add a History channel of type `chemical-stock` with the chemical ID in `item` for trends. |
| Power Grid | `grid` | Configure supply and demand Energy Detectors and stored energy buffers. Totals are grouped by unit. A missing meter can make the balance incomplete. |
| Production Analytics | `analytics` | Run History first. Tap Range for the last 5, 30 or 60 minutes or all retained samples. Compare peaks and averages, inspect the graph or export displayed samples to `/igs-control-data/production-*.csv`. Net stock change includes any deliveries and withdrawals. |
| Maintenance Center | `maintenance` | Set inspection intervals in hours. Review disconnections, repeated errors and due checks. Confirm an inspection after doing it. Downtime is approximate because the app only observes connections while open. |
| Logistics Center | `logistics` | Two named [wired inventories](https://tweaked.cc/generic_peripheral/inventory.html). Review the route and confirm one transfer at a time. |
| Geo Scanner | `geo` | Confirm a current-chunk survey with a [Geo Scanner](https://docs.advanced-peripherals.de/0.8/peripherals/geo_scanner/) supporting `chunkAnalyze`. Check fuel first. Export the result to `/igs-control-data/ores-*.csv`. |
| Environment Station | `environment` | Environment Detector for dimension, biome, time, weather and available light readings. |
| Factory Planner | `planner` | Set a target and materials per finished unit in `plans`. The app compares these with inventory or bridge stock. Supply your own recipe ratios for your modpack. Planning leaves stock untouched. |

## Set up a factory

Stop affected workers. Open **OPS → Settings → Module settings → factory** or run `igs-control/setup.lua factory` and edit `/igs-control-data/factory.json`. Replace the [example devices](../atm10/factory.example.json) with the actual peripheral names. Keep an untouched copy of your previous settings.

- In `grid`, use `supply` or `demand` for transfer rates and `stored` for buffers. Set the numeric `factor` and `unit` consistently. Count a shared network only once.
- Set the desired RPM and label per Create gauge in `lines`. Check zero speed and stress alongside the line target. Configure `minCoolant` per reactor in `reactors`. Review recent readings on the equipment screens. Keep independent protection on the machines.
- Use `cacheSeconds` for reusable read-only stock snapshots (0 to 30 seconds, default 5). Set `eventLimit` and `logLimit` to bound the notification journal and error log. Defaults are 128 and 32, with maxima of 512 and 256. CSV files are separate. Move saved exports off the computer to reclaim space.
- For SCADA, use the signal map to check binding order and labels. The timeline shows up to 64 observed changes in the current session. For Fleet, record a descriptive `location` in the assignment and set `lowFuel` for warnings. Locations are operator provided.

## Move items safely

New routes start disabled. Set `source`, `destination`, an exact `item` ID, a per-move `limit` of at most 1,024 and a destination `maximum`. Verify the inventories before setting `enabled` to true. Each confirmation takes at most one matching stack. Another machine can change the destination between the count and the move. Keep a single writer per resource across computers.

Crafting Center and Logistics Center save intent in `/igs-control-data/dispatch.json` before calling the device. If a response is lost, inspect the actual inventory and craft queue. Use **Mark reconciled** only after determining the outcome. This clears the hold without replaying the action. Review any [pending restock](write-safety.md) separately.

## Compatibility

The reference pack contains Mekanism 10.7.19.85 and PneumaticCraft 8.2.24. The energy reader also checks advertised boiler, SPS, evaporation and pressure methods. For Productive Bees, Mystical Agriculture, Industrial Foregoing and Powah, check which inventories, tanks or energy methods are exposed. Availability depends on the block and adapter. See [validation](validation.md) for the distinction between inspected APIs, simulated devices and live hardware.
