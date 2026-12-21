import Accelerate
import AVFoundation
import DSP
import Photos
import SwiftUI

/// Turns an audio recording into a video in the Photos app. The picture shows the instruments, the song and the settings, and it moves with the sound: the waveform lights up to the playhead, and the badge of the instrument grows with the level and sends out a ring at each new sound.
enum RecordingVideo {
    static let fps = 15

    /// One input in the picture.
    struct Track {
        let input: Int
        let icon: InstrumentIcon
        let tint: Color
        /// For example "Electric guitar".
        let name: String
        /// The preset, or the drum kit.
        let detail: String
        /// The effects that are on, for example "Drive" and "Delay Jungle".
        let effects: [String]
        let muted: Bool
    }

    /// What the picture shows.
    struct Card {
        let title: String
        let date: Date
        /// For example "Input 2".
        let tag: String
        /// For example "G major".
        let key: String
        let tempo: Int
        /// The mix has each input that is on, and the drums when a pad played. The video of one input has that input only.
        let tracks: [Track]
        /// For example "Raw signal without effects". nil for the mix.
        let note: String?
        /// The line about the sound problems during the recording.
        let checks: String
        /// True when `checks` reports no problem.
        let clean: Bool
        let isMix: Bool

        /// Card of the mix. `song` is the name of the song whose key, tempo and effects are in use, if there is one. `strips` is the number of channel strips on the screen. `drums` is the input number of the drums, nil when no drum played.
        init(song: String?, date: Date, settings: Settings, strips: Int, drums: Int?, checks: String, clean: Bool) {
            let inputs = (0..<strips).filter { settings[strip: $0].enabled }.map { Self.track(settings, strip: $0) }
            self.init(song: song, date: date, settings: settings, tag: tr("Mix", "Mezcla"), note: nil,
                      tracks: inputs + (drums.map { [Self.drums(settings, input: $0)] } ?? []), checks: checks, clean: clean, isMix: true)
        }

        /// Card of the drums, before the reverb. `input` is the input number of the drums.
        init(song: String?, date: Date, settings: Settings, drums input: Int, checks: String, clean: Bool) {
            self.init(song: song, date: date, settings: settings, tag: "\(tr("Input", "Entrada")) \(input)", note: "\(settings.kit.name), \(tr("without reverb", "sin reverb"))",
                      tracks: [Self.drums(settings, input: input)], checks: checks, clean: clean, isMix: false)
        }

        /// Card of the signal of one input of the interface before the channel strip. `input` is 1 to 4.
        init(song: String?, date: Date, settings: Settings, rawInput input: Int, checks: String, clean: Bool) {
            self.init(song: song, date: date, settings: settings, tag: "\(tr("Input", "Entrada")) \(input)", note: tr("Raw signal without effects", "Señal sin efectos"),
                      tracks: [Self.track(settings, strip: settings.strip(ofInput: input))], checks: checks, clean: clean, isMix: false)
        }

        private init(song: String?, date: Date, settings: Settings, tag: String, note: String?, tracks: [Track], checks: String, clean: Bool, isMix: Bool) {
            title = song ?? tr("Recording", "Grabación")
            self.date = date
            self.tag = tag
            key = "\(settings.noteNames[settings.key]) \(tr(name: settings.selectedScale.name).lowercased())"
            tempo = Int(settings.tempo)
            self.tracks = tracks
            self.note = note
            self.checks = checks
            self.clean = clean
            self.isMix = isMix
        }

        /// The colors of the channel strips on the screen, and pink for the drums.
        private static func track(_ settings: Settings, strip index: Int) -> Track {
            let strip = settings[strip: index]
            return Track(input: settings.input(ofStrip: index), icon: InstrumentIcon(strip.kind), tint: Theme.tints[index], name: tr(name: strip.kind.name),
                         detail: tr(name: strip.kind.presets[strip.preset].name), effects: strip.active, muted: strip.muted)
        }

        private static func drums(_ settings: Settings, input: Int) -> Track {
            Track(input: input, icon: .drums, tint: .pink, name: tr("Drums", "Batería"), detail: settings.kit.name, effects: [], muted: false)
        }

        var tints: [Color] { tracks.isEmpty ? [.green] : tracks.map(\.tint) }
        var icon: InstrumentIcon { isMix || tracks.isEmpty ? .mix : tracks[0].icon }
        /// White for the mix, the color of the input for the other videos.
        var accent: Color { isMix ? .white : tints[0] }
    }

