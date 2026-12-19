import Combine
import DSP
import SwiftUI

/// The drum kit of a MIDI drum pad: the kits, the pads and the pedals, the editor of the selected pad and the levels of the kit.
struct DrumsCard: View {
    @Bindable var audio: AudioEngine
    /// Index in `Drums.notes` of the pad in the editor.
    @State private var selected = 1
    /// The category that the editor shows. nil shows the category of the sound of the pad.
    @State private var category: DrumSoundInfo.Category?
    @State private var flashes = [Date](repeating: .distantPast, count: Drums.notes.count)
    @State private var velocities = [Float](repeating: 0, count: Drums.notes.count)
    @State private var counts = [Int](repeating: 0, count: Drums.notes.count)
    /// The drums that `counts` belongs to. A new start of audio has new counts.
    @State private var counted: ObjectIdentifier?
    @State private var confirmReset = false
    @State private var showGuide = false
    private let poll = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()

    /// The tiles on the screen, as indices in `Drums.notes`, in the places of the pads of the drum: crash 49, crash 57 and ride 51 at the top, the toms 48, 45 and 43 in the middle, snare 38, hi-hat 46 (pedal up) and kick 36 at the bottom. Under them: the kick pedal, the hi-hat pad with the pedal down (42) and the hi-hat pedal (44).
    private static let layout = [6, 8, 7, 5, 4, 3, 1, 10, 0, 0, 2, 9]
    /// Position in `layout` of the kick pedal, which plays the kick pad.
    private static let kickPedal = 9

    private var kit: Settings.Kit { audio.settings.kit }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            kitPicker
            Text(kit.aboutText)
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            grid
            if kit.pads.indices.contains(selected) { PadEditor(audio: audio, pad: selected, category: $category) }
            Rectangle().fill(Theme.line).frame(height: 1)
            Group {
                SliderRow(title: tr("Drum level", "Nivel de batería"), label: decibelLabel(audio.settings.drumLevel), value: $audio.settings.drumLevel, range: 0...2)
                SliderRow(title: tr("Drum reverb", "Reverb de batería"), label: percentLabel(audio.settings.drumReverb), value: $audio.settings.drumReverb, range: 0...1)
                SliderRow(title: tr("Sensitivity", "Sensibilidad"), label: String(format: "× %.1f", audio.settings.drumSensitivity), value: $audio.settings.drumSensitivity, range: 0.5...2)
            }
            .tint(.white)
            Text(tr("Above × 1.0 a softer hit plays the loud recordings.", "Arriba de × 1.0, un golpe más suave toca las grabaciones fuertes."))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
            if audio.settings.drumKit < Settings.Kit.presets.count {
                Button(tr("Reset \(kit.name)", "Restablecer \(kit.name)")) { confirmReset = true }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondary)
                    .frame(maxWidth: .infinity)
                    .confirmationDialog(tr("Reset \(kit.name)?", "¿Restablecer \(kit.name)?"), isPresented: $confirmReset, titleVisibility: .visible) {
                        Button(tr("Reset the sounds, levels and tuning", "Restablecer los sonidos, niveles y afinación"), role: .destructive) {
                            audio.settings.kit = Settings.Kit.presets[audio.settings.drumKit]
                        }
                    }
            }
        }
        .card()
        .onReceive(poll) { _ in pollHits() }
    }

    private var header: some View {
        let devices = audio.drumPad.devices
        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 1) {
                SectionLabel(tr("Input \(audio.drumInput): MIDI drum pad", "Entrada \(audio.drumInput): batería MIDI"))
                Text(tr("Drums", "Batería")).font(.headline)
            }
            Spacer()
            HStack(spacing: 6) {
                Circle().fill(devices.isEmpty ? Theme.secondary : .green).frame(width: 8, height: 8)
                Text(devices.isEmpty ? tr("No drum pad", "Sin batería") : devices.joined(separator: ", "))
                    .lineLimit(1)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(devices.isEmpty ? Theme.secondary : .white)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(Theme.fill, in: Capsule())
            Button { showGuide = true } label: {
                Image(systemName: "questionmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Theme.fill, in: Circle())
            }
            .accessibilityLabel(tr("Drum guide", "Guía de batería"))
            .sheet(isPresented: $showGuide) { DrumGuide() }
        }
    }

    private var kitPicker: some View {
        HStack(spacing: 8) {
            ForEach(audio.settings.drumKits.indices, id: \.self) { index in
                let on = index == audio.settings.drumKit
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        audio.settings.drumKit = index
                        category = nil
                    }
                } label: {
                    Text(audio.settings.drumKits[index].name)
                        .font(.subheadline.weight(on ? .bold : .semibold))
                        .foregroundStyle(on ? .black : .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(on ? Color.white : Theme.fill, in: RoundedRectangle(cornerRadius: 12))
                }
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private var grid: some View {
        VStack(spacing: 6) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Self.layout.indices, id: \.self) { position in
                    let index = Self.layout[position]
                    PadTile(note: Drums.notes[index], pedal: position == Self.kickPedal, pad: kit.pads[index], selected: index == selected,
                            flash: flashes[index], velocity: velocities[index])
                        .onTapGesture {
                            select(index)
                            audio.play(pad: index)
                        }
                        .accessibilityAddTraits(.isButton)
                }
            }
            Text(audio.running
                 ? tr("Tap a pad to hear it. Hit a pad of the drum to edit it. The bottom row has the kick pedal, the hi-hat pad with the pedal down and the hi-hat pedal. The kick pedal plays the kick pad.",
                      "Toca un pad en la pantalla para oírlo. Golpea un pad de la batería para editarlo. La fila de abajo tiene el pedal del bombo, el pad del hi-hat con el pedal abajo y el pedal del hi-hat. El pedal del bombo toca el pad del bombo.")
                 : tr("Start audio to hear the pads.", "Inicia el audio para oír los pads."))
                .font(.caption)
                .foregroundStyle(Theme.secondary)
        }
    }

    private func select(_ index: Int) {
        guard index != selected else { return }
        withAnimation(.snappy(duration: 0.2)) {
            selected = index
            category = nil
        }
    }

    /// Lights each pad that was hit and selects it, so a hit of the drum opens its pad in the editor.
    private func pollHits() {
        guard let drums = audio.mixer?.drums else { return }
        let id = ObjectIdentifier(drums)
        let now = Date.now
        for index in Drums.notes.indices {
            let hit = drums.hits(pad: index)
            guard hit.count != counts[index] else { continue }
            counts[index] = hit.count
            guard counted == id else { continue }
            flashes[index] = now
            velocities[index] = hit.velocity
            select(index)
        }
        counted = id
    }
}

