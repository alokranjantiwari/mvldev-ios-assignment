import Foundation

/// Real WAQI API implementation.
/// API token is read from AppConfig (xcconfig → Info.plist) — never hardcoded.
final class RealAQIService: AQIServiceProtocol, Sendable {
    private let httpClient: HTTPClientProtocol
    private let baseURL: String
    private let token: String

    init(
        httpClient: HTTPClientProtocol = AlamofireHTTPClient(),
        baseURL: String = "https://api.waqi.info",
        token: String = AppConfig.waqiAPIToken
    ) {
        self.httpClient = httpClient
        self.baseURL = baseURL
        self.token = token
    }

    func fetchAQI(lat: Double, lng: Double) async throws -> WAQIGeoFeedResponse {
        // Build URL manually — URLComponents would percent-encode the ':' and ';'
        // which are required literal characters in the WAQI geo endpoint path.
        // Correct format: https://api.waqi.info/feed/geo:37.5665;126.9780/?token=TOKEN
        let urlString = "\(baseURL)/feed/geo:\(lat);\(lng)/?token=\(token)"
        guard let url = URL(string: urlString) else {
            throw HTTPClientError.networkError(underlying: URLError(.badURL))
        }
        return try await httpClient.get(url: url, headers: [:])
    }
}
