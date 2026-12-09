# Validation

## Compatibility reference

The local ATM10 profile used for API inspection is Minecraft 1.21.1 with NeoForge 21.1.268. Its launch log shows CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. The profile contains Applied Energistics 2 19.2.20, Refined Storage 2.0.9, Create 6.0.10, Powah 6.2.10, Mekanism 10.7.19.85, and MineColonies 1.1.1435 for 1.21.1.

Inspection confirmed the target-first storage export signature, the modern craft-job methods, the Chat Box options signature, the Energy Detector methods, and the bundled Powah energized steel recipe. Server builds and modpack recipe overrides can differ.

## Automated checks

GitHub Actions checks Lua 5.2 syntax and runs the mocked application, touch, installer, and automation tests. The mocks cover common reads and writes, including duplicate suppression, blocked delivery, interrupted Orb batches, retained history, and stale turtle reports.

For a CraftOS smoke test, use the [CraftOS-PC console build](https://github.com/MCJack123/craftos2/releases/tag/v2.8.3). Run from the repository root with a fresh emulator data directory.

```powershell
$repo = (Get-Location).Path
$data = Join-Path ([IO.Path]::GetTempPath()) ('igs-craftos-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $data | Out-Null
CraftOS-PC_console.exe --headless --directory $data --mount-ro "igs-src=$repo" --script "$repo/tests/craftos.lua"
```

The smoke test uses real CraftOS file, JSON, shell, and terminal APIs. It installs the suite from the read-only mount, creates an example config, verifies that a second setup leaves the edited file intact, runs the launcher, edits an alert, exercises service startup and exit, then updates and rolls back. Look for `IGS_SMOKE_PASS`. Append `--args download` to exercise HTTP downloads from the published installer revision.

## ATM10 test world

Use a disposable world with the server's mod versions. Record the result for each installed integration before enabling it on a shared server.

| Integration | Test |
| --- | --- |
| ME/RS restocking | Preview against a known count. Enable a small batch with a real pattern. Verify one submission during calculation and a new request only after the job finishes. |
| Colony | Preview one request, then export an allowlisted item to a named test inventory. Scan twice while the request stays open and verify one delivery. Disconnect the destination and confirm the panel pauses. |
| Powah Orb | Run one verified recipe. Confirm partial input, blocked output, and restart cases with dedicated chests. |
| Fluids and Create | Compare displayed volumes, stress, RPM, and train state to the in-game readings. Unplug a device and check the relevant panel. |
| SCADA and alerts | Assert a wired SCADA output in the test facility, then clear it. Confirm the monitor alarm and an optional private Chat Box notification. |
| History and fleet | Restart the dashboard, confirm retained samples, and stop a turtle agent until its report expires. |
