import Foundation

// MARK: - WAQI Geo Feed Response
// Endpoint: GET https://api.waqi.info/feed/geo:{lat};{lng}/?token={TOKEN}
//
// Success: { "status": "ok",    "data": { "aqi": 151, "idx": 1437, "city": { "geo": [31.2, 121.4], ... } } }
// Error:   { "status": "error", "data": "Invalid key" }   ← data is a String, not an object
//
// We use a custom decoder to handle both cases safely.

struct WAQIGeoFeedResponse: Decodable, Sendable {
    let status: String
    let data: WAQIGeoFeedData?   // nil when status == "error" (data field is a String)

    // Direct init for use in MockAQIService — bypasses the custom decoder
    init(status: String, data: WAQIGeoFeedData?) {
        self.status = status
        self.data = data
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decode(String.self, forKey: .status)

        // "data" is either a WAQIGeoFeedData object (success) or a String (error).
        // Try object first; if it fails, consume the string and leave data nil.
        if let feedData = try? container.decode(WAQIGeoFeedData.self, forKey: .data) {
            data = feedData
        } else {
            data = nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case status, data
    }
}

struct WAQIGeoFeedData: Decodable, Sendable {
    let idx: Int
    /// AQI as Int. Always present when status == "ok".
    let aqi: Int
    let time: WAQITimeDTO?
    let city: WAQICityDTO
    let dominentpol: String?
    let iaqi: WAQIIaqiDTO?
}

struct WAQICityDTO: Decodable, Sendable {
    let name: String
    let url: String?
    /// Confirmed from real API: geo is [Double], e.g. [31.2047372, 121.4489017]
    let geo: [Double]
    let location: String?

    var latitude:  Double? { geo.indices.contains(0) ? geo[0] : nil }
    var longitude: Double? { geo.indices.contains(1) ? geo[1] : nil }
}

struct WAQITimeDTO: Decodable, Sendable {
    let v: Int?       // Unix timestamp
    let s: String?    // "2016-12-10 19:00:00"
    let tz: String?   // "-06:00"
}

struct WAQIIaqiDTO: Decodable, Sendable {
    let pm25: WAQIPollutantDTO?
    let pm10: WAQIPollutantDTO?
    let no2:  WAQIPollutantDTO?
    let o3:   WAQIPollutantDTO?
    let co:   WAQIPollutantDTO?
    let so2:  WAQIPollutantDTO?
}

struct WAQIPollutantDTO: Decodable, Sendable {
    let v: Double?
}
