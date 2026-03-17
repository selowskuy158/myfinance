import Foundation
import SwiftUI

enum TransactionKind: String, Codable, CaseIterable, Identifiable {
    case income
    case expense

    var id: String { rawValue }

    var title: String {
        switch self {
        case .income:
            return "Income"
        case .expense:
            return "Expense"
        }
    }
}

enum TransactionCategory: String, Codable, CaseIterable, Identifiable {
    case salary
    case sideIncome
    case mortgage
    case carLease
    case groceries
    case utilities
    case lifestyle
    case dining
    case subscriptions
    case travel
    case savings

    var id: String { rawValue }

    static var incomeCases: [TransactionCategory] {
        [.salary, .sideIncome]
    }

    static var expenseCases: [TransactionCategory] {
        [.mortgage, .carLease, .groceries, .utilities, .lifestyle, .dining, .subscriptions, .travel, .savings]
    }

    var title: String {
        switch self {
        case .salary:
            return "Salary"
        case .sideIncome:
            return "Side Income"
        case .mortgage:
            return "Mortgage"
        case .carLease:
            return "Car Lease"
        case .groceries:
            return "Groceries"
        case .utilities:
            return "Utilities"
        case .lifestyle:
            return "Lifestyle"
        case .dining:
            return "Dining"
        case .subscriptions:
            return "Subscriptions"
        case .travel:
            return "Travel"
        case .savings:
            return "Savings"
        }
    }

    var symbol: String {
        switch self {
        case .salary:
            return "arrow.down.circle.fill"
        case .sideIncome:
            return "plus.circle.fill"
        case .mortgage:
            return "house.fill"
        case .carLease:
            return "car.fill"
        case .groceries:
            return "cart.fill"
        case .utilities:
            return "bolt.fill"
        case .lifestyle:
            return "sparkles"
        case .dining:
            return "fork.knife"
        case .subscriptions:
            return "play.rectangle.fill"
        case .travel:
            return "airplane"
        case .savings:
            return "banknote.fill"
        }
    }

    var tint: Color {
        switch self {
        case .salary, .sideIncome:
            return FinanceTheme.accentMint
        case .mortgage:
            return FinanceTheme.warning
        case .carLease:
            return FinanceTheme.info
        case .groceries:
            return Color(hex: 0x4ABFC7)
        case .utilities:
            return FinanceTheme.negative
        case .lifestyle:
            return FinanceTheme.accentLavender
        case .dining:
            return Color(hex: 0xD59FFF)
        case .subscriptions:
            return Color(hex: 0x7D8FFF)
        case .travel:
            return Color(hex: 0x7EAEFF)
        case .savings:
            return FinanceTheme.accentMint
        }
    }

    var plannerAmountKeyPath: WritableKeyPath<FinanceInput, Double>? {
        switch self {
        case .salary:
            return \.wages
        case .sideIncome:
            return \.sideIncome
        case .mortgage:
            return \.mortgage
        case .carLease:
            return \.carLease
        case .groceries:
            return \.groceries
        case .utilities:
            return \.utilities
        case .lifestyle:
            return \.lifestyle
        case .dining, .subscriptions, .travel, .savings:
            return nil
        }
    }

    var isFixedBill: Bool {
        self == .mortgage || self == .carLease
    }
}

enum CoachRole: String, Codable, Identifiable {
    case user
    case assistant

    var id: String { rawValue }
}

struct LoggedTransaction: Identifiable, Codable, Equatable {
    var id: UUID
    var remoteID: String?
    var title: String
    var amount: Double
    var date: Date
    var category: TransactionCategory
    var kind: TransactionKind
    var note: String

    init(
        id: UUID = UUID(),
        remoteID: String? = nil,
        title: String,
        amount: Double,
        date: Date,
        category: TransactionCategory,
        kind: TransactionKind,
        note: String = ""
    ) {
        self.id = id
        self.remoteID = remoteID
        self.title = title
        self.amount = amount
        self.date = date
        self.category = category
        self.kind = kind
        self.note = note
    }
}

struct CoachMessage: Identifiable, Codable, Equatable {
    var id: UUID
    var role: CoachRole
    var content: String
    var createdAt: Date
    var usedStreaming: Bool

    init(
        id: UUID = UUID(),
        role: CoachRole,
        content: String,
        createdAt: Date = .now,
        usedStreaming: Bool = false
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
        self.usedStreaming = usedStreaming
    }
}

struct FinanceWorkspace: Codable {
    var input: FinanceInput
    var transactions: [LoggedTransaction]
    var coachMessages: [CoachMessage]
    var coachAPIBaseURL: String

