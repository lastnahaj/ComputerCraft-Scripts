# Control Suite | application and command reference

Copyright © 2026 Infinite Gaming Servers. By LastNahaj. Individual upstream licenses and attribution are retained beside the relevant adaptations.

[Factory Operations](operations.md) opens from the launcher with **O**, or via `operations.lua [monitor] [kiosk]`. Start guided setup with `setup.lua wizard`.

Version **0.6.0** exposes **27** Launcher entries, including five marked additions to beta. Install the matched v0.6.0 build; the historical beta installer does not include those five. This reference records shipped behavior, not blanket certification of every ATM10 peripheral. Match the actual types and methods under Diagnostics before assuming a reader is available.

**Key:** Read only means no item transfer or machine controls. Local files means the app can persist data on the ComputerCraft computer. External output means player chat, rednet, speaker playback or a configured HTTPS fetch. Preview means a configured write feature exists but is not active by default.

## System Tools

| Launcher item | Script under `igs-control/` | What you can do | Requirements and effects |
|---|---|---|---|
| **IGS Control Center** | `control-center.lua [monitor]` | Switch between Power, Storage, Fission and Devices for an overview. | No particular machine required to open; each view uses only advertised local/wired capability. Read only. Missing/unsuccessful readings do not establish zero production. |
| **IGS Diagnostics** | `diagnostics.lua [monitor]` | Inspect a connected device's exact name and type. Turn on Methods to expose its advertised method names. | Any CC computer; visible peripherals only. Read only discovery, not a proof that a method or machine works. |
| **IGS Factory Alerts** | `alerts.lua [monitor] [config]` | Monitor configured item, energy, fluid and machine signals; inspect recent active/cleared alerts. | `alerts.json` names exact devices. History written locally. Optional Chat Box notification is off by default and targets a configured player. It does not move items or control a machine. |
| **IGS Turtle Fleet** | `fleet/monitor.lua [monitor] [config]` | Receive status/fuel and occupied-slot telemetry from configured turtle computer IDs. | Modem, matching `fleet.json` and running agent per turtle. Receives bounded telemetry; no remote turtle motion, mining or task commands. Rednet is not access control or a substitute for network isolation. |
| **IGS Coverage** · New in 0.4 | `coverage.lua [monitor]` | Group visible types into dedicated, generic and review routes. | No machine required. The survey reads names, types and method names, not machine internals. Services mode shows configuration separately from the current worker state and last valid sample. |
| **IGS Site Sensors** · New in 0.4 | `worksite.lua [monitor] sensors` | Read reader-facing block ID and selected block-state properties, or dimension, biome, weather and light. | AP Block Reader or Environment Detector. Read only; no block entity data, player lists or entity scans. |

## Energy and reactor telemetry

