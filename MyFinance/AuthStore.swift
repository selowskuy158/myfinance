import Foundation
import CryptoKit
import Combine

struct AuthSession: Codable, Equatable {
    let accountID: UUID
    let name: String
    let email: String
}

private struct AuthAccount: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var email: String
    var passwordHash: String
    var salt: String
    var createdAt: Date
}

private struct AuthDatabase: Codable {
    var accounts: [AuthAccount]

    static let empty = AuthDatabase(accounts: [])
}

enum AuthError: LocalizedError {
    case missingName
    case invalidEmail
    case weakPassword
    case passwordMismatch
    case accountExists
    case invalidCredentials

    var errorDescription: String? {
        switch self {
        case .missingName:
            return "Enter your name to create the account."
        case .invalidEmail:
            return "Enter a valid email address."
        case .weakPassword:
            return "Use at least 8 characters for the password."
        case .passwordMismatch:
            return "The password confirmation does not match."
        case .accountExists:
            return "An account with this email already exists."
        case .invalidCredentials:
            return "The email or password is incorrect."
        }
    }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var session: AuthSession?
    @Published var errorMessage: String?

    private let databaseURL: URL
    private let sessionKey: String

    init(
        databaseURL: URL = AuthStore.defaultDatabaseURL(),
        sessionKey: String = "MyFinance.auth.session.v1"
    ) {
        self.databaseURL = databaseURL
        self.sessionKey = sessionKey
        AppLaunchConfiguration.prepareAuthState(databaseURL: databaseURL, sessionKey: sessionKey)
        self.session = AuthStore.loadSession(for: sessionKey)
    }

    var isAuthenticated: Bool {
        session != nil
    }

    func signIn(email: String, password: String) throws {
        let normalizedEmail = normalizeEmail(email)
        guard isValidEmail(normalizedEmail) else {
            throw AuthError.invalidEmail
        }

        let database = loadDatabase()
        guard let account = database.accounts.first(where: { $0.email == normalizedEmail }) else {
            throw AuthError.invalidCredentials
        }

        let candidateHash = passwordHash(password: password, salt: account.salt)
        guard candidateHash == account.passwordHash else {
            throw AuthError.invalidCredentials
        }

        session = AuthSession(accountID: account.id, name: account.name, email: account.email)
        persistSession()
        errorMessage = nil
    }

    func signUp(name: String, email: String, password: String, confirmPassword: String) throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedEmail = normalizeEmail(email)

        guard !cleanName.isEmpty else {
            throw AuthError.missingName
        }
        guard isValidEmail(normalizedEmail) else {
            throw AuthError.invalidEmail
        }
        guard password.count >= 8 else {
            throw AuthError.weakPassword
        }
        guard password == confirmPassword else {
            throw AuthError.passwordMismatch
        }

        var database = loadDatabase()
        guard !database.accounts.contains(where: { $0.email == normalizedEmail }) else {
            throw AuthError.accountExists
        }

        let salt = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let account = AuthAccount(
            id: UUID(),
            name: cleanName,
            email: normalizedEmail,
            passwordHash: passwordHash(password: password, salt: salt),
            salt: salt,
            createdAt: .now
        )

        database.accounts.append(account)
        saveDatabase(database)

        session = AuthSession(accountID: account.id, name: account.name, email: account.email)
        persistSession()
        errorMessage = nil
    }

    func signOut() {
        session = nil
        UserDefaults.standard.removeObject(forKey: sessionKey)
        errorMessage = nil
    }

    func workspaceStorageKey(for session: AuthSession) -> String {
        "MyFinance.workspace.\(session.accountID.uuidString)"
    }

    func archiveDatabase(for session: AuthSession) -> TransactionArchiveDatabase {
        TransactionArchiveDatabase(fileURL: archiveURL(for: session))
    }

    private func loadDatabase() -> AuthDatabase {
        guard let data = try? Data(contentsOf: databaseURL) else { return .empty }
        let decoder = JSONDecoder()
        return (try? decoder.decode(AuthDatabase.self, from: data)) ?? .empty
    }

    private func saveDatabase(_ database: AuthDatabase) {
        let directory = databaseURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(database) else { return }
        try? data.write(to: databaseURL, options: .atomic)
    }

    private func persistSession() {
        guard let session else { return }
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(session) else { return }
        UserDefaults.standard.set(data, forKey: sessionKey)
    }

    private func passwordHash(password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data("\(salt):\(password)".utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func normalizeEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$"#
        return email.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func archiveURL(for session: AuthSession) -> URL {
        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())

        return baseURL
            .appendingPathComponent("MyFinance", isDirectory: true)
            .appendingPathComponent("accounts", isDirectory: true)
            .appendingPathComponent(session.accountID.uuidString, isDirectory: true)
            .appendingPathComponent("transaction-archive.json")
    }

    private static func loadSession(for key: String) -> AuthSession? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode(AuthSession.self, from: data)
    }

    nonisolated private static func defaultDatabaseURL() -> URL {
        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())

        return baseURL
            .appendingPathComponent("MyFinance", isDirectory: true)
            .appendingPathComponent("auth", isDirectory: true)
            .appendingPathComponent("accounts.json")
    }
}
