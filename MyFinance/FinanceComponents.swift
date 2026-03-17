import SwiftUI

struct FinanceBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [FinanceTheme.backgroundTop, FinanceTheme.backgroundBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [FinanceTheme.accentLavender.opacity(0.18), .clear],
                center: .topTrailing,
                startRadius: 16,
                endRadius: 340
            )
            .offset(x: 54, y: -92)

            RadialGradient(
                colors: [FinanceTheme.info.opacity(0.12), .clear],
                center: .topLeading,
                startRadius: 24,
                endRadius: 260
            )
            .offset(x: -70, y: -50)

            RadialGradient(
                colors: [FinanceTheme.accentMint.opacity(0.08), .clear],
                center: .bottomLeading,
                startRadius: 18,
                endRadius: 280
            )
            .offset(x: -40, y: 120)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.04), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 160)
                .blur(radius: 40)
        }
        .ignoresSafeArea()
    }
}

struct GlassContainer<Content: View>: View {
    let tint: Color
    let content: Content

    init(tint: Color = FinanceTheme.glassFill, @ViewBuilder content: () -> Content) {
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        content
            .padding(FinanceSpacing.cardPadding)
            .background(
                FinanceTheme.surface.opacity(0.86)
                    .overlay(tint)
            )
            .clipShape(RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous)
                    .stroke(FinanceTheme.border, lineWidth: 0.8)
            )
            .financeCardShadow()
    }
}

struct SurfaceCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(FinanceSpacing.cardPadding)
            .background(FinanceTheme.surface, in: RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous)
                    .stroke(FinanceTheme.border, lineWidth: 0.8)
            )
            .financeCardShadow()
    }
}

struct DarkSurfaceCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(FinanceSpacing.cardPadding)
            .background(FinanceTheme.heroGradient, in: RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous)
                    .stroke(FinanceTheme.border, lineWidth: 0.8)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FinanceRadius.card, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.05), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.screen)
                    .opacity(0.45)
            }
            .financeHeroShadow()
    }
}

struct FinanceTopBar<Trailing: View>: View {
    let title: String
    let subtitle: String
    let trailing: Trailing

    init(
        title: String,
        subtitle: String,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(FinanceTheme.secondarySurface)
                    .frame(width: 44, height: 44)
                    .overlay {
                        Image(systemName: "waveform.path.ecg.rectangle.fill")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(FinanceTheme.accentLavender)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(FinanceTheme.ink)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(FinanceTheme.mutedInk)
                }
            }

            Spacer(minLength: 12)
            trailing
        }
    }
}

struct SectionHeader: View {
    let eyebrow: String
    let title: String
    let detail: String?
    let accent: Color
    let titleColor: Color
    let detailColor: Color

    init(
        eyebrow: String,
        title: String,
        detail: String? = nil,
        accent: Color = FinanceTheme.info,
        titleColor: Color = FinanceTheme.ink,
        detailColor: Color = FinanceTheme.secondaryInk
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.detail = detail
        self.accent = accent
        self.titleColor = titleColor
        self.detailColor = detailColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(eyebrow.uppercased())
                .font(FinanceType.label())
                .tracking(2.0)
                .foregroundStyle(accent)

            Text(title)
                .font(FinanceType.sectionTitle())
                .foregroundStyle(titleColor)
                .fixedSize(horizontal: false, vertical: true)

            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(detailColor)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct StatusBadge: View {
    let title: String
    let tint: Color

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .bold))
            .tracking(1.3)
            .foregroundStyle(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(tint.opacity(0.14), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.22), lineWidth: 1)
            )
    }
}

struct FinanceMetricBadge: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(FinanceType.label())
                .tracking(1.7)
                .foregroundStyle(FinanceTheme.mutedInk)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    let subtitle: String
    let tint: Color
    let symbol: String
    let valueColor: Color

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Circle()
                    .fill(tint.opacity(0.16))
                    .frame(width: 32, height: 32)
                    .overlay {
                        Image(systemName: symbol)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(tint)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(FinanceTheme.secondaryInk)

                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(FinanceTheme.mutedInk)
                        .lineLimit(2)
                }
            }

            Text(value)
                .financeMetricText(
                    color: valueColor,
                    size: horizontalSizeClass == .compact ? 23 : 25
                )

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 0.8)
        )
    }
}

struct InsightCard: View {
    let tone: Color
    let title: String
    let detail: String
    let action: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                Circle()
                    .fill(tone.opacity(0.14))
                    .frame(width: 38, height: 38)
                    .overlay {
                        Image(systemName: symbol)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(tone)
                    }

                Spacer(minLength: 10)
                StatusBadge(title: "Priority", tint: tone)
            }

            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(FinanceTheme.ink)

            Text(detail)
                .font(.subheadline)
                .foregroundStyle(FinanceTheme.secondaryInk)
                .lineSpacing(4)

            Text(action)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tone)
        }
        .padding(18)
        .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 1)
        )
    }
}

