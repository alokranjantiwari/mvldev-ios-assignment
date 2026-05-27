import Foundation

/// Maps WAQI geo feed response → domain AQI value.
enum AQIMapper {
    /// Extract AQI integer from a geo feed response.
    /// Returns nil only if status != "ok" or data is missing.
    /// The WAQI geo feed always returns aqi as Int when status is "ok".
    static func toAQIValue(_ response: WAQIGeoFeedResponse) -> Int? {
        guard response.status == "ok", let data = response.data else { return nil }
        return data.aqi
    }
}
