import Foundation

enum APIError: Error, Equatable {
    case invalidURL
    case network(String)
    case invalidResponse
    case validation(message: String?)
    case server(statusCode: Int, message: String?)
    case decoding
}
