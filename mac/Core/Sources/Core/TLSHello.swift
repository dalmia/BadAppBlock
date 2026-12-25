import Foundation

/// Reads the site name from the first bytes a browser sends on a connection.
/// Browsers that look up addresses themselves (Chrome, Firefox) leave the blocker only an IP,
/// but the site name is still in plain text at the start of the connection.
public enum TLSHello {
  /// The site name from a TLS ClientHello (the SNI extension) or a plain HTTP request's Host line.
  /// Nil when the bytes are neither, are cut off, or have no name. Never crashes on bad input.
  public static func serverName(_ data: Data) -> String? {
    let b = [UInt8](data)
    return sni(b) ?? httpHost(b)
  }

  private static func sni(_ b: [UInt8]) -> String? {
    // Record header: handshake (0x16), then a ClientHello (0x01).
    guard b.count > 43, b[0] == 0x16, b[5] == 0x01 else { return nil }
    var i = 43  // 5 record + 4 handshake + 2 version + 32 random
    func u8() -> Int? { i < b.count ? Int(b[i]) : nil }
    func u16(_ at: Int) -> Int? { at + 1 < b.count ? Int(b[at]) << 8 | Int(b[at + 1]) : nil }
    guard let session = u8() else { return nil }
    i += 1 + session
    guard let suites = u16(i) else { return nil }
    i += 2 + suites
    guard let compression = u8() else { return nil }
    i += 1 + compression
    guard let extTotal = u16(i) else { return nil }
    i += 2
    let end = min(b.count, i + extTotal)
    while i + 4 <= end {
      guard let type = u16(i), let len = u16(i + 2) else { return nil }
      let start = i + 4
      if type == 0 {
        // server_name: list length (2), name type (1) = host name, name length (2), name.
        guard b.count > start + 4, b[start + 2] == 0, let n = u16(start + 3),
          start + 5 + n <= b.count
        else { return nil }
        return String(bytes: b[(start + 5)..<(start + 5 + n)], encoding: .ascii)
      }
      i = start + len
    }
    return nil
  }

  private static func httpHost(_ b: [UInt8]) -> String? {
    guard let text = String(bytes: b.prefix(2048), encoding: .utf8) else { return nil }
    for line in text.split(separator: "\r\n").dropFirst() {
      guard line.lowercased().hasPrefix("host:") else { continue }
      let value = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
      return value.split(separator: ":").first.map(String.init)
    }
    return nil
  }
}
