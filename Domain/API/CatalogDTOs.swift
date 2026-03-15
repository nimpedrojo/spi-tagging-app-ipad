import Foundation

struct CatalogItemDTO: Codable, Equatable {
    let id: Int
    let code: String
    let name: String
}

struct PlayerCatalogItemDTO: Codable, Equatable {
    let id: Int
    let teamId: Int
    let number: Int?
    let name: String?
}

struct SaveUserTeamRequestDTO: Encodable, Equatable {
    let userId: Int
    let teamName: String
    let players: [TeamPlayerDTO]
}
