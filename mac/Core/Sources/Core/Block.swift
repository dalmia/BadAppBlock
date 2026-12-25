import Foundation

public struct Block: Codable, Equatable, Identifiable, Sendable {
  public var id: UUID
  public var name: String
  public var sites: [String]
  public var isOn: Bool

  public init(id: UUID = UUID(), name: String, sites: [String] = [], isOn: Bool = true) {
    self.id = id
    self.name = name
    self.sites = sites
    self.isOn = isOn
  }
}

public enum Site {
  /// Turns what a person types into a bare lowercase hostname, or nil if it is not a website.
  public static func normalize(_ input: String) -> String? {
    var s = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    if let r = s.range(of: "://") { s = String(s[r.upperBound...]) }
    if let end = s.firstIndex(where: { "/?#:".contains($0) }) { s = String(s[..<end]) }
    if s.hasSuffix(".") { s.removeLast() }
    if s.hasPrefix("www.") { s.removeFirst(4) }
    let labels = s.split(separator: ".", omittingEmptySubsequences: false)
    let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789-")
    guard labels.count >= 2, let last = labels.last, last.count >= 2,
      last.allSatisfy({ $0 >= "a" && $0 <= "z" }),
      labels.allSatisfy({ !$0.isEmpty && $0.allSatisfy(allowed.contains) })
    else { return nil }
    return s
  }
}

public struct Blocklist: Equatable, Codable, Sendable {
  public let hosts: [String]

  /// Apple's own domains are never blocked, so the Mac keeps working.
  static let apple = [
    "apple.com", "icloud.com", "icloud-content.com", "mzstatic.com", "cdn-apple.com",
    "apple-cloudkit.com", "aaplimg.com", "apple-dns.net",
  ]

  public init(blocks: [Block]) {
    hosts = Set(blocks.filter(\.isOn).flatMap(\.sites).compactMap(Site.normalize)).sorted()
  }

  public func isBlocked(_ host: String) -> Bool { match(host) != nil }

  /// The blocked site this host falls under, or nil if it is not blocked.
  public func match(_ host: String) -> String? {
    var h = host.lowercased()
    if h.hasSuffix(".") { h.removeLast() }
    func matches(_ site: String) -> Bool { h == site || h.hasSuffix("." + site) }
    return Self.apple.contains(where: matches) ? nil : hosts.first(where: matches)
  }
}
