import Foundation

enum FinanceAPIError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Set a valid MyFinance server URL first."
        case .invalidResponse:
            return "The MyFinance server returned an invalid response."
        case .server(let message):
            return message
        }
    }
}

struct RemoteProfileSnapshot {
    let input: FinanceInput
}

protocol FinanceServicing {
    func fetchProfile(baseURLString: String) async throws -> RemoteProfileSnapshot
    func updateProfile(baseURLString: String, input: FinanceInput) async throws
    func fetchTransactions(baseURLString: String) async throws -> [LoggedTransaction]
    func createTransaction(baseURLString: String, transaction: LoggedTransaction) async throws -> LoggedTransaction
    func updateTransaction(baseURLString: String, transaction: LoggedTransaction) async throws -> LoggedTransaction
    func deleteTransaction(baseURLString: String, remoteID: String) async throws
    func fetchCoachHistory(baseURLString: String) async throws -> [CoachMessage]
}

final class FinanceAPIClient: FinanceServicing {
    private let session: URLSession
    private static let isoFormatter = ISO8601DateFormatter()
    private static let calendarDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    nonisolated init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchProfile(baseURLString: String) async throws -> RemoteProfileSnapshot {
        let data = try await request(path: "/api/profile", baseURLString: baseURLString, method: "GET")
        let remote = try JSONDecoder().decode(RemoteProfileResponse.self, from: data)
        return RemoteProfileSnapshot(input: remote.input)
    }

    func updateProfile(baseURLString: String, input: FinanceInput) async throws {
        let body = RemoteProfileRequest(from: input)
        let _ = try await request(path: "/api/profile", baseURLString: baseURLString, method: "PUT", body: body)
    }

    func fetchTransactions(baseURLString: String) async throws -> [LoggedTransaction] {
        let data = try await request(path: "/api/transactions", baseURLString: baseURLString, method: "GET")
        let remote = try JSONDecoder().decode([RemoteTransactionResponse].self, from: data)
        return remote.map { $0.transaction }.sorted { $0.date > $1.date }
    }

    func createTransaction(baseURLString: String, transaction: LoggedTransaction) async throws -> LoggedTransaction {
        let body = RemoteTransactionRequest(from: transaction)
        let data = try await request(path: "/api/transactions", baseURLString: baseURLString, method: "POST", body: body)
        let remote = try JSONDecoder().decode(RemoteTransactionResponse.self, from: data)
        return remote.transaction
    }

    func updateTransaction(baseURLString: String, transaction: LoggedTransaction) async throws -> LoggedTransaction {
        guard let remoteID = transaction.remoteID else {
            return try await createTransaction(baseURLString: baseURLString, transaction: transaction)
        }

        let body = RemoteTransactionRequest(from: transaction)
        let data = try await request(path: "/api/transactions/\(remoteID)", baseURLString: baseURLString, method: "PATCH", body: body)
        let remote = try JSONDecoder().decode(RemoteTransactionResponse.self, from: data)
        return remote.transaction
    }

    func deleteTransaction(baseURLString: String, remoteID: String) async throws {
        let _ = try await request(path: "/api/transactions/\(remoteID)", baseURLString: baseURLString, method: "DELETE")
    }

    func fetchCoachHistory(baseURLString: String) async throws -> [CoachMessage] {
        let data = try await request(path: "/api/ai-chat", baseURLString: baseURLString, method: "GET")
        let remote = try JSONDecoder().decode([RemoteCoachMessage].self, from: data)
        return remote.map { $0.message }
    }

    private func request(
        path: String,
        baseURLString: String,
        method: String
    ) async throws -> Data {
        let url = try endpoint(path: path, baseURLString: baseURLString)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30

        return try await perform(request)
    }

    private func request<T: Encodable>(
        path: String,
        baseURLString: String,
        method: String,
        body: T
    ) async throws -> Data {
        let url = try endpoint(path: path, baseURLString: baseURLString)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30

        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        return try await perform(request)
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw FinanceAPIError.invalidResponse
        }

        guard (200 ... 299).contains(http.statusCode) else {
            if let decoded = try? JSONDecoder().decode(RemoteErrorEnvelope.self, from: data), let error = decoded.error {
                throw FinanceAPIError.server(error)
            }

            throw FinanceAPIError.server("The MyFinance server returned \(http.statusCode).")
        }