| Launcher item | Script | What you can do | Requirements and effects |
|---|---|---|---|
| **IGS Energy** | `power-monitor.lua [monitor] all` | Inspect stored FE, capacity/fill, detector rates and available power/reactor telemetry. | Exposed energy/capacity, supported energy detector or matching power device. Read only. Stored FE and FE/t answer different questions. |
| **IGS Powah** | `power-monitor.lua [monitor] powah` | Focus power readings on visible devices that match the Powah profile. | Supported Powah/uraninite reactor type/name and available getters. Read only. Not the Orb recipe automation. |
| **IGS Mekanism** | `power-monitor.lua [monitor] mekanism` | Focus on discovered Mekanism fission/fusion, turbine or induction energy-related telemetry. | Matching type/methods on the formed multiblock; read only. Unavailable values are not a safety verdict. |
| **IGS Factory History** | `history.lua [monitor] [config]` | Save and display trends from up to 12 configured stored-energy, energy-transfer, fluid-flow, chemical-flow or item-count channels. | [Configure History](factory.md#factory-history) with the exact peripheral names and supported types. Writes a local retained history file; no control commands. Can run through Services. |
| **IGS Mekanism SCADA** | `scada/monitor.lua [monitor] [config]` | Show configured annunciator redstone inputs, including facility alarms, PLC access/timeout and reactor activity. | Map real annunciator wires in `scada.json`. Read only inputs; not an upstream SCADA installer, PLC or reactor controller. |
| **IGS Reactor** | `extreme-reactors/monitor.lua [monitor]` | View fuel, waste, temperatures, active state and available FE/t/buffer/rotor readings. | Extreme Reactors port advertising the required reactor or turbine methods. Read only. Upstream automation and shutdown writes are not included. |
| **IGS Draconic** | `draconic-monitor/monitor.lua [monitor]` | See status, native temperature, field, saturation, fuel conversion and production readings. | Local wired device exposing `getReactorInfo`. Read only. No inferred safe operating values, broadcasts or command computer output. |

## Storage, automation and production

| Launcher item | Script | What you can do | Requirements and effects |
|---|---|---|---|
| **IGS Storage** | `storage-browser.lua <bridge> [monitor] [search]` | Browse, search and sort item amounts from a connected storage network. | A readable ME/RS bridge supporting `getItems` or `listItems`. Read only; the Launcher prompts for search on the computer terminal. |
| **IGS Storage \| AE2** | `ae2-monitor/monitor.lua [monitor]` | View AE2 item/fluid/chemical storage, bound device status, energy and available task/CPU information. | Advanced Peripherals ME Bridge and the advertised sample methods. Read only. A second detected monitor can be used for crafting activity; validate your display layout. |
| **IGS Fluid Inventory** | `fluids.lua [monitor] [config]` | Read available tank slots and flag configured low-volume levels; report unavailable devices separately. | An exposed tank getter and optional per-peripheral thresholds in `fluids.json`. Read only. |
| **IGS Stockpile** | `stockpile/preview.lua <bridge> <targets JSON> [monitor]` | Compare current counts against target JSON; toggle between all targets and stock under 95% of target. | Readable bridge plus target file. Read only. A blank path uses saved Restock targets, falling back to the example. Flat target files also work. |
| **IGS Stockpile Restock** | `stockpile/restock.lua <bridge> [monitor] [config]` | Preview configured stock deficits and, when enabled, request batches for available recipes. | ME/RS bridge must provide craftability and active crafting evidence. Preview by default. Explicit config enables craft requests and limits submissions in the current worker to at most one batch/minute; pending crafts survive restarts. |
| **IGS Colony** | `colony-exporter/exporter.lua [monitor]` | Preview MineColonies requests; optionally deliver allowlisted stocked items to the configured output inventory; live delivery does not submit crafts. | A readable ME Bridge and Colony Integrator `getRequests`; live delivery also needs exact destination, allowlist and cycle limit. Preview by default. Preserve delivery ledger; reconcile pending transfer before retrying. |
| **IGS Powah Orb Automation** | `orb-automation.lua [monitor] [config]` | Preview queued recipes; with explicit enablement load ingredients, wait for the result and move it to output. | Correct powered Orb, monitored source/output inventories and known recipe counts. Starts as preview. Writes local batch state when active. Reconcile unresolved transfers physically before clearing state. |
| **IGS Powah \| Orb Inventory** | `inventory-monitor.lua <inventory> [monitor] orb` | Read exposed slots, quantities and changes from an inventory used for Orb materials/output. | Generic inventory `list` required; `size` optional. Read only alias, not a recipe or intrinsic Orb API. |
| **IGS Apiary \| Output** | `inventory-monitor.lua <inventory> [monitor] apiary` | Read exposed hive output and inventory changes. | Generic inventory `list`; attach the right output side. Read only alias, not an individual-bee reader. |
| **IGS Inventory** | `inventory-monitor.lua <inventory> [monitor]` | Read any exposed compatible inventory and see changes between successful samples. | Generic inventory `list`, optional `size`. Read only. |
| **IGS Create** | `create-monitor.lua [monitor]` | Read Train Station name/presence, Speedometer readings and Stressometer load/capacity where supported. | Station or exact matching gauge APIs. Read only. Does not schedule trains or operate machinery. |
| **IGS Digital Miner** · New in 0.4 | `worksite.lua [monitor] miner` | Read search stage, running flag, search/remaining count and available mining settings. | Wired Mekanism Digital Miner type and methods. Read only. SEARCHING counts found so far; FINISHED is end of search, not necessarily end of mining. |
| **IGS Flow Meters** · New in 0.4 | `worksite.lua [monitor] flow` | Read last-tick transferred amount, device limit and native fluid/chemical/energy units. | Matching AP Fluid Detector, Gas Detector or Energy Detector. Read only. Zero from one sample does not prove a stall. |

## Media

| Launcher item | Script | What you can do | Requirements and effects |
|---|---|---|---|
| **IGS Media Room** · New in 0.4 | `media.lua [monitor]` | Play local IGSV1 movies with optional DFPWM audio or standalone DFPWM tracks. Search titles, play one item or explicitly start a bounded session queue, adjust volume, scan for files/devices or stop using touch or keyboard controls. | Movies require a color display that fits the exported dimensions plus controls (26×12 for the bundled sample). Audio requires a reachable allowed speaker. Local files first. Optional authorized direct HTTPS media URLs; no caching or arbitrary Lua downloads. Audible playback is an external output. No YouTube/MP4 input, Smart Glasses or pocket control. |

## Other supported command entry points

These are not all launcher cards. Direct launches come from the same installed version as the relevant app above. `[monitor]` means the wired peripheral name, the attached side such as `top`, or the terminal when omitted. Use the Launcher when an app has several positional arguments.

| Command | What changes | Use |
|---|---|---|
| `install.lua` | Installs or updates the files pinned to this version using HTTP; `rollback` restores a saved previous program directory. | Use the official tagged installer and review incompatibility warnings; keep the persistent data directory outside installed app files. |
| `launcher.lua [monitor]` | Runs the menu; remembers its display/preferences locally. | [Search and filter apps](launcher-discovery.md), open a category or use a compact numbered list on a small monitor. Diagnostics tells you whether the desired device is visible. |
| `setup.lua [module]` | Copies a packaged example to `/igs-control-data` if the target is absent. | Use `setup.lua restock`, `setup.lua fluids` or another listed template. No active automation is enabled just by copying an example. |
| `setup.lua edit alerts` / `alert-settings.lua` | Edits local alert rules and Chat Box options. | Choose actual device names and a valid private recipient before enabling messages. |
| `setup.lua boot` | Creates one `/startup/igs-services.lua` if absent. | Opt-in startup. The services and individual write settings still govern behavior after boot. Remove just this entry to stop future auto-start. |
| `services.lua start / headless / status / stop` | Runs only configured alert/history/restock/Orb/colony services. Some module configurations also permit external writes. | `start` can use an Advanced Computer tab; `headless` is for a dedicated computer. Restart after editing services. Use status to check [local write ownership](write-safety.md), and preserve local logs and in-flight batch data. |
| `fleet/agent.lua <receiver computer ID> <modem> [job file]` | Sends fuel/slot/progress telemetry over configured rednet; does not read instructions from the monitor. | Run on an existing turtle alongside its job. A job may update the optional local JSON progress file. |
| `worksite.lua [monitor]` · New in 0.4 | Same read-only Worksite script, without locking to a reader category. | Cycle available Digital Miner, detector and sensor devices. Compatible direct `miner`, `flow` and `sensors` arguments allow explicit categories. |
| `tools/media_encode.py` · new source utility | Converts local authorized audio/video to IGSV1 and DFPWM files on a normal computer. | Python 3.9+ and FFmpeg/ffprobe 5.1+ with DFPWM encoding. Not a CraftOS command or a streaming downloader. |

### Existing installations

- Coverage remains at `igs-control/coverage.lua [monitor]`. Press **S** or tap the button labeled with the next mode to cycle through **All**, **Review**, **Generic** and **Services**. This view reads configured intent and worker status separately. It does not change worker state or migrate configuration.
- The existing Restock, Orb, History, Alerts, Colony, Media Room and Worksite command paths retain their positional arguments. `services.lua status`, `start`, `stop` and `headless` stay available. Use the narrow existing app if you only need one panel.
- Leaving `speakers` out preserves speaker discovery. If you intentionally configure speakers, fix or remove an invalid list rather than expecting it to discover a different speaker. This avoids output to an unintended device.

Shared files under `lib/`, `fleet/protocol.lua` and `*.example.json` are runtime components or templates, not programs to start on their own. External upstream fetch/build tools stay separate from IGS game entry points. Preserve their own notices and documented scope.
