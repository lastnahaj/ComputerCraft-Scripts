# Mekanism SCADA

IGS can display annunciator outputs from [cc-mek-scada](https://github.com/MikaylaFischler/cc-mek-scada). The SCADA Coordinator is the operator console. IGS reads separate redstone relay inputs and has no reactor controls.

## Deploy SCADA

Use the [v1.11.1 release bundles](https://github.com/MikaylaFischler/cc-mek-scada/releases/tag/v1.11.1). On a desktop with PowerShell, run the following from the IGS repository to download and verify all six bundles. The command saves files without running them.

```powershell
./tools/Fetch-Scada.ps1
```

Use `-Role coordinator` to fetch just the Coordinator and common bundle. Supported role names also include `reactor-plc`, `rtu`, `supervisor`, and `pocket`.

Transfer the common bundle and matching role bundle to each dedicated SCADA computer. Run the role bundle there by following the [upstream offline installer guide](https://github.com/MikaylaFischler/cc-mek-scada/wiki/Alternative-Installation-Strategies). A typical facility has one PLC per reactor, one Supervisor, one Coordinator, and RTU Gateways for the remaining equipment. The Pocket app is optional. Follow [upstream System Setup](https://github.com/MikaylaFischler/cc-mek-scada/wiki/System-Setup) for peripherals, network configuration, and displays. Start with a test facility before deploying to the server.

## Wire the IGS display

1. Configure the [SCADA redstone outputs](https://github.com/MikaylaFischler/cc-mek-scada/wiki/RSIO) you want to monitor on the SCADA side.
2. Route those outputs to separate input faces on a CC: Tweaked Redstone Relay. Expose that relay to the IGS computer over a wired modem.
3. Copy `/igs-control/scada/example.json` to `/igs-control-data/scada.json`. Edit each configured output to match the relay name and input face. Remove unused entries.
4. Open **Reactors → Mekanism SCADA** in the IGS launcher.

| Output | Display |
| --- | --- |
| `F_ALARM` | Facility alarm |
| `F_MATRIX_CHG` | Induction matrix signal from 0 to 15 |
| `U_ALARM` | Unit alarm |
| `R_PLC_FAULT` | PLC access fault |
| `R_PLC_TIMEOUT` | PLC timeout |
| `R_ACTIVE` | Reactor active signal |

A deasserted input is a low redstone signal. A disconnected wire can also read low, so confirm alarms and reactor state at the Coordinator. IGS reports unavailable relay peripherals separately.

Bypass the launcher with `igs-control/scada/monitor.lua monitor_0 /igs-control-data/scada.json` to select a particular monitor and bindings file. Pass `""` for the monitor to use the terminal.
