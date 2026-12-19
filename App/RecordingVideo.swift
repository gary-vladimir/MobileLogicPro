import AVFoundation
import DSP
import Photos
import SwiftUI

/// Turns an audio recording into a video in the Photos app. The picture of the video is one still image that describes the recording.
enum RecordingVideo {
    /// Text of the still image.
    struct Card {
        let title: String
        let date: Date
        let lines: [String]
        /// Name of the system image at the top of the still image. It tells the videos of one recording apart.
        let symbol: String

        /// Card of the mix. `song` is the name of the song whose key, tempo and effects are in use, if there is one. `strips` is the number of channel strips on the screen. `drums` is the input number of the drums, nil when no drum played. `checks` is the line about the sound problems during the recording.
        init(song: String?, date: Date, settings: Settings, strips: Int, drums: Int?, checks: String) {
            title = song ?? tr("Recording", "Grabación")
            self.date = date
            symbol = "music.note"
            let inputs = (0..<strips).filter { settings[strip: $0].enabled }.map { Self.line(settings[strip: $0], input: settings.input(ofStrip: $0)) }
            lines = [Self.keyLine(settings)] + inputs + (drums.map { [Self.drumLine(settings, input: $0)] } ?? []) + [checks]
        }

        /// Card of the drums, before the reverb. `input` is the input number of the drums.
        init(song: String?, date: Date, settings: Settings, drums input: Int, checks: String) {
            title = song ?? tr("Recording", "Grabación")
            self.date = date
            symbol = "\(input).circle.fill"
            lines = [Self.keyLine(settings), Self.drumLine(settings, input: input) + tr(", without reverb", ", sin reverb"), checks]
        }

        /// For example "Input 3: Drums, Domingo".
        private static func drumLine(_ settings: Settings, input: Int) -> String {
            "\(tr("Input", "Entrada")) \(input): \(tr("Drums", "Batería")), \(settings.kit.name)"
        }

        /// Card of the signal of one input of the interface before the channel strip. `input` is 1 to 4.
        init(song: String?, date: Date, settings: Settings, rawInput input: Int, checks: String) {
            title = song ?? tr("Recording", "Grabación")
            self.date = date
            symbol = "\(input).circle.fill"
            let strip = settings[strip: settings.strip(ofInput: input)]
            lines = [Self.keyLine(settings), tr("Input \(input): \(strip.kind.name), raw signal without effects", "Entrada \(input): \(tr(name: strip.kind.name)), señal sin efectos"), checks]
        }

        private static func keyLine(_ settings: Settings) -> String {
            let scale = tr(name: settings.selectedScale.name).lowercased()
            return "\(tr("Key", "Tonalidad")) \(settings.noteNames[settings.key]) \(scale), \(Int(settings.tempo)) BPM"
        }

        /// Instrument, preset and the effects that are on, for example "Input 2: Electric guitar, Crunch, Drive, Delay Jungle".
        private static func line(_ strip: Settings.Strip, input: Int) -> String {
            let instrument = strip.kind
            let parts = [tr(name: instrument.name), tr(name: instrument.presets[strip.preset].name)] + strip.active
            return "\(tr("Input", "Entrada")) \(input): " + parts.joined(separator: ", ") + (strip.muted ? tr(" (muted)", " (silenciada)") : "")
        }
    }

