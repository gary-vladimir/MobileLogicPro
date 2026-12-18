import DSP
import SwiftUI

/// The scroll area holds the reset button, the loop, one channel strip for each input of the interface, the song settings and the songs. The power button stays at the top, and Record, Volume and the limiter light stay at the bottom, so they are in reach at every scroll position.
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
                ResetButton(audio: audio)
                LoopCard(audio: audio)
                // Pitch correction and harmony of a voice use the key, so Key and tempo is under the first voice.
                let voice = (0..<audio.strips).first { audio.settings[strip: $0].kind == .voice }
                ForEach(0..<audio.strips, id: \.self) { index in
                    StripCard(strip: $audio.settings[strip: index], tempo: $audio.settings.tempo, input: audio.settings.input(ofStrip: index), tint: Theme.tints[index], channel: audio.mixer?.strips[index])
                    if index == voice { KeyTempoCard(audio: audio) }
                    // The swap exchanges input 1 and input 2, so its button is between their channel strips.
                    if index == 0 {
                        Button { audio.settings.swapped.toggle() } label: {
                            Text("\(Image(systemName: "arrow.up.arrow.down")) \(tr("Swap inputs", "Intercambiar entradas"))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .frame(height: 40)
                                .background(Theme.fill, in: Capsule())
                        }
                    }
                }
                DrumsCard(audio: audio)
                if voice == nil { KeyTempoCard(audio: audio) }
                OutputCard(audio: audio)
                PedalCard(audio: audio)
                SongBar(audio: audio)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Theme.ground)
        .safeAreaInset(edge: .top, spacing: 0) { TopBar(audio: audio) }
        .safeAreaInset(edge: .bottom, spacing: 0) { TransportBar(audio: audio) }
        .alert(tr("Unknown audio device", "Dispositivo de audio desconocido"), isPresented: Binding(get: { audio.unconfirmedDevices != nil }, set: { _ in audio.unconfirmedDevices = nil }), presenting: audio.unconfirmedDevices) { devices in
            Button(tr("Use this device", "Usar este dispositivo")) { audio.confirm(devices: devices) }
            Button(tr("Cancel", "Cancelar"), role: .cancel) {}
        } message: { devices in
            Text(tr("The app found \(devices), not a Behringer UMC202HD or UMC404HD. Turn the speaker down before you continue.",
                    "La app encontró \(devices), no una Behringer UMC202HD o UMC404HD. Baja el volumen de la bocina antes de continuar."))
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
                    Text("MobileLogicPro").font(.system(size: 19, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    HStack(spacing: 5) {
                        Circle().frame(width: 7, height: 7)
                        Text(audio.running ? tr("LIVE", "EN VIVO") : tr("OFF", "APAGADO")).font(.caption2.bold())
                    }
                    .fixedSize()
                    .foregroundStyle(audio.running ? Color.green : Theme.secondary)
                }
                // The load changes all the time, so the text reads it two times per second.
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    // The devices can have long names, so they get one line and the numbers get the other.
                    VStack(alignment: .leading, spacing: 0) {
                        if audio.running {
                            let route = audio.route.split(separator: "\n")
                            Text(route.first ?? "").lineLimit(1).truncationMode(.middle)
                            // Gaps show only after the first one, in red: a gap is a click or a short silence in the sound.
                            let gaps = audio.gaps
                            (Text("\(route.dropFirst().joined()), \(tr("load", "carga")) \(Int((audio.load * 100).rounded())) %")
                                + Text(gaps > 0 ? ", \(tr("gaps", "cortes")) \(gaps)" : "").foregroundStyle(.red)).lineLimit(1)
                        } else {
                            Text(tr("Press the power button to start", "Presiona el botón de encendido para empezar")).lineLimit(2, reservesSpace: true)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
                }
            }
            Spacer(minLength: 0)
            LanguageSwitch()
            Button {
                if audio.running { audio.stop() } else { audio.start() }
            } label: {
                Image(systemName: "power")
                    .font(.title3.bold())
                    .foregroundStyle(audio.running ? .black : .white)
                    .frame(width: 48, height: 48)
                    .background(audio.running ? Color.green : Color.white.opacity(0.15), in: Circle())
            }
            .accessibilityLabel(audio.running ? tr("Stop audio", "Detener el audio") : tr("Start audio", "Iniciar el audio"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Theme.bar)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }
}

/// EN or ES: the language of the app.
private struct LanguageSwitch: View {
    private let language = Language.shared

    var body: some View {
        HStack(spacing: 0) {
            ForEach([false, true], id: \.self) { spanish in
                let on = language.spanish == spanish
                Button { language.spanish = spanish } label: {
                    Text(spanish ? "ES" : "EN")
                        .font(.caption.bold())
                        .foregroundStyle(on ? .black : Theme.secondary)
                        .frame(width: 30, height: 26)
                        .background(on ? Color.white : .clear, in: Capsule())
                        // The touch area is taller than the capsule.
                        .frame(height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(spanish ? "Español" : "English")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 2)
        .background { Capsule().fill(Theme.fill).frame(height: 30) }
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
                        Text(tr("Saving", "Guardando"))
                    } else {
                        Circle().fill(.red).frame(width: 14, height: 14)
                        Text(tr("Record", "Grabar"))
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 118, height: 48)
                .background(recording ? Color.red : Color.white.opacity(0.15), in: Capsule())
            }
            .disabled(!audio.running || saving)
            .opacity(audio.running && !saving ? 1 : 0.4)
            .accessibilityLabel(recording ? tr("Stop recording", "Detener la grabación") : saving ? tr("Saving to Photos", "Guardando en Fotos") : tr("Record", "Grabar"))
            VStack(spacing: 0) {
                HStack {
                    Text(tr("Volume", "Volumen"))
                    Spacer()
                    Text(decibelLabel(audio.settings.master)).monospacedDigit()
                }
                .font(.caption)
                .foregroundStyle(Theme.secondary)
                Slider(value: $audio.settings.master, in: 0...1)
                    .tint(.white)
                    .accessibilityLabel(tr("Volume", "Volumen"))
            }
            // The light is red while the limiter lowers the gain.
            TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
                StatusLight(title: tr("LIMIT", "LÍMITE"), on: (audio.mixer?.limiterGain ?? 1) < 0.98)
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
                        Button(tr("Save current settings to this song", "Guardar los ajustes actuales en esta canción")) { audio.update(song) }
                        Button(tr("Delete", "Eliminar"), role: .destructive) { audio.delete(song) }
                    }
                }
                Button {
                    name = ""
                    naming = true
                } label: {
                    chip(Text("\(Image(systemName: "plus")) \(tr("Song", "Canción"))"), selected: false)
                }
            }
        }
        .alert(tr("New song", "Nueva canción"), isPresented: $naming) {
            TextField(tr("Name", "Nombre"), text: $name)
            Button(tr("Save", "Guardar")) { audio.addSong(name: name) }
            Button(tr("Cancel", "Cancelar"), role: .cancel) {}
        } message: {
            Text(tr("Saves the current settings under this name.", "Guarda los ajustes actuales con este nombre."))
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

private struct OutputCard: View {
    @Bindable var audio: AudioEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(tr("Output", "Salida")).font(.headline)
            Picker(tr("Output mode", "Modo de salida"), selection: $audio.settings.stereo) {
                Text(tr("Mono", "Mono")).tag(false)
                Text(tr("Stereo", "Estéreo")).tag(true)
            }
            .pickerStyle(.segmented)
        }
        .card()
    }
}

/// Sets every setting to its value in a new installation, after a confirmation. The songs stay.
private struct ResetButton: View {
    @Bindable var audio: AudioEngine
    @State private var asking = false

    var body: some View {
        Button { asking = true } label: {
            Text("\(Image(systemName: "arrow.counterclockwise")) \(tr("Reset all settings", "Restablecer todos los ajustes"))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.secondary)
                .padding(.horizontal, 16)
                .frame(height: 44)
        }
        .alert(tr("Reset all settings?", "¿Restablecer todos los ajustes?"), isPresented: $asking) {
            Button(tr("Reset", "Restablecer"), role: .destructive) { audio.settings = Settings() }
            Button(tr("Cancel", "Cancelar"), role: .cancel) {}
        } message: {
            Text(tr("Every setting returns to its value in a new installation. The songs and the language stay.", "Cada ajuste vuelve a su valor de una instalación nueva. Las canciones y el idioma se quedan."))
        }
    }
}
