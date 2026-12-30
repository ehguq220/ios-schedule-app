import SwiftUI

enum PurpleTheme {
    static let bgTop = Color(hex: "#120C20")
    static let bgMid = Color(hex: "#090611")
    static let bgBottom = Color(hex: "#06040B")

    static let focusTop = Color(hex: "#34215A")
    static let focusMid = Color(hex: "#21153B")
    static let focusLower = Color(hex: "#0F091D")

    static let sheetBg = Color(hex: "#150F26")
    static let cardTop = Color(hex: "#1C162C")
    static let cardBottom = Color(hex: "#130F1F")
    static let inputBg = Color(hex: "#201738")

    static let accent = Color(hex: "#B192FF")
    static let accentBright = Color(hex: "#D2BFFF")
    static let accentDeep = Color(hex: "#8C62EC")
    static let accentMuted = Color(hex: "#A78BFA")

    static let textPrimary = Color.white
    static let textSecondary = Color(hex: "#E6DCFF").opacity(0.65)
    static let textTertiary = Color(hex: "#D8C7FF").opacity(0.42)

    static let cardBorder = Color(hex: "#B69CFF").opacity(0.16)
    static let pillBorder = Color(hex: "#C4B5FD").opacity(0.24)
    static let dashedBorder = Color(hex: "#B094FF").opacity(0.28)

    static var screenBackground: some View {
        ZStack {
            LinearGradient(
                colors: [bgTop, bgMid, bgBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [
                    Color(hex: "#9A72FF").opacity(0.26),
                    Color(hex: "#6642C6").opacity(0.08),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.0),
                startRadius: 10,
                endRadius: 340
            )
        }
        .ignoresSafeArea()
    }

    static var focusBackground: some View {
        ZStack {
            LinearGradient(
                colors: [focusTop, focusMid, focusLower, bgBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [
                    Color(hex: "#A880FF").opacity(0.35),
                    Color(hex: "#6A48CC").opacity(0.12),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.14),
                startRadius: 20,
                endRadius: 360
            )
        }
        .ignoresSafeArea()
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (177, 146, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

struct PurpleCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [PurpleTheme.cardTop.opacity(0.95), PurpleTheme.cardBottom.opacity(0.98)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(PurpleTheme.cardBorder, lineWidth: 1)
            )
            .shadow(color: Color(hex: "#05020E").opacity(0.38), radius: 10, x: 0, y: 4)
    }
}

struct GlassPillModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                Capsule()
                    .fill(Color(hex: "#221A36").opacity(0.84))
            )
            .overlay(
                Capsule()
                    .stroke(PurpleTheme.pillBorder, lineWidth: 1)
            )
            .shadow(color: Color(hex: "#080414").opacity(0.5), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func purpleCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(PurpleCardModifier(cornerRadius: cornerRadius))
    }

    func glassPill() -> some View {
        modifier(GlassPillModifier())
    }
}
