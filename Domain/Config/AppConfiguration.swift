import Foundation

struct AppConfiguration: Equatable {
    let baseURL: URL

    static let `default` = AppConfiguration(
        baseURL: URL(string: "https://soccertag.pedrolafuente.com")!
    )
}
