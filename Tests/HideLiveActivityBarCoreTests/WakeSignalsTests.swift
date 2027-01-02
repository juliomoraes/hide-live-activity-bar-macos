import Testing
@testable import HideLiveActivityBarCore

@Suite("WakeSignals")
struct WakeSignalsTests {
    private let uuid1 = "11111111-2222-3333-4444-555555555555"
    private let uuid2 = "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE"

    @Test("Detects active Live Activity lines")
    func detectsLiveActivity() {
        let signals = WakeSignals()
        let line1 = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] liveActivities: active"
        let line2 = "2027-01-02 13:20:50.810 MenuBarAgent[662:1b99] ComponentSceneID(710B27B9): creating FBScene for Live Activity: 90DDCEB0"
        #expect(signals.observe(line1) == .liveActivityActive)
        #expect(signals.observe(line2) == .liveActivityActive)
    }

    @Test("Detects new AXVisualSupportAgent scene and deduplicates same UUID")
    func detectsNewSceneAndDeduplicates() {
        let signals = WakeSignals()
        let line1 = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] Registered new scene: com.apple.accessibility.AXVisualSupportAgent com.apple.appkit.status-items:\(uuid1)"
        let line2 = "2026-12-31 00:00:01.000 MenuBarAgent[123:456] Registered new scene: com.apple.accessibility.AXVisualSupportAgent com.apple.appkit.status-items:\(uuid2)"

        #expect(signals.observe(line1) == .newAXIconScene)
        #expect(signals.observe(line1) == .none)
        #expect(signals.observe(line2) == .newAXIconScene)
    }

    @Test("Ignores Snapshot- scenes to prevent flip feedback loops")
    func ignoresSnapshotScenes() {
        let signals = WakeSignals()
        let snapshot = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] Registered new scene: Snapshot-com.apple.accessibility.AXVisualSupportAgent com.apple.appkit.status-items:\(uuid1)"
        #expect(signals.observe(snapshot) == .none)
    }

    @Test("Ignores status items created by unrelated apps")
    func ignoresUnrelatedApps() {
        let signals = WakeSignals()
        let other = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] Creating status item for com.openai.codex"
        let otherScene = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] Registered new scene: com.openai.codex com.apple.appkit.status-items:\(uuid1)"
        #expect(signals.observe(other) == .none)
        #expect(signals.observe(otherScene) == .none)
    }

    @Test("Detects Unregistering scene for AXVisualSupportAgent")
    func detectsUnregister() {
        let signals = WakeSignals()
        let unreg = "2026-12-31 00:00:00.000 MenuBarAgent[123:456] Unregistering scene: com.apple.accessibility.AXVisualSupportAgent com.apple.appkit.status-items:\(uuid1)"
        #expect(signals.observe(unreg) == .iconUnregistered)
    }
}
