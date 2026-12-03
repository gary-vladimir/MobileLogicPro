import DSP
import SwiftUI

struct ContentView: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                if let message = audio.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                SongBar(audio: audio)
                StripCard(strip: $audio.settings.first, tempo: $audio.settings.tempo, input: audio.settings.swapped ? 2 : 1, tint: .orange, channel: audio.mixer?.first)
                Button { audio.settings.swapped.toggle() } label: {
                    Text("\(Image(systemName: "arrow.up.arrow.down")) Swap inputs")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }
                StripCard(strip: $audio.settings.second, tempo: $audio.settings.tempo, input: audio.settings.swapped ? 1 : 2, tint: .teal, channel: audio.mixer?.second)
                KeyTempoCard(audio: audio)
                OutputCard(audio: audio)
                ResetButton(audio: audio)
            }
            .padding()
        }
        .background(Color.black)
        .alert("Unknown audio device", isPresented: Binding(get: { audio.unconfirmedDevices != nil }, set: { _ in audio.unconfirmedDevices = nil }), presenting: audio.unconfirmedDevices) { devices in
            Button("Use this device") { audio.confirm(devices: devices) }
            Button("Cancel", role: .cancel) {}
        } message: { devices in
            Text("The app found \(devices), not the Behringer UMC202HD. Turn the speaker down before you continue.")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("MobileLogicPro").font(.title2.bold())
                Text(audio.route).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                if audio.running { audio.stop() } else { audio.start() }
            } label: {
                Image(systemName: "power")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(audio.running ? Color.green : Color.white.opacity(0.15), in: Circle())
            }
            .accessibilityLabel(audio.running ? "Stop audio" : "Start audio")
        }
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
            .font(.subheadline.bold())
            .foregroundStyle(selected ? .black : .white)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(selected ? Color.green : Color.white.opacity(0.12), in: Capsule())
    }
}

/// One channel strip: the input number, a menu for the instrument, a level meter, a mute button, and the presets and effects of the instrument.
private struct StripCard: View {
    @Binding var strip: Settings.Strip
    @Binding var tempo: Float
    let input: Int
    let tint: Color
    /// nil while audio is stopped.
    let channel: ChannelStrip?

    var body: some View {
        let instrument = strip.kind
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Menu {
                    Picker("Instrument", selection: Binding { strip.kind } set: { strip.select($0) }) {
                        ForEach(Instrument.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Input \(input)").font(.caption).foregroundStyle(.secondary)
                        Text("\(instrument.name) \(Image(systemName: "chevron.down"))").font(.headline).foregroundStyle(tint)
                    }
                    .fixedSize()
                }
                Meter(level: { channel?.level ?? 0 }, tint: tint)
                // The style is inside the label, so the full shape reacts to a tap, not only the text.
                Button { strip.muted.toggle() } label: {
                    Text(strip.muted ? "Muted" : "Mute")
                        .font(.caption.bold())
                        .foregroundStyle(strip.muted ? .black : .white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(strip.muted ? Color.red : Color.white.opacity(0.15), in: Capsule())
                }
            }
            Picker("Preset", selection: Binding { strip.preset } set: { strip.select(preset: $0) }) {
                ForEach(instrument.presets.indices, id: \.self) { Text(instrument.presets[$0].name).tag($0) }
            }
            .pickerStyle(.segmented)
            SliderRow(title: "Level", label: decibelLabel(strip.gain), value: $strip.gain, range: 0...2)
            SliderRow(title: "Reverb", label: "\(Int(strip.reverb * 100)) %", value: $strip.reverb, range: 0...1)
            Divider()
            if instrument.hasPitch {
                PitchControls(strip: $strip, corrector: channel?.corrector)
                Divider()
            }
            if instrument.hasDrive { EffectRow(title: "Drive", effect: $strip.drive) }
            EffectRow(title: "Chorus", effect: $strip.chorus)
            if instrument.hasTremolo { EffectRow(title: "Tremolo", effect: $strip.tremolo) }
            DelayControls(title: instrument == .voice ? "Echo" : "Delay", strip: $strip, tempo: $tempo)
        }
        .padding()
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .tint(tint)
    }
}

/// Peak meter from -60 dB to 0 dB. It turns red above -3 dB.
private struct Meter: View {
    let level: () -> Float
    let tint: Color

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
            let decibels = 20 * log10(max(level(), 0.001))
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(decibels > -3 ? Color.red : tint)
                        .frame(width: geometry.size.width * CGFloat(min(max((decibels + 60) / 60, 0), 1)))
                }
            }
        }
        .frame(height: 8)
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
                Text(label).monospacedDigit().foregroundStyle(.secondary)
            }
            .font(.subheadline)
            Slider(value: $value, in: range)
        }
    }
}

private func decibelLabel(_ gain: Float) -> String {
    gain > 0.001 ? String(format: "%+.1f dB", 20 * log10(gain)) : "Off"
}

/// One effect: a button that turns it on or off, and a slider for its amount.
private struct EffectRow: View {
    let title: String
    @Binding var effect: Settings.Effect

