# TWImmortal

All-in-one adblock, auto drops and channel points, chat and player declutter, slider sleep timer, PiP control, and QoL tweak for Twitch on rootless iOS 15 to 16 (`arm64` / `arm64e`, ElleKit).

## Features

- **Ad-Blocking:** Stream HLS ad-block proxy (optional Control D DoH or Sofia HTTP fallback), feed/headliner ad removal, client VAST ad suppression, and app update popup blocking.
- **Chat & Player Clean-up:** Auto-accept channel chat rules (with a toggle to disable and accept manually), hide mature content warning banners, keep mod-deleted messages, confirm follow/unfollow, and optional toggles for hiding Hype Train, leaderboards, pinned messages, polls, predictions, chat header, bits, subscribe buttons, and clip button.
- **Sleep Timer & Playback:** Native slider + preset chips + custom minutes sheet accessible from both **TWImmortal Settings** and Twitch's in-player/chat **Sleep Timer** menu, with optional screen lock on expire and early shutdown if the stream goes offline. Also includes raid blocking, offline autoplay blocking, Audio-Only mode, and PiP control.
- **Automation & Feed:** Auto-claim Drops and Channel Points, background audio playback, feed watch-limit bypass, and optional toggles to hide Stories, short-form Clips/Reels, story promos, and Recommended/Offline sections on the Following tab.
- **Quick Settings Access:** Open **TWImmortal Settings** from your Account Menu or directly from the docked bar at the bottom of the video player gear menu.

## Requirements

- Rootless jailbreak (Dopamine) on iOS 15.0 to 16.x (`arm64` / `arm64e`)
- ElleKit
- Twitch iOS app (`19.4`+)

## Installation

Download the latest `.deb` from GitHub Releases (or build from source below), install via Sileo, Zebra or `dpkg -i` over SSH, then respring (`sbreload`) so SpringBoard loads `TWImmortalSB.dylib` for sleep-timer screen locking.

## Building

Requires [Theos](https://theos.dev/) configured for rootless (`THEOS_PACKAGE_SCHEME = rootless`):

```bash
make clean package FINALPACKAGE=1
```

## Support

If you find TWImmortal useful and want to support ongoing updates:

[![Buy Me A Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://buymeacoffee.com/turkbro)
