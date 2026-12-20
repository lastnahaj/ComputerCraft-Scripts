# IGS Control Suite v0.8.0

Use this guide with `igs-control-v0.8.0.zip` and its optional player installer. The ZIP contains the 50 apps, their licenses, examples, tests and guides. The separately distributed Lua file contains all 77 program files, including the upstream notices.

**Reference system** · All the Mods 10 8.7, Minecraft 1.21.1, NeoForge 21.1.268. The reference installation loaded CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. Only devices that use Advanced Peripherals require it. The computer terminal works on its own. Use an Advanced Monitor for touch.

## Install from your PC with HTTP off

1. Save `igs-offline-v0.8.0.lua` on your PC. The file is 247,860 bytes. The computer needs another 469,721 bytes free after import. For an upgrade, stop the suite first and keep your previous installation until the update succeeds.
2. Open your in-game computer's terminal. Run `cd /`, then `import`. Drag the single Lua file onto the terminal when prompted.
3. Run `igs-offline-v0.8.0.lua`. After the installer reports success, run `igs-control/launcher.lua`.

This uses ordinary player file transfers. Operator access, a hosting panel, a server restart and HTTP changes are unnecessary. If the host blocks transfers, both drag-and-drop routes are unavailable. Ask the host which methods they permit.

**For smaller transfer limits**, extract the standalone ZIP on your PC. In CraftOS, run `cd /`, `mkdir igs-control.new`, `cd igs-control.new` and `import`. Drop the loose files inside `atm10`, splitting batches as needed. Recreate each subfolder and repeat there. For example, run `mkdir /igs-control.new/lib`, `cd /igs-control.new/lib`, then `import` for the files in `atm10/lib`. Compare the completed tree with the extracted folder. From `/`, move an existing program folder to an unused name with `mv igs-control igs-control.previous`, then run `mv igs-control.new igs-control`. To undo a manual upgrade, move the new folder aside and rename the previous one back.

## Install online

With HTTP enabled, enter these commands on your computer. The bundled `install.lua` uses the same downloads.

~~~text
cd /
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.8.0/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
~~~

## Choose an install profile

Run either installer with no arguments for **complete** (50 apps). For a smaller computer, choose **minimal**, **media**, **colony**, **automation**, **monitoring**, **pocket**, **connected**, or a selection such as `custom:oritech,energy`. Each includes Launcher, Operations and the configuration templates. Profiles replace the installed selection and keep your data. Check service and startup settings for apps omitted by a smaller profile.

Check space before upgrading, especially on a 1 MB drive with saved history. The first command reports the required and available bytes without installing. The second installs that profile. Substitute `igs-install.lua` for the online version.

~~~text
igs-offline-v0.8.0.lua space monitoring
igs-offline-v0.8.0.lua monitoring
~~~

The offline download stays the same size for every profile. Move older backups to safe storage if needed. Keep room for your saves and exports.

## First session

Open **Diagnostics** to check wired modem connections. For a monitor, run `igs-control/launcher.lua top` or substitute the actual peripheral name. Press **/** to search, **R** to show ready apps, **Enter** to open one and **Q** to leave. **Coverage → Services** shows worker status. See `docs/module-reference.md` inside the ZIP for all 50 commands, `docs/intelligence.md` for the ten new apps and `docs/factory.md` for setup.

Installation starts no workers and keeps existing settings. Review any previously enabled writes before starting services. Keep one writer per resource across computers. Local media works offline. URL playback needs HTTP.

## Connected Factory

See `docs/handbook.md` inside the ZIP for setup and controls for every app, including Oritech Observatory and Network Center. For an unchanged complete v0.7.0 install, `tools/igs-upgrade-v0.7.0-v0.8.0.lua` in the ZIP is a smaller offline upgrade. Stop workers and back up your data first.

## Factory Intelligence

Press **/** in Launcher to find an app. Try **Colony Manager** for work orders, **Factory Planner** to check materials before a build, or **Production Analytics** to graph History and export CSV. Use **Crafting Center** and **Logistics Center** for individually confirmed requests. Start with `igs-control/setup.lua factory` and edit the example names to match Diagnostics.

## Factory Operations

Press **O** or tap **OPS** in the launcher. Run `igs-control/setup.lua wizard` to start with a guided hardware check.

| What you want to do | Where to go |
| --- | --- |
| Put power on one monitor and tank levels on another | **Displays and widgets** → choose each monitor, enable wall output and arrange its widgets. Open **Dashboard** to run the wall. |
| Find a disconnected machine | **Devices and rooms** → name the device and assign its room. Saved devices stay listed when offline. |
| Review a coolant warning | **Notifications** → acknowledge that incident, check recent recoveries or mute chat for 15 minutes. |
| Tune stock targets and history | **Settings** → **Module settings**. Review the draft before saving. |
| Check an upgrade or an interrupted craft | **Updates and recovery** → validate files, inspect backups or review pending restock jobs. |

See `docs/operations.md` inside the ZIP. For kiosk mode run `igs-control/operations.lua "" kiosk`. Pinned widgets stay on the selected device when it disconnects. To return to the menu, use Back. Press Q to exit.

## Upgrade and recover

Close apps, run `igs-control/services.lua stop` and confirm with `igs-control/services.lua status`. Resolve pending transfers and back up your data. Earlier History readers only see the recent tail of a block-based save. Preserve startup files and `/igs-control-data`, especially `restock/`, `orb-state.json` and `colony/deliveries.json`. Move any existing `/igs-control.backup` to a free name. Run the new installer from `/`. Both installers verify the selected staged files before switching. Older versions ignore restock holds. Reconcile requests before running an older worker.

For rollback, run `igs-offline-v0.8.0.lua rollback` or `igs-install.lua rollback`. The installer restores the backup and keeps the outgoing copy at `/igs-control.rollback`. Move an existing rollback folder aside first. If an interruption left only a backup and a staged copy, run the offline rollback command before moving the stage aside. Inspect `/igs-control.offline-stage` or `/igs-control.stage` before retrying.

## Verification

Ten independent CraftOS-PC runs cover both installers, the compact v0.7.0 upgrade, all 50 launcher paths, saved data, low space, interrupted installs and rollback. The offline tests run with HTTP disabled. File transfer events, peripheral responses and online downloads are simulated. Live Minecraft drag-and-drop, live ATM10 peripherals and speaker output remain unverified.

Original work © 2026 Infinite Gaming Servers and LastNahaj. See `atm10/UPSTREAM-AUDIT.md` and the individual license files in the ZIP.
