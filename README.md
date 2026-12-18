<p align="center">
  <img src="assets/cc-control-suite.png" width="100%" alt="Infinite Gaming Servers Control Suite, with a brushed-metal industrial console on charcoal.">
</p>

<div align="center">

# Control Suite for ComputerCraft

**A factory dashboard for All the Mods 10.**

Watch your machines, find problems, and preview automation from one CC: Tweaked computer.

[Install](#quick-install) · [Find an app](#find-an-app) · [Run background services](#background-services) · [Troubleshoot](#troubleshoot) · [Releases](https://github.com/lastnahaj/ComputerCraft-Scripts/releases)

</div>

> [!NOTE]
> **Public install: 0.3.0 Beta 1.** Reference: **ATM10 · Minecraft 1.21.1 · NeoForge 21.1.268 · CC: Tweaked 1.120.2 · Advanced Peripherals 0.8.2a**. Not every dashboard requires Advanced Peripherals. Live mod peripherals were not verified by the automated tests. [What was tested](docs/validation.md)

## Quick install

Use a spare CC: Tweaked computer first. Enable HTTP on the server and use the **tagged** installer, not a moving branch.

```text
wget https://raw.githubusercontent.com/lastnahaj/ComputerCraft-Scripts/v0.3.0-beta.1/install.lua igs-install.lua
igs-install.lua
igs-control/launcher.lua
```

1. Wire the peripherals to your computer. Turn each wired modem on after attaching it. The launcher also works on the computer’s own terminal.
2. Open **Diagnostics** to see connected devices and their exact names. For a monitor named `top`, run `igs-control/launcher.lua top`. For a directly attached monitor, use its side name, such as `right`.
3. Open an app. If a module is unavailable, select it to see the required device or method. Use `igs-control/setup.lua` to list configuration templates.
4. Start with monitoring. For a writing module, confirm the device, targets, and preview output before enabling it in its own config.

## Manual install (HTTP disabled)

Use CC: Tweaked’s built-in `import` command from your own in-game computer. No server restart, server file access, or HTTP is needed. The server must allow CC: Tweaked drag-and-drop file transfers.

1. Download the matching ZIP from [GitHub Releases](https://github.com/lastnahaj/ComputerCraft-Scripts/releases), or use your standalone release ZIP. Extract it on your PC and open `atm10`. **Do not drop the ZIP itself.**
2. Open the in-game computer’s own terminal, not an external monitor. Run:

   ```text
   cd /
   mkdir igs-control.new
   cd /igs-control.new
   import
   ```

   At the prompt, drag the **loose files** directly inside `atm10` from your desktop file manager onto the computer screen.
3. Recreate the subfolders under `/igs-control.new`. For each subfolder, `cd` into it, enter `import`, and drag in that folder’s loose files. For example, run `mkdir /igs-control.new/lib`, `cd /igs-control.new/lib`, and `import`, then drag in the files from `atm10/lib`. Repeat for any deeper folders. If a batch is too large, split it and run `import` for each batch.
4. When all files are in place, run `cd /`. If updating, stop any running Control Suite apps and workers **on this computer**. Move the previous program folder aside with `mv igs-control igs-control.previous`, using an unused backup name. Leave `igs-control-data` and startup files intact.
5. Run `mv igs-control.new igs-control` and then `igs-control/launcher.lua`. For a monitor directly attached above the computer, run `igs-control/launcher.lua top`. Open **Diagnostics** before starting background workers.

**Rollback:** Stop the suite on that computer, move the new program folder aside, and rename the saved program folder back to `igs-control`. Leave data and startup files alone.

If the server blocks file transfers too, ask the host which import methods they allow. Streaming and other features that fetch URLs still require HTTP.

## Find an app

| Area | Launcher entries | What they do |
| :--- | :--- | :--- |
| **System Tools** | Control Center, Diagnostics, Factory Alerts, Turtle Fleet | Summarize device health, inspect peripheral capabilities, track threshold alerts, and see turtle reports. |
| **Energy** | Energy, Powah, Mekanism, Factory History | Read power, storage and supported machine telemetry; keep a history of configured readings. |
| **Storage** | Storage, Storage / AE2, Fluid Inventory | Browse supported storage bridges, open a dedicated AE2 view, or read tank contents and configured low levels. |
| **Automation** | Stockpile, Stockpile Restock, Colony, Powah Orb Automation | Preview targets, request supported storage crafts, stage configured colony deliveries, or run configured Orb recipes. |
| **Resource Production** | Powah / Orb Inventory, Apiary / Output, Inventory, Create | Inspect exposed inventory contents and supported Create stations and gauges. |
| **Reactors** | Mekanism SCADA, Reactor, Draconic | View Mekanism relay alarms, Extreme Reactors readings, or Draconic reactor telemetry. |

> [!IMPORTANT]
> **Preview before writing.** Automation can move items or request crafts when explicitly enabled. Use one restocker per storage network and keep its settings under `/igs-control-data`. The Mekanism SCADA view reads relay signals; it is **not** a reactor control panel. [Factory setup](docs/factory.md) · [SCADA wiring](docs/scada.md)

<details>
<summary><strong>Launcher controls</strong></summary>

Tap a category or press <kbd>Tab</kbd>. Tap an app, or use the arrow keys and <kbd>Enter</kbd>. Use <kbd>+</kbd>, <kbd>*</kbd>, or <kbd>F</kbd> to manage favorites. Unavailable apps explain what they need.

</details>

<details>
<summary><strong>See the launcher and dashboards</strong></summary>

<p><img src="assets/screens/launcher.png" width="760" alt="Control Suite launcher with categories and a grid of factory apps."></p>
<p><img src="assets/screens/energy.png" width="760" alt="Energy dashboard with battery, meter, and reactor readings."></p>
<p><img src="assets/screens/diagnostics.png" width="760" alt="Diagnostics view listing connected peripherals and their methods."></p>

<sub>Existing development previews with sample readings. They illustrate the layout, not a live factory or production validation.</sub>

</details>

## Background services

| Task | Command |
| :--- | :--- |
| Generate a service config | `igs-control/setup.lua services` |
| Start configured services on an Advanced Computer | `igs-control/services.lua start` |
| Edit alert rules and Chat Box settings | `igs-control/setup.lua edit alerts` |
| Add the suite to computer startup | `igs-control/setup.lua boot` |

Service config and app settings are stored separately from the installed programs. Enable only the services you need. Open **Log** in Factory Alerts to see recent changes. [Configuration and service details](docs/factory.md)

## Troubleshoot

<details>
<summary><strong>Installer does not start</strong></summary>

Check that CC: Tweaked HTTP is enabled and the server allows the tagged GitHub download URL. Run the commands on the in-game computer, not a desktop shell. Keep the installer file to roll back if needed.

</details>

<details>
<summary><strong>Screen is blank or an app says unavailable</strong></summary>

Run the launcher without a monitor name to open it on the terminal. In **Diagnostics**, check that the modem is on and the target device exposes the methods the app needs. A monitor out of reach, a bridge without the expected methods, or a missing add-on can look like a blank screen or unavailable app.

</details>

<details>
<summary><strong>Update or roll back</strong></summary>

Download the installer for the release you want using a fresh filename. The installer validates its pinned files and saves the previous program directory at `/igs-control.backup`. Move an existing backup before installing again. An interrupted install can leave `/igs-control.stage`.

Use `igs-install.lua rollback` from the saved installer to restore the previous installation. The program directory and `/igs-control-data` are separate; keep a copy of the data directory before changing configurations.

</details>

## Project references

| Guide | Use it for |
| :--- | :--- |
| [Factory setup](docs/factory.md) | Device wiring, configs, services, automation and alerts |
| [SCADA integration](docs/scada.md) | Supported read-only annunciator wiring |
| [Validation](docs/validation.md) | Tested paths, reference versions, and emulator instructions |
| [Changelog](atm10/CHANGELOG.md) | Version-by-version changes |
| [Upstream audit and credits](atm10/UPSTREAM-AUDIT.md) | Third-party origins, licenses, and integration scope |

<sub>Maintained by <a href="https://infinitegamingservers.com/">Infinite Gaming Servers</a>. Copyright © 2026 Infinite Gaming Servers on original work. See the upstream audit and per-module license files for third-party terms.</sub>
