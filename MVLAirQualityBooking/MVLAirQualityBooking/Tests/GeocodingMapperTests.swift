import Testing
@testable import MVLAirQualityBooking

struct GeocodingMapperTests {

    // Uses the exact localityInfo example from the assignment spec.
    // Expected: top-2 by highest order (Seocho District=4, Yangjae 2(i)-dong=5),
    //           displayed in ascending order (general → specific).
    @Test func administrativeNameDisplaysTopTwoInAscendingOrderOfHierarchy() {
        let dto = BigDataCloudResponse(
            latitude: 37.4836,
            longitude: 127.0333,
            lookupSource: "coordinates",
            localityLanguageRequested: "en",
            continent: "Asia",
            continentCode: "AS",
            countryName: "South Korea",
            countryCode: "KR",
            principalSubdivision: "Seoul",
            principalSubdivisionCode: "KR-11",
            city: "Seoul",
            locality: "Yangjae 2(i)-dong",
            postcode: nil,
            plusCode: nil,
            localityInfo: LocalityInfoDTO(
                administrative: [
                    AdministrativeEntryDTO(
                        name: "South Korea",
                        description: "republic in East Asia",
                        isoName: "Korea (the Republic of)",
                        order: 2,
                        adminLevel: 2,
                        isoCode: "KR",
                        wikidataId: "Q884",
                        geonameId: nil
                    ),
                    AdministrativeEntryDTO(
                        name: "Seoul",
                        description: "capital city of South Korea",
                        isoName: "Seoul-teukbyeolsi",
                        order: 3,
                        adminLevel: 1,
                        isoCode: "KR-11",
                        wikidataId: "Q8684",
                        geonameId: nil
                    ),
                    AdministrativeEntryDTO(
                        name: "Seocho District",
                        description: "one of the districts (gu) of Seoul, South Korea",
                        isoName: nil,
                        order: 4,
                        adminLevel: 6,
                        isoCode: nil,
                        wikidataId: "Q20395",
                        geonameId: nil
                    ),
                    AdministrativeEntryDTO(
                        name: "Yangjae 2(i)-dong",
                        description: nil,
                        isoName: nil,
                        order: 5,
                        adminLevel: 8,
                        isoCode: nil,
                        wikidataId: nil,
                        geonameId: nil
                    )
                ],
                informative: [
                    InformativeEntryDTO(
                        name: "Asia",
                        description: "continent, mainly on the Earth's northeastern quadrant",
                        isoName: nil,
                        order: 0,
                        isoCode: "AS",
                        wikidataId: "Q48",
                        geonameId: nil
                    ),
                    InformativeEntryDTO(
                        name: "Korean Peninsula",
                        description: "peninsula in East Asia",
                        isoName: nil,
                        order: 1,
                        isoCode: nil,
                        wikidataId: "Q483134",
                        geonameId: nil
                    )
                ]
            )
        )

        let address = GeocodingMapper.toDomain(
            dto,
            coordinate: Coordinate(latitude: 37.4836, longitude: 127.0333)
        )
        #expect(address.administrativeName == "Seocho District, Yangjae 2(i)-dong")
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
