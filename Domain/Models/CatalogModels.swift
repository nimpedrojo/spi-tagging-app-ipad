import Foundation

struct CatalogItem: Identifiable, Equatable {
    let id: Int
    let code: String
    let name: String
}

struct TeamConfiguration: Codable, Equatable {
    var teamName: String
    var players: [ConfiguredPlayer]

    static let empty = TeamConfiguration(teamName: "", players: [])
}

struct ConfiguredPlayer: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var number: String
    var isStarter: Bool

    init(id: UUID = UUID(), name: String, number: String, isStarter: Bool) {
        self.id = id
        self.name = name
        self.number = number
        self.isStarter = isStarter
    }
}