    /// Writes the video next to the audio file, adds it to the Photos app and removes the video file. Throws when the user does not allow access to Photos or when the video cannot be written. The audio file stays.
    @MainActor
    static func save(audio: URL, card: Card) async throws {
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else {
            throw failure(tr("Access to Photos is off. Turn it on in Settings > Privacy & Security > Photos.", "El acceso a Fotos está apagado. Actívalo en Configuración > Privacidad y seguridad > Fotos."))
        }
        let video = audio.deletingPathExtension().appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: video) }
        try await make(audio: audio, card: card, video: video)
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .video, fileURL: video, options: nil)
        }
    }

    /// Writes the video of `audio` to the file `video`.
    @MainActor
    static func make(audio: URL, card: Card, video: URL) async throws {
        let sound = try await Sound.read(audio)
        guard let frames = Frames(card: card, sound: sound) else { throw failure(tr("The image of the video was not made.", "La imagen del video no se hizo.")) }
        try await write(frames: frames, audio: audio, to: video, title: card.title, date: card.date)
    }

    fileprivate nonisolated static func failure(_ text: String) -> NSError {
        NSError(domain: "MobileLogicPro", code: 4, userInfo: [NSLocalizedDescriptionKey: text])
    }

    /// The audio is copied without a new encoding, so it keeps its quality.
    private nonisolated static func write(frames: Frames, audio: URL, to output: URL, title: String, date: Date) async throws {
        try? FileManager.default.removeItem(at: output)
        let asset = AVURLAsset(url: audio)
        let duration = try await asset.load(.duration)
        guard let track = try await asset.loadTracks(withMediaType: .audio).first,
              let format = try await track.load(.formatDescriptions).first else { throw failure(tr("The recording cannot be read.", "La grabación no se puede leer.")) }

        let reader = try AVAssetReader(asset: asset)
        let audioOutput = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        reader.add(audioOutput)

        let side = Int(Layout.size * Layout.scale)
        let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
        let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: nil, sourceFormatHint: format)
        // Most of the picture stays the same, so a low bit rate keeps it sharp.
        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: side,
            AVVideoHeightKey: side,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 400_000,
                AVVideoMaxKeyFrameIntervalKey: fps * 20,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoAllowFrameReorderingKey: false,
            ],
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: videoInput, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: side,
            kCVPixelBufferHeightKey as String: side,
        ])
        writer.add(audioInput)
        writer.add(videoInput)
        writer.metadata = [metadata(.commonIdentifierTitle, title), metadata(.commonIdentifierCreationDate, ISO8601DateFormatter().string(from: date))]

        guard reader.startReading(), writer.startWriting() else { throw reader.error ?? writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir.")) }
        writer.startSession(atSourceTime: .zero)

        // The writer accepts data for one input only while the other input is not far behind. So each pass of the loop gives data to every input that is ready, and waits only when no input is ready.
        var sample = audioOutput.copyNextSampleBuffer()
        let count = Int(duration.seconds * Double(fps)) + 1
        var frame = 0
        var videoFinished = false
        while sample != nil || !videoFinished {
            var progressed = false
            if !videoFinished, videoInput.isReadyForMoreMediaData {
                if frame < count {
                    guard let buffer = frames.pixelBuffer(frame, pool: adaptor.pixelBufferPool),
                          adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps))) else {
                        throw writer.error ?? failure(tr("The video cannot be written.", "El video no se puede escribir."))
                    }
                    frame += 1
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
}

/// Loudness of a recording, from 0 for silence or 30 dB below the loudest moment, to 1 for the loudest moment.
private struct Sound {
    static let barCount = 96

    let duration: Double
    /// One value for each bar of the waveform.
    let bars: [Float]
    /// One value for each frame of the video. After a sound the level falls slowly, so the badge does not flicker.
    let levels: [Float]
    /// The frames where a new sound starts, for example a drum hit or a strum.
    let onsets: [Int]

