# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.1] - 2027-01-02

### Fixed
- Normalize `bundle:` and `path:` prefixes from `DisplayInUseState` identity keys before calling `_AXAPIUsageSetLiveActivityHiddenForClient`, fixing newly opened apps (such as Claude for Desktop) continuing to show the Live Activity pill.
- Automatically migrate and clean up any previously stored `bundle:`/`path:`-prefixed entries in `APIUsageLiveActivityHiddenClients`.
- Detect `creating FBScene for Live Activity` log lines in `MenuBarAgent` so new Live Activities are caught immediately.

## [1.0.0] - 2026-12-31

### Added
- Modular Swift Package (`Sources/HideLiveActivityBarCore` + `Sources/HideLiveActivityBar`) compiled locally into `HideLiveActivityBar.app` with zero external dependencies.
- Unit test suite (`Tests/HideLiveActivityBarCoreTests`) covering `AllowlistCodec`, `WakeSignals`, and `LogTrimmer`, plus GitHub Actions CI (`.github/workflows/ci.yml`).
- Scoped file access setup (`--setup`) using `NSOpenPanel` and security-scoped bookmarks (no Full Disk Access required).
- Real-time monitoring (`--watch`) via filtered `/usr/bin/log stream` and 15-second fallback timer.
- Silent live preference flip (`true` → `false`) in `trackedApplications` without blinking the menu bar.
- Automatic log rotation capped at 100 KB (`~/Library/Logs/hide-live-activity-bar.log`).
- Automated `LaunchAgent` installation (`install.sh`) and uninstallation with optional system restore (`uninstall.sh --restore`).
- Open-source documentation (`README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`), MIT `LICENSE`, GitHub templates, and explicit liability disclaimer.
