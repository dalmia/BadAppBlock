import CryptoKit
import Foundation

public enum Base64URL {
  public static func encode(_ d: Data) -> String {
    d.base64EncodedString().replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
  }

  public static func decode(_ s: String) -> Data? {
    guard !s.contains(where: { "+/=".contains($0) }) else { return nil }
    let b = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    return Data(base64Encoded: b + String(repeating: "=", count: (4 - b.count % 4) % 4))
  }
}

public enum Passkey {
  /// Checks a WebAuthn ES256 assertion on the Mac, so a server cannot fake an approval.
  public static func verify(
    publicKey: Data, authenticatorData: Data, clientDataJSON: Data, signature: Data,
    expectedChallenge: Data
  ) -> Bool {
    guard let key = try? P256.Signing.PublicKey(derRepresentation: publicKey),
      let sig = try? P256.Signing.ECDSASignature(derRepresentation: signature),
      let client = (try? JSONSerialization.jsonObject(with: clientDataJSON)) as? [String: Any],
      client["type"] as? String == "webauthn.get",
      client["challenge"] as? String == Base64URL.encode(expectedChallenge),
      authenticatorData.count >= 37
    else { return false }
    let flags = authenticatorData[authenticatorData.startIndex + 32]
    guard flags & 0x01 != 0, flags & 0x04 != 0 else { return false }
    return key.isValidSignature(sig, for: authenticatorData + SHA256.hash(data: clientDataJSON))
  }
}
