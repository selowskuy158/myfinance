import Foundation
import Combine
import SwiftUI

struct TransactionArchiveDatabase {
    private struct ArchiveRecord: Codable {
        var transactions: [LoggedTransaction]
    }

    let fileURL: URL

    init(fileURL: URL = TransactionArchiveDatabase.defaultURL()) {
        self.fileURL = fileURL
    }

    func loadTransactions() -> [LoggedTransaction] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }

        let decoder = JSONDecoder()
        if let record = try? decoder.decode(ArchiveRecord.self, from: data) {
            return record.transactions.sorted { $0.date > $1.date }
        }

        return []
    }

    func saveTransactions(_ transactions: [LoggedTransaction]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: nil
        )

        let record = ArchiveRecord(transactions: transactions.sorted { $0.date > $1.date })
        guard let data = try? encoder.encode(record) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func defaultURL() -> URL {
        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())

        return baseURL
            .appendingPathComponent("MyFinance", isDirectory: true)
            .appendingPathComponent("transaction-archive.json")
    }
}

@MainActor
final class FinanceStore: ObservableObject {
    @Published var input: FinanceInput {
        didSet {
            persist()
            scheduleProfileSyncIfNeeded()
        }
    }
    @Published var transactions: [LoggedTransaction] {
        didSet { persist() }
    }
    @Published var coachMessages: [CoachMessage] {
        didSet { persist() }
    }
    @Published var coachAPIBaseURL: String {
        didSet { persist() }
    }
    @Published var isStreamingCoachReply = false
    @Published var coachStatusMessage: String?
    @Published var coachErrorMessage: String?
    @Published var usingRemoteCoach = false
    @Published var isSyncingRemoteData = false
    @Published var syncErrorMessage: String?

    private let storageKey: String
    private let persistChanges: Bool
    private let transactionDatabase: TransactionArchiveDatabase
    private let coachAPIClient = CoachAPIClient()
    private let financeAPIClient: FinanceServicing
    private let remoteBaseURLString: String
    private let remoteAccountID: String?
    private var isApplyingRemoteSnapshot = false
    private var profileSyncTask: Task<Void, Never>?

    init(
        workspace: FinanceWorkspace? = nil,
        storageKey: String = "MyFinance.workspace.v2",
        persistChanges: Bool = true,
        transactionDatabase: TransactionArchiveDatabase? = nil,
        remoteBaseURLString: String = CoachAPIConfiguration.defaultBaseURL,
        remoteAccountID: String? = nil,
        financeAPIClient: FinanceServicing = FinanceAPIClient()
    ) {
        self.storageKey = storageKey
        self.persistChanges = persistChanges
        self.transactionDatabase = transactionDatabase ?? TransactionArchiveDatabase()
        self.remoteBaseURLString = remoteBaseURLString
        self.remoteAccountID = remoteAccountID
        self.financeAPIClient = financeAPIClient

        let resolvedWorkspace: FinanceWorkspace
        let resolvedTransactions: [LoggedTransaction]
        if let workspace {
            resolvedWorkspace = workspace
            resolvedTransactions = workspace.transactions.sorted { $0.date > $1.date }
        } else {
            AppLaunchConfiguration.prepareWorkspaceState(storageKey: storageKey, transactionDatabase: self.transactionDatabase)
            let decoder = JSONDecoder()
            if
                let data = UserDefaults.standard.data(forKey: storageKey),
                let workspace = try? decoder.decode(FinanceWorkspace.self, from: data)
            {
                resolvedWorkspace = workspace
            } else {
                resolvedWorkspace = .empty
            }

            let databaseTransactions = self.transactionDatabase.loadTransactions()
            if databaseTransactions.isEmpty {
                resolvedTransactions = resolvedWorkspace.transactions.sorted { $0.date > $1.date }
                if !resolvedTransactions.isEmpty {
                    self.transactionDatabase.saveTransactions(resolvedTransactions)
                }
            } else {
                resolvedTransactions = databaseTransactions
            }
        }

        input = resolvedWorkspace.input
        transactions = resolvedTransactions
        coachMessages = resolvedWorkspace.coachMessages.sorted { $0.createdAt < $1.createdAt }
        coachAPIBaseURL = resolvedWorkspace.coachAPIBaseURL.isEmpty
            ? CoachAPIConfiguration.defaultBaseURL
            : resolvedWorkspace.coachAPIBaseURL

        if coachMessages.isEmpty {
            coachMessages = [
                CoachMessage(
                    role: .assistant,
                    content: "I use your plan and recent activity to answer buffer, bills, spending, and purchase questions. Ask what is safe to do next.",
                    usedStreaming: false
                )
            ]
        }

        coachStatusMessage = coachAPIBaseURL.isEmpty
            ? "Add your web app URL if you want live coach responses."
            : "Ready to use the live coach at \(coachAPIBaseURL)."

        if remoteAccountID != nil, !AppLaunchConfiguration.isRunningUIScenario {
            Task { await refreshRemoteState() }
        }
    }

