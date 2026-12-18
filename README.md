<p align="center">
  <img src="assets/cc-control-suite.png" width="100%" alt="Infinite Gaming Servers Control Suite">
</p>

# IGS Control Suite for ComputerCraft

**Factory Operations · v0.6.0**

Build a control wall from one CC: Tweaked computer. Keep power, storage and coolant in view, follow up on alerts, and open any of the 27 apps from the same launcher.

[Install](#quick-install) · [Factory Operations](#factory-operations) · [Find an app](#find-an-app) · [Background services](#background-services) · [Rollback](#update-and-rollback) · [Releases](https://github.com/lastnahaj/ComputerCraft-Scripts/releases)

**v0.6.0** targets ATM10 8.7, Minecraft 1.21.1 and NeoForge 21.1.268. The reference profile loaded CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. Only apps using those peripherals need the add-on. An Advanced Monitor adds touch controls.

## Quick install

Use the computer's own terminal. For upgrades, [stop the suite and check your backup](#update-and-rollback) first. Choose one installer.

### One file with HTTP disabled

1. Download [igs-offline-v0.6.0.lua](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.6.0/igs-offline-v0.6.0.lua) on your PC. Leave the file as Lua.
2. On the in-game computer, enter each command on its own line.

   ~~~text
   cd /
   import
   ~~~

3. At the transfer prompt, drag that one file onto the computer screen. Once the prompt returns, run the installer and then launch the suite.

   ~~~text
   igs-offline-v0.6.0.lua
   igs-control/launcher.lua
   ~~~

The file takes **217,342 bytes**. Allow another **337,847 free bytes** for staging. You can install as a player without operator permissions, a server panel, a restart or changes to HTTP settings.

If the transfer limit is lower, use [folder-by-folder import](#manual-install-http-disabled). **If the host disables file transfers, both import methods are unavailable.** Ask the host which installation method they support. URL playback still requires HTTP.

### Online install

With HTTP enabled and GitHub reachable, run these commands from `/`. The installer fetches 63 files from a fixed commit. The [older beta](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/tag/v0.3.0-beta.1) installs 22 apps.

~~~text
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.6.0/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
~~~

## Manual install (HTTP disabled)

<details>
<summary>Import smaller batches from the standalone ZIP</summary>

1. Extract [igs-control-v0.6.0.zip](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.6.0/igs-control-v0.6.0.zip) on your PC. Open `atm10`. Use the loose files inside it.
2. Choose an unused staging name. On the in-game computer, run the following commands and drag in the files directly inside `atm10`.

   ~~~text
   cd /
   mkdir igs-control.new
   cd /igs-control.new
   import
   ~~~

3. Recreate every subfolder under `/igs-control.new`. For example, enter `mkdir /igs-control.new/lib`, then `cd /igs-control.new/lib`, then `import`. Drop the files from `atm10/lib`. Repeat for each folder, splitting large batches as needed.
4. Check the filenames against the extracted tree. Run `cd /`. For an upgrade, stop the suite and run `mv igs-control igs-control.previous` with an unused backup name.
5. Run `mv igs-control.new igs-control`, then `igs-control/launcher.lua`. To roll back this manual install, stop the suite, move the new program folder aside and rename the previous folder to `igs-control`.

</details>

## Factory Operations

Press **O** or tap **OPS** in the launcher. Run `igs-control/setup.lua wizard` to start with a guided hardware check.

| What you want to do | Where to go |
| --- | --- |
| Put power on one monitor and tank levels on another | **Displays and widgets** → choose each monitor, enable wall output and arrange its widgets. Open **Dashboard** to run the wall. |
| Find a disconnected machine | **Devices and rooms** → name the device and assign its room. Saved devices stay listed when offline. |
| Review a coolant warning | **Notifications** → acknowledge that incident, check recent recoveries or mute chat for 15 minutes. |
| Tune stock targets and history | **Settings** → **Module settings**. Review the draft before saving. |
| Check an upgrade or an interrupted craft | **Updates and recovery** → validate files, inspect backups or review pending restock jobs. |

[Dashboard controls and setup guide](docs/operations.md) · [Standalone player guide](docs/README-v0.6.0.md)

## Find an app

Open **Diagnostics** to see the devices your computer can reach. Turn on each wired modem. For a directly attached monitor, try `igs-control/launcher.lua top` with the correct side. For a networked display use its name, such as `monitor_0`.

[![v0.5.0 launcher showing 11 ready apps out of 27 with two simulated peripherals](docs/previews/launcher-ready-wide.png)](docs/previews/README.md)

Press **/** or tap **Find** and type on the computer. Press **Enter** to apply the search, then **Enter** to open the selection. **R** toggles **Ready**, which checks advertised capabilities. Select an unavailable app for its requirements. Use **Tab** for categories, **F** for favorites and **Q** to exit. [Display sizes and touch controls](docs/launcher-discovery.md)

| Area | Launcher entries | Start here |
| --- | --- | --- |
| System Tools | Control Center, Diagnostics, Coverage, Factory Alerts, Turtle Fleet, Site Sensors | Check connectivity, alert history and worker status. |
| Energy | Energy, Powah, Mekanism, Factory History | Compare stored FE and transfer rates. Add fluid and chemical flow channels to History. |
| Storage | Storage, Storage / AE2, Fluid Inventory | Browse a bridge or inspect tank levels. |
| Automation | Stockpile, Stockpile Restock, Colony, Powah Orb Automation | Preview stock targets, crafting and deliveries. |
| Resource Production | Powah / Orb Inventory, Apiary / Output, Inventory, Create, Digital Miner, Flow Meters | Check outputs, train stations, gauges, mining progress and flow. |
| Reactors | Mekanism SCADA, Reactor, Draconic | Read annunciator inputs and reactor telemetry. |
| Media | Media Room | Queue up to 16 local DFPWM tracks or IGSV1 clips and press Start. |

[All 27 commands and requirements](docs/module-reference.md) · [Coverage](docs/coverage.md) · [Media guide](docs/media.md) · [SCADA wiring](docs/scada.md) · [Sample terminal captures](docs/previews/README.md)

## Background services

Installation leaves services and startup under your control. Existing configurations can already allow writes. Check the named devices, targets and preview output before starting automation.

| Task | Command |
| --- | --- |
| List configuration templates | `igs-control/setup.lua` |
| Create service settings | `igs-control/setup.lua services` |
| Edit alert thresholds and chat settings | `igs-control/setup.lua edit alerts` |
| Start configured workers on an Advanced Computer | `igs-control/services.lua start` |
| Check workers and local write owners | `igs-control/services.lua status` |
| Opt into startup | `igs-control/setup.lua boot` |

Use **Coverage → Services** to check each worker's last sample. Restock, Orb and Colony coordinate writes on one computer. Assign one writer per resource across the factory. [Factory configuration](docs/factory.md) · [Write ownership and recovery](docs/write-safety.md)

## Update and rollback

Close the apps, run `igs-control/services.lua stop` and confirm shutdown with `igs-control/services.lua status`. Reconcile pending transfers before restarting writers. Keep `/igs-control-data`, including the Restock, Orb and Colony ledgers, and your startup files.

- **Update** with the matching installer. Move any existing `/igs-control.backup` to an unused name first. Both installers check free space, active writers and each staged file before moving the old program folder there.
- **Restore** with `igs-offline-v0.6.0.lua rollback` or `igs-install.lua rollback`. The outgoing version goes to `/igs-control.rollback`. Move an existing rollback folder aside first.
- **Interrupted install** with a missing program folder and an intact backup? Run the offline rollback command first. Inspect and move aside any leftover `/igs-control.offline-stage` or online `/igs-control.stage` before retrying. If space is tight, move files you want to keep to another drive.

## Verification

Ten independent CraftOS-PC runs covered simulated file transfer through the ROM import command, installation with HTTP off, launch, updates, rollback, low disk space, interrupted writes and preservation of saved data. The previews use sample peripherals. Live Minecraft drag-and-drop, ATM10 machines and audible speaker output still need in-world checks. [Test scope and reproduction](docs/validation.md)

Each run also exercises Operations, monitor paging, configuration saves, job recovery and the Colony 300 GB regression. Pre-release online tests serve pinned files through simulated HTTP.

[Changelog](atm10/CHANGELOG.md) · [Upstream credits and licenses](atm10/UPSTREAM-AUDIT.md)

Original work © 2026 [Infinite Gaming Servers](https://infinitegamingservers.com/) and LastNahaj. Upstream adaptations retain their licenses and attribution.
