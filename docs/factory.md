# Factory monitoring and automation

Use the [Operations wizard](operations.md) for graphical settings. For manual configuration, create `/igs-control-data` on the CC: Tweaked computer if it does not exist. Use `igs-control/setup.lua <module>` to copy a template into the data directory, or copy the installed examples manually using the paths below. Setup preserves existing files. Edit the copies in the data directory so suite updates preserve your settings.

See [Factory Intelligence](intelligence.md) for factory.json, manual transfers, planning and CSV reports.

## Stockpile Restock

Copy `/igs-control/stockpile/restock.example.json` to `/igs-control-data/restock.json`. Set targets by item ID and open **Automation → Stockpile Restock**. Pick the ME or RS Bridge attached to the network with the matching crafting patterns.

The example starts in preview. Compare the observed stock to the network before setting `enabled` to `true`. The application must be running to submit jobs. Use one restocker per network.

- `targets` maps item IDs to the desired stored quantity. A target can instead be an object such as `{"minimum":32,"maximum":128,"priority":5,"cooldown":120}`. Below the minimum, request toward the maximum. Higher priorities run first. Cooldown is in seconds. The worker still spaces requests at least a minute apart.
- `batch` caps an individual request. It defaults to 64 and accepts whole numbers from 1 to 1,024.
- Restocking checks the bridge's pattern and active craft status before requesting an item. It submits at most one batch per minute while running. A matching job or a job of unknown identity holds the request. Identifiable jobs for other items can continue. On modern bridges the app also tracks a job it submitted while the bridge is still calculating.
- **Stockpile** accepts the same settings or a flat item map. A blank launcher path uses the saved restock file when available. Restock treats a legacy flat map as preview only.
- Requests are recorded under `/igs-control-data/restock/` before submission. A restarted worker checks for the expected stock increase. If output was consumed immediately or the result is unclear, inspect the queue and use **Updates and recovery → Review restock jobs** only after reconciling the request.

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
| `fluid` | `slot`, `minimum` | Fluid or coolant in the specified tank slot is below the minimum in mB |
| `disconnect` | None | Named peripheral is disconnected |
| `scada` | `side` | A Redstone Relay input is asserted |

An Energy Detector threshold is in FE/t. Other energy devices use their native stored-energy units. See [SCADA relay wiring](scada.md) for signals. Rules show unknown when a required sample is unavailable.

Optional chat is off in the example. Set `chat.enabled`, the Chat Box peripheral, and the recipient's player name. On newer Chat Boxes using the options-table API, set `chat.api` to `"options"`. Alerts notify on activation, with at least 30 seconds between messages. The latest pending transition survives a restart. Set `chat.recovery` to true to request clear messages. Otherwise clearing the condition drops a queued activation. A rule can specify `severity` as `info`, `warning` or `critical`. Acknowledgement affects that activation only.

The **Log** button shows the last 128 triggered or cleared alerts. The log is kept in `/igs-control-data/alert-history.json`. Use `igs-control/setup.lua edit alerts` to edit rules and chat settings from the computer.

