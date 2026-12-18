# Factory Operations

Press **O** or tap **OPS** in Launcher. The **!** marks an unacknowledged active alert in the last saved journal. For a guided first session, run `igs-control/setup.lua wizard`.

Use a terminal or an Advanced Monitor at least 16 columns wide and six rows tall. Tap a row to open it. Use the arrow keys to move or page, **Enter** to select, **Backspace** to go back and **Q** to exit. In text fields, use the computer keyboard or paste. Choose **Save** to apply a value. Module settings have a separate final confirmation.

## Set up a wall

1. Connect the wired modems and open **Devices and rooms**. Give each device a short alias and a room. Saved names stay visible with an exclamation mark when disconnected. The original peripheral name is still used for calls.
2. In **Displays and widgets**, select **Terminal** or a monitor. Choose automatic or one to three columns. Narrow displays reduce the column count to fit.
3. Select a widget to move or hide it. Use **+** to restore it. **Source** pins a specific device or saved history channel. Auto uses the first compatible entry in name order. A pinned source reports a missing connection instead of silently choosing another device.
4. Enable **Wall output** only on monitors you want Operations to draw on. Open **Dashboard**. The primary display stays active and each secondary display pages independently. Exit with **Back** on the primary or **Q**. Returning to the menu stops wall updates.
5. For a dedicated kiosk, run `igs-control/operations.lua "" kiosk` from the computer, or `igs-control/operations.lua monitor_0 kiosk` to put controls on a monitor. No startup file is created.

Power shows stored native units or detector FE/t. Storage totals bridge items. Reactor shows fuel, burn rate or status depending on the port. Fluids totals the reported tank contents in mB. Alerts shows saved state. History plots up to 20 recent points. Services counts running and unhealthy workers. A dashboard refresh shares readings across outputs. The default is 10 seconds. Choose 5 to 300 seconds under **Settings**.

## Configure the computer

- **Settings** saves the IGS, Industrial or Contrast palette, launcher display, compact layout and optional remembered search, category and Ready filter. A missing preferred monitor falls back to the computer. An explicit launcher argument overrides the preference.
- **Module settings** loads a template or existing JSON. Enter nested sections, pick connected devices, toggle options and adjust numbers. Stop services and writers before saving. Backing out of the module discards the draft. Use `setup.lua edit <module>` for custom structures. Existing enabled configurations can still perform writes when you run them.
- **Writer computer** restricts an exact local craft bridge or inventory to the specified computer ID. Leave it blank to remove the restriction. Configure every computer involved. This does not coordinate across computers or detect multiple names for the same physical inventory. [Write safety](write-safety.md)

## Handle an incident

Run Factory Alerts or its configured service to populate the journal. **Notifications** shows recorded active rules and the latest changes (128 by default), with UTC times. Select an active rule to acknowledge that occurrence. A new activation needs a fresh acknowledgement. Muting pauses chat for 15 minutes while monitoring continues. Optional recovery messages and notification severity are configured under Alerts. Network delivery can be uncertain if power fails during a send.

**Updates and recovery** shows disk space, the installed version and the latest errors (32 by default). **Check latest** uses the public GitHub API only when selected. **Validate** compares the selected files (67 for complete) listed in the local manifest against their path and byte checksums. Both installers also verify the manifest itself. Use the release SHA-256 list to verify downloads.

Place a trusted release installer at `/igs-install.lua`, `/install.lua` or `/igs-offline-v0.7.0.lua`. Close other apps and stop workers. Select **Install or roll back**, check the filename and confirm. The selected local Lua file runs with the computer's permissions. Relaunch after the installer exits. If the active folder is missing, run the rollback command from the shell. [Installation and rollback](../README.md#update-and-rollback)

Archive moves an existing backup, rollback or staging folder to a timestamped name on the same drive. This preserves its contents and consumes the same space. If an interrupted update left only the backup, restore it first.

For **Review restock jobs**, compare each saved request with the bridge queue and the physical stock. Stop the writer. Only mark a job reconciled when you are certain a repeat request is safe. This action allows subsequent submissions. It cannot cancel an existing craft. Retain all saved data when downgrading. Earlier versions do not enforce these new holds.

## Layouts and editing in v0.7.0

Save up to 16 named layouts. Duplicate a widget to compare two devices, pin each copy separately and set a width of one to three columns. Use page rotation for a shared wall and choose the home view for the next visit. Use the sidebar and search controls to find settings. The number pad handles numeric changes on touchscreens. Text fields still accept keyboard input and paste. Edit nested rules in the corresponding JSON file when a form does not expose the field.

Use Diagnostics to export a device report. Check device names before sharing it. See [Factory Intelligence](intelligence.md) for retention and sampling controls.
