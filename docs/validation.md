# Validation

## Compatibility reference

The local ATM10 profile used for API inspection is Minecraft 1.21.1 with NeoForge 21.1.268. Its launch log shows CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. The profile contains Applied Energistics 2 19.2.20, Refined Storage 2.0.9, Create 6.0.10, Powah 6.2.10, Mekanism 10.7.19.85, and MineColonies 1.1.1435 for 1.21.1.

Inspection confirmed the target-first storage export signature, the modern craft-job methods, the Chat Box options signature, the Energy Detector methods, and the bundled Powah energized steel recipe. Server builds and modpack recipe overrides can differ.

## Automated checks

GitHub Actions checks Lua 5.2 syntax and runs the mocked application, touch, installer, and automation tests. The mocks cover common reads and writes, including duplicate suppression, blocked delivery, interrupted Orb batches, retained history, stale turtle reports, true service age, isolation by bridge/configuration, and fail-closed media speaker selection. Tagged CI checks all installed path bytes against the exact origin commit, not only the URL format.

The dedicated `tests/history-flow.lua` fixture checks read-only flow type matching, valid zero, disconnected/stale/failed states, saved data, time gaps and retention. `tests/history-flow-craftos.lua` exercises the installed launcher and real CraftOS JSON/filesystem in two separate emulator processes; the provided meter methods are simulated. Neither suite certifies live transfer hardware. To repeat the restart fixture, use the variables from the general smoke test below with a fresh, separate test data directory. Put the exact `local revision` from its `install.lua` in the second script argument; use the same data directory for both commands:

```powershell
$pin = 'replace-with-the-40-character-revision-from-install.lua'
foreach ($phase in @('seed', 'resume')) {
  & $craftos --headless --directory $data --mount-ro "igs-src=$repo" --script "$repo/tests/history-flow-craftos.lua" --args "$phase $pin"
}
```

Look for `IGS_FLOW_SEED_PASS` and `IGS_FLOW_RESUME_PASS`. The seeded directory must be separate from the general CraftOS smoke-test directory below.

For a CraftOS smoke test, use the [CraftOS-PC console build](https://github.com/MCJack123/craftos2/releases/tag/v2.8.3). Run from the repository root with a fresh emulator data directory.

```powershell
$repo = (Get-Location).Path
$data = Join-Path ([IO.Path]::GetTempPath()) ('igs-craftos-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $data | Out-Null
$craftos = "C:\Program Files\CraftOS-PC\CraftOS-PC_console.exe" # Adjust to the installed console path.
& $craftos --headless --directory $data --mount-ro "igs-src=$repo" --script "$repo/tests/craftos.lua"
```

The smoke test uses real CraftOS file, JSON, shell, and terminal APIs. It checks omitted versus explicit-null media settings against the real ROM JSON parser using isolated speaker callbacks. It installs the suite from the read-only mount, creates an example config, verifies that a second setup leaves the edited file intact, runs the launcher, edits an alert, exercises service startup and exit, then updates and rolls back. Look for `IGS_SMOKE_PASS`. Append `--args download` to exercise HTTP downloads from the published installer revision.

### Launcher, media queue and write ownership

Use separate fresh CraftOS-PC data directories and the same read-only source mount for `tests/launcher-discovery.lua`, `tests/media-queue-craftos.lua` and `tests/automation-ownership-craftos.lua`. Look for `IGS_LAUNCHER_DISCOVERY_CRAFTOS_PASS`, `IGS_MEDIA_QUEUE_PASS` and `IGS_AUTOMATION_OWNERSHIP_PASS`. The launcher validates narrow and wide shell dispatch. The media fixture runs explicit queued playback using sample files and mocked audio/HTTP. The write fixture runs actual Launcher and supervisor lifecycles with synthetic peripherals, including same-resource conflicts, independent bridges, shared Orb/Colony output, and interrupted-write quarantine. None connects to a live server.

## Media fixtures

The independent host tests can run `lua5.2 tests/media.lua "samples/IGS Playback Test.igsv" "samples/IGS Playback Test.dfpwm"` with a mocked decoder. The release verification should additionally supply the actual upstream ROM paths through `IGS_REAL_DFPWM` and `IGS_REAL_EXPECT`, using the versions below. The ROM implementations are test inputs only; neither is vendored.

| Version | Minecraft 1.21.1 CC:Tweaked release source |
| --- | --- |
| 1.113.1 | [63181e73a14f840a360125e1e6b2be8907d551f3](https://github.com/cc-tweaked/CC-Tweaked/tree/63181e73a14f840a360125e1e6b2be8907d551f3) |
| 1.120.2 | [c7ccc20c756bdd437b09908840485a0e15dc7d7b](https://github.com/cc-tweaked/CC-Tweaked/tree/c7ccc20c756bdd437b09908840485a0e15dc7d7b) |

Official DFPWM decode coverage does not test Minecraft monitor rendering, physical sound, or production HTTP settings.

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

## Maintainer release gate

Test the exact Git archive from a single commit. The tagged release workflow accepts only an annotated release tag with one `IGS_ARCHIVE_SHA256: <64-digit SHA-256>` line. The digest is for the archive that passed the complete release checks, not an individual script. The workflow refuses to publish if its generated ZIP differs; compare bytes and resolve packaging differences before publishing instead of changing the recorded digest without retesting. The beta tag and its installer remain independent. The release archive includes the historical v0.4.0 fixture previews and the current raster guides in `docs/previews/`. Historical image and tag paths are unchanged.
