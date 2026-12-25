import CryptoKit
import Foundation
import Testing

@testable import Core

@Suite struct PasskeyTests {
  let key = P256.Signing.PrivateKey()
  let challenge = Data((0..<32).map { UInt8($0) })

  func authData(flags: UInt8 = 0x05) -> Data {
    Data(repeating: 0, count: 32) + [flags, 0, 0, 0, 1]
  }

  func clientData(type: String = "webauthn.get", challenge: Data? = nil) -> Data {
    let c = Base64URL.encode(challenge ?? self.challenge)
    return Data(#"{"type":"\#(type)","challenge":"\#(c)","origin":"https://example.com"}"#.utf8)
  }

  func sign(_ auth: Data, _ client: Data, with k: P256.Signing.PrivateKey? = nil) -> Data {
    try! (k ?? key).signature(for: auth + Data(SHA256.hash(data: client))).derRepresentation
  }

  func verify(
    auth: Data? = nil, client: Data? = nil, signature: Data? = nil, publicKey: Data? = nil
  ) -> Bool {
    let a = auth ?? authData()
    let c = client ?? clientData()
    return Passkey.verify(
      publicKey: publicKey ?? key.publicKey.derRepresentation, authenticatorData: a,
      clientDataJSON: c, signature: signature ?? sign(a, c), expectedChallenge: challenge)
  }

  @Test("an approve signed with the partner's passkey passes")
  func validPasses() { #expect(verify()) }

  @Test("an approve for a different challenge fails")
  func wrongChallengeFails() {
    #expect(!verify(client: clientData(challenge: Data([9, 9, 9]))))
  }

  @Test("an approve made while registering, not signing in, fails")
  func wrongTypeFails() { #expect(!verify(client: clientData(type: "webauthn.create"))) }

  @Test("an approve without the fingerprint check fails")
  func noUserVerifiedFails() {
    #expect(!verify(auth: authData(flags: 0x01)))
    #expect(!verify(auth: authData(flags: 0x04)))
  }

  @Test("an approve signed by another key fails")
  func otherKeyFails() {
    let other = P256.Signing.PrivateKey()
    #expect(!verify(signature: sign(authData(), clientData(), with: other)))
  }

  @Test("an approve whose client data was changed after signing fails")
  func tamperedClientDataFails() {
    let signed = clientData()
    var tampered = signed
    tampered[tampered.count - 2] ^= 0x01
    #expect(!verify(client: tampered, signature: sign(authData(), signed)))
  }

  @Test("garbage inputs return false instead of crashing")
  func garbageFails() {
    let junk = Data([1, 2, 3])
    #expect(!verify(publicKey: junk))
    #expect(!verify(publicKey: Data()))
    #expect(!verify(signature: junk))
    #expect(!verify(client: Data("not json".utf8)))
    #expect(!verify(client: Data("[1,2]".utf8)))
    #expect(!verify(client: Data(#"{"type":1,"challenge":2}"#.utf8)))
    #expect(!verify(auth: Data(repeating: 0x05, count: 36)))
    #expect(!verify(auth: Data()))
  }

  @Test("base64url encodes without padding and decodes back")
  func base64URLRoundTrip() {
    #expect(Base64URL.encode(Data([0xfb, 0xff])) == "-_8")
    #expect(Base64URL.encode(Data()) == "")
    #expect(Base64URL.decode("-_8") == Data([0xfb, 0xff]))
    #expect(Base64URL.decode("AAEC") == Data([0, 1, 2]))
    #expect(Base64URL.decode("AA") == Data([0]))
    for n in 0..<8 {
      let d = Data((0..<n).map { UInt8($0 * 37) })
      #expect(Base64URL.decode(Base64URL.encode(d)) == d)
    }
  }

  @Test("base64url rejects text that is not base64url")
  func base64URLRejectsBad() {
    #expect(Base64URL.decode("a+b/") == nil)
    #expect(Base64URL.decode("A") == nil)
    #expect(Base64URL.decode("!!") == nil)
  }
}
