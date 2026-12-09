# Screen previews

These captures come from the Lua screens running against sample peripherals in a mocked CC: Tweaked environment. The renderer uses a desktop monospace font. Values are illustrative.

[Launcher and overview](#launcher-and-overview) · [Energy and reactors](#energy-and-reactors) · [Storage and logistics](#storage-and-logistics) · [Inventory and diagnostics](#inventory-and-diagnostics)

## Launcher and overview

### Launcher

Wide displays show a category sidebar and application cards. Small monitors use the compact list.

![Launcher first page](../assets/screens/launcher.png)

![Launcher second page with Colony, Reactor, Draconic, and the inventory modules](../assets/screens/launcher-more.png)

### Control Center

![Control Center power tab](../assets/screens/control-center.png)

### Installer

![Installer showing a completed installation](../assets/screens/installer.png)

## Energy and reactors

### Energy

![Energy dashboard](../assets/screens/energy.png)

### Powah

![Powah dashboard](../assets/screens/powah.png)

### Mekanism

![Mekanism dashboard](../assets/screens/mekanism.png)

### Mekanism SCADA

![SCADA annunciator inputs showing a simulated facility alarm](../assets/screens/scada.png)

### Extreme Reactors

![Extreme Reactors dashboard](../assets/screens/reactor.png)

### Draconic

![Draconic reactor dashboard](../assets/screens/draconic.png)

## Storage and logistics

### Storage

![Storage browser with quantities](../assets/screens/storage.png)

### AE2

![AE2 dashboard on a wide monitor](../assets/screens/ae2-wide.png)

[View the compact AE2 layout](../assets/screens/ae2.png).

### Stockpile

![Stockpile dashboard with an entry below target](../assets/screens/stockpile.png)

### Colony

![Colony dry-run preview with one unresolved request](../assets/screens/colony.png)

## Inventory and diagnostics

### Inventory

![Inventory overview](../assets/screens/inventory.png)

### Apiary Output

![Apiary output inventory](../assets/screens/apiary.png)

### Orb Inventory

![Orb inventory](../assets/screens/orb.png)

### Diagnostics

![Peripheral diagnostics overview](../assets/screens/diagnostics.png)

## Refresh the captures

From the repository root, use Lua 5.2 and Java 21 to regenerate the images.

```sh
mkdir screen-grids
lua5.2 tests/screens.lua screen-grids
java tools/RenderScreens.java screen-grids assets/screens
```
