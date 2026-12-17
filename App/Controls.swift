import SwiftUI

/// Colors of the screen. The accent colors are system colors: orange, teal, purple and yellow for the channel strips, green for audio that runs, red for recording and overload.
enum Theme {
    static let ground = Color(red: 0.04, green: 0.04, blue: 0.047)
    static let bar = Color(red: 0.067, green: 0.067, blue: 0.078)
    static let card = Color(red: 0.082, green: 0.082, blue: 0.094)
    static let line = Color.white.opacity(0.08)
    static let fill = Color.white.opacity(0.10)
    static let secondary = Color(red: 0.63, green: 0.63, blue: 0.66)
    /// One color for each channel strip, in their order on the screen.
    static let tints: [Color] = [.orange, .teal, .purple, .yellow]
}

extension View {
    func card() -> some View {
        padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.line))
    }
}

/// Small heading in capitals for a group of controls.
struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .kerning(0.8)
            .foregroundStyle(Theme.secondary)
    }
}

struct SliderRow: View {
    let title: String
    let label: String
    @Binding var value: Float
    let range: ClosedRange<Float>

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(label).monospacedDigit().foregroundStyle(Theme.secondary)
            }
            .font(.subheadline)
            Slider(value: $value, in: range).accessibilityLabel(title)
        }
    }
}

func decibelLabel(_ gain: Float) -> String {
    gain > 0.001 ? String(format: "%+.1f dB", 20 * log10(gain)) : tr("Off", "Apagado")
}

func percentLabel(_ value: Float) -> String { "\(Int((value * 100).rounded())) %" }

/// Switch with the name of an effect. It has the color of the channel strip while the effect is on.
struct Chip: View {
    let title: String
    @Binding var on: Bool

    var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { on.toggle() }
        } label: {
            Text(title)
                .font(.subheadline.weight(on ? .bold : .semibold))
                .foregroundStyle(on ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.fill), in: RoundedRectangle(cornerRadius: 12))
        }
        .accessibilityAddTraits(on ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: on)
    }
}

/// A small label that turns red while `on` is true.
struct StatusLight: View {
    let title: String
    let on: Bool

    var body: some View {
        Text(title)
            .font(.caption2.bold())
            .foregroundStyle(on ? .white : Theme.secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .background(on ? Color.red : Color.clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(on ? Color.red : Color.white.opacity(0.25)))
            .accessibilityAddTraits(on ? .isSelected : [])
    }
}
