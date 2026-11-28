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
                Card(title: "Voice", tint: .orange, muted: $audio.settings.voice.muted, level: { audio.mixer?.voice.level ?? 0 }) {
                    StripControls(strip: $audio.settings.voice, presets: Preset.voice)
                    Divider()
                    PitchControls(audio: audio)
                }
                Card(title: "Guitar", tint: .teal, muted: $audio.settings.guitar.muted, level: { audio.mixer?.guitar.level ?? 0 }) {
                    StripControls(strip: $audio.settings.guitar, presets: Preset.guitar)
                }
                OutputCard(audio: audio)
            }
            .padding()
        }
        .background(Color.black)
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

/// Rounded panel with a title, a level meter and a mute button.
private struct Card<Content: View>: View {
    let title: String
    let tint: Color
    @Binding var muted: Bool
    let level: () -> Float
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(title).font(.headline).foregroundStyle(tint)
                Meter(level: level, tint: tint)
                Button(muted ? "Muted" : "Mute") { muted.toggle() }
                    .font(.caption.bold())
                    .foregroundStyle(muted ? .black : .white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(muted ? Color.red : Color.white.opacity(0.15), in: Capsule())
            }
            content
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

private struct StripControls: View {
    @Binding var strip: Settings.Strip
    let presets: [Preset]

    var body: some View {
        Picker("Preset", selection: $strip.preset) {
            ForEach(presets.indices, id: \.self) { Text(presets[$0].name).tag($0) }
        }
        .pickerStyle(.segmented)
        SliderRow(title: "Level", label: decibelLabel(strip.gain), value: $strip.gain, range: 0...2)
        SliderRow(title: "Reverb", label: "\(Int(strip.reverb * 100)) %", value: $strip.reverb, range: 0...1)
    }
}

private struct PitchControls: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        Toggle("Pitch correction", isOn: $audio.settings.pitchCorrection)
            .font(.subheadline)
        if audio.settings.pitchCorrection {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { key in
                    Button(Tuning.noteNames[key]) { audio.settings.key = key }
                        .font(.subheadline.bold())
                        .foregroundStyle(audio.settings.key == key ? .black : .white)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(audio.settings.key == key ? Color.orange : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                }
            }
            Picker("Scale", selection: $audio.settings.scale) {
                ForEach(Scale.allCases, id: \.rawValue) { Text($0.name).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            SliderRow(title: "Retune speed", label: "\(Int(audio.settings.retuneTime * 1000)) ms", value: $audio.settings.retuneTime, range: 0...0.2)
            PitchReadout(corrector: audio.mixer?.voice.corrector)
        }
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
                        Text("Record")
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(audio.recordingSince == nil ? Color.white.opacity(0.15) : Color.red, in: RoundedRectangle(cornerRadius: 12))
            }
            .disabled(!audio.running)
            .opacity(audio.running ? 1 : 0.4)
        }
        .padding()
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .tint(.blue)
    }
}
