import Foundation
import Combine

struct AuthSession: Codable, Equatable {
    let accountID: String
    let name: String
    let email: String
}

enum AuthError: LocalizedError {
    case missingName
    case invalidEmail
    case weakPassword
    case passwordMismatch
    case invalidCredentials
    case server(String)
    case invalidBaseURL
    case network(String)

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
        case .invalidCredentials:
            return "The email or password is incorrect."
        case .server(let message), .network(let message):
            return message
        case .invalidBaseURL:
            return "Set a valid MyFinance server URL first."
        }
    }
}

protocol AuthServicing {
    func restoreSession(baseURLString: String) async throws -> AuthSession?
    func signIn(baseURLString: String, email: String, password: String) async throws -> AuthSession
    func signUp(baseURLString: String, name: String, email: String, password: String) async throws -> AuthSession
    func signOut(baseURLString: String) async
}

final class AuthAPIClient: AuthServicing {
    private let session: URLSession

    nonisolated init(session: URLSession = .shared) {
        self.session = session
    }

    func restoreSession(baseURLString: String) async throws -> AuthSession? {
        let url = try endpoint(path: "/api/auth/session", baseURLString: baseURLString)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 30

        let (data, response) = try await session.data(for: request)
        let http = try validate(response)

        if http.statusCode == 401 {
            return nil
        }

        if !(200 ... 299).contains(http.statusCode) {
            throw try serverError(from: data, fallback: "Unable to restore your session right now.")
        }

        let payload = try JSONDecoder().decode(RemoteSessionEnvelope.self, from: data)
        guard payload.authenticated, let user = payload.user else {
            return nil
        }
        return user.session
    }

    func signIn(baseURLString: String, email: String, password: String) async throws -> AuthSession {
        try await authenticate(
            baseURLString: baseURLString,
            body: RemoteAuthRequest(mode: "login", name: nil, email: email, password: password)
        )
    }

    func signUp(baseURLString: String, name: String, email: String, password: String) async throws -> AuthSession {
        try await authenticate(
            baseURLString: baseURLString,
            body: RemoteAuthRequest(mode: "signup", name: name, email: email, password: password)
        )
    }

    func signOut(baseURLString: String) async {
        guard let url = try? endpoint(path: "/api/auth/logout", baseURLString: baseURLString) else {
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)

        _ = try? await session.data(for: request)
    }

    private func authenticate(baseURLString: String, body: RemoteAuthRequest) async throws -> AuthSession {
        let url = try endpoint(path: "/api/auth/login", baseURLString: baseURLString)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        do {
            let (data, response) = try await session.data(for: request)
            let http = try validate(response)

            guard (200 ... 299).contains(http.statusCode) else {
                throw try serverError(from: data, fallback: "Authentication is unavailable right now.")
            }

            let payload = try JSONDecoder().decode(RemoteAuthEnvelope.self, from: data)
            if let user = payload.user {
                return user.session
            }

            if let restored = try await restoreSession(baseURLString: baseURLString) {
                return restored
            }

            throw AuthError.server("Authentication succeeded, but no user session was returned.")
        } catch let error as AuthError {
            throw error
        } catch let error as URLError {
            throw AuthError.network(networkMessage(for: error))
        } catch {
            throw AuthError.server("Authentication is unavailable right now.")
        }
    }

    private func endpoint(path: String, baseURLString: String) throws -> URL {
        let trimmed = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var components = URLComponents(string: trimmed) else {
            throw AuthError.invalidBaseURL
        }

        components.path = path
        guard let url = components.url else {
            throw AuthError.invalidBaseURL
        }

        return url
    }

    private func validate(_ response: URLResponse) throws -> HTTPURLResponse {
        guard let http = response as? HTTPURLResponse else {
            throw AuthError.server("The server returned an invalid response.")
        }
        return http
    }

    private func serverError(from data: Data, fallback: String) throws -> AuthError {
        if
            let payload = try? JSONDecoder().decode(RemoteErrorEnvelope.self, from: data),
            let error = payload.error,
            !error.isEmpty
        {
            if error.localizedCaseInsensitiveContains("invalid login") {
                return .invalidCredentials
            }
            return .server(error)
        }

        return .server(fallback)
    }

