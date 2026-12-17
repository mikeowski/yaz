import AVFoundation
import Foundation
import ObjCTry
import Testing

@testable import yaz

/// The microphone start must never end the process. AVAudioEngine raises an
/// Objective-C exception when the input device changed since the engine last
/// looked, and Swift cannot catch one: 0.3.0 quit on the next key press.
@Suite("AudioCapture — starting without ending the process")
struct AudioCaptureTests {

    @Test("an Objective-C exception is returned, not fatal")
    func exceptionIsCaught() {
        let raised = YazCatchException {
            NSException(name: .internalInconsistencyException, reason: "format mismatch").raise()
        }
        #expect(raised?.reason == "format mismatch")
    }

    @Test("a block that raises nothing returns nil and runs once")
    func noException() {
        var runs = 0
        let raised = YazCatchException { runs += 1 }
        #expect(raised == nil)
        #expect(runs == 1)
    }

    @Test("the exception AVAudioEngine raises for a bad tap is caught")
    func tapOnBadFormatIsCaught() {
        // A second tap on the same bus is one of the conditions the engine
        // answers with an exception instead of an error.
        let engine = AVAudioEngine()
        let mixer = engine.mainMixerNode
        mixer.installTap(onBus: 0, bufferSize: 1024, format: nil) { _, _ in }
        let raised = YazCatchException {
            mixer.installTap(onBus: 0, bufferSize: 1024, format: nil) { _, _ in }
        }
        mixer.removeTap(onBus: 0)
        #expect(raised != nil)
    }

    @Test("a device that reports no rate or no channels is not usable")
    func unusableFormats() {
        #expect(AudioCapture.isUsable(sampleRate: 48_000, channels: 1))
        #expect(!AudioCapture.isUsable(sampleRate: 0, channels: 1))
        #expect(!AudioCapture.isUsable(sampleRate: 48_000, channels: 0))
    }

    /// Needs a microphone: run with YAZ_LIVE_MIC=1.
    @Test(
        "the real microphone starts, delivers audio and stops, three times over",
        .enabled(if: ProcessInfo.processInfo.environment["YAZ_LIVE_MIC"] == "1"))
    func liveMicrophone() async throws {
        let capture = AudioCapture()
        for _ in 0..<3 {
            try capture.start()
            #expect(capture.isRecording)
            try await Task.sleep(for: .milliseconds(600))
            let samples = capture.stop()
            #expect(!capture.isRecording)
            // 16 kHz: 0.6 s is about 9600 samples.
            #expect(samples.count > 4000)
        }
    }
}
