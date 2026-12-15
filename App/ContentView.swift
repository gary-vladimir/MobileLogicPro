import DSP
import SwiftUI

/// Colors of the screen. The accent colors are system colors: orange, teal, purple and yellow for the channel strips, green for audio that runs, red for recording and overload.
private enum Theme {
    static let ground = Color(red: 0.04, green: 0.04, blue: 0.047)
    static let bar = Color(red: 0.067, green: 0.067, blue: 0.078)
    static let card = Color(red: 0.082, green: 0.082, blue: 0.094)
    static let line = Color.white.opacity(0.08)
    static let fill = Color.white.opacity(0.10)
    static let secondary = Color(red: 0.63, green: 0.63, blue: 0.66)
    /// One color for each channel strip, in their order on the screen.
    static let tints: [Color] = [.orange, .teal, .purple, .yellow]
}

private extension View {
    func card() -> some View {
        padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.line))
    }
}

/// The scroll area holds the songs, the loop, one channel strip for each input of the interface and the song settings. The power button stays at the top, and Record, Volume and the limiter light stay at the bottom, so they are in reach at every scroll position.
struct ContentView: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let message = audio.message {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                }
                SongBar(audio: audio)
                LoopCard(audio: audio)
                ForEach(0..<audio.strips, id: \.self) { index in
                    StripCard(strip: $audio.settings[strip: index], tempo: $audio.settings.tempo, input: audio.settings.input(ofStrip: index), tint: Theme.tints[index], channel: audio.mixer?.strips[index])
                    // The swap exchanges input 1 and input 2, so its button is between their channel strips.
                    if index == 0 {
                        Button { audio.settings.swapped.toggle() } label: {
                            Text("\(Image(systemName: "arrow.up.arrow.down")) Swap inputs")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .frame(height: 40)
                                .background(Theme.fill, in: Capsule())
                        }
                    }
                }
                DrumsCard(audio: audio)
                KeyTempoCard(audio: audio)
                OutputCard(audio: audio)
                PedalCard(audio: audio)
                ResetButton(audio: audio)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Theme.ground)
        .safeAreaInset(edge: .top, spacing: 0) { TopBar(audio: audio) }
        .safeAreaInset(edge: .bottom, spacing: 0) { TransportBar(audio: audio) }
        .alert("Unknown audio device", isPresented: Binding(get: { audio.unconfirmedDevices != nil }, set: { _ in audio.unconfirmedDevices = nil }), presenting: audio.unconfirmedDevices) { devices in
            Button("Use this device") { audio.confirm(devices: devices) }
            Button("Cancel", role: .cancel) {}
        } message: { devices in
            Text("The app found \(devices), not a Behringer UMC202HD or UMC404HD. Turn the speaker down before you continue.")
        }
    }
}

/// The name of the app, the state of the audio, the devices in use and the power button.
private struct TopBar: View {
    let audio: AudioEngine

    var body: some View {
        HStack(spacing: 12) {
            Glyph()
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("MobileLogicPro").font(.system(size: 19, weight: .bold))
                    HStack(spacing: 5) {
                        Circle().frame(width: 7, height: 7)
                        Text(audio.running ? "LIVE" : "OFF").font(.caption2.bold())
                    }
                    .foregroundStyle(audio.running ? Color.green : Theme.secondary)
                }
                // The load changes all the time, so the text reads it two times per second.
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text(audio.running ? "\(audio.route), load \(Int((audio.load * 100).rounded())) %" : "Press the power button to start")
                        .font(.caption)
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(2, reservesSpace: true)
                }
            }
            Spacer(minLength: 0)
            Button {
                if audio.running { audio.stop() } else { audio.start() }
            } label: {
                Image(systemName: "power")
                    .font(.title3.bold())
                    .foregroundStyle(audio.running ? .black : .white)
                    .frame(width: 48, height: 48)
                    .background(audio.running ? Color.green : Color.white.opacity(0.15), in: Circle())
            }
            .accessibilityLabel(audio.running ? "Stop audio" : "Start audio")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.bar)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }
}

