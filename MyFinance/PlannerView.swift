import SwiftUI

struct PlannerView: View {
    @EnvironmentObject private var store: FinanceStore

    private let formatter = CurrencyFormatting()

    private var dashboard: FinanceDashboard {
        store.dashboard
    }

    private var planStatusTitle: String {
        dashboard.netBalance >= 0 ? "The plan still leaves room" : "The current month needs a reset"
    }

    private var planStatusDetail: String {
        if dashboard.netBalance >= 0 {
            return "Use this screen to protect bills first, then decide how much flexibility the month can safely support."
        }

        return "Planned spending is ahead of income. Bring the month back into line here before everyday spending drifts further."
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: FinanceSpacing.sectionGap) {
                FinanceTopBar(title: "Planner", subtitle: store.monthLabel) {
                    HStack(spacing: 10) {
                        StatusBadge(title: dashboard.netBalance >= 0 ? "Stable" : "Tight", tint: dashboard.netBalance >= 0 ? FinanceTheme.accentMint : FinanceTheme.warning)
                        AccountMenuButton()
                    }
                }

                plannerHero
                planHealthCard
                incomeSection
                spendingSection
                dueDatesSection
            }
            .padding(.horizontal, FinanceSpacing.screenPadding)
            .padding(.top, 18)
            .padding(.bottom, 110)
        }
        .accessibilityIdentifier("screen.planner")
    }

    private var plannerHero: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeader(
                    eyebrow: "Monthly plan",
                    title: "Set income, fixed bills, and the room you want to keep.",
                    detail: "The planner defines the baseline the dashboard and coach use when they judge the month.",
                    accent: FinanceTheme.accentLavender,
                    titleColor: .white,
                    detailColor: FinanceTheme.secondaryInk
                )

                HStack {
                    DatePicker(
                        "",
                        selection: store.dateBinding(for: \.referenceMonth),
                        displayedComponents: .date
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(FinanceTheme.info)
                    .colorScheme(.dark)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(FinanceTheme.surfaceLow, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))

                    Spacer()

                    StatusBadge(title: planStatusTitle, tint: dashboard.netBalance >= 0 ? FinanceTheme.accentMint : FinanceTheme.warning)
                }

                HStack(spacing: 10) {
                    FinanceMetricBadge(
                        title: "Planned cushion",
                        value: formatter.string(from: dashboard.netBalance),
                        tint: dashboard.netBalance >= 0 ? FinanceTheme.accentMint : FinanceTheme.negative
                    )
                    FinanceMetricBadge(
                        title: "Fixed bills",
                        value: formatter.string(from: dashboard.fixedBills),
                        tint: FinanceTheme.warning
                    )
                    FinanceMetricBadge(
                        title: "Savings rate",
                        value: dashboard.savingsRateText,
                        tint: FinanceTheme.info
                    )
                }
            }
        }
    }

    private var planHealthCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader(
                    eyebrow: "Plan health",
                    title: planStatusTitle,
                    detail: planStatusDetail,
                    accent: dashboard.netBalance >= 0 ? FinanceTheme.accentMint : FinanceTheme.warning
                )

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    MetricTile(
                        title: "Available after bills",
                        value: formatter.string(from: dashboard.flexibleSpendingRoom),
                        subtitle: "Income minus protected commitments",
                        tint: FinanceTheme.info,
                        symbol: "lock.shield.fill",
                        valueColor: dashboard.flexibleSpendingRoom >= 0 ? FinanceTheme.ink : FinanceTheme.negative
                    )

                    MetricTile(
                        title: "Total planned spend",
                        value: formatter.string(from: dashboard.totalSpending),
                        subtitle: "Bills plus flexible categories",
                        tint: FinanceTheme.accentLavender,
                        symbol: "chart.bar.doc.horizontal.fill",
                        valueColor: FinanceTheme.ink
                    )
                }

                VStack(spacing: 12) {
                    summaryLine(title: "Income planned", value: formatter.string(from: dashboard.totalIncome))
                    summaryLine(title: "Protected commitments", value: formatter.string(from: dashboard.fixedBills))
                    summaryLine(title: "Flexible categories", value: formatter.string(from: dashboard.variableSpending))
                    summaryLine(title: "Net monthly position", value: formatter.string(from: dashboard.netBalance))
                }
            }
        }
    }

    private var incomeSection: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    eyebrow: "Income inputs",
                    title: "Tell the app what should arrive this month",
                    detail: "These amounts define the cash the rest of the plan can safely use.",
                    accent: FinanceTheme.accentMint
                )

                FlexibleCurrencyField(
                    title: "Primary income",
                    subtitle: "Main paycheck or wages",
                    value: store.binding(for: \.wages),
                    tint: FinanceTheme.accentMint
                )

                FlexibleCurrencyField(
                    title: "Side income",
                    subtitle: "Freelance, casual work, or extra deposits",
                    value: store.binding(for: \.sideIncome),
                    tint: FinanceTheme.info
                )
            }
        }
    }

    private var spendingSection: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader(
                    eyebrow: "Planned outflows",
                    title: "Protect the essentials, then define realistic flexibility",
                    detail: "Mortgage and car lease should be treated as protected. Groceries, utilities, and lifestyle should stay believable enough to manage in real life.",
                    accent: FinanceTheme.warning
                )

                VStack(alignment: .leading, spacing: 12) {
                    plannerGroupTitle("Fixed bills")

                    FlexibleCurrencyField(
                        title: "Mortgage",
                        subtitle: "Housing commitment",
                        value: store.binding(for: \.mortgage),
                        tint: FinanceTheme.warning
                    )

                    FlexibleCurrencyField(
                        title: "Car lease",
                        subtitle: "Vehicle commitment",
                        value: store.binding(for: \.carLease),
                        tint: FinanceTheme.info
                    )
                }

                VStack(alignment: .leading, spacing: 12) {
                    plannerGroupTitle("Flexible categories")

                    FlexibleCurrencyField(
                        title: "Groceries",
                        subtitle: "Core household essentials",
                        value: store.binding(for: \.groceries),
                        tint: TransactionCategory.groceries.tint
                    )

                    FlexibleCurrencyField(
                        title: "Utilities",
                        subtitle: "Recurring services and energy",
                        value: store.binding(for: \.utilities),
                        tint: FinanceTheme.warning
                    )

                    FlexibleCurrencyField(
                        title: "Lifestyle",
                        subtitle: "Eating out, entertainment, and optional spend",
                        value: store.binding(for: \.lifestyle),
                        tint: FinanceTheme.accentLavender
                    )
                }
            }
        }
    }

    private var dueDatesSection: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    eyebrow: "Due dates",
                    title: "Set when the fixed bills hit",
                    detail: "These dates anchor the overview and help the coach explain what must stay covered first.",
                    accent: FinanceTheme.info
                )

                plannerDateRow(title: "Mortgage due", selection: store.dateBinding(for: \.mortgageDueDate), tint: FinanceTheme.warning)
                plannerDateRow(title: "Car lease due", selection: store.dateBinding(for: \.carLeaseDueDate), tint: FinanceTheme.info)
            }
        }
    }

    private func plannerDateRow(title: String, selection: Binding<Date>, tint: Color) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text(selection.wrappedValue.formatted(date: .complete, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.mutedInk)
            }

            Spacer()

            DatePicker("", selection: selection, displayedComponents: .date)
                .labelsHidden()
                .tint(tint)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 1)
        )
    }

    private func plannerGroupTitle(_ title: String) -> some View {
        Text(title.uppercased())
            .font(FinanceType.label())
            .tracking(1.8)
            .foregroundStyle(FinanceTheme.mutedInk)
    }

    private func summaryLine(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(FinanceTheme.secondaryInk)

            Spacer()

            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(FinanceTheme.ink)
        }
    }
}

#Preview {
    PlannerView()
        .environmentObject(FinanceStore())
        .environmentObject(AuthStore())
}
