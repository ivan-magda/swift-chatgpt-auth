import ChatGPTAuth
import Foundation
import Testing

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// A scripted stub response for the URL protocol below.
private struct StubResponse: Sendable {
  let status: Int
  let headers: [String: String]
  let body: Data
}

/// Fixed routes let concurrent requests share a session without replacing each other's responses.
private final class StubURLProtocol: URLProtocol {
  private static let responses = [
    "/success": StubResponse(status: 200, headers: ["X-Test": "value"], body: Data("hello".utf8)),
    "/large": StubResponse(status: 200, headers: [:], body: Data(repeating: 0x61, count: 100)),
    "/error": StubResponse(status: 500, headers: [:], body: Data(repeating: 0x61, count: 100))
  ]

  override static func canInit(with request: URLRequest) -> Bool {
    true
  }

  override static func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    guard
      let url = request.url,
      let stub = Self.responses[url.path],
      let response = HTTPURLResponse(
        url: url,
        statusCode: stub.status,
        httpVersion: "HTTP/1.1",
        headerFields: stub.headers
      )
    else {
      client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
      return
    }
    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: stub.body)
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}
}

@Suite
struct URLSessionHTTPClientTests {
  private static let client: URLSessionHTTPClient = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    return URLSessionHTTPClient(session: URLSession(configuration: configuration))
  }()

  private func request(_ path: String, successBytes: Int = 1024, errorBytes: Int = 1024) -> HTTPRequest {
    HTTPRequest(
      method: .get,
      url: "https://example.com\(path)",
      headers: [:],
      body: nil,
      timeout: .seconds(5),
      responseBodyPolicy: .buffered(successBytes: successBytes, errorBytes: errorBytes)
    )
  }

  @Test
  func collectsASuccessBodyAndReadsHeadersCaseInsensitively() async throws {
    // given
    let request = request("/success")

    // when
    let result = try await Self.client.execute(request)

    // then
    #expect(result.statusCode == 200)
    #expect(result.body == Data("hello".utf8))
    #expect(result.getHeader(for: "x-test") == "value")
  }

  @Test
  func failsWhenASuccessBodyOutgrowsItsCap() async throws {
    // given: a 100-byte 2xx body under a 10-byte cap
    let request = request("/large", successBytes: 10)

    // when / then
    await #expect(throws: HTTPTransportFailure.oversizedBody(cap: 10)) {
      try await Self.client.execute(request)
    }
  }

  @Test
  func truncatesAnOversizedErrorBodyToItsCap() async throws {
    // given: a 100-byte non-success body under a 5-byte error cap
    let request = request("/error", errorBytes: 5)

    // when
    let result = try await Self.client.execute(request)

    // then
    #expect(result.statusCode == 500)
    #expect(result.body.count == 5)
  }
}
