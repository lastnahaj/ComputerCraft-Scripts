# Local automation write ownership

Copyright © 2026 Infinite Gaming Servers. By LastNahaj.

Restock, Powah Orb Automation and Colony still start in **Preview** unless their existing configuration explicitly enables live writes. This protection coordinates those IGS programs on **one** CC:Tweaked computer. It changes neither Minecraft permissions nor their files, recipes, delivery ledgers or normal automation settings. It is not available to other programs and is not a cross-computer lock.

| Program | What one local writer owns |
|---|---|
| Stockpile Restock | Craft requests for that exact connected bridge name. Another exact bridge name is independent. |
| Powah Orb Automation | The one local `orb-state.json` ledger and the exact exposed names of the source, Orb and output. Different Orb configurations still share that local ledger. |
| Colony | The one local delivery ledger plus the exact exposed output inventory name. Colony's live exporter does not submit crafts; it may share an AE2 bridge with Restock. |

Different names may still reach the same AE2/RS network, device, storage controller or inventory. A directly attached side and a wired name are not assumed to be aliases. Use Diagnostics to verify your names and wire each writable path once. Keep one operator per real machine or network regardless of how many names it advertises. Other ComputerCraft computers and non-IGS programs are not coordinated.

## Start and hand over a live writer

1. Confirm the bridge or output inventory in **Diagnostics**, open the intended app in Preview, and confirm its target, proposed work and ledger.
2. Run one live instance. Either launch the appropriate app or start its existing supervisor with `igs-control/services.lua start` (`headless` on a dedicated computer). A foreground app opened after its supervisor is running observes the worker. A foreground writer started first is not silently switched into an observer.
3. Run `igs-control/services.lua status` on that computer to see worker states and exact local write owners, including standalone programs when no supervisor is running. A local conflict displays **Writer blocked** and identifies the holder. A blocked app doesn't take over automatically.
4. Exit the standalone app or run `igs-control/services.lua stop`, then check that its write resources are no longer listed. Only then relaunch the desired app or restart its supervisor. If you change an Orb's input, Orb or output names, stop it before changing the configuration, and resolve any active batch before starting it again. The control command does not cancel accepted Minecraft crafts or reverse deliveries.

## Device assignments and saved requests

[Operations](operations.md) can restrict local craft and inventory claims to a computer ID. Apply the same assignment independently on each computer. The rule cannot detect aliases or other computers. Restock saves intent before submission in `/igs-control-data/restock/`. If it cannot confirm the outcome after restart it holds the request for review. Older versions ignore these holds. Reconcile before downgrading.

## If a write was interrupted

A normal supervisor stop allows up to five seconds for an in-progress guarded cycle to finish. A timed-out or interrupted cycle can leave **Review before reboot** next to its resource in `services.lua status`. That does **not** prove the last request failed. Waiting, reopening the program or stopping the supervisor again cannot clear this local hold.

1. Leave the affected program disabled. Exit its standalone app or stop the supervisor. Check all named devices in `services.lua status` and back up the settings and ledger before reconciling them.
2. Check the physical outcome **before** any retry. For Restock, inspect active crafting jobs and item counts in the AE2/RS terminal. For Orb, compare its actual contents, input/output inventories and `/igs-control-data/orb-state.json`, including any active, finishing or draining batch. For Colony, compare the actual destination and requested/delivered counts with `/igs-control-data/colony/deliveries.json`; keep any pending delivery entry while the result is uncertain. Do not erase or change a ledger merely to dismiss a writer warning.
3. If you cannot tell what happened, keep writes disabled. After reconciliation, verify the affected module's `enabled` setting is still `false` so its startup service cannot resume writes. Reboot **only that ComputerCraft computer** to clear its in-memory hold. Check `services.lua status` again, reopen in Preview, and explicitly enable and start one writer once counts and state are correct. Other computers, Minecraft jobs, configs and ledgers are unaffected by clearing the local hold.

## Validation and limits

`tests/automation-ownership.lua` checks atomic multi-resource reservation, same-computer conflicts, independent resources, interruption and explicit takeover. `tests/automation-ownership-craftos.lua` runs actual CraftOS-PC Launcher, multishell and service entrypoints with synthetic bridges and inventories, including an interrupted call, restart and exact shared Orb/Colony output. It does not certify live ATM10 peripherals, real AP tick timing, physical wiring, or safe multi-computer automation.
