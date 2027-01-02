import Foundation

/// Filters unified log lines from `MenuBarAgent` to detect new Live Activities
/// and genuine `AXVisualSupportAgent` status-item scenes while ignoring unrelated apps
/// and temporary `Snapshot-` scenes.
public final class WakeSignals: @unchecked Sendable {
    public enum Signal: Equatable, Sendable {
        case none
        case newAXIconScene
        case iconUnregistered
        case liveActivityActive
    }

    private let lock = NSLock()
    private let targetBundleID: String
    private var currentScene: String?

    public init(targetBundleID: String = "com.apple.accessibility.AXVisualSupportAgent") {
        self.targetBundleID = targetBundleID
    }

    public static func sceneID(in line: String) -> String? {
        guard let range = line.range(of: "com.apple.appkit.status-items:") else { return nil }
        let suffix = line[range.upperBound...]
        guard suffix.count >= 36 else { return nil }
        return String(suffix.prefix(36))
    }

    public func observe(_ line: String) -> Signal {
        if line.contains(": active") || line.contains("creating FBScene for Live Activity") {
            return .liveActivityActive
        }
        lock.lock()
        defer { lock.unlock() }

        guard line.contains(" MenuBarAgent[") else { return .none }

        let isAXAgent = line.contains(targetBundleID) && line.contains("com.apple.appkit.status-items:")
        guard isAXAgent else { return .none }

        if line.contains("Unregistering scene:") {
            return .iconUnregistered
        }
        if line.contains("Registered new scene:") && !line.contains("Snapshot-") {
            let scene = Self.sceneID(in: line)
            if scene != currentScene {
                currentScene = scene
                return .newAXIconScene
            }
        }
        return .none
    }
}
