# Factory monitoring and automation

Create `/igs-control-data` on the CC: Tweaked computer if it does not exist. The example JSON files below are installed under `/igs-control`. Copy them into the data directory before editing so suite updates preserve your settings.

## Stockpile Restock

Copy `/igs-control/stockpile/restock.example.json` to `/igs-control-data/restock.json`. Set targets by item ID and open **Automation → Stockpile Restock**. Pick the ME or RS Bridge attached to the network with the matching crafting patterns.

The example starts in preview. Compare the observed stock to the network before setting `enabled` to `true`. The application must be running to submit jobs. Use one restocker per network.

- `targets` maps item IDs to the desired stored quantity.
- `batch` caps an individual request. It defaults to 64 and accepts whole numbers from 1 to 1,024.
- Restocking checks the bridge's pattern and active craft status before requesting an item. It submits at most one batch per minute while running. Bridges exposing a task list pause requests while that list reports active jobs.
- The older **Stockpile** entry still previews the original flat target file.

See the [ME/RS Bridge crafting API](https://docs.advanced-peripherals.de/0.8/peripherals/base_storage_bridge/#crafting) for supported hardware.

## Fluid Inventory

Open **Storage → Fluid Inventory** on a computer connected to the tank peripherals. Generic CC: Tweaked fluid inventories report contents in mB. A pipe or line appears only if it exposes a readable fluid peripheral.

To flag low levels, copy `/igs-control/fluids.example.json` to `/igs-control-data/fluids.json`. Each top-level key is a peripheral name. Inside it, the tank slot number maps to its minimum volume in mB. Configured empty slots show zero after a successful read. A failed read appears as unavailable.

[CC: Tweaked fluid storage API](https://tweaked.cc/generic_peripheral/fluid_storage.html)

## Factory Alerts

Copy `/igs-control/alerts.example.json` to `/igs-control-data/alerts.json`, then open **System Tools → Factory Alerts**. Set a unique label and the exact peripheral name for each rule.

| Rule | Additional fields | Alert condition |
| --- | --- | --- |
| `stock` | `item`, `minimum` | Stored item count is below the minimum |
| `power` | `minimum` | Energy Detector transfer rate or stored energy is below the minimum |
| `disconnect` | None | Named peripheral is disconnected |
| `scada` | `side` | A Redstone Relay input is asserted |

An Energy Detector threshold is in FE/t. Other energy devices use their native stored-energy units. See [SCADA relay wiring](scada.md) for signals. Rules show unknown when a required sample is unavailable.

Optional chat is off in the example. Set `chat.enabled`, the Chat Box peripheral, and the recipient's player name. On newer Chat Boxes using the options-table API, set `chat.api` to `"options"`. Alerts notify on activation, with at least 30 seconds between messages. An alert that clears before its queued message is sent drops out of the queue.

[Advanced Peripherals Chat Box](https://docs.advanced-peripherals.de/0.8/peripherals/chat_box/)

## Create Monitoring

Connect supported Train Stations, Speedometers, or Stressometers to the monitor computer's wired peripheral network. Open **Production → Create**. Stations show arrival and presence status, Speedometers show RPM, and Stressometers show stress and capacity.

[Create ComputerCraft integration](https://github.com/Creators-of-Create/Create/wiki/ComputerCraft-Integration)
