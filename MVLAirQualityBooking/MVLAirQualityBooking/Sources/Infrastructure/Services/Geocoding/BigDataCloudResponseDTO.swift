import Foundation

// MARK: - BigDataCloud Free Reverse Geocode Response
// Endpoint: GET https://api-bdc.net/data/reverse-geocode-client
//           ?latitude={lat}&longitude={lng}&localityLanguage=en
//
// Real response shape (from official docs):
// {
//   "latitude": 37.42159,
//   "lookupSource": "coordinates",
//   "longitude": -122.0837,
//   "localityLanguageRequested": "en",
//   "continent": "North America",
//   "continentCode": "NA",
//   "countryName": "United States of America (the)",
//   "countryCode": "US",
//   "principalSubdivision": "California",
//   "principalSubdivisionCode": "US-CA",
//   "city": "San Jose",
//   "locality": "Mountain View",
//   "postcode": "94043",
//   "plusCode": "849VCWC8+JG",
//   "localityInfo": {
//     "administrative": [ { "name", "order", "adminLevel", "isoCode", ... } ],
//     "informative":    [ { "name", "order", ... } ]
//   }
// }
//
// Error responses return { "status": 400/401/402/500, "description": "..." }

struct BigDataCloudResponse: Decodable, Sendable {
    let latitude: Double?
    let longitude: Double?
    let lookupSource: String?
    let localityLanguageRequested: String?
    let continent: String?
    let continentCode: String?
    let countryName: String?
    let countryCode: String?
    let principalSubdivision: String?
    let principalSubdivisionCode: String?
    let city: String?
    let locality: String?
    let postcode: String?
    let plusCode: String?
    let localityInfo: LocalityInfoDTO?
}

struct LocalityInfoDTO: Decodable, Sendable {
    let administrative: [AdministrativeEntryDTO]?
    let informative: [InformativeEntryDTO]?
}

/// One entry in localityInfo.administrative
/// Assignment rule: take top-2 entries by highest `order`; display in ascending order (general → specific); join with ", "
struct AdministrativeEntryDTO: Decodable, Sendable {
    let name: String
    let description: String?
    let isoName: String?
    let order: Int
    let adminLevel: Int?
    let isoCode: String?
    let wikidataId: String?
    let geonameId: Int?
}

struct InformativeEntryDTO: Decodable, Sendable {
    let name: String
    let description: String?
    let isoName: String?
    let order: Int
    let isoCode: String?
    let wikidataId: String?
    let geonameId: Int?
}

// MARK: - Error Response
// Returned when status is 400 / 401 / 402 / 500

struct BigDataCloudErrorResponse: Decodable, Sendable {
    let status: Int
    let description: String
}
