import DSP
import SwiftUI

/// Drawing of a sound source for the badges of the recording videos. Each drawing is one white shape in a square of 100 by 100 units: holes in the shape show the details, for example the sound hole of a guitar or the black keys of a piano.
enum InstrumentIcon {
    case voice, acousticGuitar, electricGuitar, ukulele, piano, track, drums, mix

    init(_ instrument: Instrument) {
        switch instrument {
        case .voice: self = .voice
        case .acousticGuitar: self = .acousticGuitar
        case .electricGuitar: self = .electricGuitar
        case .piano: self = .piano
        case .ukulele: self = .ukulele
        case .track: self = .track
        }
    }

    var path: Path {
        switch self {
        case .voice: Self.microphone
        case .acousticGuitar: Self.acousticGuitarPath
        case .electricGuitar: Self.electricGuitarPath
        case .ukulele: Self.ukulelePath
        case .piano: Self.keyboard
        case .track: Self.waveform
        case .drums: Self.snare
        case .mix: Self.faders
        }
    }

    /// A studio microphone in its holder, on a stand.
    private static let microphone: Path = {
        let slots = (0..<5).map { box(39, 13 + CGFloat($0) * 7, 61, 16.5 + CGFloat($0) * 7, 1.75) }
        let head = slots.reduce(box(33, 4, 67, 58, 17)) { $0.subtracting($1) }
        var arc = Path()
        arc.move(to: CGPoint(x: 24, y: 32))
        arc.addLine(to: CGPoint(x: 24, y: 46))
        arc.addCurve(to: CGPoint(x: 76, y: 46), control1: CGPoint(x: 24, y: 81), control2: CGPoint(x: 76, y: 81))
        arc.addLine(to: CGPoint(x: 76, y: 32))
        let holder = arc.strokedPath(StrokeStyle(lineWidth: 5, lineCap: .round))
            .union(box(24, 36, 34, 40)).union(box(66, 36, 76, 40))
            .union(circle(24, 38, 4)).union(circle(76, 38, 4))
        return all([head, holder, box(47.5, 72, 52.5, 88), box(30, 87, 70, 94, 3.5)])
    }()

    /// Guitars stand upright in their square, then turn so that the neck points to the top right.
    private static let acousticGuitarPath: Path = {
        let pegs = [2.5, 6.5, 10.5].flatMap { [circle(41.5, $0 + 1, 1.8), circle(58.5, $0 + 1, 1.8)] }
        let guitar = all([circle(50, 73, 21), circle(50, 47, 15), box(46.5, 10, 53.5, 40), box(43, 0, 57, 14, 3)] + pegs)
            .subtracting(circle(50, 53, 6.5))
            .subtracting(box(42, 78, 58, 81.5, 1.5))
        return turned(guitar, 40)
    }()

    private static let electricGuitarPath: Path = {
        let body = all([
            circle(50, 72, 20),
            ellipse(50, 56, 17, 13),
            turned(ellipse(36.5, 43, 5.5, 14), -14, around: CGPoint(x: 36.5, y: 43)),
            turned(ellipse(64, 46.5, 5, 11.5), 16, around: CGPoint(x: 64, y: 46.5)),
            box(46.5, 10, 53.5, 50),
            box(46.5, 0, 59, 14, 3),
        ])
        let parts = [box(41, 57, 59, 60.5, 1.75), box(41, 65, 59, 68.5, 1.75), box(42, 76, 58, 79, 1.5), circle(61, 84, 2.2), circle(55.5, 88.5, 2.2)]
        return turned(parts.reduce(body) { $0.subtracting($1) }, 40)
    }()

    /// Shorter and rounder than the acoustic guitar, with four tuning pegs.
    private static let ukulelePath: Path = {
        let pegs = [13.0, 18.0].flatMap { [circle(42, $0, 2), circle(58, $0, 2)] }
        let ukulele = all([circle(50, 73, 15), circle(50, 54, 12.5), box(46.5, 22, 53.5, 45), box(44, 10, 56, 22, 3)] + pegs)
            .subtracting(circle(50, 57, 5))
            .subtracting(box(44, 76, 56, 79, 1.5))
        return turned(ukulele, 35, around: CGPoint(x: 50, y: 50))
    }()

