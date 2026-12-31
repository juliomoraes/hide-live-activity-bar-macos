import Darwin
import Foundation
import HideLiveActivityBarCore

final class LogWatcher: @unchecked Sendable {
    private let hider: MenuBarIconHider
    private let signals = WakeSignals(targetBundleID: AppConfig.targetBundleID)
    private let actionQueue = DispatchQueue(label: "com.local.hide-live-activity-bar.action", qos: .userInteractive)
    private let pollInterval: TimeInterval
    private var logProcess: Process?
    private var pendingFlipWork: DispatchWorkItem?
    private var running = true

    init(hider: MenuBarIconHider, pollInterval: TimeInterval) {
        self.hider = hider
        self.pollInterval = pollInterval
    }

    func run(startupDelay: TimeInterval) {
        if startupDelay > 0 {
            logMsg("Waiting \(String(format: "%.1f", startupDelay))s for MenuBarAgent initialization...")
            Thread.sleep(forTimeInterval: startupDelay)
        }

        DispatchQueue.global(qos: .userInteractive).async { [weak self] in
            self?.streamLoop()
        }
        Thread.sleep(forTimeInterval: 0.3)

        actionQueue.sync {
            logMsg("Applying initial hide pass...")
            LiveActivityHider.hideNewClients()
            hider.hideIcon(forceFlip: true, allowRestart: false)
        }

        signal(SIGTERM, SIG_IGN)
        signal(SIGINT, SIG_IGN)
        let termSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        let intSource = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        let stopHandler: () -> Void = { [weak self] in
            logMsg("Shutting down monitor...")
            self?.running = false
            self?.logProcess?.terminate()
            ScopedAccess.stopBookmarks()
            exit(0)
        }
        termSource.setEventHandler(handler: stopHandler)
        intSource.setEventHandler(handler: stopHandler)
        termSource.resume()
        intSource.resume()

        let timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            guard let self, self.running else { return }
            self.actionQueue.async {
                _ = LiveActivityHider.hideNewClients()
            }
        }
        timer.tolerance = 3.0
        RunLoop.main.run()
    }

    private func scheduleFlip(after delay: TimeInterval) {
        guard pendingFlipWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.running else { return }
            self.pendingFlipWork = nil
            _ = LiveActivityHider.hideNewClients()
            self.hider.hideIcon(forceFlip: true, allowRestart: true)
        }
        pendingFlipWork = work
        actionQueue.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func streamLoop() {
        while running {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/log")
            p.arguments = ["stream", "--style", "compact", "--level", "default", "--predicate", AppConfig.logPredicate]
            let pipe = Pipe()
            p.standardOutput = pipe
            p.standardError = FileHandle.nullDevice
            do {
                try p.run()
                logProcess = p
                logMsg("Monitoring MenuBarAgent and AXVisualSupportAgent via unified log stream...")
            } catch {
                Thread.sleep(forTimeInterval: 2.0)
                continue
            }

            let handle = pipe.fileHandleForReading
            var buffer = Data()
            while running {
                let chunk = handle.availableData
                if chunk.isEmpty { break }
                buffer.append(chunk)
                while let nl = buffer.firstIndex(of: 0x0A) {
                    let lineData = buffer[..<nl]
                    buffer.removeSubrange(...nl)
                    if let line = String(data: lineData, encoding: .utf8) {
                        handleLine(line)
                    }
                }
            }
            p.waitUntilExit()
            if running { Thread.sleep(forTimeInterval: 1.0) }
        }
    }

    private func handleLine(_ line: String) {
        switch signals.observe(line) {
        case .none:
            return
        case .iconUnregistered:
            actionQueue.async { [weak self] in
                self?.hider.noteSceneUnregistered()
            }
        case .liveActivityActive:
            actionQueue.async { [weak self] in
                guard let self, self.running else { return }
                _ = LiveActivityHider.hideNewClients()
            }
        case .newAXIconScene:
            actionQueue.async { [weak self] in
                guard let self, self.running else { return }
                if !self.hider.isWithinFlipCooldown {
                    self.scheduleFlip(after: 1.5)
                }
            }
        }
    }
}
