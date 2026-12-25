import Foundation
import Testing

@testable import Core

/// Builds a TLS ClientHello record the way a browser sends it, with an optional site name.
func clientHello(serverName: String?) -> Data {
  var ext = Data()
  ext += [0x00, 0x0b, 0x00, 0x02, 0x01, 0x00]  // an unrelated extension first
  if let name = serverName {
    let n = Array(name.utf8)
    let entry: [UInt8] = [0x00] + be16(n.count) + n
    let list = be16(entry.count) + entry
    ext += [0x00, 0x00] + be16(list.count) + list
  }
  var body: [UInt8] = [0x03, 0x03] + Array(repeating: 7, count: 32)
  body += [0x20] + Array(repeating: 1, count: 32)  // session id
  body += [0x00, 0x04, 0x13, 0x01, 0x13, 0x02]  // cipher suites
  body += [0x01, 0x00]  // compression
  body += be16(ext.count) + Array(ext)
  let handshake: [UInt8] = [0x01] + be24(body.count) + body
  return Data([0x16, 0x03, 0x01] + be16(handshake.count) + handshake)
}

func be16(_ n: Int) -> [UInt8] { [UInt8(n >> 8 & 0xff), UInt8(n & 0xff)] }
func be24(_ n: Int) -> [UInt8] { [UInt8(n >> 16 & 0xff)] + be16(n) }

@Test("the site name is read from a browser's first message")
func readsServerName() {
  #expect(TLSHello.serverName(clientHello(serverName: "www.swiggy.com")) == "www.swiggy.com")
}

@Test("a first message without a site name gives nothing")
func noServerName() {
  #expect(TLSHello.serverName(clientHello(serverName: nil)) == nil)
}

@Test("a cut-off or garbage message gives nothing and never crashes")
func garbage() {
  let full = clientHello(serverName: "www.swiggy.com")
  for n in [0, 1, 5, 20, 60, full.count - 3] {
    #expect(TLSHello.serverName(full.prefix(n)) == nil)
  }
  #expect(TLSHello.serverName(Data("GET / HTTP/1.1\r\n".utf8)) == nil)
  #expect(TLSHello.serverName(Data(repeating: 0xff, count: 300)) == nil)
}

@Test("the site name is read from a plain web request")
func readsHTTPHost() {
  let req = Data("GET /restaurants HTTP/1.1\r\nHost: www.swiggy.com:80\r\nAccept: */*\r\n\r\n".utf8)
  #expect(TLSHello.serverName(req) == "www.swiggy.com")
}
