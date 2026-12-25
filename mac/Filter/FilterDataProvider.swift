import Core
import NetworkExtension
import os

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
    guard let host = (flow as? NEFilterSocketFlow)?.remoteHostname ?? flow.url?.host else {
      return .allow()
    }
    return blocklist.withLock { $0.isBlocked(host) } ? .drop() : .allow()
  }
}
