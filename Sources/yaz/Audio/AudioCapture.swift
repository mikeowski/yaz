import AVFoundation
import Accelerate
import AudioToolbox
import Foundation
import ObjCTry

/// Captures microphone audio while the hotkey is held and returns 16 kHz mono
/// Float32 samples on release.
///
/// Deliberately does **not** enable Apple's voice processing. quill's rca-001
/// documents what that costs: `setVoiceProcessingEnabled(true)` is not an input
/// effect but a duplex I/O unit, and configuring it wrong yields a
/// correctly-timed, digitally silent recording with no error anywhere. Its only
/// benefit — echo cancellation — is irrelevant for push-to-talk dictation,
/// where nothing is playing back into the mic that matters.
///
/// The liveness check survives from that investigation, because the underlying
/// failure is not specific to voice processing: a device can deliver callbacks
/// full of zeros. Buffers arriving is not evidence that audio is arriving.
final class AudioCapture: @unchecked Sendable {

    enum CaptureError: Error, CustomStringConvertible {
        case engineStartFailed(String)
        case converterUnavailable(String)

        var description: String {
            switch self {
            case .engineStartFailed(let detail):
                return "couldn't start the microphone: \(detail)"
            case .converterUnavailable(let format):
                return "couldn't convert the microphone format to 16 kHz mono: \(format)"
            }
        }
    }

    /// Called on an arbitrary thread with each buffer's peak level (0…1), for
    /// the recording indicator.
    var onLevel: (@Sendable (Float) -> Void)?

    /// Replaced when the audio hardware changed under it (`stale`): an
    /// engine keeps the input format it first saw, and installing a tap on
    /// it after the microphone changed raises an Objective-C exception.
    /// 0.3.0 kept one engine for the life of the process and ended on the
    /// next key press after a device came or went (crash reports,
    /// 2026-12-17: `AudioCapture.start()` → `installTap` → abort).
    private var engine = AVAudioEngine()
    private var stale = false
    private var configurationObserver: NSObjectProtocol?
    private let lock = NSLock()
    private var samples: [Float] = []
    private var running = false
    private var sawSignal = false

    /// Hard ceiling on a single held-key recording. Without it, a stuck
    /// modifier key grows the buffer until the machine swaps — 16 kHz mono
    /// Float32 is 3.7 MB per minute, so ten minutes is a deliberate stop, not
    /// a limit anyone will hit by speaking.
    static let maxSeconds: Double = 10 * 60
    private let maxSamples = Int(AudioCapture.maxSeconds * AudioLoader.sampleRate)
    private var hitLimit = false

    var isRecording: Bool { lock.withLock { running } }

    /// UID of the microphone to use (see `AudioDevices`); nil follows the
    /// system default. Read at every `start()`, so a change applies to the
    /// next recording.
    var preferredDeviceUID: String? {
        get { lock.withLock { preferredUID } }
        set { lock.withLock { preferredUID = newValue } }
    }
    private var preferredUID: String?

    /// Everything captured so far, without stopping. For the live preview.
    func snapshot() -> [Float] {
        lock.withLock { samples }
    }