    /// One octave of a keyboard below its cover.
    private static let keyboard: Path = {
        let width: CGFloat = 88 / 7
        let whites = (0..<7).map { box(6 + CGFloat($0) * width + 0.9, 33, 6 + CGFloat($0 + 1) * width - 0.9, 84, 2.5) }
        let blacks = [1, 2, 4, 5, 6].map { box(6 + CGFloat($0) * width - 4, 31, 6 + CGFloat($0) * width + 4, 62, 1.5) }
        return blacks.reduce(all([box(6, 18, 94, 29, 3)] + whites)) { $0.subtracting($1) }
    }()

    private static let waveform: Path = {
        let heights: [CGFloat] = [20, 42, 64, 86, 54, 74, 36, 58, 24]
        return all(heights.enumerated().map { box(10 + CGFloat($0.offset) * 9.5, 50 - $0.element / 2, 16 + CGFloat($0.offset) * 9.5, 50 + $0.element / 2, 3) })
    }()

    /// A snare drum with two crossed sticks. A gap around each stick keeps it apart from what is behind it.
    private static let snare: Path = {
        let shell = all([box(16, 50, 84, 82), ellipse(50, 82, 34, 9), ellipse(50, 50, 34, 9)])
        var drum = shell.subtracting(ellipse(50, 50, 31.5, 7.4)).union(ellipse(50, 50, 29.5, 5.8))
        for index in 0..<5 {
            let x = 24 + CGFloat(index) * 13
            drum = drum.subtracting(box(x - 1.5, 61, x + 1.5, 73, 1.5))
        }
        var hoop = Path()
        hoop.move(to: CGPoint(x: 16, y: 76))
        hoop.addCurve(to: CGPoint(x: 84, y: 76), control1: CGPoint(x: 16, y: 88), control2: CGPoint(x: 84, y: 88))
        drum = drum.subtracting(hoop.strokedPath(StrokeStyle(lineWidth: 2)))
        let left = line(18, 8, 62, 46, 4.5).union(circle(62, 46, 3.2))
        let right = line(82, 8, 38, 46, 4.5).union(circle(38, 46, 3.2))
        let gap = line(82, 8, 38, 46, 10).union(circle(38, 46, 5.5))
        return drum.subtracting(line(18, 8, 62, 46, 10)).subtracting(gap).union(left.subtracting(gap)).union(right)
    }()

    /// Three faders of a mixing desk.
    private static let faders: Path = {
        let caps = [(27.0, 64.0), (50.0, 32.0), (73.0, 50.0)]
        var path = all(caps.map { box($0.0 - 2, 8, $0.0 + 2, 92, 2) })
        for (x, y) in caps {
            path = path.subtracting(box(x - 13, y - 9, x + 13, y + 9, 5)).union(box(x - 10, y - 6, x + 10, y + 6, 3)).subtracting(box(x - 7, y - 1, x + 7, y + 1))
        }
        return path
    }()
}

/// The drawing of an icon, scaled to the frame of the view.
struct InstrumentIconShape: Shape {
    let icon: InstrumentIcon

    func path(in rect: CGRect) -> Path {
        icon.path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: rect.width / 100, y: rect.height / 100))
    }
}

private func all(_ paths: [Path]) -> Path {
    paths.dropFirst().reduce(paths[0]) { $0.union($1) }
}

private func box(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ radius: CGFloat = 0) -> Path {
    Path(roundedRect: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0), cornerRadius: radius)
}

private func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
    ellipse(x, y, radius, radius)
}

private func ellipse(_ x: CGFloat, _ y: CGFloat, _ radiusX: CGFloat, _ radiusY: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: x - radiusX, y: y - radiusY, width: 2 * radiusX, height: 2 * radiusY))
}

private func line(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ width: CGFloat) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: x0, y: y0))
    path.addLine(to: CGPoint(x: x1, y: y1))
    return path.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round))
}

/// Turns clockwise by `degrees` around `center`.
private func turned(_ path: Path, _ degrees: CGFloat, around center: CGPoint = CGPoint(x: 50, y: 50)) -> Path {
    path.applying(CGAffineTransform(translationX: center.x, y: center.y).rotated(by: degrees * .pi / 180).translatedBy(x: -center.x, y: -center.y))
}