    var dashboard: FinanceDashboard {
        FinanceDashboard(input: input, loggedTransactions: transactions)
    }

    var monthLabel: String {
        input.referenceMonth.formatted(.dateTime.month(.wide).year())
    }

    var defaultArchiveMonth: Date {
        availableArchiveMonths.first ?? Calendar.current.monthAnchor(for: input.referenceMonth)
    }

    var availableArchiveMonths: [Date] {
        let calendar = Calendar.current
        let anchors = Set(transactions.map { calendar.monthAnchor(for: $0.date) })
        let sortedAnchors = anchors.sorted(by: >)
        if sortedAnchors.isEmpty {
            return [calendar.monthAnchor(for: input.referenceMonth)]
        }
        return sortedAnchors
    }

    func archiveMonthLabel(for month: Date, abbreviated: Bool = false) -> String {
        if abbreviated {
            return month.formatted(.dateTime.month(.abbreviated).year())
        }
        return month.formatted(.dateTime.month(.wide).year())
    }

    func archiveMetrics(for month: Date) -> TransactionArchiveMetrics {
        let entries = transactions(in: month)
        let income = entries
            .filter { $0.kind == .income }
            .reduce(0) { $0 + $1.amount }
        let expenses = entries
            .filter { $0.kind == .expense }
            .reduce(0) { $0 + $1.amount }

        return TransactionArchiveMetrics(
            income: income,
            expenses: expenses,
            net: income - expenses,
            transactionCount: entries.count
        )
    }

    func transactionSections(in month: Date, matching searchText: String = "") -> [TransactionArchiveSection] {
        let calendar = Calendar.current
        let filteredTransactions = transactions(in: month, matching: searchText)
        let grouped = Dictionary(grouping: filteredTransactions) { calendar.startOfDay(for: $0.date) }

        return grouped
            .map { TransactionArchiveSection(date: $0.key, entries: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.date > $1.date }
    }

    func transactions(in month: Date, matching searchText: String = "") -> [LoggedTransaction] {
        let calendar = Calendar.current
        let monthTransactions = transactions
            .filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
            .sorted { $0.date > $1.date }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return monthTransactions }

        return monthTransactions.filter { transaction in
            transaction.title.localizedCaseInsensitiveContains(query) ||
            transaction.note.localizedCaseInsensitiveContains(query) ||
            transaction.category.title.localizedCaseInsensitiveContains(query)
        }
    }

    func binding(for keyPath: WritableKeyPath<FinanceInput, Double>) -> Binding<Double> {
        Binding(
            get: { self.input[keyPath: keyPath] },
            set: { newValue in
                var copy = self.input
                copy[keyPath: keyPath] = newValue
                self.input = copy
            }
        )
    }

    func dateBinding(for keyPath: WritableKeyPath<FinanceInput, Date>) -> Binding<Date> {
        Binding(
            get: { self.input[keyPath: keyPath] },
            set: { newValue in
                var copy = self.input
                copy[keyPath: keyPath] = newValue
                self.input = copy
            }
        )
    }

