import Foundation
import Testing
@testable import HideLiveActivityBarCore

@Suite("LogTrimmer")
struct LogTrimmerTests {
    @Test("Leaves data untouched when within limit")
    func keepsSmallData() {
        let input = Data("line1\nline2\n".utf8)
        let output = LogTrimmer.trim(data: input, maxBytes: 100)
        #expect(output == input)
    }

    @Test("Trims oversized data to newest complete lines")
    func trimsToLineBoundary() {
        let lines = (1...100).map { "log line number \($0)\n" }.joined()
        let input = Data(lines.utf8)
        let output = LogTrimmer.trim(data: input, maxBytes: 200)

        #expect(output.count <= 100)
        let text = String(decoding: output, as: UTF8.self)
        #expect(text.hasPrefix("log line number "))
        #expect(text.hasSuffix("log line number 100\n"))
    }
}
