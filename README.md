# Hide Live Activity Bar for macOS

[![CI](https://github.com/juliomoraes/hide-live-activity-bar-macos/actions/workflows/ci.yml/badge.svg)](https://github.com/juliomoraes/hide-live-activity-bar-macos/actions/workflows/ci.yml)
[![Platform](https://img.shields.io/badge/macOS-27.3%2B%20(Apple%20Silicon)-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-Native-orange.svg)](https://swift.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.1-informational.svg)](CHANGELOG.md)

A lightweight, auditable, zero-dependency native Swift utility for **macOS 27.3+** that hides the persistent **System & App Protection Override** Live Activity pill and its fallback menu bar icon (`AXVisualSupportAgent`) — **without Full Disk Access**, **without disabling SIP**, and **without third-party binaries**.

---

## Features

- **100% Local & Auditable:** Modular Swift Package (`Sources/HideLiveActivityBarCore` + `Sources/HideLiveActivityBar`) compiled directly on your Mac with `swift build -c release`. No external dependencies, no auto-updaters, no telemetry, and zero network calls.
- **Zero Full Disk Access:** Uses macOS `NSOpenPanel` with security-scoped bookmarks to request access **exclusively** to the two required preference locations:
  - `~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences`
  - `~/Library/Preferences/com.apple.universalaccess.plist`
- **Event-Driven & Ultra-Lightweight:** Streams filtered system logs via `/usr/bin/log stream` with a 15-second fallback timer (~0% CPU, ~13 MB RAM).
- **Automatic Startup:** Installs as a user `LaunchAgent` (`com.local.hide-live-activity-bar`) so it runs silently on every boot/login.
- **No Menu Bar Blinking:** Uses a live `trackedApplications` preference flip (`true` → `false`) instead of killing `MenuBarAgent`.
- **Self-Managing Logs:** Automatically caps `~/Library/Logs/hide-live-activity-bar.log` at **100 KB**.
- **Fully Reversible:** Includes `--restore` to revert all changes back to macOS defaults.

---

## Requirements

- **macOS 27.3+** (Apple Silicon)
- **Xcode Command Line Tools** (`swift`, `codesign`) — install via `xcode-select --install`

## Project Structure

```text
Sources/
├── HideLiveActivityBarCore/   # Pure, unit-tested logic (allowlist codec, log signals, log trimmer)
└── HideLiveActivityBar/       # macOS app, NSOpenPanel scoped access, CFPreferences, log watcher
Tests/
└── HideLiveActivityBarCoreTests/
```

Run the test suite locally:

```bash
swift test
```

---

## Installation

Clone the repository and run the installer:

```bash
git clone https://github.com/juliomoraes/hide-live-activity-bar-macos.git
cd hide-live-activity-bar-macos
./install.sh
```

During the first run, macOS will open two standard file-picker dialogs (`NSOpenPanel`):
1. Select **Allow / Permitir** for `group.com.apple.controlcenter/Library/Preferences` (and allow *"data from other apps"* if prompted).
2. Select **Allow / Permitir** for `com.apple.universalaccess.plist`.

The installer compiles `HideLiveActivityBar.app` into `~/.local/share/hide-live-activity-bar/` and starts the `LaunchAgent` automatically.

---

## Usage & Maintenance

### View live logs
```bash
tail -f ~/Library/Logs/hide-live-activity-bar.log
```

### Run once manually
```bash
~/.local/share/hide-live-activity-bar/HideLiveActivityBar.app/Contents/MacOS/HideLiveActivityBar --once
```

### Uninstall
Remove the `LaunchAgent` and compiled app:
```bash
./uninstall.sh
```

Remove the app **and restore** the default macOS Live Activity and menu bar icon:
```bash
./uninstall.sh --restore
```

---

## How It Works

1. **Live Activity:** Calls `_AXAPIUsageSetLiveActivityHiddenForClient` from `/usr/lib/libAccessibility.dylib` for apps listed in `DisplayInUseState` (`com.apple.universalaccess`).
2. **Fallback Menu Bar Icon:** Sets `NSStatusItem VisibleCC Item-0 = false` on `com.apple.accessibility.AXVisualSupportAgent` and sets `isAllowed = false` for `AXVisualSupportAgent` inside Control Center's `trackedApplications` allowlist via `CFPreferences`.
3. **Continuous Monitoring:** Watches `/usr/bin/log stream` for new Live Activity events or new `AXVisualSupportAgent` status-item scenes, ignoring unrelated apps so other menu bar items never trigger false flips.

---

## Contributing & Versioning

Issues and pull requests are welcome! This repository follows **Git Flow** (`main`, `develop`, `feature/*`, `release/*`, `hotfix/*`), **Conventional Commits**, and **Semantic Versioning**. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## Security

See [SECURITY.md](SECURITY.md) for our privacy guarantees and vulnerability reporting policy.

## Disclaimer

> **USE AT YOUR OWN RISK.**
>
> This software is provided **"AS IS"**, without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose, and non-infringement.
>
> This project interacts with undocumented/private macOS APIs and user preference domains (`libAccessibility.dylib`, `com.apple.universalaccess`, and `group.com.apple.controlcenter`) that may change or break without notice in future macOS updates.
>
> **By downloading, compiling, or running this software, you assume full and sole responsibility for any consequences.** The author and contributors shall not be held liable for any direct, indirect, incidental, special, or consequential damages, system instability, preference corruption, data loss, or unexpected behavior resulting from the use or inability to use this software.
>
> *This is an independent open-source project and is not affiliated with, endorsed by, or sponsored by Apple Inc. macOS and Apple Silicon are trademarks of Apple Inc.*

## Acknowledgments

- **r/MacOSBeta community** (`u/JBMLHHT` and `@itspdfu`) for the initial discovery of the `NSStatusItem VisibleCC Item-0` and `trackedApplications` preferences.
- **[NoLive](https://github.com/syscl/NoLive)** (`@syscl`) for demonstrating per-file access without Full Disk Access and documenting `com.apple.universalaccess` persistence behavior.
- **[Dimble](https://github.com/fif7y/dimble)** for pioneering the unified-log (`log stream`) approach to detect active Live Activities.

## License

Licensed under the [MIT License](LICENSE).
