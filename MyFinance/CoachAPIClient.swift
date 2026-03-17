import Foundation

enum CoachAPIError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case server(String)
    case streamInterrupted
    case cannotConnectToServer
    case hostNotFound
    case insecureConnection

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Set a valid coach API URL first."
        case .invalidResponse:
            return "The coach API returned an invalid response."
        case .server(let message):
            return message
        case .streamInterrupted:
            return "The coach response stream was interrupted."
        case .cannotConnectToServer:
            return "Could not connect to the server. For local development, start the web app with `npm run dev`. For production, use your deployed HTTPS coach URL."
        case .hostNotFound:
            return "The coach API host could not be found. Check the deployed domain or, for local testing, use your Mac's LAN IP on a physical iPhone."
        case .insecureConnection:
            return "The app blocked the connection. Use HTTPS for production, or a local network HTTP URL only for development."
        }
    }
}

enum CoachStreamEvent {
    case meta(usingRealAI: Bool, persisted: Bool, model: String?)
    case delta(String)
    case done(reply: String, usingRealAI: Bool, persisted: Bool, model: String?)
    case error(String)
}

struct CoachAPIConfiguration {
    nonisolated static let productionBaseURL = "https://myfinance-delta.vercel.app"
    nonisolated static let localDevelopmentBaseURL = "http://127.0.0.1:3000"
    nonisolated static let defaultBaseURL = productionBaseURL
    nonisolated static let placeholder = productionBaseURL
}

final class CoachAPIClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func streamReply(baseURLString: String, prompt: String) async throws -> AsyncThrowingStream<CoachStreamEvent, Error> {
        let endpoint = try makeEndpoint(path: "/api/ai-chat", baseURLString: baseURLString)
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode(["message": prompt])

        let (bytes, response) = try await session.bytes(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw CoachAPIError.invalidResponse
        }

        if !(200 ... 299).contains(httpResponse.statusCode) {
            var errorPayload = ""
            for try await line in bytes.lines {
                errorPayload.append(line)
            }

            if
                let data = errorPayload.data(using: .utf8),
                let decoded = try? JSONDecoder().decode(ServerErrorPayload.self, from: data),
                let error = decoded.error
            {
                throw CoachAPIError.server(error)
            }

            throw CoachAPIError.server("The coach API returned \(httpResponse.statusCode).")
        }

        return AsyncThrowingStream { continuation in
            Task {
                do {
                    var rawEventLines: [String] = []

                    for try await line in bytes.lines {
                        if line.isEmpty {
                            if let event = try parseEvent(from: rawEventLines) {
                                continuation.yield(event)
                            }
                            rawEventLines.removeAll(keepingCapacity: true)
                            continue
                        }

                        rawEventLines.append(line)
                    }

                    if let event = try parseEvent(from: rawEventLines) {
                        continuation.yield(event)
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: mapNetworkError(error))
                }
            }
        }
    }

    private func makeEndpoint(path: String, baseURLString: String) throws -> URL {
        let trimmed = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            !trimmed.isEmpty,
            var components = URLComponents(string: trimmed)
        else {
            throw CoachAPIError.invalidBaseURL
        }

        components.path = path

        guard let url = components.url else {
            throw CoachAPIError.invalidBaseURL
        }

        return url
    }

    private func parseEvent(from lines: [String]) throws -> CoachStreamEvent? {
        guard !lines.isEmpty else { return nil }

        let payload = lines
            .filter { $0.hasPrefix("data:") }
            .map { $0.replacingOccurrences(of: "data:", with: "").trimmingCharacters(in: .whitespaces) }
            .joined()

        guard !payload.isEmpty else { return nil }

        let data = Data(payload.utf8)
        let decoded = try JSONDecoder().decode(StreamEventPayload.self, from: data)

        switch decoded.type {
        case "meta":
            return .meta(
                usingRealAI: decoded.usingRealAI ?? false,
                persisted: decoded.persisted ?? false,
                model: decoded.model
            )
        case "delta":
            return .delta(decoded.delta ?? "")
        case "done":
            return .done(
                reply: decoded.reply ?? "",
                usingRealAI: decoded.usingRealAI ?? false,
                persisted: decoded.persisted ?? false,
                model: decoded.model
            )
        case "error":
            return .error(decoded.error ?? "The coach API returned an unknown error.")
        default:
            return nil
        }
    }

    private func mapNetworkError(_ error: Error) -> Error {
        guard let urlError = error as? URLError else {
            return error
        }

        switch urlError.code {
        case .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet:
            return CoachAPIError.cannotConnectToServer
        case .cannotFindHost, .dnsLookupFailed:
            return CoachAPIError.hostNotFound
        case .appTransportSecurityRequiresSecureConnection:
            return CoachAPIError.insecureConnection
        default:
            return urlError
        }
    }
}

private struct ServerErrorPayload: Decodable {
    let error: String?
}

private struct StreamEventPayload: Decodable {
    let type: String
    let usingRealAI: Bool?
    let persisted: Bool?
    let model: String?
    let delta: String?
    let reply: String?
    let error: String?
}
