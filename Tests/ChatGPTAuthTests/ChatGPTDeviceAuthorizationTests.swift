import ChatGPTAuth
import Testing

@Suite
struct ChatGPTDeviceAuthorizationTests {
  @Test
  func drivesThePollLoopThroughPendingToAGrant() async throws {
    // given
    let clock = ManualClock()
    let http = ScriptedHTTPClient([
      .ok(httpResult(status: 200, json: #"{"device_auth_id": "dev-123", "user_code": "ABCD-1234", "interval": 7}"#)),
      .ok(httpResult(status: 403, json: "{}")),
      .ok(httpResult(status: 200, json: #"{"authorization_code": "code-abc", "code_verifier": "verifier-xyz"}"#))
    ])
    let authorization = ChatGPTDeviceAuthorization(client: ChatGPTOAuthClient(http: http), clock: clock)

    // when
    let grant = try await confirmation("Device code reported once before polling") { reported in
      try await authorization.authorize { device in
        #expect(await http.requestCount() == 1)
        #expect(device.deviceAuthID == "dev-123")
        #expect(device.userCode == "ABCD-1234")
        #expect(device.pollInterval == .seconds(7))
        reported()
      }
    }

    // then
    #expect(clock.now.offset == .seconds(7))
    #expect(grant.authorizationCode == "code-abc")
    #expect(grant.codeVerifier == "verifier-xyz")
  }

  @Test
  func endsWithDeadlineExceededOnceTheWindowCloses() async throws {
    // given: a throttle whose delay consumes the entire login window
    let clock = ManualClock()
    let http = ScriptedHTTPClient([
      .ok(httpResult(status: 200, json: #"{"device_auth_id": "d", "user_code": "u", "interval": 3}"#)),
      .ok(httpResult(status: 429, json: "{}", headers: ["Retry-After": "900"]))
    ])
    let authorization = ChatGPTDeviceAuthorization(client: ChatGPTOAuthClient(http: http), clock: clock)

    // when
    let failure = await captureError(ChatGPTOAuthFailure.self) {
      try await authorization.authorize { _ in }
    }

    // then
    #expect(failure == .deadlineExceeded)
    #expect(clock.now.offset == .seconds(900))
  }
}