/// The five bars of the app icon.
private struct Glyph: View {
    private static let heights: [CGFloat] = [0.4, 0.74, 1, 0.63, 0.34]

    var body: some View {
        LinearGradient(colors: [.orange, .teal], startPoint: .leading, endPoint: .trailing)
            .mask {
                HStack(spacing: 3) {
                    ForEach(Self.heights, id: \.self) { Capsule().frame(width: 4, height: 30 * $0) }
                }
            }
            .frame(width: 32, height: 30)
            .accessibilityHidden(true)
    }
}

/// Record, Volume and the limiter light.
private struct TransportBar: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        let recording = audio.recordingSince != nil
        let saving = audio.savingVideos > 0
        HStack(spacing: 12) {
            Button { audio.toggleRecording() } label: {
                HStack(spacing: 8) {
                    if let since = audio.recordingSince {
                        RoundedRectangle(cornerRadius: 3).frame(width: 14, height: 14)
                        Text(since, style: .timer).monospacedDigit()
                    } else if saving {
                        ProgressView().tint(.white)
                        Text("Saving")
                    } else {
                        Circle().fill(.red).frame(width: 14, height: 14)
                        Text("Record")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 118, height: 48)
                .background(recording ? Color.red : Color.white.opacity(0.15), in: Capsule())
            }
            .disabled(!audio.running || saving)
            .opacity(audio.running && !saving ? 1 : 0.4)
            .accessibilityLabel(recording ? "Stop recording" : saving ? "Saving to Photos" : "Record")
            VStack(spacing: 0) {
                HStack {
                    Text("Volume")
                    Spacer()
                    Text(decibelLabel(audio.settings.master)).monospacedDigit()
                }
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                Slider(value: $audio.settings.master, in: 0...1)
                    .tint(.white)
                    .accessibilityLabel("Volume")
            }
            // The light is red while the limiter lowers the gain.
            TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
                let limiting = (audio.mixer?.limiterGain ?? 1) < 0.98
                Text("LIMIT")
                    .font(.caption2.bold())
                    .foregroundStyle(limiting ? .white : Theme.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(limiting ? Color.red : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(limiting ? Color.red : Color.white.opacity(0.25)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(Theme.bar)
        .overlay(alignment: .top) { Theme.line.frame(height: 1) }
    }
}

/// One button for each song. A tap applies the song. A long press opens a menu to save the current settings to the song or to delete it.
private struct SongBar: View {
    @Bindable var audio: AudioEngine
    @State private var naming = false
    @State private var name = ""

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(audio.songs) { song in
                    Button { audio.select(song) } label: {
                        chip(Text(song.name), selected: song.settings.matches(audio.settings))
                    }
                    .contextMenu {
                        Button("Save current settings to this song") { audio.update(song) }
                        Button("Delete", role: .destructive) { audio.delete(song) }
                    }
                }
                Button {
                    name = ""
                    naming = true
                } label: {
                    chip(Text("\(Image(systemName: "plus")) Song"), selected: false)
                }
            }
        }
        .alert("New song", isPresented: $naming) {
            TextField("Name", text: $name)
            Button("Save") { audio.addSong(name: name) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Saves the current settings under this name.")
        }
    }

    /// The chip of a song is green while the current settings are the settings of the song.
    private func chip(_ label: Text, selected: Bool) -> some View {
        label
            .font(.subheadline.weight(selected ? .bold : .semibold))
            .foregroundStyle(selected ? .black : .white)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(selected ? Color.green : Theme.fill, in: Capsule())
    }
}

/// The loop: its state, its position, one button for each of the four pedal buttons, its level and the inputs that it records.
private struct LoopCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
                let looper = audio.mixer?.looper
                let state = looper?.state ?? .empty
                let length = looper?.length ?? 0
                let position = looper?.position ?? 0
                let layers = looper?.layers ?? 0
                let active = looper?.active ?? 0
                let recording = state == .recording || state == .overdubbing || state == .armed
                let color: Color = recording ? .red : state == .playing ? .green : Theme.secondary
                let rate = Double(looper?.sampleRate ?? 48000)
                HStack {
                    Text("Loop").font(.headline)
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .foregroundStyle(audio.pedal.connected ? Color.green : Theme.secondary.opacity(0.4))
                        .accessibilityLabel(audio.pedal.connected ? "Pedal connected" : "Pedal not connected")
                    Spacer()
                    Text(status(state, seconds: Double(position) / rate, length: Double(length) / rate, layers: active))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(color)
                }
                // During the first recording the bar shows the used part of the loop memory. After that it shows the position in the loop.
                GeometryReader { geometry in
                    let total = state == .recording ? looper?.capacity ?? 0 : length
                    Capsule().fill(Color.white.opacity(0.1))
                    Capsule().fill(color).frame(width: total > 0 ? geometry.size.width * CGFloat(position) / CGFloat(total) : 0)
                }
                .frame(height: 6)
                .accessibilityHidden(true)
                // What the looper did with the presses of the first recording.
                if let note = snapNote(state, start: Double(looper?.startMove ?? 0) / rate, end: Double(looper?.endMove ?? 0) / rate) {
                    Text(note).font(.caption).foregroundStyle(Theme.secondary)
                }
                HStack(spacing: 8) {
                    button(.loop, state == .empty ? "Record" : state == .armed ? "Record now" : state == .playing ? "Overdub" : "Play",
                           color: recording ? .red : nil, enabled: state != .playing || looper?.canOverdub == true)
                    button(.stop, state == .stopped ? "Play" : state == .armed ? "Cancel" : "Stop", color: nil, enabled: state != .empty)
                    button(.undo, active < layers ? "Redo" : "Undo", color: nil, enabled: recording || layers > 1)
                    button(.clear, "Clear", color: nil, enabled: state != .empty)
                }
            }
            SliderRow(title: "Loop level", label: decibelLabel(audio.settings.loopLevel), value: $audio.settings.loopLevel, range: 0...1)
                .tint(.white)
            Chip(title: "Snap to notes", on: $audio.settings.loopSnap).tint(.white)
            SectionLabel("Inputs in the loop")
            // Two switches in a row, so four inputs give two rows.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                ForEach((0..<audio.strips).filter { audio.settings[strip: $0].enabled }, id: \.self) { index in
                    Chip(title: audio.settings[strip: index].kind.name, on: $audio.settings[strip: index].looped).tint(Theme.tints[index])
                }
            }
        }
        .card()
    }

    private func status(_ state: Looper.State, seconds: Double, length: Double, layers: Int) -> String {
        switch state {
        case .empty: "Empty"
        case .recording: String(format: "Recording %.1f s", seconds)
        case .playing: String(format: "Playing %.1f / %.1f s, layers: %d", seconds, length, layers)
        case .overdubbing: String(format: "Overdub %.1f / %.1f s, layers: %d", seconds, length, layers)
        case .stopped: String(format: "Stopped %.1f s, layers: %d", length, layers)
        case .armed: "Waiting for the first note"
        }
    }

    /// One line about the start and the end of the loop, in seconds from the presses. nil when the loop starts and ends at the presses.
    private func snapNote(_ state: Looper.State, start: Double, end: Double) -> String? {
        guard state != .empty, state != .armed else { return nil }
        var parts: [String] = []
        if start > 0.005 {
            parts.append("Start at the first note")
        } else if start < -0.005 {
            parts.append(String(format: "Start %.0f ms before the press", -start * 1000))
        }
        if state != .recording, abs(end) > 0.005 {
            parts.append(String(format: "End %.0f ms %@ the press", abs(end) * 1000, end < 0 ? "before" : "after"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: ". ") + "."
    }

    /// The number above the name is the number of the pedal button that does the same.
    private func button(_ button: Looper.Button, _ title: String, color: Color?, enabled: Bool) -> some View {
        let enabled = enabled && audio.running
        return Button { audio.press(button) } label: {
            VStack(spacing: 2) {
                Text("\(button.rawValue + 1)").font(.caption2.bold()).opacity(0.6)
                Text(title).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(color ?? Theme.fill, in: RoundedRectangle(cornerRadius: 12))
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
        .accessibilityLabel("Loop: \(title)")
    }
}

/// One channel strip: the input number, a menu for the instrument, an off button, a mute button, a level meter, and the presets and effects of the instrument. An input that is off shows only the first row.
private struct StripCard: View {
    @Binding var strip: Settings.Strip
    @Binding var tempo: Float
    let input: Int
    let tint: Color
    /// nil while audio is stopped.
    let channel: ChannelStrip?

    var body: some View {
        let instrument = strip.kind
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("\(input)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 36, height: 36)
                    .background(tint, in: Circle())
                    .accessibilityHidden(true)
                Menu {
                    Picker("Instrument", selection: Binding { strip.kind } set: { strip.select($0) }) {
                        ForEach(Instrument.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        SectionLabel("Input \(input)")
                        Text("\(instrument.name) \(Image(systemName: "chevron.down"))").font(.headline).foregroundStyle(tint)
                    }
                    .fixedSize()
                }
                Spacer(minLength: 0)
                capsule(strip.enabled ? "Off" : "Turn on", color: strip.enabled ? nil : tint) { strip.enabled.toggle() }
                    .accessibilityLabel(strip.enabled ? "Turn off input \(input)" : "Turn on input \(input)")
                if strip.enabled {
                    capsule(strip.muted ? "Muted" : "Mute", color: strip.muted ? .red : nil) { strip.muted.toggle() }
                }
            }
            if strip.enabled { controls }
        }
        .card()
        .tint(tint)
    }

    @ViewBuilder private var controls: some View {
        let instrument = strip.kind
        Meter(level: { channel?.level ?? 0 })
        if instrument.presets.count > 1 {
            Picker("Preset", selection: Binding { strip.preset } set: { strip.select(preset: $0) }) {
                ForEach(instrument.presets.indices, id: \.self) { Text(instrument.presets[$0].name).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        SliderRow(title: "Level", label: decibelLabel(strip.gain), value: $strip.gain, range: 0...2)
        SliderRow(title: "Reverb", label: percentLabel(strip.reverb), value: $strip.reverb, range: 0...1)
        if instrument.hasBody {
            SectionLabel("Microphone sound")
            Chip(title: "Body", on: $strip.body.on)
            if strip.body.on {
                SliderRow(title: "Body", label: percentLabel(strip.body.amount), value: $strip.body.amount, range: 0...1)
            }
        }
        if instrument.hasPitch { PitchControls(strip: $strip, corrector: channel?.corrector) }
        if instrument.hasEffects { EffectControls(strip: $strip, tempo: $tempo) }
    }

    /// The style is inside the label, so the full shape reacts to a tap, not only the text.
    private func capsule(_ title: String, color: Color?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(color == nil ? .white : .black)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(color ?? Theme.fill, in: Capsule())
        }
    }
}

/// Small heading in capitals for a group of controls.
private struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .kerning(0.8)
            .foregroundStyle(Theme.secondary)
    }
}

/// Peak meter with 32 segments from -60 dB to 0 dB. The segments are green, yellow above -12 dB and red above -3 dB.
private struct Meter: View {
    private static let count = 32

    let level: () -> Float

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
            let decibels = 20 * log10(max(level(), 0.001))
            let lit = Int((min(max((decibels + 60) / 60, 0), 1) * Float(Self.count)).rounded())
            Canvas { context, size in
                let gap: CGFloat = 2
                let width = (size.width - gap * CGFloat(Self.count - 1)) / CGFloat(Self.count)
                for index in 0..<Self.count {
                    let top = -60 + 60 * Float(index + 1) / Float(Self.count)
                    let color: Color = top > -3 ? .red : top > -12 ? .yellow : .green
                    let segment = CGRect(x: CGFloat(index) * (width + gap), y: 0, width: width, height: size.height)
                    context.fill(Path(roundedRect: segment, cornerRadius: 1.5), with: .color(index < lit ? color : Color.white.opacity(0.1)))
                }
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}

private struct SliderRow: View {
    let title: String
    let label: String
    @Binding var value: Float
    let range: ClosedRange<Float>

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(label).monospacedDigit().foregroundStyle(Theme.secondary)
            }
            .font(.subheadline)
            Slider(value: $value, in: range).accessibilityLabel(title)
        }
    }
}

private func decibelLabel(_ gain: Float) -> String {
    gain > 0.001 ? String(format: "%+.1f dB", 20 * log10(gain)) : "Off"
}

private func percentLabel(_ value: Float) -> String { "\(Int((value * 100).rounded())) %" }

/// Switch with the name of an effect. It has the color of the channel strip while the effect is on.
private struct Chip: View {
    let title: String
    @Binding var on: Bool

    var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { on.toggle() }
        } label: {
            Text(title)
                .font(.subheadline.weight(on ? .bold : .semibold))
                .foregroundStyle(on ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.fill), in: RoundedRectangle(cornerRadius: 12))
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Pitch correction and harmony of one voice: one switch for each, and the controls of each one that is on.
private struct PitchControls: View {
    @Binding var strip: Settings.Strip
    let corrector: PitchCorrector?

    var body: some View {
        SectionLabel("Pitch")
        HStack(spacing: 8) {
            Chip(title: "Correction", on: $strip.pitchCorrection)
            Chip(title: "Harmony", on: Binding { strip.harmonySteps != 0 } set: { _ in strip.toggleHarmony() })
        }
        if strip.pitchCorrection {
            SliderRow(title: "Retune speed", label: "\(Int(strip.retuneTime * 1000)) ms", value: $strip.retuneTime, range: 0...0.2)
        }
        if strip.harmonySteps != 0 {
            Picker("Harmony", selection: Binding { strip.harmonySteps } set: {
                strip.harmonySteps = $0
                strip.harmonyInterval = $0
            }) {
                Text("3rd up").tag(2)
                Text("3rd down").tag(-2)
                Text("5th up").tag(4)
            }
            .pickerStyle(.segmented)
            SliderRow(title: "Harmony level", label: percentLabel(strip.harmonyLevel), value: $strip.harmonyLevel, range: 0...1)
        }
        if strip.pitchCorrection || strip.harmonySteps != 0 { PitchReadout(corrector: corrector) }
    }
}

/// Shows the target note and how far the sung note is from it, from -100 to +100 cents.
private struct PitchReadout: View {
    let corrector: PitchCorrector?

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
            let note = corrector?.note ?? 0
            let target = corrector?.target ?? 0
            let cents = note > 0 ? (note - Float(target)) * 100 : 0
            let inTune = note > 0 && abs(cents) < 10
            HStack(spacing: 12) {
                Text(note > 0 ? Tuning.name(note: target, key: corrector?.key ?? 0, scale: corrector?.scale ?? .major) : "--")
                    .font(.title3.bold().monospaced())
                    .frame(width: 52, alignment: .leading)
                GeometryReader { geometry in
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.14)).frame(height: 4)
                        Rectangle().fill(Color.white.opacity(0.45)).frame(width: 2, height: 16)
                        Circle()
                            .fill(inTune ? Color.green : Color.orange)
                            .frame(width: 14, height: 14)
                            .offset(x: CGFloat(min(max(cents, -100), 100)) / 100 * (geometry.size.width / 2 - 7))
                            .opacity(note > 0 ? 1 : 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(height: 20)
                Text(note > 0 ? String(format: "%+.0f", cents) : "")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.secondary)
                    .frame(width: 40, alignment: .trailing)
            }
        }
    }
}

