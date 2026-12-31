import Foundation

let args = CommandLine.arguments
if args.contains("--setup") {
    let ok = MainActor.assumeIsolated { ScopedAccess.runSetupUI() }
    ScopedAccess.stopBookmarks()
    exit(ok ? 0 : 1)
}

ScopedAccess.startBookmarks()
defer { ScopedAccess.stopBookmarks() }

let hider = MenuBarIconHider()

if args.contains("--restore") {
    LiveActivityHider.restoreAll()
    hider.restore()
    exit(0)
}

if args.contains("--watch") {
    var startupDelay = 0.0
    var pollInterval = 15.0
    if let idx = args.firstIndex(of: "--startup-delay"), idx + 1 < args.count, let v = Double(args[idx + 1]) {
        startupDelay = v
    }
    if let idx = args.firstIndex(of: "--poll-interval"), idx + 1 < args.count, let v = Double(args[idx + 1]) {
        pollInterval = v
    }
    let watcher = LogWatcher(hider: hider, pollInterval: pollInterval)
    watcher.run(startupDelay: startupDelay)
} else {
    _ = LiveActivityHider.hideNewClients()
    hider.hideIcon(forceFlip: true, allowRestart: true)
}
