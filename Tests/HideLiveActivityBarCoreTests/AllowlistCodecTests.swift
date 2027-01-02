import Foundation
import Testing
@testable import HideLiveActivityBarCore

@Suite("AllowlistCodec")
struct AllowlistCodecTests {
    private let target = "com.apple.accessibility.AXVisualSupportAgent"

    @Test("Extracts bundle ID from Control Center key dictionary")
    func extractsBundleID() {
        let key: [String: Any] = ["bundle": ["_0": target]]
        #expect(AllowlistCodec.bundleID(fromKey: key) == target)
        #expect(AllowlistCodec.bundleID(fromKey: ["other": "x"]) == nil)
    }

    @Test("Inserts entry when target is missing")
    func insertsMissingEntry() {
        let otherKey: [String: Any] = ["bundle": ["_0": "com.example.Other"]]
        let otherVal: [String: Any] = ["isAllowed": true]
        let updated = AllowlistCodec.setAllowed(false, in: [otherKey, otherVal], targetBundleID: target)

        #expect(updated.count == 4)
        #expect(AllowlistCodec.currentAllowed(in: updated, targetBundleID: target) == false)
        #expect(AllowlistCodec.currentAllowed(in: updated, targetBundleID: "com.example.Other") == true)
    }

    @Test("Updates existing entry in-place while preserving extra fields")
    func updatesExistingEntryInPlace() {
        let key: [String: Any] = ["bundle": ["_0": target]]
        let val: [String: Any] = ["isAllowed": true, "customFlag": 42]
        let updated = AllowlistCodec.setAllowed(false, in: [key, val], targetBundleID: target)

        #expect(updated.count == 2)
        #expect(AllowlistCodec.currentAllowed(in: updated, targetBundleID: target) == false)
        #expect((updated[1] as? [String: Any])?["customFlag"] as? Int == 42)
    }

    @Test("Returns nil when duplicate entries disagree")
    func mixedDuplicateEntriesReturnNil() {
        let key: [String: Any] = ["bundle": ["_0": target]]
        let entries: [Any] = [key, ["isAllowed": true], key, ["isAllowed": false]]
        #expect(AllowlistCodec.currentAllowed(in: entries, targetBundleID: target) == nil)

        let normalized = AllowlistCodec.setAllowed(false, in: entries, targetBundleID: target)
        #expect(AllowlistCodec.currentAllowed(in: normalized, targetBundleID: target) == false)
    }

    @Test("Round-trips binary plist encoding and rejects odd-length arrays")
    func roundTripsBinaryPlist() {
        let updated = AllowlistCodec.setAllowed(false, in: [], targetBundleID: target)
        let data = AllowlistCodec.encodeTrackedApplications(updated)
        #expect(data != nil)

        let decoded = data.flatMap { AllowlistCodec.decodeTrackedApplications($0) }
        #expect(decoded != nil)
        #expect(AllowlistCodec.currentAllowed(in: decoded ?? [], targetBundleID: target) == false)

        let badData = try? PropertyListSerialization.data(fromPropertyList: ["odd"], format: .binary, options: 0)
        #expect(badData.flatMap { AllowlistCodec.decodeTrackedApplications($0) } == nil)
    }

    @Test("Extracts and normalizes identity keys from DisplayInUseState payload")
    func extractsDisplayInUseClients() throws {
        let payload: [String: Any] = [
            "clients": [
                ["client": ["identityKey": "bundle:com.example.AppA"]],
                ["client": ["identityKey": "path:/usr/local/bin/tool"]],
                ["client": ["identityKey": "com.example.Plain"]],
                ["client": ["identityKey": ""]],
                ["invalid": true]
            ]
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: payload, format: .binary, options: 0)
        let ids = AllowlistCodec.extractActiveClientIDs(fromDisplayInUseState: data)
        #expect(ids == ["com.example.AppA", "/usr/local/bin/tool", "com.example.Plain"])
    }
}
