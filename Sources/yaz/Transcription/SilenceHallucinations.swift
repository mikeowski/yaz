import Foundation

/// The sentences Whisper writes when it is given no speech.
///
/// Whisper was trained on subtitled video, and room noise with no voice in
/// it comes back as the lines such files end on: the subtitler's credit or
/// the goodbye to the viewer. The decoder is confident about them (they pass
/// `noSpeechProb` and `avgLogProb`), so only the text gives them away. A
/// silent hold of the key pasted "Altyazı M.K." into the owner's terminal
/// (local history, November 2026).
///
/// A transcript is dropped only when it is one of these and nothing else:
/// the same words inside a longer dictation are the user's own.
enum SilenceHallucinations {

    static let phrases: [String] = [
        // Turkish
        "Altyazı M.K.",
        "İzlediğiniz için teşekkürler",
        "İzlediğiniz için teşekkür ederim",
        "İzlediğiniz için teşekkür ederiz",
        "Bir sonraki videoda görüşmek üzere",
        "Abone olmayı unutmayın",
        // English
        "Thanks for watching",
        "Thank you for watching",
        "Thanks for watching!",
        "Subtitles by the Amara.org community",
        // German
        "Untertitel der Amara.org-Community",
        "Untertitel im Auftrag des ZDF für funk, 2017",
        "Untertitel im Auftrag des ZDF, 2017",
        "Untertitelung des ZDF, 2020",
        "Vielen Dank fürs Zuschauen",
        // Spanish
        "Subtítulos realizados por la comunidad de Amara.org",
        "Gracias por ver el video",
        "Gracias por ver",
        // French
        "Sous-titres réalisés par la communauté d'Amara.org",
        "Sous-titrage ST' 501",
        "Sous-titrage Société Radio-Canada",
        "Merci d'avoir regardé cette vidéo",
    ]

    private static let keys = Set(phrases.map(key))

    /// True when `text` is one of the phrases and nothing more.
    static func matches(_ text: String) -> Bool {
        let k = key(text)
        return !k.isEmpty && keys.contains(k)
    }

    /// Letters and digits only, without case or accents: Whisper varies the
    /// punctuation and the capitals from one run to the next.
    static func key(_ text: String) -> String {
        let folded = text.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        return String(folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) })
    }
}
