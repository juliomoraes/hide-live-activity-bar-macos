import CoreFoundation
import Darwin
import Foundation
import HideLiveActivityBarCore

enum LiveActivityHider {
    private typealias SetHiddenFn = @convention(c) (CFString, Bool) -> Bool

    private static let setHiddenSymbol: SetHiddenFn? = {
        guard let handle = dlopen("/usr/lib/libAccessibility.dylib", RTLD_LAZY),
              let sym = dlsym(handle, "_AXAPIUsageSetLiveActivityHiddenForClient") else {
            return nil
        }
        return unsafeBitCast(sym, to: SetHiddenFn.self)
    }()

    static func persistedDomain() -> [String: Any]? {
        guard let data = runDefaults(["export", AppConfig.universalAccessDomain, "-"]) else { return nil }
        return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any]
    }

    static func getClients() -> (active: [String], hidden: [String]) {
        guard let ua = persistedDomain() else { return ([], []) }
        let hidden = (ua[AppConfig.hiddenClientsKey] as? [String]) ?? []
        let active: [String]
        if let stateData = ua["DisplayInUseState"] as? Data {
            active = AllowlistCodec.extractActiveClientIDs(fromDisplayInUseState: stateData)
        } else {
            active = []
        }
        return (active, hidden)
    }

    @discardableResult
    static func hideNewClients() -> Bool {
        guard let fn = setHiddenSymbol else {
            logMsg("Private API _AXAPIUsageSetLiveActivityHiddenForClient is unavailable.")
            return false
        }
        let (active, hidden) = getClients()
        let hiddenSet = Set(hidden)

        // Also migrate any previously-saved prefixed keys (e.g. "bundle:com.foo") to normalized IDs.
        let migrated = hidden.compactMap { entry -> String? in
            let norm = AllowlistCodec.normalizeIdentityKey(entry)
            return norm != entry ? norm : nil
        }
        let candidates = Set(active).union(migrated)
        let toHide = candidates.filter { !hiddenSet.contains($0) }.sorted()
        let stalePrefixed = hidden.filter { AllowlistCodec.normalizeIdentityKey($0) != $0 }

        guard !toHide.isEmpty || !stalePrefixed.isEmpty else { return false }

        var changed = 0
        for cid in toHide {
            if fn(cid as CFString, true) { changed += 1 }
        }
        for stale in stalePrefixed {
            _ = fn(stale as CFString, false)
        }
        if changed > 0 {
            logMsg("Hidden Live Activity for \(changed) app(s): \(toHide.joined(separator: ", "))")
        }
        return changed > 0
    }

    static func restoreAll() {
        guard let fn = setHiddenSymbol else { return }
        let (_, hidden) = getClients()
        for cid in Set(hidden) {
            _ = fn(cid as CFString, false)
        }
        if !hidden.isEmpty {
            logMsg("Restored Live Activity for \(hidden.count) app(s).")
        }
    }
}
