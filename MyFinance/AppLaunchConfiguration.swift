import Foundation
import CryptoKit

enum AppLaunchScenario: String {
    case login
    case dashboard
    case transactions
    case planner
    case coach

    var requiresAuthenticatedSession: Bool {
        self != .login
    }
}

enum AppLaunchConfiguration {
    private static let scenarioValue = ProcessInfo.processInfo.environment["MYFINANCE_UI_SCENARIO"]
    private static let shouldReset = ProcessInfo.processInfo.environment["MYFINANCE_UI_RESET"] == "1"
    private static let demoAccountID = UUID(uuidString: "87B3DA1B-7F1A-4C87-90B2-C84A8806C14B")!
    private static let demoSalt = "myfinance-demo-salt"

    private static var didResetStorage = false
    private static var preparedAuthState = false
    private static var preparedWorkspaceKeys = Set<String>()

    static var scenario: AppLaunchScenario? {
        scenarioValue.flatMap(AppLaunchScenario.init(rawValue:))
    }

    static var shouldLaunchAuthForm: Bool {
        scenario == .login
    }

    static var initialDestinationRawValue: String? {
        switch scenario {
        case .transactions:
            return "transactions"
        case .planner:
            return "planner"
        case .coach:
            return "coach"
        case .dashboard:
            return "dashboard"
        default:
            return nil
        }
    }

    static func prepareAuthState(databaseURL: URL, sessionKey: String) {
        guard let scenario, !preparedAuthState else { return }

        resetPersistentStorageIfNeeded()

        switch scenario {
        case .login:
            UserDefaults.standard.removeObject(forKey: sessionKey)
            try? FileManager.default.removeItem(at: databaseURL)
        case .dashboard, .transactions, .planner, .coach:
            seedAuthSession(databaseURL: databaseURL, sessionKey: sessionKey)
        }

        preparedAuthState = true
    }

    static func prepareWorkspaceState(storageKey: String, transactionDatabase: TransactionArchiveDatabase) {
        guard let scenario, scenario.requiresAuthenticatedSession else { return }
        guard !preparedWorkspaceKeys.contains(storageKey) else { return }

        resetPersistentStorageIfNeeded()

        let workspace = FinanceWorkspace.demo
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(workspace) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        transactionDatabase.saveTransactions(workspace.transactions)

        preparedWorkspaceKeys.insert(storageKey)
    }

    private static func resetPersistentStorageIfNeeded() {
        guard shouldReset, !didResetStorage else { return }

        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
        }

        let fileManager = FileManager.default
        let rootDirectories = [
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
            fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
        ]

        for directory in rootDirectories.compactMap({ $0 }) {
            let appDirectory = directory.appendingPathComponent("MyFinance", isDirectory: true)
            try? fileManager.removeItem(at: appDirectory)
        }

        didResetStorage = true
    }

    private static func seedAuthSession(databaseURL: URL, sessionKey: String) {
        let account = SeededAccount(
            id: demoAccountID,
            name: "Alex Parker",
            email: "alex@myfinance.app",
            passwordHash: passwordHash(password: "password123", salt: demoSalt),
            salt: demoSalt,
            createdAt: .financeDate(2026, 4, 1)
        )
        let database = SeededDatabase(accounts: [account])

        let fileManager = FileManager.default
        let directory = databaseURL.deletingLastPathComponent()
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(database) {
            try? data.write(to: databaseURL, options: .atomic)
        }

        let session = AuthSession(accountID: account.id, name: account.name, email: account.email)
        if let sessionData = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(sessionData, forKey: sessionKey)
        }
    }

    private static func passwordHash(password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data("\(salt):\(password)".utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

private struct SeededAccount: Codable {
    let id: UUID
    let name: String
    let email: String
    let passwordHash: String
    let salt: String
    let createdAt: Date
}

private struct SeededDatabase: Codable {
    let accounts: [SeededAccount]
}
