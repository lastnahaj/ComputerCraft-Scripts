# IGS Control Suite v0.6.0

Use this guide with `igs-control-v0.6.0.zip` and its optional player installer. The ZIP contains the 27 apps, their licenses, examples, tests and guides. The separately distributed Lua file contains all 63 program files, including the upstream notices.

**Reference system** · All the Mods 10 8.7, Minecraft 1.21.1, NeoForge 21.1.268. The reference installation loaded CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. Only devices that use Advanced Peripherals require it. The computer terminal works on its own. Use an Advanced Monitor for touch.

## Install from your PC with HTTP off

1. Save `igs-offline-v0.6.0.lua` on your PC. Its size is 217,342 bytes. The computer needs another 337,847 bytes free after import. For an upgrade, stop the suite first and keep your previous installation until the update succeeds.
2. Open your in-game computer's terminal. Run `cd /`, then `import`. Drag the single Lua file onto the terminal when prompted.
3. Run `igs-offline-v0.6.0.lua`. After the installer reports success, run `igs-control/launcher.lua`.

This uses ordinary player file transfers. Operator access, a hosting panel, a server restart and HTTP changes are unnecessary. If the host blocks transfers, both drag-and-drop routes are unavailable. Ask the host which methods they permit.

**For smaller transfer limits**, extract the standalone ZIP on your PC. In CraftOS, run `cd /`, `mkdir igs-control.new`, `cd igs-control.new` and `import`. Drop the loose files inside `atm10`, splitting batches as needed. Recreate each subfolder and repeat there. For example, run `mkdir /igs-control.new/lib`, `cd /igs-control.new/lib`, then `import` for the files in `atm10/lib`. Compare the completed tree with the extracted folder. From `/`, move an existing program folder to an unused name with `mv igs-control igs-control.previous`, then run `mv igs-control.new igs-control`. To undo a manual upgrade, move the new folder aside and rename the previous one back.

## Install online

With HTTP enabled, enter these commands on your computer. The bundled `install.lua` uses the same downloads.

~~~text
cd /
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.6.0/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
~~~

## First session

Open **Diagnostics** to check wired modem connections. For a monitor, run `igs-control/launcher.lua top` or substitute the actual peripheral name. Press **/** to search, **R** to show ready apps, **Enter** to open one and **Q** to leave. **Coverage → Services** shows worker status. See `docs/module-reference.md` inside the ZIP for all 27 commands and `docs/factory.md` for setup.

Installation starts no workers and keeps existing settings. Review any previously enabled writes before starting services. Keep one writer per resource across computers. Local media works offline. URL playback needs HTTP.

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

Close apps, run `igs-control/services.lua stop` and confirm with `igs-control/services.lua status`. Resolve pending transfers. Preserve startup files and `/igs-control-data`, especially `restock/`, `orb-state.json` and `colony/deliveries.json`. Move any existing `/igs-control.backup` to a free name. Run the new installer from `/`. Both installers verify all 63 staged files before switching. Older versions ignore restock holds. Reconcile requests before running an older worker.

For rollback, run `igs-offline-v0.6.0.lua rollback` or `igs-install.lua rollback`. The installer restores the backup and keeps the outgoing copy at `/igs-control.rollback`. Move an existing rollback folder aside first. If an interruption left only a backup and a staged copy, run the offline rollback command before moving the stage aside. Inspect `/igs-control.offline-stage` or `/igs-control.stage` before retrying.

## Verification

Ten independent CraftOS-PC runs cover the Operations panel, the setup wizard and restart protection for pending crafts. Each run uses the real import command with a simulated transfer event, a 1 MB computer drive and HTTP disabled for the offline install. Checks cover all launcher paths, saved files, low space, interrupted staging, failed promotion, upgrade and rollback. Other emulator tests use simulated peripherals and HTTP responses. Live Minecraft drag-and-drop, machine behavior and speaker output remain unverified. Both installers include the Colony large-drive fix. The regression test checks that the exporter logs a 300 GB reading correctly.

Original work © 2026 Infinite Gaming Servers and LastNahaj. See `atm10/UPSTREAM-AUDIT.md` and the individual license files in the ZIP.
