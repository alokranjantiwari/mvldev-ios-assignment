import Foundation

/// Reads build-time configuration from Info.plist.
/// Values are injected via xcconfig — NEVER hardcoded in Swift source.
///
/// Setup:
///   1. Copy Configurations/Secrets.xcconfig.template → Secrets.xcconfig
///   2. Fill in your WAQI_API_TOKEN
///   3. Secrets.xcconfig is gitignored — never commit it
enum AppConfig {

    // MARK: - WAQI

    static var waqiAPIToken: String {
        value(for: "WAQI_API_TOKEN")
    }

    static var waqiBaseURL: URL {
        urlValue(for: "WAQI_BASE_URL", fallback: "https://api.waqi.info")
    }

    // MARK: - BigDataCloud (free, no key required for client-side endpoint)

    static var bigDataCloudBaseURL: URL {
        URL(string: "https://api-bdc.net/data/reverse-geocode-client")!
    }

    // MARK: - Private

    private static func value(for key: String) -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              !value.isEmpty else {
            // In debug builds, assert loudly. In release, return empty string gracefully.
            assertionFailure("⚠️ Missing Info.plist key: \(key). Check xcconfig setup.")
            return ""
        }
        return value
    }

    private static func urlValue(for key: String, fallback: String) -> URL {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              let url = URL(string: raw) else {
            return URL(string: fallback)!
        }
        return url
    }
}