    nonisolated static func read(_ url: URL) async throws -> Sound {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let window = AVAudioFrameCount(format.sampleRate) / AVAudioFrameCount(RecordingVideo.fps)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: window) else { throw RecordingVideo.failure(tr("The recording cannot be read.", "La grabación no se puede leer.")) }
        var rms: [Float] = []
        while file.framePosition < file.length {
            try file.read(into: buffer, frameCount: window)
            guard let data = buffer.floatChannelData, buffer.frameLength > 0 else { break }
            rms.append((0..<Int(format.channelCount)).map { vDSP.rootMeanSquare(UnsafeBufferPointer(start: data[$0], count: Int(buffer.frameLength))) }.max() ?? 0)
        }
        return Sound(duration: Double(file.length) / format.sampleRate, rms: rms)
    }

    /// `rms` has one value for each frame of the video.
    private nonisolated init(duration: Double, rms: [Float]) {
        self.duration = duration
        let loudest = rms.max() ?? 0
        // A recording that stays 60 dB below full level counts as silence, for example an input with nothing connected.
        func scaled(_ value: Float, range: Float) -> Float {
            loudest > 0.001 ? max(0, 1 + 20 * log10(max(value, 1e-9) / loudest) / range) : 0
        }
        bars = rms.isEmpty ? [Float](repeating: 0, count: Self.barCount) : (0..<Self.barCount).map { bar in
            let start = bar * rms.count / Self.barCount
            let part = rms[start..<max((bar + 1) * rms.count / Self.barCount, start + 1)]
            return scaled(part.reduce(0, +) / Float(part.count), range: 24)
        }
        var held: Float = 0
        var levels: [Float] = []
        var onsets: [Int] = []
        for (frame, value) in rms.map({ scaled($0, range: 30) }).enumerated() {
            // A new sound is clearly louder than the level that the sounds before it leave.
            if value > 0.4, value > held + 0.15, frame - (onsets.last ?? -RecordingVideo.fps) >= RecordingVideo.fps / 4 { onsets.append(frame) }
            held = max(value, held * 0.88)
            levels.append(held)
        }
        self.levels = levels
        self.onsets = onsets
    }
}

/// Positions in the picture, in points from the top left. The picture has 540 points at 2 pixels per point.
private struct Layout {
    static let size: CGFloat = 540
    static let scale: CGFloat = 2
    static let wave = CGRect(x: 32, y: 404, width: 476, height: 48)
    /// Top of the time under the waveform.
    static let timeTop: CGFloat = 460
    static let timeSize: CGFloat = 13

    let badgeCenter: CGPoint
    let badgeSize: CGFloat

    init(mix: Bool) {
        badgeCenter = mix ? CGPoint(x: 88, y: 122) : CGPoint(x: 270, y: 150)
        badgeSize = mix ? 104 : 150
    }

    /// The frames of the video count pixels from the bottom left.
    static func pixel(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * scale, y: (size - point.y) * scale)
    }

    static func pixel(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX * scale, y: (size - rect.maxY) * scale, width: rect.width * scale, height: rect.height * scale)
    }
}

/// The layers of the picture. Each frame draws them in this order: the card, the glow, the rings, the badge, the lit part of the waveform, the playhead and the time.
private struct Frames: @unchecked Sendable {
    let card: CGImage
    /// The square of the card around the badge with a light that is brighter at each step. The squares are opaque, so a frame copies the step of its level without blending, which is many times faster.
    let glows: [CGImage]
    let badge: CGImage
    let lit: CGImage
    let color: CGColor
    let font: UIFont
    let layout: Layout
    let sound: Sound

    @MainActor
    init?(card: RecordingVideo.Card, sound: Sound) {
        func render(_ view: some View) -> CGImage? {
            let renderer = ImageRenderer(content: view)
            renderer.scale = Layout.scale
            return renderer.cgImage
        }
        layout = Layout(mix: card.isMix)
        let tints = card.tints
        let litStyle = card.isMix
            ? AnyShapeStyle(LinearGradient(colors: tints.map { $0.mix(with: .white, by: 0.15) }, startPoint: .leading, endPoint: .trailing))
            : AnyShapeStyle(LinearGradient(colors: [tints[0], tints[0].mix(with: .white, by: 0.5), tints[0]], startPoint: .top, endPoint: .bottom))
        guard let base = render(CardView(card: card, sound: sound, layout: layout)),
              let badge = render(Badge(icon: card.icon, tints: tints, size: layout.badgeSize)),
              let lit = render(WaveShape(bars: sound.bars).fill(litStyle).frame(width: Layout.wave.width, height: Layout.wave.height)) else { return nil }
        self.card = Self.converted(base) ?? base
        self.badge = Self.converted(badge) ?? badge
        self.lit = Self.converted(lit) ?? lit
        let accent = UIColor(card.accent).cgColor
        color = accent
        guard let glows = Self.glows(over: self.card, color: accent, center: Layout.pixel(layout.badgeCenter), side: Int(layout.badgeSize * Layout.scale * 2.3) / 2 * 2) else { return nil }
        self.glows = glows
        font = .monospacedDigitSystemFont(ofSize: Layout.timeSize * Layout.scale, weight: .semibold)
        self.sound = sound
    }

