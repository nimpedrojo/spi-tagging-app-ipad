import Foundation
@testable import SoccerTagiPad

final class MockHTTPClient: HTTPClient {
    var nextData: Data
    var nextResponse: HTTPURLResponse
    private(set) var lastRequest: URLRequest?

    init(
        nextData: Data,
        nextResponse: HTTPURLResponse = HTTPURLResponse(
            url: URL(string: "http://localhost:3000")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
    ) {
        self.nextData = nextData
        self.nextResponse = nextResponse
    }

    func send(request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lastRequest = request
        return (nextData, nextResponse)
    }
}
