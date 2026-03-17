import Foundation
import SwiftUI

struct FinanceDashboard {
    let wages: Double
    let sideIncome: Double
    let categories: [SpendingCategory]
    let commitments: [Commitment]
    let transactions: [TransactionItem]
    let actualTransactions: [LoggedTransaction]
    let referenceMonth: Date

    var totalIncome: Double {
        wages + sideIncome
    }

    var totalSpending: Double {
        categories.reduce(0) { $0 + $1.amount }
    }

    var fixedBills: Double {
        commitments.reduce(0) { $0 + $1.amount }
    }

    var variableSpending: Double {
        totalSpending - fixedBills
    }

    var flexibleSpendingRoom: Double {
        totalIncome - fixedBills
    }

    var netBalance: Double {
        totalIncome - totalSpending
    }

    var savingsRateText: String {
        guard totalIncome > 0 else { return "0%" }
        return (netBalance / totalIncome).formatted(.percent.precision(.fractionLength(0)))
    }

    var nextDueDateText: String {
        commitments
            .filter { $0.amount > 0 }
            .sorted { $0.dueDate < $1.dueDate }
            .first?
            .dueDate
            .formatted(.dateTime.month(.abbreviated).day()) ?? "No due date"
    }

    var lastDueDateText: String {
        commitments
            .filter { $0.amount > 0 }
            .sorted { $0.dueDate > $1.dueDate }
            .first?
            .dueDate
            .formatted(.dateTime.month(.abbreviated).day()) ?? "No due date"
    }

    var monthProgress: Double {
        let calendar = Calendar.current
        guard calendar.isDate(referenceMonth, equalTo: .now, toGranularity: .month) else {
            return 1
        }

        let range = calendar.range(of: .day, in: .month, for: referenceMonth) ?? 1..<31
        let day = min(calendar.component(.day, from: .now), range.count)
        return max(0.05, min(1, Double(day) / Double(range.count)))
    }