struct EmptyStateCard: View {
    let title: String
    let message: String
    let actionTitle: String
    let tint: Color
    var action: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(FinanceTheme.ink)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(FinanceTheme.secondaryInk)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            if let action {
                Button(actionTitle, action: action)
                    .buttonStyle(FinanceSecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 0.8)
        )
    }
}

struct CommitmentRow: View {
    let title: String
    let dueLabel: String
    let amount: String
    let symbol: String
    let tint: Color
    let note: String

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(tint.opacity(0.14))
                .frame(width: 50, height: 50)
                .overlay {
                    Image(systemName: symbol)
                        .font(.headline)
                        .foregroundStyle(tint)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text(dueLabel)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.secondaryInk)

                Text(note)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.mutedInk)
            }

            Spacer(minLength: 8)

            Text(amount)
                .font(.headline.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.66)
                .allowsTightening(true)
                .foregroundStyle(FinanceTheme.ink)
        }
        .padding(16)
        .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 0.8)
        )
    }
}

struct BreakdownLegendRow: View {
    let color: Color
    let title: String
    let subtitle: String
    let value: String
    let share: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.mutedInk)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(value)
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(FinanceTheme.ink)

                Text(share)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
            }
        }
        .padding(.vertical, 4)
    }
}

struct TransactionRowView: View {
    let transaction: LoggedTransaction
    let amountText: String
    var onEdit: (() -> Void)?

    var body: some View {
        Button {
            onEdit?()
        } label: {
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(transaction.category.tint)
                    .frame(width: 4)
                    .padding(.vertical, 14)
                    .padding(.leading, 2)

                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(FinanceTheme.secondarySurface.opacity(0.9))
                        .frame(width: 52, height: 52)
                        .overlay {
                            Image(systemName: transaction.category.symbol)
                                .font(.headline)
                                .foregroundStyle(transaction.category.tint)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(transaction.title)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(FinanceTheme.ink)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        Text("\(transaction.category.title) • \(transaction.date.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(FinanceTheme.mutedInk)
                            .lineLimit(1)

                        if !transaction.note.isEmpty {
                            Text(transaction.note)
                                .font(.caption)
                                .foregroundStyle(FinanceTheme.secondaryInk)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 10)

                    Text(amountText)
                        .font(.system(size: 21, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(transaction.kind == .income ? FinanceTheme.positive : FinanceTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.58)
                        .allowsTightening(true)
                }
                .padding(16)
            }
                .background(FinanceTheme.surface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                        .stroke(FinanceTheme.border, lineWidth: 0.8)
                )
        }
        .buttonStyle(.plain)
    }
}

struct CoachPromptChip: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FinanceTheme.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct FlexibleCurrencyField: View {
    let title: String
    let subtitle: String
    @Binding var value: Double
    let tint: Color

    @State private var text = ""
    private let formatter = CurrencyFormatting()

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.mutedInk)
            }

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                Text("$")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(tint)

                TextField(
                    "0",
                    text: Binding(
                        get: {
                            if text.isEmpty {
                                return formatter.editingString(from: value)
                            }
                            return text
                        },
                        set: { newValue in
                            text = formatter.sanitizedInput(newValue)
                            value = formatter.number(from: text)
                        }
                    )
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 22, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(FinanceTheme.ink)
                .frame(minWidth: 96)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
        }
        .padding(16)
        .background(FinanceTheme.surface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 0.8)
        )
    }
}

struct ProgressTrack: View {
    let ratio: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(FinanceTheme.surfaceBright.opacity(0.9))

                Capsule()
                    .fill(color)
                    .frame(width: max(12, proxy.size.width * min(max(ratio, 0), 1)))
                    .animation(.spring(response: 0.44, dampingFraction: 0.88), value: ratio)
            }
        }
        .frame(height: 8)
    }
}

struct RangeChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let backgroundColor = isSelected ? FinanceTheme.infoSoft : FinanceTheme.secondarySurface

        Button(action: action) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(isSelected ? FinanceTheme.info : FinanceTheme.mutedInk)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(backgroundColor, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct FinancePrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(FinanceTheme.background)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(FinanceTheme.primaryAction, in: RoundedRectangle(cornerRadius: FinanceRadius.button, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
            .shadow(color: FinanceTheme.accentLavender.opacity(0.22), radius: 22, y: 10)
    }
}

struct FinanceSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(FinanceTheme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(FinanceTheme.secondarySurface.opacity(configuration.isPressed ? 0.86 : 1), in: RoundedRectangle(cornerRadius: FinanceRadius.button, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.button, style: .continuous)
                    .stroke(FinanceTheme.border, lineWidth: 0.8)
            )
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct FinanceGhostButtonStyle: ButtonStyle {
    let tint: Color

    init(tint: Color = FinanceTheme.info) {
        self.tint = tint
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(tint.opacity(configuration.isPressed ? 0.16 : 0.08), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.12), lineWidth: 0.8)
            )
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