    /// Squares of `side` pixels around `center` with a radial gradient over the card. `side` is even, so that the frames draw the squares on whole pixels, without a new sampling.
    private static func glows(over card: CGImage, color: CGColor, center: CGPoint, side: Int) -> [CGImage]? {
        guard let gradient = CGGradient(colorsSpace: nil, colors: [0.6, 0.25, 0].map { color.copy(alpha: $0) ?? color } as CFArray, locations: [0, 0.45, 1]) else { return nil }
        let middle = CGPoint(x: side / 2, y: side / 2)
        let images = (0..<10).compactMap { step -> CGImage? in
            let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            context?.draw(card, in: CGRect(x: middle.x - center.x, y: middle.y - center.y, width: CGFloat(card.width), height: CGFloat(card.height)))
            context?.setAlpha(0.2 + 0.8 * CGFloat(step) / 9)
            context?.drawRadialGradient(gradient, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: CGFloat(side / 2), options: [])
            return context?.makeImage()
        }
        return images.count == 10 ? images : nil
    }

    /// The image in the pixel format of the frames, so that each frame copies it without a conversion.
    private static func converted(_ image: CGImage) -> CGImage? {
        let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context?.makeImage()
    }

    func pixelBuffer(_ frame: Int, pool: CVPixelBufferPool?) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        guard let pool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer), bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        draw(frame, in: context)
        return buffer
    }

    private func draw(_ frame: Int, in context: CGContext) {
        let scale = Layout.scale
        context.draw(card, in: CGRect(x: 0, y: 0, width: card.width, height: card.height))
        let level = CGFloat(sound.levels.isEmpty ? 0 : sound.levels[min(frame, sound.levels.count - 1)])
        let center = Layout.pixel(layout.badgeCenter)
        func square(_ side: CGFloat) -> CGRect { CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side) }

        let glow = glows[Int((level * CGFloat(glows.count - 1)).rounded())]
        context.draw(glow, in: square(CGFloat(glow.width)))

        let life = RecordingVideo.fps * 6 / 5
        for onset in sound.onsets where onset <= frame && frame < onset + life {
            let progress = CGFloat(frame - onset) / CGFloat(life)
            context.setStrokeColor(color.copy(alpha: 0.7 * pow(1 - progress, 1.5)) ?? color)
            context.setLineWidth((1 + 4 * (1 - progress)) * scale)
            context.strokeEllipse(in: square(layout.badgeSize * (1 + 2.2 * progress) * scale))
        }

        context.draw(badge, in: square(CGFloat(badge.width) * (1 + 0.06 * level)))

        let wave = Layout.pixel(Layout.wave)
        let x = wave.minX + wave.width * CGFloat(min(1, Double(frame) / Double(RecordingVideo.fps) / max(sound.duration, 0.001)))
        context.saveGState()
        context.clip(to: CGRect(x: wave.minX, y: wave.minY, width: x - wave.minX, height: wave.height))
        context.draw(lit, in: wave)
        context.restoreGState()

        context.saveGState()
        context.setShadow(offset: .zero, blur: 10 * scale, color: color)
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.addPath(CGPath(roundedRect: CGRect(x: x - scale, y: wave.minY - 6 * scale, width: 2 * scale, height: wave.height + 12 * scale), cornerWidth: scale, cornerHeight: scale, transform: nil))
        context.fillPath()
        context.restoreGState()

        let text = NSAttributedString(string: CardView.time(Double(frame / RecordingVideo.fps)), attributes: [
            .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 0.9),
        ])
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: wave.minX, y: (Layout.size - Layout.timeTop) * scale - font.ascender)
        CTLineDraw(CTLineCreateWithAttributedString(text), context)
    }
}