    func addTransaction(
        title: String,
        amount: Double,
        date: Date,
        category: TransactionCategory,
        kind: TransactionKind,
        note: String
    ) {
        let transaction = LoggedTransaction(
            title: title,
            amount: amount,
            date: date,
            category: category,
            kind: kind,
            note: note
        )

        transactions.insert(transaction, at: 0)
        transactions.sort { $0.date > $1.date }

        syncCreate(transaction)
    }

    func deleteTransactions(ids: Set<UUID>) {
        let removed = transactions.filter { ids.contains($0.id) }
        transactions.removeAll { ids.contains($0.id) }

        for transaction in removed {
            syncDelete(transaction)
        }
    }

    func updateTransaction(
        id: UUID,
        title: String,
        amount: Double,
        date: Date,
        category: TransactionCategory,
        kind: TransactionKind,
        note: String
    ) {
        guard let index = transactions.firstIndex(where: { $0.id == id }) else { return }
        transactions[index] = LoggedTransaction(
            id: id,
            remoteID: transactions[index].remoteID,
            title: title,
            amount: amount,
            date: date,
            category: category,
            kind: kind,
            note: note
        )
        transactions.sort { $0.date > $1.date }

        if let transaction = transactions.first(where: { $0.id == id }) {
            syncUpdate(transaction)
        }
    }

    func updateCoachAPIBaseURL(_ value: String) {
        coachAPIBaseURL = value.trimmingCharacters(in: .whitespacesAndNewlines)
        coachStatusMessage = coachAPIBaseURL.isEmpty
            ? "Add your web app URL if you want live coach responses."
            : "Ready to use the live coach at \(coachAPIBaseURL)."
        coachErrorMessage = nil
    }

    func refreshRemoteState() async {
        guard remoteAccountID != nil else { return }

        isSyncingRemoteData = true
        defer { isSyncingRemoteData = false }

        do {
            async let profile = financeAPIClient.fetchProfile(baseURLString: remoteBaseURLString)
            async let remoteTransactions = financeAPIClient.fetchTransactions(baseURLString: remoteBaseURLString)
            async let remoteCoachMessages = financeAPIClient.fetchCoachHistory(baseURLString: remoteBaseURLString)

            let resolvedProfile = try await profile
            let resolvedTransactions = try await remoteTransactions
            let resolvedCoachMessages = try await remoteCoachMessages

            applyRemoteSnapshot(
                input: resolvedProfile.input,
                transactions: resolvedTransactions,
                coachMessages: resolvedCoachMessages
            )
            syncErrorMessage = nil
        } catch {
            syncErrorMessage = error.localizedDescription
        }
    }

    func askCoach(prompt: String) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isStreamingCoachReply else { return }

        coachErrorMessage = nil
        coachMessages.append(CoachMessage(role: .user, content: trimmed, usedStreaming: false))

        let assistantID = UUID()
        coachMessages.append(
            CoachMessage(
                id: assistantID,
                role: .assistant,
                content: "",
                usedStreaming: true
            )
        )

        isStreamingCoachReply = true

        do {
            let stream = try await coachAPIClient.streamReply(baseURLString: coachAPIBaseURL, prompt: trimmed)

            for try await event in stream {
                switch event {
                case .meta(let usingRealAI, let persisted, let model):
                    usingRemoteCoach = true
                    coachStatusMessage = usingRealAI
                        ? "Streaming live from \(model ?? "the API model")."
                        : "Connected to the coach API. The server is using its fallback finance engine."

                    if !persisted {
                        coachStatusMessage = (coachStatusMessage ?? "") + " This reply is not being saved on the server."
                    }
                case .delta(let delta):
                    appendToAssistantMessage(id: assistantID, text: delta)
                case .done(let reply, let usingRealAI, let persisted, let model):
                    replaceAssistantMessage(id: assistantID, text: reply, usedStreaming: true)
                    usingRemoteCoach = true
                    coachStatusMessage = usingRealAI
                        ? "Last reply came from \(model ?? "the live API model")."
                        : "Last reply came through the API server fallback."

                    if !persisted {
                        coachStatusMessage = (coachStatusMessage ?? "") + " It is only saved locally in the app."
                    }
                case .error(let message):
                    throw CoachAPIError.server(message)
                }
            }
        } catch {
            usingRemoteCoach = false
            coachErrorMessage = error.localizedDescription
            coachStatusMessage = "Live API unavailable. Using on-device coach fallback."

            for segment in FinanceCoachEngine.streamSegments(for: trimmed, dashboard: dashboard) {
                try? await Task.sleep(nanoseconds: 70_000_000)
                appendToAssistantMessage(id: assistantID, text: segment)
            }
        }

