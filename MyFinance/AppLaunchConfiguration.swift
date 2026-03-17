import Foundation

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
    private static let demoAccountID = "ui-demo-account"

    private static var didResetStorage = false
    private static var preparedAuthState = false
    private static var preparedWorkspaceKeys = Set<String>()

    static var scenario: AppLaunchScenario? {
        scenarioValue.flatMap(AppLaunchScenario.init(rawValue:))
    }

    static var shouldLaunchAuthForm: Bool {
        scenario == .login
    }

    static var isRunningUIScenario: Bool {
        scenario != nil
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

    static func prepareAuthState(sessionKey: String) {
        guard let scenario, !preparedAuthState else { return }

        resetPersistentStorageIfNeeded()

        switch scenario {
        case .login:
            UserDefaults.standard.removeObject(forKey: sessionKey)
        case .dashboard, .transactions, .planner, .coach:
            seedAuthSession(sessionKey: sessionKey)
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

    private static func seedAuthSession(sessionKey: String) {
        let session = AuthSession(accountID: demoAccountID, name: "Alex Parker", email: "alex@myfinance.app")
        if let sessionData = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(sessionData, forKey: sessionKey)
        }
    }
}
