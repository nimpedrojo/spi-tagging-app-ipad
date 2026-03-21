import XCTest
@testable import SoccerTagiPad

final class ConfigurationTests: XCTestCase {
    func testDefaultBaseURLIsProduction() {
        XCTAssertEqual(AppConfiguration.default.baseURL.absoluteString, "https://soccertag.pedrolafuente.com")
    }
}