        return data
    }

    private func endpoint(path: String, baseURLString: String) throws -> URL {
        let trimmed = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var components = URLComponents(string: trimmed) else {
            throw FinanceAPIError.invalidBaseURL
        }

        components.path = path
        guard let url = components.url else {
            throw FinanceAPIError.invalidBaseURL
        }
        return url
    }

    fileprivate static func parseDate(_ value: String) -> Date? {
        isoFormatter.date(from: value) ?? calendarDateFormatter.date(from: value)
    }
}

private struct RemoteProfileRequest: Encodable {
    let wages: Double
    let sideIncome: Double
    let mortgage: Double
    let carLease: Double
    let groceries: Double
    let utilities: Double
    let lifestyle: Double
    let mortgageDueDate: String
    let carLeaseDueDate: String
    let referenceMonth: String

    init(from input: FinanceInput) {
        wages = input.wages
        sideIncome = input.sideIncome
        mortgage = input.mortgage
        carLease = input.carLease
        groceries = input.groceries
        utilities = input.utilities
        lifestyle = input.lifestyle
        mortgageDueDate = input.mortgageDueDate.calendarDateString
        carLeaseDueDate = input.carLeaseDueDate.calendarDateString
        referenceMonth = input.referenceMonth.monthString
    }
}

private struct RemoteProfileResponse: Decodable {
    let wagesValue: Double
    let sideIncomeValue: Double
    let mortgageValue: Double
    let carLeaseValue: Double
    let groceriesValue: Double
    let utilitiesValue: Double
    let lifestyleValue: Double
    let mortgageDueDate: String?
    let carLeaseDueDate: String?
    let referenceMonth: String?

    var input: FinanceInput {
        FinanceInput(
            wages: wagesValue,
            sideIncome: sideIncomeValue,
            mortgage: mortgageValue,
            carLease: carLeaseValue,
            groceries: groceriesValue,
            utilities: utilitiesValue,
            lifestyle: lifestyleValue,
            mortgageDueDate: Self.parseDate(mortgageDueDate) ?? .now,
            carLeaseDueDate: Self.parseDate(carLeaseDueDate) ?? .now,
            referenceMonth: Self.parseMonth(referenceMonth) ?? Calendar.current.monthAnchor(for: .now)
        )
    }

    private static func parseDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        return FinanceAPIClient.parseDate(value)
    }

    private static func parseMonth(_ value: String?) -> Date? {
        guard let value else { return nil }
        return FinanceAPIClient.parseDate(value)
    }
}

private struct RemoteTransactionRequest: Encodable {
    let name: String
    let merchant: String?
    let amount: Double
    let type: String
    let category: String
    let occurredAt: String
    let notes: String?

    init(from transaction: LoggedTransaction) {
        name = transaction.title
        merchant = transaction.title
        amount = transaction.amount
        type = transaction.kind == .income ? "INCOME" : "EXPENSE"
        category = transaction.category.remoteValue
        occurredAt = transaction.date.calendarDateString
        notes = transaction.note.isEmpty ? nil : transaction.note
    }
}

private struct RemoteTransactionResponse: Decodable {
    let id: String
    let name: String
    let merchant: String?
    let amountValue: Double
    let type: String
    let category: String
    let occurredAt: String
    let notes: String?

    var transaction: LoggedTransaction {
        let kind: TransactionKind = type.uppercased() == "INCOME" ? .income : .expense
        return LoggedTransaction(
            remoteID: id,
            title: name,
            amount: amountValue,
            date: FinanceAPIClient.parseDate(occurredAt) ?? .now,
            category: .fromRemote(category, kind: kind),
            kind: kind,
            note: notes ?? ""
        )
    }
}

private struct RemoteCoachMessage: Decodable {
    let role: String
    let content: String
    let createdAt: String
    let usedLiveModel: Bool

    var message: CoachMessage {
        CoachMessage(
            role: role == "user" ? .user : .assistant,
            content: content,
            createdAt: FinanceAPIClient.parseDate(createdAt) ?? .now,
            usedStreaming: usedLiveModel
        )
    }
}

private struct RemoteErrorEnvelope: Decodable {
    let error: String?
}
