import Foundation

enum AQIMapper {
    
    static func toAQIValue(_ response: WAQIGeoFeedResponse) -> Int? {
        guard response.status == "ok", let data = response.data else { return nil }
        return data.aqi
    }
}
