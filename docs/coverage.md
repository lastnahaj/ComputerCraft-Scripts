# ATM10 8.7 | Control Suite coverage

Copyright © 2026 Infinite Gaming Servers. IGS project by LastNahaj.

**Start here:** open **System Tools → Coverage**. It groups currently visible peripherals, not installed mods. Select **Review** for unfamiliar types or **Generic** for inventory, tank or energy access without a dedicated match. In **Diagnostics → Methods**, check the same device by name. A panel match indicates advertised methods, not verified behavior, valid permissions or a complete setup. A missing device may have an inactive wired modem, be unloaded, be on a different network, have no peripheral, or be disabled by server configuration.

## New read-only panels

| Panel | Connect | What the reading means |
| --- | --- | --- |
| Resource Production → Digital Miner | Mekanism Digital Miner | Search stage, running flag, count, radius, Y range, silk touch and auto-eject/pull flags. During SEARCHING the count is **found so far**. FINISHED means the search is done, not that the miner has stopped. No count on a search transition. |
| Resource Production → Flow Meters | AP Fluid, Gas or Energy Detector | Last tick's transferred amount, configured limit and device maximum. Fluid mB/t, chemical native units/t, energy FE/t. A sampled zero is not proof of a stall. Last ID may persist after flow stops. Offered ID may differ or be absent. |
| System Tools → Site Sensors | AP Block Reader or Environment Detector | Reader-facing block ID and sorted scalar block state only, never block entity data. Dimension, biome, rain/thunder and light readings from the environment sensor. Light is sampled one block above the sensor. No player/entity scans. |
| System Tools → Coverage | No device required | Scans advertised types and method names only. Prioritizes unmapped devices; first matching dedicated route wins. Lists common generic routes for others. No inventory, tank or machine probe during the survey. |

Use **DEVICE** or **S** to cycle sorted devices. Each refresh polls one selected device. **SCAN** or **R** refreshes the view, **RATE** or **Tab** changes the interval. Arrow keys and touch arrows scroll the current page. **Q** exits. Sensors start at 10 seconds; Coverage at 30. A missing reading is N/A, not a fabricated zero. If the selected name/type disappears, the view stays offline until it returns or you select another device. A replacement using the same type and network name cannot be distinguished from the original.

Direct launch with a top monitor:

```text
igs-control/coverage.lua top
igs-control/worksite.lua top miner
igs-control/worksite.lua top flow
igs-control/worksite.lua top sensors
```

Run `igs-control/worksite.lua` with no arguments to cycle supported types on the terminal. These readers need no new settings or machine write permissions.

## Service readiness

In Coverage, select **Services** after **Review** and **Generic**; the `S` key cycles the same views. **Worker** is the observed state on this computer; **Supervisor** describes the current `services.json`, while **Module config** separately shows readily readable settings, preview, an explicit write request, or the first read error. Changing a file is not the same as restarting its supervisor. Nothing in this view starts a service, runs a device method, sends chat or moves an item.

- **Running** means the worker has published a valid recent snapshot, not that every monitored channel or connected machine is healthy. Check its app rows for channel warnings. **No sample** means the worker has not published any valid sample yet.
- **Stale** is older than twice the worker polling interval plus five seconds. **Fault** shows why the last update failed. The foreground worker view can retain the last successful snapshot with its original age; the failed check never refreshes that age.
- **Binding mismatch** means the foreground command, or configured Restock connection on the Services page, is asking for a different bridge or configuration than the worker is observing. The wrong worker's measurements are never shown. Review the wired address and configuration, then restart the intended worker if necessary.
- **Stopped** means there is no matching worker here. An already-open observer does not turn into an automation process: exit and explicitly reopen an app if you want it to run standalone. Do not run two standalone processes or start a supervisor while a standalone worker is already operating the same writable equipment.

The command `igs-control/services.lua status` reports the same worker results on the terminal. It is safe to read, but starting the supervisor or enabling write settings is a separate action.