    var body: some View {
        HStack(spacing: 12) {
            Button { effect.on.toggle() } label: {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(effect.on ? .black : .white)
                    .frame(width: 84, height: 36)
                    .background(effect.on ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.white.opacity(0.12)), in: RoundedRectangle(cornerRadius: 8))
            }
            Slider(value: $effect.amount, in: 0...1)
                .disabled(!effect.on)
                .opacity(effect.on ? 1 : 0.4)
        }
    }
}

/// The delay effect with its preset menu.
private struct DelayControls: View {
    let title: String
    @Binding var strip: Settings.Strip
    @Binding var tempo: Float

    var body: some View {
        EffectRow(title: title, effect: $strip.delay)
        if strip.delay.on {
            HStack {
                Text("\(title) preset").font(.subheadline)
                Spacer()
                Picker("\(title) preset", selection: preset) {
                    ForEach(DelayPreset.all.indices, id: \.self) { Text(DelayPreset.all[$0].name).tag($0) }
                }
                .pickerStyle(.menu)
            }
        }
    }

    /// A new preset also sets its recommended level. A preset made for one song also sets the tempo of the song.
    private var preset: Binding<Int> {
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
        VStack(alignment: .leading, spacing: 12) {
            Text("Key and tempo").font(.headline).foregroundStyle(.purple)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { key in
                    Button { audio.settings.key = key } label: {
                        Text(Tuning.noteNames[key])
                            .font(.subheadline.bold())
                            .foregroundStyle(audio.settings.key == key ? .black : .white)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(audio.settings.key == key ? Color.purple : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            Picker("Scale", selection: $audio.settings.scale) {
                ForEach(Scale.allCases, id: \.rawValue) { Text($0.name).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            HStack(spacing: 12) {
                Stepper(value: $audio.settings.tempo, in: 40...240, step: 1) {
                    Text("\(Int(audio.settings.tempo)) BPM").font(.subheadline).monospacedDigit()
                }
                Button { audio.tapTempo() } label: {
                    Text("Tap")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 44)
                        .background(Color.purple.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding()
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
    }
}

/// Pitch correction and harmony of one voice.
private struct PitchControls: View {
    @Binding var strip: Settings.Strip
    let corrector: PitchCorrector?

    var body: some View {
        Toggle("Pitch correction", isOn: $strip.pitchCorrection)
            .font(.subheadline)
        if strip.pitchCorrection {
            SliderRow(title: "Retune speed", label: "\(Int(strip.retuneTime * 1000)) ms", value: $strip.retuneTime, range: 0...0.2)
        }
        HStack {
            Text("Harmony").font(.subheadline)
            Picker("Harmony", selection: $strip.harmonySteps) {
                Text("Off").tag(0)
                Text("3rd up").tag(2)
                Text("3rd down").tag(-2)
                Text("5th up").tag(4)
            }
            .pickerStyle(.segmented)
        }
        if strip.harmonySteps != 0 {
            SliderRow(title: "Harmony level", label: "\(Int(strip.harmonyLevel * 100)) %", value: $strip.harmonyLevel, range: 0...1)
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
                Text(note > 0 ? Tuning.name(note: target) : "--")
                    .font(.title3.bold().monospaced())
                    .frame(width: 52, alignment: .leading)
                GeometryReader { geometry in
                    ZStack {
                        Capsule().fill(Color.white.opacity(0.12)).frame(height: 4)
                        Rectangle().fill(Color.white.opacity(0.4)).frame(width: 2, height: 16)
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
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .trailing)
            }
        }
    }
}

private struct OutputCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Output").font(.headline).foregroundStyle(.blue)
                Spacer()
                TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
                    Text("LIMIT")
                        .font(.caption.bold())
                        .foregroundStyle((audio.mixer?.limiterGain ?? 1) < 0.98 ? Color.red : Color.white.opacity(0.2))
                }
            }
            SliderRow(title: "Volume", label: decibelLabel(audio.settings.master), value: $audio.settings.master, range: 0...1)
            Picker("Output mode", selection: $audio.settings.stereo) {
                Text("Mono").tag(false)
                Text("Stereo").tag(true)
            }
            .pickerStyle(.segmented)
            Button {
                audio.toggleRecording()
            } label: {
                HStack {
                    Image(systemName: audio.recordingSince == nil ? "record.circle" : "stop.circle.fill")
                    if let since = audio.recordingSince {
                        Text(since, style: .timer).monospacedDigit()
                    } else {
                        Text(audio.savingVideos > 0 ? "Saving to Photos" : "Record")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(audio.recordingSince == nil ? Color.white.opacity(0.15) : Color.red, in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled(!audio.running || audio.savingVideos > 0)
            .opacity(audio.running && audio.savingVideos == 0 ? 1 : 0.4)
        }
        .padding()
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .tint(.blue)
    }
}

/// Sets every setting to its value in a new installation, after a confirmation. The songs stay.
private struct ResetButton: View {
    @Bindable var audio: AudioEngine
    @State private var asking = false

    var body: some View {
        Button { asking = true } label: {
            Text("\(Image(systemName: "arrow.counterclockwise")) Reset all settings")
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(Color.white.opacity(0.12), in: Capsule())
        }
        .alert("Reset all settings?", isPresented: $asking) {
            Button("Reset", role: .destructive) { audio.settings = Settings() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every setting returns to its value in a new installation. The songs stay.")
        }
    }
}
