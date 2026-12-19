import DSP
import SwiftUI

/// The loop: its state, its position, one button for each of the four pedal buttons, its level and the inputs that it records.
struct LoopCard: View {
    @Bindable var audio: AudioEngine
    /// Presses of the loop buttons on the screen. Each one gives a tap that the finger feels, so the player does not need to look.
    @State private var presses = 0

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
                        .accessibilityLabel(audio.pedal.connected ? tr("Pedal connected", "Pedal conectado") : tr("Pedal not connected", "Pedal no conectado"))
                    Spacer()
                    Text(status(state, seconds: Double(state == .overdubbing ? looper?.taken ?? 0 : position) / rate, length: Double(length) / rate, layers: active))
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
                // The length that the last layer got, or what the looper did with the presses of the first recording.
                if let note = layerNote(active, size: looper?.lastSize ?? 0, length: length) ?? snapNote(state, start: Double(looper?.startMove ?? 0) / rate, end: Double(looper?.endMove ?? 0) / rate) {
                    Text(note).font(.caption).foregroundStyle(Theme.secondary)
                }
                HStack(spacing: 8) {
                    // Button 1 is red while it records, and dark red while its next press starts a recording.
                    button(.loop, state == .empty ? tr("Record", "Grabar") : state == .armed ? tr("Record now", "Grabar ya") : state == .playing ? tr("Overdub", "Sobregrabar") : tr("Play", "Reproducir"),
                           color: recording ? .red : state == .empty || state == .playing ? Color.red.opacity(0.35) : nil, enabled: state != .playing || looper?.canOverdub == true)
                    button(.stop, state == .stopped ? tr("Play", "Reproducir") : state == .armed ? tr("Cancel", "Cancelar") : tr("Stop", "Detener"), color: nil, enabled: state != .empty)
                    button(.undo, active < layers ? tr("Redo", "Rehacer") : tr("Undo", "Deshacer"), color: nil, enabled: recording || layers > 1)
                    button(.clear, tr("Clear", "Borrar"), color: nil, enabled: state != .empty)
                }
            }
            SliderRow(title: tr("Loop level", "Nivel del loop"), label: decibelLabel(audio.settings.loopLevel), value: $audio.settings.loopLevel, range: 0...1)
                .tint(.white)
            Toggle(tr("Snap to notes", "Ajustar a las notas"), isOn: $audio.settings.loopSnap)
                .font(.subheadline)
                .tint(.green)
            SectionLabel(tr("Inputs in the loop", "Entradas en el loop"))
            // Two switches in a row: the inputs of the interface, then the drums.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                ForEach((0..<audio.strips).filter { audio.settings[strip: $0].enabled }, id: \.self) { index in
                    Chip(title: tr(name: audio.settings[strip: index].kind.name), on: $audio.settings[strip: index].looped).tint(Theme.tints[index])
                }
                Chip(title: tr("Drums", "Batería"), on: $audio.settings.drumsLooped).tint(.pink)
            }
        }
        .card()
    }

    private func status(_ state: Looper.State, seconds: Double, length: Double, layers: Int) -> String {
        switch state {
        case .empty: tr("Empty", "Vacío")
        case .recording: String(format: tr("Recording %.1f s", "Grabando %.1f s"), seconds)
        case .playing: String(format: tr("Playing %.1f / %.1f s, layers: %d", "Reproduciendo %.1f / %.1f s, capas: %d"), seconds, length, layers)
        case .overdubbing: String(format: tr("Overdub %.1f s, layers: %d", "Sobregrabando %.1f s, capas: %d"), seconds, layers)
        case .stopped: String(format: tr("Stopped %.1f s, layers: %d", "Detenido %.1f s, capas: %d"), length, layers)
        case .armed: tr("Waiting for the first note", "Esperando la primera nota")
        }
    }

    /// The length of the last layer that plays. nil when it is the length of the loop.
    private func layerNote(_ active: Int, size: Int, length: Int) -> String? {
        guard active > 1, size > 0, size != length else { return nil }
        let part = 4 * size == length ? tr("a quarter of the loop", "un cuarto del loop")
            : 2 * size == length ? tr("half of the loop", "la mitad del loop")
            : String(format: tr("%d times the loop", "%d veces el loop"), size / length)
        return String(format: tr("Layer %d: %@.", "Capa %d: %@."), active, part)
    }

    /// One line about the start and the end of the loop, in seconds from the presses. nil when the loop starts and ends at the presses.
    private func snapNote(_ state: Looper.State, start: Double, end: Double) -> String? {
        guard state != .empty, state != .armed else { return nil }
        var parts: [String] = []
        if start > 0.005 {
            parts.append(tr("Start at the first note", "Empieza en la primera nota"))
        } else if start < -0.005 {
            parts.append(String(format: tr("Start %.0f ms before the press", "Empieza %.0f ms antes de pisar"), -start * 1000))
        }
        if state != .recording, abs(end) > 0.005 {
            parts.append(String(format: end < 0 ? tr("End %.0f ms before the press", "Termina %.0f ms antes de pisar") : tr("End %.0f ms after the press", "Termina %.0f ms después de pisar"), abs(end) * 1000))
        }
        return parts.isEmpty ? nil : parts.joined(separator: ". ") + "."
    }

    /// The number above the name is the number of the pedal button that does the same.
    private func button(_ button: Looper.Button, _ title: String, color: Color?, enabled: Bool) -> some View {
        let enabled = enabled && audio.running
        return Button {
            audio.press(button)
            presses += 1
        } label: {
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
        .sensoryFeedback(.impact, trigger: presses)
    }
}
