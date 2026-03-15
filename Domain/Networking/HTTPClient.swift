import Foundation

struct HTTPRequestData: Equatable {
    let path: String
    let method: HTTPMethod
    let headers: [String: String]
    let body: Data?
}

enum HTTPMethod: String, Equatable {
    case get = "GET"
    case post = "POST"
    case delete = "DELETE"
}

protocol HTTPClient {
    func send(request: URLRequest) async throws -> (Data, HTTPURLResponse)
}
