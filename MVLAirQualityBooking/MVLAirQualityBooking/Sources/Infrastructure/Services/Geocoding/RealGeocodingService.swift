import Foundation

/// Real BigDataCloud reverse geocoding implementation.
/// Free client-side endpoint — no API key required.
/// Endpoint: https://api-bdc.net/data/reverse-geocode-client
final class RealGeocodingService: GeocodingServiceProtocol, Sendable {
    private let httpClient: HTTPClientProtocol
    private let baseURL: URL

    init(
        httpClient: HTTPClientProtocol = AlamofireHTTPClient(),
        baseURL: URL = URL(string: "https://api-bdc.io/data/reverse-geocode-client")!
    ) {
        self.httpClient = httpClient
        self.baseURL = baseURL
    }

    func reverseGeocode(lat: Double, lng: Double) async throws -> BigDataCloudResponse {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: "\(lat)"),
            URLQueryItem(name: "longitude", value: "\(lng)"),
            URLQueryItem(name: "localityLanguage", value: "en")
        ]
        guard let url = components.url else {
            throw HTTPClientError.networkError(underlying: URLError(.badURL))
        }
        return try await httpClient.get(url: url, headers: [:])
    }
}
