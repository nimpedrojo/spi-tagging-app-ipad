import XCTest
@testable import SoccerTagiPad

final class ConfigurationTests: XCTestCase {
    func testDefaultBaseURLIsLocalhost3000() {
        XCTAssertEqual(AppConfiguration.default.baseURL.absoluteString, "http://localhost:3000")
    }
}
