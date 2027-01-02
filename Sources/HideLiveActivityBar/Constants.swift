import Foundation
import HideLiveActivityBarCore

enum AppConfig {
    static let targetBundleID = "com.apple.accessibility.AXVisualSupportAgent"
    static let statusItemKey = "NSStatusItem VisibleCC Item-0"
    static let universalAccessDomain = "com.apple.universalaccess"
    static let hiddenClientsKey = "APIUsageLiveActivityHiddenClients"
    static let controlCenterDomainName = "group.com.apple.controlcenter"

    static let homeURL = FileManager.default.homeDirectoryForCurrentUser
    static let controlCenterDirURL = homeURL
        .appendingPathComponent("Library/Group Containers/group.com.apple.controlcenter/Library/Preferences", isDirectory: true)
    static let controlCenterDomainPath = controlCenterDirURL
        .appendingPathComponent(controlCenterDomainName).path
    static let universalAccessPlistURL = homeURL
        .appendingPathComponent("Library/Preferences/com.apple.universalaccess.plist", isDirectory: false)

    static let bookmarkCCKey = "accessBookmark.controlCenter"
    static let bookmarkUAKey = "accessBookmark.universalAccess"

    static let logFileURL = homeURL.appendingPathComponent("Library/Logs/hide-live-activity-bar.log")
    static let maxLogBytes: UInt64 = 100 * 1024

    static let logPredicate =
        #"(process == "MenuBarAgent" AND category == "liveActivities" AND (eventMessage CONTAINS "active" OR eventMessage CONTAINS "creating FBScene for Live Activity")) OR (process == "MenuBarAgent" AND category == "ProcessWorkspace" AND eventMessage CONTAINS "AXVisualSupportAgent" AND eventMessage CONTAINS "com.apple.appkit.status-items:" AND (eventMessage CONTAINS "Registered new scene" OR eventMessage CONTAINS "Unregistering scene"))"#
}

private let logLock = NSLock()

func logMsg(_ message: String) {
    let df = ISO8601DateFormatter()
    df.formatOptions = [.withFullDate, .withTime, .withSpaceBetweenDateAndTime]
    df.timeZone = .current
    let line = "[\(df.string(from: Date()))] \(message)\n"

    logLock.lock()
    defer { logLock.unlock() }
    LogTrimmer.trimFileIfNeeded(at: AppConfig.logFileURL, maxBytes: AppConfig.maxLogBytes)
    if let data = line.data(using: .utf8) {
        if FileManager.default.fileExists(atPath: AppConfig.logFileURL.path),
           let handle = try? FileHandle(forWritingTo: AppConfig.logFileURL) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: AppConfig.logFileURL, options: .atomic)
        }
    }
}

@discardableResult
func runDefaults(_ arguments: [String]) -> Data? {
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
    proc.arguments = arguments
    let pipe = Pipe()
    proc.standardOutput = pipe
    proc.standardError = FileHandle.nullDevice
    do { try proc.run() } catch { return nil }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    proc.waitUntilExit()
    return proc.terminationStatus == 0 ? data : nil
}
