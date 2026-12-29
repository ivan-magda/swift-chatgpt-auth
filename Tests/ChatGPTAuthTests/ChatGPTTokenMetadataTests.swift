import ChatGPTAuth
import Foundation
import Testing

@Suite
struct ChatGPTTokenMetadataTests {
  @Test
  func extractsExpiryAndAccountFromAWellFormedToken() {
    // given
    let token = makeJWT(
      payloadJSON: """
        {"exp": 2000000000, "https://api.openai.com/auth": {"chatgpt_account_id": "acct_abc"}}
        """
    )

    // when
    let metadata = ChatGPTTokenMetadata.extract(accessToken: token)

    // then
    #expect(metadata.expiresAt == Date(timeIntervalSince1970: 2000000000))
    #expect(metadata.accountID == "acct_abc")
  }

  @Test
  func acceptsAnExpiryEncodedAsADecimalString() {
    // given
    let token = makeJWT(payloadJSON: #"{"exp": "1893456000"}"#)

    // when
    let metadata = ChatGPTTokenMetadata.extract(accessToken: token)

    // then
    #expect(metadata.expiresAt == Date(timeIntervalSince1970: 1893456000))
    #expect(metadata.accountID == nil)
  }

  @Test
  func reportsAbsentWhenTheAccountClaimIsNotHeaderSafe() {
    // given
    let token = makeJWT(
      payloadJSON: """
        {"https://api.openai.com/auth": {"chatgpt_account_id": "has space"}}
        """
    )

    // when
    let metadata = ChatGPTTokenMetadata.extract(accessToken: token)

    // then
    #expect(metadata.accountID == nil)
  }

  @Test(arguments: [
    makeJWT(payloadJSON: #"{"exp": 2000000000}"#) + ".extra",
    makeJWT(payloadJSON: "[1, 2, 3]"),
    "header.***not base64***.signature"
  ])
  func malformedTokensHaveNoMetadata(_ token: String) {
    // given / when
    let metadata = ChatGPTTokenMetadata.extract(accessToken: token)

    // then
    #expect(metadata.expiresAt == nil)
    #expect(metadata.accountID == nil)
  }
}
