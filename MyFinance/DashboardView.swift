import SwiftUI
import Charts

private struct RunwayPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
}

struct DashboardView: View {
    @EnvironmentObject private var store: FinanceStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var onOpenTransactions: () -> Void = {}
    var onOpenCoach: () -> Void = {}
    var onAddTransaction: () -> Void = {}

    private let formatter = CurrencyFormatting()

    private var dashboard: FinanceDashboard {
        store.dashboard
    }

    private var leadingSuggestion: CoachSuggestion? {
        FinanceCoachEngine.suggestions(for: dashboard).first
    }

    private var visibleCommitments: [Commitment] {
        dashboard.commitments.filter { $0.amount > 0 }.sorted { $0.dueDate < $1.dueDate }
    }

    private var heroValue: Double {
        dashboard.monthlyTransactions.isEmpty ? dashboard.netBalance : dashboard.freeCashAfterTrackedSpending
    }

    private var heroValueLabel: String {
        dashboard.monthlyTransactions.isEmpty ? "Planned monthly cushion" : "Available after tracked spending"
    }

    private var heroStatusText: String {
        heroValue >= 0 ? "On track" : "Needs attention"
    }

    private var heroStatusTint: Color {
        heroValue >= 0 ? FinanceTheme.positive : FinanceTheme.negative
    }

    private var heroSummary: String {
        if dashboard.monthlyTransactions.isEmpty {
            if dashboard.netBalance >= 0 {
                return "Your current plan still leaves room after expected spending."
            }

            return "Planned spending is ahead of income. Tighten the month before it hardens."
        }

        if dashboard.freeCashAfterTrackedSpending >= 0 {
            return "Your live ledger still leaves controlled room after bills and tracked activity."
        }

        return "Recent activity has compressed the month. Protect bills first and cut optional spending."
    }

    private var heroSupport: String {
        if dashboard.monthlyTransactions.isEmpty {
            return "Add a few real transactions to move this screen from plan mode into reality mode."
        }

        return "The coach uses this number to judge whether a new purchase, savings move, or bill adjustment is still safe."
    }

