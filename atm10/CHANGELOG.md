# IGS Control Suite changelog

## 0.8.0 | Connected Factory

- Add 13 launcher views for connected computers, security, backups, scheduling, production, forecasting, redstone, machine telemetry, pocket displays, storage, reactors and Oritech.
- Pair computers for signed status reports and explicit ownership checks. Add local Safe Mode, separate dispatch holds, service retries and operator recovery.
- Add dashboard presets, drill-down, touch text entry, recent apps and custom groups.
- Monitor fluid stocks, chemical alerts, colony needs, delivery history, SCADA links, turtle missions and train schedules.
- Add installer selection, repair, removable drives, a compact v0.7.0 upgrade and a player handbook.

## 0.7.0 | Factory Intelligence

- Add Colony Manager, Crafting Center, Chemical Inventory, Power Grid, Production Analytics, Maintenance Center, Logistics Center, Geo Scanner, Environment Station and Factory Planner.
- Choose an install profile and check space before updating. Both installers verify the same runtime inventory.
- Save layouts, duplicate or widen widgets, rotate pages and choose the home screen. Add searchable selectors and touch number entry.
- Record confirmed dispatches, check job identity in Restock and configure thresholds, delays and escalation.
- Store history in blocks. Add CSV exports, equipment trends, SCADA signal paths, Create targets, fleet locations and saved playlists.

## 0.6.0 | Factory Operations

- Open Operations from Launcher to arrange seven widgets on independently paged displays. Save sources, device labels, rooms, themes and filters.
- Configure modules in the setup wizard. Check files, installed versions, backups, recent faults and pending jobs in Updates and recovery.
- Share stock targets, journal requests before crafting, and optionally restrict local writers by computer ID.
- Acknowledge active alerts, mute chat, retain queued transitions and opt into recovery messages. Choose history retention and inspect net changes.
- Verify disk space and staged bytes in both installers. Pack the offline file for upgrades on small drives.

## 0.5.1

- Fix Colony startup on large drives. The exporter can now log free space above the signed 32-bit limit.

## 0.5.0

- Search and filter for ready apps from an existing Launcher category, with unchanged favorites and direct commands.
- Search Media Room titles and build a bounded session queue with explicit start, manual navigation and no startup playback.
- Coordinate live Restock, Orb, and Colony ownership on the same computer. A competing writer remains blocked until explicitly restarted; interrupted writes require manual reconciliation.
- Keep opt-in Factory History flow channels and all existing machine, startup, and media configuration defaults.

## 0.4.1

- Factory History can optionally record AP Fluid Detector and Gas Detector measurements in native units. Preserve valid zeroes, distinguish unavailable readings and show gaps between valid measurements.
- Existing channels, saved data, the standard example, service defaults and all automation behavior remain unchanged. The new readers cannot write to peripherals.

## 0.4.0

- Add read-only Digital Miner, AP Flow Meters and Site Sensors.
- Add Coverage survey and a Services readiness view for supervised Alerts, History, Restock, Orb and Colony.
- Show actual worker sample age and separate running, fault, stale, stopped and wrong-binding states. A viewer already following a worker does not start standalone automation when that worker stops.
- Add Media Room for DFPWM audio and IGSV1 low-resolution video, with curated HTTPS or offline files; a configured speaker list never falls back to the whole wired network. Movies can play without audio.
- Keep prior launch paths, configuration filenames, preview defaults, upstream license notices and the old beta tag intact.
- Expand installer file coverage, touch and worker regression tests, exact-release verification and module documentation. Writable integrations remain experimental and opt-in.

## 0.3.0 Beta 1

- Add optional startup services and a persistent Factory Alerts log.
- Add low-fluid alert rules and a terminal settings editor.

- Add a setup command for persistent module configurations.
- Track modern storage bridge crafts during calculation.

- Add Powah Orb recipe queues, opt-in Colony deliveries, retained factory history, and Turtle Fleet telemetry.

- Add AE2 and RS restocking, fluid inventory, factory alerts, and Create monitoring.

- Add a Mekanism SCADA annunciator viewer and Energy Detector FE/t readings.

- Align telemetry readings and capacity bars across dashboards.
- Add touch views for storage sorting, inventory changes, stock shortages, and colony exceptions.
- Add an AE2 layout for smaller displays and terminals.

- Browse launcher categories and save favorites per computer.
- Show module availability and connected peripheral counts in the launcher.
- Add IGS Diagnostics for inspecting peripheral types and methods.
- Share the Midnight palette across the launcher and panel-based dashboards.
- Add automated Lua syntax, launch path, and mocked launcher checks.

## 0.2.0-dev | Touchscreen update

- Common color theme, clipped text, adaptive page sizing, hitboxes, page navigation, manual refresh, session polling-rate control, capacity gauges, and keyboard/mouse fallback.
- Interactive launcher and peripheral selection. Search text and custom target-file paths still require the computer keyboard.
- Control Center: selectable tab buttons, device buttons, scroll, refresh, rate and exit.
- AE2 upstream dashboard: primary display activity/power toggle, polling-rate button, explicit monitor selection, disconnect/reset handling and clipped text. Dual displays remain available when not selecting a monitor explicitly.
- MineColonies upstream exporter: modern pageable preview, touchscreen exit, isolated diagnostic directory. Dry-run enforced.
- Dedicated generic power, Powah and Mekanism read-only dashboards; searchable ME/RS browser.
- ER2, Draconic, stockpile and inventory screens use common touch navigation.
- Installer pins the module revision and stages all downloads before replacement. No startup changes.
- Exact mod builds and in-game performance remain unverified. Reactor control, live item transfers, Zonk dependency integration, SCADA integration and third-party apiary automation are not released.