    /// Writes the video next to the audio file, adds it to the Photos app and removes the video file. Throws when the user does not allow access to Photos or when the video cannot be written. The audio file stays.
    @MainActor
    static func save(audio: URL, card: Card) async throws {
        let duration = try await AVURLAsset(url: audio).load(.duration)
        let renderer = ImageRenderer(content: CardView(card: card, duration: duration.seconds))
        // 540 points at scale 2 give 1080 pixels.
        renderer.scale = 2
        guard let image = renderer.cgImage else { throw failure(tr("The image of the video was not made.", "La imagen del video no se hizo.")) }
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else {
            throw failure(tr("Access to Photos is off. Turn it on in Settings > Privacy & Security > Photos.", "El acceso a Fotos está apagado. Actívalo en Configuración > Privacidad y seguridad > Fotos."))
        }
        let video = audio.deletingPathExtension().appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: video) }
        try await write(image: image, audio: audio, to: video, title: card.title, date: card.date)
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .video, fileURL: video, options: nil)
        }
    }

    private static func failure(_ text: String) -> NSError {
        NSError(domain: "MobileLogicPro", code: 4, userInfo: [NSLocalizedDescriptionKey: text])
    }

    /// The video has one frame per second, all with the same image. The audio is copied without a new encoding, so it keeps its quality.
    private nonisolated static func write(image: CGImage, audio: URL, to output: URL, title: String, date: Date) async throws {
        try? FileManager.default.removeItem(at: output)
        let asset = AVURLAsset(url: audio)
        let duration = try await asset.load(.duration)
        guard let track = try await asset.loadTracks(withMediaType: .audio).first,
              let format = try await track.load(.formatDescriptions).first,
              let frame = pixelBuffer(image) else { throw failure(tr("The recording cannot be read.", "La grabación no se puede leer.")) }

        let reader = try AVAssetReader(asset: asset)
        let audioOutput = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        reader.add(audioOutput)

        let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: nil, sourceFormatHint: format)
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: image.width,
            AVVideoHeightKey: image.height,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: videoInput, sourcePixelBufferAttributes: nil)
        writer.add(audioInput)
        writer.add(videoInput)
        writer.metadata = [metadata(.commonIdentifierTitle, title), metadata(.commonIdentifierCreationDate, ISO8601DateFormatter().string(from: date))]

        guard reader.startReading(), writer.startWriting() else { throw reader.error ?? writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir.")) }
        writer.startSession(atSourceTime: .zero)

        // The writer accepts data for one input only while the other input is not far behind. So each pass of the loop gives data to every input that is ready, and waits only when no input is ready.
        var sample = audioOutput.copyNextSampleBuffer()
        var second = 0
        var videoFinished = false
        while sample != nil || !videoFinished {
            var progressed = false
            if !videoFinished, videoInput.isReadyForMoreMediaData {
                if Double(second) <= duration.seconds {
                    guard adaptor.append(frame, withPresentationTime: CMTime(value: CMTimeValue(second), timescale: 1)) else {
                        throw writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir."))
                    }
                    second += 1
                } else {
                    videoInput.markAsFinished()
                    videoFinished = true
                }
                progressed = true
            }
            if let next = sample, audioInput.isReadyForMoreMediaData {
                guard audioInput.append(next) else { throw writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir.")) }
                sample = audioOutput.copyNextSampleBuffer()
                if sample == nil { audioInput.markAsFinished() }
                progressed = true
            }
            if !progressed {
                guard writer.status == .writing else { throw writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir.")) }
                try await Task.sleep(for: .milliseconds(5))
            }
        }
        writer.endSession(atSourceTime: duration)
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir.")) }
    }

    private nonisolated static func metadata(_ identifier: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
        let item = AVMutableMetadataItem()
        item.identifier = identifier
        item.value = value as NSString
        return item
    }

    private nonisolated static func pixelBuffer(_ image: CGImage) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        let attributes = [kCVPixelBufferCGImageCompatibilityKey: true, kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary
        CVPixelBufferCreate(nil, image.width, image.height, kCVPixelFormatType_32BGRA, attributes, &buffer)
        guard let buffer else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return buffer
    }
}

/// The still image of the video: a music note, the title, the date, the duration and the settings.
private struct CardView: View {
    let card: RecordingVideo.Card
    let duration: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: card.symbol)
                .font(.system(size: 90, weight: .bold))
                .foregroundStyle(.green)
            Spacer()
            Text(card.title).font(.system(size: 44, weight: .bold))
            Text("\(card.date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Language.shared.locale))), \(Int(duration) / 60):\(String(format: "%02d", Int(duration) % 60)) min")
                .font(.system(size: 22))
                .foregroundStyle(.white.opacity(0.7))
            // With more than two inputs each line stays on one row, so the text fits the image.
            ForEach(card.lines, id: \.self) {
                Text($0).font(.system(size: 20)).lineLimit(card.lines.count > 4 ? 1 : nil).minimumScaleFactor(0.5)
            }
            Text("MobileLogicPro").font(.system(size: 16, weight: .bold)).foregroundStyle(.white.opacity(0.4))
        }
        .foregroundStyle(.white)
        .padding(36)
        .frame(width: 540, height: 540, alignment: .leading)
        .background(Color.black)
    }
}