    var monthlyTransactions: [LoggedTransaction] {
        let calendar = Calendar.current
        return actualTransactions
            .filter { calendar.isDate($0.date, equalTo: referenceMonth, toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    var trackedIncome: Double {
        monthlyTransactions
            .filter { $0.kind == .income }
            .reduce(0) { $0 + $1.amount }
    }

    var trackedExpenses: Double {
        monthlyTransactions
            .filter { $0.kind == .expense }
            .reduce(0) { $0 + $1.amount }
    }

    var trackedCashFlow: Double {
        trackedIncome - trackedExpenses
    }

    var effectiveIncomeForCoaching: Double {
        trackedIncome > 0 ? trackedIncome : totalIncome
    }

    var freeCashAfterTrackedSpending: Double {
        effectiveIncomeForCoaching - trackedExpenses - fixedBills
    }

    var topSpendingCategory: CategorySummary? {
        monthlyExpenseCategoryTotals.sorted { $0.total > $1.total }.first
    }

    var monthlyExpenseCategoryTotals: [CategorySummary] {
        let grouped = Dictionary(grouping: monthlyTransactions.filter { $0.kind == .expense }, by: \.category)
        return grouped
            .map { CategorySummary(category: $0.key, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.total > $1.total }
    }

    var chartCategories: [SpendingCategory] {
        if !monthlyExpenseCategoryTotals.isEmpty {
            return monthlyExpenseCategoryTotals.map {
                SpendingCategory(
                    name: $0.category.title,
                    amount: $0.total,
                    color: $0.category.tint,
                    isTracked: true
                )
            }
        }

        return categories.filter { $0.amount > 0 }
    }

    var liveFeed: [TransactionItem] {
        if !monthlyTransactions.isEmpty {
            return monthlyTransactions.map {
                TransactionItem(
                    title: $0.title,
                    amount: $0.kind == .income ? $0.amount : -$0.amount,
                    date: $0.date,
                    symbol: $0.category.symbol,
                    tint: $0.category.tint,
                    isIncome: $0.kind == .income
                )
            }
        }

        return transactions.filter { $0.amount != 0 }
    }

    var liveBudgetPressure: [CategorySummary] {
        TransactionCategory.expenseCases
            .map { category in
                CategorySummary(category: category, total: trackedAmount(for: category) - targetSpendByNow(for: category))
            }
            .sorted { $0.total > $1.total }
    }

    var strongestPressure: CategorySummary? {
        liveBudgetPressure.first(where: { $0.total > 0 })
    }

    func trackedAmount(for category: TransactionCategory) -> Double {
        monthlyTransactions
            .filter { $0.kind == .expense && $0.category == category }
            .reduce(0) { $0 + $1.amount }
    }

    func plannedAmount(for category: TransactionCategory) -> Double {
        switch category {
        case .salary:
            return wages
        case .sideIncome:
            return sideIncome
        case .mortgage:
            return categories.first(where: { $0.name == "Mortgage" })?.amount ?? 0
        case .carLease:
            return categories.first(where: { $0.name == "Car Lease" })?.amount ?? 0
        case .groceries:
            return categories.first(where: { $0.name == "Groceries" })?.amount ?? 0
        case .utilities:
            return categories.first(where: { $0.name == "Utilities" })?.amount ?? 0
        case .lifestyle:
            return categories.first(where: { $0.name == "Lifestyle" })?.amount ?? 0
        case .dining, .subscriptions, .travel, .savings:
            return 0
        }
    }

    func targetSpendByNow(for category: TransactionCategory) -> Double {
        plannedAmount(for: category) * monthProgress
    }

    func percentageText(for category: SpendingCategory) -> String {
        let total = chartCategories.reduce(0) { $0 + $1.amount }
        guard total > 0 else { return "0%" }
        return (category.amount / total).formatted(.percent.precision(.fractionLength(0)))
    }

    init(input: FinanceInput, loggedTransactions: [LoggedTransaction] = []) {
        wages = input.wages
        sideIncome = input.sideIncome
        referenceMonth = input.referenceMonth
        actualTransactions = loggedTransactions.sorted { $0.date > $1.date }

        categories = [
            SpendingCategory(name: "Mortgage", amount: input.mortgage, color: TransactionCategory.mortgage.tint, isTracked: false),
            SpendingCategory(name: "Car Lease", amount: input.carLease, color: TransactionCategory.carLease.tint, isTracked: false),
            SpendingCategory(name: "Groceries", amount: input.groceries, color: TransactionCategory.groceries.tint, isTracked: false),
            SpendingCategory(name: "Utilities", amount: input.utilities, color: TransactionCategory.utilities.tint, isTracked: false),
            SpendingCategory(name: "Lifestyle", amount: input.lifestyle, color: TransactionCategory.lifestyle.tint, isTracked: false)
        ]

        commitments = [
            Commitment(
                title: "Mortgage",
                amount: input.mortgage,
                dueDate: input.mortgageDueDate,
                symbol: "house.fill",
                note: "Home payment",
                tint: TransactionCategory.mortgage.tint
            ),
            Commitment(
                title: "Car Lease",
                amount: input.carLease,
                dueDate: input.carLeaseDueDate,
                symbol: "car.fill",
                note: "Vehicle payment",
                tint: TransactionCategory.carLease.tint
            )
        ]

        transactions = [
            TransactionItem(
                title: "Primary paycheck",
                amount: input.wages,
                date: Date.financeDate(2026, 3, 1),
                symbol: TransactionCategory.salary.symbol,
                tint: TransactionCategory.salary.tint,
                isIncome: true
            ),
            TransactionItem(
                title: "Freelance deposit",
                amount: input.sideIncome,
                date: Date.financeDate(2026, 3, 8),
                symbol: TransactionCategory.sideIncome.symbol,
                tint: TransactionCategory.sideIncome.tint,
                isIncome: true
            ),
            TransactionItem(
                title: "Mortgage paid",
                amount: -input.mortgage,
                date: input.mortgageDueDate,
                symbol: "house.circle.fill",
                tint: TransactionCategory.mortgage.tint,
                isIncome: false
            ),
            TransactionItem(
                title: "Car lease",
                amount: -input.carLease,
                date: input.carLeaseDueDate,
                symbol: "car.circle.fill",
                tint: TransactionCategory.carLease.tint,
                isIncome: false
            )
        ]
    }

    static let sample = FinanceDashboard(input: .sample)
}

enum FinanceCoachEngine {
    static func suggestions(for dashboard: FinanceDashboard) -> [CoachSuggestion] {
        let formatter = CurrencyFormatting()

        guard dashboard.totalIncome > 0 || dashboard.totalSpending > 0 || !dashboard.monthlyTransactions.isEmpty else {
            return [
                CoachSuggestion(
                    title: "Build a usable monthly baseline",
                    detail: "The coach becomes credible once it can see income, at least one fixed bill, and a few real transactions in motion.",
                    action: "Set the month up, then log your first real transaction.",
                    symbol: "sparkles.rectangle.stack.fill",
                    emphasis: FinanceTheme.info
                )
            ]
        }

        var items: [CoachSuggestion] = []

        if let pressure = dashboard.strongestPressure {
            let overshoot = formatter.string(from: pressure.total)
            let weeklyCorrection = formatter.string(from: max(pressure.total / 4, 15))
            items.append(
                CoachSuggestion(
                    title: "\(pressure.category.title) is the category putting the month under pressure",
                    detail: "Live spending is already \(overshoot) ahead of the month-to-date pace. If that continues, the remaining monthly cushion will tighten quickly.",
                    action: "Reduce about \(weeklyCorrection) per week from \(pressure.category.title.lowercased()) to bring the month back into line.",
                    symbol: pressure.category.symbol,
                    emphasis: pressure.category.tint
                )
            )
        } else if let topCategory = dashboard.topSpendingCategory {
            items.append(
                CoachSuggestion(
                    title: "\(topCategory.category.title) is carrying the most monthly weight",
                    detail: "You have logged \(formatter.string(from: topCategory.total)) there this month. It is not off track yet, but it is the category most likely to change the outcome.",
                    action: "Treat new \(topCategory.category.title.lowercased()) spending as a deliberate choice until fixed bills are fully protected.",
                    symbol: topCategory.category.symbol,
                    emphasis: topCategory.category.tint
                )
            )
        }

        if dashboard.netBalance < 0 {
            items.append(
                CoachSuggestion(
                    title: "The current plan is spending ahead of income",
                    detail: "Planned spending is above income by \(formatter.string(from: abs(dashboard.netBalance))). Optional purchases increase the chance of a late-month squeeze.",
                    action: "Reset discretionary categories first and keep mortgage plus car lease protected.",
                    symbol: "exclamationmark.triangle.fill",
                    emphasis: FinanceTheme.negative
                )
            )
        } else {
            items.append(
                CoachSuggestion(
                    title: "The plan still leaves a workable buffer",
                    detail: "After mapped spending, the month still leaves \(formatter.string(from: dashboard.netBalance)). Keeping part of that untouched improves resilience if spending drifts.",
                    action: "Reserve at least \(formatter.string(from: max(dashboard.fixedBills * 0.15, 250))) before making non-essential buys.",
                    symbol: "checkmark.shield.fill",
                    emphasis: FinanceTheme.positive
                )
            )
        }

        let trackedGap = dashboard.trackedCashFlow - dashboard.netBalance
        items.append(
            CoachSuggestion(
                title: "Plan versus reality should be checked every week",
                detail: "The live ledger shows \(formatter.string(from: dashboard.trackedCashFlow)) while the planner implies \(formatter.string(from: dashboard.netBalance)). The current variance is \(formatter.string(from: trackedGap)).",
                action: "Keep logging transactions so the coach is reading reality, not just assumptions.",
                symbol: "waveform.path.ecg.rectangle.fill",
                emphasis: FinanceTheme.info
            )
        )

        return items
    }

    static func response(to prompt: String, dashboard: FinanceDashboard) -> String {
        let formatter = CurrencyFormatting()
        let normalizedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let safetyBuffer = max(dashboard.fixedBills * 0.15, 250)

        if normalizedPrompt.contains("afford") || normalizedPrompt.contains("buy") {
            if dashboard.netBalance <= 0 {
                return "I would hold off. The month is already negative, so any new purchase weakens the plan further. Reset discretionary spending first and do not buy until the plan leaves at least \(formatter.string(from: safetyBuffer)) untouched after fixed bills."
            }

            let surplus = formatter.string(from: dashboard.netBalance)
            let buffer = formatter.string(from: safetyBuffer)
            return "Possibly, but only inside a controlled buffer. The plan leaves \(surplus) after mapped spending. Keep at least \(buffer) untouched, then test the purchase against what remains."
        }

        if normalizedPrompt.contains("save") || normalizedPrompt.contains("savings") {
            let category = dashboard.strongestPressure?.category.title.lowercased() ?? dashboard.topSpendingCategory?.category.title.lowercased() ?? "optional spending"
            return "The cleanest savings move is to tighten \(category) before changing any income assumptions. Keep fixed bills protected, reduce one discretionary lane by a manageable weekly amount, and move the difference into savings immediately."
        }

        if normalizedPrompt.contains("budget") || normalizedPrompt.contains("cut") {
            if let pressure = dashboard.strongestPressure {
                let overshoot = formatter.string(from: pressure.total)
                return "\(pressure.category.title) is the first place I would intervene. It is ahead of pace by about \(overshoot). Correcting that now is easier than trying to recover in the final week of the month."
            }

            return "Start where behavior is easiest to influence: groceries, lifestyle, and dining. Fixed bills are less flexible, so the fastest correction comes from discretionary categories."
        }

        if let pressure = dashboard.strongestPressure {
            let spend = formatter.string(from: dashboard.trackedAmount(for: pressure.category))
            return "The first category I would watch is \(pressure.category.title.lowercased()). You have already logged \(spend) there this month and it is running ahead of target pace. Keep fixed commitments covered, then slow that category before the drift compounds."
        }

        if dashboard.monthlyTransactions.isEmpty {
            return "You have a plan, but I still need real transactions to coach the month properly. Log income and a few core expenses so I can compare your plan with what is actually happening."
        }

        return "The month is workable right now. Keep fixed bills covered early, protect a cash buffer, and review the highest-spend category once a week so the plan stays grounded in reality."
    }

    static func streamSegments(for prompt: String, dashboard: FinanceDashboard) -> [String] {
        let words = response(to: prompt, dashboard: dashboard).split(separator: " ")
        var segments: [String] = []
        var index = 0

        while index < words.count {
            let next = min(index + 4, words.count)
            let chunk = words[index..<next].joined(separator: " ")
            segments.append(chunk + (next < words.count ? " " : ""))
            index = next
        }

        return segments
    }
}
