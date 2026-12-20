<p align="center">
  <img src="assets/cc-control-suite.png" width="100%" alt="Infinite Gaming Servers Control Suite">
</p>

# IGS Control Suite for ComputerCraft

**Connected Factory · v0.8.0 development preview**

[Player handbook for all 50 apps](docs/handbook.md) · [Oritech power and black hole tracking](docs/handbook.md#app-oritech) · [Network setup](docs/handbook.md#app-network)

The code on main is under verification. The latest tested release is [v0.7.0](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/tag/v0.7.0). The installation instructions below use that release. The development version adds 13 apps, including Oritech Observatory, Pocket Companion, Backup Manager and Security Center. A complete install needs 469,221 bytes of staging space.

For development testing only, use [the pinned online installer](install.lua) or [the compact upgrade from an unmodified complete v0.7.0 installation](tools/igs-upgrade-v0.7.0-v0.8.0.lua). Stop workers first and keep your data. The compact upgrade supports rollback. The final ten-run release verification is pending.

## Stable release · v0.7.0

Track a colony, plan a build and see how fast your factory is using coolant. Launch **37 apps** from one CC: Tweaked computer or put the readings you care about on a wall of touchscreens.

[Install](#quick-install) · [What’s new](#factory-intelligence) · [Install profiles](#choose-an-install-profile) · [Factory Operations](#factory-operations) · [Find an app](#find-an-app) · [Background services](#background-services) · [Rollback](#update-and-rollback) · [Releases](https://github.com/lastnahaj/ComputerCraft-Scripts/releases)

**v0.7.0** targets ATM10 8.7, Minecraft 1.21.1 and NeoForge 21.1.268. The reference profile loaded CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. Only apps using those peripherals need the add-on. An Advanced Monitor adds touch controls.

## Quick install

Use the computer's own terminal. For upgrades, [stop the suite and check your backup](#update-and-rollback) first. Choose one installer.

### One file with HTTP disabled

1. Download [igs-offline-v0.7.0.lua](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.7.0/igs-offline-v0.7.0.lua) on your PC. Leave the file as Lua.
2. On the in-game computer, enter each command on its own line.

   ~~~text
   cd /
   import
   ~~~

3. At the transfer prompt, drag that one file onto the computer screen. Once the prompt returns, run the installer and then launch the suite.

   ~~~text
   igs-offline-v0.7.0.lua
   igs-control/launcher.lua
   ~~~

The file takes **202,794 bytes**. Allow another **391,264 free bytes** for staging. You can install as a player without operator permissions, a server panel, a restart or changes to HTTP settings.

If the transfer limit is lower, use [folder-by-folder import](#manual-install-http-disabled). **If the host disables file transfers, both import methods are unavailable.** Ask the host which installation method they support. URL playback still requires HTTP.

### Online install

With HTTP enabled and GitHub reachable, run these commands from `/`. The installer fetches 68 files for a complete install from a fixed commit. The [older beta](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/tag/v0.3.0-beta.1) installs 22 apps.

~~~text
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.7.0/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
~~~

## Choose an install profile

Run either installer with no arguments for **complete** (37 apps). For a smaller computer, choose **minimal** (3 core tools), **media** (4), **colony** (9), **automation** (22) or **monitoring** (30). Each includes Launcher, Operations and the configuration templates. Profiles replace the installed selection and keep your data. Check service and startup settings for apps omitted by a smaller profile.

Check space before upgrading, especially on a 1 MB drive with saved history. The first command reports the required and available bytes without installing. The second installs that profile. Substitute `igs-install.lua` for the online version.

~~~text
igs-offline-v0.7.0.lua space monitoring
igs-offline-v0.7.0.lua monitoring
~~~

The offline download stays the same size for every profile. Move older backups to safe storage if needed. Keep room for your saves and exports.

## Manual install (HTTP disabled)

<details>
<summary>Import smaller batches from the standalone ZIP</summary>

1. Extract [igs-control-v0.7.0.zip](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.7.0/igs-control-v0.7.0.zip) on your PC. Open `atm10`. Use the loose files inside it.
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

## Factory Intelligence

Press **/** in Launcher to find an app. Try **Colony Manager** for work orders, **Factory Planner** to check materials before a build, or **Production Analytics** to graph History and export CSV. Use **Crafting Center** and **Logistics Center** for individually confirmed requests. Start with `igs-control/setup.lua factory` and edit the example names to match Diagnostics.

[All ten new apps and hardware requirements](docs/intelligence.md) · [Release notes](docs/releases/v0.7.0.md)

## Factory Operations

Press **O** or tap **OPS** in the launcher. Run `igs-control/setup.lua wizard` to start with a guided hardware check.

| What you want to do | Where to go |
| --- | --- |
| Put power on one monitor and tank levels on another | **Displays and widgets** → choose each monitor, enable wall output and arrange its widgets. Open **Dashboard** to run the wall. |
| Find a disconnected machine | **Devices and rooms** → name the device and assign its room. Saved devices stay listed when offline. |
| Review a coolant warning | **Notifications** → acknowledge that incident, check recent recoveries or mute chat for 15 minutes. |
| Tune stock targets and history | **Settings** → **Module settings**. Review the draft before saving. |
| Check an upgrade or an interrupted craft | **Updates and recovery** → validate files, inspect backups or review pending restock jobs. |

[Dashboard controls and setup guide](docs/operations.md) · [Standalone player guide](docs/README-v0.7.0.md)

## Find an app

Open **Diagnostics** to see the devices your computer can reach. Turn on each wired modem. For a directly attached monitor, try `igs-control/launcher.lua top` with the correct side. For a networked display use its name, such as `monitor_0`.

[![v0.5.0 launcher showing 11 ready apps out of 27 with two simulated peripherals](docs/previews/launcher-ready-wide.png)](docs/previews/README.md)

Press **/** or tap **Find** and type on the computer. Press **Enter** to apply the search, then **Enter** to open the selection. **R** toggles **Ready**, which checks advertised capabilities. Select an unavailable app for its requirements. Use **Tab** for categories, **F** for favorites and **Q** to exit. [Display sizes and touch controls](docs/launcher-discovery.md)

| Area | Launcher entries | Start here |
| --- | --- | --- |
| System Tools | Control Center, Diagnostics, Coverage, Factory Alerts, Turtle Fleet, Site Sensors, Colony Manager, Maintenance Center, Environment Station | Check connectivity, alert history and worker status. |
| Energy | Energy, Powah, Mekanism, Factory History, Power Grid | Compare stored FE and transfer rates. Add fluid and chemical flow channels to History. |
| Storage | Storage, Storage / AE2, Fluid Inventory, Chemical Inventory | Browse a bridge or inspect tank levels. |
| Automation | Stockpile, Stockpile Restock, Colony, Powah Orb Automation, Crafting Center, Logistics Center | Preview stock targets, crafting and deliveries. |
| Resource Production | Powah / Orb Inventory, Apiary / Output, Inventory, Create, Digital Miner, Flow Meters, Production Analytics, Geo Scanner, Factory Planner | Check outputs, train stations, gauges, mining progress and flow. |
| Reactors | Mekanism SCADA, Reactor, Draconic | Read annunciator inputs and reactor telemetry. |
| Media | Media Room | Queue up to 16 local DFPWM tracks or IGSV1 clips and press Start. |

[All 37 commands and requirements](docs/module-reference.md) · [Coverage](docs/coverage.md) · [Media guide](docs/media.md) · [SCADA wiring](docs/scada.md) · [Sample terminal captures](docs/previews/README.md)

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

Close the apps, run `igs-control/services.lua stop` and confirm shutdown with `igs-control/services.lua status`. Back up your data before a downgrade. Older History readers only see the recent tail of a block-based save. Reconcile pending transfers before restarting writers. Keep `/igs-control-data`, including the Restock, Orb and Colony ledgers, and your startup files.

- **Update** with the matching installer. Move any existing `/igs-control.backup` to an unused name first. Both installers check free space, active writers and each staged file before moving the old program folder there.
- **Restore** with `igs-offline-v0.7.0.lua rollback` or `igs-install.lua rollback`. The outgoing version goes to `/igs-control.rollback`. Move an existing rollback folder aside first.
- **Interrupted install** with a missing program folder and an intact backup? Run the offline rollback command first. Inspect and move aside any leftover `/igs-control.offline-stage` or online `/igs-control.stage` before retrying. If space is tight, move files you want to keep to another drive.

## Verification

Ten independent CraftOS-PC runs covered simulated file transfer through the ROM import command, installation with HTTP off, launch, updates, rollback, low disk space, interrupted writes and preservation of saved data. The previews use sample peripherals. Live Minecraft drag-and-drop, ATM10 machines and audible speaker output still need in-world checks. [Test scope and reproduction](docs/validation.md)

Each run also exercises six profiles, all 37 entries, Operations, saved playlists, History rollover, interrupted dispatch recovery and the Colony 300 GB regression. Pre-release online tests serve pinned files through simulated HTTP.

[Changelog](atm10/CHANGELOG.md) · [Upstream credits and licenses](atm10/UPSTREAM-AUDIT.md)

Original work © 2026 [Infinite Gaming Servers](https://infinitegamingservers.com/) and LastNahaj. Upstream adaptations retain their licenses and attribution.
