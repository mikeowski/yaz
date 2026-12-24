import Foundation

/// The line that says what term repair changed in the dictation just pasted.
///
/// A replacement was visible only in the log and in the history window, so
/// nobody saw the repair work, or saw it go wrong: of six replacements in the
/// owner's history five were wrong, and none was noticed when it happened.
enum RepairNotice {

    /// How many replacements are written out; the rest are counted.
    static let shown = 2

    /// "körsırda → Cursor'da", or nil when nothing was replaced.
    static func text(for corrections: [Vocabulary.Correction]) -> String? {
        guard !corrections.isEmpty else { return nil }
        var parts = corrections.prefix(shown).map { "\($0.from) → \($0.to)" }
        if corrections.count > shown { parts.append("+\(corrections.count - shown)") }
        return parts.joined(separator: ", ")
    }
}