/// One pad: the colour of its category, the sound, the note, and its changes of level and tuning. It lights up at each hit, brighter for a harder hit.
private struct PadTile: View {
    let note: UInt8
    /// true for the kick pedal, which has the note of the kick pad.
    let pedal: Bool
    let pad: Settings.Pad
    let selected: Bool
    let flash: Date
    let velocity: Float

    var body: some View {
        let info = DrumSoundInfo.with(id: pad.sound)
        let color = info?.category.color ?? Theme.secondary
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: Date.now.timeIntervalSince(flash) > 0.5)) { context in
            let glow = max(0, 1 - context.date.timeIntervalSince(flash) / 0.45) * Double(max(velocity, 0.35))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Image(systemName: info?.category.symbol ?? "questionmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(color)
                    Spacer()
                    Text(pedal || note == 44 ? "Pedal" : note == 46 ? tr("Open 46", "Abierto 46") : note == 42 ? tr("Closed 42", "Cerrado 42") : "\(note)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
                Text(info?.name ?? tr("Empty", "Vacío"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                Text(changes)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
            .background(color.opacity(0.14 + 0.55 * glow), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(selected ? color : color.opacity(0.22), lineWidth: selected ? 2.5 : 1))
            .scaleEffect(1 - 0.05 * glow)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(pedal ? tr("Kick pedal", "Pedal del bombo") : padName(note)), \(info?.name ?? tr("Empty", "Vacío"))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// The level and the tuning when they are not the defaults, or a space so all pads have the same height.
    private var changes: String {
        var parts: [String] = []
        if pad.level != 1 { parts.append(decibelLabel(pad.level)) }
        if pad.tune != 0 { parts.append(String(format: "%+.1f st", pad.tune)) }
        return parts.isEmpty ? " " : parts.joined(separator: " · ")
    }
}

/// "Pad 38", or the name of a hi-hat note that no pad has alone.
private func padName(_ note: UInt8) -> String {
    switch note {
    case 42: tr("Hi-hat pad, pedal down", "Pad del hi-hat, pedal abajo")
    case 44: tr("Hi-hat pedal", "Pedal del hi-hat")
    case 46: tr("Hi-hat pad, pedal up", "Pad del hi-hat, pedal arriba")
    default: "Pad \(note)"
    }
}

/// The sound, the level and the tuning of one pad.
private struct PadEditor: View {
    @Bindable var audio: AudioEngine
    let pad: Int
    @Binding var category: DrumSoundInfo.Category?

    private var setting: Binding<Settings.Pad> { $audio.settings.kit.pads[pad] }

    var body: some View {
        let info = DrumSoundInfo.with(id: setting.wrappedValue.sound)
        let shown = category ?? info?.category ?? .kick
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: info?.category.symbol ?? "questionmark")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(width: 36, height: 36)
                    .background(info?.category.color ?? Theme.secondary, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    SectionLabel(padName(Drums.notes[pad]))
                    Text(info?.name ?? tr("Empty", "Vacío")).font(.headline)
                }
                Spacer()
                Button { audio.play(pad: pad) } label: {
                    Label(tr("Play", "Tocar"), systemImage: "play.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(Color.white, in: Capsule())
                }
                .disabled(!audio.running)
                .opacity(audio.running ? 1 : 0.4)
            }
            if let note = note(for: info) {
                Label(note, systemImage: "music.note")
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
            }
            // All categories in view at once, so no sound hides behind a scroll.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(DrumSoundInfo.Category.allCases, id: \.self) { item in
                    let on = item == shown
                    Button { withAnimation(.snappy(duration: 0.2)) { category = item } } label: {
                        VStack(spacing: 3) {
                            Image(systemName: item.symbol).font(.footnote.weight(.bold)).frame(height: 16)
                            Text(item.name).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .foregroundStyle(on ? .black : item.color)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(on ? AnyShapeStyle(item.color) : AnyShapeStyle(Theme.fill), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityLabel(item.name)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                ForEach(DrumSoundInfo.all.filter { $0.category == shown }) { sound in
                    let on = sound.id == setting.wrappedValue.sound
                    Button {
                        setting.wrappedValue.sound = sound.id
                        audio.audition(pad: pad)
                    } label: {
                        Text(sound.name)
                            .font(.footnote.weight(on ? .bold : .semibold))
                            .foregroundStyle(on ? .black : .white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(on ? AnyShapeStyle(shown.color) : AnyShapeStyle(Theme.fill), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            SliderRow(title: tr("Level", "Nivel"), label: decibelLabel(setting.wrappedValue.level), value: setting.level, range: 0...2)
            VStack(spacing: 2) {
                HStack {
                    Text(tr("Tune", "Afinación"))
                    Spacer()
                    Text(String(format: tr("%+.1f semitones", "%+.1f semitonos"), setting.wrappedValue.tune)).monospacedDigit().foregroundStyle(Theme.secondary)
                }
                .font(.subheadline)
                Slider(value: setting.tune, in: -6...6, step: 0.5) { editing in
                    if !editing { audio.audition(pad: pad) }
                }
                .accessibilityLabel(tr("Tune", "Afinación"))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
        .tint(info?.category.color ?? Theme.secondary)
    }

    /// What the sound follows, for the sounds that the app makes from the key or the tempo of the song.
    private func note(for info: DrumSoundInfo?) -> String? {
        guard let info else { return nil }
        if info.followsKey { return tr("Tuned to the key of the song: \(audio.settings.noteNames[audio.settings.key])", "Afinado en la tonalidad de la canción: \(audio.settings.noteNames[audio.settings.key])") }
        if info.followsTempo { return tr("One bar long at the tempo of the song: \(Int(audio.settings.tempo)) BPM", "Dura un compás al tempo de la canción: \(Int(audio.settings.tempo)) BPM") }
        return nil
    }
}
