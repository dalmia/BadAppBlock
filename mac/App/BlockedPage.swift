import AppKit
import Foundation

/// Connects to the blocker and opens the blocked page in the browser when it blocks a site.
final class BlockedPage: NSObject, AppIPC, @unchecked Sendable {
  private var connection: NSXPCConnection?
  private var lastShown: [String: Date] = [:]
  private let queue = DispatchQueue(label: "BlockedPage")

  func start() {
    queue.async { self.connect() }
  }

  private func connect() {
    guard let name = Bundle.main.object(forInfoDictionaryKey: "FilterMachService") as? String
    else { return }
    let c = NSXPCConnection(machServiceName: name, options: [])
    c.remoteObjectInterface = NSXPCInterface(with: FilterIPC.self)
    c.exportedInterface = NSXPCInterface(with: AppIPC.self)
    c.exportedObject = self
    // The blocker may not be running yet, or may restart. Try again shortly.
    c.invalidationHandler = { [weak self] in
      self?.queue.asyncAfter(deadline: .now() + 5) { self?.connect() }
    }
    c.resume()
    // The blocker only learns about the app once the app sends it something.
    (c.remoteObjectProxy as? FilterIPC)?.register {}
    connection = c
  }

  func blocked(_ site: String) {
    queue.async {
      // A site loads many things at once. Open at most one page per site every 30 seconds.
      if let last = self.lastShown[site], Date.now.timeIntervalSince(last) < 30 { return }
      self.lastShown[site] = .now
      guard let page = Bundle.main.url(forResource: "blocked", withExtension: "html"),
        var parts = URLComponents(url: page, resolvingAgainstBaseURL: false)
      else { return }
      parts.fragment = site
      if let url = parts.url { DispatchQueue.main.async { NSWorkspace.shared.open(url) } }
    }
  }
}
