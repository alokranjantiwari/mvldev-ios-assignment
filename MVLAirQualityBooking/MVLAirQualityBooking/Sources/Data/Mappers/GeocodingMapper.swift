import Foundation

/// Maps BigDataCloud DTOs → Domain entities.
///
/// Address rule (from assignment spec):
///   "use the two name values with the highest order from localityInfo → administrative"
///
/// "Highest order" = highest order NUMBER (most specific locality).
/// From the real sample: order 2=country, 5=state, 6=county, 7=city, 9=suburb
/// → top 2 by highest order = city + suburb (most specific two)
///
/// Example from real data:
///   order=9 "Mountain View", order=7 "San Jose" → "Mountain View, San Jose"
///
/// Korean example from assignment:
///   order=5 "Yangjae 2(i)-dong", order=4 "Seocho District" → "Yangjae 2(i)-dong, Seocho District"
enum GeocodingMapper {
    static func toDomain(_ dto: BigDataCloudResponse, coordinate: Coordinate) -> GeocodedAddress {
        let administrativeName = extractAdministrativeName(from: dto.localityInfo?.administrative)
        return GeocodedAddress(
            id: UUID(),
            coordinate: coordinate,
            administrativeName: administrativeName
        )
    }

    // MARK: - Private

    /// Sort administrative entries by `order` DESCENDING (highest order = most specific),
    /// take top 2, join names with ", ".
    ///
    /// Assignment spec: "two name values with the highest order"
    /// Real sample: order 9 "Mountain View" + order 7 "San Jose" → "Mountain View, San Jose"
    private static func extractAdministrativeName(
        from entries: [AdministrativeEntryDTO]?
    ) -> String {
        guard let entries, !entries.isEmpty else { return "Unknown Location" }
        let top2 = entries
            .sorted { $0.order > $1.order }   // descending = most specific first
            .prefix(2)
            .map(\.name)
        return top2.joined(separator: ", ")
    }
}
