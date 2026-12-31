import CoreFoundation
import Foundation
import HideLiveActivityBarCore

final class MenuBarIconHider: @unchecked Sendable {
    private var lastRestart = -999.0
    private var lastFlip = -999.0
    private var lastFlipFinished = Date.distantPast
    private var consecutiveFlips = 0
    private var uptime: TimeInterval { ProcessInfo.processInfo.systemUptime }

    var isWithinFlipCooldown: Bool {
        Date().timeIntervalSince(lastFlipFinished) < 5.0
    }

    func noteSceneUnregistered() {
        consecutiveFlips = 0
    }

    private func ensureVisibilityDisabled() -> Bool {
        var changed = false
        for host in [kCFPreferencesAnyHost, kCFPreferencesCurrentHost] {
            CFPreferencesSynchronize(AppConfig.targetBundleID as CFString, kCFPreferencesCurrentUser, host)
            let raw = CFPreferencesCopyValue(
                AppConfig.statusItemKey as CFString,
                AppConfig.targetBundleID as CFString,
                kCFPreferencesCurrentUser,
                host
            )
            if raw as? Bool == false { continue }
            CFPreferencesSetValue(
                AppConfig.statusItemKey as CFString,
                false as CFBoolean,
                AppConfig.targetBundleID as CFString,
                kCFPreferencesCurrentUser,
                host
            )
            CFPreferencesSynchronize(AppConfig.targetBundleID as CFString, kCFPreferencesCurrentUser, host)
            changed = true
        }
        return changed
    }

    private func readTrackedEntries() -> [Any]? {
        let domain = AppConfig.controlCenterDomainPath as CFString
        guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
            return nil
        }
        guard let raw = CFPreferencesCopyValue(
            "trackedApplications" as CFString,
            domain,
            kCFPreferencesCurrentUser,
            kCFPreferencesAnyHost
        ) else {
            guard let keys = CFPreferencesCopyKeyList(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost),
                  CFArrayGetCount(keys) > 0 else {
                return nil
            }
            return []
        }
        guard let data = raw as? Data else { return nil }
        return AllowlistCodec.decodeTrackedApplications(data)
    }

    private func writeTrackedEntries(_ entries: [Any]) -> Bool {
        guard let data = AllowlistCodec.encodeTrackedApplications(entries) else { return false }
        let domain = AppConfig.controlCenterDomainPath as CFString
        CFPreferencesSetValue("trackedApplications" as CFString, data as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    private func restartMenuBarAgent() {
        logMsg("Restarting MenuBarAgent to apply icon removal...")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        proc.arguments = ["MenuBarAgent"]
        try? proc.run()
        proc.waitUntilExit()
    }

    func hideIcon(forceFlip: Bool, allowRestart: Bool) {
        let visChanged = ensureVisibilityDisabled()
        guard let entries = readTrackedEntries() else {
            logMsg("ERROR: Could not read trackedApplications (re-run --setup).")
            return
        }

        let allowed = AllowlistCodec.currentAllowed(in: entries, targetBundleID: AppConfig.targetBundleID)
        let now = uptime

        if allowed != false {
            let updated = AllowlistCodec.setAllowed(false, in: entries, targetBundleID: AppConfig.targetBundleID)
            if writeTrackedEntries(updated) {
                logMsg("Updated Control Center allowlist: isAllowed = false.")
            }
            if allowRestart && (visChanged || allowed == nil) && (now - lastRestart > 15) {
                lastRestart = now
                restartMenuBarAgent()
            }
            return
        }

        if forceFlip && (now - lastFlip > 10.0) {
            lastFlip = now
            consecutiveFlips += 1
            logMsg("Performing live preference flip (true -> false) on trackedApplications...")
            if writeTrackedEntries(AllowlistCodec.setAllowed(true, in: entries, targetBundleID: AppConfig.targetBundleID)) {
                Thread.sleep(forTimeInterval: 0.2)
                _ = writeTrackedEntries(AllowlistCodec.setAllowed(false, in: entries, targetBundleID: AppConfig.targetBundleID))
            }
            lastFlipFinished = Date()
            if consecutiveFlips >= 2 && allowRestart && (now - lastRestart > 30.0) {
                lastRestart = now
                lastFlip = -999.0
                consecutiveFlips = 0
                restartMenuBarAgent()
            }
            return
        }
        if !forceFlip && allowRestart && (now - lastRestart > 30.0) {
            lastRestart = now
            lastFlip = -999.0
            restartMenuBarAgent()
        }
    }

    func restore() {
        for host in [kCFPreferencesAnyHost, kCFPreferencesCurrentHost] {
            CFPreferencesSetValue(AppConfig.statusItemKey as CFString, nil, AppConfig.targetBundleID as CFString, kCFPreferencesCurrentUser, host)
            CFPreferencesSynchronize(AppConfig.targetBundleID as CFString, kCFPreferencesCurrentUser, host)
        }
        if let entries = readTrackedEntries() {
            let restored = AllowlistCodec.setAllowed(true, in: entries, targetBundleID: AppConfig.targetBundleID)
            _ = writeTrackedEntries(restored)
            logMsg("Restored Control Center allowlist: isAllowed = true.")
        }
        restartMenuBarAgent()
    }
}
