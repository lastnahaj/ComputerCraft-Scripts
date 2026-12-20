# IGS Control Suite • Player handbook

**Connected Factory · v0.8.0**
Infinite Gaming Servers • LastNahaj

This handbook covers all 50 apps in the complete installation. Start on the computer itself. An Advanced Computer with a color screen is the easiest way to learn. Leave the server settings alone. [Install the suite](../README.md#quick-install) first.

## Your first working screen

1. Place an Advanced Computer and open it. Type `cd /`, press Enter, then type `igs-control/launcher.lua`. If you used a disk install, start `/disk/igs-control/launcher.lua` instead. Substitute your actual drive name throughout.
2. Place a chest near the computer. Put one wired modem on the computer and a second on the chest. Join the modems with networking cable. Right-click the chest modem so the chest is shared. Look for a name such as `minecraft:chest_0`. A modem that only links the cable does not share the block behind it.
3. Press **/**, type **Diagnostics**, press **Enter** to apply the search and **Enter** again to open. Check for the chest and its `list` method. A method is an operation the block advertises to Lua. Keep this name, including punctuation and the number.
4. Return to Launcher with **Q**. Clear Find with Escape. Find **Inventory**, select the chest, put five cobblestone inside and wait for refresh. If the amount changes, the wiring works. Try each new machine in the same way.
5. For touch, put an Advanced Monitor above the computer and run `igs-control/launcher.lua top`. For a remote monitor, attach and activate its wired modem and substitute the name from Diagnostics. Make the display larger if controls are clipped. Some apps need more room than the launcher.

**Navigation.** Use arrows, Enter and Back or tap a row. Left and right page through lists. On standard monitor panels, **R** refreshes, **Tab** changes the polling rate, and **S** switches views where offered. Choose the labeled buttons when an app has custom controls. In text fields, use **ABC** for touch typing where available. **Aa** changes case and symbols. Physical keyboard prompts appear on the computer. **Q** inside a text field types a letter. Leave the field first.

**Finding an app.** **R** in Launcher filters by advertised hardware. Clear Ready if an app is missing. **Tab** changes category, **F** stars an app and **O** opens Operations. Recent lists previously opened apps. Create groups in **OPS → Settings → App groups**, add entries and reopen Launcher. A smaller profile may omit the app completely. The command under each heading opens the same launcher route. Keep the two quotes for the terminal or replace them with a monitor name.

## How to configure a module

A module is a group of settings. In **OPS → Settings → Module settings**, select the name in the guide, change values, return to the top of the form and choose **Create from template** or **Save changes**, then confirm. **Duplicate entry** makes another row you can edit. Examples are starting points. Change every example name used by your setup. Use **Find setting or device** in OPS to locate the right section.

You can also create a file from the shell. For example, run these commands one at a time.

~~~text
cd /
igs-control/setup.lua connected
edit /igs-control-data/connected.json
~~~

In the editor, press Ctrl, choose Save and then Exit. JSON uses double quotes around names, commas between entries, and lowercase `true` and `false` without quotes. A key such as `connected.oritech.radius` means the file `connected.json`, then the section `oritech`, then the field `radius`. An item ID such as `minecraft:glass` identifies the material. A peripheral name identifies a particular block. An alias in Operations is only a display label.

For other modules replace `connected` in both commands with the indicated name. Templates are [listed here](../atm10/lib/templates.lua). They preserve existing files. Edit the copies in `/igs-control-data`. Keep only the devices you intend to monitor or control. If a file is invalid, compare punctuation with its template and correct the saved copy. Do not delete delivery or craft records to fix a configuration error.

## Running a worker

A screen normally stops collecting when you close it. A worker continues while its computer runs. First test a screen interactively. For background operation, set up that app's settings, then run `igs-control/setup.lua services`. Open the **services** module. Set the outer `enabled` to true, then enable only the required worker inside `services`. The seven names are `alerts`, `history`, `restock`, `orb`, `colony`, `network` and `operations`. Restock also needs a bridge name. The Operations worker reads **connected** and **factory** settings. The Network worker reads **network**.

~~~text
igs-control/services.lua start
igs-control/services.lua status
~~~

On an Advanced Computer, start opens a background tab. Use `igs-control/services.lua headless` for a dedicated terminal. Check **Coverage → Services** for the last successful sample. Stop with `igs-control/services.lua stop` and verify status before changing settings. Close standalone writers too. A worker fault may delay the next attempt. Inspect **OPS → Updates and recovery → Service and app errors** first.

Only after testing a reboot plan, use `igs-control/setup.lua boot` on a computer drive to opt into startup. To undo that choice, stop the supervisor and move only `/startup/igs-services.lua` to a free name outside startup. Installation itself leaves startup alone.

## Before moving anything

Use one writer per real machine or network. Two different bridge addresses can point at the same storage. Test with cheap items, isolated chests and a lamp. Do not start another writer while a job is pending. If a response is lost, first check the machine, queue and both inventories, then review the matching saved action. An accepted action can continue after you stop the app. Safe Mode blocks new guarded equipment writes on that computer. It cannot control other mods or replace reactor protection. Keep independent machine limits and shutdown circuits.

## App index

- [Apiary | Output](#app-apiary)
- [Backup Manager](#app-backup)
- [Chemical Inventory](#app-chemicals)
- [Colony](#app-colony)
- [Colony Manager](#app-town)
- [Control Center](#app-center)
- [Coverage](#app-coverage)
- [Crafting Center](#app-craft)
- [Create](#app-create)
- [Diagnostics](#app-diagnostics)
- [Digital Miner](#app-miner)
- [Draconic](#app-draconic)
- [Energy](#app-energy)
- [Environment Station](#app-environment)
- [Factory Alerts](#app-alerts)
- [Factory Command Center](#app-command)
- [Factory History](#app-history)
- [Factory Planner](#app-planner)
- [Flow Meters](#app-flow)
- [Fluid Inventory](#app-fluids)
- [Geo Scanner](#app-geo)
- [Inventory](#app-inventory)
- [Logistics Center](#app-logistics)
- [Machine Monitor](#app-machines)
- [Maintenance Center](#app-maintenance)
- [Media Room](#app-media)
- [Mekanism](#app-mekanism)
- [Mekanism SCADA](#app-scada)
- [Network Center](#app-network)
- [Oritech Observatory](#app-oritech)
- [Pocket Companion](#app-pocket)
- [Powah](#app-powah)
- [Powah | Orb Inventory](#app-orb)
- [Powah Orb Automation](#app-orbautomation)
- [Power Grid](#app-grid)
- [Production Analytics](#app-analytics)
- [Production Manager](#app-production)
- [Reactor](#app-reactor)
- [Reactor Control Room](#app-room)
- [Redstone Controller](#app-redstone)
- [Resource Forecasting](#app-forecast)
- [Security Center](#app-security)
- [Site Sensors](#app-sensors)
- [Stockpile](#app-stockpile)
- [Stockpile Restock](#app-restock)
- [Storage](#app-storage)
- [Storage | AE2](#app-ae2)
- [Task Scheduler](#app-scheduler)
- [Turtle Fleet](#app-fleet)
- [Warehouse Manager](#app-warehouse)

<a id="app-apiary"></a>

## Apiary | Output

`igs-control/launcher.lua "" apiary`

Route hive output to a chest and connect its modem. Choose the chest in Apiary Output. Leave a comb inside long enough for the next refresh. If another pipe immediately removes it, pause that pipe for the test. The screen measures exposed inventory and does not inspect individual bees.

<a id="app-backup"></a>

## Backup Manager

`igs-control/launcher.lua "" backup`

Stop workers and close other apps. Open Backup Manager and choose a local snapshot or an attached writable disk with enough space. Choose Verify on the new backup. Restore only on the originating computer after checking free space. Restore keeps current permissions and job records, saves the previous data directory and enters Safe Mode. Pairing keys are excluded from exports. If interrupted, retain all restore and before folders for inspection.

<a id="app-chemicals"></a>

## Chemical Inventory

`igs-control/launcher.lua "" chemicals`

**Track Mekanism chemicals in storage.** Connect a storage bridge that advertises `getChemicals` and can see your chemical storage. A fluid-only tank does not provide this chemical list.

1. Open Chemical Inventory, choose the bridge and find an actual chemical ID. Under **factory → chemicalMinimum** set a threshold such as `{"mekanism:oxygen":1000}`.
2. Refresh and compare the count with the storage terminal. Configured chemicals missing from a successful list are treated as zero.
3. Add a `chemical-stock` History channel with that bridge and ID. A **chemical** alert rule can warn before depletion. For a pipe rate use a Gas Detector and Flow Meters.

Check the reported native units. If the list itself fails, fix the bridge or storage connection before assuming that the chemical is depleted.

<a id="app-colony"></a>

## Colony

`igs-control/launcher.lua "" colony`

Connect a Colony Integrator, ME Bridge and a wired delivery inventory feeding your colony's distribution system. Create **colony**, replace all three names, keep enabled false and review requests. Allow only cheap test items, set the limit to one and optionally set priorityTarget to part of the request target. Enable only after verifying the destination. Check the barrel and delivery history after one request. If interrupted, stop the worker and inspect the delivery ledger before retrying. See [delivery setup](factory.md).

<a id="app-town"></a>

## Colony Manager

`igs-control/launcher.lua "" town`

Place an Advanced Peripherals Colony Integrator inside the intended MineColonies colony and connect a wired modem. Open Colony Manager, select the integrator and verify the colony name and population. Review citizen needs, work orders, requests and recorded deliveries. Population changes are logged while viewed. If data is missing, check colony permissions and location. Delivery requires the separate Colony app.

<a id="app-center"></a>

## Control Center

`igs-control/launcher.lua "" center`

**Get a quick local overview.** Connect a battery, storage bridge or supported reactor port. The computer can still list devices with none of these attached.

1. Open Control Center and cycle through Power, Storage, Fission and Devices using its view control.
2. Select the page relevant to your build. Compare one reading with the machine's own screen.
3. If a page is empty, use Devices to see whether the port is visible, then use Diagnostics to check its methods.

This is a quick overview of the current computer. Use Factory Command Center for reports from other computers or **OPS → Dashboard** to arrange several monitors.

<a id="app-coverage"></a>

## Coverage

`igs-control/launcher.lua "" coverage`

**Check what you can use** before buying more blocks. Leave your machine connected and open Coverage.

1. Review the device count and groups. Dedicated support means an app recognizes the interface. Generic access may expose only an inventory, tank or battery.
2. Switch filters to examine unfamiliar types. Check the same address in Diagnostics to see the exact methods.
3. Open the Services view after starting a worker. Compare enabled status, configuration and sample age. A readable settings file alone does not mean the worker is running.

If an entry is stale, check the physical connection and error log before restarting. A mod can be installed without exposing a usable computer interface.

<a id="app-craft"></a>

## Crafting Center

`igs-control/launcher.lua "" craft`

**Request a specific craft once.** Connect a bridge with `getCraftableItems`, `isCraftable`, `isCrafting` and `craftItem`. Stop any active Restock writer on that bridge before a manual submission.

1. Choose the device, open **Find recipe**, search for a known craftable item and select it.
2. Enter a small quantity from 1 to 1,024. Choose **Review craft**, inspect the item and bridge, then confirm. Cancel returns without submitting. Saved quantities are available from `connected.presets`.
3. Check the task list, available CPU information and latest result. Submitted means the bridge accepted the request. Verify the finished items in storage.

If the pattern is busy or missing, inspect the network's recipe and ingredients. For an uncertain submission check the real queue and stock before choosing **Mark reconciled**. The history keeps recent submissions and decisions.

<a id="app-create"></a>

## Create

`igs-control/launcher.lua "" create`

Attach modems to a Create station, speedometer or stressometer. Check that the gauge is coupled to the shaft being measured. Open Create, compare RPM and stress with the gauge, then bring a train to the station to inspect available schedule information. Add the speedometer and target RPM in factory.lines. A prolonged zero reading can indicate an intentionally stopped line.

<a id="app-diagnostics"></a>

## Diagnostics

`igs-control/launcher.lua "" diagnostics`

**Use this first** when a machine will not appear. You only need the computer. Add one device at a time so you can tell which new entry belongs to it.

1. Open Diagnostics and find the exact name. A block touching the computer may be called `left`, `right`, `top`, `bottom`, `front` or `back`.
2. Choose **Methods**. For a chest look for `list`, for a tank `tanks`, and for a battery `getEnergy`. Wired modems that advertise remote names can show the devices on their network. Recently seen names are historical hints.
3. Choose **Save** to write a timestamped JSON report in `/igs-control-data`. Check names and locations before sharing it.

If you see only the modem, activate the modem on the machine, check the cable and try the machine's supported port. A visible name with no expected method needs a different connection or adapter.

<a id="app-miner"></a>

## Digital Miner

`igs-control/launcher.lua "" miner`

Connect a wired modem to the Mekanism Digital Miner interface. Confirm getState, getToMine and isRunning in Diagnostics. Configure a small mining job on the machine itself, then open Digital Miner and compare state and remaining blocks before and after mining. Check power, filters and output capacity if progress stops.

<a id="app-draconic"></a>

## Draconic

`igs-control/launcher.lua "" draconic`

**Read a Draconic Evolution reactor.** Attach the supported computer adapter to the formed reactor and wire it to the computer. Check Diagnostics for `getReactorInfo`.

1. Open Draconic and verify that the status matches the reactor screen.
2. Compare temperature, field strength, maximum field strength, saturation and fuel conversion where reported. Watch several readings to see the direction of change.
3. If the report disappears, check the adapter connection and the reactor controller directly. An old reading cannot confirm the current field.

This panel supplies no field power, startup, shutdown or automatic control. Use an independently protected reactor setup.

<a id="app-energy"></a>

## Energy

`igs-control/launcher.lua "" energy`

**Check power without changing any settings.** Attach a wired modem directly to a battery or supported energy port. To measure a line, put an Advanced Peripherals Energy Detector in that power path and attach its modem. The cable carrying computer data is separate from the cable carrying power.

1. Check for a stored-energy method or an Energy Detector in Diagnostics, then open Energy. Read the device heading before comparing measurements.
2. Turn on a small consumer and refresh. A battery reports energy held. A detector reports energy transferred per game tick.
3. If a detector reports zero, check that power is moving through that exact route. A full battery can cause an idle line. If the device is missing, try a supported port or monitor an external buffer.

Use Power Grid for several meters and Factory History to retain samples.

<a id="app-environment"></a>

## Environment Station

`igs-control/launcher.lua "" environment`

Wire an Environment Detector and select it in Environment Station. Check the dimension and biome against your location. Compare daylight, sky light, block light and weather after a change. If readings are absent, check for getDimension and getBiome and make sure the detector is in the intended area.

<a id="app-alerts"></a>

## Factory Alerts

`igs-control/launcher.lua "" alerts`

Run `igs-control/setup.lua alerts`. Open the alerts module and give each rule a unique label. For a first test use a disconnect rule for a spare chest, unplug it, watch the condition change and reconnect it. Review the log and acknowledge incidents in OPS. Add a power rule for the collector output with a minimum of 1 and a delay to avoid brief idle alarms. Leave chat disabled until you connect a Chat Box and set the correct recipient. Enable the alerts worker for continuous monitoring. See [rule settings](factory.md).

<a id="app-command"></a>

## Factory Command Center

`igs-control/launcher.lua "" command`

Open Factory Command Center on the computer running your workers. Check disk space, local service health and active alerts. Set up Network Center and enable sharing on each remote computer to add remote summaries. A private or stale peer cannot provide a current factory reading. Acknowledge local alerts through OPS.

<a id="app-history"></a>

## Factory History

`igs-control/launcher.lua "" history`

Connect a meter, tank, inventory or bridge. Run `igs-control/setup.lua history`. In **history → channels** keep one row for your first test. Give it a unique ID, the exact peripheral name and the correct kind. Use `energy` for a battery, `transfer` for an Energy Detector or `item` for stock. For `item`, `fluid-stock` and `chemical-stock`, enter the registry ID in `item`. Run History or its worker. Wait at least 90 seconds and check timestamps. If there is a gap, check sensor type and free space. Keep the index and history blocks together when backing up.

<a id="app-planner"></a>

## Factory Planner

`igs-control/launcher.lua "" planner`

In **factory → plans**, set a label, chest or bridge, product ID, target and ingredients required per unit. For ten glass from sand, set target 10 and one sand per glass. Put two glass in the chest and verify the remaining requirement is eight sand. The app only calculates shortages. Use Production Manager for multiple stages.

<a id="app-flow"></a>

## Flow Meters

`igs-control/launcher.lua "" flow`

**Measure a moving resource.** Use an Advanced Peripherals Energy Detector, Fluid Detector or supported Gas Detector. Place it in the matching transfer path with a source and a destination that can accept the resource. Wire the detector to the computer.

1. In Diagnostics check its type and `getTransferRate`. This app distinguishes types because several detectors use the same method name.
2. Open Flow Meters and compare the displayed rate with a known transfer. Stop the consumer and check whether the rate falls.
3. Add a matching History channel to record the line. Choose `transfer`, `fluid-flow` or `chemical-flow`.

A tank measures quantity and cannot replace a flow meter. A reported zero is a valid sample. A disconnected sensor leaves a gap.

<a id="app-fluids"></a>

## Fluid Inventory

`igs-control/launcher.lua "" fluids`

**Watch tank contents.** Connect a tank with the generic `tanks` method. Put water in it and record the slot number and peripheral name.

1. Open Fluid Inventory once to identify reported tanks. In **fluids**, set a device key and slot threshold, for example `{"fluid_tank_0":{"1":4000}}`. Here 4,000 mB is four standard buckets.
2. Under **connected → tanks**, use the same device and numeric slot and enter its known capacity in mB. Capacity is supplied by you. Verify it against the tank interface.
3. Refresh, remove one bucket and check the amount and percentage. **LOW** appears below the configured minimum. For a retained depletion estimate, add a `fluid-stock` History channel for the fluid ID.

Some tanks omit empty slots. A configured empty slot can still show zero. If the entire tank is unavailable, check its exposed face and modem.

<a id="app-geo"></a>

## Geo Scanner

`igs-control/launcher.lua "" geo`

Connect an Advanced Peripherals Geo Scanner and verify its fuel and cooldown. Select the scanner in Geo Scanner, choose Survey current chunk and confirm the cost. Read ore totals and export a CSV if wanted. A chunk summary does not identify individual coordinates. For a black hole use Oritech Observatory.

<a id="app-inventory"></a>

## Inventory

`igs-control/launcher.lua "" inventory`

**Look inside one chest or machine.** Connect a wired modem to an inventory with `list`. Use the chest from the first exercise.

1. Open Inventory. Select the chest by its exact modem name.
2. Compare item names and counts with the chest. Move a stack by hand and refresh to see the change.
3. If a machine has separate input and output faces, repeat with the output port. You can also route output to a normal chest and monitor that instead.

This screen does not move items. A continually emptied output can look empty between samples. Use a temporary collection chest to test it.

<a id="app-logistics"></a>

## Logistics Center

`igs-control/launcher.lua "" logistics`

**Transfer items between named inventories.** Wire two test chests on the same cable network. Put 12 glass in the first and none in the second. Verify `list` on both plus `pushItems` and `getItemDetail` on the source.

1. In **factory → routes**, set `source` and `destination` to those chest names. Set `item` to `minecraft:glass`, `limit` to 4, `maximum` to 10 and `enabled` to false.
2. Check the source and stored counts in Preview. Enable this route only after verifying direction. Choose **Review move** and confirm the first transfer.
3. Check for eight left and four delivered. With room in both chests, the next two confirmations should move four and two. Each confirmation uses at most one source stack.

If counts change unexpectedly, stop other movers. A lost reply can leave a hold on the involved inventories. Inspect both chests before marking the action reconciled. Unrelated resources can still be used.

<a id="app-machines"></a>

## Machine Monitor

`igs-control/launcher.lua "" machines`

Set **connected → machines** to the exact peripheral, label and stall duration. Set dependsOn to the upstream peripheral or leave it empty. Start the operations worker. Run and stop a test gauge, then compare activity, utilization and downtime. Inventory changes show net throughput. A device without an activity getter can report connection status only.

<a id="app-maintenance"></a>

## Maintenance Center

`igs-control/launcher.lua "" maintenance`

Create **factory** and list machine names and inspection intervals in hours under maintenance. Open Maintenance Center and check each connection. Mark checked only after inspecting that machine. Run the operations worker with **connected** configured for background observation. A disconnected modem counts as downtime even when the machine itself still runs.

<a id="app-media"></a>

## Media Room

`igs-control/launcher.lua "" media`

Connect a speaker. Create `/igs-control-data/media`, import a short DFPWM file there and open Media Room. Choose Scan, select the title and press Enter. Space stops playback. Use A to queue, E to inspect the queue, and Lists for saved playlists, repeat and shuffle. An imported `/igs-control-data/playlist-import.json` is a JSON array of exact catalog titles. If silent, verify speaker connections and the configured speaker list. See [conversion and playback](media.md).

<a id="app-mekanism"></a>

## Mekanism

`igs-control/launcher.lua "" mekanism`

**Follow a Mekanism production line.** Wire a supported Induction Port, turbine valve, reactor adapter or machine interface. Use ports belonging to a formed multiblock.

1. Open Diagnostics and verify the named peripheral. Choose Mekanism and find that heading.
2. Check the available buffer, generation, burn rate or machine activity. Boiler, SPS and evaporation information depends on the methods advertised by that machine.
3. Compare a value with the machine screen. Verify units before combining native energy measurements with FE in Power Grid.

An unformed multiblock or an inventory-only connection can leave process information blank. Consult the in-world controller first. Use Factory Alerts for external alarm lines.

<a id="app-scada"></a>

## Mekanism SCADA

`igs-control/launcher.lua "" scada`

**Read an existing Mekanism SCADA installation.** This app expects redstone annunciator outputs from a separate SCADA system. It does not install a coordinator or replace a PLC. For a bench test, use an isolated relay and lever.

1. Connect a CC:Tweaked Redstone Relay and record its peripheral name. Run a separate signal wire from a known alarm output to a known relay face. The face is relative to the relay.
2. In **scada**, map a signal such as `F_ALARM` to the relay and side. Set a readable label, group and order. The matrix charge channel `F_MATRIX_CHG` uses analog strength 0 to 15.
3. Open Mekanism SCADA. Toggle the test lever and confirm the right row changes. Switch to **Map** to inspect signal paths and **Log** to review up to 64 recorded changes. The reachable count helps distinguish link trouble from an alarm.
4. For notification while the panel is closed, add a separate SCADA rule in Factory Alerts on the same relay face.

A disconnected relay or unavailable input is unknown. Check the original control system before responding. See [SCADA wiring](scada.md).

<a id="app-network"></a>

## Network Center

`igs-control/launcher.lua "" network`

Connect a modem on each computer and run id to record both numbers. Create **network** on each, give each a name and group, enter the modem side and use the same hub ID. Leave coordinate false for monitoring. Pair in Security Center, enable the network configuration and network worker on both machines. Check peer version, age and alarms. Discovery hints alone are untrusted. If stale, check both services, keys, range and chunks.

<a id="app-oritech"></a>

## Oritech Observatory

`igs-control/launcher.lua "" oritech`

**Track an Oritech black hole and power export.** Use an existing Oritech installation. This screen never creates a black hole or operates an accelerator. You can set up the power section without a scanner and survey without a meter.

1. Put one Advanced Peripherals Energy Detector on the combined output of the Tachyon Collectors, before the storage buffer. Put a second detector on the line feeding the accelerator equipment. Keep unrelated generators and consumers off these two measured branches. Give each a wired modem. Wire the battery too if it exposes energy and capacity.
2. Connect an Advanced Peripherals Geo Scanner at a location where it can scan the area. Do not disturb your existing containment. Check that Diagnostics lists `scanBlocks`. A chunk ore count alone cannot locate the core.
3. Create **connected**. Under **oritech**, replace `output`, `feed`, `buffer` and `scanner` with the actual names. Use two different Energy Detectors. Choose a radius from 1 to 16 that your server permits. Start with automatic scans off.
4. Open Oritech Observatory. **Tachyon output** measures the export line. **Accelerator feed** measures equipment demand. **Net** subtracts the second reading from the first. For example, 4,800 FE/t exported and 1,800 FE/t consumed gives +3,000 FE/t. The buffer percentage uses the battery's own reported units.
5. Choose **Scan radius**, review the possible fuel cost and confirm. Read the UTC timestamp. Core positions are **relative to the scanner**. Add each offset to the scanner's coordinates to locate the block. Core, shell and collector counts are separate. A shell on the edge of the survey can be visible while its center is outside.
6. To keep recording with the screen closed, set `monitorPower` true, choose `minimumOutput`, and start the **operations** worker. For automatic surveys, separately set `autoScan` true and choose `interval` in seconds. The minimum is 60 seconds. **Output history** shows up to 60 recent power samples, mean and peak. Set a Factory Alerts power rule on the output detector for optional chat.

**Interpretation.** Zero export can mean full storage, disconnected collection or no production. Unavailable indicates a missing reading. A failed or stale scan proves nothing about the core's present state. Check scanner fuel, cooldown, range, loaded chunks and permissions. This version recognizes `oritech:black_hole_block` and counts recognized shell blocks. No mass, lifetime or internal stability field has been verified. See the [Geo Scanner API](https://docs.advanced-peripherals.de/0.8/peripherals/geo_scanner/) for the scan format.

<a id="app-pocket"></a>

## Pocket Companion

`igs-control/launcher.lua "" pocket`

Install with the pocket profile on an Advanced Pocket Computer with a suitable modem. Check the modem name in Diagnostics. Pair with the factory computer in Security Center and have the factory share its status. Enable the network worker on the pocket and open Pocket Companion. Move within range and check the peer timestamp. This compact view does not send machine commands.

<a id="app-powah"></a>

## Powah

`igs-control/launcher.lua "" powah`

**Monitor Powah power equipment.** Connect a supported Powah generator or energy storage block with a wired modem. If the machine exposes only an inventory, connect a battery or meter on its output as a separate measurement.

1. Look for a Powah type or a recognized reactor type in Diagnostics.
2. Choose Powah and compare the meter or stored-energy reading with the block's interface while a consumer runs.
3. If the profile shows no compatible device, inspect the advertised methods. Use Energy for a generic energy port or Power Grid for an external line meter.

To check items in an Energizing Orb, use Orb Inventory instead. Charging and transferring those items are separate actions.

<a id="app-orb"></a>

## Powah | Orb Inventory

`igs-control/launcher.lua "" orb`

Use a modem on the Energizing Orb if it exposes list, or monitor a connected staging chest. Choose the exact inventory when prompted. Insert a test ingredient manually and check the displayed count. This is an inventory view. Use Powah Orb Automation for transfers.

<a id="app-orbautomation"></a>

## Powah Orb Automation

`igs-control/launcher.lua "" orbAutomation`

Wire separate input, Orb and output inventories. Create **orb**, replace the three names and check the ingredients, result ID and quantity against your pack recipe. Test one batch with enabled false. Supply the Orb's power separately. Enable only after confirming the preview. Check the finished item in the output chest. If interrupted, inspect the Orb and orb-state.json before resuming.

<a id="app-grid"></a>

## Power Grid

`igs-control/launcher.lua "" grid`

**Separate generation, demand and reserves.** Build a test line with a generator, an input Energy Detector, a buffer battery, an output Energy Detector and a consumer. Wire the three measuring points to the computer.

1. Open **factory → grid**. Set the first detector to `supply`, the second to `demand` and the battery to `stored`. Give them the same unit only if they actually use it. Use `factor` 1 for unchanged units. Count each path once.
2. Open Power Grid. With 200 coming in and 150 going out the net should be +50 per tick. A negative balance and measured storage allow an estimated time to empty in ticks.
3. For peak readings and trend lines, make one `transfer` History channel per detector using the exact same names. Run the History worker and allow samples to collect.

An incomplete group cannot give a reliable net reading. Check for duplicate meters, reversed wiring and mismatched units before trusting the balance.

<a id="app-analytics"></a>

## Production Analytics

`igs-control/launcher.lua "" analytics`

Start Factory History first. Change the amount in your test chest and wait for three samples. Open Production Analytics and cycle Range through 5, 30 or 60 minutes or all samples. Read the graph, average, peak and net change. Withdrawals reduce net production. Choose Export to save a timestamped CSV under `/igs-control-data`. If the chart is empty, widen the range and check the History worker.

<a id="app-production"></a>

## Production Manager

`igs-control/launcher.lua "" production`

In **connected → orders**, enter the product, quantity and bridge or chest. In recipes enter output yield and input amounts per batch. Open Production Manager to see reserved materials, batches and missing ingredients. Reservations apply to this calculation. Check that intermediate recipes do not loop. On a bridge, confirm Queue only after reviewing the quantity. Restock must be enabled with acceptOrders for submission. Stop workers before clearing an order.

<a id="app-reactor"></a>

## Reactor

`igs-control/launcher.lua "" reactor`

**View an Extreme Reactors reactor or turbine.** Wire the multiblock's computer port, rather than a random casing. Confirm the reactor is assembled and the controller shows normal readings before connecting IGS.

1. Check for fuel and control-rod readers on a reactor, or rotor speed and last-tick energy on a turbine.
2. Open Reactor. Compare available fuel, temperature, waste, activity, buffer and generation with the machine UI. Leave the screen open through several refreshes to see changes.
3. For a coolant warning, add its exact name and `minCoolant` in **factory → reactors** if a coolant method is present. Use the units shown by that port.

A missing coolant sensor is different from a low reading. This view observes only. Keep independent protection on the machine.

<a id="app-room"></a>

## Reactor Control Room

`igs-control/launcher.lua "" room`

**Compare several reactors in one place.** First get the individual Reactor, Draconic or Mekanism screen working. Connect all supported ports to the same computer.

1. Open Reactor Control Room. Look for a separate heading for each detected reactor. Confirm the names against Diagnostics so two adapters on one machine are not mistaken for two reactors.
2. Leave the view open to collect session trends for fuel and temperature where exposed. Configure minimum coolant in **factory → reactors**. Values use each adapter's native units.
3. Run Factory Alerts for recorded incidents. The incident section includes site-wide alarms, so name rules after the machine they protect.

If the screen says no reactor ports, check capability detection on the individual screen. A generic battery can measure power without revealing a reactor's internal state.

<a id="app-redstone"></a>

## Redstone Controller

`igs-control/launcher.lua "" redstone`

Start with a disconnected test lamp circuit. Set connected.switches to local and the correct computer side, or enter a Redstone Relay name and its side. Keep enabled false and inspect the input and output first. Attach the lamp, enable that switch and confirm Turn on. Check the lamp, then confirm Turn off. Stopping a program does not reset an existing output.

<a id="app-forecast"></a>

## Resource Forecasting

`igs-control/launcher.lua "" forecast`

Record at least three evenly spaced stock or energy samples in Factory History. Drain some of the supply between samples. Open Resource Forecasting and check the rate per minute and estimated remaining minutes. The estimate uses up to ten recent samples. A stock of 80 falling by 40 per minute lasts about two minutes at that rate. Stale samples, gaps and transfer-rate channels do not produce a depletion estimate.

<a id="app-security"></a>

## Security Center

`igs-control/launcher.lua "" security`

Stop workers on both machines. On your PC generate a unique shared key for each pair with `python -c "import secrets; print(secrets.token_hex(32))"`. Keep it private. On each computer's own terminal choose Pair computer, enter the other ID and paste the same 64 hex characters. Share allows status reporting. Grant on the hub permits assignment confirmations. For coordination, map the exact local resource, such as craft:me_bridge_0, to the same logical name on every computer. Set exactly one owner ID on the hub and enable coordinate on all writers. Wait at least 35 seconds after restarting the hub. Test with writes disabled. Safe Mode blocks new local equipment actions. Inspect actual results before clearing any hold.

<a id="app-sensors"></a>

## Site Sensors

`igs-control/launcher.lua "" sensors`

Aim a Block Reader at a block with a visible state, such as a lever, or attach an Environment Detector. Open Site Sensors and inspect the reported block name or environment. Toggle the lever and refresh. If it reads air, check the reader face. Exposed state may omit internal machine progress.

<a id="app-stockpile"></a>

## Stockpile

`igs-control/launcher.lua "" stockpile`

**See shortages without crafting.** Use the bridge from Storage. Create the **restock** module. Leave `enabled` false. For a simple trial set `targets` to `{"minecraft:glass":32}` and put 12 glass in storage.

1. Select the correct bridge. At the target-file prompt press Enter for the saved Restock configuration. If the file is absent the app offers a bundled example.
2. Compare the current count with 32. You should be 20 short. Switch between the complete list and shortages.
3. Add 20 glass manually and refresh. If it still shows a shortage, check the bridge, target path and item ID.

Stockpile is the preview screen. To request crafting automatically, use Stockpile Restock after confirming this preview.

<a id="app-restock"></a>

## Stockpile Restock

`igs-control/launcher.lua "" restock`

**Maintain a stock level.** Start with the Stockpile exercise. The bridge must see a craftable pattern and report crafting status. Test the recipe from the ordinary storage terminal first.

1. Keep `restock.enabled` false. In Module settings open targets, choose a glass target and configure thresholds. Try minimum 16, maximum 32, priority 5 and cooldown 120 seconds. Set `batch` to 8.
2. Open Stockpile Restock, select the bridge and check Preview. Below 16 it can request batches toward 32. A batch cap of eight limits each request. The worker waits at least one minute between submissions.
3. When ready, close the screen, enable Restock explicitly and reopen it. Alternatively configure the Restock worker with that bridge. Observe one small request. Stop and disable it to return to preview.
4. For scheduled or user-queued batches, opt into `acceptOrders` separately. For a dynamic minimum, set a matching item History `channel` and `coverMinutes` on a threshold target. A rising consumption estimate can raise the threshold up to the maximum.

If a pending craft survives restart, inspect the bridge queue and output. Only after verifying the result use **OPS → Updates and recovery → Review restock jobs**. Do not clear an uncertain request to force a retry.

<a id="app-storage"></a>

## Storage

`igs-control/launcher.lua "" storage`

**Browse an AE2 or Refined Storage network.** Attach the matching Advanced Peripherals ME Bridge or RS Bridge to a powered, working storage network. Attach a wired modem on its computer side. Check for `getItems` or `listItems` in Diagnostics.

1. Select the bridge when prompted. On the computer, press Enter for everything or type part of an item name.
2. Use the sort and search controls to locate a known stack. Compare it with the storage terminal. Allow several seconds for a cached reading to refresh.
3. Try another search with an exact registry ID if display names differ.

If a bridge is visible but returns no items, check network power, AE2 channels where needed and access permissions. Check the ordinary terminal before changing anything in IGS.

<a id="app-ae2"></a>

## Storage | AE2

`igs-control/launcher.lua "" ae2`

**Inspect AE2 capacity and crafting activity.** Use an Advanced Peripherals ME Bridge connected to an active AE2 network. This view requires the AE2 bridge type. For an RS Bridge use Storage or Warehouse Manager.

1. Confirm a known stored item in the ME terminal, then open this view. Check whether the bridge reports a connected network.
2. Read item, fluid and chemical capacity where supported. Storage bytes and total item count are different measurements.
3. Start a small known pattern from the ME terminal. Check the crafting and CPU readings, then wait for completion.

A missing chemical or CPU reading may mean the network has no corresponding storage or the adapter lacks that method. Do not treat an unavailable value as zero.

<a id="app-scheduler"></a>

## Task Scheduler

`igs-control/launcher.lua "" scheduler`

In **connected → tasks** start with a disabled inspection. Assign a unique ID, actual peripheral and interval in minutes. Enable that task and start the operations worker. Check the last UTC slot and result. Craft tasks require the Restock queue. Switch tasks require a matching enabled switch. Restrict hours under window. Stop workers and verify the actual outcome before marking an interrupted slot reviewed.

<a id="app-fleet"></a>

## Turtle Fleet

`igs-control/launcher.lua "" fleet`

Install the suite on a turtle and the receiving computer. Attach compatible modems and run `id` on both. Set the receiving computer's **fleet** modem and replace the example turtle IDs with its actual senders. Open Turtle Fleet there. On the turtle set up **turtle-job** and run `igs-control/fleet/agent.lua 12 right`, replacing 12 with the receiver ID and right with the turtle modem. Check fuel, inventory and job progress. Enable GPS only with working GPS hosts. If offline, check modem range and IDs. These reports are informational.

<a id="app-warehouse"></a>

## Warehouse Manager

`igs-control/launcher.lua "" warehouse`

**Find where an item is stored.** Wire two chests and, optionally, an ME or RS Bridge. Put different quantities of glass in each chest.

1. Choose **Search** and enter `glass` or part of a device name. Clear the field to remove the filter.
2. Read the device heading above each result. A chest heading can show filled slots versus slots available. A storage bridge reports its own storage units where available.
3. Put another stack in one chest and choose Refresh. Narrow the search if the results reach the 128-row display limit.

Two bridges on the same network may report the same contents. Avoid adding those amounts together. This is a location browser and never withdraws an item.
