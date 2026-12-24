import AppKit
import Carbon
import CoreGraphics
import Foundation

/// Puts transcribed text where the cursor is.
///
/// parrot types the transcript with `CGEventKeyboardSetUnicodeString` in
/// 20-character chunks, because that API has a per-event limit. Two problems
/// follow, and both hit exactly the apps a dictation tool is used in:
///
/// - A sentence becomes a dozen synthetic key events. Electron apps (Slack,
///   Notion, VS Code, Cursor) are known to drop characters from bursts like
///   this, so the transcript arrives mangled.
/// - It is slow, and the delay scales with how much you said.
///
/// yaz pastes instead: put the text on the pasteboard, synthesise ⌘V, restore
/// what was there before. One event, no length limit, and the target app sees
/// an ordinary paste. Typing remains available as a fallback for the rare
/// field that blocks paste.
enum TextInjector {

    enum Mode: String, CaseIterable, Sendable {
        /// Pasteboard + ⌘V. Reliable and fast; the default.
        case paste
        /// Synthesised unicode key events. Slower and lossy in Electron, but
        /// works where paste is blocked.
        case type

        var displayName: String {
            switch self {
            case .paste: "paste (⌘V)"
            case .type: "typing"
            }
        }
    }

    /// Why a synthetic paste or keystroke would vanish without a trace.
    enum Blocker: Equatable, Sendable {
        /// Accessibility was revoked: macOS drops events yaz posts.
        case noAccessibility
        /// A password field, or a terminal's Secure Keyboard Entry, holds
        /// secure input. Whether macOS then drops a synthetic ⌘V is not
        /// measured, and any app can leave secure input on by mistake, so
        /// yaz still pastes, but keeps the text on the clipboard.
        case secureInput
        /// The user moved to another app while the dictation was being
        /// transcribed: it is not pasted into whatever is in front now.
        case focusMoved

        var reason: String {
            switch self {
            case .noAccessibility: "yaz has no Accessibility permission"
            case .secureInput: "secure input is on (a password field or Secure Keyboard Entry)"
            case .focusMoved: "another app is in front now"
            }
        }
    }

    enum Outcome: Equatable, Sendable {
        case inserted
        /// Not inserted; the text is on the clipboard instead.
        case onClipboard(Blocker)
        /// Pasted, and kept on the clipboard in case the paste was dropped.
        case pastedAndKept(Blocker)
        case empty
    }

    /// Put `text` on the clipboard without pasting it.
    @MainActor
    static func leaveOnClipboard(_ text: String, because blocker: Blocker) -> Outcome {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return .empty }
        _ = pasteboard.put(trimmed)
        pasteboard.leave()
        return .onClipboard(blocker)
    }

    /// The first thing that would stop an insertion, if any.
    static func blocker(trusted: Bool, secureInput: Bool) -> Blocker? {
        if !trusted { return .noAccessibility }
        if secureInput { return .secureInput }
        return nil
    }

    /// Insert `text` at the current cursor position. When macOS would drop
    /// the events, the text is left on the clipboard instead of being lost
    /// (0.2 pasted into nothing, then restored the old clipboard over it).
    @MainActor
    @discardableResult
    static func inject(_ text: String, mode: Mode = .paste, leadingSpace: Bool = false) -> Outcome {
        // Spaces only: a line break at either end is a "yeni paragraf"
        // (`VoiceCommands`); Whisper's own output never has one.
        let bare = text.trimmingCharacters(in: .whitespaces)
        guard !bare.isEmpty else { return .empty }
        // The text continues the last dictation (`DictationJoin`).
        let trimmed = leadingSpace ? " " + bare : bare

        switch blocker(trusted: AXIsProcessTrusted(), secureInput: IsSecureEventInputEnabled()) {
        case .noAccessibility:
            return leaveOnClipboard(trimmed, because: .noAccessibility)
        case .secureInput:
            _ = pasteboard.put(trimmed)
            postCommandV()
            pasteboard.leave()
            return .pastedAndKept(.secureInput)
        case .focusMoved, nil:
            break
        }

        switch mode {
        case .paste: paste(trimmed)
        case .type: type(trimmed)
        }
        return .inserted
    }

    // MARK: - Paste

    /// One for the process: back-to-back dictations must share the record of
    /// what the user had before the first of them.
    @MainActor
    private static let pasteboard = PasteboardRestore(board: SystemPasteboard())

    @MainActor
    private static func paste(_ text: String) {
        let token = pasteboard.put(text)
        postCommandV()

        // Restore after the target app has had a chance to read the pasteboard.
        // There is no completion callback for a synthetic paste, so this is a
        // delay — chosen long enough for slow Electron apps, short enough that
        // a ⌘V of your own right after dictating still gets the old contents
        // back rather than a race. `PasteboardRestore` skips the restore when
        // something newer is on the pasteboard by then.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            pasteboard.restore(after: token)
        }
    }

    /// Synthesise ⌘V.
    ///
    /// The events are posted with a source that carries no other modifiers, so
    /// a modifier the user is still holding — the push-to-talk key itself, for
    /// instance — cannot turn the paste into some other shortcut.
    @MainActor
    private static func postCommandV() {
        let source = CGEventSource(stateID: .privateState)
        let vKey: CGKeyCode = 0x09

        guard
            let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        else { return }

        down.flags = .maskCommand
        up.flags = .maskCommand
        down.post(tap: .cgSessionEventTap)
        up.post(tap: .cgSessionEventTap)
    }

    // MARK: - Type

    /// Fallback path: post the text as unicode key events.
    ///
    /// `CGEventKeyboardSetUnicodeString` takes at most ~20 UTF-16 units per
    /// event, so long text is chunked. Chunks are split on grapheme-cluster
    /// boundaries — cutting mid-cluster would corrupt combining characters,
    /// and Turkish text is full of them.
    @MainActor
    static func type(_ text: String) {
        for chunk in chunks(of: text, maxUnits: 20) {
            var units = Array(chunk.utf16)
            guard !units.isEmpty else { continue }
            post(&units)
        }
    }

    /// Split into pieces of at most `maxUnits` UTF-16 units without ever
    /// breaking a grapheme cluster.
    static func chunks(of text: String, maxUnits: Int) -> [String] {
        guard maxUnits > 0 else { return [text] }
        var result: [String] = []
        var current = ""
        var currentUnits = 0

        for character in text {
            let size = String(character).utf16.count
            if currentUnits + size > maxUnits, !current.isEmpty {
                result.append(current)
                current = ""
                currentUnits = 0
            }
            current.append(character)
            currentUnits += size
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    @MainActor
    private static func post(_ units: inout [UniChar]) {
        let source = CGEventSource(stateID: .privateState)
        guard
            let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)
        else { return }

        down.flags = []
        up.flags = []
        down.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
        up.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
        down.post(tap: .cgSessionEventTap)
        up.post(tap: .cgSessionEventTap)
    }
}
