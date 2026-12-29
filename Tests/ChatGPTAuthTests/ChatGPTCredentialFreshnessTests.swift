import ChatGPTAuth
import Foundation
import Testing

@Suite
struct ChatGPTCredentialFreshnessTests {
  @Test(arguments: [
    (-10.0, ChatGPTCredentialFreshness.expired),
    (0, .expired),
    (60, .expiring),
    (120, .expiring),
    (121, .fresh)
  ])
  func freshnessAtExpiryAndTheRefreshThreshold(secondsLeft: TimeInterval, expected: ChatGPTCredentialFreshness) {
    // given
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let expiresAt = now.addingTimeInterval(secondsLeft)

    // when
    let freshness = ChatGPTCredentialFreshness.classify(expiresAt: expiresAt, now: now)

    // then
    #expect(freshness == expected)
  }
}