/// The parts of the picture that stay the same: the background, the header, the text, the dark waveform and the line about the sound problems.
private struct CardView: View {
    let card: RecordingVideo.Card
    let sound: Sound
    let layout: Layout

    var body: some View {
        ZStack(alignment: .topLeading) {
            background
            header.place(CGRect(x: 32, y: 26, width: 476, height: 26))
            if card.isMix { mix } else { single }
            WaveShape(bars: sound.bars).fill(.white.opacity(0.16)).place(Layout.wave)
            Text(Self.time(sound.duration))
                .font(.system(size: Layout.timeSize, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.5))
                .place(CGRect(x: Layout.wave.minX, y: Layout.timeTop, width: Layout.wave.width, height: 18), alignment: .topTrailing)
            footer.place(CGRect(x: 32, y: 494, width: 476, height: 20))
        }
        .frame(width: Layout.size, height: Layout.size)
        .foregroundStyle(.white)
    }

    /// For example "3:07".
    static func time(_ seconds: Double) -> String {
        "\(Int(seconds) / 60):\(String(format: "%02d", Int(seconds) % 60))"
    }

    /// Light from the color of each input on a dark ground, and circles around the badge like the waves of a sound.
    private var background: some View {
        let center = UnitPoint(x: layout.badgeCenter.x / Layout.size, y: layout.badgeCenter.y / Layout.size)
        let spots: [UnitPoint] = [.init(x: 0.1, y: 0.15), .init(x: 0.95, y: 0.1), .init(x: 0.92, y: 0.8), .init(x: 0.08, y: 0.92), .init(x: 0.5, y: 0.5)]
        let glows: [(color: Color, center: UnitPoint, opacity: Double, radius: CGFloat)] = card.isMix
            ? card.tints.enumerated().map { ($0.element, spots[$0.offset % spots.count], 0.3, 340) }
            : [(card.tints[0], center, 0.5, 330), (card.tints[0].mix(with: .white, by: 0.3), .bottomTrailing, 0.2, 380), (card.tints[0], .bottomLeading, 0.1, 300)]
        return ZStack {
            Theme.ground
            ForEach(glows.indices, id: \.self) {
                RadialGradient(colors: [glows[$0].color.opacity(glows[$0].opacity), .clear], center: glows[$0].center, startRadius: 0, endRadius: glows[$0].radius)
            }
            ForEach(Array([20, 46, 78, 116, 160, 210].enumerated()), id: \.offset) { index, gap in
                Circle()
                    .stroke(.white.opacity(0.09 - Double(index) * 0.012), lineWidth: 1)
                    .frame(width: layout.badgeSize + 2 * gap, height: layout.badgeSize + 2 * gap)
                    .position(layout.badgeCenter)
            }
            RadialGradient(colors: [.clear, .black.opacity(0.5)], center: .center, startRadius: 230, endRadius: 420)
        }
        .frame(width: Layout.size, height: Layout.size)
    }