/// The effects of the instrument: one switch for each effect, and one amount slider for each effect that is on.
private struct EffectControls: View {
    @Binding var strip: Settings.Strip
    @Binding var tempo: Float

    var body: some View {
        let instrument = strip.kind
        let delayTitle = instrument == .voice ? "Echo" : "Delay"
        SectionLabel("Effects")
        HStack(spacing: 8) {
            if instrument.hasDrive { Chip(title: "Drive", on: $strip.drive.on) }
            Chip(title: "Chorus", on: $strip.chorus.on)
            if instrument.hasTremolo { Chip(title: "Tremolo", on: $strip.tremolo.on) }
            Chip(title: delayTitle, on: $strip.delay.on)
        }
        if instrument.hasDrive, strip.drive.on { amount("Drive", $strip.drive.amount) }
        if strip.chorus.on { amount("Chorus", $strip.chorus.amount) }
        if instrument.hasTremolo, strip.tremolo.on { amount("Tremolo", $strip.tremolo.amount) }
        if strip.delay.on {
            amount(delayTitle, $strip.delay.amount)
            HStack {
                Text("\(delayTitle) preset").font(.subheadline)
                Spacer()
                Picker("\(delayTitle) preset", selection: delayPreset) {
                    ForEach(DelayPreset.all.indices, id: \.self) { Text(DelayPreset.all[$0].name).tag($0) }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private func amount(_ title: String, _ value: Binding<Float>) -> some View {
        SliderRow(title: title, label: percentLabel(value.wrappedValue), value: value, range: 0...1)
    }

    /// A new preset also sets its recommended level. A preset made for one song also sets the tempo of the song.
    private var delayPreset: Binding<Int> {
        Binding { strip.delayPreset } set: { index in
            let preset = DelayPreset.all[index]
            strip.delayPreset = index
            strip.delay.amount = preset.mix
            if let songTempo = preset.tempo { tempo = songTempo }
        }
    }
}

/// Key, scale and tempo of the song. Pitch correction and harmony of every voice use the key and the scale. The delay presets that are set in beats use the tempo.
private struct KeyTempoCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        let scale = audio.settings.selectedScale
        VStack(alignment: .leading, spacing: 14) {
            Text("Key and tempo").font(.headline)
            SectionLabel("Key")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { key in
                    let selected = audio.settings.key == key
                    Button { audio.settings.key = key } label: {
                        Text(Tuning.noteNames(key: key, scale: scale)[key])
                            .font(.subheadline.bold())
                            .foregroundStyle(selected ? .black : .white)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(selected ? Color.white : Theme.fill, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            HStack {
                Text("Scale").font(.subheadline)
                Spacer()
                Picker("Scale", selection: preset) {
                    ForEach(Scale.presets.indices, id: \.self) { Text(Scale.presets[$0].name).tag($0) }
                    if audio.settings.notes != 0 { Text("Custom").tag(-1) }
                }
                .pickerStyle(.menu)
                .fixedSize()
            }
            SectionLabel("Notes of the scale")
            NoteKeyboard(names: audio.settings.noteNames, key: audio.settings.key, scale: $audio.settings.selectedScale)
            HStack(spacing: 10) {
                Text("\(Int(audio.settings.tempo))").font(.system(size: 34, weight: .bold)).monospacedDigit()
                Text("BPM").font(.footnote).foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
                Stepper("Tempo", value: $audio.settings.tempo, in: 40...240, step: 1).labelsHidden()
                Button { audio.tapTempo() } label: {
                    Text("Tap")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(width: 72, height: 44)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .card()
    }

    /// Index in `Scale.presets`, or -1 for a custom scale.
    private var preset: Binding<Int> {
        Binding { audio.settings.notes != 0 ? -1 : audio.settings.scale } set: { index in
            if index >= 0 { audio.settings.selectedScale = Scale.presets[index].scale }
        }
    }
}

/// One octave of piano keys from C to B. A key is green while its note is in the scale, and the key of the song has a white border. A press adds the note to the scale or removes it from the scale.
private struct NoteKeyboard: View {
    /// For each note from C: its white key, or for a black key the white key on its left.
    private static let whiteKey = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
    private static let blackKeys: Set = [1, 3, 6, 8, 10]

    let names: [String]
    let key: Int
    @Binding var scale: Scale

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = 6
            let width = (geometry.size.width - 6 * gap) / 7
            ForEach(0..<12, id: \.self) { note in
                let black = Self.blackKeys.contains(note)
                let interval = (note - key + 12) % 12
                let on = scale.contains(interval: interval)
                Button { scale = scale.toggling(interval: interval) } label: {
                    Text(names[note])
                        .font(.subheadline.bold())
                        .foregroundStyle(on ? .black : .white)
                        .frame(width: width, height: 40)
                        .background(on ? Color.green : Theme.fill, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white, lineWidth: interval == 0 ? 3 : 0))
                }
                .position(x: CGFloat(Self.whiteKey[note]) * (width + gap) + (black ? width + gap / 2 : width / 2), y: black ? 20 : 66)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(height: 86)
    }
}

/// The drums that a MIDI drum pad plays.
private struct DrumsCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        let devices = audio.drumPad.devices
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 1) {
                SectionLabel("MIDI drum pad")
                Text("Drums").font(.headline)
            }
            Text(devices.isEmpty ? "Connect a drum pad with USB MIDI." : devices.joined(separator: ", "))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
            SliderRow(title: "Level", label: decibelLabel(audio.settings.drumLevel), value: $audio.settings.drumLevel, range: 0...2)
            SliderRow(title: "Reverb", label: percentLabel(audio.settings.drumReverb), value: $audio.settings.drumReverb, range: 0...1)
        }
        .card()
    }
}

private struct OutputCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Output").font(.headline)
            Picker("Output mode", selection: $audio.settings.stereo) {
                Text("Mono").tag(false)
                Text("Stereo").tag(true)
            }
            .pickerStyle(.segmented)
        }
        .card()
    }
}

