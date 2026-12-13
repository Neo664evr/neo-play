# Neo Play

A small Swift launcher for streaming a paired computer to a Mac with [Moonlight](https://moonlight-stream.org/). Choose a host and an application once, then open Neo Play. Moonlight handles streaming, pairing and input. This is not a new streaming engine or a game installer.

## Build and run

1. Use macOS 13 or newer with Xcode Command Line Tools and a Swift 5.9+ toolchain. Install [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt/releases) in your user or system Applications folder. Options target Moonlight Qt 6.2.0. On a computer you control, configure a compatible host such as [Sunshine](https://github.com/LizardByte/Sunshine). Use a trusted private network and pair in Moonlight. Test the desired app there and quit the client.
2. From this source directory, run:

```sh
./build.sh
./Tests/check.sh
open "build/Neo Play.app"
```

3. In **Connect**, enter your paired host address and the exact application title. The default policy accepts only private and shared-range IPv4 addresses. To enter a DNS name or another address, change **Privacy** and confirm the host when connecting. **Save** writes settings locally. **Start stream** saves, then opens Moonlight.

For an offline test, run `"build/Neo Play.app/Contents/MacOS/NeoPlay" --check config.example.json`. The reserved example hostname is deliberately nonworking. The offline check prints options without the host or target. It does not verify reachability, pairing or game compatibility. If Moonlight is already open the launcher brings it forward instead of starting another stream. Quit Moonlight before switching profiles. The build makes a local ad-hoc signed bundle, not a notarized distribution. The icon is drawn from Swift source; an optional local Resources/AppIcon.icns overrides it.

## Settings

- Video: defaults to 1080p at 60 fps, hardware decoding, H.264 at 20,000 kbps, 1,100-byte packets, no HDR, V-Sync or frame pacing. Select 720p to 4K, 30 to 120 fps, optional performance stats or smoothing, and change codec to HEVC or auto and bitrateKbps to an integer from 1000 to 100000. Hardware support and network conditions matter. No latency or frame-rate guarantee.
- Pointer: windowed with absolute coordinates and system-key capture disabled. The pointer can leave the window; Moonlight may hide the local cursor inside the video. Fullscreen can lock it again. Optional **Fill usable screen** attempts to resize the window on the main display without entering fullscreen. This works only if Accessibility permission is already available; it never prompts or grants access. Otherwise the ordinary window remains.
- Input: one controller. Set wiredXbox to true to try SDL HIDAPI for wired Xbox-compatible controllers while disabling the MFi backend for this process only. It is not a USB-only filter. Set backgroundGamepad to true only if you want input sent while another app is focused.
- Audio: stereo, 5.1 or 7.1. No microphone forwarding. audioOnHost requests playback on the host too. muteWhenInactive mutes client audio on focus loss. Both default to false.

## Security and provenance

Only use trusted copies of Moonlight and a host you own or have permission to use. Do not expose host ports publicly. Host and target are passed as arguments without a shell; they may appear in local process listings and Moonlight logs. Never put credentials or pairing codes in this file. Settings are saved in `~/Library/Application Support/Neo Play/config.json` with owner-only permissions. No credentials are needed. The private address filter is a numeric range check, not a guarantee of network trust. Keep local configuration, logs and build products out of source control. The launcher does not install drivers, make firewall changes, collect analytics or implement pairing. Its configuration parser ignores unknown JSON fields.

The MIT license covers this project's original launcher, icon source, scripts and documentation only. Moonlight and Sunshine are independent projects governed by their respective licenses; no third-party binaries, game assets or source code are bundled. See the [Moonlight CLI definitions](https://github.com/moonlight-stream/moonlight-qt/blob/v6.2.0/app/cli/commandlineparser.cpp) for supported options.