[Advanced Peripherals Chat Box](https://docs.advanced-peripherals.de/0.8/peripherals/chat_box/)

## Create Monitoring

Connect supported Train Stations, Speedometers, or Stressometers to the monitor computer's wired peripheral network. Open **Production → Create**. Stations show arrival and presence status, Speedometers show RPM, and Stressometers show stress and capacity.

[Create ComputerCraft integration](https://github.com/Creators-of-Create/Create/wiki/ComputerCraft-Integration)

## Powah Orb Automation

Connect a dedicated ingredient chest, Energizing Orb, and product chest to the same wired network. The Orb must expose `list` and `pushItems`. Use the exposed names from Diagnostics. Keep the Orb exclusive to this program while a queue is running.

Copy `/igs-control/orb.example.json` to `/igs-control-data/orb.json` and open **Automation → Powah Orb Automation**. Each job has a unique `id`, an `ingredients` map, an exact `result` and `resultCount`, and a number of `batches`. Jobs run in file order. Confirm recipes in your pack before enabling writes.

The queue fills one recipe at a time and waits for the result before loading another. It pauses on missing ingredients or a full output. Counts and the active batch are saved in `orb-state.json`. Use a new job ID for a fresh run. If the last ingredient move is uncertain, inspect the Orb and chests before clearing or editing the saved state. Changing the hardware or recipe during an active batch stops that batch.

[CC: Tweaked inventory transfers](https://tweaked.cc/generic_peripheral/inventory.html)

## MineColonies Deliveries

Colony starts in dry-run mode. To enable exports, copy `/igs-control/colony-exporter/delivery.example.json` to `/igs-control-data/colony.json`. Set the ME Bridge, Colony Integrator, and wired output inventory names. The output should be an inventory that feeds your colony delivery path. Set an item allowlist and a cycle limit from 1 to 64.

Use `"legacy"` for a bridge exposing `exportItemToPeripheral(filter, target)` or `"target-first"` for the newer `exportItem(target, filter)` signature. Verify the signature on the installed AP build before enabling it. Use one exporter per delivery inventory. Live delivery pulls from existing ME stock. It leaves crafting to Stockpile Restock or the ME network.

The exporter keeps a per-request ledger and records a pending delivery before each transfer. An unknown transfer result pauses exports. Stop the program and reconcile the pending entry in `/igs-control-data/colony/deliveries.json` against what arrived before clearing it. Keep the ledger when restarting or updating so outstanding requests do not receive duplicate deliveries.

[Legacy ME Bridge guide](https://docs.advanced-peripherals.de/0.7/peripherals/me_bridge/#exportitemtoperipheral) · [Newer storage bridge guide](https://docs.advanced-peripherals.de/0.8/peripherals/base_storage_bridge/#exportitem)

## Factory History

Copy `/igs-control/history.example.json` to `/igs-control-data/history.json` and open **Energy → Factory History**. Configure up to 12 named channels. Use `transfer` for measured FE/t through an Energy Detector, `energy` for a device's stored energy, or `item` for the count of a registry ID in an inventory.

Add optional measured-flow channels to your existing file; use the two entries in [the flow example](examples/history-flow.json) rather than replacing your current channels. Use `fluid-flow` with an AP `fluid_detector` (mB/t) or `chemical-flow` with an AP `gas_detector` (native chemical units/t). Find the exact wired names in **Diagnostics**, then open Factory History from the **Energy** category or run `igs-control/history.lua top`. The standard example, sampling cadence, channel limit and service settings are unchanged.

Each point is the detector's reported transfer during its previous tick, not a rate averaged over time. A measured zero is a valid sample, not a stall alarm. Offline, incompatible and failed reads never add points. The screen separates these conditions from a retained last-valid reading; saved readings older than 65 seconds are marked stale. In a flow trend, `|` marks a break longer than 35 seconds between saved readings, or a clock reversal, and does not say why the gap occurred. Set top-level `retain` to 2 through 720 successful observations per channel. The default is 120. Larger histories need additional disk space for staged writes and previous copies. Item and energy channels report net changes and a time-to-empty estimate from the latest two closely spaced samples when declining.

Keep an existing channel's `id`, device and kind unchanged to preserve its saved series. If you want to measure a different device or quantity, use a new channel ID so histories aren't mixed. Before rolling back to v0.4.0, stop History (and its supervisor if active), back up `history.json`, `history-state.json` and its `.previous` copy, then remove the two newer channel kinds from the older build's active config or restore your pre-upgrade config and state. v0.4.0 does not read the new channel kinds. Keep the upgraded files separately if you want to restore their series later. These readers cannot tell if a replacement detector reuses the same wired name and type, and they never change a transfer limit or other machine setting.

While the dashboard runs, it normally samples at most once every 30 seconds. It restores those samples on restart. The item trend shows net inventory change, which includes items removed downstream.

## Turtle Fleet

On the monitor computer, copy `/igs-control/fleet/example.json` to `/igs-control-data/fleet.json`. Set its modem name and map each turtle's computer ID to a label. Open **System Tools → Turtle Fleet**.

On each turtle, install the suite and run `igs-control/fleet/agent.lua <monitor computer ID> <modem name>`. Leave the agent running in a second tab or alongside the job via `parallel`. It reports fuel and occupied inventory slots every 10 seconds. To report progress, have the turtle job write a JSON file matching `/igs-control/fleet/job.example.json` to `/igs-control-data/turtle-job.json`. The agent leaves the job and hardware controls alone.

A turtle is marked offline after 35 seconds without a report. Use a trusted network. The monitor filters reports by sender ID, and Rednet IDs are unauthenticated.

[CC: Tweaked Rednet](https://tweaked.cc/module/rednet.html) · [Turtle API](https://tweaked.cc/module/turtle.html)

## Background services

See [Local automation write ownership](write-safety.md) for same-computer conflict handling, safe handover and interrupted writes.

Run `igs-control/setup.lua services` and edit `/igs-control-data/services.json`. Enable the runner and each service you want. Restock requires a bridge name in this file. The individual module configurations still determine whether an automation service can move items.

| Command | Use |
| --- | --- |
| `igs-control/services.lua start` | Start a background tab on an Advanced Computer, or start services with the launcher on a basic computer |
| `igs-control/services.lua headless` | Keep a dedicated computer running services |
| `igs-control/services.lua status` | List services and their last status |
| `igs-control/services.lua stop` | Stop the service supervisor |
| `igs-control/setup.lua boot` | Add `/startup/igs-services.lua` to start configured services on reboot |

The runner retries failed applications after 30 seconds. On a basic computer, use **Headless** mode on a dedicated computer if you want the services to keep running after exiting the launcher. Remove the IGS startup entry to disable automatic startup. Restart the runner after editing its services list.

## Alert timing and sensor failures

Use unique rule labels. On a rule, set `delay` for a sustained condition, `repeatSeconds` for reminders (at least 30) and `escalate` for a persistent alarm. Times are in seconds and zero disables each option. Set `dependsOn` to the label of a rule whose raw condition must also be active. Use `warnUnknown` to report unreliable readings.

History stores recent samples and an index in `history-state.json` and older samples in 30-point blocks under `history-blocks/`. Back up both together. Earlier readers only see the recent samples.
