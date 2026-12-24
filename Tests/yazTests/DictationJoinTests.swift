import Foundation
import Testing

@testable import yaz

/// Two dictations in a row arrived glued together ("gerek.İkinci").
@Suite("DictationJoin — the space between two dictations in a row")
struct DictationJoinTests {

    static let last = DictationJoin.Last(text: "Buna gerek yok.", bundleID: "com.mitchellh.ghostty", at: 100)

    @Test("the next dictation in the same app, with nothing pressed since, takes a space")
    func continuesTheLast() {
        #expect(DictationJoin.continues(
            "İkinci cümle.", after: Self.last, in: "com.mitchellh.ghostty", now: 104, secondsSinceInput: 30))
    }

    @Test("a key or a click after the insertion means no space")
    func inputSince() {
        #expect(!DictationJoin.continues(
            "İkinci cümle.", after: Self.last, in: "com.mitchellh.ghostty", now: 104, secondsSinceInput: 2))
    }

    @Test("another app, or no earlier insertion, means no space")
    func elsewhere() {
        #expect(!DictationJoin.continues(
            "İkinci.", after: Self.last, in: "com.apple.TextEdit", now: 104, secondsSinceInput: 30))
        #expect(!DictationJoin.continues(
            "İkinci.", after: nil, in: "com.mitchellh.ghostty", now: 104, secondsSinceInput: 30))
        #expect(!DictationJoin.continues(
            "İkinci.", after: Self.last, in: nil, now: 104, secondsSinceInput: 30))
    }

    @Test(
        "a space goes between two words, not after a line break or before punctuation",
        arguments: [
            ("gerek.", "İkinci", true),
            ("merge", "et", true),
            ("yüzde 50%", "daha", true),
            ("dedi ki:", "\"tamam\"", true),
            ("satır\n", "yeni", false),
            ("bitti ", "yeni", false),
            ("tamam", ", ama", false),
            ("tamam", ".", false),
            ("foo(", "bar", false),
            ("", "ilk", false),
        ])
    func needsSpace(previous: String, next: String, expected: Bool) {
        #expect(DictationJoin.needsSpace(after: previous, before: next) == expected)
    }
}

@Suite("SilenceHallucinations — what Whisper writes for silence")
struct SilenceHallucinationsTests {

    @Test(
        "a transcript that is only such a sentence is rejected, however it is punctuated",
        arguments: [
            "Altyazı M.K.", "altyazı m.k", " Altyazı M.K. ", "İzlediğiniz için teşekkürler.",
            "İzlediğiniz için teşekkür ederim.", "Thanks for watching!", "Thank you for watching.",
            "Untertitel der Amara.org-Community", "Sous-titrage ST' 501",
            "Subtítulos realizados por la comunidad de Amara.org",
        ])
    func rejected(text: String) {
        let quality = TranscriptionQuality.assess(
            text: text, signals: .init(noSpeechProb: 0.1, avgLogProb: -0.2, compressionRatio: 1.0))
        #expect(quality.verdict == .rejected(reason: "a sentence Whisper writes for silence"))
    }

    @Test(
        "the same words inside a real dictation stay",
        arguments: [
            "Altyazı dosyasını projeye ekle.",
            "Videonun sonuna izlediğiniz için teşekkürler yaz.",
            "Thanks for watching the build for me.",
            "Teşekkürler.", "Rica ederim.", "Thank you.",
        ])
    func kept(text: String) {
        let quality = TranscriptionQuality.assess(
            text: text, signals: .init(noSpeechProb: 0.1, avgLogProb: -0.2, compressionRatio: 1.0))
        #expect(quality.verdict == .good)
    }

    @Test("yaz transcribe still shows them: the permissive thresholds reject nothing")
    func permissive() {
        let quality = TranscriptionQuality.assess(text: "Altyazı M.K.", signals: nil, thresholds: .permissive)
        #expect(quality.verdict == .good)
    }
}

@Suite("HotkeyMonitor — a listener that is alive but deaf")
struct DeafTapTests {

    @Test("no modifier pressed since the install is not a deaf listener")
    func nobodyPressed() {
        #expect(!HotkeyMonitor.tapIsDeaf(eventsSeen: 0, secondsSinceModifier: 600, secondsSinceInstall: 75))
        // A press from just before the install does not count either.
        #expect(!HotkeyMonitor.tapIsDeaf(eventsSeen: 0, secondsSinceModifier: 74.5, secondsSinceInstall: 75))
    }

    @Test("a modifier pressed after the install that never arrived is")
    func pressedAndMissed() {
        #expect(HotkeyMonitor.tapIsDeaf(eventsSeen: 0, secondsSinceModifier: 10, secondsSinceInstall: 75))
    }

    @Test("a listener that delivered an event is never deaf")
    func delivered() {
        #expect(!HotkeyMonitor.tapIsDeaf(eventsSeen: 1, secondsSinceModifier: 10, secondsSinceInstall: 75))
    }
}
