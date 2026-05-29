import Testing
@testable import MVLAirQualityBooking

struct GeocodingMapperTests {

    @Test func administrativeNameUsesTopTwoByOrderDescending() {
        let dto = BigDataCloudResponse(
            latitude: 0,
            longitude: 0,
            lookupSource: nil,
            localityLanguageRequested: "en",
            continent: nil,
            continentCode: nil,
            countryName: nil,
            countryCode: nil,
            principalSubdivision: nil,
            principalSubdivisionCode: nil,
            city: nil,
            locality: nil,
            postcode: nil,
            plusCode: nil,
            localityInfo: LocalityInfoDTO(
                administrative: [
                    AdministrativeEntryDTO(
                        name: "Country",
                        description: nil,
                        isoName: nil,
                        order: 2,
                        adminLevel: nil,
                        isoCode: nil,
                        wikidataId: nil,
                        geonameId: nil
                    ),
                    AdministrativeEntryDTO(
                        name: "City",
                        description: nil,
                        isoName: nil,
                        order: 8,
                        adminLevel: nil,
                        isoCode: nil,
                        wikidataId: nil,
                        geonameId: nil
                    ),
                    AdministrativeEntryDTO(
                        name: "District",
                        description: nil,
                        isoName: nil,
                        order: 6,
                        adminLevel: nil,
                        isoCode: nil,
                        wikidataId: nil,
                        geonameId: nil
                    )
                ],
                informative: nil
            )
        )

        let address = GeocodingMapper.toDomain(
            dto,
            coordinate: Coordinate(latitude: 1, longitude: 2)
        )
        #expect(address.administrativeName == "City, District")
    }
}

struct CoordinateCacheKeyTests {

    @Test func threeDecimalRoundingMatchesAssignmentExamples() {
        let a = Coordinate(latitude: 37.5642, longitude: 127.0016)
        let b = Coordinate(latitude: 37.5645, longitude: 127.0018)
        let c = Coordinate(latitude: 37.5655, longitude: 127.0016)
        let d = Coordinate(latitude: 37.5624, longitude: 127.0016)

        #expect(a.matchesCacheKey(b))
        #expect(!a.matchesCacheKey(c))
        #expect(!a.matchesCacheKey(d))
    }
}