    static let empty = FinanceWorkspace(
        input: .sample,
        transactions: [],
        coachMessages: [],
        coachAPIBaseURL: CoachAPIConfiguration.defaultBaseURL
    )

    enum CodingKeys: String, CodingKey {
        case input
        case transactions
        case coachMessages
        case coachAPIBaseURL
    }

    init(input: FinanceInput, transactions: [LoggedTransaction], coachMessages: [CoachMessage], coachAPIBaseURL: String) {
        self.input = input
        self.transactions = transactions
        self.coachMessages = coachMessages
        self.coachAPIBaseURL = coachAPIBaseURL
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        input = try container.decode(FinanceInput.self, forKey: .input)
        transactions = try container.decodeIfPresent([LoggedTransaction].self, forKey: .transactions) ?? []
        coachMessages = try container.decodeIfPresent([CoachMessage].self, forKey: .coachMessages) ?? []
        coachAPIBaseURL = try container.decodeIfPresent(String.self, forKey: .coachAPIBaseURL) ?? CoachAPIConfiguration.defaultBaseURL
    }
}

struct TransactionArchiveMetrics: Equatable {
    let income: Double
    let expenses: Double
    let net: Double
    let transactionCount: Int

    static let empty = TransactionArchiveMetrics(
        income: 0,
        expenses: 0,
        net: 0,
        transactionCount: 0
    )
}

struct TransactionArchiveSection: Identifiable, Equatable {
    let date: Date
    let entries: [LoggedTransaction]

    var id: Date { date }
}

struct TransactionEditorDraft: Equatable {
    var id: UUID?
    var title = ""
    var amount = ""
    var date = Date.now
    var kind: TransactionKind = .expense
    var category: TransactionCategory = .groceries
    var note = ""

    var isEditing: Bool {
        id != nil
    }

    static let empty = TransactionEditorDraft()
}

struct FinanceInput: Codable, Equatable {
    var wages: Double
    var sideIncome: Double
    var mortgage: Double
    var carLease: Double
    var groceries: Double
    var utilities: Double
    var lifestyle: Double
    var mortgageDueDate: Date
    var carLeaseDueDate: Date
    var referenceMonth: Date

    static let sample = FinanceInput(
        wages: 0,
        sideIncome: 0,
        mortgage: 0,
        carLease: 0,
        groceries: 0,
        utilities: 0,
        lifestyle: 0,
        mortgageDueDate: .now,
        carLeaseDueDate: .now,
        referenceMonth: .now
    )

    static let demo = FinanceInput(
        wages: 4_850,
        sideIncome: 620,
        mortgage: 1_650,
        carLease: 320,
        groceries: 420,
        utilities: 190,
        lifestyle: 360,
        mortgageDueDate: .financeDate(2026, 4, 5),
        carLeaseDueDate: .financeDate(2026, 4, 19),
        referenceMonth: .financeDate(2026, 4, 1)
    )
}

struct SpendingCategory: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let amount: Double
    let color: Color
    let isTracked: Bool
}

struct Commitment: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let amount: Double
    let dueDate: Date
    let symbol: String
    let note: String
    let tint: Color
}

struct TransactionItem: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let amount: Double
    let date: Date
    let symbol: String
    let tint: Color
    let isIncome: Bool

    var amountText: String {
        CurrencyFormatting().signedString(from: amount)
    }
}

struct CategorySummary: Identifiable, Equatable {
    let id = UUID()
    let category: TransactionCategory
    let total: Double
}

struct CoachSuggestion: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let detail: String
    let action: String
    let symbol: String
    let emphasis: Color
}

struct CurrencyFormatting {
    func string(from value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    func signedString(from value: Double) -> String {
        let prefix = value >= 0 ? "+" : "-"
        return "\(prefix)\(string(from: abs(value)))"
    }

    func editingString(from value: Double) -> String {
        if value.rounded() == value {
            return String(Int(value))
        }

        return value.formatted(.number.precision(.fractionLength(0...2)))
    }

    func number(from text: String) -> Double {
        let filtered = sanitizedInput(text).replacingOccurrences(of: ",", with: "")
        return Double(filtered) ?? 0
    }

    func sanitizedInput(_ text: String) -> String {
        var result = ""
        var hasDecimalSeparator = false

        for character in text {
            if character.isWholeNumber {
                result.append(character)
                continue
            }

            if character == "." && !hasDecimalSeparator {
                result.append(character)
                hasDecimalSeparator = true
            }
        }

        return result
    }
}

extension Date {
    static func financeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }

