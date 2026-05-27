import Foundation
import Alamofire

/// Alamofire-backed HTTP client conforming to HTTPClientProtocol.
/// Used in AppContainer(mode: .real) — URLSession HTTPClient is used for mock/test mode.
final class AlamofireHTTPClient: HTTPClientProtocol, Sendable {
    private let session: Alamofire.Session

    init(session: Alamofire.Session = .default) {
        self.session = session
    }

    func get<T: Decodable & Sendable>(
        url: URL,
        headers: [String: String]
    ) async throws -> T {
        let afHeaders = HTTPHeaders(headers.map { HTTPHeader(name: $0.key, value: $0.value) })

        return try await withCheckedThrowingContinuation { continuation in
            session
                .request(url, headers: afHeaders)
                .validate(statusCode: 200...299)
                .responseDecodable(of: T.self) { response in
                    switch response.result {
                    case .success(let value):
                        continuation.resume(returning: value)

                    case .failure(let afError):
                        let statusCode = response.response?.statusCode ?? 0

                        if !(200...299).contains(statusCode) && statusCode != 0 {
                            // Try to extract human-readable message from error body
                            let msg = response.data
                                .flatMap { try? JSONDecoder().decode(APIErrorBody.self, from: $0) }?
                                .description
                            continuation.resume(throwing:
                                                    HTTPClientError.invalidResponse(statusCode: statusCode, message: msg))
                        } else if afError.isSessionTaskError {
                            continuation.resume(throwing:
                                HTTPClientError.networkError(
                                    underlying: afError.underlyingError ?? afError))
                        } else {
                            continuation.resume(throwing:
                                HTTPClientError.decodingFailed(underlying: afError))
                        }
                    }
                }
        }
    }
}

// MARK: - Private

private struct APIErrorBody: Decodable {
    let description: String?
}
