import AVFoundation
import DSP
import Observation
import UIKit

/// Owns the audio session, the engine graph (input -> mixer audio unit -> output) and the recorder.
@MainActor
@Observable
final class AudioEngine {
    var settings = Settings.load() {
        didSet {
            apply()
            settings.save()
        }
    }

    var songs = Song.load() {
        didSet { Song.save(songs) }
    }

    private(set) var running = false
    /// Input and output device names, sample rate and latency.
    private(set) var route = "Stopped"
    private(set) var message: String?
    /// Names of USB audio devices that are not the interface. Audio starts with them only after the user confirms.
    var unconfirmedDevices: String?
    private var confirmedDevices: String?
    private(set) var recordingSince: Date?
    /// Number of recordings that are on their way to the Photos app.
    private(set) var savingVideos = 0
    /// The meters read levels from the mixer. nil when the engine is stopped.
    private(set) var mixer: Mixer?

    private var engine = AVAudioEngine()
    private var unit: AVAudioUnit?
    private var file: AVAudioFile?
    private var configurationObserver: NSObjectProtocol?
    private var starting = false
    private var taps: [Date] = []

    init() {
        MixerAudioUnit.register()
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard type == AVAudioSession.InterruptionType.ended.rawValue else { return }
            MainActor.assumeIsolated { self?.restart() }
        }
    }

    func start() {
        guard !running, !starting else { return }
        starting = true
        Task {
            defer { starting = false }
            guard await AVAudioApplication.requestRecordPermission() else {
                message = "Microphone access is off. Turn it on in Settings > Privacy > Microphone."
                return
            }
            do {
                try await startEngine()
                message = nil
            } catch {
                stop()
                message = error is DevicesNotConfirmed ? nil : error.localizedDescription
            }
        }
    }

    func confirm(devices: String) {
        confirmedDevices = devices
        start()
    }

    func stop() {
        stopRecording()
        if let configurationObserver { NotificationCenter.default.removeObserver(configurationObserver) }
        configurationObserver = nil
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        UIApplication.shared.isIdleTimerDisabled = false
        mixer = nil
        unit = nil
        running = false
        route = "Stopped"
    }

    func toggleRecording() {
        if recordingSince == nil { startRecording() } else { stopRecording() }
    }

    func select(_ song: Song) {
        settings = settings.applying(song.settings)
    }

    /// Saves the current settings as a new song.
    func addSong(name: String) {
        let name = name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        songs.append(Song(name: name, settings: settings))
    }

    /// Replaces the settings of a song with the current settings.
    func update(_ song: Song) {
        guard let index = songs.firstIndex(where: { $0.id == song.id }) else { return }
        songs[index].settings = settings
    }

    func delete(_ song: Song) {
        songs.removeAll { $0.id == song.id }
    }

    /// Sets the tempo from the time between the last taps. A pause of more than 2 seconds starts a new count.
    func tapTempo() {
        let now = Date.now
        if let last = taps.last, now.timeIntervalSince(last) > 2 { taps = [] }
        taps = (taps + [now]).suffix(5)
        guard let first = taps.first, taps.count > 1 else { return }
        let beat = now.timeIntervalSince(first) / Double(taps.count - 1)
        settings.tempo = Float(min(max((60 / beat).rounded(), 40), 240))
    }

    private func restart() {
        guard running else { return }
        stop()
        start()
    }

    private func startEngine() async throws {
        let session = AVAudioSession.sharedInstance()
        // Measurement mode turns off the system voice processing of the built-in microphone.
        try session.setCategory(.playAndRecord, mode: .measurement)
        try session.setPreferredSampleRate(48000)
        try session.setPreferredIOBufferDuration(128.0 / 48000)
        try session.setActive(true)
        try check(session.currentRoute)
        // Without this request iOS can open a USB interface with one channel only.
        try? session.setPreferredInputNumberOfChannels(min(2, session.maximumInputNumberOfChannels))
        try? session.setPreferredOutputNumberOfChannels(min(2, session.maximumOutputNumberOfChannels))

        // A new engine reads the format of the current input device.
        engine = AVAudioEngine()
        let inputFormat = engine.inputNode.outputFormat(forBus: 0)
        // The mixer audio unit accepts 1 or 2 input channels. Another count makes the connection fail with an exception.
        guard (1...2).contains(inputFormat.channelCount), inputFormat.sampleRate > 0,
              let outputFormat = AVAudioFormat(standardFormatWithSampleRate: inputFormat.sampleRate, channels: 2) else {
            throw NSError(domain: "MobileLogicPro", code: 1, userInfo: [NSLocalizedDescriptionKey: "The input device has \(inputFormat.channelCount) channels. The app needs 1 or 2."])
        }
        let unit = try await AVAudioUnit.instantiate(with: MixerAudioUnit.description, options: [])
        guard let audioUnit = unit.auAudioUnit as? MixerAudioUnit else {
            throw NSError(domain: "MobileLogicPro", code: 2, userInfo: [NSLocalizedDescriptionKey: "The mixer audio unit did not load."])
        }
        let mixer = Mixer(sampleRate: Float(inputFormat.sampleRate))
        audioUnit.mixer = mixer
        self.mixer = mixer
        self.unit = unit
        engine.attach(unit)
        engine.connect(engine.inputNode, to: unit, format: inputFormat)
        engine.connect(unit, to: engine.mainMixerNode, format: outputFormat)
        running = true
        apply()
        try engine.start()
        // Posted when the interface is connected or disconnected.
        configurationObserver = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restart() }
        }

        UIApplication.shared.isIdleTimerDisabled = true
        let input = session.currentRoute.inputs.first?.portName ?? "No input"
        let output = session.currentRoute.outputs.first?.portName ?? "No output"
        let latency = (session.inputLatency + session.outputLatency + session.ioBufferDuration) * 1000
        route = "\(input) (\(inputFormat.channelCount) ch) -> \(output), \(Int(inputFormat.sampleRate / 1000)) kHz, \(Int(latency.rounded())) ms"
    }

    private struct DevicesNotConfirmed: Error {}

    /// The app sends the inputs to the output live. Without this check, the built-in microphone and a car stereo or a loudspeaker make loud feedback.
    private func check(_ route: AVAudioSessionRouteDescription) throws {
        let ports = [route.inputs.first, route.outputs.first]
        let names = "\(ports[0]?.portName ?? "No input") -> \(ports[1]?.portName ?? "No output")"
        // A simulator has no USB port, so it skips the port type check.
        #if !targetEnvironment(simulator)
        guard ports.allSatisfy({ $0?.portType == .usbAudio }) else {
            throw NSError(domain: "MobileLogicPro", code: 3, userInfo: [NSLocalizedDescriptionKey: "Audio did not start. Connect the interface. The app found: \(names)."])
        }
        #endif
        guard ports.allSatisfy({ $0?.portName.contains("UMC") == true }) || names == confirmedDevices else {
            unconfirmedDevices = names
            throw DevicesNotConfirmed()
        }
    }

    private func apply() {
        guard running, let mixer else { return }
        engine.mainMixerNode.outputVolume = settings.master
        for (strip, values) in [(mixer.first, settings.first), (mixer.second, settings.second)] {
            strip.instrument = values.kind
            strip.gain = values.gain
            strip.muted = values.muted
            strip.reverbSend = values.reverb
            strip.presetIndex = values.preset
            strip.drive = values.drive.value
            strip.chorus = values.chorus.value
            strip.tremolo = values.tremolo.value
            strip.delay = values.delay.value
            strip.delayPreset = values.delayPreset
            strip.tempo = settings.tempo
            strip.pitchCorrection = values.pitchCorrection
            strip.corrector.key = settings.key
            strip.corrector.scale = Scale(rawValue: settings.scale) ?? .major
            strip.corrector.retuneTime = values.retuneTime
            strip.corrector.harmonySteps = values.harmonySteps
            strip.corrector.harmonyLevel = values.harmonyLevel
        }
        mixer.swapped = settings.swapped
        mixer.stereo = settings.stereo
    }

    private func startRecording() {
        guard let unit else { return }
        let format = unit.outputFormat(forBus: 0)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let url = URL.documentsDirectory.appending(path: "Gig \(formatter.string(from: .now)).m4a")
        do {
            let file = try AVAudioFile(forWriting: url, settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: format.sampleRate,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 192_000,
            ])
            Self.installTap(on: unit, format: format, file: file)
            self.file = file
            recordingSince = .now
        } catch {
            message = "Recording did not start: \(error.localizedDescription)"
        }
    }

    /// Closes the audio file and saves it to the Photos app as a video. The audio file is removed only after the video is in Photos, so a failure does not lose the recording.
    private func stopRecording() {
        guard let started = recordingSince, let file else { return }
        unit?.removeTap(onBus: 0)
        file.close()
        self.file = nil
        recordingSince = nil
        let song = songs.first { settings.matches($0.settings) }?.name
        let card = RecordingVideo.Card(song: song, date: started, settings: settings)
        savingVideos += 1
        Task {
            defer { savingVideos -= 1 }
            do {
                try await RecordingVideo.save(audio: file.url, card: card)
                try? FileManager.default.removeItem(at: file.url)
            } catch {
                message = "The video was not saved to Photos. The audio recording is in the Files app, in the MobileLogicPro folder. \(error.localizedDescription)"
            }
        }
    }

    /// nonisolated because the tap block runs on an audio thread, not on the main actor.
    private nonisolated static func installTap(on node: AVAudioNode, format: AVAudioFormat, file: AVAudioFile) {
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            try? file.write(from: buffer)
        }
    }
}