    private var header: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "waveform")
                Text("MOBILELOGICPRO").tracking(2.5)
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text(card.tag.uppercased())
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.5)
                .foregroundStyle(card.accent.mix(with: .white, by: 0.35))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(card.accent.opacity(0.18), in: Capsule())
                .overlay(Capsule().strokeBorder(card.accent.opacity(0.45)))
        }
    }

    /// One input: the badge in the middle, and the text under it.
    private var single: some View {
        VStack(spacing: 0) {
            Text(card.title).font(.system(size: 36, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5)
            Text(card.tracks.first?.name ?? "").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(card.accent.mix(with: .white, by: 0.3)).padding(.top, 6)
            if let note = card.note {
                Text(note).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.secondary).padding(.top, 3)
            }
            HStack(spacing: 8) {
                chip("music.note", card.key)
                chip("metronome.fill", "\(card.tempo) BPM")
                chip("calendar", date)
            }
            .padding(.top, 16)
        }
        .place(CGRect(x: 32, y: 244, width: 476, height: 150), alignment: .top)
    }

    /// The mix: the badge and the title at the top, and one row for each input.
    private var mix: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                Text(card.title).font(.system(size: 30, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.5)
                Text(date).font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.secondary).padding(.top, 2)
                HStack(spacing: 8) {
                    chip("music.note", card.key)
                    chip("metronome.fill", "\(card.tempo) BPM")
                }
                .padding(.top, 12)
            }
            .place(CGRect(x: 160, y: 76, width: 348, height: 100), alignment: .leading)
            // Up to three inputs have large rows. Five inputs fill the space with small rows.
            let compact = card.tracks.count > 3
            VStack(spacing: compact ? 3 : 8) {
                ForEach(card.tracks, id: \.input) { row($0, compact: compact) }
            }
            .place(CGRect(x: 32, y: 188, width: 476, height: 208), alignment: .center)
        }
    }

    private func row(_ track: RecordingVideo.Track, compact: Bool) -> some View {
        let chips = Array(track.effects.prefix(2)) + (track.effects.count > 2 ? ["+\(track.effects.count - 2)"] : [])
        return HStack(spacing: 10) {
            Text("\(track.input)").font(.system(size: 13, weight: .bold).monospacedDigit()).foregroundStyle(.white.opacity(0.4)).frame(width: 12)
            Badge(icon: track.icon, tints: [track.tint], size: compact ? 28 : 40)
            VStack(alignment: .leading, spacing: 0) {
                Text(track.name).font(.system(size: compact ? 15 : 17, weight: .bold, design: .rounded))
                Text(track.detail).font(.system(size: compact ? 12 : 13, weight: .medium)).foregroundStyle(Theme.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .opacity(track.muted ? 0.45 : 1)
            Spacer(minLength: 4)
            if track.muted {
                Image(systemName: "speaker.slash.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(.red)
            }
            ForEach(chips, id: \.self) {
                Text($0)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(track.tint.mix(with: .white, by: 0.4))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(track.tint.opacity(0.18), in: Capsule())
                    .fixedSize()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, compact ? 3 : 7)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(track.tint.opacity(0.3)))
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: card.clean ? "checkmark.seal.fill" : "exclamationmark.triangle.fill").foregroundStyle(card.clean ? .green : .orange)
            Text(card.checks).foregroundStyle(Theme.secondary).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
        }
        .font(.system(size: 13, weight: .medium))
    }

    private var date: String {
        card.date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Language.shared.locale))
    }

    private func chip(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).foregroundStyle(card.accent.mix(with: .white, by: 0.3))
            Text(text)
        }
        .font(.system(size: 13, weight: .semibold))
        .lineLimit(1)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white.opacity(0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
    }
}

/// A circle in the color of the input, or in the colors of all inputs for the mix, with the drawing of the instrument.
private struct Badge: View {
    let icon: InstrumentIcon
    let tints: [Color]
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(tints.count > 1
                ? AnyShapeStyle(AngularGradient(colors: tints + [tints[0]], center: .center))
                : AnyShapeStyle(LinearGradient(colors: [tints[0].mix(with: .white, by: 0.15), tints[0].mix(with: .black, by: 0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)))
            Circle().fill(LinearGradient(colors: [.white.opacity(0.3), .clear], startPoint: .top, endPoint: .center))
            Circle().strokeBorder(.white.opacity(0.3), lineWidth: max(1, size / 80))
            InstrumentIconShape(icon: icon)
                .fill(.white)
                .frame(width: size * 0.62, height: size * 0.62)
                .shadow(color: .black.opacity(0.3), radius: size / 40, y: size / 60)
        }
        .frame(width: size, height: size)
    }
}

/// Mirrored bars of the loudness, from the start of the recording on the left to its end on the right.
private struct WaveShape: Shape {
    let bars: [Float]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let pitch = rect.width / CGFloat(max(bars.count, 1))
        for (index, bar) in bars.enumerated() {
            let height = max(pitch * 0.6, CGFloat(bar) * rect.height)
            path.addRoundedRect(in: CGRect(x: rect.minX + CGFloat(index) * pitch + pitch * 0.2, y: rect.midY - height / 2, width: pitch * 0.6, height: height),
                                cornerSize: CGSize(width: pitch * 0.3, height: pitch * 0.3))
        }
        return path
    }
}

private extension View {
    /// Puts the view in `rect` of the picture.
    func place(_ rect: CGRect, alignment: Alignment = .topLeading) -> some View {
        frame(width: rect.width, height: rect.height, alignment: alignment).position(x: rect.midX, y: rect.midY)
    }
}
