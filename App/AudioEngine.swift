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
    /// Channel strips on the screen: one for each input of the interface at the last start, and 2 or more. The app reads the count from the interface at each start, so no setting selects the interface.
    private(set) var strips = min(max(UserDefaults.standard.integer(forKey: "strips"), 2), Settings.stripCount) {
        didSet { UserDefaults.standard.set(strips, forKey: "strips") }
    }
    /// Number of the drums among the inputs: the number after the last input of the interface.
    var drumInput: Int { strips + 1 }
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
    /// Share of the available time that the app needs to process the sound, where 1 means that the sound has gaps. 0 when the engine is stopped.
    var load: Float { (unit?.auAudioUnit as? MixerAudioUnit)?.load ?? 0 }
    /// Number of short gaps in the sound since the start, from blocks that were not ready in time. 0 when the engine is stopped.
    var gaps: Int { (unit?.auAudioUnit as? MixerAudioUnit)?.gaps ?? 0 }

    private var engine = AVAudioEngine()
    private var unit: AVAudioUnit?
    private var file: AVAudioFile?
    /// One file for each input of the interface that is on, with the signal before the channel strips, and the number of the input, 1 to 4.
    private var inputFiles: [(input: Int, file: AVAudioFile)] = []
    /// The file of the drums, and the number of drum hits at the start of the recording. A recording without a hit keeps no file of the drums.
    private var drumFile: AVAudioFile?
    private var drumHitsAtStart = 0
    /// The counts of the sound problems at the start of the recording.
    private var recordingChecks = Checks()
    private var configurationObserver: NSObjectProtocol?
    private var starting = false
    private var taps: [Date] = []
    let pedal = Pedal()
    let drumPad = DrumPad()
    private let drumLibrary = DrumLibrary()
    /// What the kit that the mixer plays, or is about to play, is made of.
    private var loadedKit: KitSignature?
    private var kitLoading = false
    /// The pad to play when the kit that loads is ready.
    private var auditionPad: Int?

    init() {
        MixerAudioUnit.register()
        pedal.onPress = { [weak self] button in
            MainActor.assumeIsolated { self?.press(button) }
        }
        pedal.onHold = { [weak self] button in
            MainActor.assumeIsolated { self?.hold(button) }
        }
        // A hold action that does not work still makes the button wait for its release, so a hold never erases the loop.
        pedal.hasHold = { [weak self] button in
            MainActor.assumeIsolated { self?.settings[hold: button].control != .nothing }
        }
        // The lights of the pedal follow the state of the loop.
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.mixer?.drums.collect()
                let looper = self.mixer?.looper
                var part = 0
                if let looper, looper.length > 0 {
                    // A colour reaches the lights about 60 ms after this moment, so the lights show where the loop is then.
                    let ahead = looper.position + Int(0.06 * looper.sampleRate)
                    part = 4 * (ahead % looper.length) / looper.length
                }
                // A light that blinks changes four times in a second.
                let on = Int(Date.timeIntervalSinceReferenceDate * 4) % 2 == 0
                self.pedal.show(self.running ? looper?.state : nil, part: part, on: on)
            }
        }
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
                message = tr("Microphone access is off. Turn it on in Settings > Privacy > Microphone.", "El acceso al micrófono está apagado. Actívalo en Configuración > Privacidad > Micrófono.")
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
        loadedKit = nil
        kitLoading = false
        auditionPad = nil
        running = false
        route = "Stopped"
    }

    func toggleRecording() {
        if recordingSince == nil { startRecording() } else { stopRecording() }
    }

    /// One press of a loop button. The four buttons on the screen and the four buttons of the pedal call it.
    func press(_ button: Looper.Button) {
        mixer?.looper.press(button)
    }

    /// A hold of a pedal button switches the control of its hold action, also while audio is off. Nothing happens when the control does not work with the interface and the channel strips.
    func hold(_ button: Looper.Button) {
        let hold = settings[hold: button]
        guard hold.control != .nothing, settings.problem(with: hold, strips: strips) == nil else { return }
        pedal.flash(settings[strip: hold.strip].toggle(hold.control))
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
        try? session.setPreferredInputNumberOfChannels(min(Settings.stripCount, session.maximumInputNumberOfChannels))
        try? session.setPreferredOutputNumberOfChannels(min(2, session.maximumOutputNumberOfChannels))

        // A new engine reads the format of the current input device.
        engine = AVAudioEngine()
        let inputFormat = engine.inputNode.outputFormat(forBus: 0)
        // The mixer audio unit accepts 1 to 4 input channels. Another count makes the connection fail with an exception.
        guard (1...Settings.stripCount).contains(Int(inputFormat.channelCount)), inputFormat.sampleRate > 0,
              let outputFormat = AVAudioFormat(standardFormatWithSampleRate: inputFormat.sampleRate, channels: 2) else {
            throw NSError(domain: "MobileLogicPro", code: 1, userInfo: [NSLocalizedDescriptionKey: tr("The input device has \(inputFormat.channelCount) channels. The app needs 1 to 4.", "El dispositivo de entrada tiene \(inputFormat.channelCount) canales. La app necesita de 1 a 4.")])
        }
        let unit = try await AVAudioUnit.instantiate(with: MixerAudioUnit.description, options: [])
        guard let audioUnit = unit.auAudioUnit as? MixerAudioUnit else {
            throw NSError(domain: "MobileLogicPro", code: 2, userInfo: [NSLocalizedDescriptionKey: tr("The mixer audio unit did not load.", "La unidad de audio del mezclador no cargó.")])
        }
        // The loop memory holds 5 minutes: 115 MB at 48 kHz.
        let signature = kitSignature()
        let kit = await drumLibrary.kit(settings.kit, key: settings.key, tempo: settings.tempo, sampleRate: Float(inputFormat.sampleRate))
        let mixer = Mixer(sampleRate: Float(inputFormat.sampleRate), loopSeconds: 300, drumHits: drumPad.hits, drumKit: kit)
        loadedKit = signature
        audioUnit.mixer = mixer
        self.mixer = mixer
        self.unit = unit
        engine.attach(unit)
        engine.connect(engine.inputNode, to: unit, format: inputFormat)
        engine.connect(unit, to: engine.mainMixerNode, format: outputFormat)
        running = true
        strips = max(2, Int(inputFormat.channelCount))
        apply()
        try engine.start()
        // Posted when the interface is connected or disconnected.
        configurationObserver = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.restart() }
        }

        UIApplication.shared.isIdleTimerDisabled = true
        let input = session.currentRoute.inputs.first?.portName ?? tr("No input", "Sin entrada")
        let output = session.currentRoute.outputs.first?.portName ?? tr("No output", "Sin salida")
        let latency = session.inputLatency + session.outputLatency + session.ioBufferDuration
        mixer.looper.latency = Int(latency * inputFormat.sampleRate)
        route = "\(input) (\(inputFormat.channelCount) ch) -> \(output)\n\(Int(inputFormat.sampleRate / 1000)) kHz, \(Int((latency * 1000).rounded())) ms"
    }

    private struct DevicesNotConfirmed: Error {}

    /// Counts of the sound problems since the start of audio: the gaps, the frames that the limiter lowered, and for each channel strip the input samples at full level.
    private struct Checks {
        var gaps = 0
        var limitedFrames = 0
        var clips = [Int](repeating: 0, count: Settings.stripCount)
    }

    private var checks: Checks {
        Checks(gaps: gaps, limitedFrames: mixer?.limitedFrames ?? 0, clips: mixer?.strips.map(\.clips) ?? recordingChecks.clips)
    }

    /// One line for the picture of a recording: the inputs that clipped, the gaps and the time that the limiter worked, all since `start`. `clean` is true when the line reports no problem.
    private func checkLine(since start: Checks) -> (line: String, clean: Bool) {
        let now = checks
        let clipped = (0..<strips).filter { now.clips[$0] > start.clips[$0] }.map { "\(settings.input(ofStrip: $0))" }.sorted()
        let inputs = clipped.isEmpty ? tr("none", "ninguna") : clipped.joined(separator: ", ")
        let seconds = Double(now.limitedFrames - start.limitedFrames) / Double(mixer?.looper.sampleRate ?? 48000)
        let limited = String(format: "%.1f", seconds)
        let line = tr("Clipped inputs: \(inputs). Gaps: \(now.gaps - start.gaps). Limiter: \(limited) s.", "Entradas saturadas: \(inputs). Cortes: \(now.gaps - start.gaps). Limitador: \(limited) s.")
        return (line, clipped.isEmpty && now.gaps == start.gaps && seconds < 0.05)
    }

    /// What a drum kit is made of. The key and the tempo count only when a sound of the kit follows them.
    private struct KitSignature: Equatable {
        let sounds: [String]
        let tunes: [Float]
        let key: Int?
        let tempo: Float?
    }

    private func kitSignature() -> KitSignature {
        let pads = settings.kit.pads
        let infos = pads.compactMap { DrumSoundInfo.with(id: $0.sound) }
        return KitSignature(sounds: pads.map(\.sound), tunes: pads.map(\.tune),
                            key: infos.contains(where: \.followsKey) ? settings.key : nil,
                            tempo: infos.contains(where: \.followsTempo) ? settings.tempo : nil)
    }

    /// Makes the kit of the settings when it changed, off the main thread, and gives it to the mixer.
    private func updateKit() {
        guard let mixer else { return }
        let signature = kitSignature()
        guard signature != loadedKit else { return }
        loadedKit = signature
        kitLoading = true
        let kit = settings.kit, key = settings.key, tempo = settings.tempo
        Task {
            let built = await drumLibrary.kit(kit, key: key, tempo: tempo, sampleRate: mixer.looper.sampleRate)
            guard loadedKit == signature, self.mixer === mixer else { return }
            mixer.drums.load(built)
            kitLoading = false
            if let pad = auditionPad {
                auditionPad = nil
                play(pad: pad)
            }
        }
    }

    /// Plays a pad of the drum kit, as a hit of the drum pad does. `pad` is an index in `Drums.notes`.
    func play(pad: Int, velocity: UInt8 = 96) {
        mixer?.drums.taps.add(note: Drums.notes[pad], velocity: velocity)
    }

    /// Plays a pad after a change of its sound, when the new kit is ready.
    func audition(pad: Int) {
        if kitLoading { auditionPad = pad } else { play(pad: pad) }
    }

    /// The app sends the inputs to the output live. Without this check, the built-in microphone and a car stereo or a loudspeaker make loud feedback.
    private func check(_ route: AVAudioSessionRouteDescription) throws {
        let ports = [route.inputs.first, route.outputs.first]
        let names = "\(ports[0]?.portName ?? "No input") -> \(ports[1]?.portName ?? "No output")"
        // A simulator has no USB port, so it skips the port type check.
        #if !targetEnvironment(simulator)
        guard ports.allSatisfy({ $0?.portType == .usbAudio }) else {
            throw NSError(domain: "MobileLogicPro", code: 3, userInfo: [NSLocalizedDescriptionKey: tr("Audio did not start. Connect the interface. The app found: \(names).", "El audio no inició. Conecta la interfaz. La app encontró: \(names).")])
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
        for (index, strip) in mixer.strips.enumerated() {
            let values = settings[strip: index]
            strip.instrument = values.kind
            strip.gain = values.gain
            strip.muted = values.muted
            strip.enabled = values.enabled
            strip.reverbSend = values.reverb
            strip.looped = values.looped
            strip.presetIndex = values.preset
            strip.body = values.body.value
            strip.enhance = values.enhance
            strip.drive = values.drive.value
            strip.chorus = values.chorus.value
            strip.tremolo = values.tremolo.value
            strip.delay = values.delay.value
            strip.delayPreset = values.delayPreset
            strip.tempo = settings.tempo
            strip.pitchCorrection = values.pitchCorrection
            strip.corrector.key = settings.key
            strip.corrector.scale = settings.selectedScale
            strip.corrector.noKey = settings.noKey
            strip.corrector.strength = values.correctionStrength
            strip.corrector.retuneTime = values.retuneTime
            strip.corrector.harmonySteps = values.harmonySteps
            strip.corrector.harmonyLevel = values.harmonyLevel
        }
        mixer.drums.level = settings.drumLevel
        mixer.drums.reverbSend = settings.drumReverb
        mixer.drums.sensitivity = settings.drumSensitivity
        mixer.drumsLooped = settings.drumsLooped
        for (index, pad) in settings.kit.pads.prefix(Drums.notes.count).enumerated() {
            mixer.drums.setLevel(pad.level, pad: index)
        }
        updateKit()
        mixer.swapped = settings.swapped
        mixer.stereo = settings.stereo
        mixer.looper.level = settings.loopLevel
        mixer.looper.snap = settings.loopSnap
    }

    /// Number of drum hits since the start of audio, from the drum pad and from the screen.
    private var drumHits: Int {
        guard let drums = mixer?.drums else { return 0 }
        return Drums.notes.indices.reduce(0) { $0 + drums.hits(pad: $1).count }
    }

    private func startRecording() {
        guard let unit, let mixer else { return }
        let format = unit.outputFormat(forBus: 0)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let name = "\(tr("Gig", "Grabación")) \(formatter.string(from: .now))"
        func makeFile(_ name: String, channels: Int) throws -> AVAudioFile {
            try AVAudioFile(forWriting: URL.documentsDirectory.appending(path: "\(name).m4a"), settings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: format.sampleRate,
                AVNumberOfChannelsKey: channels,
                AVEncoderBitRateKey: 192_000,
            ])
        }
        do {
            let file = try makeFile(name, channels: 2)
            let input = engine.inputNode
            let inputFiles = try (1...Int(input.outputFormat(forBus: 0).channelCount))
                .filter { settings[strip: settings.strip(ofInput: $0)].enabled }
                .map { (input: $0, file: try makeFile("\(name) \(tr("input", "entrada")) \($0)", channels: 1)) }
            let drumFile = try makeFile("\(name) \(tr("input", "entrada")) \(drumInput)", channels: 1)
            mixer.drumRecording.skip()
            Self.installTap(on: unit, format: format, file: file, drums: mixer.drumRecording, drumFile: drumFile)
            Self.installTap(on: input, files: inputFiles)
            self.file = file
            self.inputFiles = inputFiles
            self.drumFile = drumFile
            drumHitsAtStart = drumHits
            recordingChecks = checks
            recordingSince = .now
        } catch {
            message = tr("Recording did not start: \(error.localizedDescription)", "La grabación no inició: \(error.localizedDescription)")
        }
    }

    /// Closes the audio files and saves each one to the Photos app as a video: the mix, then each input, then the drums. An audio file is removed only after its video is in Photos, so a failure does not lose the recording.
    private func stopRecording() {
        guard let started = recordingSince, let file else { return }
        unit?.removeTap(onBus: 0)
        engine.inputNode.removeTap(onBus: 0)
        let song = songs.first { settings.matches($0.settings) }?.name
        let (checks, clean) = checkLine(since: recordingChecks)
        let drums = drumHits > drumHitsAtStart ? drumInput : nil
        var recordings = [(file, RecordingVideo.Card(song: song, date: started, settings: settings, strips: strips, drums: drums, checks: checks, clean: clean))]
        for (input, inputFile) in inputFiles {
            recordings.append((inputFile, RecordingVideo.Card(song: song, date: started, settings: settings, rawInput: input, checks: checks, clean: clean)))
        }
        if let drumFile {
            if let drums {
                recordings.append((drumFile, RecordingVideo.Card(song: song, date: started, settings: settings, drums: drums, checks: checks, clean: clean)))
            } else {
                drumFile.close()
                try? FileManager.default.removeItem(at: drumFile.url)
            }
        }
        recordings.forEach { $0.0.close() }
        self.file = nil
        inputFiles = []
        drumFile = nil
        recordingSince = nil
        savingVideos += 1
        Task {
            defer { savingVideos -= 1 }
            do {
                for (file, card) in recordings {
                    try await RecordingVideo.save(audio: file.url, card: card)
                    try? FileManager.default.removeItem(at: file.url)
                }
            } catch {
                message = tr("A video was not saved to Photos. The audio recordings without a video are in the Files app, in the MobileLogicPro folder. \(error.localizedDescription)", "Un video no se guardó en Fotos. Las grabaciones de audio sin video están en la app Archivos, en la carpeta MobileLogicPro. \(error.localizedDescription)")
            }
        }
    }

    /// Writes the mix to `file`, and the drums that the mixer made since the last block to `drumFile`. nonisolated because the tap block runs on an audio thread, not on the main actor.
    private nonisolated static func installTap(on node: AVAudioNode, format: AVAudioFormat, file: AVAudioFile, drums: SampleQueue, drumFile: AVAudioFile) {
        guard let mono = AVAudioFormat(standardFormatWithSampleRate: format.sampleRate, channels: 1) else { return }
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            try? file.write(from: buffer)
            // Room for more than one block, so the file catches up after a late block.
            let capacity = 4 * buffer.frameLength
            guard let copy = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: capacity), let target = copy.floatChannelData else { return }
            copy.frameLength = AVAudioFrameCount(drums.read(into: target[0], count: Int(capacity)))
            try? drumFile.write(from: copy)
        }
    }

    /// Writes each input to its own mono file.
    private nonisolated static func installTap(on node: AVAudioNode, files: [(input: Int, file: AVAudioFile)]) {
        let format = node.outputFormat(forBus: 0)
        guard let mono = AVAudioFormat(standardFormatWithSampleRate: format.sampleRate, channels: 1) else { return }
        node.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            guard let source = buffer.floatChannelData else { return }
            for (input, file) in files {
                guard let copy = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: buffer.frameLength), let target = copy.floatChannelData else { continue }
                copy.frameLength = buffer.frameLength
                target[0].update(from: source[input - 1], count: Int(buffer.frameLength))
                try? file.write(from: copy)
            }
        }
    }
}
