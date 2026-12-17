import DSP
import SwiftUI

/// The hold actions of pedal button 3 and button 4. A menu lists the controls of each channel strip that is on.
struct PedalCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Pedal").font(.headline)
                Spacer()
                Text(audio.pedal.connected ? tr("Connected", "Conectado") : tr("Not connected", "No conectado"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(audio.pedal.connected ? Color.green : Theme.secondary)
            }
            row(.undo)
            row(.clear)
            Text(tr("Hold a button for 2 seconds to switch its control on or off. A press shorter than 0.5 seconds does Undo or Clear.", "Mantén un botón pisado 2 segundos para encender o apagar su control. Una pisada de menos de 0.5 segundos hace Deshacer o Borrar."))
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
                Text(tr("Hold button \(button.rawValue + 1)", "Mantener el botón \(button.rawValue + 1)")).font(.subheadline)
                Spacer()
                Menu {
                    option(Settings.Hold(), tr("Nothing", "Nada"), for: button)
                    ForEach((0..<audio.strips).filter { settings[strip: $0].enabled }, id: \.self) { index in
                        let strip = settings[strip: index]
                        Section("\(tr("Input", "Entrada")) \(settings.input(ofStrip: index)): \(tr(name: strip.kind.name))") {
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
                Text("\(problem) \(tr("The hold does nothing.", "Mantenerlo no hace nada."))").font(.caption).foregroundStyle(.red)
            }
        }
    }

    private func label(_ hold: Settings.Hold) -> String {
        guard hold.control != .nothing else { return tr("Nothing", "Nada") }
        return "\(audio.settings[strip: hold.strip].name(of: hold.control)), \(tr("input", "entrada")) \(audio.settings.input(ofStrip: hold.strip))"
    }

    private func option(_ hold: Settings.Hold, _ title: String, for button: Looper.Button) -> some View {
        Button { audio.settings[hold: button] = hold } label: {
            if audio.settings[hold: button] == hold { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
    }
}
