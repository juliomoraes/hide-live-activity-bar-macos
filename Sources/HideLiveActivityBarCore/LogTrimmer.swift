import Foundation

/// Caps a log file at `maxBytes`, discarding older lines while preserving newline boundaries.
public enum LogTrimmer {
    public static func trim(data: Data, maxBytes: Int) -> Data {
        guard data.count > maxBytes, maxBytes > 0 else { return data }
        let keepBytes = max(1, maxBytes / 2)
        let tail = data.suffix(keepBytes)
        if let nl = tail.firstIndex(of: 0x0A) {
            let afterNL = tail.index(after: nl)
            if afterNL < tail.endIndex {
                return Data(tail[afterNL...])
            }
        }
        return Data(tail)
    }

    public static func trimFileIfNeeded(at url: URL, maxBytes: UInt64 = 100 * 1024) {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? UInt64,
              size > maxBytes,
              let data = try? Data(contentsOf: url) else { return }
        let trimmed = trim(data: data, maxBytes: Int(maxBytes))
        try? trimmed.write(to: url, options: .atomic)
    }
}