    private var compactMetrics: [(String, String, String, Color, String, Color)] {
        [
            (
                "Income",
                formatter.string(from: dashboard.totalIncome),
                "Expected this month",
                FinanceTheme.accentMint,
                "arrow.down.circle.fill",
                FinanceTheme.ink
            ),
            (
                "Fixed bills",
                formatter.string(from: dashboard.fixedBills),
                "Protected commitments",
                FinanceTheme.warning,
                "lock.shield.fill",
                FinanceTheme.ink
            ),
            (
                dashboard.monthlyTransactions.isEmpty ? "Planned spend" : "Tracked spend",
                formatter.string(from: dashboard.monthlyTransactions.isEmpty ? dashboard.totalSpending : dashboard.trackedExpenses),
                dashboard.monthlyTransactions.isEmpty ? "Current plan total" : "Saved this month",
                FinanceTheme.info,
                "waveform.path.ecg.rectangle.fill",
                FinanceTheme.ink
            )
        ]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: FinanceSpacing.sectionGap) {
                FinanceTopBar(title: "Overview", subtitle: store.monthLabel) {
                    HStack(spacing: 10) {
                        StatusBadge(title: heroStatusText, tint: heroStatusTint)
                        AccountMenuButton()
                    }
                }

                heroCard
                spendingBreakdownCard
                metricStrip
                aiPriorityCard
                commitmentsCard
                supportCard
            }
            .padding(.horizontal, FinanceSpacing.screenPadding)
            .padding(.top, 18)
            .padding(.bottom, 110)
        }
        .accessibilityIdentifier("screen.dashboard")
    }

    private var heroCard: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 20) {
                SectionHeader(
                    eyebrow: "This month",
                    title: heroValueLabel,
                    detail: heroSummary,
                    accent: FinanceTheme.accentMint,
                    titleColor: .white,
                    detailColor: FinanceTheme.secondaryInk
                )

                HStack(alignment: .lastTextBaseline, spacing: 10) {
                    Text(formatter.string(from: heroValue))
                        .financeMetricText(
                            color: .white,
                            size: horizontalSizeClass == .compact ? 38 : 42
                        )

                    Text(dashboard.savingsRateText)
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(heroStatusTint)
                }

                Text(heroSupport)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)

                runwayCard

                HStack(spacing: 10) {
                    FinanceMetricBadge(
                        title: "Income",
                        value: formatter.string(from: dashboard.totalIncome),
                        tint: FinanceTheme.accentMint
                    )
                    FinanceMetricBadge(
                        title: "Next due",
                        value: dashboard.nextDueDateText,
                        tint: FinanceTheme.warning
                    )
                    FinanceMetricBadge(
                        title: dashboard.monthlyTransactions.isEmpty ? "Plan mode" : "Live mode",
                        value: dashboard.monthlyTransactions.isEmpty ? "Planned" : "Tracked",
                        tint: FinanceTheme.info
                    )
                }

                HStack(spacing: 10) {
                    Button("Open coach", action: onOpenCoach)
                        .buttonStyle(FinancePrimaryButtonStyle())

                    Button(dashboard.monthlyTransactions.isEmpty ? "Log activity" : "View activity", action: onOpenTransactions)
                        .buttonStyle(FinanceSecondaryButtonStyle())
                }
            }
        }
    }

    private var runwayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monthly runway")
                .font(.caption.weight(.semibold))
                .foregroundStyle(FinanceTheme.secondaryInk)

            Chart(runwayPoints) { point in
                AreaMark(
                    x: .value("Step", point.label),
                    y: .value("Value", point.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [FinanceTheme.info.opacity(0.22), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Step", point.label),
                    y: .value("Value", point.value)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(.init(lineWidth: 3, lineCap: .round))
                .foregroundStyle(FinanceTheme.chartGradient)

                PointMark(
                    x: .value("Step", point.label),
                    y: .value("Value", point.value)
                )
                .symbolSize(40)
                .foregroundStyle(point.value >= 0 ? FinanceTheme.accentMint : FinanceTheme.negative)
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(position: .bottom) { value in
                    AxisValueLabel {
                        if let label = value.as(String.self) {
                            Text(label)
                                .font(.caption2)
                                .foregroundStyle(FinanceTheme.mutedInk)
                        }
                    }
                }
            }
            .frame(height: 170)
        }
        .padding(16)
        .background(FinanceTheme.secondarySurface, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 0.8)
        )
    }

    private var metricStrip: some View {
        Group {
            if horizontalSizeClass == .compact {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(compactMetrics, id: \.0) { metric in
                            MetricTile(
                                title: metric.0,
                                value: metric.1,
                                subtitle: metric.2,
                                tint: metric.3,
                                symbol: metric.4,
                                valueColor: metric.5
                            )
                            .frame(width: 150)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(compactMetrics, id: \.0) { metric in
                        MetricTile(
                            title: metric.0,
                            value: metric.1,
                            subtitle: metric.2,
                            tint: metric.3,
                            symbol: metric.4,
                            valueColor: metric.5
                        )
                    }
                }
            }
        }
    }

    private var aiPriorityCard: some View {
        Group {
            if let leadingSuggestion {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .top) {
                            SectionHeader(
                                eyebrow: "AI priority",
                                title: "What deserves attention next",
                                detail: "The coach ranks pressure based on your plan and current month activity.",
                                accent: FinanceTheme.accentLavender
                            )

                            Spacer(minLength: 10)

                            Button("Open coach", action: onOpenCoach)
                                .buttonStyle(FinanceGhostButtonStyle(tint: FinanceTheme.info))
                        }

                        InsightCard(
                            tone: leadingSuggestion.emphasis,
                            title: leadingSuggestion.action,
                            detail: leadingSuggestion.detail,
                            action: leadingSuggestion.title,
                            symbol: leadingSuggestion.symbol
                        )
                    }
                }
            }
        }
    }

    private var spendingBreakdownCard: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeader(
                    eyebrow: "Spending mix",
                    title: "Where the month is carrying weight",
                    detail: dashboard.chartCategories.isEmpty
                        ? "Add a plan or a few real expenses to see which categories drive the month."
                        : "Use this to see which categories deserve the closest control first.",
                    accent: FinanceTheme.accentMint,
                    titleColor: .white,
                    detailColor: FinanceTheme.secondaryInk
                )

                if dashboard.chartCategories.isEmpty {
                    EmptyStateCard(
                        title: "No spending picture yet",
                        message: "Set plan amounts or log recent spending so the overview can show where money is actually going.",
                        actionTitle: "Log activity",
                        tint: FinanceTheme.accentMint,
                        action: onAddTransaction
                    )
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 20) {
                            donutChart
                            spendingLegend
                        }

                        VStack(spacing: 18) {
                            donutChart
                            spendingLegend
                        }
                    }
                }
            }
        }
    }

    private var donutChart: some View {
        Chart(dashboard.chartCategories) { category in
            SectorMark(
                angle: .value("Amount", category.amount),
                innerRadius: .ratio(0.66),
                angularInset: 3
            )
            .cornerRadius(8)
            .foregroundStyle(category.color)
        }
        .chartLegend(.hidden)
        .frame(height: 252)
        .overlay {
            VStack(spacing: 6) {
                Text("Largest category")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(FinanceTheme.secondaryInk.opacity(0.76))

                if let top = dashboard.chartCategories.max(by: { $0.amount < $1.amount }) {
                    Text(top.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(FinanceTheme.ink)

                    Text(formatter.string(from: top.amount))
                        .font(.system(size: horizontalSizeClass == .compact ? 21 : 24, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(top.color)
                }
            }
        }
    }

    private var spendingLegend: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(dashboard.chartCategories) { category in
                BreakdownLegendRow(
                    color: category.color,
                    title: category.name,
                    subtitle: category.isTracked ? "From saved activity" : "From your plan",
                    value: formatter.string(from: category.amount),
                    share: dashboard.percentageText(for: category)
                )
            }
        }
    }

    private var commitmentsCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader(
                    eyebrow: "Commitments",
                    title: visibleCommitments.isEmpty ? "No fixed bills are set yet" : "Bills you should protect first",
                    detail: visibleCommitments.isEmpty
                        ? "Set mortgage or lease amounts and due dates so the month has a stable baseline."
                        : "These dates anchor the month and define what must stay covered.",
                    accent: FinanceTheme.warning
                )

                if visibleCommitments.isEmpty {
                    EmptyStateCard(
                        title: "No commitments tracked",
                        message: "Add the fixed bills in your planner first. Everything else becomes clearer once those are protected.",
                        actionTitle: "Open planner",
                        tint: FinanceTheme.warning
                    )
                } else {
                    ForEach(visibleCommitments) { commitment in
                        CommitmentRow(
                            title: commitment.title,
                            dueLabel: "Due \(commitment.dueDate.formatted(date: .abbreviated, time: .omitted))",
                            amount: formatter.string(from: commitment.amount),
                            symbol: commitment.symbol,
                            tint: commitment.tint,
                            note: commitment.note
                        )
                    }
                }
            }
        }
    }

    private var supportCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    SectionHeader(
                        eyebrow: "Reality check",
                        title: dashboard.monthlyTransactions.isEmpty ? "Your dashboard is still running on the plan" : "Recent activity keeping the month honest",
                        detail: dashboard.monthlyTransactions.isEmpty
                            ? "Log a paycheck, bill, or everyday spend to move the overview from assumptions into live money behavior."
                            : "Saved activity is what lets the coach answer with context instead of generic advice.",
                        accent: FinanceTheme.info
                    )

                    Spacer(minLength: 10)

                    Button("Activity", action: onOpenTransactions)
                        .buttonStyle(FinanceGhostButtonStyle(tint: FinanceTheme.accentMint))
                }

                if dashboard.monthlyTransactions.isEmpty {
                    EmptyStateCard(
                        title: "No live transactions yet",
                        message: "Start with one real bill or deposit. The dashboard becomes much more trustworthy once it sees actual movement.",
                        actionTitle: "Add transaction",
                        tint: FinanceTheme.info,
                        action: onAddTransaction
                    )
                } else {
                    VStack(spacing: 12) {
                        ForEach(Array(dashboard.monthlyTransactions.prefix(3))) { transaction in
                            TransactionRowView(
                                transaction: transaction,
                                amountText: signedAmountText(for: transaction)
                            )
                        }
                    }
                }
            }
        }
    }

    private var runwayPoints: [RunwayPoint] {
        let income = max(dashboard.totalIncome, dashboard.effectiveIncomeForCoaching)
        let afterBills = income - dashboard.fixedBills
        let currentPosition = dashboard.monthlyTransactions.isEmpty ? dashboard.flexibleSpendingRoom : dashboard.freeCashAfterTrackedSpending

        return [
            RunwayPoint(label: "Income", value: income),
            RunwayPoint(label: "After bills", value: afterBills),
            RunwayPoint(label: "Current", value: currentPosition),
            RunwayPoint(label: "Month close", value: dashboard.netBalance)
        ]
    }

    private func signedAmountText(for transaction: LoggedTransaction) -> String {
        let prefix = transaction.kind == .income ? "+" : "-"
        return prefix + formatter.string(from: transaction.amount)
    }
}

#Preview {
    DashboardView()
        .environmentObject(FinanceStore())
        .environmentObject(AuthStore())
}