    var calendarDateString: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }

    var monthString: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: self)
    }
}

extension Calendar {
    func monthAnchor(for date: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: date)) ?? date
    }
}

extension TransactionCategory {
    static func fromRemote(_ value: String, kind: TransactionKind) -> TransactionCategory {
        let normalized = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "_", with: " ")

        switch normalized {
        case "salary":
            return .salary
        case "side income", "sideincome", "income":
            return kind == .income ? .sideIncome : .lifestyle
        case "mortgage", "housing":
            return .mortgage
        case "car lease", "vehicle", "car":
            return .carLease
        case "groceries":
            return .groceries
        case "utilities":
            return .utilities
        case "lifestyle":
            return .lifestyle
        case "dining", "food", "restaurant":
            return .dining
        case "subscriptions":
            return .subscriptions
        case "travel":
            return .travel
        case "savings":
            return .savings
        default:
            return kind == .income ? .sideIncome : .lifestyle
        }
    }

    var remoteValue: String {
        switch self {
        case .salary:
            return "Salary"
        case .sideIncome:
            return "Side Income"
        case .mortgage:
            return "Housing"
        case .carLease:
            return "Car Lease"
        case .groceries:
            return "Groceries"
        case .utilities:
            return "Utilities"
        case .lifestyle:
            return "Lifestyle"
        case .dining:
            return "Dining"
        case .subscriptions:
            return "Subscriptions"
        case .travel:
            return "Travel"
        case .savings:
            return "Savings"
        }
    }
}

extension FinanceWorkspace {
    static let demo = FinanceWorkspace(
        input: .demo,
        transactions: [
            LoggedTransaction(
                title: "Salary",
                amount: 4_850,
                date: .financeDate(2026, 4, 1),
                category: .salary,
                kind: .income,
                note: "Primary salary deposit"
            ),
            LoggedTransaction(
                title: "Client invoice",
                amount: 620,
                date: .financeDate(2026, 4, 7),
                category: .sideIncome,
                kind: .income,
                note: "Freelance product design work"
            ),
            LoggedTransaction(
                title: "Mortgage",
                amount: 1_650,
                date: .financeDate(2026, 4, 5),
                category: .mortgage,
                kind: .expense,
                note: "Housing payment"
            ),
            LoggedTransaction(
                title: "Car lease",
                amount: 320,
                date: .financeDate(2026, 4, 12),
                category: .carLease,
                kind: .expense,
                note: "Vehicle repayment"
            ),
            LoggedTransaction(
                title: "Woolworths",
                amount: 138,
                date: .financeDate(2026, 4, 13),
                category: .groceries,
                kind: .expense,
                note: "Weekly grocery run"
            ),
            LoggedTransaction(
                title: "Origin Energy",
                amount: 112,
                date: .financeDate(2026, 4, 15),
                category: .utilities,
                kind: .expense,
                note: "Electricity bill"
            ),
            LoggedTransaction(
                title: "Dinner with friends",
                amount: 46,
                date: .financeDate(2026, 4, 16),
                category: .dining,
                kind: .expense,
                note: "Friday night dinner"
            ),
            LoggedTransaction(
                title: "Streaming bundle",
                amount: 24,
                date: .financeDate(2026, 4, 17),
                category: .subscriptions,
                kind: .expense,
                note: "Entertainment subscriptions"
            ),
            LoggedTransaction(
                title: "Sneakers",
                amount: 118,
                date: .financeDate(2026, 4, 18),
                category: .lifestyle,
                kind: .expense,
                note: "Unplanned lifestyle spend"
            )
        ],
        coachMessages: [
            CoachMessage(
                role: .assistant,
                content: "I can read your plan, recent activity, and next due bills before I answer. Ask whether a purchase is safe, where the month is drifting, or what to protect first.",
                createdAt: .financeDate(2026, 4, 18),
                usedStreaming: false
            ),
            CoachMessage(
                role: .user,
                content: "Can I spend $140 on a weekend trip this month?",
                createdAt: .financeDate(2026, 4, 18),
                usedStreaming: false
            ),
            CoachMessage(
                role: .assistant,
                content: "Yes, but only if you keep lifestyle spending close to plan for the rest of the month. After income, bills, and tracked spending, your remaining room is still positive, and lifestyle is the category most likely to drift next.",
                createdAt: .financeDate(2026, 4, 18),
                usedStreaming: false
            )
        ],
        coachAPIBaseURL: ""
    )
}
