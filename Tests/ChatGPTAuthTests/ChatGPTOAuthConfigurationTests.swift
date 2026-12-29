import ChatGPTAuth
import Testing

@Suite
struct ChatGPTOAuthConfigurationTests {
  @Test
  func codexPinsTheIssuerClientAndEndpoints() {
    // given / when
    let configuration = ChatGPTOAuthConfiguration.codex

    // then
    #expect(configuration.issuer == "https://auth.openai.com")
    #expect(configuration.clientID == "app_EMoamEEZ73f0CkXaXp7hrann")
    #expect(configuration.userCodeURL == "https://auth.openai.com/api/accounts/deviceauth/usercode")
    #expect(configuration.devicePollURL == "https://auth.openai.com/api/accounts/deviceauth/token")
    #expect(configuration.tokenURL == "https://auth.openai.com/oauth/token")
    #expect(configuration.verificationURL == "https://auth.openai.com/codex/device")
    #expect(configuration.redirectURI == "https://auth.openai.com/deviceauth/callback")
  }

  @Test
  func aCustomIssuerMovesEveryEndpointWithoutTouchingTheClient() {
    // given
    let configuration = ChatGPTOAuthConfiguration(
      issuer: "https://staging.example.com",
      clientID: "app_custom"
    )

    // when / then
    #expect(configuration.clientID == "app_custom")
    #expect(configuration.userCodeURL == "https://staging.example.com/api/accounts/deviceauth/usercode")
    #expect(configuration.devicePollURL == "https://staging.example.com/api/accounts/deviceauth/token")
    #expect(configuration.tokenURL == "https://staging.example.com/oauth/token")
    #expect(configuration.verificationURL == "https://staging.example.com/codex/device")
    #expect(configuration.redirectURI == "https://staging.example.com/deviceauth/callback")
  }
}
