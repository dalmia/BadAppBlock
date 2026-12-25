import Core
import Darwin
import Network
import NetworkExtension
import Security
import os

let log = Logger(subsystem: "com.dalmia.badappblock", category: "filter")

/// Drops every connection to a blocked website. The app sends the hosts in the filter configuration.
final class FilterDataProvider: NEFilterDataProvider, @unchecked Sendable {
  private let blocklist = OSAllocatedUnfairLock(initialState: Blocklist(blocks: []))
  private var observation: NSKeyValueObservation?

  override func startFilter(completionHandler: @escaping (Error?) -> Void) {
    observation = observe(\.filterConfiguration, options: [.initial, .new]) { [blocklist] me, _ in
      let hosts = me.filterConfiguration.vendorConfiguration?["hosts"] as? [String] ?? []
      blocklist.withLock { $0 = Blocklist(blocks: [Block(name: "", sites: hosts)]) }
    }
    completionHandler(nil)
  }

  override func stopFilter(
    with reason: NEProviderStopReason, completionHandler: @escaping () -> Void
  ) {
    observation = nil
    completionHandler()
  }

  override func handleNewFlow(_ flow: NEFilterFlow) -> NEFilterNewFlowVerdict {
    guard let socket = flow as? NEFilterSocketFlow else { return .allow() }
    let web = ["443", "80"].contains(port(socket))
    if let host = socket.remoteHostname ?? flow.url?.host {
      if verdict(blocklist.withLock { $0.match(host) }, flow) { return .drop() }
      guard web else { return .allow() }
      hosts.withLock { [id = flow.identifier] in $0[id] = host }
      return Self.watch
    }
    // Browsers that look up addresses themselves (Chrome, Firefox) leave only an IP here.
    if socket.socketProtocol == IPPROTO_UDP {
      // QUIC hides the site name. Dropping it makes browsers fall back to TCP, which shows it.
      return port(socket) == "443" && !blocklist.withLock({ $0.hosts.isEmpty }) ? .drop() : .allow()
    }
    // Read the site name from the first bytes the browser sends, on web ports only.
    return web ? Self.watch : .allow()
  }

  /// Keep reading what the app sends on a web connection, but not what it receives.
  private static var watch: NEFilterNewFlowVerdict {
    .filterDataVerdict(
      withFilterInbound: false, peekInboundBytes: 0, filterOutbound: true, peekOutboundBytes: 2048)
  }

  /// The site of every web connection still being watched, so a block added later cuts it.
  private let hosts = OSAllocatedUnfairLock(initialState: [UUID: String]())

  override func handleOutboundData(
    from flow: NEFilterFlow, readBytesStartOffset offset: Int, readBytes: Data
  ) -> NEFilterDataVerdict {
    let id = flow.identifier
    let known = hosts.withLock { $0[id] }
    guard let host = known ?? TLSHello.serverName(readBytes) else {
      // Not a web request we can read. Stop watching it.
      return .allow()
    }
    if known == nil { hosts.withLock { [id = flow.identifier] in $0[id] = host } }
    // Checked against the current blocks on every request the browser sends on this connection.
    if verdict(blocklist.withLock { $0.match(host) }, flow) {
      hosts.withLock { $0[id] = nil }
      return .drop()
    }
    return NEFilterDataVerdict(passBytes: readBytes.count, peekBytes: 2048)
  }

  override func handleOutboundDataComplete(for flow: NEFilterFlow) -> NEFilterDataVerdict {
    let id = flow.identifier
    hosts.withLock { $0[id] = nil }
    return .allow()
  }

  /// Browsers whose blocked visits open the blocked page. Other apps are blocked silently.
  private static let browsers = [
    "com.apple.Safari", "com.google.Chrome", "org.mozilla.firefox", "company.thebrowser.Browser",
    "com.microsoft.edgemac", "com.brave.Browser", "com.operasoftware.Opera",
  ]

  /// True when the flow must be dropped. Tells the app when a browser hit a blocked site.
  private func verdict(_ site: String?, _ flow: NEFilterFlow) -> Bool {
    guard let site else { return false }
    // Chrome's connections come from its helper ("com.google.Chrome.helper"), so match the start.
    let app = appIdentifier(flow)
    log.info("Blocked \(site, privacy: .public) for \(app ?? "unknown app", privacy: .public)")
    if let app, let browser = Self.browsers.first(where: { app.hasPrefix($0) }) {
      FilterListener.shared.tell(site, browser: browser)
    }
    return true
  }

  /// The bundle id of the app that opened the connection, read from its code signature.
  private func appIdentifier(_ flow: NEFilterFlow) -> String? {
    guard let token = flow.sourceAppAuditToken else { return nil }
    var code: SecCode?
    var staticCode: SecStaticCode?
    var info: CFDictionary?
    let attributes = [kSecGuestAttributeAudit: token] as CFDictionary
    guard SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess, let code,
      SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
      SecCodeCopySigningInformation(staticCode, [], &info) == errSecSuccess
    else { return nil }
    return (info as? [String: Any])?[kSecCodeInfoIdentifier as String] as? String
  }

  private func port(_ flow: NEFilterSocketFlow) -> String? {
    guard #available(macOS 15, *), let endpoint = flow.remoteFlowEndpoint else { return nil }
    guard case .hostPort(_, let port) = endpoint else { return nil }
    return String(port.rawValue)
  }
}
