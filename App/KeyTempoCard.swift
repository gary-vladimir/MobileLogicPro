import DSP
import SwiftUI

/// Key, scale and tempo of the song. Pitch correction and harmony of every voice use the key and the scale. The delay presets that are set in beats use the tempo.
struct KeyTempoCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        let scale = audio.settings.selectedScale
        VStack(alignment: .leading, spacing: 14) {
            Text(tr("Key and tempo", "Tonalidad y tempo")).font(.headline)
            SectionLabel(tr("Key", "Tonalidad"))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { key in
                    KeyButton(title: Tuning.noteNames(key: key, scale: scale)[key], selected: !audio.settings.noKey && audio.settings.key == key) {
                        audio.settings.key = key
                        audio.settings.noKey = false
                    }
                }
            }
            KeyButton(title: tr("No key", "Sin tonalidad"), selected: audio.settings.noKey) { audio.settings.noKey = true }
            if audio.settings.noKey {
                Text(tr("Pitch correction uses the nearest of all 12 notes. Harmony and tuned drums use the last key: \(audio.settings.keyName).",
                        "La corrección usa la más cercana de las 12 notas. La armonía y la batería afinada usan la última tonalidad: \(audio.settings.keyName)."))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else {
                scaleControls
            }
            HStack(spacing: 10) {
                Text("\(Int(audio.settings.tempo))").font(.system(size: 34, weight: .bold)).monospacedDigit()
                Text("BPM").font(.footnote).foregroundStyle(Theme.secondary)
                Spacer(minLength: 0)
                Stepper(tr("Tempo", "Tempo"), value: $audio.settings.tempo, in: 40...240, step: 1).labelsHidden()
                Button { audio.tapTempo() } label: {
                    Text(tr("Tap", "Marcar"))
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(width: 72, height: 44)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .card()
    }

    @ViewBuilder private var scaleControls: some View {
        HStack {
            Text(tr("Scale", "Escala")).font(.subheadline)
            Spacer()
            Picker(tr("Scale", "Escala"), selection: preset) {
                ForEach(Scale.presets.indices, id: \.self) { Text(tr(name: Scale.presets[$0].name)).tag($0) }
                if audio.settings.notes != 0 { Text(tr(name: "Custom")).tag(-1) }
            }
            .pickerStyle(.menu)
            .fixedSize()
        }
        SectionLabel(tr("Notes of the scale", "Notas de la escala"))
        NoteKeyboard(names: audio.settings.noteNames, key: audio.settings.key, scale: $audio.settings.selectedScale)
    }

    /// Index in `Scale.presets`, or -1 for a custom scale.
    private var preset: Binding<Int> {
        Binding { audio.settings.notes != 0 ? -1 : audio.settings.scale } set: { index in
            if index >= 0 { audio.settings.selectedScale = Scale.presets[index].scale }
        }
    }
}

private struct KeyButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(selected ? .black : .white)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(selected ? Color.white : Theme.fill, in: RoundedRectangle(cornerRadius: 10))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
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
