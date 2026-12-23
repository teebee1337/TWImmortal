# TWImmortal

Keep older Twitch versions alive on rootless and rootful iOS 15+ (`arm64` / `arm64e`) and jailed TrollStore devices by blocking forced app update and deprecation popups, plus ad-blocking, auto drops/channel points, chat and player declutter, slider sleep timer, PiP control and QoL tweaks.

<p align="center">
  <a href="https://buymeacoffee.com/turkbro">
    <img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="36">
  </a>
</p>

## Screenshots

| Chat & Player Clean-Up | Sleep & Playback | Automation & Rewards |
| :---: | :---: | :---: |
| <img src="screenshots/chat-player.jpg" width="220" alt="TWImmortal Chat and Player Clean-Up settings"> | <img src="screenshots/sleep-playback.jpg" width="220" alt="TWImmortal Sleep and Playback settings"> | <img src="screenshots/automation-rewards.jpg" width="220" alt="TWImmortal Automation and Rewards settings"> |

| Feed & Stories Clean-Up | Ad-Blocking | Ad-Block Proxy |
| :---: | :---: | :---: |
| <img src="screenshots/feed-stories.jpg" width="220" alt="TWImmortal Feed and Stories Clean-Up settings"> | <img src="screenshots/ad-blocking.jpg" width="220" alt="TWImmortal Ad-Blocking settings"> | <img src="screenshots/ad-block-proxy.jpg" width="220" alt="TWImmortal Ad-Block Proxy settings"> |

## Features

- **Update & Deprecation Bypass:** Suppresses forced Twitch app update and deprecation popups so older versions (such as `19.4` on iOS 15+) keep working without nagging.
- **Ad-Blocking:** Stream HLS ad-block proxy (Control D DoH or custom HTTP/HTTPS proxy), feed/headliner ad removal, client VAST ad suppression and Turbo upsell/icon hiding.
- **Chat & Player Clean-Up:** Auto-accept chat rules, hide mature warnings, keep mod-deleted messages, confirm follow/unfollow and optional toggles to hide Hype Train, leaderboards, pinned messages, polls, predictions, chat header, bits, subscribe buttons and the clip button.
- **Sleep Timer & Playback:** Slider, preset chips and custom minutes sheet accessible from **TWImmortal Settings** or the **Sleep** button in the video player gear menu bar, with optional screen lock on expire and early shutdown if the stream ends. Includes raid blocking, offline autoplay blocking, Audio-Only mode and PiP control.
- **Automation & Feed:** Auto-claim Drops and Channel Points, background audio playback, feed watch-limit bypass and toggles to hide Stories, short-form Clips/Reels, story promos and Recommended/Offline sections on the Following tab.
- **Quick Settings Access:** Open **TWImmortal Settings** from your Account Menu or the bottom bar of the video player gear menu.

## How Ad-Block Proxy Works

- **Manifest-only routing:** Only the initial `usher.ttvnw.net` `.m3u8` playlist request uses your proxy or Control D DoH endpoint. Login, chat, GraphQL calls and video chunks never touch it.
- **Bring your own route:** Configure a Control D DoH endpoint or HTTP/HTTPS proxy under **TWImmortal Settings -> Ad-Block Proxy**. For ad-free streams, route through a region that gets no ads on Twitch (such as Bulgaria, Albania, Moldova or Georgia).
- **Automatic fallback:** If your proxy is unreachable or times out, playback falls back to direct streaming automatically.

## Requirements

- **Jailbroken (Rootless & Rootful):** iOS 15.0+ (`arm64` / `arm64e`) with ElleKit / Substitute / Substrate, such as Dopamine (iOS 15.0 to 16.6.1 / 17.x on supported devices), palera1n (rootless or rootful) or NathanLR (iOS 17.0)
- **Jailed (TrollStore):** iOS 15.0 to 16.6.1, 16.7 RC or 17.0 via **TrollFools** (inject into the installed Twitch app) or `cyan` (inject into a decrypted IPA)
- Twitch iOS app (tested on iOS 15.1.1 with Twitch `19.4`)

## Installation

Add the APT repo in Sileo or Zebra for automatic updates, or grab the prebuilt `.deb` (rootless jailbreak) / standalone `TWImmortal_TrollStore.dylib` (jailed TrollStore) from [GitHub Releases](https://github.com/teebee1337/TWImmortal/releases):

- **APT Repo (Rootless Jailbreak):** Add `https://teebee1337.github.io/` ([open repo page](https://teebee1337.github.io/) for one-tap **Add to Sileo / Zebra** buttons) and install **TWImmortal**, then respring (`sbreload`) so SpringBoard loads `TWImmortalSB.dylib` for sleep-timer screen locking.
- **Manual `.deb`:** Install the `.deb` via Sileo, Zebra or `dpkg -i` over SSH, then respring (`sbreload`).
- **Jailed (TrollFools / TrollStore):** Open **TrollFools**, select **Twitch**, tap **Inject** and pick `TWImmortal_TrollStore.dylib`. (Alternatively inject `TWImmortal_TrollStore.dylib` into a decrypted Twitch IPA with `cyan` and install via TrollStore.) Note: on jailed devices, `Lock Screen on Sleep Timer` is unavailable since it requires SpringBoard injection; all other features work identically.

## Building

Requires [Theos](https://theos.dev/):

```bash
# Rootless (iphoneos-arm64):
make clean package FINALPACKAGE=1
# Rootful (iphoneos-arm):
make clean package ROOTFUL=1 FINALPACKAGE=1
# Standalone TrollStore / jailed dylib:
./build_standalone.sh
```