    init() {
        // Any engine in this process: the hardware it was built for changed.
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: nil, queue: nil
        ) { [weak self] _ in
            guard let self else { return }
            self.lock.withLock { self.stale = true }
        }
    }

    deinit {
        if let configurationObserver { NotificationCenter.default.removeObserver(configurationObserver) }
    }

    /// Begin capturing. Idempotent.
    ///
    /// Never ends the process: a failure is thrown, after one more try on a
    /// new engine.
    func start() throws {
        lock.lock()
        guard !running else { lock.unlock(); return }
        samples.removeAll(keepingCapacity: true)
        sawSignal = false
        hitLimit = false
        let rebuild = stale
        stale = false
        lock.unlock()

        if rebuild { engine = AVAudioEngine() }
        do {
            try startEngine()
        } catch {
            log("microphone: \(error) — trying again with a new audio engine")
            engine = AVAudioEngine()
            try startEngine()
        }

        lock.withLock { running = true }
    }

    /// One attempt on the current engine.
    private func startEngine() throws {
        guard let target = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: AudioLoader.sampleRate,
            channels: 1,
            interleaved: false
        ) else {
            throw CaptureError.converterUnavailable("16 kHz mono")
        }
        let engine = self.engine
        let conversion = Conversion(target: target)
        var failure: Error?

        // Everything that touches the engine's graph can raise.
        let raised = YazCatchException {
            let input = engine.inputNode
            self.selectDevice(on: input)
            let inputFormat = input.outputFormat(forBus: 0)
            guard Self.isUsable(sampleRate: inputFormat.sampleRate, channels: inputFormat.channelCount) else {
                failure = CaptureError.engineStartFailed("no usable input device (\(inputFormat))")
                return
            }

            // Tap in whatever the device produces (`format: nil`) and convert
            // inside the callback: asking the tap for a format the hardware
            // does not produce is how you end up with an empty file, or with
            // an exception when the device changed since the format was read.
            input.installTap(onBus: 0, bufferSize: 4096, format: nil) { [weak self] buffer, _ in
                self?.append(buffer, conversion: conversion)
            }

            engine.prepare()
            do {
                try engine.start()
            } catch {
                input.removeTap(onBus: 0)
                failure = CaptureError.engineStartFailed("\(error.localizedDescription)")
            }
        }
        if let raised {
            _ = YazCatchException { engine.inputNode.removeTap(onBus: 0) }
            throw CaptureError.engineStartFailed(raised.reason ?? raised.name.rawValue)
        }
        if let failure { throw failure }
    }

    /// A device that is going away reports 0 Hz or no channels; a tap on
    /// that format raises.
    static func isUsable(sampleRate: Double, channels: UInt32) -> Bool {
        sampleRate > 0 && channels > 0
    }

    /// Stop capturing and return everything collected. Idempotent; a second
    /// call returns an empty buffer rather than the previous recording.
    @discardableResult
    func stop() -> [Float] {
        lock.lock()
        guard running else { lock.unlock(); return [] }
        running = false
        lock.unlock()

        let engine = self.engine
        _ = YazCatchException {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }

        return lock.withLock {
            let captured = samples
            samples.removeAll(keepingCapacity: true)
            return captured
        }
    }

    /// True once any buffer carried a non-zero sample. A whole recording of
    /// digital zeros means the route is broken, not that the user was quiet —
    /// worth telling them apart in the log.
    var didSeeSignal: Bool { lock.withLock { sawSignal } }

    /// True when the recording was cut short by `maxSamples`.
    var didHitLimit: Bool { lock.withLock { hitLimit } }

    // MARK: -

    /// Point the engine's input at the preferred microphone, before its
    /// format is read. A device that is not connected falls back to the
    /// system default, with a line in the log rather than an error: a
    /// missing headset must not stop dictation.
    private func selectDevice(on input: AVAudioInputNode) {
        guard let uid = preferredDeviceUID else { return }
        guard let device = AudioDevices.input(uid: uid) else {
            log("microphone \(uid) is not connected — using the system default")
            return
        }
        guard let unit = input.audioUnit else { return }
        var id = device.id
        let status = AudioUnitSetProperty(
            unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0,
            &id, UInt32(MemoryLayout<AudioDeviceID>.size))
        if status != noErr {
            log("couldn't switch to the microphone \(device.name) (\(status)) — using the system default")
        }
    }

    private func append(_ buffer: AVAudioPCMBuffer, conversion: Conversion) {
        guard let converter = conversion.converter(from: buffer.format) else { return }
        let target = conversion.target
        let ratio = target.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1024
        guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else {
            return
        }

        let feed = BufferHandoff(buffer)
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, outStatus in
            guard let next = feed.take() else {
                outStatus.pointee = .noDataNow
                return nil
            }
            outStatus.pointee = .haveData
            return next
        }
        guard status != .error, error == nil else { return }

        let chunk = output.floats
        guard !chunk.isEmpty else { return }

        var peak: Float = 0
        chunk.withUnsafeBufferPointer { pointer in
            guard let base = pointer.baseAddress else { return }
            vDSP_maxmgv(base, 1, &peak, vDSP_Length(pointer.count))
        }

        lock.lock()
        if peak > 0 { sawSignal = true }
        if samples.count < maxSamples {
            samples.append(contentsOf: chunk)
        } else {
            hitLimit = true
        }
        lock.unlock()

        onLevel?(peak)
    }
}

/// The converter for the format the tap delivers, made at the first buffer
/// and again if the format changes. Used from the tap's thread only.
private final class Conversion: @unchecked Sendable {
    let target: AVAudioFormat
    private var source: AVAudioFormat?
    private var current: AVAudioConverter?

    init(target: AVAudioFormat) { self.target = target }

    func converter(from format: AVAudioFormat) -> AVAudioConverter? {
        if let current, let source, source == format { return current }
        guard AudioCapture.isUsable(sampleRate: format.sampleRate, channels: format.channelCount) else {
            return nil
        }
        source = format
        current = AVAudioConverter(from: format, to: target)
        return current
    }
}

/// Hands one buffer to an `@Sendable` converter block exactly once.
private final class BufferHandoff: @unchecked Sendable {
    private var buffer: AVAudioPCMBuffer?
    init(_ buffer: AVAudioPCMBuffer) { self.buffer = buffer }
    func take() -> AVAudioPCMBuffer? {
        defer { buffer = nil }
        return buffer
    }
}