## Pack and integration audit

Baseline: [CurseForge 10130060](https://www.curseforge.com/minecraft/modpacks/all-the-mods-10/files/10130060), [pack team 8.7 changelog](https://github.com/AllTheMods/ATM-10/blob/4a951b446ff316bfe98072045d97af6a2f0088fd/CHANGELOG.md) and [same release's Crash Assistant inventory](https://github.com/AllTheMods/ATM-10/blob/4a951b446ff316bfe98072045d97af6a2f0088fd/config/crash_assistant/modlist.json). The inventory, not the binary CurseForge manifest or live server, was used for the file comparison. Its 497 records include 494 JAR filenames, a loader, a resource pack and a data pack. This is **not** a count of active mods. [Full filename triage](atm10-8.7-index.txt) distinguishes reviewed families from unreviewed entries.

The pack reference is Minecraft 1.21.1 / NeoForge 21.1.268. Its inventory lists both CC:Tweaked **1.113.1** and **1.120.2**. The [suite's inspected profile](validation.md) reports **1.120.2** in its launch log. Verify the active version on the actual server, not from the two filenames; do not install both. The [pack's CC server config](https://github.com/AllTheMods/ATM-10/blob/4a951b446ff316bfe98072045d97af6a2f0088fd/config/computercraft-server.toml) lists no disabled generic method groups and a 1,000,000-byte computer limit. Live settings may differ. None of this requires a new Minecraft client mod.

| Pack family | Suite path / gap | Verification still required |
| --- | --- | --- |
| CC:Tweaked | Existing launcher, Diagnostics, Control Center, services, history, fleet and SCADA; new Coverage | [Discovery](https://tweaked.cc/module/peripheral.html) is local/wired. Wireless modems alone do not expose remote machines. Validate network names, monitor size, permissions and unload behavior. |
| Advanced Peripherals 0.8.2a | New fluid/gas lines, block states and environment. Energy Detector already had an Energy panel. Existing Chat Box, colony and storage support. | Check enabled blocks and orientations. No dedicated Geo Scanner, Distance Detector, inventory manager or player detector panels. No generic method fallback can reproduce their semantics. |
| Mekanism + Generators 10.7.19.85 | New Digital Miner. Existing Mekanism/Power panels and SCADA annunciator path. | Check real base-block connection, formation and return types. SCADA relay input is not a PLC or reactor safety system. |
| AE2 19.2.20 / Refined Storage 2.0.9 | Existing AP ME / RS bridge path for storage, stockpile and opt-in restock. | Check bridge online state, pattern availability and recipe overrides. Extension cards do not imply separate peripherals. |
| MineColonies 1.1.1435 | Existing Colony Integrator + ME Bridge. | Preview requests first; exposed destination is separately required for live delivery. |
| Create 6.0.10 | Existing station, Speedometer and Stressometer views. | Check actual type and train/gauge data; not coverage of every kinetic block. |
| Powah 6.2.10 / Productive Bees 13.14.0 | Existing power and Orb paths. Apiary / Output inspects an exposed inventory, not individual bees. | Check exact inventory side and recipes on a test setup. Do not infer an intrinsic hive API. |
| Extreme Reactors 2.4.28 / Draconic Evolution 3.1.4.633 | Existing dedicated reactor readers. | Verify actual ports and method names. Existing mock readings are not a live port certification. |
| Modern Industrialization, Ender IO, Industrial Foregoing, Oritech, Environmental Tech, Functional Storage, Sophisticated Storage, Integrated Dynamics, Flux Networks and other production mods | No new dedicated adapters. Check [inventory](https://tweaked.cc/generic_peripheral/inventory.html), [fluid](https://tweaked.cc/generic_peripheral/fluid_storage.html) and [energy](https://tweaked.cc/generic_peripheral/energy_storage.html) per exposed face. | Generic access is conditional, not proven. A Block Reader can provide visible state where no direct machine API is exposed, not hidden progress, recipes or internal channels. |
| Ars Contrôle, More Red CCT Compat, PneumaticCraft, Immersive Engineering, SFM | No dedicated suite app established. | Capture actual types/methods before creating adapters. Bundled signals, scripting or integration mods are not evidence that every attached machine is a CC peripheral. |
| [Iris](https://github.com/IrisShaders/Iris), [Sodium](https://github.com/CaffeineMC/sodium), resource packs and loader metadata | No applicable server-side CC machine API for client rendering, textures or loader metadata. | No machine panel needed for these functions. All other unreviewed entries remain unknown, not unsupported. |

### Source contracts used for the new readers

- [AP 0.8.2a peripheral declarations](https://github.com/IntelligenceModding/AdvancedPeripherals/tree/e3b0c0920954f9b683e2fc0a04813394a21e0306/src/main/java/de/srendi/advancedperipherals/common/addons/computercraft/peripheral): `fluid_detector`, `gas_detector`, `energy_detector`, `block_reader`, `environment_detector`. The base detector exports the exact spelling `getLastTransferedId`; [tick accounting](https://github.com/IntelligenceModding/AdvancedPeripherals/blob/e3b0c0920954f9b683e2fc0a04813394a21e0306/src/main/java/de/srendi/advancedperipherals/common/blocks/base/BaseDetectorEntity.java) and [block state schema](https://github.com/IntelligenceModding/AdvancedPeripherals/blob/e3b0c0920954f9b683e2fc0a04813394a21e0306/src/main/java/de/srendi/advancedperipherals/common/util/LuaConverter.java) are separate from inventory/NBT. The environment detector's enable check in this tag references the Energy Detector setting; check Diagnostics rather than relying on block presence.
- [Mekanism 10.7.19.85 type registration](https://github.com/mekanism/Mekanism/blob/a00109e4856fd38b9c5b3dd7f22ce4a59cd65a80/src/main/java/mekanism/common/registries/MekanismBlockTypes.java) and [Digital Miner methods](https://github.com/mekanism/Mekanism/blob/a00109e4856fd38b9c5b3dd7f22ce4a59cd65a80/src/main/java/mekanism/common/tile/machine/TileEntityDigitalMiner.java): exact type `digitalMiner` plus `getState`, `getToMine` and `isRunning`. Optional settings are read only when present. [Search states](https://github.com/mekanism/Mekanism/blob/a00109e4856fd38b9c5b3dd7f22ce4a59cd65a80/src/main/java/mekanism/common/content/miner/ThreadMinerSearch.java) are converted using their [enum names](https://github.com/mekanism/Mekanism/blob/a00109e4856fd38b9c5b3dd7f22ce4a59cd65a80/src/main/java/mekanism/common/integration/computer/BaseComputerHelper.java).

## Acceptance checks

1. In a disposable world, compare **Coverage** with **Diagnostics**. Confirm one unfamiliar device goes to Review and a chest appears as generic. An intended machine that is invisible cannot be discovered by either screen.
2. Compare a Digital Miner's search and remaining counts with its GUI. Test stopping the miner manually. A search finishing must not appear as a mining-complete signal.
3. Compare the three meters against known flows and an idle line. Do not put a new meter into a production line for this test. Verify any configured limit stays unchanged.
4. Point a Block Reader at a lamp, toggle the lamp manually, then face air. Compare an Environment Detector outdoors and under a roof. No player lists or full block entity records should appear.
5. Disconnect a selected device while another is online. Verify the first shows offline, reconnect and check recovery. Try DEVICE, SCAN, page arrows, resizing, then EXIT on a monitor and terminal.

Automated checks in `tests/registry.lua`, `tests/launcher.lua`, `tests/service-health.lua` and `tests/screens.lua` exercise synthetic peripherals, failure paths, selection, routing and monitor paging. They do **not** replace these in-world checks.
