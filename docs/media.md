# IGS Media Room

Copyright © 2026 Infinite Gaming Servers. IGS project by LastNahaj.
The Media Room player and exporter are original IGS files. No CraftFM, YouCube, film, or music files were copied. The five-second Playback Test uses FFmpeg's synthetic video and audio sources.

## Run it on ATM10

1. On an advanced computer, attach an advanced monitor to the **top**, or expose it with a wired modem and networking cable. Wired peripherals must be enabled at the modem; the network monitor name is normally something like `monitor_0` rather than `top`.
2. Attach speakers directly or connect them with wired modems. Run `peripherals` in CraftOS to check names. Media Room uses visible speakers only when the `speakers` setting is omitted. If present, it uses only the reachable names listed there. Don't run a second player on the same speakers.
3. Copy your media into `/igs-control-data/media/` on that computer, or into `media/` on an inserted floppy. If supported by your client, drag the files onto an advanced computer's terminal window. They land in the computer's root, so create the folder with `mkdir /igs-control-data/media` and use `mv` to put them there.
4. Open `igs-control/launcher.lua top` (use the network monitor name if applicable), browse to **Media → Media Room**, then tap your item. You can also run `igs-control/media.lua top` directly. On a computer terminal, omit the monitor argument. Use the arrow keys and Enter, Space to stop, or Q to return. The monitor has touch buttons. Tap **Scan** after changing files. Volume changes affect subsequent audio buffers.
5. Try the optional [IGS Playback Test files](../samples/README.md) from the release ZIP first. The movie needs a color display at least **26×12 text characters**. It plays 5 seconds of low-volume tone and motion. Lower the monitor's text scale or export a smaller movie if the display is undersized.

This is low-resolution in-world video, not HD streaming. Wireless pocket control and Smart Glasses are not included. Chunk loading, server TPS, network latency and speaker range affect playback. The player does not write, move or cache media on disk. It is a bounded local/curated player, not an account, DJ queue, external YouTube/CraftFM/YouCube bridge, or popular-streaming-service client.

## Convert your own or licensed content

Use Python 3.9+ and FFmpeg/ffprobe 5.1+ with the DFPWM encoder. Source files must be local. The exporter cannot fetch playlists or use network protocols.

~~~shell
python tools/media_encode.py my-clip.mp4 ./media --stem my-clip --width 32 --height 12 --fps 4 --seconds 20
ffmpeg -nostdin -i my-track.ogg -vn -ac 1 -ar 48000 -c:a dfpwm my-track.dfpwm
~~~

Create `./media` first. Movies use an `.igsv` file and optional `.dfpwm` soundtrack, with matching basenames. Pass `--silent` for a silent export. Raw MP4 and YouTube URLs do not play on a CC display. Audio alone uses 6 KB/s; on the stock 1,000,000-byte computer disk or 125,000-byte floppy, test short clips first.

## Authorized HTTPS media (optional)

Store a curator-owned `media.json` in `/igs-control-data/`:

~~~json
{
  "volume": 0.6,
  "speakers": ["speaker_1", "speaker_2"],
  "tracks": [
    {
      "title": "My licensed film",
      "video": "film.igsv",
      "audio": "film.dfpwm",
      "videoUrl": "https://media.example.org/film.igsv",
      "audioUrl": "https://media.example.org/film.dfpwm"
    },
    {
      "title": "My licensed album",
      "audio": "song.dfpwm",
      "audioUrl": "https://media.example.org/song.dfpwm"
    }
  ]
}
~~~

Omit `speakers` for intentional automatic discovery. List one to 32 exact, unique names to restrict audio. An explicit empty, null or invalid list, unreadable or non-object configuration, or no reachable listed speaker disables audio rather than falling back to all speakers. In this state, audio-only items do not open or request their source; movies play silently without opening their soundtrack. **Scan** after changing settings or wiring. Replace or remove the example URLs. Use exact direct HTTPS links to assets you control or are licensed to use. Redirects, executable Lua downloads and credentials are not supported. Local copies take precedence without a network request. A movie can play silent if its optional remote soundtrack fails. Don't loosen CC:Tweaked's private-network protection. Stock ATM10 allows 16 MiB per HTTP response and 524,288 bytes per manual file upload. Live-host settings may differ.

## Platform and upstream review

- The [official ATM10 8.7 client archive](https://www.curseforge.com/minecraft/modpacks/all-the-mods-10/files/10130060) manifest pins Minecraft 1.21.1, NeoForge 21.1.268, [CC:Tweaked 1.113.1](https://www.curseforge.com/minecraft/mc-mods/cc-tweaked/files/5714512), and [Advanced Peripherals 0.8.2a](https://www.curseforge.com/minecraft/mc-mods/advanced-peripherals/files/9061581). The [official 8.7 server ZIP](https://www.curseforge.com/minecraft/modpacks/all-the-mods-10/files/10130202) contains both CC:Tweaked 1.113.1 and 1.120.2 in `mods/`. These are archive findings, not a report of what the IGS host loads. Check the staging instance and its server log; don't modify production based on this note.
- [CC:Tweaked](https://tweaked.cc/peripheral/speaker.html) supplies the audio decoder, audio buffering and display APIs. The module needs no Advanced Peripherals dependency.
- [CraftFM](https://craftfm.cc/) offers a monitor, queue and glasses experience, but at review its public installer fetched changing code and used enrollment. It isn't bundled or required.
- The GPL-3.0 [YouCube client](https://github.com/CC-YouCube/client) is archived. Its [separate media service](https://github.com/CC-YouCube/server) introduces hosting and conversion dependencies. Neither is bundled. IGSV1 local media has no streaming-service requirement.

## Validation

`tests/media.lua` drives the actual `atm10/media.lua` entrypoint under Lua 5.2 with mocked CC I/O. It accepts sample movie and soundtrack paths and can load the CC:Tweaked ROM decoder via `IGS_REAL_DFPWM` and `IGS_REAL_EXPECT`. Tests cover touch actions, two speakers and backpressure, local precedence with disabled HTTP, HTTP errors and stale responses, movie format, corrupt video, fail-closed speaker selection, no request for muted soundtracks, and palette cleanup. Before multiplayer rollout, confirm monitor/speaker playback, app exit, server TPS behavior, and authorized HTTPS playback on a copied ATM10 instance.
