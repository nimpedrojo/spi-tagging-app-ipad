import Foundation

struct BasicOKResponseDTO: Codable, Equatable {
    let ok: Bool
}

struct BackendErrorDTO: Codable, Equatable {
    let error: String
}
