import Combine
import DSP
import SwiftUI

/// One channel strip: the input number, a menu for the instrument, an off button, a mute button, a level meter, and the presets and effects of the instrument. An input that is off shows only the first row.
struct StripCard: View {
    @Binding var strip: Settings.Strip
    @Binding var tempo: Float
    let input: Int
    let tint: Color
    /// nil while audio is stopped.
    let channel: ChannelStrip?

    var body: some View {
        let instrument = strip.kind
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text("\(input)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 36, height: 36)
                    .background(tint, in: Circle())
                    .accessibilityHidden(true)
                Menu {
                    Picker(tr("Instrument", "Instrumento"), selection: Binding { strip.kind } set: { strip.select($0) }) {
                        ForEach(Instrument.allCases, id: \.self) { Text(tr(name: $0.name)).tag($0) }
                    }
                } label: {
                    // A long name gets smaller, so Off and Mute keep their size in every language.
                    VStack(alignment: .leading, spacing: 1) {
                        SectionLabel(tr("Input \(input)", "Entrada \(input)"))
                        Text("\(tr(name: instrument.name)) \(Image(systemName: "chevron.down"))").font(.headline).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
                Spacer(minLength: 0)
                capsule(strip.enabled ? tr("Off", "Apagar") : tr("Turn on", "Encender"), color: strip.enabled ? nil : tint) { strip.enabled.toggle() }
                    .accessibilityLabel(strip.enabled ? tr("Turn off input \(input)", "Apagar la entrada \(input)") : tr("Turn on input \(input)", "Encender la entrada \(input)"))
                if strip.enabled {
                    capsule(strip.muted ? tr("Muted", "Mudo") : tr("Mute", "Mudo"), color: strip.muted ? .red : nil) { strip.muted.toggle() }
                        .accessibilityLabel(strip.muted ? tr("Unmute input \(input)", "Quitar el silencio de la entrada \(input)") : tr("Mute input \(input)", "Silenciar la entrada \(input)"))
                }
            }
            if strip.enabled {
                // What is on stays in view at the top of the channel strip: a hold of a pedal button can switch a control that is far down the screen.
                if !strip.active.isEmpty {
                    Text(strip.active.joined(separator: ", "))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(tint)
                        .accessibilityLabel(tr("On: \(strip.active.joined(separator: ", "))", "Encendido: \(strip.active.joined(separator: ", "))"))
                }
                controls
            }
        }
        .card()
        .tint(tint)
    }

    @ViewBuilder private var controls: some View {
        let instrument = strip.kind
        HStack(spacing: 8) {
            Meter(level: { channel?.level ?? 0 })
            ClipLight(clips: { channel?.clips ?? 0 })
        }
        if instrument.presets.count > 1 {
            Picker(tr("Preset", "Preajuste"), selection: Binding { strip.preset } set: { strip.select(preset: $0) }) {
                ForEach(instrument.presets.indices, id: \.self) { Text(tr(name: instrument.presets[$0].name)).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        SliderRow(title: tr("Level", "Nivel"), label: decibelLabel(strip.gain), value: $strip.gain, range: 0...2)
        SliderRow(title: tr("Reverb", "Reverb"), label: percentLabel(strip.reverb), value: $strip.reverb, range: 0...1)
        if instrument.hasBody {
            SectionLabel(tr("Microphone sound", "Sonido del micrófono"))
            Chip(title: tr("Body", "Cuerpo"), on: $strip.body.on)
            if strip.body.on {
                SliderRow(title: tr("Body", "Cuerpo"), label: percentLabel(strip.body.amount), value: $strip.body.amount, range: 0...1)
            }
        }
        if instrument.hasEnhance {
            SectionLabel(tr("Microphone", "Micrófono"))
            Chip(title: tr("Mic enhance", "Mejorar micrófono"), on: $strip.enhance)
            Text(tr("For the karaoke microphone: less hiss and the tone of the Samson C01.", "Para el micrófono de karaoke: menos ruido y el tono del Samson C01."))
                .font(.footnote)
                .foregroundStyle(Theme.secondary)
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
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 13)
                .frame(height: 44)
                .background(color ?? Theme.fill, in: Capsule())
        }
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

/// CLIP turns red for 2 seconds when the input of the interface reaches full level. The meter does not show this: it shows the level after the channel strip.
private struct ClipLight: View {
    /// `ChannelStrip.clips` of the input.
    let clips: () -> Int
    @State private var seen = 0
    @State private var until = Date.distantPast
    @State private var on = false
    private let poll = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        StatusLight(title: "CLIP", on: on)
            .onReceive(poll) { now in
                let count = clips()
                if count > seen { until = now + 2 }
                seen = count
                on = now < until
            }
    }
}

/// Pitch correction and harmony of one voice: one switch for each, and the controls of each one that is on.
private struct PitchControls: View {
    @Binding var strip: Settings.Strip
    let corrector: PitchCorrector?

    var body: some View {
        SectionLabel(tr("Pitch", "Afinación"))
        HStack(spacing: 8) {
            Chip(title: tr("Correction", "Corrección"), on: $strip.pitchCorrection)
            Chip(title: tr("Harmony", "Armonía"), on: Binding { strip.harmonySteps != 0 } set: { _ in strip.toggleHarmony() })
        }
        if strip.pitchCorrection {
            SliderRow(title: tr("Strength", "Intensidad"), label: percentLabel(strip.correctionStrength), value: $strip.correctionStrength, range: 0...1)
            SliderRow(title: tr("Retune speed", "Velocidad de corrección"), label: "\(Int(strip.retuneTime * 1000)) ms", value: $strip.retuneTime, range: 0...0.2)
        }
        if strip.harmonySteps != 0 {
            Picker(tr("Harmony", "Armonía"), selection: Binding { strip.harmonySteps } set: {
                strip.harmonySteps = $0
                strip.harmonyInterval = $0
            }) {
                Text(tr("3rd up", "3ª arriba")).tag(2)
                Text(tr("3rd down", "3ª abajo")).tag(-2)
                Text(tr("5th up", "5ª arriba")).tag(4)
            }
            .pickerStyle(.segmented)
            SliderRow(title: tr("Harmony level", "Nivel de la armonía"), label: percentLabel(strip.harmonyLevel), value: $strip.harmonyLevel, range: 0...1)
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
        let delayTitle = instrument == .voice ? tr("Echo", "Eco") : tr("Delay", "Delay")
        SectionLabel(tr("Effects", "Efectos"))
        HStack(spacing: 8) {
            if instrument.hasDrive { Chip(title: tr("Drive", "Saturación"), on: $strip.drive.on) }
            Chip(title: "Chorus", on: $strip.chorus.on)
            if instrument.hasTremolo { Chip(title: tr("Tremolo", "Trémolo"), on: $strip.tremolo.on) }
            Chip(title: delayTitle, on: $strip.delay.on)
        }
        if instrument.hasDrive, strip.drive.on { amount(tr("Drive", "Saturación"), $strip.drive.amount) }
        if strip.chorus.on { amount("Chorus", $strip.chorus.amount) }
        if instrument.hasTremolo, strip.tremolo.on { amount(tr("Tremolo", "Trémolo"), $strip.tremolo.amount) }
        if strip.delay.on {
            amount(delayTitle, $strip.delay.amount)
            HStack {
                Text(tr("\(delayTitle) preset", "Preajuste de \(delayTitle)")).font(.subheadline)
                Spacer()
                Picker(tr("\(delayTitle) preset", "Preajuste de \(delayTitle)"), selection: delayPreset) {
                    ForEach(DelayPreset.all.indices, id: \.self) { Text(tr(name: DelayPreset.all[$0].name)).tag($0) }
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
