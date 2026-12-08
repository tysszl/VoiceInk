import Foundation
import os

/// Compiled expressions by pattern and options. Each Dictionary term is its
/// own expression, and compiling them all after every dictation is slow.
/// NSRegularExpression is immutable, so one copy serves every thread.
enum RegexCache {
    private struct Key: Hashable {
        let pattern: String
        let options: UInt
    }

    private static let cache = OSAllocatedUnfairLock<[Key: NSRegularExpression]>(initialState: [:])
    /// Far above any real Dictionary; past it the cache starts over.
    private static let limit = 2_000

    static func expression(_ pattern: String, options: NSRegularExpression.Options = []) -> NSRegularExpression? {
        let key = Key(pattern: pattern, options: options.rawValue)
        if let hit = cache.withLock({ $0[key] }) { return hit }
        guard let compiled = try? NSRegularExpression(pattern: pattern, options: options) else { return nil }
        cache.withLock { entries in
            if entries.count >= limit { entries.removeAll() }
            entries[key] = compiled
        }
        return compiled
    }
}