        isStreamingCoachReply = false
    }

    private func persist() {
        guard persistChanges else { return }

        transactionDatabase.saveTransactions(transactions)

        let workspace = FinanceWorkspace(
            input: input,
            transactions: transactions,
            coachMessages: coachMessages,
            coachAPIBaseURL: coachAPIBaseURL
        )

        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(workspace) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func applyRemoteSnapshot(input: FinanceInput, transactions: [LoggedTransaction], coachMessages: [CoachMessage]) {
        isApplyingRemoteSnapshot = true
        self.input = input
        self.transactions = transactions.sorted { $0.date > $1.date }
        if !coachMessages.isEmpty {
            self.coachMessages = coachMessages.sorted { $0.createdAt < $1.createdAt }
        }
        isApplyingRemoteSnapshot = false
    }

    private func scheduleProfileSyncIfNeeded() {
        guard remoteAccountID != nil, !isApplyingRemoteSnapshot else { return }

        let snapshot = input
        profileSyncTask?.cancel()
        profileSyncTask = Task { [remoteBaseURLString, financeAPIClient] in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }

            do {
                try await financeAPIClient.updateProfile(baseURLString: remoteBaseURLString, input: snapshot)
                await MainActor.run {
                    self.syncErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    self.syncErrorMessage = error.localizedDescription
                }
            }
        }
    }

    private func syncCreate(_ transaction: LoggedTransaction) {
        guard remoteAccountID != nil else { return }

        Task { [remoteBaseURLString, financeAPIClient] in
            do {
                let created = try await financeAPIClient.createTransaction(baseURLString: remoteBaseURLString, transaction: transaction)
                await MainActor.run {
                    guard let index = self.transactions.firstIndex(where: { $0.id == transaction.id }) else { return }
                    self.transactions[index].remoteID = created.remoteID
                    self.syncErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    self.syncErrorMessage = error.localizedDescription
                }
            }
        }
    }

    private func syncUpdate(_ transaction: LoggedTransaction) {
        guard remoteAccountID != nil else { return }

        Task { [remoteBaseURLString, financeAPIClient] in
            do {
                let updated = try await financeAPIClient.updateTransaction(baseURLString: remoteBaseURLString, transaction: transaction)
                await MainActor.run {
                    guard let index = self.transactions.firstIndex(where: { $0.id == transaction.id }) else { return }
                    self.transactions[index].remoteID = updated.remoteID
                    self.syncErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    self.syncErrorMessage = error.localizedDescription
                }
            }
        }
    }

    private func syncDelete(_ transaction: LoggedTransaction) {
        guard remoteAccountID != nil, let remoteID = transaction.remoteID else { return }

        Task { [remoteBaseURLString, financeAPIClient] in
            do {
                try await financeAPIClient.deleteTransaction(baseURLString: remoteBaseURLString, remoteID: remoteID)
                await MainActor.run {
                    self.syncErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    self.syncErrorMessage = error.localizedDescription
                }
            }
        }
    }

    private func appendToAssistantMessage(id: UUID, text: String) {
        guard let index = coachMessages.firstIndex(where: { $0.id == id }) else { return }
        coachMessages[index].content += text
    }

    private func replaceAssistantMessage(id: UUID, text: String, usedStreaming: Bool) {
        guard let index = coachMessages.firstIndex(where: { $0.id == id }) else { return }
        coachMessages[index].content = text
        coachMessages[index].usedStreaming = usedStreaming
    }
}
