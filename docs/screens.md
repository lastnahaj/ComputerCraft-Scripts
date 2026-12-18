# Terminal captures

Copyright © 2026 Infinite Gaming Servers. By LastNahaj.

[Current v0.5.0 screenshots are in the application gallery.](previews/README.md)

**Rendered from Control Suite v0.4.0 output with sample data.** The published PNGs use the real Lua terminal grids and an alternate documentation font. They are not in-world screenshots or records of live machine activity.

[Open the three-screen workflow sheet](../assets/control-suite-workflows.png). On a small display, open the relevant image on its own rather than trying to read every label in the sheet.

## Start from the launcher

[![Compact v0.4.0 launcher displaying fixture peripherals](../assets/control-suite.png)](../assets/control-suite.png)

**40×14 terminal cells.** This is the actual compact mode, not a resized wide layout. [Full-width layout, 72×17 cells](../assets/screens/v040-launcher-wide.png).

## Check a worker's observed state

[![Coverage Service readiness fixture: Alerts stopped, History stale, Restock running in Preview](../assets/screens/v040-service-readiness.png)](../assets/screens/v040-service-readiness.png)

**72×22 terminal cells.** Alerts is configured but stopped. History's last sample is 190 seconds old and marked stale. Restock has a 4-second-old sample and is running in Preview. The read-only page did not start or command any worker.

## Tell whether Media Room will use speakers

[![Synthetic test clip decoded as SILENT MOVIE with an explicit empty speaker list](../assets/screens/v040-media-silent-movie.png)](../assets/screens/v040-media-silent-movie.png)

**40×15 terminal cells.** One decoded frame from the synthetic [Playback Test](../samples/README.md). An explicitly empty speaker list disables audio. [Library with two detected mock speakers](../assets/screens/v040-media-library.png) · [Library showing audio off](../assets/screens/v040-media-audio-disabled.png)

The media captures do not verify physical speaker output, timing or the monitor's in-world appearance.

## Provenance

* The launcher, service readiness and media cells were recorded from the actual `v0.4.0` Lua programs using offline monitor fixtures. Coverage status and speaker endpoint names are sample values.
* Text uses [DejaVu Sans Mono Bold and DejaVu Sans 2.37](https://dejavu-fonts.github.io/License.html), derived from Bitstream Vera (© 2003 Bitstream, Inc.; Bitstream Vera is a trademark of Bitstream, Inc.). DejaVu changes are public domain. No font files, rendered ComputerCraft glyphs or extracted ComputerCraft artwork are distributed.
* The renderer uses actual recorded positions, palette values and text. IGSV1 frame data is drawn as 2×3 raster cells. The workflow sheet adds margins and explanatory captions outside the captured terminal areas.
