import Foundation

protocol CatalogService {
    func fetchEventTypes() async throws -> [CatalogItem]
    func fetchZones() async throws -> [CatalogItem]
    func saveUserTeam(userId: Int, configuration: TeamConfiguration) async throws
}
