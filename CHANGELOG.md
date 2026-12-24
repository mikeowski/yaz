# Changelog

Notable changes to yaz. Format loosely follows
[Keep a Changelog](https://keepachangelog.com/); versions follow
[semver](https://semver.org/).

## [Unreleased]

## [0.3.2] — 2026-12-24

Build 6. Release notes: `release-notes/0.3.2.md`.

### Added

- **Term repair shows what it changed.** After a dictation in which a term
  was repaired, the pill stays for three seconds with the replacement
  ("fixed · pul rikuest → pull request"), and the menu has the same line.
  Before, a replacement was only in the log and the history window.

### Fixed

- **A heading on screen no longer rewrites an ordinary word.** With
  "Uygulama" on screen, a dictated "uygulamada" became "Uygulama'da". A
  plain capitalised word from the screen now only repairs a mangled
  spelling ("Vörsel" → "Vercel"); a word that already begins with its
  letters is left as dictated. Names with an inner capital or a digit
  ("GitHub", "S3Bucket") and the user's own terms work as before.
- The pill no longer disappears when it is shown again within a fifth of
  a second of being hidden.

## [0.3.1] — 2026-12-24

Build 5. Release notes: `release-notes/0.3.1.md`.

### Fixed

- **A silent hold pastes nothing.** Whisper answers room noise with the
  lines subtitled videos end on ("Altyazı M.K.", "Thanks for watching").
  A transcript that is only such a line is dropped; the same words inside
  a real dictation stay.
- **Two dictations in a row get a space between them.** The second arrived
  glued to the first ("gerek.İkinci"). It takes a space in front when it
  goes into the same app and no key or mouse button was pressed since.
- **No false "permissions look stale" note.** The warning came 75 s after
  any launch during which no modifier key was pressed. It now waits for a
  modifier press the keyboard reported and the listener did not receive.
- **A skipped recording says why.** A hold that was too short, silent or
  without speech left no line in the log and nothing in the menu, which
  looked like a key that did not work.
- **The menu says where learning cannot see.** In an app whose text field
  gives nothing back through Accessibility, the menu says so once.

- **yaz no longer quits on a key press.** After an audio device came or went
  (a Bluetooth speaker, a display, an iPhone microphone), the next press
  could end the app: the audio engine raised an exception the app could not
  catch. The engine is rebuilt when the hardware changes, the microphone
  start is tried a second time on a new engine, and a failure is shown as
  "microphone unavailable" instead of ending the app.
- **A press while the model is loading records.** After a launch or a restart
  the model takes seconds to load (88 s was seen after a restart under load),
  and every press in that time was dropped with nothing on screen. The
  recording starts at once now, the pill says the model is loading, and the
  text is pasted when the model is ready. If the load fails, the recording is
  kept for Retry Last Recording.

## [0.3.0] — 2026-11-14

Build 4. Release notes: `release-notes/0.3.0.md`.

### Added

- **Five main languages.** Settings has a main-language picker (Turkish,
  English, German, Spanish, French, or any other Whisper language for
  transcription only) and says what the chosen one gets. The site and README
  now present yaz as multi-language, with Turkish as the reference.
- **English as a main language.** Set `"language": "en"` and English gets
  the full pack: term repair guarded by an English word list (without it,
  "doctor" became Docker and "into main" Notion; with it, none of 30
  everyday and 26 held-out sentences change), "um"/"uh" removal, numbers
  Whisper left as words ("fifteen thousand dollars" → "15,000 dollars",
  "fifty percent" → "50%"), voice commands ("new line", "question mark",
  "scratch that"), and English instructions for the language model.

- **German, complete.** German now has every layer: "äh"/"ähm" removal
  ("mhm" means yes and stays), numbers taken apart from compound words
  ("fünfzehntausend Euro" → "15.000 Euro", "um fünfzehn Uhr dreißig" →
  "um 15:30 Uhr", "fünfzig Prozent" → "50 %"), voice commands ("neue Zeile",
  "Fragezeichen", "lösch das") and German model instructions.
- **Spanish as a main language.** Term repair guarded by a Spanish word list
  (without it, "curso" became Cursor and "doctor" Docker; with it, none of
  30 everyday and 20 held-out sentences change), "ehm" removal, numbers
  ("quince mil euros" → "15.000 euros", "cincuenta por ciento" → "50 %"),
  commands ("nueva línea", "borra eso") with opening marks ("¿Vienes hoy?"),
  and Spanish model instructions. Accents are ignored when matching.
- **French as a main language.** French needed its word list most: without
  it, 10 of 30 everyday sentences changed ("cours" became Cursor, "docteur"
  Docker, "rideaux" Redis); with it, none of 30 or of 20 held out. Elided
  words count by what follows the apostrophe. Numbers counting in twenties
  ("quatre-vingt-dix" → "90", "soixante et onze" → "71", "quinze mille
  euros" → "15 000 euros"), commands with French spacing ("Tu viens ?"),
  "euh" removal and French model instructions.
- A spoken command after an article is a noun, not a command: "I need a new
  line.", "Da steht ein Fragezeichen." stay sentences, in every language.

### Fixed

- An English plural of a term ("pull requests") was cut back to the term.
- **A dictation that could not be pasted was lost.** With Accessibility
  revoked or secure input on (a password field, a terminal's Secure Keyboard
  Entry), the paste vanished and the old clipboard came back over it. The
  text now stays on the clipboard and the menu says so.
- **Speaking while the last dictation was still being transcribed did
  nothing.** The new recording now starts and waits its turn; dictations
  are pasted in the order they were spoken.
- **A failed transcription lost the audio.** The menu now offers *Retry
  Last Recording*, and the timeout grows with long recordings. A
  transcription stuck in the model fails at a deadline instead of holding
  every later one.
- **A dictation that waited could land in the wrong app.** It is pasted only
  if the app it was spoken in is still in front; otherwise it stays on the
  clipboard.
- **A missed key-up recorded the room.** yaz checks the key while
  recording and stops at the ten-minute limit.
- **Learning and the names on screen saw nothing in Ghostty.** Ghostty
  answers Accessibility only through its own element; yaz now asks it there.
- **A typo in `config.json`, or an unreadable `learned.json` or
  `personal.json`, could be saved over.** The file is now kept as
  `<name>.broken-<date>`. `yaz learned --forget` sticks while yaz runs.
- Reading the text field cannot stall the hotkey: it runs off the main
  thread, with a short Accessibility timeout.

- **`yaz mcp`: cancelling a question in the coding agent took your next
  dictation.** The wait now ends when the agent cancels or goes away, and
  the server answers other requests while it waits.
- **Code mode was off in Grok Bot** (`com.anysphere.sand`): Anysphere's
  apps now count as coding apps.
- "Neue Zeile, danke." (Whisper joining two sentences with a comma) is a
  line break again; a line-break command that is a whole clause before a
  comma is carried out in every language.

### Changed

- A dictation on the clipboard is marked transient and concealed, so
  clipboard managers do not keep it, and does not go to other devices
  through Universal Clipboard.

## [0.2.1] — 2026-11-14

Build 3. Release notes: `release-notes/0.2.1.md`.

### Fixed

- **Term repair changed ordinary Turkish.** In real use, 4 of 5 replacements
  were wrong: "inputuna" became Notion, "mergele" merge, "koda sor" Cursor,
  and a name on screen dropped an ending ("Kreatini" → Kreatin) or a word
  ("Fitbit Air'ın" → Fitbit'ın). The matcher now tries a word without its
  Turkish ending: a name gets the ending back after an apostrophe
  ("Notiona" → "Notion'a"), a lowercase term used as a Turkish word stays,
  and a guess the stem does not support is dropped. A word of the language
  needs a near-exact written match, not only a phonetic one ("kursör").
  A term already written is never stretched over the next word.
- The evaluation could not see this: it now has developer Turkish and
  suffixed names (0.2.0 scores 30 on it; 0.2.1 scores 0).

### Added

- `yaz eval --history` replays your dictations through today's term repair:
  what changed then, what changes now. Local only.

## [0.2.0] — 2026-11-02

Build 2. Release notes: `release-notes/0.2.0.md`.

### Fixed

- **Fixes were missed.** The field was read once, 12 s after a paste: a fix
  followed by Return (the field already empty) and a fix made later were
  lost. Electron apps (Slack, VS Code, Notion, Discord) exposed no field text
  at all, and in a short dictation a deleted and retyped word left too
  little to recognise. yaz now watches the field for up to a minute, anchors
  the dictation on the text around it, asks Electron apps for their text,
  and says in the menu what it noted, learned or rejected.

### Added

- **Per-app settings.** Under `apps` in the config, by bundle id: `language`,
  `refine`, `numbers`, `voice_commands`, `screen_context`, `code` and the new
  `style` (`chat` drops a one-sentence message's full stop). Turkish in
  Slack, English in GitHub, the language model only in Mail. `yaz apps`
  lists them and the running apps' ids.
- **`yaz mcp`, for coding agents.** A Model Context Protocol server over
  stdio. `wait_for_dictation` lets Claude Code, Cursor or Codex ask you
  something you answer by voice: the dictation goes to the agent instead of
  being pasted. `last_dictation`, `recent_dictations` and `search_dictations`
  read the history. The hand-off is two 0600 files: no socket, no port.
- **Voice commands.** "yeni satır", "yeni paragraf", "soru işareti", "ünlem
  işareti", "iki nokta üst üste" at the end of a sentence; "Yeni satır
  ekledim." stays a sentence. "geri al" on its own (and **Remove Last
  Dictation** in the menu) removes the last dictation through Accessibility,
  only if it still ends at the cursor. No line breaks in code apps or when
  typing. `"voice_commands": false` turns them off.
- **Names on screen.** When the key goes down, yaz reads the front window's
  visible text through Accessibility and adds the words that look like names
  (`PaymentGateway`, `CORS`, "Pull Request") to the vocabulary for that
  dictation only. These terms need a closer match (0.86), and any that would
  change one of the fixed set's everyday sentences is dropped first. Nothing
  is saved. `"screen_context": false` turns it off.
- **Your own test set.** Every fix you make after a dictation and every
  dictation you keep as pasted becomes a private case in `personal.json`.
  A learned rule must also leave these no worse, so it can never break one of
  your own sentences. `yaz eval --personal` shows how many of your fixes yaz
  now gets right. Stored only while history and learning are on.
- **Turkish numbers as digits.** "saat on beş otuzda" → "saat 15.30'da",
  "yüzde elli" → "%50", "on beş bin dolar" → "15.000 dolar", "iki bin yirmi
  altıda" → "2026'da". The suffix follows the reading. Words that only look
  like numbers (onu, altında, yedi, bin, yüzünü, bir) stay words: 29
  conversions and 23 look-alikes are in the `yaz eval` score. `yaz numbers`
  shows the result; `"numbers": false` turns it off.
- **German term repair.** Set `"language": "de"` and the vocabulary repairs
  English terms in German dictation, guarded by a German lexicon. Without the
  lexicon, 6 of 30 ordinary sentences changed (`Morgen` → merge, `Doktor` →
  Docker). With it, none of them change, and neither do 38 sentences held out
  from making the list. `Släck` → Slack. Casing commands stop at German
  words, and "Datei" triggers a file mention. `yaz eval --language de` scores
  the German set.
- **Learning from your fixes.** yaz reads the field back after a paste and
  learns a term you fix twice. A rule is kept only if the fixed evaluation
  (`EvalCorpus`: false matches × 3 + misses) does not get worse, so it can
  never learn to turn `doktor` into `Docker`. A repair you undo is blocked at
  once. `yaz learned` shows and forgets rules; `yaz eval` prints the score;
  `research/program.md` runs the same keep-or-revert loop offline with an
  agent, in the manner of Karpathy's autoresearch.
- **A new icon, in every macOS appearance.** `Resources/AppIcon.icon` is an
  Icon Composer document: a vermilion fill and two Liquid Glass layers, a
  voice and a caret. `bundle.sh` compiles it with `actool`, so macOS 26 draws
  it in Default, Dark (system-dark fill, vermilion voice), Clear and Tinted,
  following System Settings → Appearance. yaz's colour moves from indigo to
  vermilion, on the website too, which now also follows light and dark mode
  for its icons.
- **Automatic updates** through Sparkle. The signed app reads
  `https://yaz.mike4.dev/downloads/appcast.xml` once a day and offers a new
  version from the menu bar, without a window over the app you are dictating
  into. `yaz updates` reports whether a copy can update itself. The CLI does
  not update itself.
- **yaz.mike4.dev**, the website: download, install steps, checksum, and a
  replay of a measured dictation. Served from `site/` by Cloudflare.
- **`scripts/release.sh`** builds, notarises and publishes a release: the DMG,
  `latest.json`, the signed update feed, and optionally the GitHub release
  (`--github`) and the site (`--deploy`).

- **Voice activity check.** Silero VAD (FluidAudio, on the Neural Engine) runs
  after the level gate and drops recordings that are loud but hold no speech —
  a fan, typing, a cough — before Whisper can invent text for them. Off by
  default until the 0.3 threshold is measured on real microphones; turn it on
  with `"vad": true`. The model downloads in the background; until it is
  ready, or if it fails to load, every recording is kept. `yaz transcribe`
  always prints the scores, and `--strict` enforces them when `vad` is on.

### Fixed

- **The clipboard is no longer lost.** The restore after a paste was
  unconditional. A copy made in the 250 ms after a dictation was overwritten,
  and two dictations in a row restored the first dictation instead of the
  user's own contents. The restore now checks the pasteboard's change count
  and only the newest dictation restores.

## [0.1.0] — 2026-08-05

First working version. Push-to-talk dictation, on-device, nothing leaves the
machine.

### Added

- **Transcription** on the Apple Neural Engine via WhisperKit. Multilingual;
  Turkish by default. Measured on an M4 Pro: 5.6 s of speech → 506 ms,
  12.1 s → 855 ms. Parakeet available as a faster engine for the 25 languages
  it covers (Turkish is not among them).
- **Term repair** for Turkish. Whisper mangles English technical terms in
  Turkish speech — `Slack` → `Sılacık`, `pull request` → `Puhrıkı Esti`. A
  deterministic layer repairs them from a user vocabulary using consonant
  skeletons and phonetic normalisation, preserving Turkish suffixes
  (`Puhrıkı Esti'de` → `pull request'de`).
- **Quality gates.** Recordings that are too short or silent are dropped before
  inference; hallucinated output is caught after it using the decoder's own
  confidence signals.
- **Post-processing.** Deterministic hesitation removal (~1 ms), plus optional
  cleanup through Apple's on-device model (0.3–1.4 s).
- **Text insertion** by clipboard paste, restoring the previous contents.
  Typing remains available as a fallback.
- **Menu bar app** with a recording indicator, settings window, and history.
- **History** — transcript text, the app it was pasted into, and a timestamp.
  No audio is ever stored.
- **`yaz` CLI** — `doctor`, `logs`, `history`, `models`, `transcribe`, `vocab`,
  `settings`, `preview`, `install`, `reset-permissions`.
- **Packaging** — `.app` bundle and DMG, launch-at-login, and a stable signing
  identity so macOS permissions survive rebuilds.
- **Signed and notarised releases.** The DMG is signed with a Developer ID
  Application certificate under the Hardened Runtime, notarised by Apple, and
  stapled twice on purpose — the app first, then the DMG built from the stapled
  app — so the copy dragged to Applications carries its own ticket and opens
  offline. The only entitlement requested is microphone access.
  `scripts/bundle.sh` falls back to a local self-signed certificate, then
  ad-hoc, for builds made without a Developer ID.

### Known limitations

- Term repair and hesitation removal are Turkish-only, and are skipped for
  other languages rather than applied. The guard against overwriting a real
  word is a Turkish word list; elsewhere it corrupts text.
- Model weights (~1.6 GB) download on first use into `~/Documents/huggingface`,
  which iCloud may sync.
- macOS can claim the fn key when a second keyboard layout or Dictation is
  enabled. The app detects this and offers right-option instead.
