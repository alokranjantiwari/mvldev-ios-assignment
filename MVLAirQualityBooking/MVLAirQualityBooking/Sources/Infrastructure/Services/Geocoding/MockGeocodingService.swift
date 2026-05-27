import Foundation

/// Mock geocoding service — returns BigDataCloud-shaped data.
/// Mirrors the exact real response structure so business logic is identical in both modes.
final class MockGeocodingService: GeocodingServiceProtocol, Sendable {
    nonisolated(unsafe) var shouldFail: Bool = false

    func reverseGeocode(lat: Double, lng: Double) async throws -> BigDataCloudResponse {
        try await Task.sleep(nanoseconds: 200_000_000) // 0.2s simulated latency
        if shouldFail {
            throw HTTPClientError.networkError(underlying: URLError(.notConnectedToInternet))
        }
        // Mirrors the real BigDataCloud response shape exactly
        return BigDataCloudResponse(
            latitude: lat,
            longitude: lng,
            lookupSource: "coordinates",
            localityLanguageRequested: "en",
            continent: "North America",
            continentCode: "NA",
            countryName: "United States of America (the)",
            countryCode: "US",
            principalSubdivision: "New York",
            principalSubdivisionCode: "US-NY",
            city: "New York",
            locality: "Manhattan",
            postcode: "10001",
            plusCode: "87G8Q2J3+XX",
            localityInfo: LocalityInfoDTO(
                administrative: [
                    AdministrativeEntryDTO(
                        name: "United States of America (the)",
                        description: "country in North America",
                        isoName: "United States of America (the)",
                        order: 2,
                        adminLevel: 2,
                        isoCode: "US",
                        wikidataId: "Q30",
                        geonameId: 6252001
                    ),
                    AdministrativeEntryDTO(
                        name: "New York",
                        description: "state of the United States of America",
                        isoName: "New York",
                        order: 5,
                        adminLevel: 4,
                        isoCode: "US-NY",
                        wikidataId: "Q1384",
                        geonameId: 5128638
                    ),
                    AdministrativeEntryDTO(
                        name: "New York County",
                        description: "county in New York, United States",
                        isoName: nil,
                        order: 6,
                        adminLevel: 6,
                        isoCode: nil,
                        wikidataId: "Q500416",
                        geonameId: 5128594
                    ),
                    AdministrativeEntryDTO(
                        name: "Manhattan",
                        description: "borough of New York City",
                        isoName: nil,
                        order: 7,
                        adminLevel: 8,
                        isoCode: nil,
                        wikidataId: "Q11299",
                        geonameId: 5125771
                    )
                ],
                informative: [
                    InformativeEntryDTO(
                        name: "North America",
                        description: "continent in the Americas",
                        isoName: "North America",
                        order: 1,
                        isoCode: "NA",
                        wikidataId: "Q49",
                        geonameId: 6255149
                    )
                ]
            )
        )
    }
}
