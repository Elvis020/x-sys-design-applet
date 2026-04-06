import SwiftUI

// MARK: – Color tokens
extension Color {
    // Surfaces
    static let dsBg           = Color(white: 0.060)   // #0F0F0F
    static let dsSurface      = Color(white: 0.096)   // #181818
    static let dsSurfaceHigh  = Color(white: 0.130)   // #212121

    // Borders
    static let dsBorder       = Color.white.opacity(0.07)
    static let dsBorderFaint  = Color.white.opacity(0.04)

    // Text
    static let dsPrimary      = Color(white: 0.920)   // #EBEBEB
    static let dsSecondary    = Color(white: 0.400)   // #666666

    // Accent — warm amber (editorial highlight)
    static let dsAccent       = Color(red: 0.910, green: 0.640, blue: 0.130) // #E8A321

    // Semantic
    static let dsSuccess      = Color(red: 0.204, green: 0.839, blue: 0.549) // #34D68C
    static let dsError        = Color(red: 0.973, green: 0.443, blue: 0.443) // #F87171
}

// MARK: – Typography (Barlow)
// Install with: brew install --cask font-barlow
extension Font {
    static func mono(_ size: CGFloat, weight: Weight = .regular) -> Font {
        Font.custom("Barlow", size: size).weight(weight)
    }
    static let dsDisplay = mono(20, weight: .semibold)
    static let dsTitle   = mono(15, weight: .semibold)
    static let dsBody    = mono(13)
    static let dsSmall   = mono(12)
    static let dsCaption = mono(11)
    static let dsLabel   = mono(11, weight: .medium)
}

// MARK: – Card modifier
struct DSCard: ViewModifier {
    var padding: CGFloat = 14
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.dsSurface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.dsBorder, lineWidth: 1)
            )
    }
}

extension View {
    func dsCard(padding: CGFloat = 14) -> some View {
        modifier(DSCard(padding: padding))
    }
}

// MARK: – Pulsing dots (generating / loading indicator)
struct PulsingDots: View {
    @State private var active = 0
    let timer = Timer.publish(every: 0.35, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .frame(width: 4, height: 4)
                    .foregroundStyle(i == active ? Color.dsAccent : Color.dsSecondary)
                    .scaleEffect(i == active ? 1.35 : 1.0)
                    .animation(.easeInOut(duration: 0.2), value: active)
            }
        }
        .onReceive(timer) { _ in active = (active + 1) % 3 }
    }
}

// MARK: – Hover button row (menu bar style)
struct HoverRow<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: () -> Content
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            content()
                .contentShape(Rectangle())
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(hovered ? Color.white.opacity(0.05) : Color.clear)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
