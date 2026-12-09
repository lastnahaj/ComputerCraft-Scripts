# IGS Control Suite | Upstream audit

Review date: December 8, 2026. This is a targeted static review, not a complete security or runtime audit. The supplied mod list has mod names but not installed version numbers. Every module remains experimental.

| Selected project | License checked | Source/dependencies and findings | Decision |
| --- | --- | --- | --- |
| [AE2 Resource Monitor](https://github.com/Obie342/AE2-CC-resource-monitor) | MIT | AP ME bridge, advanced monitors, optional player detector. Source targets ATM10 5.3.1 / AP 0.7.57b. Reads full network inventories; poll/render load reduced. Rates are snapshot changes, not measured throughput. Timing is approximate. | Adapted; test with large networks. |
| [Zonk's Automation Suite](https://github.com/Zonk1987/CC-Tweaked-Programs) | MIT | Installer, Lua manifest, dependency graph, shared libraries. Installer evaluates downloaded Lua and can delete/replace files. | Architecture reference only; no upstream installer execution. Shared local installer uses fixed paths. |
| [Powah Energizing Orb](https://github.com/Zonk1987/CC-Tweaked-Programs/tree/main/Powah%20Energizing%20Orb%20Automation) | MIT via parent | Requires Zonk HAL, scheduler, inventory, recipes, UI, runtime and app modules. Orb writes via pushItems. Startup targets root and absolute lib paths. | IGS uses an original single-Orb queue with configured recipes. The upstream AE2 pattern integration stays separate. |
| [Extreme Reactors Controller](https://github.com/snehpatel937-lab/atm10-extreme-reactors-controller) | MIT | erc.lua targets ER2; autoStart true; exit path changes machine state; missing values often default to zero and capacity guesses. | Read-only telemetry adaptation; original controls excluded. Verify actual computer port API. |
| [Mekanism SCADA](https://github.com/MikaylaFischler/cc-mek-scada) | MIT | Distributed reactor PLC, RTU, coordinator, supervisor and shared networking/graphics. Installer alters root paths; networked PLC scrams on boot. | Use the upstream release on dedicated SCADA computers. IGS reads its documented annunciator outputs through a Redstone Relay. |
| [ME Autocraft](https://github.com/abesto/meautocraft) | Unlicense | AP ME bridge, AE2, monitor and cc.expect/cc.strings. Legacy isItemCrafting/craftItem flow; display-name ambiguity, root startup overwrite, three-second default. | Registry-ID stockpile preview, 30-second polling, no craft submissions. |
| [MineColonies Integrator](https://github.com/Obie342/AE2-Minecolonies-Integrator-MC-1.21.1) | MIT | ME bridge, colony integrator, configured export inventory. Source targets ATM10 5.3.1/AP 0.7.57b. Original live exports and crafting. | Dry-run default. Opt-in deliveries use a named output, allowlisted items, and a request ledger. Live ATM10 validation is pending. |
| [Draconic Reactor Monitor](https://github.com/gmiz42/ATM10-cc-tweaked-Draconic-Evolition-Reactor-Monitoring-System) | MIT | Two-computer Ender modem setup, reactor stabilizer, flux gates; receiver hardcodes channel and can retain stale data. Requires commands API for global alerts; speculative output recommendations. | Local wired read-only adaptation; no wireless, commands or output advice. |
| [Productive Bees Monitor](https://github.com/JustinKolnick/cc-sfm-productive-bees) | Unverified (LICENSE missing in root) | Installer deletes paths, downloads from another repo and GitHub tree. ATM9-oriented; SFM/ME resources. | No source redistribution until license/permission and modern compatibility confirmed. |

Original license files are preserved alongside each derivative. No implicit permission to relicense. Upstream project licenses do not automatically cover dependencies. The suite does not silently run any upstream installer. See module headers for source blob identifiers.

## Test gates

- Verify exact mod versions and peripheral method names using the Control Center Devices tab.
- Validate Lua syntax; test unplugged devices, missing methods and monitors at multiple sizes.
- Test ME scans under load and compare observed counters with in-game GUIs.
- Test stockpile IDs and MineColonies dry-run results with a small isolated inventory.
- Never treat the telemetry UI as a reactor safety mechanism. Preserve independent interlocks.
- Before any live transfer, craft or reactor control, test in a disposable world, confirm failures and rollback behavior, and require explicit opt-in.
