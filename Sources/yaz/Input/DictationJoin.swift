import CoreGraphics
import Foundation

/// The space between two dictations in a row.
///
/// Each dictation is pasted without spaces around it, so a second one right
/// after the first arrived glued to it ("gerek.İkinci"). The second gets a
/// space in front when the cursor is still where the first one left it:
/// same app, and no key or mouse button pressed since.
enum DictationJoin {

    /// What was inserted last, and where.
    struct Last: Sendable, Equatable {
        var text: String
        var bundleID: String?
        /// `ProcessInfo.systemUptime` right after the insertion.
        var at: TimeInterval
    }

    /// Whether `next` continues `last` and takes a space in front.
    ///
    /// - `secondsSinceInput`: how long ago the user last pressed a key or a
    ///   mouse button (`secondsSinceUserInput`).
    static func continues(
        _ next: String, after last: Last?, in bundleID: String?,
        now: TimeInterval, secondsSinceInput: TimeInterval
    ) -> Bool {
        guard let last, let bundleID, last.bundleID == bundleID else { return false }
        // A key or a click after the insertion: the cursor may be anywhere.
        guard secondsSinceInput > now - last.at else { return false }
        return needsSpace(after: last.text, before: next)
    }

    /// Whether the end of `previous` and the start of `next` are two words.
    static func needsSpace(after previous: String, before next: String) -> Bool {
        guard let end = previous.last, let start = next.first else { return false }
        let endsWord = end.isLetter || end.isNumber || closers.contains(end)
        let startsWord = start.isLetter || start.isNumber || openers.contains(start)
        return endsWord && startsWord
    }

    private static let closers: Set<Character> = [
        ".", ",", "!", "?", ";", ":", ")", "]", "}", "\"", "'", "”", "’", "…", "%",
    ]
    private static let openers: Set<Character> = ["(", "[", "{", "\"", "“", "‘", "¿", "¡"]

    /// Seconds since the keyboard or the mouse buttons were last used. Read
    /// from the hardware state, so the ⌘V yaz posts itself does not count.
    static func secondsSinceUserInput() -> TimeInterval {
        let types: [CGEventType] = [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        return types
            .map { CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) }
            .min() ?? .infinity
    }
}
