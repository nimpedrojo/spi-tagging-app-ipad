import Foundation

struct LoginRequestDTO: Encodable, Equatable {
    let username: String
    let password: String
}

struct LoginResponseDTO: Codable, Equatable {
    let userId: Int
    let username: String
    let teamName: String?
    let teamConfig: TeamConfigDTO?
}

struct RegisterRequestDTO: Encodable, Equatable {
    let username: String
    let password: String
    let teamName: String?
}

struct RegisterResponseDTO: Codable, Equatable {
    let userId: Int
    let username: String
    let teamName: String?
}

struct TeamConfigDTO: Codable, Equatable {
    let teamName: String
    let players: [TeamPlayerDTO]
}

struct TeamPlayerDTO: Codable, Equatable {
    let name: String
    let number: String
    let position: String?
    let isStarter: Bool?
}
