# TWImmortal

All-in-one adblock, auto drops and channel points, chat and player declutter, slider sleep timer, PiP control, and QoL tweak for Twitch on rootless iOS 15 to 16 (`arm64` / `arm64e`, ElleKit).

## Screenshots

| Ad-Blocking | Chat & Player Clean-Up | Sleep & Playback | Automation & Feed |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/ad-blocking.jpg" width="200" alt="TWImmortal Ad-Blocking settings"> | <img src="screenshots/chat-player.jpg" width="200" alt="TWImmortal Chat and Player Clean-Up settings"> | <img src="screenshots/sleep-playback.jpg" width="200" alt="TWImmortal Sleep and Playback settings"> | <img src="screenshots/automation-feed.jpg" width="200" alt="TWImmortal Automation, Rewards and Feed Clean-Up settings"> |

## Features

- **Ad-Blocking:** Stream HLS ad-block proxy (optional Control D DoH, custom HTTP proxy or opt-in Sofia HTTP proxy), feed/headliner ad removal, client VAST ad suppression, Turbo upsell/icon hiding and app update popup blocking.
- **Chat & Player Clean-up:** Auto-accept channel chat rules (with a toggle to disable and accept manually), hide mature content warning banners, keep mod-deleted messages, confirm follow/unfollow, and optional toggles for hiding Hype Train, leaderboards, pinned messages, polls, predictions, chat header, bits, subscribe buttons, and clip button.
- **Sleep Timer & Playback:** Native slider + preset chips + custom minutes sheet accessible from both **TWImmortal Settings** and Twitch's in-player/chat **Sleep Timer** menu, with optional screen lock on expire and early shutdown if the stream goes offline. Also includes raid blocking, offline autoplay blocking, Audio-Only mode, and PiP control.
- **Automation & Feed:** Auto-claim Drops and Channel Points, background audio playback, feed watch-limit bypass, and optional toggles to hide Stories, short-form Clips/Reels, story promos, and Recommended/Offline sections on the Following tab.
- **Quick Settings Access:** Open **TWImmortal Settings** from your Account Menu or directly from the docked bar at the bottom of the video player gear menu.

## How Ad-Block Proxy Works

- **Manifest-only routing:** Only the initial `usher.ttvnw.net` `.m3u8` playlist request goes through your configured proxy or Control D DoH endpoint. Your Twitch login, chat, GraphQL calls and actual video chunks never touch the proxy.
- **Disabled by default:** The built-in public Sofia proxy (`2.58.33.241:8888`) is **off by default** so nothing routes through a third-party server unless you opt in.
- **Reliable fallback:** If a public proxy gets rate-limited or goes offline, playback falls back automatically to direct streaming. For best reliability, set your own HTTP/HTTPS proxy or a Control D DoH endpoint under **TWImmortal Settings -> Ad-Block Proxy**.

## Requirements

- Rootless jailbreak (Dopamine) on iOS 15.0 to 16.x (`arm64` / `arm64e`)
- ElleKit
- Twitch iOS app (`19.4`+, tested on `19.4`)

## Installation

Download the latest `.deb` from [GitHub Releases](https://github.com/teebee1337/TWImmortal/releases) (or build from source below), install via Sileo, Zebra or `dpkg -i` over SSH, then respring (`sbreload`) so SpringBoard loads `TWImmortalSB.dylib` for sleep-timer screen locking.

## Building

Requires [Theos](https://theos.dev/) configured for rootless (`THEOS_PACKAGE_SCHEME = rootless`):

```bash
make clean package FINALPACKAGE=1
```

## Support

If you find TWImmortal useful and want to support ongoing updates:

[![Buy Me A Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://buymeacoffee.com/turkbro)
