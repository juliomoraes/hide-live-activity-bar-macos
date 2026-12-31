import AppKit
import Foundation

enum ScopedAccess {
    nonisolated(unsafe) static var activeURLs: [URL] = []

    static func startBookmarks() {
        for key in [AppConfig.bookmarkCCKey, AppConfig.bookmarkUAKey] {
            guard let data = UserDefaults.standard.data(forKey: key) else { continue }
            var stale = false
            guard let url = try? URL(
                resolvingBookmarkData: data,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            ) else { continue }
            if stale, let refreshed = try? url.bookmarkData(options: [.withSecurityScope]) {
                UserDefaults.standard.set(refreshed, forKey: key)
            }
            if url.startAccessingSecurityScopedResource() {
                activeURLs.append(url)
            }
        }
    }

    static func stopBookmarks() {
        for url in activeURLs { url.stopAccessingSecurityScopedResource() }
        activeURLs.removeAll()
    }

    static func hasControlCenterAccess() -> Bool {
        let plist = AppConfig.controlCenterDirURL.appendingPathComponent("\(AppConfig.controlCenterDomainName).plist")
        if FileManager.default.isReadableFile(atPath: plist.path) { return true }
        return (try? FileManager.default.contentsOfDirectory(atPath: AppConfig.controlCenterDirURL.path)) != nil
    }

    static func hasUniversalAccessWrite() -> Bool {
        let probeKey = "HideBarAccessCheck"
        let ok = runDefaults(["write", AppConfig.universalAccessDomain, probeKey, "-bool", "true"]) != nil
        if ok { _ = runDefaults(["delete", AppConfig.universalAccessDomain, probeKey]) }
        return ok
    }

    @MainActor
    static func runSetupUI() -> Bool {
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApplication.shared.activate(ignoringOtherApps: true)
        startBookmarks()

        if !hasControlCenterAccess() {
            let ok = promptForLocation(
                title: "Allow access to Control Center preferences",
                message: "Click Allow to grant scoped access only to Control Center's preferences folder (no Full Disk Access required).",
                url: AppConfig.controlCenterDirURL,
                isDirectory: true,
                bookmarkKey: AppConfig.bookmarkCCKey
            )
            if !ok { return false }
        }

        if !hasUniversalAccessWrite() {
            let ok = promptForLocation(
                title: "Allow access to com.apple.universalaccess.plist",
                message: "Click Allow to grant scoped access only to the Accessibility preferences file.",
                url: AppConfig.universalAccessPlistURL,
                isDirectory: false,
                bookmarkKey: AppConfig.bookmarkUAKey
            )
            if !ok { return false }
        }

        return hasControlCenterAccess() && hasUniversalAccessWrite()
    }

    @MainActor
    private static func promptForLocation(
        title: String,
        message: String,
        url: URL,
        isDirectory: Bool,
        bookmarkKey: String
    ) -> Bool {
        let panel = NSOpenPanel()
        panel.title = title
        panel.message = message
        panel.prompt = "Allow"
        panel.canChooseFiles = !isDirectory
        panel.canChooseDirectories = isDirectory
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.showsHiddenFiles = true
        panel.directoryURL = isDirectory ? url : url.deletingLastPathComponent()
        if !isDirectory {
            panel.nameFieldStringValue = url.lastPathComponent
        }

        guard panel.runModal() == .OK, let chosen = panel.url else {
            return false
        }
        if chosen.startAccessingSecurityScopedResource() {
            activeURLs.append(chosen)
        }
        if let data = try? chosen.bookmarkData(options: [.withSecurityScope]) {
            UserDefaults.standard.set(data, forKey: bookmarkKey)
        }
        return true
    }
}
