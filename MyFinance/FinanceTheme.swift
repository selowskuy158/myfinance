import SwiftUI

enum FinanceTheme {
    static let background = Color(hex: 0x131314)
    static let backgroundTop = Color(hex: 0x18192B)
    static let backgroundBottom = Color(hex: 0x0F1220)

    static let surfaceLow = Color(hex: 0x1C1B1C)
    static let surface = Color(hex: 0x201F20)
    static let surfaceHigh = Color(hex: 0x24223A)
    static let surfaceBright = Color(hex: 0x3A393A)
    static let elevatedSurface = Color(hex: 0x171720)
    static let secondarySurface = Color(hex: 0x1B1A2F)
    static let tertiarySurface = Color(hex: 0x282646)

    static let border = Color(hex: 0x4B4356).opacity(0.12)
    static let divider = Color.clear
    static let glassFill = Color.white.opacity(0.035)

    static let ink = Color(hex: 0xF5F7FF)
    static let secondaryInk = Color(hex: 0xC9CDE2)
    static let mutedInk = Color(hex: 0x8E92A9)
    static let subtleInk = Color(hex: 0x676B80)

    static let positive = Color(hex: 0x00FBFB)
    static let positiveSoft = positive.opacity(0.14)
    static let info = Color(hex: 0x8A83FF)
    static let infoSoft = info.opacity(0.18)
    static let accentLavender = Color(hex: 0xE3B5FF)
    static let accentMint = Color(hex: 0x00FBFB)
    static let negative = Color(hex: 0xFFB4AB)
    static let negativeSoft = negative.opacity(0.14)
    static let warning = Color(hex: 0xFFABF3)
    static let warningSoft = warning.opacity(0.16)

    static let primaryAction = LinearGradient(
        colors: [accentLavender, Color(hex: 0x9300E2)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroGradient = LinearGradient(
        colors: [
            Color(hex: 0x222544),
            Color(hex: 0x1A1D34),
            Color(hex: 0x151622)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let chartGradient = LinearGradient(
        colors: [accentLavender.opacity(0.94), Color(hex: 0x9300E2).opacity(0.92)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cyanGradient = LinearGradient(
        colors: [Color.white, accentMint.opacity(0.96)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let tabBarBackground = Color(hex: 0x16151F).opacity(0.84)
}

enum FinanceSpacing {
    static let screenPadding: CGFloat = 20
    static let sectionGap: CGFloat = 24
    static let cardPadding: CGFloat = 20
    static let compact: CGFloat = 8
    static let regular: CGFloat = 12
    static let medium: CGFloat = 16
    static let large: CGFloat = 24
    static let xLarge: CGFloat = 32
}

enum FinanceRadius {
    static let card: CGFloat = 28
    static let panel: CGFloat = 22
    static let field: CGFloat = 18
    static let capsule: CGFloat = 999
    static let button: CGFloat = 20
}

enum FinanceShadow {
    static let ambient = Color.black.opacity(0.24)
    static let hero = Color.black.opacity(0.4)
    static let glow = FinanceTheme.accentLavender.opacity(0.24)
    static let cyanGlow = FinanceTheme.accentMint.opacity(0.2)
}

enum FinanceType {
    static func displayLarge() -> Font {
        .system(size: 38, weight: .bold, design: .default)
    }

    static func displayMedium() -> Font {
        .system(size: 30, weight: .bold, design: .default)
    }

    static func heroTitle() -> Font {
        .system(size: 34, weight: .bold, design: .default)
    }

    static func sectionTitle() -> Font {
        .system(size: 24, weight: .semibold, design: .default)
    }

    static func metricValue(size: CGFloat = 34) -> Font {
        .system(size: size, weight: .bold, design: .default)
    }

    static func label() -> Font {
        .system(size: 11, weight: .semibold, design: .default)
    }
}

extension View {
    func financeCardShadow() -> some View {
        shadow(color: FinanceShadow.ambient, radius: 20, y: 12)
    }

    func financeHeroShadow() -> some View {
        shadow(color: FinanceShadow.hero, radius: 28, y: 18)
    }

    func financeGlow(_ color: Color = FinanceShadow.glow) -> some View {
        shadow(color: color, radius: 16, y: 0)
    }
}

extension Text {
    func financeMetricText(color: Color = FinanceTheme.ink, size: CGFloat = 32) -> some View {
        self
            .font(FinanceType.metricValue(size: size))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.52)
            .allowsTightening(true)
            .contentTransition(.numericText())
            .foregroundStyle(color)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
