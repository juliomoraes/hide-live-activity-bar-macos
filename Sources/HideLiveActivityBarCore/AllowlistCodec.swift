import Foundation

/// Pure serialization and parsing helpers for macOS `trackedApplications`
/// (Control Center allowlist) and `DisplayInUseState` (`com.apple.universalaccess`).
public enum AllowlistCodec {
    public static func bundleID(fromKey key: Any) -> String? {
        (key as? [String: Any])?["bundle"].flatMap { ($0 as? [String: Any])?["_0"] as? String }
    }

    public static func currentAllowed(in entries: [Any], targetBundleID: String) -> Bool? {
        let matches = stride(from: 0, to: entries.count, by: 2).filter {
            bundleID(fromKey: entries[$0]) == targetBundleID
        }
        guard let first = matches.first,
              let allowed = (entries[first + 1] as? [String: Any])?["isAllowed"] as? Bool,
              matches.dropFirst().allSatisfy({
                  (entries[$0 + 1] as? [String: Any])?["isAllowed"] as? Bool == allowed
              }) else {
            return nil
        }
        return allowed
    }

    public static func setAllowed(_ allowed: Bool, in entries: [Any], targetBundleID: String) -> [Any] {
        var updated = entries
        let matches = stride(from: 0, to: entries.count, by: 2).filter {
            bundleID(fromKey: entries[$0]) == targetBundleID
        }
        for idx in matches {
            if var val = updated[idx + 1] as? [String: Any] {
                val["isAllowed"] = allowed
                updated[idx + 1] = val
            }
        }
        if matches.isEmpty {
            let key: [String: Any] = ["bundle": ["_0": targetBundleID]]
            let val: [String: Any] = ["isAllowed": allowed, "location": key, "menuItemLocations": [key]]
            updated.insert(contentsOf: [key, val], at: 0)
        }
        return updated
    }

    public static func decodeTrackedApplications(_ data: Data) -> [Any]? {
        guard let entries = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [Any],
              entries.count.isMultiple(of: 2) else {
            return nil
        }
        return entries
    }

    public static func encodeTrackedApplications(_ entries: [Any]) -> Data? {
        try? PropertyListSerialization.data(fromPropertyList: entries, format: .binary, options: 0)
    }

    public static func normalizeIdentityKey(_ key: String) -> String {
        if key.hasPrefix("bundle:") {
            return String(key.dropFirst("bundle:".count))
        }
        if key.hasPrefix("path:") {
            return String(key.dropFirst("path:".count))
        }
        return key
    }

    public static func extractActiveClientIDs(fromDisplayInUseState data: Data) -> [String] {
        guard let state = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let clients = state["clients"] as? [[String: Any]] else {
            return []
        }
        var result: [String] = []
        for entry in clients {
            if let ik = (entry["client"] as? [String: Any])?["identityKey"] as? String, !ik.isEmpty {
                let normalized = normalizeIdentityKey(ik)
                if !normalized.isEmpty {
                    result.append(normalized)
                }
            }
        }
        return result
    }
}
