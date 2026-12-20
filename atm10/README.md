# IGS Control Suite | ATM10 0.8.0

Copyright © 2026 Infinite Gaming Servers. Project by LastNahaj. Original code and adapted modules retain their individual attribution and license notices; see [UPSTREAM-AUDIT.md](UPSTREAM-AUDIT.md).

IGS Control Suite includes 50 in-game applications and views for monitoring and operating an ATM10 facility from an advanced computer or touch display. It is Lua for the existing CC:Tweaked computers, not a new Minecraft mod. Use Diagnostics for plugged-in devices; use Coverage to see advertised machine support and the Services readiness view.

## Target

- All the Mods 10 **8.7**, Minecraft **1.21.1**, NeoForge **21.1.268**.
- Tested against the official **CC:Tweaked 1.113.1** and **1.120.2** DFPWM decoders with mocked display, speakers and HTTP. The server archive contains both entries; run just the server's verified supported build, not both. Whole ATM10 worlds, physical audio, and IGS production wiring are not verified by the decoder tests.
- Advanced Peripherals **0.8.2a** is required only for views depending on its exposed devices (ME/RS bridges, Colony Integrator, Flow Meters or Site Sensors, and optional chat notification). Mekanism, Powah, Create and reactor integrations require their respective pack mods and connected peripherals. See [coverage](../docs/coverage.md).
- Factory History can optionally retain fluid and chemical samples from matching AP detectors. Measured zeroes are kept; missing samples are not filled in. See [the configuration and rollback instructions](../docs/factory.md#factory-history).
- Real CraftOS-PC **2.8.3** testing checks file operations, setup, service startup/stop, configuration isolation, installation and rollback. This is an emulator, not Minecraft.

## Connected Factory

Start with the [player handbook](../docs/handbook.md). It covers every launcher entry, including the Oritech Observatory. Select `connected` in module settings for machine tracking, scheduling and Oritech, or `network` for opt-in telemetry. Security Center can block new equipment writes. Stop all computers before reassigning a shared resource.

## Factory Intelligence

Both installers default to Complete. Pass `minimal`, `monitoring`, `automation`, `colony` or `media` to select a smaller installation. Run the installer with `space monitoring` to check its requirements. A profile replaces the current program selection. Keep the data folder with its history blocks and dispatch ledger.

Use **OPS → Settings → Module settings → factory** for grid meters, routes, targets and inspection intervals. Verify each device on your network. Logistics requires an enabled route and a separate confirmation per move. Confirmed crafting requests can consume resources. Inspect uncertain outcomes before clearing holds. [Factory Intelligence guide](../docs/intelligence.md)

## Factory Operations

Press **O** in Launcher or run `igs-control/setup.lua wizard`. Assign individual widget sources in Displays. Explicitly enable wall outputs, then open Dashboard. The primary screen remains the controller. To start directly with the terminal dashboard, run `igs-control/operations.lua "" kiosk`. Exit with **Q**. The dashboard only reads telemetry.

Use Settings to edit module drafts. Review devices before saving any enabled configuration. Stop writers before updates. A pending restock in `/igs-control-data/restock/` blocks repeat requests until the requested stock arrives or you reconcile the job in Updates and recovery. Keep these records during upgrades. See [Operations](../docs/operations.md).

## Start and operate

On a standalone CraftOS terminal or on an advanced computer hosting an advanced monitor:

~~~text
igs-control/launcher.lua
igs-control/launcher.lua top
igs-control/coverage.lua top
igs-control/media.lua top
igs-control/services.lua status
~~~

Replace `top` with the exact listed name of a wired monitor if applicable. A wireless modem is not a wired bridge to remote machine peripherals. Some modules require a peripheral name or configuration; see [every app and direct command](../docs/module-reference.md), [wiring and service readiness](../docs/coverage.md), [media inputs](../docs/media.md) and [optional factory services](../docs/factory.md). These linked companion docs form part of the GitHub release ZIP; the in-game installer copies only `atm10/` files.

The installer avoids editing startup, persistent configuration or machines. The optional `setup.lua boot` explicitly adds a separate startup entry. Restock, Orb and Colony are **opt-in experimental automation** and must remain in preview until tested with your actual wiring and permissions. Use one supervisor or standalone process per writable device, not both. The [local write guard](../docs/write-safety.md) only coordinates apps using the same exact resources on this computer; do not share writable devices across computers. Apps do not provide a Minecraft permission system. Control access via CC:Tweaked computers, their network and server permissions. SCADA is an annunciator, not a reactor interlock.

## Update and rollback

Exit running apps on the computer and run `igs-control/services.lua stop` if a supervisor is running. Back up `/igs-control-data` and startup before updating. The new installer stages the selected runtime files before replacing `/igs-control`, keeps the prior application folder at `/igs-control.backup`, and does not migrate or delete settings. If an old backup already exists, preserve it under a different name before the next upgrade. If a new app fails, stop background services and run the downloaded installer with `rollback`. It restores the previous app folder and preserves the displaced folder; it does not undo world changes, automation actions or any manual configuration edits. Never use an old beta installer to look for v0.4.0 media or coverage.

To reproduce tests and verify limits, read the repository [validation guide](../docs/validation.md). No production deployment or runtime world changes are part of the distribution.
