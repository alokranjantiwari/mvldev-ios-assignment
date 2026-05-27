import Foundation

enum GeocodingMapper {
    static func toDomain(_ dto: BigDataCloudResponse, coordinate: Coordinate) -> GeocodedAddress {
        let administrativeName = extractAdministrativeName(from: dto.localityInfo?.administrative)
        return GeocodedAddress(
            id: UUID(),
            coordinate: coordinate,
            administrativeName: administrativeName
        )
    }

    private static func extractAdministrativeName(
        from entries: [AdministrativeEntryDTO]?
    ) -> String {
        guard let entries, !entries.isEmpty else { return "Unknown Location" }
        let top2 = entries
            .sorted { $0.order > $1.order }
            .prefix(2)
            .map(\.name)
        return top2.joined(separator: ", ")
    }
}
