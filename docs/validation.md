# Validation

## Compatibility reference

The local ATM10 profile used for API inspection is Minecraft 1.21.1 with NeoForge 21.1.268. Its launch log shows CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a. The profile contains Applied Energistics 2 19.2.20, Refined Storage 2.0.9, Create 6.0.10, Powah 6.2.10, Mekanism 10.7.19.85, and MineColonies 1.1.1435 for 1.21.1.

Inspection confirmed the target-first storage export signature, the modern craft-job methods, the Chat Box options signature, the Energy Detector methods, and the bundled Powah energized steel recipe. Server builds and modpack recipe overrides can differ.

## Automated checks

### v0.7.0 Factory Intelligence

The complete install contains 68 files from [the runtime commit](https://github.com/lastnahaj/ComputerCraft-Scripts/commit/1c6844cea96fdaab62f5cf7b6f7e6e50b3a399ed). The release archive includes the pinned installer, tests, examples and documentation. Compare the four download hashes with `v0.7.0.sha256`.

Each of ten independent runs starts with a new extraction, checks the artifacts and rebuilds the offline installer byte for byte. Use nine CraftOS-PC sessions per run, with clean drives except for the paired History sessions.

1. Run the offline installer through ROM import with a simulated file transfer on a 1 MB drive and HTTP disabled. Check clean install, data preservation, upgrade, rollback, interruption, insufficient space and profile selection.
2. Exercise the online installer against simulated pinned responses, including failure paths and the selected profiles.
3. Dispatch all 37 entries through Launcher.
4. Run `tests/intelligence-craftos.lua` with simulated devices. Check confirmed jobs, uncertain transfers, changed limits, retained samples and exports.
5. Run Operations setup, display layout and recovery tests.
6. Exercise the Media Room queue and playlist reload.
7. Check writer ownership, pending jobs and the Colony large-drive regression.
8. Seed retained History.
9. Restart and check History again on the same drive.

Also check upgrade from the previous v0.6.0 release and rollback separately. These checks do not establish in-game file drop behavior, mod interoperability, sound quality or safe operation of physical control loops. Test each connection with writes disabled in the target world.

### v0.6.0 Factory Operations

Both installers deliver the same 63 files from [the runtime commit](https://github.com/lastnahaj/ComputerCraft-Scripts/commit/f935d644590cc40cfd97e0371c03de298291309c). Use the [release checksums](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.6.0/v0.6.0.sha256) to verify the archive, installers and guide. Run the builder from that ZIP with its matching SHA-256. Older builds require their own bundled tools.

Each of ten independent runs starts with a fresh extraction, rechecks the installer bytes and rebuilds the offline asset. Run the seven emulator sessions described below using the v0.6.0 file names and pin, plus `tests/operations-craftos.lua` on a fresh drive with the extracted source mounted at `/igs-src`. Look for `IGS_OPERATIONS_PASS`. This eighth session exercises real shell dispatch, saved filters, a simulated wall monitor, shared readings, device assignments, wizard edits, mute, acknowledgement, reconciliation and installed file checks. Only the two History sessions share a drive.

The ROM import uses a simulated transfer event with HTTP disabled. Pre-release HTTP responses come from the extracted archive. These results do not certify Minecraft drag-and-drop, live hardware or audible playback.

To prepare a future runtime, run `python -B tools/build_online.py --inventory` before committing the program files. After the runtime commit, generate `install.lua` with `python -B tools/build_online.py`. Commit the release separately and run `python -B tests/verify_pin.py` from an LF checkout.

### v0.5.1 Colony fix

Both installers carry the same 55 files from [the pinned runtime](https://github.com/lastnahaj/ComputerCraft-Scripts/commit/a4db333c84257ae58a730372970b7014f60dce0d). The ownership fixture reports 300,000,000,000 bytes free and checks the exact value in the Colony log. It also verifies that Colony waits for the Orb writer to release the shared inventory and can deliver after restart.

Ten independent runs used the seven sessions described below, with a fresh extraction and separate drives for each run. Only the two history sessions share a drive within a run. The offline test uses the ROM import command with a simulated transfer event and HTTP disabled. The online test uses the pinned files with simulated HTTP responses before publication. Live Minecraft transfers and hardware remain outside these checks.

Use the v0.5.1 ZIP and its hash from [the release manifest](https://github.com/lastnahaj/ComputerCraft-Scripts/releases/download/v0.5.1/v0.5.1.sha256) with the builder below. Pass `igs-offline-v0.5.1.lua` to the offline test.

### v0.5.0 player installer

The ATM10 8.7 reference profile lists two CC: Tweaked JARs. Its loaded mod list records CC: Tweaked 1.120.2 and Advanced Peripherals 0.8.2a on Minecraft 1.21.1, NeoForge 21.1.268 and Java 21.0.7.

Ten independent runs used fresh extractions of the same release ZIP and separate computer directories. Each run rebuilt the companion, compared the bytes and exercised seven CraftOS-PC sessions. Those sessions covered offline installation, the existing installer with simulated downloads, launcher dispatch, media queues, automation ownership and two launches with a shared history drive. All ten passed.

| File | SHA-256 |
| --- | --- |
| `igs-control-v0.5.0.zip` | `ddc4c21288e8809d6fea8323346855c45ee8546044e929dca18112b5a19ffaaa` |
| `igs-offline-v0.5.0.lua` | `3181d86500f66bcc919fce0b0fe2f6c4533245a7f6fb1400c5f385870751049b` |
| `install.lua` | `8454288b5c00a797a9b6fb987a432687daccaf09fdb31fad46ea9fcb8524303a` |

Build from the repository root with Python 3 and an unused output filename.

~~~text
python tools/build_offline.py igs-control-v0.5.0.zip ddc4c21288e8809d6fea8323346855c45ee8546044e929dca18112b5a19ffaaa igs-offline-v0.5.0.lua
~~~

For the offline session, set `standardsMode` to true, `computerSpaceLimit` to 1000000 and `http_enable` to false in a fresh emulator's `config/global.json`. Mount the companion's folder read-only at `/package` and the extracted ZIP's `atm10` at `/expected`. Run `tests/offline.lua` with `--args igs-offline-v0.5.0.lua`. Look for `IGS_OFFLINE_PASS apps=27`.

The ROM import program receives a simulated transfer event. The test verifies every installed byte, launch paths, full-drive refusal, a truncated write, interrupted staging, recovery between renames, failed promotion, occupied backup and rollback names, upgrade and rollback. Sentinels cover startup, settings, alert history, Orb state and Colony deliveries. Live drag-and-drop, server transfer policy, sound and physical mod peripherals remain unverified.

Standards mode limits the disk size reported to Colony. The v0.5.0 exporter can fail formatting large host drive sizes outside that mode. The fix ships in v0.5.1.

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

For v0.5.1 and later, use `TZ=UTC` for the release archive. Record both `IGS_ARCHIVE_SHA256` and `IGS_OFFLINE_SHA256` in the annotated tag. The release job verifies both digests before uploading any assets.

Rebuild v0.5.0 from commit `1ba7113ac84762dc5b988fe4e17043a3ecd15fe7` with `TZ=CST6` and Git line-ending conversion disabled. Git stores local wall time in ZIP headers. This archive records December 16, 2026 at 19:32 UTC−6. UTC packaging changes the header bytes. Check all four downloads against [the v0.5.0 manifest](releases/v0.5.0.sha256).

Test the exact Git archive from a single commit. The tagged release workflow accepts only an annotated release tag with one `IGS_ARCHIVE_SHA256: <64-digit SHA-256>` line. The digest is for the archive that passed the complete release checks, not an individual script. The workflow refuses to publish if its generated ZIP differs; compare bytes and resolve packaging differences before publishing instead of changing the recorded digest without retesting. The beta tag and its installer remain independent. The release archive includes the historical v0.4.0 fixture previews and the current raster guides in `docs/previews/`. Historical image and tag paths are unchanged.
