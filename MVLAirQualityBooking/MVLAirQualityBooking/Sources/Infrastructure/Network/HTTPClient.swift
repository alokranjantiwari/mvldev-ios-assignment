import Foundation

// MARK: - Protocol

protocol HTTPClientProtocol: Sendable {
    func get<T: Decodable & Sendable>(
        url: URL,
        headers: [String: String]
    ) async throws -> T
}

// MARK: - Errors

enum HTTPClientError: Error, LocalizedError {
    case invalidResponse(statusCode: Int, message: String?)
    case decodingFailed(underlying: Error)
    case networkError(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse(let code, let msg):
            return msg ?? "Server returned status \(code)"
        case .decodingFailed(let err):
            return "Decoding failed: \(err.localizedDescription)"
        case .networkError(let err):
            return "Network error: \(err.localizedDescription)"
        }
    }
}

// MARK: - Real Implementation (URLSession)
// Alamofire wrapper will conform to the same protocol — swap in AppContainer.

final class HTTPClient: HTTPClientProtocol, Sendable {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func get<T: Decodable & Sendable>(
        url: URL,
        headers: [String: String] = [:]
    ) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw HTTPClientError.networkError(underlying: error)
        }

        if let http = response as? HTTPURLResponse,
           !(200...299).contains(http.statusCode) {
            // Try to extract a human-readable message from the response body
            let message = (try? JSONDecoder().decode(APIErrorBody.self, from: data))?.description
            throw HTTPClientError.invalidResponse(statusCode: http.statusCode, message: message)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw HTTPClientError.decodingFailed(underlying: error)
        }
    }
}

// Generic error body — covers BigDataCloud { "status": 402, "description": "..." }
private struct APIErrorBody: Decodable {
    let description: String?
}