    private func networkMessage(for error: URLError) -> String {
        switch error.code {
        case .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet:
            return "Could not reach the MyFinance server. Check your connection and try again."
        case .cannotFindHost, .dnsLookupFailed:
            return "The MyFinance server URL could not be found."
        case .appTransportSecurityRequiresSecureConnection:
            return "The app blocked the server connection. Use HTTPS for the live MyFinance API."
        default:
            return error.localizedDescription
        }
    }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var session: AuthSession?
    @Published var errorMessage: String?
    @Published private(set) var isSubmitting = false
    @Published private(set) var isRestoringSession = false
    @Published private(set) var hasResolvedInitialSession = false

    private let authService: AuthServicing
    private let sessionKey: String
    let apiBaseURLString: String

    init(
        apiBaseURLString: String = CoachAPIConfiguration.defaultBaseURL,
        sessionKey: String = "MyFinance.auth.session.v2",
        authService: AuthServicing = AuthAPIClient()
    ) {
        self.apiBaseURLString = apiBaseURLString
        self.sessionKey = sessionKey
        self.authService = authService

        AppLaunchConfiguration.prepareAuthState(sessionKey: sessionKey)
        self.session = Self.loadSession(for: sessionKey)

        if AppLaunchConfiguration.isRunningUIScenario {
            hasResolvedInitialSession = true
        } else {
            Task { await restoreSession() }
        }
    }

    var isAuthenticated: Bool {
        session != nil
    }

    func signIn(email: String, password: String) async {
        let normalizedEmail = normalizeEmail(email)
        guard isValidEmail(normalizedEmail) else {
            errorMessage = AuthError.invalidEmail.localizedDescription
            return
        }

        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            let session = try await authService.signIn(
                baseURLString: apiBaseURLString,
                email: normalizedEmail,
                password: password
            )
            apply(session: session)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func signUp(name: String, email: String, password: String, confirmPassword: String) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedEmail = normalizeEmail(email)

        guard !cleanName.isEmpty else {
            errorMessage = AuthError.missingName.localizedDescription
            return
        }
        guard isValidEmail(normalizedEmail) else {
            errorMessage = AuthError.invalidEmail.localizedDescription
            return
        }
        guard password.count >= 8 else {
            errorMessage = AuthError.weakPassword.localizedDescription
            return
        }
        guard password == confirmPassword else {
            errorMessage = AuthError.passwordMismatch.localizedDescription
            return
        }

        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            let session = try await authService.signUp(
                baseURLString: apiBaseURLString,
                name: cleanName,
                email: normalizedEmail,
                password: password
            )
            apply(session: session)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func signOut() {
        let baseURLString = apiBaseURLString
        Task {
            await authService.signOut(baseURLString: baseURLString)
        }

        session = nil
        UserDefaults.standard.removeObject(forKey: sessionKey)
        errorMessage = nil
    }

    func workspaceStorageKey(for session: AuthSession) -> String {
        "MyFinance.workspace.\(session.accountID)"
    }

    func archiveDatabase(for session: AuthSession) -> TransactionArchiveDatabase {
        TransactionArchiveDatabase(fileURL: archiveURL(for: session))
    }

    private func restoreSession() async {
        isRestoringSession = true
        defer {
            isRestoringSession = false
            hasResolvedInitialSession = true
        }

        do {
            let remoteSession = try await authService.restoreSession(baseURLString: apiBaseURLString)
            if let remoteSession {
                apply(session: remoteSession)
            } else {
                session = nil
                UserDefaults.standard.removeObject(forKey: sessionKey)
            }
        } catch {
            if session == nil {
                errorMessage = nil
            }
        }
    }

    private func apply(session: AuthSession) {
        self.session = session
        persistSession()
        errorMessage = nil
    }

    private func persistSession() {
        guard let session else { return }
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(session) else { return }
        UserDefaults.standard.set(data, forKey: sessionKey)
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
            .appendingPathComponent(session.accountID, isDirectory: true)
            .appendingPathComponent("transaction-archive.json")
    }

    private static func loadSession(for key: String) -> AuthSession? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode(AuthSession.self, from: data)
    }
}

private struct RemoteAuthRequest: Encodable {
    let mode: String
    let name: String?
    let email: String
    let password: String
}

private struct RemoteAuthEnvelope: Decodable {
    let ok: Bool?
    let user: RemoteAuthUser?
}

private struct RemoteSessionEnvelope: Decodable {
    let authenticated: Bool
    let user: RemoteAuthUser?
}

private struct RemoteAuthUser: Decodable {
    let id: String
    let name: String
    let email: String

    var session: AuthSession {
        AuthSession(accountID: id, name: name, email: email)
    }
}

private struct RemoteErrorEnvelope: Decodable {
    let error: String?
}
