# Security Policy

## Privacy & Security Guarantees

- **Zero network access:** The application makes no outbound or inbound network connections and contains no telemetry or auto-updaters.
- **Least privilege:** Uses macOS security-scoped bookmarks (`NSOpenPanel`) limited strictly to `group.com.apple.controlcenter/Library/Preferences` and `com.apple.universalaccess.plist` — Full Disk Access is not required.
- **System Integrity Protection (SIP):** Remains fully enabled. No system files under `/System` are modified.

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.0.x   | Yes       |

## Reporting a Vulnerability

If you discover a security vulnerability, please **do not** open a public issue. Instead, report it privately via GitHub Security Advisories or contact the maintainer directly. You can expect an initial response within 72 hours.