/// The hold actions of pedal button 3 and button 4. A menu lists the controls of each channel strip that is on.
private struct PedalCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Pedal").font(.headline)
                Spacer()
                Text(audio.pedal.connected ? "Connected" : "Not connected")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(audio.pedal.connected ? Color.green : Theme.secondary)
            }
            row(.undo)
            row(.clear)
            Text("Hold a button for 2 seconds to switch its control on or off. A press shorter than 0.5 seconds does Undo or Clear.")
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
        .card()
    }

    private func row(_ button: Looper.Button) -> some View {
        let settings = audio.settings
        let hold = settings[hold: button]
        let problem = settings.problem(with: hold, strips: audio.strips)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Hold button \(button.rawValue + 1)").font(.subheadline)
                Spacer()
                Menu {
                    option(Settings.Hold(), "Nothing", for: button)
                    ForEach((0..<audio.strips).filter { settings[strip: $0].enabled }, id: \.self) { index in
                        let strip = settings[strip: index]
                        Section("Input \(settings.input(ofStrip: index)): \(strip.kind.name)") {
                            ForEach(strip.controls, id: \.self) { control in
                                option(Settings.Hold(strip: index, control: control), strip.name(of: control), for: button)
                            }
                        }
                    }
                } label: {
                    Text("\(label(hold)) \(Image(systemName: "chevron.up.chevron.down"))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(problem != nil ? .red : hold.control == .nothing ? Theme.secondary : Theme.tints[hold.strip])
                }
            }
            if let problem {
                Text("\(problem) The hold does nothing.").font(.caption).foregroundStyle(.red)
            }
        }
    }

    private func label(_ hold: Settings.Hold) -> String {
        guard hold.control != .nothing else { return "Nothing" }
        return "\(audio.settings[strip: hold.strip].name(of: hold.control)), input \(audio.settings.input(ofStrip: hold.strip))"
    }

    private func option(_ hold: Settings.Hold, _ title: String, for button: Looper.Button) -> some View {
        Button { audio.settings[hold: button] = hold } label: {
            if audio.settings[hold: button] == hold { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
    }
}

/// Sets every setting to its value in a new installation, after a confirmation. The songs stay.
private struct ResetButton: View {
    @Bindable var audio: AudioEngine
    @State private var asking = false

    var body: some View {
        Button { asking = true } label: {
            Text("\(Image(systemName: "arrow.counterclockwise")) Reset all settings")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .padding(.horizontal, 16)
                .frame(height: 44)
        }
        .alert("Reset all settings?", isPresented: $asking) {
            Button("Reset", role: .destructive) { audio.settings = Settings() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every setting returns to its value in a new installation. The songs stay.")
        }
    }
}
