# Find and open Control Suite apps

Copyright © 2026 Infinite Gaming Servers. By LastNahaj.

The launcher still starts with every app in its existing category and order. Your existing favorites open from the same launcher settings file; there is no migration. Search and the Ready filter last only for the current launcher session.

## Start

Run `igs-control/launcher.lua` on the computer. To use a wired Advanced Monitor, pass its peripheral name, for example `igs-control/launcher.lua monitor_0`. Use `top` only if the monitor is directly attached on the top side. A display needs at least **16×5 cells**; the two-column view uses **62×15 cells** or larger.

| Action | Computer keyboard | Advanced Monitor or mouse |
| --- | --- | --- |
| Find an app | Press **/**. Type or paste on the computer. | Tap **FIND**, then type on the attached computer. The monitor does not have a text keyboard. |
| Use matches | Press **Enter** to accept the search; press it again to open the selected app. | Tap **APPLY**, or tap a result once to select it. Open the app from the result list. |
| Cancel editing or clear search | **Esc** cancels an edit or clears the applied search. | Tap **BACK** while editing. Tap **CLEAR** on a compact screen, or select a category on a wide screen. |
| Show only eligible apps | Press **R** while browsing. Press it again to show ready and unavailable entries. | Tap **READY**. Tap **READY ON** (or **RDY ON** on a small screen) to remove the filter. |
| Browse, open, save favorite, exit | **Tab** changes category; arrows move; **Enter** opens; **F** saves a favorite; **Q** exits browsing. | Use the category control, rows, **OPEN**, **+ / ***, and **EXIT**. |

Search looks across categories and matches every entered word against app names, categories, short descriptions and app IDs, without matching letter case. For example, try `site weather` or `peripheral tools`. Search is limited to 64 printable characters; paste does not run commands. While the search field has focus, letters are search text, not launcher shortcuts. **Tab** during browsing goes to the next category and also clears the applied search.

**Ready** means the app file exists and the launcher found matching advertised peripheral capabilities where required. It does not say a device is working, a service is running, or an automation is allowed to write. An unavailable selection shows the registry's reason, clipped on small displays. Use a larger monitor or Diagnostics if the full reason doesn't fit. Connection changes update the list; the launcher checks availability again before opening an app. Use each app's guide for its own configuration and its preview or write rules.

## Verify

From the project root, run:

~~~shell
lua tests/launcher.lua
lua tests/launcher-discovery.lua
lua tests/screens.lua
~~~

An optional output directory argument records actual terminal cells from the launcher fixtures. The test verifies narrow and wide views, touch and keyboard input, bounded search, availability updates, and palette restoration.

To verify real CraftOS shell dispatch and favorites persistence, use a fresh [CraftOS-PC 2.8.3](https://github.com/MCJack123/craftos2/releases/tag/v2.8.3) data folder, mount the exact source read-only at `/igs-src`, and run `tests/launcher-discovery.lua` as its boot script. Look for `IGS_LAUNCHER_DISCOVERY_CRAFTOS_PASS`. In that disposable emulator, a Diagnostics marker proves the launch without starting a recurring display task. Monitor touches and peripheral changes are separately tested with fixtures; this isn't testing physical monitors or live peripherals.
