import Foundation

struct AppConfiguration: Equatable {
    let baseURL: URL

    static let `default` = AppConfiguration(
        baseURL: URL(string: "http://localhost:3000")!
    )
}
